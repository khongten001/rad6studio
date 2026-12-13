{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdInlineCompletion;
{ What D6 Studio tells an expert's inline completion of the caret besides the lines around it (IKitStudioEditor's
  EditorContext; the decisions are the expert's): the unit's interface section, code insight's declarations of the
  names near the caret - a type's whole declaration -, the most similar lines of the other open files. A page owns a
  TSdInlineContext and tells it when its text changes; the other pages' windows of lines are kept until theirs does. }

interface

uses
  Windows, SysUtils, Classes, SdSciEdit;

type
  TCardinalArray = array of Cardinal;

  { a window of a text's lines: its first line (0-based), the hashes of the names in it, sorted, each once }
  TGhostWindow = record
    Line: Integer;
    Names: TCardinalArray;
  end;

  TSdInlineContext = class
  private
    FPage: TObject;           // the TEditorPage
    FEditor: TSciEdit;
    FVersion: Integer;        // the text's version ...
    FWinVersion: Integer;     // ... and the one FWindows were made of (-1: none)
    FWindows: array of TGhostWindow;
    procedure MakeWindows;
  public
    constructor Create(APage: TObject; AEditor: TSciEdit);
    destructor Destroy; override;
    { the page's text changed }
    procedure Modified;
    { what a request at P is told besides the lines First .. Last around it (0-based) }
    function Context(P, First, Last: Integer): string;
    { ... at the caret, with the lines a request is sent (the test channel) }
    function ContextAtCaret: string;
  end;

{ the lines a request at P is sent of Editor's text: the 150 before it, the 40 after it (0-based) }
procedure GhostWindow(Editor: TSciEdit; P: Integer; out First, Last: Integer);

implementation

uses
  Messages, SdSciDefs, SdPasLex, SdCodeInsight, SdDelphiDir, SdHash, SdEditorPage;

const
  { the windows of the other open files compared with the lines before the caret: their size and step, the most
    taken and the least likeness (the names shared of all the names of both) }
  SnippetLines = 10;
  SnippetStep = 5;
  MaxSnippets = 2;
  MinLikeness = 0.2;
  MaxPages = 10;
type
  { an open file's window found like the lines before the caret }
  TGhostSnippet = record
    Owner: TObject;   // its TSdInlineContext (nil: taken)
    Line: Integer;
    Score: Double;
  end;

var
  Contexts: TList = nil;               // every page's, for the other open files
  KeywordHashes: TCardinalArray;     // the hashes of the reserved words and of names every unit has, sorted

const
  { names of every unit that say nothing of what code is like }
  CommonNames: array[0..21] of string = ('Result', 'Self', 'Exit', 'Integer', 'Cardinal', 'Boolean', 'Byte', 'Char',
    'True', 'False', 'Inc', 'Dec', 'Length', 'Copy', 'Pos', 'Trim', 'IntToStr', 'Format', 'Create', 'Free', 'Count',
    'Sender');

{ ---------------------------------------------------------------- names }

type
  { a table of hashes sorted and searched by SdHash's QuickSort and BinaryLast (the table is the caller's array) }
  THashTable = class
  private
    FA: TCardinalArray;
    FKey: Cardinal;
    function Compare(I, J: Integer): Integer;
    procedure Swap(I, J: Integer);
    function CompareKey(Index: Integer): Integer;
  public
    procedure Sort(const A: TCardinalArray; Count: Integer);
    function Has(const A: TCardinalArray; H: Cardinal): Boolean;
  end;

var
  Hashes: THashTable = nil;

function THashTable.Compare(I, J: Integer): Integer;
begin
  if FA[I] < FA[J] then Result := -1 else if FA[I] > FA[J] then Result := 1 else Result := 0;
end;

procedure THashTable.Swap(I, J: Integer);
var
  T: Cardinal;
begin
  T := FA[I];
  FA[I] := FA[J];
  FA[J] := T;
end;

function THashTable.CompareKey(Index: Integer): Integer;
begin
  if FA[Index] < FKey then Result := -1 else if FA[Index] > FKey then Result := 1 else Result := 0;
end;

procedure THashTable.Sort(const A: TCardinalArray; Count: Integer);
begin
  FA := A;
  try
    QuickSort(0, Count - 1, Compare, Swap);
  finally
    FA := nil;
  end;
end;

function THashTable.Has(const A: TCardinalArray; H: Cardinal): Boolean;
var
  I: Integer;
begin
  FA := A;
  FKey := H;
  try
    I := BinaryLast(Length(A), CompareKey);
    Result := (I >= 0) and (A[I] = H);
  finally
    FA := nil;
  end;
end;
{ the hashes of the names in S from A to B (1-based, B included) - not reserved words, not one character -, sorted,
  each once }
function NameHashes(const S: string; A, B: Integer): TCardinalArray;
var
  I, K, N: Integer;
  H: Cardinal;
begin
  SetLength(Result, 0);
  if B > Length(S) then B := Length(S);
  if B < A then Exit;
  { at most one name in two characters }
  SetLength(Result, (B - A) div 2 + 1);
  N := 0;
  I := A;
  while I <= B do
    if IdentTab[S[I]] and not (S[I] in ['0'..'9']) then
    begin
      K := I;
      while (I <= B) and IdentTab[S[I]] do Inc(I);
      if I - K > 1 then
      begin
        H := HashUpper(PChar(@S[K]), I - K);
        if not Hashes.Has(KeywordHashes, H) then
        begin
          Result[N] := H;
          Inc(N);
        end;
      end;
    end
    else Inc(I);
  if N > 1 then Hashes.Sort(Result, N);
  K := 0;
  for I := 0 to N - 1 do
    if (I = 0) or (Result[I] <> Result[K - 1]) then
    begin
      Result[K] := Result[I];
      Inc(K);
    end;
  SetLength(Result, K);
end;

{ the share of the names of both that both have (0: none) }
function Likeness(const A, B: array of Cardinal): Double;
var
  I, J, Both: Integer;
begin
  Result := 0;
  if (Length(A) = 0) or (Length(B) = 0) then Exit;
  I := 0;
  J := 0;
  Both := 0;
  while (I <= High(A)) and (J <= High(B)) do
    if A[I] = B[J] then
    begin
      Inc(Both);
      Inc(I);
      Inc(J);
    end
    else if A[I] < B[J] then Inc(I)
    else Inc(J);
  Result := Both / (Length(A) + Length(B) - Both);
end;

{ ---------------------------------------------------------------- the lines sent }

procedure GhostWindow(Editor: TSciEdit; P: Integer; out First, Last: Integer);
const
  LinesBefore = 150;
  LinesAfter = 40;
var
  Line: Integer;
begin
  Line := Editor.LineFromPos(P);
  First := Line - LinesBefore;
  if First < 0 then First := 0;
  Last := Line + LinesAfter;
  if Last > Editor.LineCount - 1 then Last := Editor.LineCount - 1;
end;
{ ---------------------------------------------------------------- TSdInlineContext }

constructor TSdInlineContext.Create(APage: TObject; AEditor: TSciEdit);
begin
  inherited Create;
  FPage := APage;
  FEditor := AEditor;
  FWinVersion := -1;
  Contexts.Add(Self);
end;

destructor TSdInlineContext.Destroy;
begin
  Contexts.Remove(Self);
  inherited;
end;

procedure TSdInlineContext.Modified;
begin
  Inc(FVersion);
end;
{ ---------------------------------------------------------------- the context }

{ this page's text in windows of SnippetLines lines every SnippetStep lines, made again when the text changed }
procedure TSdInlineContext.MakeWindows;
var
  S: string;
  Starts: array of Integer;
  I, N, P, K: Integer;
begin
  if FWinVersion = FVersion then Exit;
  FWinVersion := FVersion;
  S := FEditor.GetRange(0, FEditor.TextLength);
  { the lines' starts (1-based), and one past the end }
  SetLength(Starts, 1);
  Starts[0] := 1;
  for P := 1 to Length(S) do
    if S[P] = #10 then
    begin
      SetLength(Starts, Length(Starts) + 1);
      Starts[High(Starts)] := P + 1;
    end;
  N := High(Starts);   // the lines
  if Length(S) >= Starts[N] then
  begin
    SetLength(Starts, Length(Starts) + 1);
    Starts[High(Starts)] := Length(S) + 1;
    Inc(N);
  end;
  SetLength(FWindows, 0);
  I := 0;
  while I < N do
  begin
    K := I + SnippetLines;
    if K > N then K := N;
    SetLength(FWindows, Length(FWindows) + 1);
    FWindows[High(FWindows)].Line := I;
    FWindows[High(FWindows)].Names := NameHashes(S, Starts[I], Starts[K] - 1);
    Inc(I, SnippetStep);
  end;
end;

{ the declaration on line Line (1-based) of a text, at most DeclLines lines: a class, object or interface its routines
  and properties - not of its private part - to its end (at the indentation of its first line), a record its fields
  too, another to its first ';' }
function DeclarationAt(Lines: TStrings; Line: Integer): string;
const
  DeclLines = 25;
var
  First, I, N, Indent: Integer;
  S: string;
  Block, Members, Private: Boolean;
begin
  Result := '';
  First := Line - 1;
  if (First < 0) or (First >= Lines.Count) then Exit;
  S := LowerCase(Lines[First]);
  Indent := Length(S) - Length(TrimLeft(S));
  I := Pos('=', S);
  Block := (I > 0) and ((Pos('class', S) > I) or (Pos('record', S) > I) or (Pos('object', S) > I) or
    (Pos('interface', S) > I)) and (Pos('class of', S) = 0) and (Pos(';', Copy(S, I, MaxInt)) = 0);
  Members := Block and (Pos('record', S) = 0);
  Private := False;
  Result := TrimRight(Lines[First]);
  N := 1;
  I := First + 1;
  if not Block and (Pos(';', S) > 0) then Exit;
  while (I < Lines.Count) and (N < DeclLines) do
  begin
    S := LowerCase(Trim(Lines[I]));
    if Block and (Copy(S, 1, 4) = 'end;') and (Length(Lines[I]) - Length(TrimLeft(Lines[I])) = Indent) then
    begin
      Result := Result + #13#10 + TrimRight(Lines[I]);
      Exit;
    end;
    if Members then
    begin
      if (S = 'private') or (S = 'strict private') then Private := True
      else if (S = 'protected') or (S = 'public') or (S = 'published') then Private := False;
      if not Private and ((Copy(S, 1, 9) = 'procedure') or (Copy(S, 1, 8) = 'function') or
        (Copy(S, 1, 11) = 'constructor') or (Copy(S, 1, 10) = 'destructor') or (Copy(S, 1, 8) = 'property') or
        (Copy(S, 1, 6) = 'class ')) then
      begin
        Result := Result + #13#10 + TrimRight(Lines[I]);
        Inc(N);
      end;
    end
    else
    begin
      Result := Result + #13#10 + TrimRight(Lines[I]);
      Inc(N);
      if not Block and (Pos(';', S) > 0) then Exit;
    end;
    Inc(I);
  end;
end;

function TSdInlineContext.Context(P, First, Last: Integer): string;
const
  ContextLines = 150;
  MaxContextLines = 250;
  NearLines = 30;
  MaxNames = 30;
  TimeLimit = 150;
var
  Source, Std, F, Place, Cls, FileText: string;
  Toks: TRawToks;
  L, Names, Places, Files, Pending, Units: TStringList;
  Items: TCIItemList;
  I, K, Intf, Impl, InFirst, InLast, Near, Indent, Best, Line: Integer;
  Item: TCIItem;
  T0: Cardinal;
  Query: TCardinalArray;
  G: TSdInlineContext;
  Score, BestScore: Double;
  Found: array of TGhostSnippet;

  procedure AddLines(A, B: Integer);
  var
    N: Integer;
  begin
    for N := A to B do L.Add(FEditor.GetLineText(N));
    InFirst := A;
    InLast := B;
  end;

  { the lines of a file as code insight reads it, kept for the next name of the file }
  function LinesOf(const FileName: string): TStrings;
  var
    N: Integer;
  begin
    N := Files.IndexOf(FileName);
    if N < 0 then
    begin
      Result := TStringList.Create;
      if IDE.CodeInsight.ReadText(FileName, FileText) then Result.Text := FileText;
      Files.AddObject(FileName, Result);
    end
    else Result := TStrings(Files.Objects[N]);
  end;

  { a declaration found, added once: a type's whole, else code insight's line }
  procedure AddDeclaration(const It: TCIItem; const FileName: string);
  var
    D: string;
  begin
    Place := ExtractFileName(FileName) + ', line ' + IntToStr(It.Line);
    if Places.IndexOf(Place) >= 0 then Exit;
    if It.Kind in [ckType, ckClass, ckInterface, ckRecord, ckEnum] then D := DeclarationAt(LinesOf(FileName), It.Line)
    else D := TrimRight(It.Decl);
    if Trim(D) = '' then Exit;
    Places.Add(Place);
    L.Add('// ' + It.Name + ', declared in ' + Place + ':');
    L.Add(D);
  end;

begin
  Result := '';
  if (IDE = nil) or (IDE.CodeInsight = nil) then Exit;
  T0 := GetTickCount;
  Source := TEditorPage(FPage).GetSource;
  Toks := TRawToks.Create(Source, False);
  L := TStringList.Create;
  Names := TStringList.Create;
  Places := TStringList.Create;
  Files := TStringList.Create;
  Pending := TStringList.Create;
  Units := TStringList.Create;
  Items := TCIItemList.Create;
  try
    { the interface section: from its word to the line before implementation's }
    InFirst := -1;
    InLast := -2;
    Intf := -1;
    Impl := -1;
    for I := 0 to Toks.N - 1 do
      if Toks.IsKw(I, kwInterface) and (Intf < 0) then Intf := I
      else if Toks.IsKw(I, kwImplementation) then
      begin
        Impl := I;
        Break;
      end;
    if (Intf >= 0) and (Impl > Intf) and (P > Toks.T[Impl].Start) and (Toks.T[Intf].Line - 1 < First) then
    begin
      K := Toks.T[Impl].Line - 2;
      if K >= First then K := First - 1;
      L.Add('// The interface section of ' + ExtractFileName(TEditorPage(FPage).FileName) + ':');
      if K - (Toks.T[Intf].Line - 1) < ContextLines then AddLines(Toks.T[Intf].Line - 1, K)
      else
      begin
        { the class of the method that holds the caret: the nearest heading Class.Method before it }
        Cls := '';
        I := Toks.N - 1;
        while (I > Impl) and (Toks.T[I].Start >= P) do Dec(I);
        while (I > Impl) and (Cls = '') do
        begin
          if (Toks.T[I].Keyword in [kwProcedure, kwFunction, kwConstructor, kwDestructor]) and Toks.IsIdent(I + 1) and
            Toks.IsSy(I + 2, syDot) then
            Cls := Toks.Txt(I + 1);
          Dec(I);
        end;
        { its declaration: Cls = ... to its end, at the indentation of its first line }
        I := Intf;
        while (I < Impl) and not ((Cls <> '') and Toks.IsId(I, Cls) and Toks.IsSy(I + 1, syEqual)) do Inc(I);
        if I < Impl then
        begin
          K := Toks.T[I].Line - 1;
          Indent := FEditor.Sci(SCI_GETLINEINDENTATION, K);
          I := K + 1;
          while (I < K + ContextLines) and (I < Toks.T[Impl].Line - 1) and
            not ((Trim(FEditor.GetLineText(I)) = 'end;') and (FEditor.Sci(SCI_GETLINEINDENTATION, I) = Indent)) do
            Inc(I);
          AddLines(K, I);
        end
        else L.Delete(L.Count - 1);
      end;
    end;
    { code insight's declarations of the names near the caret, nearest first; a type's whole }
    Std := IncludeTrailingPathDelimiter(IDE.CodeInsight.StdDir);
    Names.Sorted := True;
    Pending.Sorted := True;
    Pending.Duplicates := dupIgnore;
    Near := FEditor.LineFromPos(P) - NearLines;
    I := Toks.N - 1;
    while (I >= 0) and (Toks.T[I].Start >= P) do Dec(I);
    while (I >= 0) and (Toks.T[I].Line - 1 >= Near) and (Names.Count < MaxNames) and
      (GetTickCount - T0 < TimeLimit) do
    begin
      if Toks.IsIdent(I) and (Names.IndexOf(Toks.Txt(I)) < 0) then
      begin
        Names.Add(Toks.Txt(I));
        if IDE.CodeInsight.FindDeclaration(TEditorPage(FPage).FileName, Source, Toks.T[I].Start + Toks.T[I].Len,
          Item) and (Item.Line > 0) then
        begin
          F := Item.FileName;
          if F = '' then F := TEditorPage(FPage).FileName;
          if not (SameText(F, TEditorPage(FPage).FileName) and (((Item.Line - 1 >= First) and
            (Item.Line - 1 <= Last)) or ((Item.Line - 1 >= InFirst) and (Item.Line - 1 <= InLast)))) and
            not SameText(Copy(F, 1, Length(Std)), Std) then
            AddDeclaration(Item, F);
          { a variable's, parameter's or field's type: looked up below }
          if (Item.Kind in [ckVar, ckLocalVar, ckParam, ckField, ckProperty]) and IsValidIdent(Item.TypeName) then
            Pending.Add(Item.TypeName);
        end
        { not resolved where it stands - a type in a declaration -: looked up below }
        else Pending.Add(Toks.Txt(I));
      end;
      Dec(I);
    end;
    { the names left, looked up in the interfaces of the units this one uses (not Delphi's) }
    if (Pending.Count > 0) and (GetTickCount - T0 < TimeLimit) then
    begin
      for I := 0 to Toks.N - 1 do
        if Toks.IsKw(I, kwUses) then
        begin
          K := I + 1;
          while (K < Toks.N) and not Toks.IsSy(K, sySemicolon) do
          begin
            if Toks.IsIdent(K) and not Toks.IsKw(K - 1, kwIn) then
            begin
              F := IDE.CodeInsight.FindUnitFile(Toks.Txt(K), TEditorPage(FPage).FileName);
              if (F <> '') and not SameText(Copy(F, 1, Length(Std)), Std) and (Units.IndexOf(F) < 0) then
                Units.Add(F);
            end;
            Inc(K);
          end;
        end;
      for I := 0 to Units.Count - 1 do
      begin
        if (Pending.Count = 0) or (GetTickCount - T0 >= TimeLimit) then Break;
        Items.Clear;
        if not IDE.CodeInsight.UnitItems(Units[I], Items) then Continue;
        for K := 0 to Items.Count - 1 do
          if Pending.Find(Items[K].Name, Indent) then
          begin
            Pending.Delete(Indent);
            if Items[K].FileName = '' then AddDeclaration(Items[K]^, Units[I])
            else AddDeclaration(Items[K]^, Items[K].FileName);
          end;
      end;
    end;    { the most similar lines of the other open Pascal files: their windows compared with the lines before the caret }
    if GetTickCount - T0 < TimeLimit then
    begin
      Line := FEditor.LineFromPos(P);
      K := Line - SnippetLines + 1;
      if K < 0 then K := 0;
      Query := NameHashes(Source, FEditor.PosFromLine(K) + 1, P);
      SetLength(Found, 0);
      for I := 0 to Contexts.Count - 1 do
      begin
        G := TSdInlineContext(Contexts[I]);
        if (G = Self) or not TEditorPage(G.FPage).IsPascal or (Length(Found) >= MaxPages) then Continue;
        G.MakeWindows;
        Best := -1;
        BestScore := MinLikeness;
        for K := 0 to High(G.FWindows) do
        begin
          Score := Likeness(Query, G.FWindows[K].Names);
          if Score >= BestScore then
          begin
            BestScore := Score;
            Best := K;
          end;
        end;
        if Best >= 0 then
        begin
          SetLength(Found, Length(Found) + 1);
          Found[High(Found)].Owner := G;
          Found[High(Found)].Line := G.FWindows[Best].Line;
          Found[High(Found)].Score := BestScore;
        end;
        if GetTickCount - T0 >= TimeLimit then Break;
      end;
      for K := 1 to MaxSnippets do
      begin
        Best := -1;
        for I := 0 to High(Found) do
          if (Found[I].Owner <> nil) and ((Best < 0) or (Found[I].Score > Found[Best].Score)) then Best := I;
        if Best < 0 then Break;
        G := TSdInlineContext(Found[Best].Owner);
        L.Add('// Similar code in ' + ExtractFileName(TEditorPage(G.FPage).FileName) + ', line ' +
          IntToStr(Found[Best].Line + 1) + ':');
        for I := Found[Best].Line to Found[Best].Line + SnippetLines - 1 do
          if I < G.FEditor.LineCount then L.Add(G.FEditor.GetLineText(I));
        Found[Best].Owner := nil;
      end;
    end;
    while L.Count > MaxContextLines do L.Delete(L.Count - 1);
    if L.Count > 0 then Result := L.Text;
  finally
    for I := 0 to Files.Count - 1 do Files.Objects[I].Free;
    Items.Free;
    Units.Free;
    Pending.Free;
    Files.Free;
    Places.Free;
    Names.Free;
    L.Free;
    Toks.Free;
  end;
end;

function TSdInlineContext.ContextAtCaret: string;
var
  First, Last: Integer;
begin
  GhostWindow(FEditor, FEditor.CaretPos, First, Last);
  Result := Context(FEditor.CaretPos, First, Last);
end;


{ the reserved words' hashes, for the names }
procedure MakeKeywordHashes;
var
  K: TKeyword;
  N, I: Integer;
begin
  SetLength(KeywordHashes, Ord(High(TKeyword)) + Length(CommonNames));
  N := 0;
  for K := Succ(Low(TKeyword)) to High(TKeyword) do
  begin
    KeywordHashes[N] := HashUpper(PChar(KeywordNames[K]), Length(KeywordNames[K]));
    Inc(N);
  end;
  for I := 0 to High(CommonNames) do
  begin
    KeywordHashes[N] := HashUpper(PChar(CommonNames[I]), Length(CommonNames[I]));
    Inc(N);
  end;
  Hashes.Sort(KeywordHashes, Length(KeywordHashes));
end;

initialization
  Contexts := TList.Create;
  Hashes := THashTable.Create;
  MakeKeywordHashes;
finalization
  FreeAndNil(Hashes);
  FreeAndNil(Contexts);
end.
