{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdOtaStudio;

{ D6 Studio's services for its own experts beside the Open Tools API (IKitStudioServices, IKitStudioEditor and
  IKitStudioAndroid,
  declared in the experts' kit, KitStudio.inc): BorlandIDEServices answers them through TSdOtaStudio, a service of its
  aggregate (SdOtaServices). Code insight's declaration and places of a name, Error Insight's errors,
  warnings and hints of a file's text, a rename planned and shown in the Refactorings view, a run of the
  Test Explorer's tests; the code editor of the page shown for an expert's inline completion - its events passed to
  the expert's sink, its text, caret and ghost text, what code insight knows of the caret; an Android program's
  package, a compile of it as a check, its Run on the device, the runtime's folder, the developers' guide, the device's log. A place is given as a
  line and the name on it; the texts are the editor's (an open file's unsaved changes included), converted
  from and into the experts' IDE strings. Main thread only. }

interface

uses
  Classes, SdEditorPage;

{$I ..\experts\kit\KitStudio.inc}

type
  TSdOtaStudio = class(TAggregatedObject, IKitStudioServices, IKitStudioEditor, IKitStudioAndroid)
  public
    function FindDeclaration(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      out Location, Text, Problem: string): Boolean;
    function FindReferences(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      Places: TStrings; out Symbol, Problem: string): Boolean;
    function Diagnostics(const FileName: string; Problems: TStrings; out Problem: string): Boolean;
    function ProposeRename(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
      const NewName: string; out Summary, Problem: string): Boolean;
    function StartTests(const ProjectFile, Test: string; out Problem: string): Boolean;
    function TestsDone: Boolean;
    procedure TestResults(Results: TStrings; out Summary: string);
    procedure SetEditorSink(const Sink: IKitEditorSink);
    function EditorFile(out FileName: string): Boolean;
    procedure EditorCaret(out Line, Ch: Integer);
    function EditorSelected: Boolean;
    function EditorLineCount: Integer;
    function EditorLine(Line: Integer): string;
    procedure EditorInsert(const Text: string);
    procedure EditorShowGhost(const Text: string);
    function EditorNewLineIndent(Line: Integer; out LastWord: string): Integer;
    function EditorTabWidth: Integer;
    function EditorEol: string;
    function EditorContext(First, Last: Integer): string;
    function AndroidProject(const ProjectFile: string; out Package: string): Boolean;
    function CheckAndroid(const ProjectFile: string; Messages: TStrings; out Summary: string): Boolean;
    function RunAndroid(Debug: Boolean; Lines: TStrings): Boolean;
    function AndroidRuntime: string;
    function AndroidGuide: string;
    function AndroidLog(Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean; out Error: string): Boolean;
  end;

{ inline completion: an expert follows the code editor; Page's events passed to it while Page is the one shown (its
  text changed, a character typed, the caret or the text placed, a key - True: the expert took it -, Alt+\, an answer
  of the test channel) }
function OtaEditorFollowed: Boolean;
procedure OtaEditorChanged(Page: TEditorPage; Inserted: Boolean);
procedure OtaEditorTyped(Page: TEditorPage; Enter: Boolean);
procedure OtaEditorPlaced(Page: TEditorPage; Changed: Boolean);
function OtaEditorKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean;
procedure OtaEditorTrigger(Page: TEditorPage);
procedure OtaEditorAnswer(Page: TEditorPage; const Text: string);

implementation

uses
  SysUtils, SdFileNames, SdOtaCore, SdCodeInsight, SdUnused, SdInspect, SdEditorOptions, SdDelphiDir, SdRefactor,
  SdProject, SdSciEdit, SdSciDefs;

var
  Sink: IKitEditorSink;       // the expert that follows the code editor (nil: none)

function OtaEditorFollowed: Boolean;
begin
  Result := Sink <> nil;
end;

