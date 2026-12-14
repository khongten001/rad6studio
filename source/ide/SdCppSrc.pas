{**********************************************************}
{                                                          }
{     RAD Studio                                          }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdCppSrc;

{ RAD Studio - the C++ side of the form designer: a form unit's header and
  source are edited as text, the way the Pascal side (SdFormSrc) edits a unit.

  The header declares the form class with its components in __published and its
  event handlers; the source defines the handlers. The functions here change
  one of them and give the whole text back, so a caller writes the file (or the
  editor page) only when the text changed. }

interface

uses
  Classes;

{ the header with "#include <HeaderName>" (after the last include, once); HeaderName is
  "Chart.hpp" - or "Ccalendr.h" for a unit that has only a .h (CppHeaderName) }
function CppAddInclude(const Header, HeaderName: string): string;

{ the name a unit's header is included by: "Unit.hpp" when a folder of Dirs holds Unit.hpp,
  "Unit.h" when only a .h of it is there (C++Builder's sample components - TCCalendar,
  TCColorGrid, TCGauge, TCDirectoryOutline - are C++ units, whose interface is a .h), else
  "Unit.hpp" }
function CppHeaderName(const UnitName: string; Dirs: TStrings): string;

{ the includes of Header but a unit's .hpp that Dirs has no .hpp of and a .h of is included
  by that .h: "#include <Cgrid.hpp>" -> "#include <Cgrid.h>" - what an earlier version
  wrote for a sample component }
function CppFixIncludes(const Header: string; Dirs: TStrings): string;

{ the form class a header declares: "class TForm1 : public TForm" -> TForm1 }
function CppClassOf(const Header: string): string;

{ "  TButton *Button1;" after __published (once) }
function CppAddField(const Header, TypeName, Name: string): string;
{ the line declaring *Name removed }
function CppRemoveField(const Header, Name: string): string;
{ "*OldName;" -> "*NewName;" }
function CppRenameField(const Header, OldName, NewName: string): string;

