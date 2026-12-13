{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdRefactorTools;

{ D6 Studio - the refactorings' work for the main window (SdRefactor and the units of its refactorings): the files a
  refactoring reaches and the texts it reads, each refactoring planned from the editor's caret and its dialog, the
  forms' renames, the Refactorings view (SdRefactorView) that shows the changes, and their Apply - an open file's in
  its editor, another's on the disk, a form's through its designer. The main form (SdMain's TAppBuilder) owns one
  TSdRefactorTools; its Refactor commands (ActRefactor) call it. }

interface

uses
  Classes, Forms, SdDock, SdEditorPage, SdCodeInsight, SdRefactor, SdRefactorView, SdFormDesigner, SdDfmConvert, SdHash;

type
  TSdRefactorTools = class
  private
    FMain: TForm;                    // the main form (TAppBuilder: this unit's interface cannot name it)
    FRefView: TRefactoringsView;     // what a refactoring will change ...
    FRefPanel: TSdDockPanel;         // ... its view of the dock
    FRefFiles: TStringList;          // while a refactoring is planned: the files it reaches (RefactorFiles) ...
    FRefSources: TStringList;        // ... the texts of those that are not open, as the editor reads them (CIGetSource)
    function CodeInsight: TCodeInsight;
  public
    constructor Create(Main: TForm);
    { the Refactorings view, a tab of Group's in Dock, hidden }
    procedure MakeView(Dock: TSdDock; Group: TSdDockPanel);
    { the files a refactoring reaches, the texts it reads, its changes shown and applied }
    procedure RefactorFiles(Files: TStrings);
    { the sources and units of the group's loaded projects, the packages beside it and the active project, each once
      (Seen: the names had so far) }
    procedure GroupFiles(Files: TStrings; Seen: TTextMap);
    { the files of a search's place, each once: Where 0 the active project's, 1 the project group's, 2 the open
      pages', 3 those of folder Dir whose names fit Masks (';' between them; Recurse: its folders' too) }
    procedure PlaceFiles(Where: Integer; const Dir, Masks: string; Recurse: Boolean; Files: TStrings);
    function RefGetSource(const FileName: string; out Source: string): Boolean;
    procedure RefBegin;
    procedure RefEnd;
    function RefRename(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    { Rename planned for the name at Pos of FileName's Source (editor text) - to NewName, or to the name the Rename box
      asks for when NewName is '' -; False with Error ('' when the user cancelled) }
    function RefRenameAt(R: TRefactoring; const FileName, Source: string; Pos: Integer; const NewName: string;
      out Error: string): Boolean;
    { a refactoring of FileName's text Source (editor text); RefBegin first }
    function RefNew(const FileName, Source: string): TRefactoring;
    { a planned refactoring finished - its forms' renames, its changes ordered - and shown in the Refactorings view,
      which takes it (R nil then); False with Error when it changes nothing }
    function RefFinishAndShow(var R: TRefactoring; out Error: string): Boolean;
    function RefChangeParams(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefImplementMethods(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefEncapsulateField(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefExtractConst(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefCleanUses(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefSafeDelete(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefConstParams(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefRenameUnit(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefMoveToUnit(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
    function RefMoveMembers(R: TRefactoring; P: TEditorPage; Up: Boolean; out Error: string): Boolean;
    procedure RefFormRenames(R: TRefactoring);
    function RefFormNaming(R: TRefactoring; Kind: TRefFormKind; const ClassName, Name: string;
      AsProperty: Boolean): string;
    function RefFormClass(const Pas: string): string;
    procedure RefRenameFiles(R: TRefactoring; var Problems: string);
    function RefCurrentText(const FileName: string; out Text: string): Boolean;
    procedure RefShow(R: TRefactoring);
    procedure RefApply(Sender: TObject);
    procedure RefEditPage(P: TEditorPage; R: TRefactoring; const F: string);
    procedure RefDiscard(Sender: TObject);
    procedure RefOpen(Sender: TObject; const FileName: string; Line: Integer);
    { the form text of the unit Pas and its file: its open page's or its .dfm's (RefFormTextOf) }
    function FormTextOf(const Pas: string; out Dfm, DfmFile: string): Boolean;
    property View: TRefactoringsView read FRefView;
    property Panel: TSdDockPanel read FRefPanel;
    property Files: TStringList read FRefFiles;
  end;

{ a component (Component) or an event handler of a designed form renamed through its designer: the unit's field or
  method and the form's references follow; False - the form has none of that name }
function DesignerRename(D: TFormDesigner; Component: Boolean; const OldName, NewName: string): Boolean;

implementation

uses
  Windows, SysUtils, Controls, SdMain, SdUI, SdDfmText, SdSettings, SdDiag, SdFileNames, SdEncoding, SdDialogs, SdProject,
  SdProjectGroup, SdFormSrc, SdHistory, SdDelphiDir, SdSciEdit, SdUnitGraph, SdOtaModules, SdRefactorGen, SdRefactorClean,
  SdRefactorMove, SdRefactorDlg, SdRefactorListDlg, SdChangeParamsDlg, SdInputDlg, SdListDlg;

function DesignerRename(D: TFormDesigner; Component: Boolean; const OldName, NewName: string): Boolean;
var
  C: TComponent;
begin
  Result := False;
  if (D = nil) or (D.Root = nil) then Exit;
  if Component then
  begin
    C := D.Root.FindComponent(OldName);
    if C = nil then Exit;
    C.Name := NewName;
  end
  else
  begin
    if D.Root.MethodAddress(OldName) = nil then Exit;
    D.RenameMethod(OldName, NewName);
  end;
  D.Modified;
  Result := True;
end;

constructor TSdRefactorTools.Create(Main: TForm);
begin
  inherited Create;
  FMain := Main;
end;

function TSdRefactorTools.CodeInsight: TCodeInsight;
begin
  Result := TAppBuilder(FMain).CodeInsightEngine;
end;

procedure TSdRefactorTools.MakeView(Dock: TSdDock; Group: TSdDockPanel);
var
  App: TAppBuilder;
begin
  App := TAppBuilder(FMain);
  FRefView := TRefactoringsView.Create(App);
  FRefView.OnApply := RefApply;
  FRefView.OnDiscard := RefDiscard;
  FRefView.OnOpen := RefOpen;
  FRefView.OnMenuPopup := App.PaneMenuPopup;
  FRefView.OnEncoding := App.SourceEncoding;
  FRefView.OnZoom := App.EditorZoomChanged;
  FRefPanel := Dock.AddTab(FRefView, 'Refactorings', 'Refactorings', Group);
  FRefPanel.ToolBar := FRefView.Bar;
  FRefPanel.FocusControl := FRefView.Tree;
  FRefPanel.PopupMenu := FRefView.RefPopup;
  Dock.HidePanel(FRefPanel);
end;

{ --- Refactor (SdRefactor): a refactoring plans its changes over the texts code insight reads - an
  open file's editor text, another's as the editor would read it -, the Refactorings view shows
  them, Apply makes them: an open file's in its editor as one undo step, another's on the disk (its
  History keeps the text before), a form's through its designer, its page or its file. }

type
  { a text RefGetSource read once }
  TRefText = class
  public
    Text: string;
  end;

{ the files a refactoring reaches: the sources and units of the group's loaded projects and of the
  packages beside it, and the open Pascal files }
procedure TSdRefactorTools.RefactorFiles(Files: TStrings);
var
  I: Integer;
  X: string;
  Seen: TTextMap;
begin
  Files.Clear;
  Seen := TTextMap.Create(256);
  try
    GroupFiles(Files, Seen);
    for I := 0 to TAppBuilder(FMain).PageCount - 1 do
      if TAppBuilder(FMain).Pages[I].IsPascal and Seen.Add(TAppBuilder(FMain).Pages[I].FileName) then Files.Add(TAppBuilder(FMain).Pages[I].FileName);
  finally
    Seen.Free;
  end;
  { Pascal only: a project's resource scripts and the like are no units }
  for I := Files.Count - 1 downto 0 do
  begin
    X := LowerCase(ExtractFileExt(Files[I]));
    if not ((X = '.pas') or (X = '.dpr') or (X = '.dpk')) then Files.Delete(I);
  end;
end;

procedure TSdRefactorTools.GroupFiles(Files: TStrings; Seen: TTextMap);
var
  I: Integer;
  M: TAppBuilder;
begin
  M := TAppBuilder(FMain);
  if M.OpenGroup <> nil then
    for I := 0 to M.OpenGroup.AllCount - 1 do M.AddProjectFiles(M.OpenGroup.AllProject(I), Files, True, Seen);
  M.AddProjectFiles(M.CurrentProject, Files, True, Seen);
end;

procedure TSdRefactorTools.PlaceFiles(Where: Integer; const Dir, Masks: string; Recurse: Boolean; Files: TStrings);
var
  Seen: TTextMap;
  I: Integer;
  M: TAppBuilder;
begin
  M := TAppBuilder(FMain);
  Seen := TTextMap.Create(256);
  try
    case Where of
      0: M.AddProjectFiles(M.CurrentProject, Files, True, Seen);
      1: GroupFiles(Files, Seen);
      2:
        for I := 0 to M.PageCount - 1 do
          if Seen.Add(M.Pages[I].FileName) then Files.Add(M.Pages[I].FileName);
      3: FindFilesU(Dir, Masks, Recurse, Files);
    end;
  finally
    Seen.Free;
  end;
end;

{ a file's text as a refactoring reads it: the editor's, else the file's decoded as the editor
  would (once for a refactoring) }
function TSdRefactorTools.RefGetSource(const FileName: string; out Source: string): Boolean;
var
  E: TSdEncoding;
  I: Integer;
  T: TRefText;
begin
  Result := TAppBuilder(FMain).FindPage(FileName) <> nil;
  if Result then
  begin
    Source := TAppBuilder(FMain).SourceOf(FileName);
    Exit;
  end;
  if FRefSources <> nil then
  begin
    I := FRefSources.IndexOf(FileName);
    if I >= 0 then
    begin
      Source := TRefText(FRefSources.Objects[I]).Text;
      Result := True;
      Exit;
    end;
  end;
  Source := '';
  if not FileExistsU(FileName) then Exit;
  try
    Source := TAppBuilder(FMain).SourceAndEncoding(FileName, E);
    Result := True;
  except
    Result := False;
  end;
  if Result and (FRefSources <> nil) then
  begin
    T := TRefText.Create;
    T.Text := Source;
    FRefSources.AddObject(FileName, T);
  end;
end;

procedure TSdRefactorTools.RefBegin;
begin
  RefEnd;
  FRefFiles := TStringList.Create;
  RefactorFiles(FRefFiles);
  FRefSources := TStringList.Create;
end;

{ code insight reads the files that are not open from the disk again }
procedure TSdRefactorTools.RefEnd;
var
  I: Integer;
begin
  if FRefSources <> nil then
    for I := 0 to FRefSources.Count - 1 do
    begin
      CodeInsight.InvalidateFile(FRefSources[I]);
      FRefSources.Objects[I].Free;
    end;
  FreeAndNil(FRefSources);
  FreeAndNil(FRefFiles);
end;

function TSdRefactorTools.RefRename(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
begin
  Result := RefRenameAt(R, P.FileName, P.GetSource, P.Editor.CaretPos, '', Error);
end;

function TSdRefactorTools.RefRenameAt(R: TRefactoring; const FileName, Source: string; Pos: Integer;
  const NewName: string; out Error: string): Boolean;
var
  Info: TCISymbolInfo;
  Places: TList;
  Name: string;
begin
  Result := False;
  Error := '';
  if NewName <> '' then
  begin
    Error := CheckNewName(Trim(NewName));
    if Error <> '' then Exit;
  end;
  Places := TList.Create;
  try
    if not CodeInsight.SymbolPlaces(FileName, Source, Pos, FRefFiles, Info, Places) then
    begin
      if NewName = '' then Error := 'Put the caret on a name that code insight knows'
      else Error := 'Code insight knows no name at that place.';
      Exit;
    end;
    Error := CanRename(Info, FRefFiles);
    if Error <> '' then Exit;
    Name := Trim(NewName);
    if Name = '' then
    begin
      Name := Info.Name;
      if not InputDialog(TAppBuilder(FMain), 'Rename', Format('&New name for %s:', [SymbolTitle(Info)]), Name, CheckNewName) then Exit;
      Name := Trim(Name);
    end;
    Result := PlanRename(R, CodeInsight, Info, Places, FRefFiles, Name, Error);
  finally
    FreeObjects(Places);
    Places.Free;
  end;
end;

function TSdRefactorTools.RefNew(const FileName, Source: string): TRefactoring;
begin
  Result := TRefactoring.Create(RefGetSource);
  Result.SetSource(FileName, Source);
end;

function TSdRefactorTools.RefFinishAndShow(var R: TRefactoring; out Error: string): Boolean;
begin
  Error := '';
  RefFormRenames(R);
  R.Finish;
  Result := R.EditCount > 0;
  if not Result then
  begin
    Error := 'There is nothing to change.';
    Exit;
  end;
  RefShow(R);
  R := nil;
end;

function TSdRefactorTools.RefChangeParams(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Info: TCISymbolInfo;
  Places, Params: TList;
  ResType, Head: string;
begin
  Places := TList.Create;
  Params := TList.Create;
  try
    Result := ChangeParamsTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Info, Places,
      Params, ResType, Head, Error) and TChangeParamsDlg.Execute(TAppBuilder(FMain), Head, ResType, Params) and
      PlanChangeParams(R, CodeInsight, Info, Places, Params, Error);
  finally
    FreeObjects(Params);
    FreeObjects(Places);
    Params.Free;
    Places.Free;
  end;
end;

{ the text of a unit's form as a refactoring reads and changes it: the open form's (its text page's
  when it is shown as text), else the form file's (a binary one as text) }
function RefFormTextOf(Main: TAppBuilder; const Pas: string; out Dfm, DfmFile: string): Boolean;
var
  P: TEditorPage;
begin
  Result := False;
  Dfm := '';
  DfmFile := ChangeFileExt(Pas, '.dfm');
  P := Main.FindPage(Pas);
  if (P <> nil) and P.HasForm then
  begin
    DfmFile := P.FormFileName;
    if P.FormTextPage <> nil then Dfm := P.FormTextPage.GetSource else Dfm := P.CurrentDfm;
    Result := True;
  end
  else if (P = nil) and FileExistsU(DfmFile) then
  begin
    Dfm := ReadFileU(DfmFile);
    if DfmIsBinary(Dfm) then Dfm := DfmBinaryToText(Dfm);
    Result := True;
  end;
end;

function TSdRefactorTools.FormTextOf(const Pas: string; out Dfm, DfmFile: string): Boolean;
begin
  Result := RefFormTextOf(TAppBuilder(FMain), Pas, Dfm, DfmFile);
end;

{ the forms a rename reaches: the component's and the handler's form and those derived from it, a
  component's references from other forms, a class's name in every form }
procedure TSdRefactorTools.RefFormRenames(R: TRefactoring);
var
  I, K: Integer;
  F: TRefFormRename;
  Dfm, DfmFile, NewDfm, Root, Cls, FormName: string;
  Own: Boolean;
  Texts: TStringList;
begin
  if R.FormRenames.Count = 0 then Exit;
  Texts := TStringList.Create;
  try
    { the forms of the files, read once: 'dfm file' with the text, Objects - its unit's place }
    for K := 0 to FRefFiles.Count - 1 do
      if SameText(ExtractFileExt(FRefFiles[K]), '.pas') and RefFormTextOf(TAppBuilder(FMain), FRefFiles[K], Dfm, DfmFile) then
        Texts.AddObject(DfmFile + #9 + Dfm, nil);
    for I := 0 to R.FormRenames.Count - 1 do
    begin
      F := TRefFormRename(R.FormRenames[I]);
      { the name of the form of the class (its references from other forms) }
      FormName := '';
      for K := 0 to Texts.Count - 1 do
        if DfmObjectHeader(Copy(Texts[K], Pos(#9, Texts[K]) + 1, MaxInt), Root, Cls) and SameText(Cls, F.ClassName) then
          FormName := Root;
      for K := 0 to Texts.Count - 1 do
      begin
        DfmFile := Copy(Texts[K], 1, Pos(#9, Texts[K]) - 1);
        Dfm := Copy(Texts[K], Pos(#9, Texts[K]) + 1, MaxInt);
        if not DfmObjectHeader(Dfm, Root, Cls) then Continue;
        Own := R.ClassIs(CodeInsight, FRefFiles, Cls, F.ClassName);
        if (F.Kind = rfHandler) and not Own then Continue;
        NewDfm := DfmRename(Dfm, F.Kind, F.OldName, F.NewName, FormName, Own);
        if NewDfm <> Dfm then Texts[K] := DfmFile + #9 + NewDfm;
      end;
    end;
    { what changed, as changes of the form files }
    for K := 0 to FRefFiles.Count - 1 do
      if SameText(ExtractFileExt(FRefFiles[K]), '.pas') and RefFormTextOf(TAppBuilder(FMain), FRefFiles[K], Dfm, DfmFile) then
        for I := 0 to Texts.Count - 1 do
          if SameText(Copy(Texts[I], 1, Pos(#9, Texts[I]) - 1), DfmFile) and
            (Copy(Texts[I], Pos(#9, Texts[I]) + 1, MaxInt) <> Dfm) then
            R.AddTextChange(DfmFile, Dfm, Copy(Texts[I], Pos(#9, Texts[I]) + 1, MaxInt));
  finally
    Texts.Free;
  end;
end;

{ the form file that names Name - Kind: a component or a handler of the class ClassName (in its
  forms and those of its descendants), a class in any form; AsProperty: a property set in any form -;
  '' none names it }
function TSdRefactorTools.RefFormNaming(R: TRefactoring; Kind: TRefFormKind; const ClassName, Name: string;
  AsProperty: Boolean): string;
var
  K, P: Integer;
  Dfm, DfmFile, Root, Cls: string;
  D: TDfmText;
begin
  Result := '';
  for K := 0 to FRefFiles.Count - 1 do
  begin
    if not SameText(ExtractFileExt(FRefFiles[K]), '.pas') or not RefFormTextOf(TAppBuilder(FMain), FRefFiles[K], Dfm, DfmFile) or
      not DfmObjectHeader(Dfm, Root, Cls) then Continue;
    if not AsProperty then
    begin
      if ((Kind = rfClass) or R.ClassIs(CodeInsight, FRefFiles, Cls, ClassName)) and
        (DfmRename(Dfm, Kind, Name, Name + '_', Root, True) <> Dfm) then
      begin
        Result := DfmFile;
        Exit;
      end;
      Continue;
    end;
    { a property set in a form: Name = value, of a component or a collection's item }
    D := TDfmText.Create(Dfm);
    try
      for P := 0 to D.Props.Count - 1 do
        if SameText(TDfmProp(D.Props[P]).Path, Name) or
          SameText(Copy(TDfmProp(D.Props[P]).Path, Length(TDfmProp(D.Props[P]).Path) - Length(Name), MaxInt), '.' + Name) and
          (TDfmProp(D.Props[P]).Item >= 0) then
        begin
          Result := DfmFile;
          Exit;
        end;
    finally
      D.Free;
    end;
  end;
end;

{ the class of a unit's form ('' none): its page's, else its form file's }
function TSdRefactorTools.RefFormClass(const Pas: string): string;
var
  P: TEditorPage;
  Dfm, DfmFile, Root: string;
begin
  Result := '';
  P := TAppBuilder(FMain).FindPage(Pas);
  if (P <> nil) and P.HasForm then Result := P.FormClass
  else if not (RefFormTextOf(TAppBuilder(FMain), Pas, Dfm, DfmFile) and DfmObjectHeader(Dfm, Root, Result)) then Result := '';
end;

function TSdRefactorTools.RefImplementMethods(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Items, Chosen: TList;
  Lines: TStringList;
  Cls, G, T: string;
  I: Integer;
  It: TCIMethodItem;
  D: TRefListData;
  Intf, Over: Boolean;
begin
  Result := False;
  Items := TList.Create;
  Chosen := TList.Create;
  Lines := TStringList.Create;
  try
    if not ImplementTarget(CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, Cls, Items, Error) then Exit;
    { an interface's methods and an ancestor's abstract ones checked, by where they come from }
    Intf := False;
    Over := False;
    for I := 0 to Items.Count - 1 do
    begin
      It := TCIMethodItem(Items[I]);
      G := It.Owner;
      if It.OwnerUnit <> '' then G := G + ' (' + It.OwnerUnit + ')';
      T := MethodItemText(It);
      if It.Abstract then T := T + '  (abstract)';
      Lines.AddObject(G + #9 + T, TObject(Ord(It.FromInterface or It.Abstract)));
      if It.FromInterface then Intf := True else Over := True;
    end;
    D := RefListData('Implement Methods', Format('&Methods for %s:', [Cls]), Lines);
    if Intf then
    begin
      D.ChoiceCaption := '&Visibility of the interfaces'' methods:';
      D.Choices := 'published'#13#10'private'#13#10'protected'#13#10'public';
      D.Choice := 3;
    end;
    if Over then
    begin
      D.CheckCaption := '&Call the inherited method in an override';
      D.Checked := True;
    end;
    Screen.Cursor := crDefault;
    if not TRefactorListDlg.Execute(TAppBuilder(FMain), D) then Exit;
    Screen.Cursor := crHourGlass;
    for I := 0 to Lines.Count - 1 do
      if Lines.Objects[I] <> nil then Chosen.Add(Items[I]);
    Result := PlanImplementMethods(R, CodeInsight, P.FileName, P.GetSource, Cls, Chosen, D.Choice, D.Checked, Error);
  finally
    Lines.Free;
    Chosen.Free;
    FreeObjects(Items);
    Items.Free;
  end;
end;

function TSdRefactorTools.RefEncapsulateField(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Info: TCISymbolInfo;
  Places: TList;
  Prop, T: string;
  D: TRefDlgData;
begin
  Result := False;
  Places := TList.Create;
  try
    if not EncapsulateTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Info, Places, Prop,
      T, Error) then Exit;
    D := RefDlgData('Encapsulate Field', [rrName, rrAccess, rrValue, rrCheck]);
    D.Name := Prop;
    D.Access := 3;
    D.ValueCaption := 'Field:';
    D.Value := SymbolTitle(Info) + ': ' + T;
    D.CheckCaption := '&Write through a setter method';
    Screen.Cursor := crDefault;
    if not TRefactorDlg.Execute(TAppBuilder(FMain), D) then Exit;
    Screen.Cursor := crHourGlass;
    Result := PlanEncapsulateField(R, CodeInsight, Info, Places, D.Name, T, D.Access, D.Checked, Error);
  finally
    FreeObjects(Places);
    Places.Free;
  end;
end;

function TSdRefactorTools.RefExtractConst(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Expr, Name: string;
  Local: Boolean;
  A, B: Integer;
  D: TRefDlgData;
begin
  Result := False;
  A := P.Editor.SelStart;
  B := P.Editor.SelEnd;
  if not ConstTarget(CodeInsight, P.FileName, P.GetSource, A, B, Expr, Name, Local, Error) then Exit;
  D := RefDlgData('Extract Constant', [rrName, rrChoice, rrValue, rrCheck]);
  D.Name := Name;
  D.ChoiceCaption := '&Declare it in:';
  if Local then D.Choices := 'the routine'#13#10;
  D.Choices := D.Choices + 'the unit''s implementation'#13#10'the unit''s interface';
  D.ValueCaption := 'Value:';
  D.Value := Expr;
  D.CheckCaption := '&Replace the same value everywhere there';
  D.Checked := True;
  Screen.Cursor := crDefault;
  if not TRefactorDlg.Execute(TAppBuilder(FMain), D) then Exit;
  Screen.Cursor := crHourGlass;
  { the choices of a value outside a routine begin with the implementation (Where 1) }
  Result := PlanExtractConstant(R, CodeInsight, P.FileName, P.GetSource, A, B, D.Name, D.Choice + Ord(not Local),
    D.Checked, Error);
end;

function TSdRefactorTools.RefCleanUses(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
const
  Groups: array[0..2] of string = ('Remove', 'Move to the implementation', 'Keep (reason)');
var
  Items, Kept, Lines, Chosen, Stays: TStringList;
  I, Tab: Integer;
  D: TRefListData;
begin
  Result := False;
  Items := TStringList.Create;
  Kept := TStringList.Create;
  Lines := TStringList.Create;
  Chosen := TStringList.Create;
  Stays := TStringList.Create;
  try
    if not CleanUsesTarget(R, CodeInsight, P.FileName, P.GetSource, FRefFiles, Items, Kept, Error, nil,
      CodeInsight.StdDir) then Exit;
    { what goes and moves checked; what stays for a reason unchecked, to take anyway }
    for I := 0 to Items.Count - 1 do
    begin
      Tab := Pos(#9, Items[I]);
      if Copy(Items[I], 1, Tab - 1) = 'move' then Lines.AddObject(Groups[1] + #9 + Copy(Items[I], Tab + 1, MaxInt), TObject(1))
      else Lines.AddObject(Groups[0] + #9 + Copy(Items[I], Tab + 1, MaxInt), TObject(1));
    end;
    for I := 0 to Kept.Count - 1 do Lines.AddObject(Groups[2] + #9 + Kept[I], nil);
    D := RefListData('Clean Uses', Format('&Units of %s:', [ChangeFileExt(ExtractFileName(P.FileName), '')]), Lines);
    Screen.Cursor := crDefault;
    if not TRefactorListDlg.Execute(TAppBuilder(FMain), D) then Exit;
    Screen.Cursor := crHourGlass;
    for I := 0 to Lines.Count - 1 do
    begin
      if I < Items.Count then
      begin
        if Lines.Objects[I] <> nil then Chosen.Add(Items[I]);
        Continue;
      end;
      { a unit kept for a reason and taken anyway goes; the others stay, said in the notes }
      if Lines.Objects[I] <> nil then Chosen.Add('remove'#9 + Copy(Kept[I - Items.Count], 1, Pos(':', Kept[I - Items.Count]) - 1))
      else Stays.Add(Kept[I - Items.Count]);
    end;
    Result := PlanCleanUses(R, CodeInsight, P.FileName, P.GetSource, Chosen, Stays, Error);
  finally
    Stays.Free;
    Chosen.Free;
    Lines.Free;
    Kept.Free;
    Items.Free;
  end;
end;

function TSdRefactorTools.RefSafeDelete(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Used: TStringList;
  Info: TCISymbolInfo;
  Dfm: string;
  I: Integer;
begin
  Used := TStringList.Create;
  try
    Result := PlanSafeDelete(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Used, Info, Error);
    if not Result then
    begin
      { the places that still name it }
      for I := 1 to Used.Count - 1 do
        if I <= 12 then Error := Error + #13#10 + Used[I]
        else if I = 13 then Error := Error + #13#10 + '...';
      Exit;
    end;
    { a form that names it: a component or handler of its class, a class, a property set there }
    Dfm := '';
    if Info.Kind = ckClass then Dfm := RefFormNaming(R, rfClass, Info.Name, Info.Name, False)
    else if Info.OwnerIsClass and (Info.Kind = ckField) then
      Dfm := RefFormNaming(R, rfComponent, Info.Owner, Info.Name, False)
    else if Info.OwnerIsClass and IsRoutineKind(Info.Kind) then
      Dfm := RefFormNaming(R, rfHandler, Info.Owner, Info.Name, False)
    else if Info.OwnerIsClass and (Info.Kind = ckProperty) then
      Dfm := RefFormNaming(R, rfComponent, Info.Owner, Info.Name, True);
    if Dfm <> '' then
    begin
      Error := Format('%s names %s: it is still used', [ExtractFileName(Dfm), SymbolTitle(Info)]);
      Result := False;
    end;
  finally
    Used.Free;
  end;
end;

function TSdRefactorTools.RefConstParams(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Params: TList;
  Lines: TStringList;
  I: Integer;
  C: TRefConstParam;
  D: TRefListData;
begin
  Result := False;
  Params := TList.Create;
  Lines := TStringList.Create;
  try
    if not ConstParamsTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Params, Error) then
      Exit;
    for I := 0 to Params.Count - 1 do
    begin
      C := TRefConstParam(Params[I]);
      Lines.AddObject(C.Routine + #9 + C.Param, TObject(Ord(C.Checked)));
    end;
    D := RefListData('Const Parameters', '&Parameters that can be const:', Lines);
    Screen.Cursor := crDefault;
    if not TRefactorListDlg.Execute(TAppBuilder(FMain), D) then Exit;
    Screen.Cursor := crHourGlass;
    for I := 0 to Params.Count - 1 do TRefConstParam(Params[I]).Checked := Lines.Objects[I] <> nil;
    Result := PlanConstParams(R, CodeInsight, P.FileName, P.GetSource, FRefFiles, Params, Error);
  finally
    Lines.Free;
    FreeObjects(Params);
    Params.Free;
  end;
end;

function TSdRefactorTools.RefRenameUnit(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Info: TCISymbolInfo;
  Places: TList;
  NewName: string;
begin
  Result := False;
  Places := TList.Create;
  try
    if not RenameUnitTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Info, Places, Error) then
      Exit;
    NewName := Info.Name;
    Screen.Cursor := crDefault;
    if not InputDialog(TAppBuilder(FMain), 'Rename Unit', Format('&New name for %s:', [Info.Name]), NewName, CheckNewName) then Exit;
    Screen.Cursor := crHourGlass;
    Result := PlanRenameUnit(R, CodeInsight, Info, Places, Trim(NewName), Error);
  finally
    FreeObjects(Places);
    Places.Free;
  end;
end;

function TSdRefactorTools.RefMoveToUnit(R: TRefactoring; P: TEditorPage; out Error: string): Boolean;
var
  Info: TCISymbolInfo;
  Places: TList;
  Units, Shown: TStringList;
  I: Integer;
begin
  Result := False;
  Places := TList.Create;
  Units := TStringList.Create;
  Shown := TStringList.Create;
  try
    if not MoveTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Info, Places, Units, Error) then
      Exit;
    for I := 0 to Units.Count - 1 do Shown.Add(ChangeFileExt(ExtractFileName(Units[I]), ''));
    I := 0;
    Screen.Cursor := crDefault;
    if not ListDialog(TAppBuilder(FMain), Format('Move %s to', [Info.Name]), Shown, I) or (I < 0) then Exit;
    Screen.Cursor := crHourGlass;
    Result := PlanMoveToUnit(R, CodeInsight, Info, Places, FRefFiles, Units[I], RefFormClass(Info.FileName), Error);
  finally
    Shown.Free;
    Units.Free;
    FreeObjects(Places);
    Places.Free;
  end;
end;

function TSdRefactorTools.RefMoveMembers(R: TRefactoring; P: TEditorPage; Up: Boolean; out Error: string): Boolean;
var
  Members: TList;
  Targets, Lines: TStringList;
  Cls: string;
  I: Integer;
  D: TRefListData;
begin
  Result := False;
  Members := TList.Create;
  Targets := TStringList.Create;
  Lines := TStringList.Create;
  try
    if not MembersTarget(R, CodeInsight, P.FileName, P.GetSource, P.Editor.CaretPos, FRefFiles, Up, Cls, Members, Targets,
      Error) then Exit;
    for I := 0 to Members.Count - 1 do
      Lines.AddObject(TRefMember(Members[I]).Text, TObject(Ord(TRefMember(Members[I]).Checked)));
    if Up then
    begin
      D := RefListData('Pull Members Up', Format('&Members of %s:', [Cls]), Lines);
      D.ChoiceCaption := '&Into the ancestor:';
      D.Choices := Targets.Text;
    end
    else
      D := RefListData('Push Members Down', Format('&Members of %s, into %s:', [Cls, Targets.CommaText]), Lines);
    Screen.Cursor := crDefault;
    if not TRefactorListDlg.Execute(TAppBuilder(FMain), D) then Exit;
    Screen.Cursor := crHourGlass;
    for I := 0 to Members.Count - 1 do TRefMember(Members[I]).Checked := Lines.Objects[I] <> nil;
    if Up then Result := PlanPullUp(R, CodeInsight, P.FileName, P.GetSource, Cls, Members, FRefFiles, Targets[D.Choice], Error)
    else Result := PlanPushDown(R, CodeInsight, P.FileName, P.GetSource, Cls, Members, FRefFiles, Error);
  finally
    Lines.Free;
    Targets.Free;
    FreeObjects(Members);
    Members.Free;
  end;
end;

{ the files a refactoring renames (Rename Unit's unit and its form): an open unit's page saved under
  its new name - its form with it - and the old files deleted; a closed unit's files renamed }
procedure TSdRefactorTools.RefRenameFiles(R: TRefactoring; var Problems: string);
var
  I: Integer;
  OldF, NewF: string;
  P: TEditorPage;
begin
  for I := 0 to R.Renames.Count - 1 do
  begin
    OldF := R.Renames.Names[I];
    NewF := Copy(R.Renames[I], Length(OldF) + 2, MaxInt);
    try
      if SameText(ExtractFileExt(OldF), '.dfm') then
      begin
        P := TAppBuilder(FMain).FindPage(ChangeFileExt(NewF, '.pas'));
        if (P <> nil) and P.HasForm then Continue;
      end;
      P := TAppBuilder(FMain).FindPage(OldF);
      if P <> nil then
      begin
        if not TAppBuilder(FMain).SavePageAs(P, NewF) then
        begin
          Problems := Problems + #13#10 + Format('%s could not be saved as %s', [ExtractFileName(OldF), ExtractFileName(NewF)]);
          Continue;
        end;
        TAppBuilder(FMain).UpdatePageTab(P);
        DeleteFileU(OldF);
        if P.HasForm then DeleteFileU(ChangeFileExt(OldF, '.dfm'));
      end
      else if not RenameFileU(OldF, NewF) then
        Problems := Problems + #13#10 + Format('%s could not be renamed %s: %s', [ExtractFileName(OldF), ExtractFileName(NewF),
          SysErrorMessage(GetLastError)]);
    finally
      TAppBuilder(FMain).FormMapStale := True;
      CodeInsight.InvalidateFile(OldF);
      CodeInsight.InvalidateFile(NewF);
    end;
  end;
end;

{ a file's text now, as the refactoring read it (a form file's through its unit) }
function TSdRefactorTools.RefCurrentText(const FileName: string; out Text: string): Boolean;
var
  DfmFile: string;
begin
  if SameText(ExtractFileExt(FileName), '.dfm') then
    Result := RefFormTextOf(TAppBuilder(FMain), ChangeFileExt(FileName, '.pas'), Text, DfmFile)
  else
    Result := RefGetSource(FileName, Text);
end;

procedure TSdRefactorTools.RefShow(R: TRefactoring);
begin
  FRefView.ShowPlan(R);
  FRefPanel.StatusText := FRefView.Summary;
  FRefPanel.ShowStatus := True;
  TAppBuilder(FMain).ShowDockPanel(FRefPanel, True);
end;

{ the changes of a refactoring to file F made in its open page P, the last first (the places before them
  stay where they are), as one undo step }
procedure TSdRefactorTools.RefEditPage(P: TEditorPage; R: TRefactoring; const F: string);
var
  Ed: TSciEdit;
  K: Integer;
begin
  Ed := P.Editor;
  Ed.BeginUndo;
  try
    for K := R.Edits.Count - 1 downto 0 do
      with TRefEdit(R.Edits[K]) do
        if SameText(FileName, F) and not Excluded then Ed.ReplaceRange(Start, Len, Text, True);
  finally
    Ed.EndUndo;
  end;
  TAppBuilder(FMain).MainServices.PageChanged(P);
end;

procedure TSdRefactorTools.RefApply(Sender: TObject);
var
  R: TRefactoring;
  Files: TStringList;
  I, K: Integer;
  F, Cur, NewDfm, Pas, Title: string;
  P: TEditorPage;
  FR: TRefFormRename;
  Problems: string;
  Prj: TSdProject;
  E: TSdEncoding;
  Changed: Boolean;
begin
  R := FRefView.Plan;
  if R = nil then Exit;
  Files := TStringList.Create;
  try
    R.GetFiles(Files);
    for I := 0 to Files.Count - 1 do
      if not RefCurrentText(Files[I], Cur) or (Cur <> R.Source(Files[I])) then
      begin
        MessageBox(TAppBuilder(FMain).Handle, PChar(Format('%s has changed since the refactoring was prepared. Run the refactoring again.',
          [ExtractFileName(Files[I])])), 'Refactor', MB_OK or MB_ICONWARNING);
        Exit;
      end;
    Problems := '';
    Screen.Cursor := crHourGlass;
    HistoryBeginMoment;
    try
      for I := 0 to Files.Count - 1 do
      begin
        F := Files[I];
        { every change of the file left out (the Refactorings view's boxes) }
        if not R.FileChanged(F) then Continue;
        try
          if SameText(ExtractFileExt(F), '.dfm') then
          begin
            NewDfm := R.NewText(F);
            Pas := ChangeFileExt(F, '.pas');
            P := TAppBuilder(FMain).FindPage(Pas);
            if (P <> nil) and P.HasForm then
            begin
              if P.FormTextPage <> nil then
                P.FormTextPage.SetSourceUndoable(NewDfm)
              else
              begin
                { the form's own names through its designer: the field and the handler follow there }
                if P.Designer <> nil then
                  for K := 0 to R.FormRenames.Count - 1 do
                  begin
                    FR := TRefFormRename(R.FormRenames[K]);
                    if (FR.Kind = rfClass) and SameText(P.FormClass, FR.OldName) then
                      P.FormClassRenamed(FR.NewName, NewDfm)
                    else if (FR.Kind <> rfClass) and SameText(P.FormClass, FR.ClassName) then
                      DesignerRename(P.Designer, FR.Kind = rfComponent, FR.OldName, FR.NewName);
                  end;
                if P.CurrentDfm <> NewDfm then P.TakeChangedForm(NewDfm);
              end;
            end
            else
            begin
              if DfmIsBinary(ReadFileU(F)) then WriteFileU(F, DfmTextToBinary(NewDfm)) else WriteFileU(F, NewDfm);
              TAppBuilder(FMain).FormMapStale := True;      // the form's class may be another one now
            end;
          end
          else
          begin
            P := TAppBuilder(FMain).FindPage(F);
            if P <> nil then
              RefEditPage(P, R, F)
            else
            begin
              RewriteSourceFile(F, R.NewText(F), TAppBuilder(FMain).SourceEncoding(F), 'Refactoring');
              CodeInsight.InvalidateFile(F);
            end;
          end;
        except
          on Ex: Exception do
          begin
            ReportCaughtError('refactoring applied to ' + ExtractFileName(F), Ex);
            Problems := Problems + #13#10 + ExtractFileName(F) + ': ' + Ex.Message;
          end;
        end;
      end;
      { a project's source changed: its units as it names them now; then the files renamed }
      Changed := R.Renames.Count > 0;
      for I := 0 to Files.Count - 1 do
      begin
        Prj := TAppBuilder(FMain).OpenGroup.LoadedProjectOf(Files[I]);
        if Prj = nil then Continue;
        Cur := TAppBuilder(FMain).SourceAndEncoding(Files[I], E);
        Prj.ParseSource(Cur, E);
        Changed := True;
      end;
      RefRenameFiles(R, Problems);
      if Changed then
      begin
        TAppBuilder(FMain).RefreshProjectTree;
        TAppBuilder(FMain).ConfigureCodeInsight;
      end;
    finally
      HistoryEndMoment;
      Screen.Cursor := crDefault;
    end;
  finally
    Files.Free;
  end;
  Title := R.Title;
  FRefView.Clear;
  FRefPanel.StatusText := 'Applied: ' + Title;
  TAppBuilder(FMain).UpdateStatus;
  if Problems <> '' then
    MessageBox(TAppBuilder(FMain).Handle, PChar('Some changes could not be made:' + Problems), 'Refactor', MB_OK or MB_ICONWARNING);
end;

procedure TSdRefactorTools.RefDiscard(Sender: TObject);
begin
  FRefView.Clear;
  FRefPanel.StatusText := '';
  FRefPanel.ShowStatus := False;
end;

{ a change opened: its line in the code; a form file's change: the unit's form }
procedure TSdRefactorTools.RefOpen(Sender: TObject; const FileName: string; Line: Integer);
begin
  if SameText(ExtractFileExt(FileName), '.dfm') then
  begin
    TAppBuilder(FMain).NavMark;
    TAppBuilder(FMain).OpenFileView(ChangeFileExt(FileName, '.pas'), True, True);
  end
  else
    TAppBuilder(FMain).ShowFileLine(FileName, Line, 1);
end;

end.