{ Page is the page shown, and an expert follows its editor }
function Followed(Page: TEditorPage): Boolean;
begin
  Result := (Sink <> nil) and (Page <> nil) and (Page = OtaHost.ActivePage);
end;

procedure OtaEditorChanged(Page: TEditorPage; Inserted: Boolean);
begin
  if Followed(Page) then
  try
    Sink.EditorChanged(Inserted);
  except
    OtaCaught('IKitEditorSink.EditorChanged', False);
  end;
end;

procedure OtaEditorTyped(Page: TEditorPage; Enter: Boolean);
begin
  if Followed(Page) then
  try
    Sink.EditorTyped(Enter);
  except
    OtaCaught('IKitEditorSink.EditorTyped', False);
  end;
end;

procedure OtaEditorPlaced(Page: TEditorPage; Changed: Boolean);
begin
  if Followed(Page) then
  try
    Sink.EditorPlaced(Changed);
  except
    OtaCaught('IKitEditorSink.EditorPlaced', False);
  end;
end;

function OtaEditorKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
  if Followed(Page) then
  try
    Result := Sink.EditorKey(Key, Shift);
  except
    OtaCaught('IKitEditorSink.EditorKey', False);
  end;
end;

procedure OtaEditorTrigger(Page: TEditorPage);
begin
  if Followed(Page) then
  try
    Sink.EditorTrigger;
  except
    OtaCaught('IKitEditorSink.EditorTrigger', False);
  end;
end;

procedure OtaEditorAnswer(Page: TEditorPage; const Text: string);
begin
  if Followed(Page) then
  try
    Sink.EditorAnswer(Text);
  except
    OtaCaught('IKitEditorSink.EditorAnswer', False);
  end;
end;

{ the page shown (nil: none) }
function ShownPage: TEditorPage;
begin
  Result := nil;
  if OtaHost <> nil then Result := OtaHost.ActivePage;
end;

procedure TSdOtaStudio.SetEditorSink(const Sink: IKitEditorSink);
begin
  SdOtaStudio.Sink := Sink;
end;

function TSdOtaStudio.EditorFile(out FileName: string): Boolean;
var
  Page: TEditorPage;
begin
  FileName := '';
  Page := ShownPage;
  Result := (Page <> nil) and EditorOptions.InlineSuggestions and Page.IsPascal and Page.InlineAllowed;
  if Result then FileName := Page.FileName;
end;

procedure TSdOtaStudio.EditorCaret(out Line, Ch: Integer);
var
  Page: TEditorPage;
  Ed: TSciEdit;
  P, L: Integer;
begin
  Line := 0;
  Ch := 0;
  Page := ShownPage;
  if Page = nil then Exit;
  Ed := Page.Editor;
  P := Ed.CaretPos;
  L := Ed.LineFromPos(P);
  Line := L + 1;
  Ch := Length(OtaFromEditor(Page, Ed.GetRange(Ed.PosFromLine(L), P)));
end;

function TSdOtaStudio.EditorSelected: Boolean;
var
  Page: TEditorPage;
begin
  Page := ShownPage;
  Result := (Page <> nil) and ((Page.Editor.SelStart <> Page.Editor.SelEnd) or
    (Page.Editor.Sci(SCI_GETSELECTIONS) > 1));
end;

function TSdOtaStudio.EditorLineCount: Integer;
var
  Page: TEditorPage;
begin
  Result := 0;
  Page := ShownPage;
  if Page <> nil then Result := Page.Editor.LineCount;
end;

function TSdOtaStudio.EditorLine(Line: Integer): string;
var
  Page: TEditorPage;
begin
  Result := '';
  Page := ShownPage;
  if Page <> nil then Result := OtaFromEditor(Page, Page.Editor.GetLineText(Line - 1));
end;

procedure TSdOtaStudio.EditorInsert(const Text: string);
var
  Page: TEditorPage;
begin
  Page := ShownPage;
  if (Page <> nil) and (Text <> '') then Page.Editor.ReplaceSel(OtaToEditor(Page, Text));