{ "Name(" in the text: a method of the header or the source }
function CppHasMethod(const Text, Name: string): Boolean;
{ "  void __fastcall Name(Params);" after __published (once) }
function CppAddDecl(const Header, Name, Params: string): string;
{ the implementation appended to the source (once): the class's method with an empty body }
function CppAddBody(const Source, ClassName, Name, Params: string): string;
{ Name( -> NewName( in every method (header and source) }
function CppRenameMethod(const Text, OldName, NewName: string): string;
{ OldClass -> NewClass (header and source) }
function CppRenameClass(const Text, OldClass, NewClass: string): string;

{ the 1-based line of "Class::Name(" in the source, 0 when it is not there }
function CppMethodLine(const Source, ClassName, Name: string): Integer;

{ where the caret goes in the body of "Class::Name(" in Source: the first line
  between the body's braces, at its indentation - or, on the braces' line itself,
  after the opening brace. A body with no text at all between its braces gets a
  blank line with a Tab before the closing brace, and the caret goes on it, as
  Delphi opens a handler's empty body. Source changes only in that empty case.
  False: no such method, or its body's "{" }
function CppGoToMethodBody(var Source: string; const ClassName, Name: string;
  out Line, Col: Integer): Boolean;

{ the value of a .bpr macro: <NAME value="..."> }
function CppMacroValue(const Text, Name: string): string;
{ the .bpr text with the macro's value replaced (the macro is made when it is
  not there) }
function CppSetMacro(const Text, Name, Value: string): string;

{ the value of "Application->Title = "...";" in a C++Builder project's main source (the
  project source); '' when the program does not set it }
function CppGetAppProp(const Source, Prop: string): string;
{ that source with "Application->Prop = "..."" changed, or the line added after
  Application->Initialize(); Value '' takes the line away }
function CppSetAppProp(const Source, Prop, Value: string): string;

{ the forms the program creates at start ("Application->CreateForm(__classid(TForm1), &Form1);"):
  their class names (TForm1) and variables (Form1), in the order it creates them }
procedure CppGetCreateForms(const Source: string; ClassNames, VarNames: TStrings);
{ that source with its Application->CreateForm lines replaced by these, in this order,
  after Application->Initialize(); }
function CppSetCreateForms(const Source: string; ClassNames, VarNames: TStrings): string;

{ a Delphi parameter list ("Sender: TObject; X: Integer") as C++ declares it
  ("TObject *Sender, int X") - the Object Inspector's handlers are written so }
function CppParamsFromDelphi(const Params: string): string;
{ the header's __fastcall methods whose parameters are Params (C++ text), Proc
  called with each name - the events the Object Inspector offers }
procedure CppEnumMethods(const Header, Params: string; Proc: TGetStrProc);

implementation

uses
  SysUtils;

function EolOf(const Text: string): string;
begin
  if Pos(#13#10, Text) > 0 then Result := #13#10 else Result := #10;
end;

{ the position just after the line that holds P }
function AfterLine(const Text: string; P: Integer): Integer;
begin
  while (P <= Length(Text)) and (Text[P] <> #10) do Inc(P);
  if P > Length(Text) then Result := Length(Text) + 1 else Result := P + 1;
end;

function CppClassOf(const Header: string): string;
var
  P, Q: Integer;
begin
  Result := '';
  P := Pos('CLASS ', UpperCase(Header));
  if P = 0 then Exit;
  Inc(P, Length('class '));
  while (P <= Length(Header)) and (Header[P] = ' ') do Inc(P);
  Q := P;
  while (Q <= Length(Header)) and (Header[Q] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(Q);
  Result := Copy(Header, P, Q - P);
end;

function CppAddInclude(const Header, HeaderName: string): string;
var
  L: TStringList;
  I, At: Integer;
begin
  Result := Header;
  if (HeaderName = '') or
    (Pos(LowerCase('<' + HeaderName + '>'), LowerCase(Header)) > 0) then Exit;
  L := TStringList.Create;
  try
    L.Text := Header;
    At := -1;
    for I := 0 to L.Count - 1 do
      if Pos('#include', L[I]) = 1 then At := I;
    { after the last #include, or first when the text has none yet (an empty header stays valid: Insert(0)) }
    if At < 0 then
      L.Insert(0, '#include <' + HeaderName + '>')
    else
      L.Insert(At + 1, '#include <' + HeaderName + '>');
    Result := L.Text;
  finally
    L.Free;
  end;
end;

{ a file Name ('Cgrid.h') in one of Dirs }
function CppFileInDirs(const Name: string; Dirs: TStrings): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (Name = '') or (Dirs = nil) then Exit;
  for I := 0 to Dirs.Count - 1 do
    if FileExists(IncludeTrailingPathDelimiter(Dirs[I]) + Name) then
    begin
      Result := True;
      Exit;
    end;
end;

function CppHeaderName(const UnitName: string; Dirs: TStrings): string;
begin
  if UnitName = '' then
  begin
    Result := '';
    Exit;
  end;
  Result := UnitName + '.hpp';
  if CppFileInDirs(Result, Dirs) then Exit;
  if CppFileInDirs(UnitName + '.h', Dirs) then Result := UnitName + '.h';
end;

{ Line with an #include of a .hpp changed to the unit's .h when only that is in Dirs }
function CppFixIncludeLine(const Line: string; Dirs: TStrings): string;
var
  P, Q: Integer;
  Opening, Closing: Char;
  Name, Base: string;
begin
  Result := Line;
  P := Pos('#include', Line);
  if P = 0 then Exit;
  Inc(P, Length('#include'));
  while (P <= Length(Line)) and (Line[P] in [' ', #9]) do Inc(P);
  if P > Length(Line) then Exit;
  Opening := Line[P];
  if Opening = '<' then Closing := '>' else
    if Opening = '"' then Closing := '"' else Exit;
  Q := P + 1;
  while (Q <= Length(Line)) and (Line[Q] <> Closing) do Inc(Q);
  if Q > Length(Line) then Exit;
  Name := Copy(Line, P + 1, Q - P - 1);
  if (Name = '') or (Pos('\', Name) > 0) or (Pos('/', Name) > 0) then Exit;
  if not SameText(ExtractFileExt(Name), '.hpp') then Exit;
  if CppFileInDirs(Name, Dirs) then Exit;
  Base := ChangeFileExt(Name, '');
  if not CppFileInDirs(Base + '.h', Dirs) then Exit;
  Result := Copy(Line, 1, P) + Base + '.h' + Copy(Line, Q, MaxInt);
end;

function CppFixIncludes(const Header: string; Dirs: TStrings): string;
var
  P, E: Integer;
  Line: string;
begin
  Result := '';
  if (Dirs = nil) or (Dirs.Count = 0) then
  begin
    Result := Header;
    Exit;
  end;
  P := 1;
  while P <= Length(Header) do
  begin
    E := P;
    while (E <= Length(Header)) and (Header[E] <> #10) do Inc(E);
    Line := Copy(Header, P, E - P);
    Result := Result + CppFixIncludeLine(Line, Dirs);
    if E <= Length(Header) then
    begin
      Result := Result + #10;
      Inc(E);
    end;
    P := E;
  end;
end;

function CppAddField(const Header, TypeName, Name: string): string;
var
  P: Integer;
  Line: string;
begin
  Result := Header;
  if (Name = '') or (Pos('*' + Name + ';', Header) > 0) then Exit;
  Line := '  ' + TypeName + ' *' + Name + ';' + EolOf(Header);
  P := Pos('__PUBLISHED:', UpperCase(Header));
  if P > 0 then
  begin
    P := AfterLine(Header, P);
    Result := Copy(Header, 1, P - 1) + Line + Copy(Header, P, MaxInt);
  end
  else
  begin
    { a header without __published: the field goes before the class's end }
    P := Pos(#10 + '};', Header);
    if P > 0 then
      Result := Copy(Header, 1, P) + Line + Copy(Header, P + 1, MaxInt);
  end;
end;

function CppRemoveField(const Header, Name: string): string;
var
  Lines: TStringList;
  I: Integer;
  Needle: string;
begin
  Needle := '*' + LowerCase(Name) + ';';
  Lines := TStringList.Create;
  try
    Lines.Text := Header;
    for I := Lines.Count - 1 downto 0 do
      if Pos(Needle, LowerCase(Lines[I])) > 0 then Lines.Delete(I);
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

function CppRenameField(const Header, OldName, NewName: string): string;
begin
  Result := StringReplace(Header, '*' + OldName + ';', '*' + NewName + ';', []);
end;

function CppHasMethod(const Text, Name: string): Boolean;
begin
  Result := Pos(Name + '(', Text) > 0;
end;

function CppAddDecl(const Header, Name, Params: string): string;
var
  P: Integer;
  Line: string;
begin
  Result := Header;
  if CppHasMethod(Header, Name) then Exit;
  Line := '  void __fastcall ' + Name + '(' + Params + ');' + EolOf(Header);
  P := Pos('__PUBLISHED:', UpperCase(Header));
  if P > 0 then
  begin
    P := AfterLine(Header, P);
    Result := Copy(Header, 1, P - 1) + Line + Copy(Header, P, MaxInt);
  end;
end;

function CppAddBody(const Source, ClassName, Name, Params: string): string;
var
  Eol: string;
begin
  Result := Source;
  if CppHasMethod(Source, ClassName + '::' + Name) then Exit;
  Eol := EolOf(Source);
  Result := Source + Eol +
    'void __fastcall ' + ClassName + '::' + Name + '(' + Params + ')' + Eol +
    '{' + Eol + '}' + Eol;
end;

function CppRenameMethod(const Text, OldName, NewName: string): string;
begin
  Result := StringReplace(Text, OldName + '(', NewName + '(', [rfReplaceAll]);
end;

function CppRenameClass(const Text, OldClass, NewClass: string): string;
begin
  Result := StringReplace(Text, OldClass, NewClass, [rfReplaceAll]);
end;

function CppMethodLine(const Source, ClassName, Name: string): Integer;
var
  P, I: Integer;
  Needle: string;
begin
  Result := 0;
  Needle := LowerCase(ClassName + '::' + Name + '(');
  P := Pos(Needle, LowerCase(Source));
  if P = 0 then Exit;
  Result := 1;
  for I := 1 to P - 1 do
    if Source[I] = #10 then Inc(Result);
end;

{ 1-based line of offset Ofs in Source }
function CppLineOf(const Source: string; Ofs: Integer): Integer;
var
  I: Integer;
begin
  Result := 1;
  for I := 1 to Ofs - 1 do
    if Source[I] = #10 then Inc(Result);
end;

{ offset of the first character of the line that holds Ofs }
function CppLineStart(const Source: string; Ofs: Integer): Integer;
begin
  Result := Ofs;
  while (Result > 1) and (Source[Result - 1] <> #10) do Dec(Result);
end;

{ offset of the line's end: its #13, #10, or Length(Source) + 1 }
function CppLineEnd(const Source: string; Ofs: Integer): Integer;
begin
  Result := Ofs;
  while (Result <= Length(Source)) and not (Source[Result] in [#13, #10]) do Inc(Result);
end;

{ the brace that closes the one at Open - braces in strings, character literals and
  comments do not count }
function CppClosingBrace(const Source: string; Open: Integer; out Close: Integer): Boolean;
var
  I, Depth: Integer;
  Quote: Char;
begin
  Result := False;
  Close := 0;
  Depth := 0;
  I := Open;
  while I <= Length(Source) do
  begin
    case Source[I] of
      '/':
        if (I < Length(Source)) and (Source[I + 1] = '/') then
        begin
          while (I <= Length(Source)) and not (Source[I] in [#13, #10]) do Inc(I);
          Continue;
        end
        else if (I < Length(Source)) and (Source[I + 1] = '*') then
        begin
          Inc(I, 2);
          while (I < Length(Source)) and
            not ((Source[I] = '*') and (Source[I + 1] = '/')) do Inc(I);
          Inc(I, 2);
          Continue;
        end;
      '"', '''':
        begin
          Quote := Source[I];
          Inc(I);
          while (I <= Length(Source)) and (Source[I] <> Quote) do
          begin
            if Source[I] = '\' then Inc(I);
            Inc(I);
          end;
        end;
      '{':
        Inc(Depth);
      '}':
        begin
          Dec(Depth);
          if Depth = 0 then
          begin
            Close := I;
            Result := True;
            Exit;
          end;
        end;
    end;
    Inc(I);
  end;
end;

function CppGoToMethodBody(var Source: string; const ClassName, Name: string;
  out Line, Col: Integer): Boolean;
var
  P, B, C, LS, LE, Q, E, IndentLen, PrevStart, PrevEnd: Integer;
  Needle, EOL, Inner, Indent: string;
begin
  Line := 0;
  Col := 0;
  Result := False;
  Needle := LowerCase(ClassName + '::' + Name + '(');
  P := Pos(Needle, LowerCase(Source));
  if P = 0 then Exit;
  { the body's opening brace, after the signature, and the one that closes it }
  B := P;
  while (B <= Length(Source)) and (Source[B] <> '{') do Inc(B);
  if (B > Length(Source)) or not CppClosingBrace(Source, B, C) then Exit;
  { the opening brace's line indentation }
  LS := CppLineStart(Source, B);
  IndentLen := 0;
  while (LS + IndentLen < B) and (Source[LS + IndentLen] in [' ', #9]) do Inc(IndentLen);
  Indent := Copy(Source, LS, IndentLen);
  Inner := Copy(Source, B + 1, C - B - 1);
  if Trim(Inner) <> '' then
  begin
    { the body has text: its first line - on the brace's line, its first statement }
    LE := CppLineEnd(Source, B);
    Q := B + 1;
    while (Q < LE) and (Source[Q] in [' ', #9]) do Inc(Q);
    if Q < LE then
    begin
      Line := CppLineOf(Source, Q);
      Col := Q - CppLineStart(Source, Q) + 1;
      Result := True;
      Exit;
    end;
    { ... else the line after the opening brace, at its indentation }
    Q := LE;
    if (Q <= Length(Source)) and (Source[Q] = #13) then Inc(Q);
    if (Q <= Length(Source)) and (Source[Q] = #10) then Inc(Q);
    if Q > Length(Source) then Exit;
    Line := CppLineOf(Source, Q);
    E := CppLineEnd(Source, Q);
    P := Q;
    while (P < E) and (Source[P] in [' ', #9]) do Inc(P);
    if P >= E then
      { a blank line: the statement indentation }
      Col := B - LS + 3
    else
      Col := P - Q + 1;
    Result := True;
    Exit;
  end;
  { nothing between the braces: a blank line with a Tab, as Delphi opens a handler's
    empty body }
  EOL := EolOf(Source);
  if CppLineOf(Source, B) = CppLineOf(Source, C) then
  begin
    { the braces on one line: each goes on a line of its own, the Tab between them }
    Delete(Source, B + 1, C - B - 1);
    Insert(EOL + #9 + EOL + Indent, Source, B + 1);
    Line := CppLineOf(Source, B) + 1;
    Col := Length(Indent) + 2;
    Result := True;
    Exit;
  end;
  { the line before the closing brace takes the Tab when it is blank; otherwise a new
    line with the Tab goes before that brace - a second double click finds it }
  Q := CppLineStart(Source, C);
  PrevEnd := Q;
  if (PrevEnd > 1) and (Source[PrevEnd - 1] = #10) then Dec(PrevEnd);
  if (PrevEnd > 1) and (Source[PrevEnd - 1] = #13) then Dec(PrevEnd);
  PrevStart := CppLineStart(Source, PrevEnd);
  if (PrevStart > B) and (Trim(Copy(Source, PrevStart, PrevEnd - PrevStart)) = '') then
  begin
    Delete(Source, PrevStart, PrevEnd - PrevStart);
    Insert(Indent + #9, Source, PrevStart);
    Line := CppLineOf(Source, PrevStart);
  end
  else
  begin
    Insert(Indent + #9 + EOL, Source, Q);
    Line := CppLineOf(Source, Q);
  end;
  Col := Length(Indent) + 2;
  Result := True;
end;

function CppMacroValue(const Text, Name: string): string;
var
  P, Q: Integer;
begin
  Result := '';
  P := Pos(UpperCase('<' + Name + ' value="'), UpperCase(Text));
  if P = 0 then Exit;
  Inc(P, Length(Name) + 9);
  Q := P;
  while (Q <= Length(Text)) and (Text[Q] <> '"') do Inc(Q);
  Result := Copy(Text, P, Q - P);
end;

function CppSetMacro(const Text, Name, Value: string): string;
var
  P, Q: Integer;
  Tag: string;
begin
  Result := Text;
  P := Pos(UpperCase('<' + Name + ' value="'), UpperCase(Text));
  if P = 0 then
  begin
    { a macro the file has not: after <MACROS> }
    P := Pos(UpperCase('<MACROS>'), UpperCase(Text));
    if P = 0 then Exit;
    Inc(P, Length('<MACROS>'));
    Tag := EolOf(Text) + '    <' + Name + ' value="' + Value + '"/>';
    Result := Copy(Text, 1, P - 1) + Tag + Copy(Text, P, MaxInt);
    Exit;
  end;
  Inc(P, Length(Name) + 9);
  Q := P;
  while (Q <= Length(Text)) and (Text[Q] <> '"') do Inc(Q);
  Result := Copy(Text, 1, P - 1) + Value + Copy(Text, Q, MaxInt);
end;

{ the C++ type of a Delphi parameter type: the event parameters are classes
  (pointers), enumerations and numbers }
function CppTypeOf(const DelphiType: string): string;
var
  T: string;
begin
  T := Trim(DelphiType);
  if SameText(T, 'Integer') or SameText(T, 'LongInt') then Result := 'int'
  else if SameText(T, 'Cardinal') or SameText(T, 'LongWord') or SameText(T, 'DWORD') then Result := 'unsigned'
  else if SameText(T, 'Boolean') or SameText(T, 'LongBool') or SameText(T, 'Bool') then Result := 'bool'
  else if SameText(T, 'Char') or SameText(T, 'AnsiChar') then Result := 'char'
  else if SameText(T, 'Byte') then Result := 'unsigned char'
  else if SameText(T, 'Word') then Result := 'unsigned short'
  else if SameText(T, 'SmallInt') or SameText(T, 'ShortInt') then Result := 'short'
  else if SameText(T, 'Single') then Result := 'float'
  else if SameText(T, 'Double') then Result := 'double'
  else if SameText(T, 'Extended') then Result := 'long double'
  else if SameText(T, 'string') or SameText(T, 'AnsiString') or SameText(T, 'WideString') then Result := T
  else if SameText(T, 'Pointer') then Result := 'void *'
  else Result := T;
end;

function CppParamsFromDelphi(const Params: string): string;
var
  I, P: Integer;
  Cur, Part, Name, Typ, Modifier: string;

  { one parameter of the Delphi list }
  procedure AddPart(const APart: string);
  var
    S: string;
  begin
    S := Trim(APart);
    if S = '' then Exit;
    Modifier := '';
    if Pos('CONST ', UpperCase(S)) = 1 then
    begin
      Modifier := 'const ';
      Delete(S, 1, 6);
      S := Trim(S);
    end;
    Name := S;
    P := Pos(':', Name);
    if P = 0 then
    begin
      { untyped (a var or out parameter): passed by address }
      Typ := 'void *';
      if Result <> '' then Result := Result + ', ';
      Result := Result + Modifier + Typ + Trim(Name);
      Exit;
    end;
    Typ := CppTypeOf(Copy(Name, P + 1, MaxInt));
    Name := Trim(Copy(Name, 1, P - 1));
    if Result <> '' then Result := Result + ', ';
    if Typ = 'void *' then Result := Result + Modifier + Typ + Name
    else if SameText(Typ, 'TObject') then Result := Result + Modifier + Typ + ' *' + Name
    else Result := Result + Modifier + Typ + ' ' + Name;
  end;

begin
  Result := '';
  Cur := '';
  { split at ';' by hand: TStrings.DelimitedText takes spaces for delimiters too }
  for I := 1 to Length(Params) + 1 do
  begin
    if (I > Length(Params)) or (Params[I] = ';') then
    begin
      AddPart(Trim(Cur));
      Cur := '';
    end
    else
      Cur := Cur + Params[I];
  end;
end;

procedure CppEnumMethods(const Header, Params: string; Proc: TGetStrProc);
var
  I, J, K, L: Integer;
  Name, PList, Cls: string;

  function Norm(const S: string): string;
  begin
    Result := LowerCase(Trim(S));
    while Pos('  ', Result) > 0 do Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
    while Pos(' ,', Result) > 0 do Result := StringReplace(Result, ' ,', ',', [rfReplaceAll]);
    while Pos(', ', Result) > 0 do Result := StringReplace(Result, ', ', ',', [rfReplaceAll]);
  end;

begin
  Cls := LowerCase(CppClassOf(Header));
  I := 1;
  while I <= Length(Header) do
  begin
    if Copy(Header, I, 11) = '__fastcall ' then
    begin
      J := I + 11;
      while (J <= Length(Header)) and (Header[J] = ' ') do Inc(J);
      K := J;
      while (K <= Length(Header)) and (Header[K] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(K);
      Name := Copy(Header, J, K - J);
      while (K <= Length(Header)) and (Header[K] = ' ') do Inc(K);
      if (Name <> '') and (K <= Length(Header)) and (Header[K] = '(') then
      begin
        L := K + 1;
        while (L <= Length(Header)) and (Header[L] <> ')') do Inc(L);
        PList := Copy(Header, K + 1, L - K - 1);
        { the constructor is not a handler }
        if (LowerCase(Name) <> Cls) and (Norm(PList) = Norm(Params)) then Proc(Name);
        I := L;
      end
      else
        I := K;
    end
    else
      Inc(I);
  end;
end;

{ ---- a C++Builder project's main source: the application's title and help file, the forms the
  program creates at start ---- }

function CppEol(const S: string): string;
begin
  if Pos(#13#10, S) > 0 then Result := #13#10 else Result := #10;
end;

function CppIndent(const Line: string): string;
begin
  Result := Copy(Line, 1, Length(Line) - Length(TrimLeft(Line)));
end;

function CppTextOfLines(L: TStringList; const Eol: string): string;
begin
  if Eol = #10 then Result := StringReplace(L.Text, #13#10, #10, [rfReplaceAll])
  else Result := L.Text;
end;

{ Line names "Application->Name" (the character after it is not a letter or a digit) }
function CppIsAppLine(const Line, Name: string): Boolean;
var
  S: string;
  C: Char;
begin
  Result := False;
  S := Trim(Line);
  if (Length(S) <= Length(Name)) or (CompareText(Copy(S, 1, Length(Name)), Name) <> 0) then Exit;
  C := S[Length(Name) + 1];
  Result := not (C in ['A'..'Z', 'a'..'z', '0'..'9', '_']);
end;

function CppGetAppProp(const Source, Prop: string): string;
var
  L: TStringList;
  I, K: Integer;
  S, Name: string;
begin
  Result := '';
  Name := 'Application->' + Prop;
  L := TStringList.Create;
  try
    L.Text := Source;
    for I := 0 to L.Count - 1 do
    begin
      if not CppIsAppLine(L[I], Name) then Continue;
      S := Trim(Copy(Trim(L[I]), Length(Name) + 1, MaxInt));
      if (S = '') or (S[1] <> '=') then Continue;
      S := Trim(Copy(S, 2, MaxInt));
      if (S = '') or (S[1] <> '"') then Continue;
      S := Copy(S, 2, MaxInt);
      K := Pos('"', S);
      if K > 0 then Result := Copy(S, 1, K - 1);
      Exit;
    end;
  finally
    L.Free;
  end;
end;

function CppSetAppProp(const Source, Prop, Value: string): string;
var
  L: TStringList;
  I, Ins: Integer;
  Name, Eol, Indent: string;
begin
  Eol := CppEol(Source);
  Name := 'Application->' + Prop;
  Result := Source;
  L := TStringList.Create;
  try
    L.Text := Source;
    Ins := -1;
    for I := 0 to L.Count - 1 do
    begin
      if (Ins < 0) and (Pos('Application->Initialize()', L[I]) > 0) then Ins := I + 1;
      if not CppIsAppLine(L[I], Name) then Continue;
      if Value = '' then
      begin
        L.Delete(I);
        Result := CppTextOfLines(L, Eol);
        Exit;
      end;
      L[I] := CppIndent(L[I]) + Name + ' = "' + Value + '";';
      Result := CppTextOfLines(L, Eol);
      Exit;
    end;
    if Value <> '' then
    begin
      if Ins < 0 then Ins := L.Count;
      if Ins > 0 then Indent := CppIndent(L[Ins - 1]) else Indent := '        ';
      L.Insert(Ins, Indent + Name + ' = "' + Value + '";');
      Result := CppTextOfLines(L, Eol);
    end;
  finally
    L.Free;
  end;
end;

procedure CppGetCreateForms(const Source: string; ClassNames, VarNames: TStrings);
const
  Open = 'Application->CreateForm(';
var
  L: TStringList;
  I, P, Q: Integer;
  S, Cls, Rest: string;
begin
  ClassNames.Clear;
  VarNames.Clear;
  L := TStringList.Create;
  try
    L.Text := Source;
    for I := 0 to L.Count - 1 do
    begin
      S := Trim(L[I]);
      if (Length(S) <= Length(Open)) or (CompareText(Copy(S, 1, Length(Open)), Open) <> 0) then Continue;
      P := Pos('__classid(', S);
      if P = 0 then Continue;
      Inc(P, Length('__classid('));
      Rest := Copy(S, P, MaxInt);
      Q := Pos(')', Rest);
      if Q = 0 then Continue;
      Cls := Trim(Copy(Rest, 1, Q - 1));
      Rest := Copy(Rest, Q + 1, MaxInt);
      P := Pos('&', Rest);
      if P = 0 then Continue;
      Rest := Copy(Rest, P + 1, MaxInt);
      Q := Pos(')', Rest);
      if Q = 0 then Continue;
      ClassNames.Add(Cls);
      VarNames.Add(Trim(Copy(Rest, 1, Q - 1)));
    end;
  finally
    L.Free;
  end;
end;

function CppSetCreateForms(const Source: string; ClassNames, VarNames: TStrings): string;
const
  Open = 'Application->CreateForm(';
var
  L: TStringList;
  I, Ins, N: Integer;
  Eol, Indent, S: string;
begin
  Eol := CppEol(Source);
  Result := Source;
  L := TStringList.Create;
  try
    L.Text := Source;
    Ins := -1;
    Indent := '';
    for I := 0 to L.Count - 1 do
    begin
      if (Ins < 0) and (Pos('Application->Initialize()', L[I]) > 0) then Ins := I + 1;
      S := Trim(L[I]);
      if (Length(S) > Length(Open)) and (CompareText(Copy(S, 1, Length(Open)), Open) = 0) then
      begin
        if Ins < 0 then Ins := I;
        if Indent = '' then Indent := CppIndent(L[I]);
      end;
    end;
    { the creates go where the first one was, else after Application->Initialize() }
    if Ins < 0 then Exit;
    for I := L.Count - 1 downto 0 do
    begin
      S := Trim(L[I]);
      if (Length(S) > Length(Open)) and (CompareText(Copy(S, 1, Length(Open)), Open) = 0) then
      begin
        if I < Ins then Dec(Ins);
        L.Delete(I);
      end;
    end;
    if Indent = '' then
    begin
      if Ins > 0 then Indent := CppIndent(L[Ins - 1]) else Indent := '        ';
    end;
    N := ClassNames.Count;
    if VarNames.Count < N then N := VarNames.Count;
    for I := 0 to N - 1 do
      L.Insert(Ins + I, Indent + 'Application->CreateForm(__classid(' + ClassNames[I] +
        '), &' + VarNames[I] + ');');
    Result := CppTextOfLines(L, Eol);
  finally
    L.Free;
  end;
end;

end.