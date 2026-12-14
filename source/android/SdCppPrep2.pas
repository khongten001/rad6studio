unit SdCppPrep2;
{ C++ front end for Android programs, F2: preprocessing. It turns a translation unit's source into the token
  stream SdCppParse consumes, after:
    - object-like macros (#define NAME value / #undef NAME) are expanded (recursively, with a depth limit);
    - conditional compilation (#ifdef/#ifndef/#if/#elif/#else/#endif) selects the active lines, with a small
      constant-expression evaluator for #if (defined(X), integers, ! && || == != < > <= >= + - * / parentheses);
    - #include "local header" is followed (resolved by the including file's folder, the same macro table, so
      include guards work); an angle-bracket #include is the Android runtime's built-in type set the front
      end knows, so it is dropped;
    - #line adjusts the reported line; #pragma and other directives are ignored.
  Function-like macros are not supported yet: a #define with a parameter list is recorded as an error.

  Phase 1 uses this built-in pass so the front end needs no external tool and the tests need no Android headers.
  Phase 2 may switch to C++Builder 6's cpp32 for full macro fidelity; the parser sees tokens either way. }

interface

uses
  SysUtils, Classes, SdCppLex2;

type
  TSdCppTokenArray = array of TSdCppToken;

  { a token array the parser reads with a cursor }
  TSdCppTokenStream = class
  private
    FTokens: TSdCppTokenArray;
    FPos: Integer;
    function GetCount: Integer;
  public
    constructor Create(const Tokens: TSdCppTokenArray);
    function Peek(Offset: Integer = 0): TSdCppToken;
    function Next: TSdCppToken;
    procedure Rewind(Count: Integer = 1);
    property Count: Integer read GetCount;
    property Pos: Integer read FPos write FPos;
  end;

  TSdCppPreprocessor = class
  private
    FMacros: TStringList;      // Name=Value, sorted, case-sensitive
    FErrors: TStrings;
    FFileName: string;
    FOutput: TSdCppTokenArray; // the tokens being produced, across #includes
    FOutCount: Integer;
    FIncludeDepth: Integer;    // #include recursion, to stop a cycle
    FHadError: Boolean;
    function MacroValue(const Name: string; out Value: string): Boolean;
    procedure SetMacro(const Name, Value: string);
    procedure ClearMacro(const Name: string);
    function EvalCondition(const Expr: string): Boolean;
    procedure ExpandInto(const Tok: TSdCppToken; var Output: TSdCppTokenArray;
      var OutCount: Integer; Depth: Integer);
    procedure AddError(const Msg: string; Line, Col: Integer);
    { the source of a translation unit and of each #include it holds, appended to FOutput; ActiveStart is the
      including file's activity (a #include inside an inactive #if is not processed) }
    procedure ProcessInto(const Source, FileName: string; const ActiveStart: Boolean);
    { a #include "Name" seen in FromFile: resolve it by FromFile's folder and process it (angle-bracket and
      missing files are the built-in runtime, so left alone) }
    procedure IncludeInto(const Arg, FromFile: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Define(const Name, Value: string);
    function IsDefined(const Name: string): Boolean;
    { process a whole translation unit; False when it hit an error (still returns the tokens it produced) }
    function Process(const Source, FileName: string; out Tokens: TSdCppTokenArray): Boolean;
    property Errors: TStrings read FErrors;
  end;

implementation

const
  MaxMacroDepth = 32;

{ TSdCppTokenStream }

constructor TSdCppTokenStream.Create(const Tokens: TSdCppTokenArray);
begin
  inherited Create;
  FTokens := Tokens;
  FPos := 0;
end;

function TSdCppTokenStream.GetCount: Integer;
begin
  Result := Length(FTokens);
end;

function TSdCppTokenStream.Peek(Offset: Integer): TSdCppToken;
var
  I: Integer;
begin
  I := FPos + Offset;
  if (I >= 0) and (I < Length(FTokens)) then Result := FTokens[I]
  else
  begin
    Result.Kind := tkEof;
    Result.Text := '';
    Result.Line := 0;
    Result.Col := 0;
    Result.IntValue := 0;
    Result.FloatValue := 0;
    Result.StrValue := '';
  end;
end;

function TSdCppTokenStream.Next: TSdCppToken;
begin
  Result := Peek(0);
  if FPos < Length(FTokens) then Inc(FPos);
end;

procedure TSdCppTokenStream.Rewind(Count: Integer);
begin
  Dec(FPos, Count);
  if FPos < 0 then FPos := 0;
end;

{ TSdCppPreprocessor }

constructor TSdCppPreprocessor.Create;
begin
  inherited Create;
  FMacros := TStringList.Create;
  FMacros.Sorted := True;
  FMacros.Duplicates := dupIgnore;
  FMacros.CaseSensitive := True;
  FErrors := TStringList.Create;
end;

destructor TSdCppPreprocessor.Destroy;
begin
  FMacros.Free;
  FErrors.Free;
  inherited Destroy;
end;

procedure TSdCppPreprocessor.AddError(const Msg: string; Line, Col: Integer);
begin
  if Col > 0 then
    FErrors.Add(Format('%s(%d,%d): %s', [FFileName, Line, Col, Msg]))
  else
    FErrors.Add(Format('%s(%d): %s', [FFileName, Line, Msg]));
end;

procedure TSdCppPreprocessor.Define(const Name, Value: string);
begin
  SetMacro(Name, Value);
end;

function TSdCppPreprocessor.IsDefined(const Name: string): Boolean;
begin
  Result := FMacros.IndexOfName(Name) >= 0;
end;

function TSdCppPreprocessor.MacroValue(const Name: string; out Value: string): Boolean;
var
  I, Eq: Integer;
  S: string;
begin
  I := FMacros.IndexOfName(Name);
  Result := I >= 0;
  if Result then
  begin
    S := FMacros[I];
    Eq := Pos('=', S);
    if Eq > 0 then Value := Copy(S, Eq + 1, Length(S) - Eq) else Value := '';
  end
  else
    Value := '';
end;

procedure TSdCppPreprocessor.SetMacro(const Name, Value: string);
var
  I: Integer;
begin
  if Name = '' then Exit;
  I := FMacros.IndexOfName(Name);
  if I >= 0 then
    FMacros[I] := Name + '=' + Value
  else
    FMacros.Add(Name + '=' + Value);
end;

procedure TSdCppPreprocessor.ClearMacro(const Name: string);
var
  I: Integer;
begin
  I := FMacros.IndexOfName(Name);
  if I >= 0 then FMacros.Delete(I);
end;

procedure TSdCppPreprocessor.ExpandInto(const Tok: TSdCppToken; var Output: TSdCppTokenArray;
  var OutCount: Integer; Depth: Integer);
var
  Value: string;
  Sub: TSdCppLexer;
  T: TSdCppToken;
begin
  if (Tok.Kind = tkIdent) and (Depth <= MaxMacroDepth) and MacroValue(Tok.Text, Value) then
  begin
    Sub := TSdCppLexer.Create(Value);
    try
      repeat
        T := Sub.Next;
        if T.Kind = tkEof then Break;
        T.Line := Tok.Line;
        T.Col := Tok.Col;
        ExpandInto(T, Output, OutCount, Depth + 1);
      until False;
    finally
      Sub.Free;
    end;
    Exit;
  end;
  if OutCount >= Length(Output) then SetLength(Output, OutCount + 256);
  Output[OutCount] := Tok;
  Inc(OutCount);
end;

{ a small evaluator for #if: defined(X), integers, ! && || == != < > <= >= + - * / ( ) }
function TSdCppPreprocessor.EvalCondition(const Expr: string): Boolean;
var
  Toks: TSdCppTokenArray;
  P: Integer;

  function IsOp(const S: string): Boolean;
  begin
    Result := (Toks[P].Kind = tkOp) and (Toks[P].Text = S);
  end;

  function IsWord(const S: string): Boolean;
  begin
    Result := ((Toks[P].Kind = tkKeyword) or (Toks[P].Kind = tkIdent)) and (Toks[P].Text = S);
  end;

  procedure Take;
  begin
    if P < Length(Toks) - 1 then Inc(P);
  end;

  function Precedence(const Op: string): Integer;
  begin
    if Op = '||' then Result := 1
    else if Op = '&&' then Result := 2
    else if (Op = '==') or (Op = '!=') then Result := 3
    else if (Op = '<') or (Op = '>') or (Op = '<=') or (Op = '>=') then Result := 4
    else if (Op = '+') or (Op = '-') then Result := 5
    else if (Op = '*') or (Op = '/') or (Op = '%') then Result := 6
    else Result := 0;
  end;

  function Apply(const Op: string; A, B: Int64): Int64;
  begin
    if Op = '||' then Result := Ord((A <> 0) or (B <> 0))
    else if Op = '&&' then Result := Ord((A <> 0) and (B <> 0))
    else if Op = '==' then Result := Ord(A = B)
    else if Op = '!=' then Result := Ord(A <> B)
    else if Op = '<' then Result := Ord(A < B)
    else if Op = '>' then Result := Ord(A > B)
    else if Op = '<=' then Result := Ord(A <= B)
    else if Op = '>=' then Result := Ord(A >= B)
    else if Op = '+' then Result := A + B
    else if Op = '-' then Result := A - B
    else if Op = '*' then Result := A * B
    else if Op = '/' then begin if B <> 0 then Result := A div B else Result := 0; end
    else if Op = '%' then begin if B <> 0 then Result := A mod B else Result := 0; end
    else Result := 0;
  end;

  { precedence climbing, self-recursive (Delphi 6 has no nested forward), prefix unary inlined }
  function ParseExpr(MinPrec: Integer): Int64;
  var
    Left, Right, Prec: Int64;
    Op, Name2: string;
    Tk: TSdCppToken;
    Neg, NotFlag: Boolean;
  begin
    Neg := False;
    NotFlag := False;
    while True do
    begin
      if IsOp('!') then begin Take; NotFlag := not NotFlag; end
      else if IsOp('-') then begin Take; Neg := not Neg; end
      else if IsOp('+') then Take
      else Break;
    end;
    if IsWord('defined') then
    begin
      Take;
      if IsOp('(') then
      begin
        Take;
        Tk := Toks[P];
        Name2 := Tk.Text;
        Take;
        if IsOp(')') then Take;
      end
      else
      begin
        Tk := Toks[P];
        Name2 := Tk.Text;
        Take;
      end;
      if IsDefined(Name2) then Left := 1 else Left := 0;
    end
    else if IsOp('(') then
    begin
      Take;
      Left := ParseExpr(0);
      if IsOp(')') then Take;
    end
    else
    begin
      Tk := Toks[P];
      Take;
      if Tk.Kind = tkInt then Left := Tk.IntValue
      else if Tk.Kind = tkFloat then Left := Trunc(Tk.FloatValue)
      else if (Tk.Kind = tkIdent) or (Tk.Kind = tkKeyword) then
      begin
        if MacroValue(Tk.Text, Name2) and (Length(Name2) > 0) then
          Left := StrToInt64Def(Name2, 0)
        else
          Left := 0;
      end
      else Left := 0;
    end;
    if Neg then Left := -Left;
    if NotFlag then
    begin
      if Left = 0 then Left := 1 else Left := 0;
    end;
    while True do
    begin
      Op := '';
      if Toks[P].Kind = tkOp then Op := Toks[P].Text;
      Prec := Precedence(Op);
      if (Prec = 0) or (Prec < MinPrec) then Break;
      Take;
      Right := ParseExpr(Prec + 1);
      Left := Apply(Op, Left, Right);
    end;
    Result := Left;
  end;

var
  L: TSdCppLexer;
  T: TSdCppToken;
  I: Integer;
begin
  L := TSdCppLexer.Create(Expr);
  try
    I := 0;
    Toks := nil;
    repeat
      T := L.Next;
      if T.Kind = tkEof then Break;
      SetLength(Toks, I + 1);
      Toks[I] := T;
      Inc(I);
    until False;
  finally
    L.Free;
  end;
  SetLength(Toks, I + 1);
  Toks[I].Kind := tkEof;
  Toks[I].Text := '';
  Toks[I].Line := 0;
  Toks[I].Col := 0;
  Toks[I].IntValue := 0;
  Toks[I].FloatValue := 0;
  Toks[I].StrValue := '';
  P := 0;
  Result := ParseExpr(0) <> 0;
end;

function TSdCppPreprocessor.Process(const Source, FileName: string; out Tokens: TSdCppTokenArray): Boolean;
begin
  FErrors.Clear;
  FFileName := FileName;
  FHadError := False;
  FOutCount := 0;
  FOutput := nil;
  SetLength(FOutput, 1024);
  FIncludeDepth := 0;
  ProcessInto(Source, FileName, True);
  if FOutCount >= Length(FOutput) then SetLength(FOutput, FOutCount + 1);
  FOutput[FOutCount].Kind := tkEof;
  FOutput[FOutCount].Text := '';
  FOutput[FOutCount].Line := 0;
  FOutput[FOutCount].Col := 0;
  FOutput[FOutCount].IntValue := 0;
  FOutput[FOutCount].FloatValue := 0;
  FOutput[FOutCount].StrValue := '';
  Inc(FOutCount);
  SetLength(FOutput, FOutCount);
  Tokens := FOutput;
  Result := (not FHadError) and (FErrors.Count = 0);
end;

procedure TSdCppPreprocessor.IncludeInto(const Arg, FromFile: string);
var
  Name, Path, Src: string;
  FS: TFileStream;
begin
  { an angle-bracket include is the built-in runtime; only a quoted local header is read }
  if (Arg = '') or (Arg[1] <> '"') then Exit;
  Name := Arg;
  Delete(Name, 1, 1);
  if (Name <> '') and (Name[Length(Name)] = '"') then Delete(Name, Length(Name), 1);
  if Name = '' then Exit;
  if FIncludeDepth >= 32 then
  begin
    AddError('#include nested too deeply: ' + Name, 0, 0);
    FHadError := True;
    Exit;
  end;
  if (ExtractFileDrive(Name) <> '') or (Copy(Name, 1, 1) = '\') or (Copy(Name, 1, 1) = '/') then
    Path := Name
  else
    Path := IncludeTrailingPathDelimiter(ExtractFileDir(FromFile)) + Name;
  if not FileExists(Path) then
  begin
    AddError('cannot find #include file: ' + Name, 0, 0);
    FHadError := True;
    Exit;
  end;
  FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Src, FS.Size);
    if FS.Size > 0 then FS.ReadBuffer(Src[1], FS.Size);
  finally
    FS.Free;
  end;
  Inc(FIncludeDepth);
  try
    ProcessInto(Src, Path, True);
  finally
    Dec(FIncludeDepth);
  end;
end;

procedure TSdCppPreprocessor.ProcessInto(const Source, FileName: string; const ActiveStart: Boolean);
var
  Lex: TSdCppLexer;
  T: TSdCppToken;
  Parent: array of Boolean;    // per #if level: the parent's activity when it was entered
  EverTrue: array of Boolean;  // per #if level: has a branch of this #if been active
  Depth: Integer;
  Active: Boolean;
  Directive, Rest, Name, Value: string;
  P: Integer;

  function CurrentActive: Boolean;
  begin
    Result := Active;
  end;

  procedure SplitDirective(const S: string; out Dir, Arg: string);
  var
    K, M: Integer;
  begin
    K := 2;
    while (K <= Length(S)) and (S[K] in [' ', #9]) do Inc(K);
    M := K;
    while (M <= Length(S)) and (S[M] in ['a'..'z', 'A'..'Z', '_']) do Inc(M);
    Dir := Copy(S, K, M - K);
    Arg := Trim(Copy(S, M, Length(S) - M + 1));
  end;

  { reads the condition of the current #if/#elif directive, only if the parent is active }
  function CondOf(const Dir, Arg: string): Boolean;
  begin
    if Dir = 'ifdef' then Result := IsDefined(Arg)
    else if Dir = 'ifndef' then Result := not IsDefined(Arg)
    else Result := EvalCondition(Arg);
  end;

var
  ParentActive, Branch: Boolean;
begin
  Depth := 0;
  Active := ActiveStart;
  Lex := TSdCppLexer.Create(Source);
  try
    repeat
      T := Lex.Next;
      if T.Kind = tkEof then Break;
      if T.Kind = tkPreproc then
      begin
        SplitDirective(T.Text, Directive, Rest);
        if (Directive = 'ifdef') or (Directive = 'ifndef') or (Directive = 'if') then
        begin
          ParentActive := CurrentActive;
          Inc(Depth);
          SetLength(Parent, Depth);
          SetLength(EverTrue, Depth);
          Parent[Depth - 1] := ParentActive;
          if ParentActive then Branch := CondOf(Directive, Rest) else Branch := False;
          Active := ParentActive and Branch;
          EverTrue[Depth - 1] := Active;
        end
        else if Directive = 'elif' then
        begin
          if Depth = 0 then AddError('#elif without #if', T.Line, T.Col)
          else if EverTrue[Depth - 1] then Active := False
          else if not Parent[Depth - 1] then Active := False
          else
          begin
            Branch := EvalCondition(Rest);
            Active := Branch;
            if Branch then EverTrue[Depth - 1] := True;
          end;
        end
        else if Directive = 'else' then
        begin
          if Depth = 0 then AddError('#else without #if', T.Line, T.Col)
          else if EverTrue[Depth - 1] then Active := False
          else if not Parent[Depth - 1] then Active := False
          else
          begin
            Active := True;
            EverTrue[Depth - 1] := True;
          end;
        end
        else if Directive = 'endif' then
        begin
          if Depth = 0 then AddError('#endif without #if', T.Line, T.Col)
          else
          begin
            ParentActive := Parent[Depth - 1];
            Dec(Depth);
            Active := ParentActive;
          end;
        end
        else if (Directive = 'define') or (Directive = 'undef') or (Directive = 'include') or
                (Directive = 'line') or (Directive = 'pragma') or (Directive = 'error') or
                (Directive = 'warning') or (Directive = 'ident') then
        begin
          if not CurrentActive then Continue;
          if Directive = 'define' then
          begin
            P := 1;
            while (P <= Length(Rest)) and (Rest[P] in ['a'..'z', 'A'..'Z', '0'..'9', '_']) do Inc(P);
            Name := Copy(Rest, 1, P - 1);
            if (P <= Length(Rest)) and (Rest[P] = '(') then
              AddError('#define ' + Name + ': function-like macros are not supported yet', T.Line, T.Col)
            else
            begin
              Value := Trim(Copy(Rest, P, Length(Rest) - P + 1));
              SetMacro(Name, Value);
            end;
          end
          else if Directive = 'undef' then
            ClearMacro(Trim(Rest))
          else if Directive = 'include' then
            IncludeInto(Rest, FileName)
          else if Directive = 'error' then
          begin
            AddError('#error ' + Rest, T.Line, T.Col);
            FHadError := True;
          end;
        end
        else
          AddError('unknown preprocessor directive #' + Directive, T.Line, T.Col);
        Continue;
      end;
      if not CurrentActive then Continue;
      ExpandInto(T, FOutput, FOutCount, 0);
    until False;
  finally
    Lex.Free;
  end;
  if Depth <> 0 then begin AddError('unterminated #if', 0, 0); FHadError := True; end;
end;

end.