end;

procedure TSdOtaStudio.EditorShowGhost(const Text: string);
var
  Page: TEditorPage;
begin
  Page := ShownPage;
  if Page = nil then Exit;
  if Text = '' then Page.Editor.HideGhost
  else Page.Editor.ShowGhost(Page.Editor.CaretPos, OtaToEditor(Page, Text));
end;

function TSdOtaStudio.EditorNewLineIndent(Line: Integer; out LastWord: string): Integer;
var
  Page: TEditorPage;
begin
  Result := 0;
  LastWord := '';
  Page := ShownPage;
  if Page = nil then Exit;
  Result := Page.Editor.NewLineIndent(Line - 1, LastWord);
  LastWord := OtaFromEditor(Page, LastWord);
end;

function TSdOtaStudio.EditorTabWidth: Integer;
var
  Page: TEditorPage;
begin
  Result := 8;
  Page := ShownPage;
  if Page <> nil then Result := Page.Editor.Sci(SCI_GETTABWIDTH);
end;

function TSdOtaStudio.EditorEol: string;
var
  Page: TEditorPage;
begin
  Result := #13#10;
  Page := ShownPage;
  if Page <> nil then Result := Page.Editor.EolText;
end;

function TSdOtaStudio.EditorContext(First, Last: Integer): string;
var
  Page: TEditorPage;
begin
  Result := '';
  Page := ShownPage;
  if Page <> nil then Result := OtaFromEditor(Page, Page.InlineContextAt(First - 1, Last - 1));
end;
{ a file's text as code insight reads it (the editor's), and the open page of the file (nil: none) }
function SourceAndPage(const FileName: string; out Page: TEditorPage): string;
begin
  Page := OtaHost.FindPage(FileName);
  Result := OtaHost.SourceOf(FileName);
end;

{ editor text of a file as an IDE string: of its page's encoding, or of the file's when it is not open }
function FromEditorOf(const FileName, S: string): string;
begin
  Result := OtaHost.StudioFromEditor(FileName, S);
end;

{ False with Problem when there is no file FileName, open or on the disk }
function FileThere(const FileName: string; out Problem: string): Boolean;
begin
  Result := FileExistsU(FileName) or (OtaHost.FindPage(FileName) <> nil);
  if Result then Problem := '' else Problem := 'There is no file ' + FileName + '.';
end;

