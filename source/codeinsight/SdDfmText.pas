{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdDfmText;

{ D6 Studio - a form's text read as its objects and their properties, each part with its place in the text (0-based
  offsets), without the VCL's streaming: the renames that follow into the forms (SdRefactor.DfmRename) and Search |
  Find in Forms / Replace in Forms (SdFormQuery) read and change form text through this one reader. A value is kept
  as it is written; a string's text is decoded on request (quoted parts and #nnnn codes, joined by +). A collection's
  items give their properties to the object that holds the collection, under the collection's name
  (Columns.Width), with the item's index. }

interface

uses
  Classes;

type
  TDfmObjKind = (dokObject, dokInherited, dokInline);
  TDfmValueKind = (dvkName, dvkNumber, dvkString, dvkSet, dvkList, dvkCollection, dvkBinary, dvkOther);

  TDfmObject = class;

  TDfmProp = class
  public
    Owner: TDfmObject;
    Path: string;                // its name as written (Font.Name), a collection item's under the collection's
    Item: Integer;               // the collection item's index; -1: a property of the object itself
    Line: Integer;               // 1-based
    LineStart: Integer;          // the start of its line
    NameStart: Integer;
    ValueStart, ValueEnd: Integer;   // its value's text, ValueEnd excluded
    NextLine: Integer;           // the start of the line after its value's last line
    Kind: TDfmValueKind;
    Raw: string;                 // the value's text as written
    { the value: a string's text in UTF-8, a list's or a collection's text as written, another value as written }
    function Value: string;
  end;

  TDfmObject = class
  public
    Parent: TDfmObject;
    Kind: TDfmObjKind;
    Name, ClassName: string;     // Name '' when the header has none
    Line: Integer;               // 1-based, its header's
    LineStart: Integer;          // its header's line
    NameStart, ClassStart: Integer;   // -1 when not there
    EndLine: Integer;            // the start of the line of its end
    NextLine: Integer;           // the start of the line after its end
    InFrame: Boolean;            // a component of a frame placed on the form (inside an inline object)
    Indent: Integer;             // its header's indentation
    Props: TList;                // TDfmProp, in the text's order
    Children: TList;             // TDfmObject
    constructor Create;
    destructor Destroy; override;
    { its property Path (no collection item's); nil: not set }
    function FindProp(const APath: string): TDfmProp;
  end;

  TDfmText = class
  private
    FText: string;
    FLineStarts: array of Integer;
    FRoot: TDfmObject;
    FObjects: TList;
    FProps: TList;
    FValid: Boolean;
    FErrorLine: Integer;
    procedure Parse;
  public
    constructor Create(const AText: string);
    destructor Destroy; override;
    { the line (1-based) of an offset }
    function LineOf(Ofs: Integer): Integer;
    { the object whose header, properties or end lie on Line - the innermost; nil: none }
    function ObjectAtLine(Line: Integer): TDfmObject;
    { the component Name of the form (not one of a placed frame's); nil: none }
    function FindObject(const Name: string): TDfmObject;
    property Text: string read FText;
    property Root: TDfmObject read FRoot;
    property Objects: TList read FObjects;     // every object, root first, in the text's order
    property Props: TList read FProps;         // every property, in the text's order
    property Valid: Boolean read FValid;       // the whole text was read as form text
    property ErrorLine: Integer read FErrorLine;   // not Valid: the first line it could not read (1-based)
  end;

{ the text of a string value as form text: printable ASCII quoted, the rest as #nnnn }
function DfmQuote(const S: WideString): string;
{ a string value's text (quoted parts and #nnnn codes, joined by +) decoded }
function DfmDecode(const Raw: string): WideString;
{ a value that is a name: an identifier, or identifiers joined by dots (Form1.Button1) - a property's path too }
function DfmIsName(const S: string): Boolean;
{ the IDE's text (UTF-8) in UTF-16; text that is no UTF-8 in the system code page (a form Delphi 6 wrote) }
function DfmTextWide(const S: string): WideString;

{ the header of a form text's first object - object, inherited or inline Name: TClass, the white space before it
  skipped -: its name and class; False: none with both. Only the header is read }
function DfmObjectHeader(const DfmText: string; var ObjName, ObjClass: string): Boolean;
{ the form text with its first object's name and class made NewName: NewClass; without a header as it is }
function DfmRenameRoot(const DfmText, NewName, NewClass: string): string;
{ form text at its root: the first line, the root's properties (Names: the property's name, Texts: its lines - with
  those of a value that goes on over several lines, joined by CR LF) as they follow one another from the first line,
  at the indentation the VCL writes them (two spaces), and the rest, from the first child or the closing end on (its
  empty lines first left out, its lines joined by CR LF, without one at the end) }
procedure SplitDfmRoot(const Dfm: string; var Header: string; Names, Texts: TStrings; var Rest: string);
{ ... and back: the header, the properties' lines and the rest, each with a line break after it }
function JoinDfmRoot(const Header: string; Texts: TStrings; const Rest: string): string;
implementation

uses
  Windows, SysUtils, Utf8Mode, SdPasLex;

const
  IdChars = ['A'..'Z', 'a'..'z', '0'..'9', '_'];

{ ---------------------------------------------------------------------------- }
{ values }

function DfmIsName(const S: string): Boolean;
var
  I: Integer;
  Start: Boolean;                    // at an identifier's first character
begin
  Result := False;
  Start := True;
  for I := 1 to Length(S) do
  begin
    if Start then
    begin
      if not (S[I] in ['A'..'Z', 'a'..'z', '_']) then Exit;
      Start := False;
    end
    else if S[I] = '.' then
      Start := True
    else if not (S[I] in IdChars) then
      Exit;
  end;
  Result := (S <> '') and not Start;
end;

function DfmTextWide(const S: string): WideString;
var
  N: Integer;
begin
  if IsValidUtf8(S) then Result := UTF8Decode(S)
  else
  begin
    { a text Delphi 6 wrote: the system code page's }
    N := MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), nil, 0);
    SetLength(Result, N);
    if N > 0 then MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), PWideChar(Result), N);
  end;
end;

function DfmDecode(const Raw: string): WideString;
var
  Parts: TLiteralParts;
  I: Integer;
begin
  Result := '';
  Parts := LiteralParts(Raw);
  for I := 0 to High(Parts) do
    if Parts[I].Quoted then Result := Result + DfmTextWide(Parts[I].Text)
    else if (Parts[I].Code >= 0) and (Parts[I].Code <= $FFFF) then Result := Result + WideChar(Parts[I].Code);
end;

function DfmQuote(const S: WideString): string;
var
  I: Integer;
  InQuote: Boolean;
  C: Word;
begin
  Result := '';
  InQuote := False;
  for I := 1 to Length(S) do
  begin
    C := Ord(S[I]);
    if (C >= 32) and (C < 127) then
    begin
      if not InQuote then Result := Result + '''';
      InQuote := True;
      if C = Ord('''') then Result := Result + '''''' else Result := Result + Char(C);
    end
    else
    begin
      if InQuote then Result := Result + '''';
      InQuote := False;
      Result := Result + '#' + IntToStr(C);
    end;
  end;
  if InQuote then Result := Result + '''';
  if Result = '' then Result := '''''';
end;

{ ---------------------------------------------------------------------------- }
{ an object's header }

type
  TDfmHeader = record
    Kind: TDfmObjKind;
    Name, ClassName: string;         // Name '' when the header has none
    NameStart, ClassStart: Integer;  // 0-based; -1 when not there
  end;

{ the header at P (1-based: its keyword) - object | inherited | inline Name: TClass, or TClass alone -; P after its
  class's name. False: no such keyword at P }
function ReadHeader(const S: string; var P: Integer; out H: TDfmHeader): Boolean;
var
  L, Q, AAt: Integer;
  W, A: string;

  function Word: string;
  begin
    Q := P;
    while (P <= L) and ((S[P] in IdChars) or (S[P] = '.')) do Inc(P);
    Result := Copy(S, Q, P - Q);
  end;

  procedure SkipSpaces;
  begin
    while (P <= L) and (S[P] in [' ', #9]) do Inc(P);
  end;

begin
  L := Length(S);
  H.Name := '';
  H.ClassName := '';
  H.NameStart := -1;
  H.ClassStart := -1;
  W := LowerCase(Word);
  Result := (W = 'object') or (W = 'inherited') or (W = 'inline');
  if not Result then Exit;
  if W = 'inherited' then H.Kind := dokInherited
  else if W = 'inline' then H.Kind := dokInline
  else H.Kind := dokObject;
  SkipSpaces;
  AAt := P;
  A := Word;
  SkipSpaces;
  if (P <= L) and (S[P] = ':') then
  begin
    H.Name := A;
    H.NameStart := AAt - 1;
    Inc(P);
    SkipSpaces;
    H.ClassStart := P - 1;
    H.ClassName := Word;
  end
  else
  begin
    H.ClassName := A;
    H.ClassStart := AAt - 1;
  end;
end;

{ the first object's header of a form text: P at its keyword, after the white space before it }
function FirstHeader(const S: string; out H: TDfmHeader): Boolean;
var
  P: Integer;
begin
  P := 1;
  while (P <= Length(S)) and (S[P] in [' ', #9, #13, #10]) do Inc(P);
  Result := ReadHeader(S, P, H);
end;

{ ---------------------------------------------------------------------------- }
{ TDfmProp, TDfmObject }

function TDfmProp.Value: string;
begin
  if Kind = dvkString then Result := UTF8Encode(DfmDecode(Raw)) else Result := Raw;
end;

constructor TDfmObject.Create;
begin
  inherited Create;
  Props := TList.Create;
  Children := TList.Create;
  NameStart := -1;
  ClassStart := -1;
end;

destructor TDfmObject.Destroy;
begin
  Props.Free;                       // the properties and children belong to the TDfmText
  Children.Free;
  inherited Destroy;
end;

function TDfmObject.FindProp(const APath: string): TDfmProp;
var
  I: Integer;
begin
  for I := 0 to Props.Count - 1 do
  begin
    Result := TDfmProp(Props[I]);
    if (Result.Item < 0) and SameText(Result.Path, APath) then Exit;
  end;
  Result := nil;
end;

{ ---------------------------------------------------------------------------- }
{ TDfmText }

constructor TDfmText.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FObjects := TList.Create;
  FProps := TList.Create;
  Parse;
end;

destructor TDfmText.Destroy;
var
  I: Integer;
begin
  for I := 0 to FProps.Count - 1 do TObject(FProps[I]).Free;
  for I := 0 to FObjects.Count - 1 do TObject(FObjects[I]).Free;
  FProps.Free;
  FObjects.Free;
  inherited Destroy;
end;

function TDfmText.LineOf(Ofs: Integer): Integer;
var
  Lo, Hi, M: Integer;
begin
  Lo := 0;
  Hi := High(FLineStarts);
  while Lo < Hi do
  begin
    M := (Lo + Hi + 1) div 2;
    if FLineStarts[M] <= Ofs then Lo := M else Hi := M - 1;
  end;
  Result := Lo + 1;
end;

function TDfmText.ObjectAtLine(Line: Integer): TDfmObject;
var
  I, L: Integer;
  O: TDfmObject;
begin
  Result := nil;
  L := Length(FLineStarts);
  if (Line < 1) or (Line > L) then Exit;
  L := FLineStarts[Line - 1];
  for I := 0 to FObjects.Count - 1 do
  begin
    O := TDfmObject(FObjects[I]);
    if (O.LineStart <= L) and (L < O.NextLine) then Result := O;     // the innermost comes last
  end;
end;

function TDfmText.FindObject(const Name: string): TDfmObject;
var
  I: Integer;
begin
  for I := 0 to FObjects.Count - 1 do
  begin
    Result := TDfmObject(FObjects[I]);
    if not Result.InFrame and SameText(Result.Name, Name) then Exit;
  end;
  Result := nil;
end;

procedure TDfmText.Parse;
var
  P, L, Count: Integer;
  S: string;

  function AtEnd: Boolean;
  begin
    Result := P > L;
  end;

  procedure SkipSpaces;
  begin
    while (P <= L) and (S[P] in [' ', #9]) do Inc(P);
  end;

  procedure SkipBlanks;
  begin
    while (P <= L) and (S[P] in [' ', #9, #13, #10]) do Inc(P);
  end;

  { the start (1-based) of the line after P's }
  function LineAfter(Q: Integer): Integer;
  begin
    while (Q <= L) and not (S[Q] in [#13, #10]) do Inc(Q);
    if (Q <= L) and (S[Q] = #13) then Inc(Q);
    if (Q <= L) and (S[Q] = #10) then Inc(Q);
    Result := Q;
  end;

  function LineStartAt(Q: Integer): Integer;
  begin
    while (Q > 1) and not (S[Q - 1] in [#13, #10]) do Dec(Q);
    Result := Q;
  end;

  { the word at P (an identifier with dots), P after it }
  function ReadWord: string;
  var
    Q: Integer;
  begin
    Q := P;
    while (P <= L) and ((S[P] in IdChars) or (S[P] = '.')) do Inc(P);
    Result := Copy(S, Q, P - Q);
  end;

  function PeekWord: string;
  var
    Q: Integer;
  begin
    Q := P;
    Result := ReadWord;
    P := Q;
  end;

  procedure SkipString;
  begin
    while P <= L do
    begin
      if S[P] = '''' then
      begin
        Inc(P);
        while P <= L do
          if S[P] = '''' then
          begin
            if (P < L) and (S[P + 1] = '''') then Inc(P, 2)
            else
            begin
              Inc(P);
              Break;
            end;
          end
          else if S[P] in [#13, #10] then Break      // an unclosed string ends with its line
          else Inc(P);
      end
      else if S[P] = '#' then
      begin
        Inc(P);
        if (P <= L) and (S[P] = '$') then Inc(P);
        while (P <= L) and (S[P] in ['0'..'9', 'A'..'F', 'a'..'f']) do Inc(P);
      end
      else
        Break;
      { the next part after a + (on this line or the next) }
      SkipSpaces;
      if (P <= L) and (S[P] = '+') then
      begin
        Inc(P);
        SkipBlanks;
      end
      else if not ((P <= L) and (S[P] in ['''', '#'])) then
        Break;
    end;
  end;

  procedure SkipTo(C: Char);
  begin
    while (P <= L) and (S[P] <> C) do
      if S[P] = '''' then SkipString else Inc(P);
    if P <= L then Inc(P);
  end;

  procedure Invalid(Q: Integer);
  begin
    if FValid then FErrorLine := LineOf(Q - 1);
    FValid := False;
  end;

  procedure ReadProp(O: TDfmObject; const Prefix: string; Item: Integer); forward;

  { a value at P; P after it }
  function ReadValue(O: TDfmObject; const Path: string; InList: Boolean): TDfmValueKind;
  var
    Q, N: Integer;
    W: string;
  begin
    if AtEnd then
    begin
      Result := dvkOther;
      Exit;
    end;
    case S[P] of
      '''', '#':
        begin
          Result := dvkString;
          SkipString;
        end;
      '(':
        begin
          Result := dvkList;
          Inc(P);
          repeat
            SkipBlanks;
            if AtEnd then Break;
            if S[P] = ')' then
            begin
              Inc(P);
              Break;
            end;
            Q := P;
            ReadValue(nil, '', True);
            if P = Q then Inc(P);
          until False;
        end;
      '[':
        begin
          Result := dvkSet;
          SkipTo(']');
        end;
      '{':
        begin
          Result := dvkBinary;
          SkipTo('}');
        end;
      '<':
        begin
          Result := dvkCollection;
          Inc(P);
          N := 0;
          repeat
            SkipBlanks;
            if AtEnd then Break;
            if S[P] = '>' then
            begin
              Inc(P);
              Break;
            end;
            W := LowerCase(PeekWord);
            if W <> 'item' then
            begin
              Invalid(P);
              P := LineAfter(P);              // not form text: go on after the line
              Continue;
            end;
            ReadWord;
            repeat
              SkipBlanks;
              if AtEnd then Break;
              W := LowerCase(PeekWord);
              if W = 'end' then
              begin
                ReadWord;
                Break;
              end;
              if W = '' then
              begin
                if S[P] = '>' then Break;     // the collection's end after an item without its end
                Invalid(P);
                P := LineAfter(P);
                Continue;
              end;
              Q := P;
              if O <> nil then ReadProp(O, Path + '.', N)
              else ReadProp(nil, '', N);
              if P = Q then P := LineAfter(P);
            until False;
            Inc(N);
          until False;
        end;
    else
      { a name, a number, an identifier of a constant: up to the line's end - in a list up to a space or its end }
      Q := P;
      while (P <= L) and not (S[P] in [#13, #10]) and not (InList and (S[P] in [' ', #9, ')'])) do Inc(P);
      while (P > Q) and (S[P - 1] in [' ', #9]) do Dec(P);
      W := Copy(S, Q, P - Q);
      if DfmIsName(W) then Result := dvkName
      else if (W <> '') and (W[1] in ['0'..'9', '-', '+', '$']) then Result := dvkNumber
      else Result := dvkOther;
    end;
  end;

  { Name = value at P; with an owner it becomes one of its properties }
  procedure ReadProp(O: TDfmObject; const Prefix: string; Item: Integer);
  var
    Pr: TDfmProp;
    NameAt, VA: Integer;
    Name: string;
    K: TDfmValueKind;
  begin
    NameAt := P;
    Name := ReadWord;
    SkipSpaces;
    if (Name = '') or AtEnd or (S[P] <> '=') then
    begin
      Invalid(NameAt);
      P := LineAfter(NameAt);
      Exit;
    end;
    Inc(P);
    SkipBlanks;                     // a long value begins on the next line
    VA := P;
    K := ReadValue(O, Prefix + Name, False);
    if O = nil then Exit;
    Pr := TDfmProp.Create;
    Pr.Owner := O;
    Pr.Path := Prefix + Name;
    Pr.Item := Item;
    Pr.NameStart := NameAt - 1;
    Pr.LineStart := LineStartAt(NameAt) - 1;
    Pr.ValueStart := VA - 1;
    Pr.ValueEnd := P - 1;
    Pr.NextLine := LineAfter(P) - 1;
    Pr.Kind := K;
    Pr.Raw := Copy(S, VA, P - VA);
    Pr.Line := LineOf(Pr.NameStart);
    O.Props.Add(Pr);
    FProps.Add(Pr);
  end;

  { object | inherited | inline Name: TClass [n] ... end at P }
  function ReadObject(Parent: TDfmObject): TDfmObject;
  var
    W: string;
    Q: Integer;
    H: TDfmHeader;
  begin
    Result := TDfmObject.Create;
    FObjects.Add(Result);
    Result.Parent := Parent;
    Result.LineStart := LineStartAt(P) - 1;
    Result.Indent := P - 1 - Result.LineStart;
    Result.Line := LineOf(Result.LineStart);
    ReadHeader(S, P, H);
    Result.Kind := H.Kind;
    Result.Name := H.Name;
    Result.ClassName := H.ClassName;
    Result.NameStart := H.NameStart;
    Result.ClassStart := H.ClassStart;
    Result.InFrame := (Parent <> nil) and ((Parent.Kind = dokInline) or Parent.InFrame);
    if Parent <> nil then Parent.Children.Add(Result);
    P := LineAfter(P);
    repeat
      SkipBlanks;
      if AtEnd then
      begin
        Invalid(L);
        Result.EndLine := L;
        Result.NextLine := L;
        Exit;
      end;
      W := LowerCase(PeekWord);
      if (W = 'object') or (W = 'inherited') or (W = 'inline') then
        ReadObject(Result)
      else if W = 'end' then
      begin
        Result.EndLine := LineStartAt(P) - 1;
        ReadWord;
        Result.NextLine := LineAfter(P) - 1;      // what follows end on its line is read too, as the VCL reads it
        Exit;
      end
      else
      begin
        Q := P;
        ReadProp(Result, '', -1);
        if P = Q then P := LineAfter(P);
      end;
    until False;
  end;

var
  I: Integer;
begin
  S := FText;
  L := Length(S);
  { the lines' starts }
  Count := 1;
  for I := 1 to L do
    if (S[I] = #10) or ((S[I] = #13) and ((I = L) or (S[I + 1] <> #10))) then Inc(Count);
  SetLength(FLineStarts, Count);
  FLineStarts[0] := 0;
  Count := 1;
  for I := 1 to L do
    if (S[I] = #10) or ((S[I] = #13) and ((I = L) or (S[I + 1] <> #10))) then
    begin
      FLineStarts[Count] := I;
      Inc(Count);
    end;
  FValid := True;
  P := 1;
  SkipBlanks;
  if AtEnd then
  begin
    FValid := False;
    Exit;
  end;
  if not (LowerCase(PeekWord) = 'object') and not (LowerCase(PeekWord) = 'inherited') and
    not (LowerCase(PeekWord) = 'inline') then
  begin
    Invalid(P);
    Exit;
  end;
  FRoot := ReadObject(nil);
  if P <= L then
  begin
    SkipBlanks;
    if P <= L then Invalid(P);
  end;
end;

{ ---------------------------------------------------------------------------- }
{ the root of a form text }

function DfmObjectHeader(const DfmText: string; var ObjName, ObjClass: string): Boolean;
var
  H: TDfmHeader;
begin
  Result := FirstHeader(DfmText, H) and (H.Name <> '') and (H.ClassName <> '');
  if Result then
  begin
    ObjName := H.Name;
    ObjClass := H.ClassName;
  end;
end;

function DfmRenameRoot(const DfmText, NewName, NewClass: string): string;
var
  H: TDfmHeader;
  A: Integer;
begin
  Result := DfmText;
  if not FirstHeader(DfmText, H) or (H.ClassStart < 0) then Exit;
  A := H.NameStart;
  if A < 0 then A := H.ClassStart;
  Result := Copy(DfmText, 1, A) + NewName + ': ' + NewClass +
    Copy(DfmText, H.ClassStart + Length(H.ClassName) + 1, MaxInt);
end;

procedure SplitDfmRoot(const Dfm: string; var Header: string; Names, Texts: TStrings; var Rest: string);
var
  D: TDfmText;
  Len, P, E, I: Integer;
  Pr: TDfmProp;

  { the text A .. B - 1 (0-based) with its line breaks made CR LF, without the last one }
  function Lines(A, B: Integer): string;
  var
    Q: Integer;
  begin
    Result := '';
    Q := A + 1;
    while Q <= B do
    begin
      if Dfm[Q] in [#13, #10] then
      begin
        if (Dfm[Q] = #13) and (Q < B) and (Dfm[Q + 1] = #10) then Inc(Q);
        if Q < B then Result := Result + #13#10;
      end
      else
        Result := Result + Dfm[Q];
      Inc(Q);
    end;
  end;

begin
  Header := '';
  Rest := '';
  Len := Length(Dfm);
  { the text ends at a #0, as TStrings reads it }
  E := Pos(#0, Dfm);
  if E > 0 then Len := E - 1;
  if Len = 0 then Exit;
  P := 1;
  while (P <= Len) and not (Dfm[P] in [#13, #10]) do Inc(P);
  Header := Copy(Dfm, 1, P - 1);
  if (P <= Len) and (Dfm[P] = #13) then Inc(P);
  if (P <= Len) and (Dfm[P] = #10) then Inc(P);
  { P: 1-based, the line after the header }
  D := TDfmText.Create(Copy(Dfm, 1, Len));
  try
    if D.Root <> nil then
      for I := 0 to D.Root.Props.Count - 1 do
      begin
        Pr := TDfmProp(D.Root.Props[I]);
        if Pr.Item >= 0 then Continue;
        { the properties that follow one another from the header on, where the VCL writes them }
        if (Pr.LineStart <> P - 1) or (Pr.NameStart - Pr.LineStart <> 2) then Break;
        Names.Add(Pr.Path);
        Texts.Add(Lines(Pr.LineStart, Pr.NextLine));
        P := Pr.NextLine + 1;
      end;
  finally
    D.Free;
  end;
  { the rest from P: its empty lines first left out }
  while (P <= Len) and (Dfm[P] in [#13, #10]) do Inc(P);
  Rest := Lines(P - 1, Len);
end;

function JoinDfmRoot(const Header: string; Texts: TStrings; const Rest: string): string;
var
  I: Integer;
begin
  Result := Header + #13#10;
  for I := 0 to Texts.Count - 1 do Result := Result + Texts[I] + #13#10;
  Result := Result + Rest + #13#10;
end;

end.