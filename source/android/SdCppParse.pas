unit SdCppParse;
{ C++ front end for Android programs, F2: the parser for C++Builder 6's C++ dialect. It consumes the token
  stream SdCppPrep2 produces and builds a syntax tree (TSdAstNode). SdCppSem resolves names, overloads and
  types on this tree in F3, and SdDroidCpp lowers it to SdDroidIr for SdDroidGen.

  The tree is deliberately untyped and generic - a node is a kind, a text (an operator, a name, a literal) and
  an ordered list of children - so the parser can grow one construct at a time without a class per production.
  SdCppSem gives the nodes meaning; here they only record the shape and where it came from (line:col).

  What it parses (the subset the Android compiler accepts): namespaces (flattened), class/struct/union with a
  base list and access sections, __property, enums, typedefs, functions (declaration and definition) with
  parameters and a body, local declarations, and the statements block/if/while/do/for/switch/case/try/catch/
  return/break/continue/throw/goto/label/expression, with the C++ expression precedence ladder including the
  ternary, casts, new/delete and the postfix forms. A template, a function-like macro use or an unparsable
  construct is reported and skipped, never a crash. }

interface

uses
  SysUtils, Classes, SdCppLex2, SdCppPrep2;

type
  TSdAstKind = (
    { declarations }
    aUnit, aNamespace, aClass, aEnum, aEnumValue, aTypedef, aUsing,
    aVarDecl, aParam, aField, aFunc,
    { statements }
    aBlock, aIf, aWhile, aDo, aFor, aForInit, aSwitch, aCase, aTry, aCatch,
    aReturn, aBreak, aContinue, aThrow, aExprStmt, aLocalDecl, aGoto, aLabel, aEmpty,
    { expressions }
    aAssign, aTernary, aBinary, aUnary, aPostfix, aCall, aIndex, aMember, aNew, aDelete,
    aIdent, aInt, aFloat, aString, aChar, aBool, aThis, aCast, aExprList, aInitList);

  TSdAstNode = class
  public
    Kind: TSdAstKind;
    Text: string;       // an operator, a name, a literal's decoded value, an access keyword
    Line, Col: Integer;
    Kids: TList;        // child nodes, in source order; owned
    IntValue: Int64;    // aInt / aBool
    FloatValue: Extended; // aFloat
    StrValue: string;   // a declaration's type text, or a literal's value
    OwnerName: string;  // an out-of-class definition's class ('TForm1::Button1Click'); '' otherwise
    constructor Create(AKind: TSdAstKind; const AText: string; ALine, ACol: Integer);
    destructor Destroy; override;
    function Add(AKind: TSdAstKind; const AText: string; ALine, ACol: Integer): TSdAstNode;
    procedure AddNode(Node: TSdAstNode);
    function Count: Integer;
    function Kid(Index: Integer): TSdAstNode;
  end;

  TSdCppParser = class
  private
    FStream: TSdCppTokenStream;
    FErrors: TStrings;
    FFileName: string;
    { token helpers }
    function Cur: TSdCppToken;
    function PeekTok(Offset: Integer): TSdCppToken;
    function Take: TSdCppToken;
    function IsOp(const S: string): Boolean;
    function IsKw(const S: string): Boolean;
    function AcceptOp(const S: string): Boolean;
    function AcceptKw(const S: string): Boolean;
    function ExpectOp(const S: string): Boolean;
    procedure Error(const Msg: string);
    procedure ErrorAt(const Msg: string; const Tok: TSdCppToken);
    { skipping a construct we do not parse yet }
    procedure SkipBalanced;      // assume at '{' or '(' etc.; skip to the matching closer
    procedure SkipToSemicolon;   // to the next ';' at this nesting (consumes it)
    { declarations }
    function ParseUnit: TSdAstNode;
    function ParseTopDecl: TSdAstNode;
    function ParseNamespace: TSdAstNode;
    function ParseClass: TSdAstNode;
    function ParseEnum: TSdAstNode;
    function ParseTypedef: TSdAstNode;
    function ParseUsing: TSdAstNode;
    function ParseFunctionOrVar: TSdAstNode;
    function ParseParams: TSdAstNode;   // aExprList-like list of aParam
    function ParseParamOne: TSdAstNode;
    function ParseDeclSpecs: string;    // reads type keywords/ident/const/... and returns a text summary
    function ParseDeclarator(out Name: string): Boolean;
    { a class member's operator name: 'operator' followed by an operator token, e.g. 'operator+', 'operator[]', '()' }
    function ParseOperatorName: string;
    { members inside a class body }
    procedure ParseClassBody(ClassNode: TSdAstNode);
    { statements }
    function ParseStatement: TSdAstNode;
    function ParseBlock: TSdAstNode;
    function ParseLocalDecl: TSdAstNode;
    function ParseLocalDeclBody: TSdAstNode;
    { expressions }
    function ParseExpression: TSdAstNode;
    function ParseAssignment: TSdAstNode;
    function ParseTernary: TSdAstNode;
    function ParseBinary(MinPrec: Integer): TSdAstNode;
    function ParseUnary: TSdAstNode;
    function ParsePostfix: TSdAstNode;
    function ParsePrimary: TSdAstNode;
    function ParseArgList: TSdAstNode;
    function BinPrecedence(const Op: string): Integer;
    function LooksLikeCast: Boolean;
    function LooksLikeLocalDecl: Boolean;
  public
    constructor Create(const Stream: TSdCppTokenStream; const FileName: string);
    destructor Destroy; override;
    { parse the whole unit; returns an aUnit node (never nil); errors in Errors }
    function ParseUnitRoot: TSdAstNode;
    property Errors: TStrings read FErrors;
  end;

{ a short one-line description of a node, for tests and diagnostics }
function SdAstDescribe(Node: TSdAstNode): string;

implementation

{ TSdAstNode }

constructor TSdAstNode.Create(AKind: TSdAstKind; const AText: string; ALine, ACol: Integer);
begin
  inherited Create;
  Kind := AKind;
  Text := AText;
  Line := ALine;
  Col := ACol;
  Kids := TList.Create;
end;

destructor TSdAstNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to Kids.Count - 1 do
    TSdAstNode(Kids[I]).Free;
  Kids.Free;
  inherited Destroy;
end;

function TSdAstNode.Add(AKind: TSdAstKind; const AText: string; ALine, ACol: Integer): TSdAstNode;
begin
  Result := TSdAstNode.Create(AKind, AText, ALine, ACol);
  Kids.Add(Result);
end;

procedure TSdAstNode.AddNode(Node: TSdAstNode);
begin
  if Node <> nil then Kids.Add(Node);
end;

function TSdAstNode.Count: Integer;
begin
  Result := Kids.Count;
end;

function TSdAstNode.Kid(Index: Integer): TSdAstNode;
begin
  if (Index >= 0) and (Index < Kids.Count) then Result := TSdAstNode(Kids[Index])
  else Result := nil;
end;

{ TSdCppParser }

constructor TSdCppParser.Create(const Stream: TSdCppTokenStream; const FileName: string);
begin
  inherited Create;
  FStream := Stream;
  FFileName := FileName;
  FErrors := TStringList.Create;
end;

destructor TSdCppParser.Destroy;
begin
  FErrors.Free;
  inherited Destroy;
end;

function TSdCppParser.Cur: TSdCppToken;
begin
  Result := FStream.Peek(0);
end;

function TSdCppParser.PeekTok(Offset: Integer): TSdCppToken;
begin
  Result := FStream.Peek(Offset);
end;

function TSdCppParser.Take: TSdCppToken;
begin
  Result := FStream.Next;
end;

function TSdCppParser.IsOp(const S: string): Boolean;
begin
  Result := (Cur.Kind = tkOp) and (Cur.Text = S);
end;

function TSdCppParser.IsKw(const S: string): Boolean;
begin
  Result := (Cur.Kind = tkKeyword) and (Cur.Text = S);
end;

function TSdCppParser.AcceptOp(const S: string): Boolean;
begin
  Result := IsOp(S);
  if Result then Take;
end;

function TSdCppParser.AcceptKw(const S: string): Boolean;
begin
  Result := IsKw(S);
  if Result then Take;
end;

function TSdCppParser.ExpectOp(const S: string): Boolean;
begin
  Result := IsOp(S);
  if Result then Take
  else Error('expected ''' + S + '''');
end;

procedure TSdCppParser.Error(const Msg: string);
begin
  ErrorAt(Msg, Cur);
end;

procedure TSdCppParser.ErrorAt(const Msg: string; const Tok: TSdCppToken);
begin
  FErrors.Add(Format('%s(%d,%d): %s', [FFileName, Tok.Line, Tok.Col, Msg]));
end;

procedure TSdCppParser.SkipBalanced;
var
  Open, Close: string;
  Depth: Integer;
begin
  if IsOp('{') then begin Open := '{'; Close := '}'; end
  else if IsOp('(') then begin Open := '('; Close := ')'; end
  else if IsOp('[') then begin Open := '['; Close := ']'; end
  else begin SkipToSemicolon; Exit; end;
  Depth := 0;
  repeat
    if Cur.Kind = tkEof then Exit;
    if IsOp(Open) then Inc(Depth)
    else if IsOp(Close) then
    begin
      Dec(Depth);
      if Depth = 0 then begin Take; Exit; end;
    end;
    Take;
  until False;
end;

procedure TSdCppParser.SkipToSemicolon;
var
  Depth: Integer;
begin
  Depth := 0;
  repeat
    if Cur.Kind = tkEof then Exit;
    if IsOp('{') or IsOp('(') or IsOp('[') then Inc(Depth)
    else if IsOp('}') or IsOp(')') or IsOp(']') then
    begin
      if Depth > 0 then Dec(Depth)
      else Exit; { an unbalanced closer ends the skip without consuming }
    end
    else if (Depth = 0) and IsOp(';') then begin Take; Exit; end;
    Take;
  until False;
end;

{ ---- declarations ---- }

function TSdCppParser.ParseUnitRoot: TSdAstNode;
begin
  Result := ParseUnit;
end;

function TSdCppParser.ParseUnit: TSdAstNode;
var
  Decl: TSdAstNode;
begin
  Result := TSdAstNode.Create(aUnit, '', 1, 1);
  while Cur.Kind <> tkEof do
  begin
    if AcceptOp(';') then Continue;
    Decl := ParseTopDecl;
    if Decl <> nil then Result.AddNode(Decl);
  end;
end;

function TSdCppParser.ParseTopDecl: TSdAstNode;
var
  T: TSdCppToken;
begin
  Result := nil;
  T := Cur;
  { a C++Builder module registration call at file scope: USEFORM("Unit1.cpp", Form1); USERES("Proj.res"); - bcc
    keywords, not C++ }
  if (Cur.Kind = tkIdent) and (SameText(Cur.Text, 'USEFORM') or SameText(Cur.Text, 'USERES')) and
     (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = '(') then
  begin
    SkipToSemicolon;
    Exit;
  end;
  if IsKw('namespace') then begin Result := ParseNamespace; Exit; end;
  if IsKw('class') or IsKw('struct') or IsKw('union') then begin Result := ParseClass; Exit; end;
  if IsKw('enum') then begin Result := ParseEnum; Exit; end;
  if IsKw('typedef') then begin Result := ParseTypedef; Exit; end;
  if IsKw('using') then begin Result := ParseUsing; Exit; end;
  if IsKw('template') then
  begin
    Error('templates are not supported on Android yet');
    Take; { template }
    if IsOp('<') then SkipBalanced;
    { skip the following declaration too, up to its ; or its balanced body }
    if IsOp('{') then SkipBalanced else SkipToSemicolon;
    Result := nil;
    Exit;
  end;
  if IsKw('extern') then
  begin
    Take;
    if Cur.Kind = tkString then Take; { extern "C" }
    { the declaration it introduces follows: a prototype, or a global's extern declaration whose definition is
      elsewhere (a merged translation unit) - a plain declaration }
  end;
  Result := ParseFunctionOrVar;
end;

function TSdCppParser.ParseNamespace: TSdAstNode;
var
  Name: string;
begin
  Take; { namespace }
  Name := '';
  if Cur.Kind = tkIdent then begin Name := Cur.Text; Take; end;
  Result := TSdAstNode.Create(aNamespace, Name, Cur.Line, Cur.Col);
  if IsOp('{') then
  begin
    Take;
    while (Cur.Kind <> tkEof) and not IsOp('}') do
    begin
      if AcceptOp(';') then Continue;
      Result.AddNode(ParseTopDecl);
    end;
    ExpectOp('}');
  end
  else
    SkipToSemicolon; { a namespace alias or using }
end;

function TSdCppParser.ParseDeclSpecs: string;
var
  Parts, Inner: string;
  Depth: Integer;
begin
  Parts := '';
  { type and qualifier keywords/identifiers up to the declarator }
  while (Cur.Kind = tkKeyword) or (Cur.Kind = tkIdent) do
  begin
    { a calling-convention keyword is not part of the type: void __fastcall Button1Click(...) is a void function }
    if (Cur.Kind = tkKeyword) and (SameText(Cur.Text, '__fastcall') or SameText(Cur.Text, '__cdecl') or
       SameText(Cur.Text, '__stdcall') or SameText(Cur.Text, '__pascal') or SameText(Cur.Text, '__usercall')) then
    begin
      Take;
      Continue;
    end;
    { Set<X> / DynamicArray<X>: the inner type's text is kept; the semantic pass gives the type the form the runtime
      has (a set in an int, a dynamic array a Java array) }
    if (Cur.Kind = tkIdent) and (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = '<') and
       (SameText(Cur.Text, 'Set') or SameText(Cur.Text, 'DynamicArray')) then
    begin
      Inner := Cur.Text + '<';
      Take;                              { the type name }
      Take;                              { '<' }
      Depth := 1;
      while (Cur.Kind <> tkEof) and (Depth > 0) do
      begin
        if IsOp('<') then
        begin
          Inc(Depth);
          Inner := Inner + '<';
        end
        else if IsOp('>') then
        begin
          Dec(Depth);
          if Depth > 0 then Inner := Inner + '>';
        end
        else if IsOp('*') or IsOp('&') then Inner := Trim(Inner) + Cur.Text
        else if Inner = '' then Inner := Cur.Text
        else if Copy(Inner, Length(Inner), 1) = '<' then Inner := Inner + Cur.Text
        else Inner := Inner + ' ' + Cur.Text;
        Take;
      end;
      Parts := Parts + Inner + '> ';
      Continue;
    end;
    if Cur.Kind = tkKeyword then
    begin
      if (Cur.Text = 'class') or (Cur.Text = 'struct') or (Cur.Text = 'union') or
         (Cur.Text = 'enum') or (Cur.Text = 'namespace') or (Cur.Text = 'typedef') or
         (Cur.Text = 'operator') then Break;
    end;
    { stop when the next token would start a declarator: ident followed by ( or :: or < handled loosely }
    if (Cur.Kind = tkIdent) and (PeekTok(1).Kind = tkOp) and
       ((PeekTok(1).Text = '(') or (PeekTok(1).Text = '=') or (PeekTok(1).Text = ';') or
        (PeekTok(1).Text = ',') or (PeekTok(1).Text = '::') or (PeekTok(1).Text = '[')) then
      Break;
    { the name before a ')' (the last parameter) or at the end of a cast: it is the declarator, not the type }
    if (Cur.Kind = tkIdent) and (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = ')') then
      Break;
    if (Cur.Kind = tkIdent) and (PeekTok(1).Kind = tkIdent) then
    begin
      { "unsigned int x" - keep going; but "TForm1 f" the second ident is the name }
      Parts := Parts + Cur.Text + ' ';
      Take;
      Continue;
    end;
    Parts := Parts + Cur.Text + ' ';
    Take;
    if (Cur.Kind = tkOp) and ((Cur.Text = '*') or (Cur.Text = '&')) then
    begin
      Parts := Parts + Cur.Text;
      Take;
    end;
  end;
  Result := Trim(Parts);
end;

function TSdCppParser.ParseDeclarator(out Name: string): Boolean;
begin
  Result := False;
  Name := '';
  { an optional pointer/reference prefix }
  while IsOp('*') or IsOp('&') do Take;
  if Cur.Kind = tkIdent then
  begin
    Name := Cur.Text;
    Take;
    { a qualified name Owner::Name (an out-of-class definition): kept whole here; ParseFunctionOrVar moves the owner
      into OwnerName and leaves the method's own name }
    while IsOp('::') and (PeekTok(1).Kind = tkIdent) do
    begin
      Take;
      Name := Name + '::' + Cur.Text;
      Take;
    end;
    Result := True;
  end;
end;

function TSdCppParser.ParseOperatorName: string;
var
  T: TSdCppToken;
begin
  Result := '';
  if not IsKw('operator') then Exit;
  Take; { 'operator' }
  if IsOp('[') then begin Take; AcceptOp(']'); Result := '[]'; Exit; end;
  if IsOp('(') then begin Take; AcceptOp(')'); Result := '()'; Exit; end;
  T := Cur;
  if T.Kind = tkOp then begin Result := T.Text; Take; end;
end;

function TSdCppParser.ParseParams: TSdAstNode;
begin
  Result := TSdAstNode.Create(aExprList, 'params', Cur.Line, Cur.Col);
  ExpectOp('(');
  if IsOp(')') then begin Take; Exit; end;
  if IsKw('void') and (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = ')') then
  begin
    Take; Take; Exit;
  end;
  repeat
    if Cur.Kind = tkEof then Break;
    Result.AddNode(ParseParamOne);
    if not AcceptOp(',') then Break;
  until False;
  ExpectOp(')');
end;

function TSdCppParser.ParseParamOne: TSdAstNode;
var
  Name: string;
  Specs: string;
begin
  Specs := ParseDeclSpecs;
  ParseDeclarator(Name);
  { a default value: skip its tokens up to , or ) at depth 0 }
  Result := TSdAstNode.Create(aParam, Name, Cur.Line, Cur.Col);
  Result.Text := Name;
  Result.StrValue := Specs;   // the parameter's type, for the descriptor
  Result.IntValue := 0;
  if IsOp('=') then
  begin
    Take;
    { keep the default value as a child expression when it parses }
    Result.AddNode(ParseAssignment);
  end;
end;

function TSdCppParser.ParseFunctionOrVar: TSdAstNode;
var
  Specs: string;
  Name: string;
  OwnerNm: string;
  P: Integer;
  HasName: Boolean;
  T: TSdCppToken;
  IsFunc: Boolean;
begin
  T := Cur;
  Specs := ParseDeclSpecs;
  HasName := ParseDeclarator(Name);
  if not HasName then
  begin
    { a global operator definition ('V operator+(V a, V b)') has no declarator name: it is not supported yet - say so,
      and skip the function (its params and body) instead of losing what follows it }
    if (Cur.Kind = tkKeyword) and SameText(Cur.Text, 'operator') then
    begin
      Error('a global operator definition is not supported on Android yet (make it a member operator)');
      Take;                                   { operator }
      if IsOp('[') or IsOp('(') then SkipBalanced
      else if Cur.Kind = tkOp then Take;
      if IsOp('<') then SkipBalanced;
      if IsOp('(') then SkipBalanced;
      if IsKw('const') then Take;
      if IsOp('{') then SkipBalanced
      else SkipToSemicolon;
    end
    else
      SkipToSemicolon;
    Result := nil;
    Exit;
  end;
  IsFunc := IsOp('(');
  if IsFunc then
  begin
    { an out-of-class definition TForm1::Button1Click: OwnerName = the class, Name = the method }
    OwnerNm := '';
    P := Pos('::', Name);
    while P > 0 do
    begin
      OwnerNm := Copy(Name, 1, P - 1);
      Delete(Name, 1, P + 1);
      P := Pos('::', Name);
    end;
    Result := TSdAstNode.Create(aFunc, Name, T.Line, T.Col);
    Result.OwnerName := OwnerNm;
    Result.StrValue := Specs;   // the return type
    Result.AddNode(ParseParams);
    if IsKw('const') then begin Take; Result.IntValue := Result.IntValue or 1; end; { a const member function }
    if IsOp('=') and (PeekTok(1).Kind = tkInt) and (PeekTok(1).IntValue = 0) then
    begin Take; Take; Result.IntValue := Result.IntValue or 2; end; { a pure-virtual '= 0' }
    { trailing qualifiers / throw() / initializer list: skip to body or ; }
    if IsOp(':') and not IsOp('::') then
    begin
      { a constructor initializer list: skip to '{' }
      while (Cur.Kind <> tkEof) and not IsOp('{') and not IsOp(';') do Take;
    end;
    if IsOp('{') then
      Result.AddNode(ParseBlock)
    else
      AcceptOp(';');
    Exit;
  end;
  { a variable / field declaration; it may declare several with commas }
  Result := TSdAstNode.Create(aVarDecl, Name, T.Line, T.Col);
  Result.StrValue := Specs;   // the declared type
  if IsOp('=') or IsOp('(') then
  begin
    if IsOp('=') then
    begin
      Take;
      Result.AddNode(ParseAssignment);
    end
    else
      Result.AddNode(ParseArgList);
  end;
  if IsOp('[') then
  begin
    { a static array bound - not supported: report it, do not silently treat the variable as a scalar }
    Error('static arrays are not supported on Android yet');
    SkipBalanced;
  end;
  while IsOp(',') do
  begin
    Take;
    ParseDeclarator(Name);
    if IsOp('=') then begin Take; Result.AddNode(ParseAssignment); end;
  end;
  AcceptOp(';');
  if Specs = '' then ; { type text not kept yet }
end;

function TSdCppParser.ParseEnum: TSdAstNode;
var
  Name: string;
  Val: TSdAstNode;
begin
  Take; { enum }
  if IsKw('class') or IsKw('struct') then Take;
  Name := '';
  if Cur.Kind = tkIdent then begin Name := Cur.Text; Take; end;
  Result := TSdAstNode.Create(aEnum, Name, Cur.Line, Cur.Col);
  if IsOp(':') then
  begin
    { the underlying type }
    Take;
    ParseDeclSpecs;
  end;
  if IsOp('{') then
  begin
    Take;
    while (Cur.Kind <> tkEof) and not IsOp('}') do
    begin
      if Cur.Kind = tkIdent then
      begin
        Val := Result.Add(aEnumValue, Cur.Text, Cur.Line, Cur.Col);
        Take;
        if IsOp('=') then
        begin
          Take;
          Val.AddNode(ParseAssignment);
        end;
      end
      else
        Take;
      if not AcceptOp(',') then Break;
    end;
    ExpectOp('}');
  end;
  AcceptOp(';');
end;

function TSdCppParser.ParseTypedef: TSdAstNode;
begin
  Take; { typedef }
  Result := TSdAstNode.Create(aTypedef, '', Cur.Line, Cur.Col);
  SkipToSemicolon;
end;

function TSdCppParser.ParseUsing: TSdAstNode;
begin
  Take; { using }
  Result := TSdAstNode.Create(aUsing, '', Cur.Line, Cur.Col);
  SkipToSemicolon;
end;

function TSdCppParser.ParseClass: TSdAstNode;
var
  Name, Kw: string;
  Base, Access: string;
  Depth: Integer;
begin
  Kw := Cur.Text; { class, struct or union: a struct's and a union's values are copied, a class's are references }
  Take; { class/struct/union }
  Name := '';
  if Cur.Kind = tkIdent then begin Name := Cur.Text; Take; end;
  Result := TSdAstNode.Create(aClass, Name, Cur.Line, Cur.Col);
  Result.StrValue := Kw;
  { base list: : [access] [virtual] Name, ... }
  if IsOp(':') then
  begin
    Take;
    Depth := 0;
    repeat
      Access := '';
      if IsKw('public') or IsKw('protected') or IsKw('private') then
      begin
        Access := Cur.Text;
        Take;
      end;
      AcceptKw('virtual');
      Base := '';
      if Cur.Kind = tkIdent then
      begin
        Base := Cur.Text;
        Take;
        while IsOp('::') and (PeekTok(1).Kind = tkIdent) do begin Take; Base := Cur.Text; Take; end;
        { template args on a base: skip <...> }
        if IsOp('<') then SkipBalanced;
        Result.Add(aClass, Base, Cur.Line, Cur.Col).Text := 'base:' + Access + ':' + Base;
      end;
      if not AcceptOp(',') then Break;
    until False;
  end;
  if IsOp('{') then
  begin
    Take;
    ParseClassBody(Result);
    ExpectOp('}');
  end;
  AcceptOp(';');
end;

procedure TSdCppParser.ParseClassBody(ClassNode: TSdAstNode);
var
  M: TSdAstNode;
  Access, Specs, Name, OpName: string;
begin
  Access := 'private';
  while (Cur.Kind <> tkEof) and not IsOp('}') do
  begin
    if IsOp(';') then begin Take; Continue; end;
    if IsKw('public') or IsKw('protected') or IsKw('private') then
    begin
      Access := Cur.Text;
      Take;
      ExpectOp(':');
      Continue;
    end;
    if IsKw('__published') then
    begin
      Access := 'published';
      Take;
      if IsOp(':') then Take;
      Continue;
    end;
    if IsKw('class') or IsKw('struct') or IsKw('union') then
    begin
      ClassNode.AddNode(ParseClass);
      continue;
    end;
    if IsKw('enum') then begin ClassNode.AddNode(ParseEnum); continue; end;
    if IsKw('typedef') then begin ClassNode.AddNode(ParseTypedef); continue; end;
    if IsKw('template') then
    begin
      Error('templates are not supported on Android yet');
      Take;
      if IsOp('<') then SkipBalanced;
      if IsOp('{') then SkipBalanced else SkipToSemicolon;
      continue;
    end;
    { the __property declaration: Type Name = read=.. write=.. ; }
    if IsKw('__property') then
    begin
      Take;
      M := ClassNode.Add(aField, '', Cur.Line, Cur.Col);
      M.Text := 'property';
      SkipToSemicolon;
      if M.Text = '' then M.Text := 'property';
      continue;
    end;
    { a member: function or field }
    Specs := ParseDeclSpecs;
    { a destructor: '~' Name '(' params ')' then a body or ';' }
    if IsOp('~') then
    begin
      Take; { '~' }
      Name := '';
      if Cur.Kind = tkIdent then begin Name := Cur.Text; Take; end;
      M := ClassNode.Add(aFunc, '~' + Name, Cur.Line, Cur.Col);
      M.StrValue := '';
      M.AddNode(ParseParams);
      if IsOp('{') then M.AddNode(ParseBlock) else AcceptOp(';');
      continue;
    end;
    { an operator overload member: return-type 'operator' OP '(' params ')' [const] then a body or ';' }
    if IsKw('operator') then
    begin
      OpName := ParseOperatorName;
      if OpName = '' then begin SkipToSemicolon; continue; end;
      M := ClassNode.Add(aFunc, 'operator' + OpName, Cur.Line, Cur.Col);
      M.StrValue := Specs;
      M.AddNode(ParseParams);
      if IsKw('const') then begin Take; M.IntValue := M.IntValue or 1; end;
      if IsOp('=') and (PeekTok(1).Kind = tkInt) and (PeekTok(1).IntValue = 0) then
      begin Take; Take; M.IntValue := M.IntValue or 2; end;
      if IsOp(':') and not IsOp('::') then
        while (Cur.Kind <> tkEof) and not IsOp('{') and not IsOp(';') do Take;
      if IsOp('{') then M.AddNode(ParseBlock) else AcceptOp(';');
      continue;
    end;
    if ParseDeclarator(Name) then
    begin
      if IsOp('(') then
      begin
        M := ClassNode.Add(aFunc, Name, Cur.Line, Cur.Col);
        M.Text := Name;
        M.StrValue := Specs;
        M.AddNode(ParseParams);
        if IsKw('const') then begin Take; M.IntValue := M.IntValue or 1; end;
        { a pure-virtual member function: '= 0' }
        if IsOp('=') and (PeekTok(1).Kind = tkInt) and (PeekTok(1).IntValue = 0) then
        begin Take; Take; M.IntValue := M.IntValue or 2; end;
        if IsOp(':') and not IsOp('::') then
          while (Cur.Kind <> tkEof) and not IsOp('{') and not IsOp(';') do Take;
        if IsOp('{') then M.AddNode(ParseBlock) else AcceptOp(';');
      end
      else
      begin
        { one or more field declarations }
        M := ClassNode.Add(aField, Name, Cur.Line, Cur.Col);
        M.StrValue := Specs;
        if IsOp('=') then begin Take; M.AddNode(ParseAssignment); end;
        if IsOp('[') then begin Error('static arrays are not supported on Android yet'); SkipBalanced; end;
        while IsOp(',') do
        begin
          Take;
          if ParseDeclarator(Name) then ClassNode.Add(aField, Name, Cur.Line, Cur.Col).StrValue := Specs;
        end;
        AcceptOp(';');
      end;
    end
    else
    begin
      { cannot parse this member: skip its statement to avoid a loop }
      SkipToSemicolon;
      if IsOp('{') then SkipBalanced;
    end;
    if Specs = '' then ; { type text not kept yet }
  end;
end;

{ ---- statements ---- }

function TSdCppParser.ParseBlock: TSdAstNode;
begin
  Result := TSdAstNode.Create(aBlock, '', Cur.Line, Cur.Col);
  ExpectOp('{');
  while (Cur.Kind <> tkEof) and not IsOp('}') do
    Result.AddNode(ParseStatement);
  ExpectOp('}');
end;

function TSdCppParser.ParseStatement: TSdAstNode;
var
  T: TSdCppToken;
  Cond, Body, ElseBody, Init, Step: TSdAstNode;
  Name: string;
begin
  Result := nil;
  T := Cur;
  if IsOp('{') then begin Result := ParseBlock; Exit; end;
  if AcceptOp(';') then begin Result := TSdAstNode.Create(aEmpty, '', T.Line, T.Col); Exit; end;
  if IsKw('if') then
  begin
    Take;
    Result := TSdAstNode.Create(aIf, '', T.Line, T.Col);
    ExpectOp('(');
    Result.AddNode(ParseExpression);
    ExpectOp(')');
    Result.AddNode(ParseStatement);
    if AcceptKw('else') then Result.AddNode(ParseStatement);
    Exit;
  end;
  if IsKw('while') then
  begin
    Take;
    Result := TSdAstNode.Create(aWhile, '', T.Line, T.Col);
    ExpectOp('(');
    Result.AddNode(ParseExpression);
    ExpectOp(')');
    Result.AddNode(ParseStatement);
    Exit;
  end;
  if IsKw('do') then
  begin
    Take;
    Result := TSdAstNode.Create(aDo, '', T.Line, T.Col);
    Result.AddNode(ParseStatement);
    AcceptKw('while');
    ExpectOp('(');
    Result.AddNode(ParseExpression);
    ExpectOp(')');
    AcceptOp(';');
    Exit;
  end;
  if IsKw('for') then
  begin
    Take;
    Result := TSdAstNode.Create(aFor, '', T.Line, T.Col);
    ExpectOp('(');
    Init := TSdAstNode.Create(aForInit, '', T.Line, T.Col);
    if not IsOp(';') then
    begin
      { a declaration or an expression }
      if (Cur.Kind = tkKeyword) and ((Cur.Text = 'int') or (Cur.Text = 'char') or (Cur.Text = 'double') or
         (Cur.Text = 'float') or (Cur.Text = 'long') or (Cur.Text = 'short') or (Cur.Text = 'unsigned') or
         (Cur.Text = 'signed') or (Cur.Text = 'bool') or (Cur.Text = 'void') or (Cur.Text = 'wchar_t')) then
        Init.AddNode(ParseLocalDeclBody)
      else
        Init.AddNode(ParseExpression);
    end;
    ExpectOp(';');
    if not IsOp(';') then Init.AddNode(ParseExpression);
    ExpectOp(';');
    if not IsOp(')') then Init.AddNode(ParseExpression);
    ExpectOp(')');
    Result.AddNode(Init);
    Result.AddNode(ParseStatement);
    Exit;
  end;
  if IsKw('switch') then
  begin
    Take;
    Result := TSdAstNode.Create(aSwitch, '', T.Line, T.Col);
    ExpectOp('(');
    Result.AddNode(ParseExpression);
    ExpectOp(')');
    Result.AddNode(ParseStatement);
    Exit;
  end;
  if IsKw('case') then
  begin
    Take;
    Result := TSdAstNode.Create(aCase, 'case', T.Line, T.Col);
    Result.AddNode(ParseExpression);
    ExpectOp(':');
    Exit;
  end;
  if IsKw('default') then
  begin
    Take;
    Result := TSdAstNode.Create(aCase, 'default', T.Line, T.Col);
    ExpectOp(':');
    Exit;
  end;
  if IsKw('try') then
  begin
    Take;
    Result := TSdAstNode.Create(aTry, '', T.Line, T.Col);
    Result.AddNode(ParseBlock);
    while IsKw('catch') do
    begin
      Take;
      Body := Result.Add(aCatch, '', T.Line, T.Col);
      ExpectOp('(');
      { the exception declaration: its type and variable name }
      Body.StrValue := ParseDeclSpecs;
      ParseDeclarator(Name);
      Body.Text := Name;
      ExpectOp(')');
      Body.AddNode(ParseBlock);
    end;
    Exit;
  end;
  if IsKw('return') then
  begin
    Take;
    Result := TSdAstNode.Create(aReturn, '', T.Line, T.Col);
    if not IsOp(';') then Result.AddNode(ParseExpression);
    AcceptOp(';');
    Exit;
  end;
  if IsKw('break') then begin Take; AcceptOp(';'); Result := TSdAstNode.Create(aBreak, '', T.Line, T.Col); Exit; end;
  if IsKw('continue') then begin Take; AcceptOp(';'); Result := TSdAstNode.Create(aContinue, '', T.Line, T.Col); Exit; end;
  if IsKw('throw') then
  begin
    Take;
    Result := TSdAstNode.Create(aThrow, '', T.Line, T.Col);
    if not IsOp(';') then Result.AddNode(ParseExpression);
    AcceptOp(';');
    Exit;
  end;
  if IsKw('goto') then
  begin
    Take;
    Result := TSdAstNode.Create(aGoto, '', T.Line, T.Col);
    if Cur.Kind = tkIdent then begin Result.Text := Cur.Text; Take; end;
    AcceptOp(';');
    Exit;
  end;
  { a label:  Name :  (but not Name ::) }
  if (Cur.Kind = tkIdent) and (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = ':') then
  begin
    Name := Cur.Text;
    Take; Take;
    Result := TSdAstNode.Create(aLabel, Name, T.Line, T.Col);
    Exit;
  end;
  { a local declaration? It starts with a type keyword or is Ident Ident ... }
  if (Cur.Kind = tkKeyword) and ((Cur.Text = 'int') or (Cur.Text = 'char') or (Cur.Text = 'double') or
     (Cur.Text = 'float') or (Cur.Text = 'long') or (Cur.Text = 'short') or (Cur.Text = 'unsigned') or
     (Cur.Text = 'signed') or (Cur.Text = 'bool') or (Cur.Text = 'void') or (Cur.Text = 'const') or
     (Cur.Text = 'static') or (Cur.Text = 'auto') or (Cur.Text = 'register') or (Cur.Text = 'volatile') or
     (Cur.Text = 'wchar_t')) then
  begin Result := ParseLocalDecl; Exit; end;
  if (Cur.Kind = tkIdent) and LooksLikeLocalDecl then
  begin Result := ParseLocalDecl; Exit; end;
  { otherwise an expression statement }
  Result := TSdAstNode.Create(aExprStmt, '', T.Line, T.Col);
  Result.AddNode(ParseExpression);
  AcceptOp(';');
end;

function TSdCppParser.ParseLocalDeclBody: TSdAstNode;
var
  Name, Specs: string;
begin
  Result := TSdAstNode.Create(aLocalDecl, '', Cur.Line, Cur.Col);
  Specs := ParseDeclSpecs;
  Result.StrValue := Specs;
  if ParseDeclarator(Name) then
  begin
    Result.Text := Name;
    if IsOp('=') then begin Take; Result.AddNode(ParseAssignment); end
    else if IsOp('(') then Result.AddNode(ParseArgList);
    if IsOp('[') then begin Error('static arrays are not supported on Android yet'); SkipBalanced; end;
    while IsOp(',') do
    begin
      Take;
      if ParseDeclarator(Name) then Result.Add(aLocalDecl, Name, Cur.Line, Cur.Col).StrValue := Specs;
    end;
  end
  else
  begin
    { could not read a declarator: consume nothing more, let the caller expect ';' }
  end;
end;

function TSdCppParser.ParseLocalDecl: TSdAstNode;
begin
  Result := ParseLocalDeclBody;
  AcceptOp(';');
end;

{ ---- expressions ---- }

function TSdCppParser.ParseExpression: TSdAstNode;
var
  E: TSdAstNode;
begin
  Result := ParseAssignment;
  { the comma operator: collect into an aExprList }
  if IsOp(',') then
  begin
    E := TSdAstNode.Create(aExprList, 'comma', Result.Line, Result.Col);
    E.AddNode(Result);
    while AcceptOp(',') do
      E.AddNode(ParseAssignment);
    Result := E;
  end;
end;

function TSdCppParser.ParseAssignment: TSdAstNode;
var
  Left, Right: TSdAstNode;
  Op: string;
begin
  Left := ParseTernary;
  if (Cur.Kind = tkOp) and
     ((Cur.Text = '=') or (Cur.Text = '+=') or (Cur.Text = '-=') or (Cur.Text = '*=') or
      (Cur.Text = '/=') or (Cur.Text = '%=') or (Cur.Text = '&=') or (Cur.Text = '|=') or
      (Cur.Text = '^=') or (Cur.Text = '<<=') or (Cur.Text = '>>=')) then
  begin
    Op := Cur.Text;
    Take;
    Right := ParseAssignment;
    Result := TSdAstNode.Create(aAssign, Op, Left.Line, Left.Col);
    Result.AddNode(Left);
    Result.AddNode(Right);
    Exit;
  end;
  Result := Left;
end;

function TSdCppParser.ParseTernary: TSdAstNode;
var
  Cond, A, B: TSdAstNode;
begin
  Cond := ParseBinary(1);
  if IsOp('?') then
  begin
    Take;
    A := ParseAssignment;
    ExpectOp(':');
    B := ParseAssignment;
    Result := TSdAstNode.Create(aTernary, '?:', Cond.Line, Cond.Col);
    Result.AddNode(Cond);
    Result.AddNode(A);
    Result.AddNode(B);
    Exit;
  end;
  Result := Cond;
end;

function TSdCppParser.BinPrecedence(const Op: string): Integer;
begin
  if Op = '||' then Result := 1
  else if Op = '&&' then Result := 2
  else if Op = '|' then Result := 3
  else if Op = '^' then Result := 4
  else if Op = '&' then Result := 5
  else if (Op = '==') or (Op = '!=') then Result := 6
  else if (Op = '<') or (Op = '>') or (Op = '<=') or (Op = '>=') then Result := 7
  else if (Op = '<<') or (Op = '>>') then Result := 8
  else if (Op = '+') or (Op = '-') then Result := 9
  else if (Op = '*') or (Op = '/') or (Op = '%') then Result := 10
  else Result := 0;
end;

function TSdCppParser.ParseBinary(MinPrec: Integer): TSdAstNode;
var
  Left, Right: TSdAstNode;
  Op: string;
  Prec: Integer;
begin
  Left := ParseUnary;
  while True do
  begin
    Op := '';
    if Cur.Kind = tkOp then Op := Cur.Text;
    Prec := BinPrecedence(Op);
    if (Prec = 0) or (Prec < MinPrec) then Break;
    Take;
    Right := ParseBinary(Prec + 1);
    Result := TSdAstNode.Create(aBinary, Op, Left.Line, Left.Col);
    Result.AddNode(Left);
    Result.AddNode(Right);
    Left := Result;
  end;
  Result := Left;
end;

function TSdCppParser.ParseUnary: TSdAstNode;
var
  Op: string;
  T: TSdCppToken;
  Operand: TSdAstNode;
begin
  T := Cur;
  if (Cur.Kind = tkOp) and ((Cur.Text = '+') or (Cur.Text = '-') or (Cur.Text = '!') or
     (Cur.Text = '~') or (Cur.Text = '++') or (Cur.Text = '--') or (Cur.Text = '*') or (Cur.Text = '&')) then
  begin
    Op := Cur.Text;
    Take;
    Operand := ParseUnary;
    Result := TSdAstNode.Create(aUnary, Op, T.Line, T.Col);
    Result.AddNode(Operand);
    Exit;
  end;
  if IsKw('sizeof') then
  begin
    Take;
    Result := TSdAstNode.Create(aUnary, 'sizeof', T.Line, T.Col);
    if IsOp('(') then
    begin
      { could be a type or an expression; parse as an expression, the semantic pass decides }
      Take;
      Result.AddNode(ParseExpression);
      ExpectOp(')');
    end
    else
      Result.AddNode(ParseUnary);
    Exit;
  end;
  { a C-style cast: ( type ) unary - detected when '(' holds only type keywords/idents/* }
  if IsOp('(') and LooksLikeCast then
  begin
    Take;
    Result := TSdAstNode.Create(aCast, '', T.Line, T.Col);
    Result.Text := ParseDeclSpecs;
    while IsOp('*') do begin Result.Text := Result.Text + '*'; Take; end;
    ExpectOp(')');
    Result.AddNode(ParseUnary);
    Exit;
  end;
  Result := ParsePostfix;
end;

function TSdCppParser.LooksLikeLocalDecl: Boolean;
{ True when the tokens at the cursor read like "Type [:: Type](*|&)* Name ( = ; ( [ , )". The classic C
  "a * b;" ambiguity is resolved toward a declaration; for the Android subset that is the useful reading. }
var
  I: Integer;
  Next: string;
  Depth: Integer;
begin
  Result := False;
  if PeekTok(0).Kind <> tkIdent then Exit;
  { a template type name Set<...> / DynamicArray<...>: skip the angle brackets so the name after it is seen (and the
    declaration reaches ParseDeclSpecs, which reports the unsupported type) }
  if ((SameText(PeekTok(0).Text, 'Set')) or (SameText(PeekTok(0).Text, 'DynamicArray'))) and
     (PeekTok(1).Kind = tkOp) and (PeekTok(1).Text = '<') then
  begin
    I := 2;
    Depth := 0;
    while PeekTok(I).Kind <> tkEof do
    begin
      if (PeekTok(I).Kind = tkOp) and (PeekTok(I).Text = '<') then Inc(Depth)
      else if (PeekTok(I).Kind = tkOp) and (PeekTok(I).Text = '>') then
      begin
        if Depth = 0 then begin Inc(I); Break; end;
        Dec(Depth);
      end;
      Inc(I);
    end;
    if PeekTok(I).Kind = tkIdent then
    begin
      Inc(I);
      if PeekTok(I).Kind = tkOp then
      begin
        Next := PeekTok(I).Text;
        Result := (Next = '=') or (Next = ';') or (Next = '(') or (Next = '[') or (Next = ',');
      end;
    end;
    Exit;
  end;
  I := 1;
  { qualified type: Type :: Type :: ... }
  while (PeekTok(I).Kind = tkOp) and (PeekTok(I).Text = '::') and (PeekTok(I + 1).Kind = tkIdent) do Inc(I, 2);
  { pointer / reference stars }
  while (PeekTok(I).Kind = tkOp) and ((PeekTok(I).Text = '*') or (PeekTok(I).Text = '&')) do Inc(I);
  { the name }
  if PeekTok(I).Kind <> tkIdent then Exit;
  Inc(I);
  { the name must be followed by something a declarator allows }
  if PeekTok(I).Kind = tkOp then
  begin
    Next := PeekTok(I).Text;
    if (Next = '=') or (Next = ';') or (Next = '(') or (Next = '[') or (Next = ',') then
      Result := True;
  end
  else if PeekTok(I).Kind = tkEof then
    Result := False;
end;

function TSdCppParser.LooksLikeCast: Boolean;
var
  I: Integer;
  Depth: Integer;
  SawTypeWord: Boolean;
begin
  { '(' followed by type keywords/identifiers and '*', then ')' and then a primary/!/-/&/( }
  Result := False;
  Depth := 0;
  SawTypeWord := False;
  I := 0;
  repeat
    if PeekTok(I).Kind = tkEof then Exit;
    if (PeekTok(I).Kind = tkOp) and (PeekTok(I).Text = '(') then Inc(Depth)
    else if (PeekTok(I).Kind = tkOp) and (PeekTok(I).Text = ')') then
    begin
      Dec(Depth);
      if Depth = 0 then
      begin
        { the token after ')' must start a unary expression }
        Result := SawTypeWord and
          ((PeekTok(I + 1).Kind in [tkIdent, tkInt, tkFloat, tkString, tkChar]) or
           ((PeekTok(I + 1).Kind = tkKeyword) and (PeekTok(I + 1).Text = 'this')) or
           ((PeekTok(I + 1).Kind = tkOp) and
            ((PeekTok(I + 1).Text = '(') or (PeekTok(I + 1).Text = '!') or
             (PeekTok(I + 1).Text = '-') or (PeekTok(I + 1).Text = '&') or (PeekTok(I + 1).Text = '*'))));
        Exit;
      end;
    end
    else if (PeekTok(I).Kind = tkKeyword) and
            ((PeekTok(I).Text = 'int') or (PeekTok(I).Text = 'char') or (PeekTok(I).Text = 'double') or
             (PeekTok(I).Text = 'float') or (PeekTok(I).Text = 'long') or (PeekTok(I).Text = 'short') or
             (PeekTok(I).Text = 'unsigned') or (PeekTok(I).Text = 'signed') or (PeekTok(I).Text = 'bool') or
             (PeekTok(I).Text = 'void') or (PeekTok(I).Text = 'const')) then
      SawTypeWord := True
    else if PeekTok(I).Kind = tkIdent then
      SawTypeWord := True
    else if (PeekTok(I).Kind = tkOp) and ((PeekTok(I).Text = '*') or (PeekTok(I).Text = '&')) then
      { pointer/reference in the cast }
    else
      Exit;
    Inc(I);
  until False;
end;

function TSdCppParser.ParsePostfix: TSdAstNode;
var
  E, Args: TSdAstNode;
  Name: string;
  T: TSdCppToken;
begin
  E := ParsePrimary;
  while True do
  begin
    T := Cur;
    if IsOp('(') then
    begin
      Args := ParseArgList;
      Result := TSdAstNode.Create(aCall, '', E.Line, E.Col);
      Result.AddNode(E);
      Result.AddNode(Args);
      E := Result;
    end
    else if IsOp('[') then
    begin
      Take;
      Result := TSdAstNode.Create(aIndex, '', E.Line, E.Col);
      Result.AddNode(E);
      Result.AddNode(ParseExpression);
      ExpectOp(']');
      E := Result;
    end
    else if IsOp('.') or IsOp('->') then
    begin
      Name := Cur.Text;
      Take;
      Result := TSdAstNode.Create(aMember, Name, E.Line, E.Col);
      Result.AddNode(E);
      if Cur.Kind = tkIdent then
      begin
        Result.Text := Name + Cur.Text;
        Take;
      end;
      E := Result;
    end
    else if IsOp('::') then
    begin
      Take;
      if Cur.Kind = tkIdent then Take;
    end
    else if IsOp('++') or IsOp('--') then
    begin
      Result := TSdAstNode.Create(aPostfix, Cur.Text, E.Line, E.Col);
      Take;
      Result.AddNode(E);
      E := Result;
    end
    else
      Break;
  end;
  Result := E;
end;

function TSdCppParser.ParseArgList: TSdAstNode;
begin
  Result := TSdAstNode.Create(aExprList, 'args', Cur.Line, Cur.Col);
  ExpectOp('(');
  if IsOp(')') then begin Take; Exit; end;
  repeat
    if Cur.Kind = tkEof then Break;
    Result.AddNode(ParseAssignment);
    if not AcceptOp(',') then Break;
  until False;
  ExpectOp(')');
end;

function TSdCppParser.ParsePrimary: TSdAstNode;
var
  T: TSdCppToken;
begin
  T := Cur;
  if IsOp('(') then
  begin
    Take;
    Result := ParseExpression;
    ExpectOp(')');
    Exit;
  end;
  if IsKw('new') then
  begin
    Take;
    Result := TSdAstNode.Create(aNew, '', T.Line, T.Col);
    if IsOp('(') then SkipBalanced; { placement }
    { the type: identifiers/keywords, ::, * & - read past a '(' so TForm1() is the type and its args }
    Result.Text := '';
    while (Cur.Kind in [tkIdent, tkKeyword]) or IsOp('::') or IsOp('*') or IsOp('&') do
    begin
      Result.Text := Result.Text + Cur.Text;
      Take;
    end;
    if IsOp('(') then Result.AddNode(ParseArgList);
    if IsOp('[') then SkipBalanced;
    Exit;
  end;
  if IsKw('delete') then
  begin
    Take;
    Result := TSdAstNode.Create(aDelete, '', T.Line, T.Col);
    if IsOp('[') then Take;
    Result.AddNode(ParseUnary);
    Exit;
  end;
  if IsKw('__classid') then
  begin
    { __classid(TForm1): a class reference - carried as an aIdent of the class name marked by StrValue, for
      Application->CreateForm to lower (the class literal is not a general metaclass value here) }
    Take;
    Result := TSdAstNode.Create(aIdent, '', T.Line, T.Col);
    Result.StrValue := '__classid';
    if IsOp('(') then
    begin
      Take;
      while (Cur.Kind in [tkIdent, tkKeyword]) or IsOp('::') do
      begin
        if IsOp('::') then Take
        else begin Result.Text := Cur.Text; Take; end;
      end;
      ExpectOp(')');
    end;
    Exit;
  end;
  if IsKw('this') then begin Take; Result := TSdAstNode.Create(aThis, 'this', T.Line, T.Col); Exit; end;
  if (IsKw('true')) or (IsKw('false')) then
  begin
    Result := TSdAstNode.Create(aBool, Cur.Text, T.Line, T.Col);
    if Cur.Text = 'true' then Result.IntValue := 1 else Result.IntValue := 0;
    Take;
    Exit;
  end;
  if Cur.Kind = tkIdent then
  begin
    Result := TSdAstNode.Create(aIdent, Cur.Text, T.Line, T.Col);
    Take;
    Exit;
  end;
  if Cur.Kind = tkInt then
  begin
    Result := TSdAstNode.Create(aInt, Cur.Text, T.Line, T.Col);
    Result.IntValue := Cur.IntValue;
    Take;
    Exit;
  end;
  if Cur.Kind = tkFloat then
  begin
    Result := TSdAstNode.Create(aFloat, Cur.Text, T.Line, T.Col);
    Result.FloatValue := Cur.FloatValue;
    Take;
    Exit;
  end;
  if Cur.Kind = tkString then
  begin
    Result := TSdAstNode.Create(aString, Cur.StrValue, T.Line, T.Col);
    Take;
    Exit;
  end;
  if Cur.Kind = tkChar then
  begin
    Result := TSdAstNode.Create(aChar, Cur.StrValue, T.Line, T.Col);
    Take;
    Exit;
  end;
  { a type keyword in an expression: a cast-less type (e.g. as an argument) - report and move on }
  if Cur.Kind = tkKeyword then
  begin
    Result := TSdAstNode.Create(aIdent, Cur.Text, T.Line, T.Col);
    Take;
    Exit;
  end;
  Error('an expression was expected');
  Result := TSdAstNode.Create(aIdent, '<error>', T.Line, T.Col);
  if Cur.Kind <> tkEof then Take;
end;

function SdAstDescribe(Node: TSdAstNode): string;
const
  Names: array[TSdAstKind] of string = (
    'Unit','Namespace','Class','Enum','EnumValue','Typedef','Using',
    'VarDecl','Param','Field','Func',
    'Block','If','While','Do','For','ForInit','Switch','Case','Try','Catch',
    'Return','Break','Continue','Throw','ExprStmt','LocalDecl','Goto','Label','Empty',
    'Assign','Ternary','Binary','Unary','Postfix','Call','Index','Member','New','Delete',
    'Ident','Int','Float','String','Char','Bool','This','Cast','ExprList','InitList');
begin
  Result := Names[Node.Kind];
  if Node.Text <> '' then Result := Result + '(' + Node.Text + ')';
end;

end.