function IsNameChar(C: Char): Boolean;
begin
  Result := C in ['A'..'Z', 'a'..'z', '0'..'9', '_', #$80..#$FF];
end;

{ the offset (0-based) after the Occurrence-th whole-word Name (any case) on line Line of Source - where code
  insight takes the name, as at a caret after it; -1 when the line has none. A qualified name (Form1.Button1)
  stands for its last part }
function NameEnd(const Source: string; Line: Integer; Name: string; Occurrence: Integer): Integer;
var
  P, LineEnd, N, K, L: Integer;
begin
  Result := -1;
  K := LastDelimiter('.', Name);
  if K > 0 then Name := Copy(Name, K + 1, MaxInt);
  L := Length(Name);
  if (L = 0) or (Line < 1) then Exit;
  if Occurrence < 1 then Occurrence := 1;
  P := 1;
  N := 1;
  while (N < Line) and (P <= Length(Source)) do
  begin
    if Source[P] = #10 then Inc(N);
    Inc(P);
  end;
  if N < Line then Exit;
  LineEnd := P;
  while (LineEnd <= Length(Source)) and not (Source[LineEnd] in [#13, #10]) do Inc(LineEnd);
  N := 0;
  while P + L <= LineEnd do
  begin
    if SameText(Copy(Source, P, L), Name) and ((P = 1) or not IsNameChar(Source[P - 1])) and
      ((P + L > Length(Source)) or not IsNameChar(Source[P + L])) then
    begin
      Inc(N);
      if N = Occurrence then
      begin
        Result := P - 1 + L;
        Exit;
      end;
    end;
    Inc(P);
  end;
end;

{ the place's offset in FileName's text; False with Problem }
function PlaceOf(const FileName: string; Line: Integer; const Name: string; Occurrence: Integer;
  out Source: string; out Pos: Integer; out Problem: string): Boolean;
var
  Page: TEditorPage;
begin
  Pos := -1;
  Source := '';
  if FileThere(FileName, Problem) then
  begin
    Source := SourceAndPage(FileName, Page);
    Pos := NameEnd(Source, Line, OtaToEditor(Page, Name), Occurrence);
    if Pos < 0 then Problem := Format('Line %d of %s has no name %s.', [Line, ExtractFileName(FileName), Name]);
  end;
  Result := Problem = '';
end;

function TSdOtaStudio.FindDeclaration(const FileName: string; Line: Integer; const Name: string;
  Occurrence: Integer; out Location, Text, Problem: string): Boolean;
var
  Source, F: string;
  Pos: Integer;
  Item: TCIItem;
begin
  Result := False;
  Location := '';
  Text := '';
  if not PlaceOf(FileName, Line, Name, Occurrence, Source, Pos, Problem) then Exit;
  if not IDE.CodeInsight.FindDeclaration(FileName, Source, Pos, Item) or (Item.Line <= 0) then
  begin
    Problem := 'Code insight finds no declaration of ' + Name + ' there (one of the compiler''s own, or one it ' +
      'cannot read).';
    Exit;
  end;
  F := Item.FileName;
  if F = '' then F := FileName;
  Location := F + #9 + IntToStr(Item.Line) + #9 + IntToStr(Item.Col);
  Text := FromEditorOf(F, Item.Decl);
  Result := True;
end;

function TSdOtaStudio.FindReferences(const FileName: string; Line: Integer; const Name: string;
  Occurrence: Integer; Places: TStrings; out Symbol, Problem: string): Boolean;
var
  Source: string;
  Pos, I: Integer;
  Files: TStringList;
  L: TList;
  Info: TCISymbolInfo;
  P: TCIPlace;
  Mark: string;
begin
  Result := False;
  Symbol := '';
  Places.Clear;
  if not PlaceOf(FileName, Line, Name, Occurrence, Source, Pos, Problem) then Exit;
  Files := TStringList.Create;
  L := TList.Create;
  try
    OtaHost.StudioFiles(Files);
    if not IDE.CodeInsight.SymbolPlaces(FileName, Source, Pos, Files, Info, L) then
    begin
      Problem := 'Code insight knows no name ' + Name + ' there.';
      Exit;
    end;
    Symbol := SymbolTitle(Info);
    if Info.FileName <> '' then Symbol := Symbol + Format(', declared in %s, line %d', [Info.FileName, Info.Line]);
    for I := 0 to L.Count - 1 do
    begin
      P := TCIPlace(L[I]);
      if P.Decl then Mark := 'D' else Mark := 'R';
      Places.Add(P.FileName + #9 + IntToStr(P.Line) + #9 + IntToStr(P.Col) + #9 + Mark + #9 +
        Trim(FromEditorOf(P.FileName, P.LineText)));
    end;
    Result := True;
  finally
    FreeObjects(L);
    L.Free;
    Files.Free;
  end;
end;

function TSdOtaStudio.Diagnostics(const FileName: string; Problems: TStrings; out Problem: string): Boolean;
var
  Source: string;
  Errors: TCIErrors;
  Count, I: Integer;
  U: TUnusedResult;
  W: TInspectResult;

  procedure Add(const Kind: string; const E: TCIError);
  begin
    Problems.Add(Kind + #9 + IntToStr(E.Line) + #9 + IntToStr(E.Col) + #9 + FromEditorOf(FileName, E.Msg));
  end;

begin
  Result := False;
  Problems.Clear;
  { the files the editor checks: units, programs and packages - an include file is no whole text }
  if not SameText(ExtractFileExt(FileName), '.pas') and not IsProjectFile(FileName) then
  begin
    Problem := FileName + ' is no unit, program or package: Error Insight checks those.';
    Exit;
  end;
  if not FileThere(FileName, Problem) then Exit;
  Source := OtaHost.SourceOf(FileName);
  if not IDE.CodeInsight.Diagnose(FileName, Source, Errors, Count) then
  begin
    Problem := 'Error Insight could not read ' + FileName + '.';
    Exit;
  end;
  for I := 0 to Count - 1 do Add('error', Errors[I]);
  { warnings and hints as the editor shows them: of a text without errors, those Editor Options turn on }
  if (Count = 0) and EditorOptions.Inspections then
  begin
    W := Inspect(IDE.CodeInsight, FileName, Source, InspectionsFromText(EditorOptions.InspectionsOff));
    try
      if W <> nil then
        for I := 0 to W.Count - 1 do Add('warning', W.Warnings[I]);
    finally
      W.Free;
    end;
  end;
  if (Count = 0) and EditorOptions.FadeUnused then
  begin
    U := FindUnused(IDE.CodeInsight, FileName, Source, nil, IDE.CodeInsight.StdDir);
    try
      if U <> nil then
        for I := 0 to U.Count - 1 do Add('hint', U.Hints[I]);
    finally
      U.Free;
    end;
  end;
  Result := True;
end;

function TSdOtaStudio.ProposeRename(const FileName: string; Line: Integer; const Name: string;
  Occurrence: Integer; const NewName: string; out Summary, Problem: string): Boolean;
var
  Source: string;
  Pos: Integer;
begin
  Result := False;
  Summary := '';
  if not PlaceOf(FileName, Line, Name, Occurrence, Source, Pos, Problem) then Exit;
  Result := OtaHost.StudioProposeRename(FileName, Source, Pos, Trim(NewName), Summary, Problem);
end;

function TSdOtaStudio.StartTests(const ProjectFile, Test: string; out Problem: string): Boolean;
begin
  Result := OtaHost.StudioStartTests(ProjectFile, Test, Problem);
end;

function TSdOtaStudio.TestsDone: Boolean;
begin
  Result := OtaHost.StudioTestsDone;
end;

function TSdOtaStudio.AndroidProject(const ProjectFile: string; out Package: string): Boolean;
var
  P: TSdProject;
begin
  P := OtaHost.StudioAndroidProject(ProjectFile);
  Result := P <> nil;
  if Result then Package := P.ExeName else Package := '';
end;

function TSdOtaStudio.CheckAndroid(const ProjectFile: string; Messages: TStrings; out Summary: string): Boolean;
var
  P: TSdProject;
begin
  Summary := '';
  P := OtaHost.StudioAndroidProject(ProjectFile);
  Result := (P <> nil) and OtaHost.StudioCheckAndroid(P, Messages, Summary);
  if P = nil then Summary := ProjectFile + ' is no Android program open in the IDE';
end;

function TSdOtaStudio.RunAndroid(Debug: Boolean; Lines: TStrings): Boolean;
begin
  Result := (OtaHost.StudioAndroidProject('') <> nil) and OtaHost.StudioRunAndroid(Debug, Lines);
end;

function TSdOtaStudio.AndroidRuntime: string;
begin
  Result := AndroidRtlDir;
end;

function TSdOtaStudio.AndroidGuide: string;
begin
  Result := OtaHost.StudioAndroidGuide;
end;

function TSdOtaStudio.AndroidLog(Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean; out Error: string): Boolean;
begin
  Result := OtaHost.StudioAndroidLog(Lines, MaxLines, ProgramOnly, Error);
end;

procedure TSdOtaStudio.TestResults(Results: TStrings; out Summary: string);
begin
  OtaHost.StudioTestResults(Results, Summary);
end;

end.
