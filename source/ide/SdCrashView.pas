{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdCrashView;

{ D6 Studio - the Crash Reports view: the exception reports of the programs built with Project | Options | Linker |
  Report unhandled exceptions (SdCrashReports) - the active project's program's, which Refresh reads from its files
  (OnProgram: the program), and those of the report files opened or dropped on the view. Reports of one crash - the
  same class, message and top of the stack in one build - are one row with their count, versions and last time, newest
  first; under it each report, its stack, the exceptions before it and the other threads, each frame with its source
  line. The frames a report left without a routine or a line are named from the build archive's map of that build
  (TCrashResolver). Go to Code opens a frame's line, else the first line of the program's code below the row
  (OnOpen; OnFindSource gives a file named without its folder its place); Copy and Save As give the reports of the row
  as text, Delete takes them out of their files. A tree in the first column of a list (SdTreeList). A view made once
  (TSdView), docked by the IDE. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, ComCtrls, ToolWin, Menus, ActnList,
  Clipbrd, SdUI, SdIcons, SdBaseView, SdTreeList, SdCrashReports;

type
  TCrashNodeKind = (ckGroup, ckReport, ckPart, ckFrame);

  { a row of the view: a crash (its reports), a report, a part of a report with a stack, a frame }
  TCrashNode = class
  private
    FChildren: TList;
    function GetChild(I: Integer): TCrashNode;
    function GetCount: Integer;
  public
    Kind: TCrashNodeKind;
    Caption: string;
    Parent: TCrashNode;
    Report: TCrashReport;            // the report of the row (a crash's: its newest; nil the root)
    Frame: TCrashFrame;              // a frame row's
    Opened: Boolean;
    Reports: TList;                  // a crash's reports (TCrashReport), newest first
    constructor Create(AParent: TCrashNode; AKind: TCrashNodeKind; const ACaption: string);
    destructor Destroy; override;
    function Add(N: TCrashNode): TCrashNode;
    { the first frame with a source line at or below the row (nil: none) }
    function FirstSourceFrame: TCrashNode;
    property Children[I: Integer]: TCrashNode read GetChild; default;
    property ChildCount: Integer read GetCount;
  end;

  TSdTextFunc = function: string of object;
  TSdFindSourceFunc = function(const Name: string): string of object;

  TCrashReportsView = class(TSdView)
    Bar: TToolBar;
    tbGoto: TToolButton;
    tbRefresh: TToolButton;
    tbOpen: TToolButton;
    tbSep1: TToolButton;
    tbExpand: TToolButton;
    tbCollapse: TToolButton;
    tbSep2: TToolButton;
    tbCopy: TToolButton;
    tbSave: TToolButton;
    tbDelete: TToolButton;
    CrashList: TListView;
    Actions: TActionList;
    aCrashGoto: TAction;
    aCrashRefresh: TAction;
    aCrashOpen: TAction;
    aCrashExpand: TAction;
    aCrashCollapse: TAction;
    aCrashCopy: TAction;
    aCrashSave: TAction;
    aCrashDelete: TAction;
    CrashPopup: TPopupMenu;
    pmGoto: TMenuItem;
    pmCopy: TMenuItem;
    pmSave: TMenuItem;
    pmDelete: TMenuItem;
    pmSep1: TMenuItem;
    pmExpand: TMenuItem;
    pmCollapse: TMenuItem;
    pmSep2: TMenuItem;
    pmRefresh: TMenuItem;
    pmOpen: TMenuItem;
    procedure Command(Sender: TObject);
    procedure CrashListColumnClick(Sender: TObject; Column: TListColumn);
    procedure CrashListDblClick(Sender: TObject);
    procedure CrashListKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure CrashListMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
  private
    FRoot: TCrashNode;
    FTree: TSdTreeList;
    FReports: TList;                 // every report read (TCrashReport)
    FOpened: TStringList;            // the report files opened or dropped
    FFiles: TStringList;             // the files of the reports shown
    FOnOpen: TSdOpenEvent;
    FOnProgram: TSdTextFunc;
    FOnFindSource: TSdFindSourceFunc;
    FOnChanged: TNotifyEvent;
    function SelectedNode: TCrashNode;
    procedure FreeReports;
    procedure Build;
    procedure FilesDropped(Control: TControl; Files: TStrings);
    { the reports of the row (a crash's all, else its report; none: every one) }
    procedure RowReports(L: TList);
    function ReportsText(L: TList): string;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure UpdateCommands; override;
    { the reports read again: the active project's program's files and those opened }
    procedure Refresh;
    { report files added to those shown }
    procedure OpenFiles(Files: TStrings);
    { the counts for the status line ('' none) }
    function Summary: string;
    { the rows shown for the test instance's state dump: each its name after a '>' per level, '=' and its count,
      version and where, '*' when chosen, then ';' }
    function DebugText: string;
    property OnOpen: TSdOpenEvent read FOnOpen write FOnOpen;
    property OnProgram: TSdTextFunc read FOnProgram write FOnProgram;
    property OnFindSource: TSdFindSourceFunc read FOnFindSource write FOnFindSource;
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
  end;

implementation

uses
  SdDialogs, SdFileNames;

{$R *.dfm}

{ ---------------------------------------------------------------- the rows }

constructor TCrashNode.Create(AParent: TCrashNode; AKind: TCrashNodeKind; const ACaption: string);
begin
  inherited Create;
  Parent := AParent;
  Kind := AKind;
  Caption := ACaption;
  FChildren := TList.Create;
  Reports := TList.Create;
end;

destructor TCrashNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to FChildren.Count - 1 do TObject(FChildren[I]).Free;
  FChildren.Free;
  Reports.Free;
  inherited Destroy;
end;

function TCrashNode.GetChild(I: Integer): TCrashNode;
begin
  Result := TCrashNode(FChildren[I]);
end;

function TCrashNode.GetCount: Integer;
begin
  Result := FChildren.Count;
end;

function TCrashNode.Add(N: TCrashNode): TCrashNode;
begin
  N.Parent := Self;
  FChildren.Add(N);
  Result := N;
end;

function TCrashNode.FirstSourceFrame: TCrashNode;
var
  I: Integer;
begin
  Result := nil;
  if (Kind = ckFrame) and (Frame.Line > 0) then
  begin
    Result := Self;
    Exit;
  end;
  for I := 0 to ChildCount - 1 do
  begin
    Result := Children[I].FirstSourceFrame;
    if Result <> nil then Exit;
  end;
end;

{ the frames of a stack as rows under N }
procedure AddFrames(N: TCrashNode; R: TCrashReport; const Frames: TCrashFrames);
var
  I: Integer;
  F: TCrashNode;
begin
  for I := 0 to Length(Frames) - 1 do
  begin
    F := N.Add(TCrashNode.Create(N, ckFrame, FrameCaption(Frames[I])));
    F.Report := R;
    F.Frame := Frames[I];
  end;
end;

{ a part with a stack of its own (an exception before, a thread) under N }
procedure AddStack(N: TCrashNode; R: TCrashReport; S: TCrashStack);
var
  P: TCrashNode;
begin
  P := N.Add(TCrashNode.Create(N, ckPart, S.Title));
  P.Report := R;
  AddFrames(P, R, S.Frames);
end;

{ R's row under G: its stack open, the exceptions before it and the other threads under it }
procedure AddReport(G: TCrashNode; R: TCrashReport);
var
  N, P: TCrashNode;
  I: Integer;
begin
  N := G.Add(TCrashNode.Create(G, ckReport, R.TimeText + '  ' + R.Outcome));
  N.Report := R;
  P := N.Add(TCrashNode.Create(N, ckPart, 'Stack'));
  P.Report := R;
  P.Opened := True;
  AddFrames(P, R, R.Stack);
  if R.Before.Count > 0 then
  begin
    P := N.Add(TCrashNode.Create(N, ckPart, 'Exceptions before it'));
    P.Report := R;
    for I := 0 to R.Before.Count - 1 do AddStack(P, R, TCrashStack(R.Before[I]));
  end;
  if R.Threads.Count > 0 then
  begin
    P := N.Add(TCrashNode.Create(N, ckPart, 'Threads'));
    P.Report := R;
    for I := 0 to R.Threads.Count - 1 do AddStack(P, R, TCrashStack(R.Threads[I]));
  end;
end;

{ a crash's versions, one each, newest first }
function GroupVersions(G: TCrashNode): string;
var
  I: Integer;
  V: string;
begin
  Result := '';
  for I := 0 to G.Reports.Count - 1 do
  begin
    V := TCrashReport(G.Reports[I]).Version;
    if (V <> '') and (Pos(', ' + V + ', ', ', ' + Result + ', ') = 0) then
      if Result = '' then Result := V else Result := Result + ', ' + V;
  end;
end;

function NodeWhere(N: TCrashNode): string;
var
  F: TCrashNode;
begin
  F := N.FirstSourceFrame;
  if F <> nil then Result := FrameWhere(F.Frame) else Result := '';
end;

type
  { the crashes in the list }
  TCrashTree = class(TSdTreeList)
  protected
    function ChildCount(Node: TObject): Integer; override;
    function Child(Node: TObject; I: Integer): TObject; override;
    function ParentOf(Node: TObject): TObject; override;
    function Opened(Node: TObject): Boolean; override;
    procedure SetOpened(Node: TObject; Value: Boolean); override;
    procedure RowTexts(Node: TObject; var Caption: string; var Image: Integer; Cells: TStrings); override;
    function RowName(Node: TObject): string; override;
    procedure SortTree(Col: Integer; Desc: Boolean); override;
    function ColumnHint(Col: Integer): string; override;
    function CellHint(Node: TObject; Col: Integer): string; override;
  end;

function TCrashTree.ChildCount(Node: TObject): Integer;
begin
  Result := TCrashNode(Node).ChildCount;
end;

function TCrashTree.Child(Node: TObject; I: Integer): TObject;
begin
  Result := TCrashNode(Node)[I];
end;

function TCrashTree.ParentOf(Node: TObject): TObject;
begin
  Result := TCrashNode(Node).Parent;
end;

function TCrashTree.Opened(Node: TObject): Boolean;
begin
  Result := TCrashNode(Node).Opened;
end;

procedure TCrashTree.SetOpened(Node: TObject; Value: Boolean);
begin
  TCrashNode(Node).Opened := Value;
end;

function TCrashTree.RowName(Node: TObject): string;
begin
  Result := TCrashNode(Node).Caption;
end;

procedure TCrashTree.RowTexts(Node: TObject; var Caption: string; var Image: Integer; Cells: TStrings);
const
  Icons: array[TCrashNodeKind] of TSdIcon = (iiError, iiWarning, iiModules, iiProcedure);
var
  N: TCrashNode;
begin
  N := TCrashNode(Node);
  Caption := N.Caption;
  Image := IconIndex(Icons[N.Kind]);
  case N.Kind of
    ckGroup:
      begin
        Cells.Add(IntToStr(N.Reports.Count));
        Cells.Add(GroupVersions(N));
        Cells.Add(TCrashReport(N.Reports[0]).TimeText);
        Cells.Add(NodeWhere(N));
      end;
    ckReport:
      begin
        Cells.Add('');
        Cells.Add(N.Report.Version);
        Cells.Add(N.Report.TimeText);
        Cells.Add(NodeWhere(N));
      end;
    ckFrame:
      begin
        Cells.Add('');
        Cells.Add('');
        Cells.Add('');
        Cells.Add(FrameWhere(N.Frame));
      end;
  else
    Cells.Add('');
    Cells.Add('');
    Cells.Add('');
    Cells.Add('');
  end;
end;

{ the crashes by their count, version, last time or place; the reports by their time - each newest first unless Desc
  turns it }
function CompareCrashes(Col: Integer; A, B: TCrashNode): Integer;
begin
  case Col of
    1: Result := A.Reports.Count - B.Reports.Count;
    2: Result := CompareText(GroupVersions(A), GroupVersions(B));
    4: Result := CompareText(NodeWhere(A), NodeWhere(B));
  else
    if Col = 0 then Result := CompareText(A.Caption, B.Caption)
    else if TCrashReport(A.Reports[0]).Time < TCrashReport(B.Reports[0]).Time then Result := -1
    else if TCrashReport(A.Reports[0]).Time > TCrashReport(B.Reports[0]).Time then Result := 1
    else Result := 0;
  end;
end;

procedure TCrashTree.SortTree(Col: Integer; Desc: Boolean);
var
  R: TCrashNode;
  I, J: Integer;
  T: Pointer;
begin
  R := TCrashNode(Root);
  if R = nil then Exit;
  { few crashes: a plain insertion sort of the root's rows }
  for I := 1 to R.ChildCount - 1 do
  begin
    J := I;
    while (J > 0) and ((CompareCrashes(Col, R[J - 1], R[J]) > 0) = not Desc) and
      (CompareCrashes(Col, R[J - 1], R[J]) <> 0) do
    begin
      T := R.FChildren[J];
      R.FChildren[J] := R.FChildren[J - 1];
      R.FChildren[J - 1] := T;
      Dec(J);
    end;
  end;
end;

function TCrashTree.ColumnHint(Col: Integer): string;
begin
  case Col of
    1: Result := 'Count'#13#10'The reports of the crash: its class, message and top of the stack in one build';
    2: Result := 'Version'#13#10'The versions of the program the reports came from';
    3: Result := 'Time'#13#10'When the program wrote the report (the newest of the crash)';
    4: Result := 'Where'#13#10'The first line of the program''s code in the stack';
  else
    Result := '';
  end;
end;

function TCrashTree.CellHint(Node: TObject; Col: Integer): string;
var
  N: TCrashNode;
begin
  Result := '';
  N := TCrashNode(Node);
  if (Col = 4) and (N.Kind = ckFrame) then
  begin
    Result := Format('%s + $%.8x', [N.Frame.Module, N.Frame.Offset]);
    if N.Frame.FromMap then Result := Result + #13#10'Named from the map of its build (the build archive)';
  end
  else if (Col = 3) and (N.Report <> nil) then
    Result := N.Report.ProgramPath + #13#10 + N.Report.FileName;
end;

{ ---------------------------------------------------------------- the view }

constructor TCrashReportsView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FRoot := TCrashNode.Create(nil, ckGroup, '');
  FReports := TList.Create;
  FOpened := TStringList.Create;
  FFiles := TStringList.Create;
  FTree := TCrashTree.Create(CrashList);
  FTree.ShowRoot := False;
  FTree.SetColumns(['Count', 'Version', 'Time', 'Where']);
  AcceptFileDrops(CrashList, FilesDropped);
end;

destructor TCrashReportsView.Destroy;
begin
  FTree.Free;
  FRoot.Free;
  FreeReports;
  FReports.Free;
  FOpened.Free;
  FFiles.Free;
  inherited Destroy;
end;

procedure TCrashReportsView.FreeReports;
var
  I: Integer;
begin
  for I := 0 to FReports.Count - 1 do TObject(FReports[I]).Free;
  FReports.Clear;
end;

function TCrashReportsView.SelectedNode: TCrashNode;
begin
  Result := TCrashNode(FTree.Selected);
end;

function CompareNewest(A, B: Pointer): Integer;
begin
  if TCrashReport(A).Time > TCrashReport(B).Time then Result := -1
  else if TCrashReport(A).Time < TCrashReport(B).Time then Result := 1
  else Result := 0;
end;

{ the rows of FReports: a crash per key, its reports newest first, the crashes newest first }
procedure TCrashReportsView.Build;
var
  Keys: TStringList;
  I, K: Integer;
  R: TCrashReport;
  G: TCrashNode;
begin
  FTree.SetRoot(nil);
  FRoot.Free;
  FRoot := TCrashNode.Create(nil, ckGroup, '');
  FReports.Sort(CompareNewest);
  Keys := TStringList.Create;
  try
    Keys.Sorted := True;
    for I := 0 to FReports.Count - 1 do
    begin
      R := TCrashReport(FReports[I]);
      if Keys.Find(R.Key, K) then G := TCrashNode(Keys.Objects[K])
      else
      begin
        if R.Msg <> '' then G := TCrashNode.Create(FRoot, ckGroup, R.ExClass + ': ' + R.Msg)
        else G := TCrashNode.Create(FRoot, ckGroup, R.ExClass);
        G.Report := R;
        FRoot.Add(G);
        Keys.AddObject(R.Key, G);
      end;
      G.Reports.Add(R);
      AddReport(G, R);
    end;
  finally
    Keys.Free;
  end;
  { one crash: its reports shown }
  if FRoot.ChildCount = 1 then FRoot[0].Opened := True;
  FTree.SetRoot(FRoot);
  if Assigned(FOnChanged) then FOnChanged(Self);
end;

procedure TCrashReportsView.Refresh;
var
  I: Integer;
  Resolver: TCrashResolver;
begin
  FreeReports;
  FFiles.Clear;
  if Assigned(FOnProgram) then CrashReportFiles(FOnProgram(), FFiles);
  for I := 0 to FOpened.Count - 1 do
    if FFiles.IndexOf(FOpened[I]) < 0 then FFiles.Add(FOpened[I]);
  for I := 0 to FFiles.Count - 1 do ReadCrashReports(FFiles[I], FReports);
  Resolver := TCrashResolver.Create;
  try
    for I := 0 to FReports.Count - 1 do Resolver.Resolve(TCrashReport(FReports[I]));
  finally
    Resolver.Free;
  end;
  Build;
end;

procedure TCrashReportsView.OpenFiles(Files: TStrings);
var
  I: Integer;
begin
  for I := 0 to Files.Count - 1 do
    if FileExistsU(Files[I]) and (FOpened.IndexOf(Files[I]) < 0) then FOpened.Add(Files[I]);
  Refresh;
end;

procedure TCrashReportsView.FilesDropped(Control: TControl; Files: TStrings);
begin
  OpenFiles(Files);
end;

function TCrashReportsView.Summary: string;
begin
  Result := '';
  if FReports.Count = 0 then Exit;
  if FReports.Count = 1 then Result := '1 report' else Result := Format('%d reports', [FReports.Count]);
  if FRoot.ChildCount = 1 then Result := Result + ' of 1 crash'
  else Result := Result + Format(' of %d crashes', [FRoot.ChildCount]);
end;

function TCrashReportsView.DebugText: string;
var
  I: Integer;
  N: TCrashNode;
  S: string;
  Cells: TStringList;
begin
  Result := '';
  Cells := TStringList.Create;
  try
    for I := 0 to FTree.RowCount - 1 do
    begin
      N := TCrashNode(FTree.RowNode(I));
      Cells.Clear;
      FTree.RowCells(I, Cells);
      S := StringOfChar('>', FTree.RowDepth(I)) + N.Caption + '=' + Cells.CommaText;
      if FTree.RowSelected(I) then S := S + '*';
      Result := Result + S + ';';
    end;
  finally
    Cells.Free;
  end;
end;

procedure TCrashReportsView.RowReports(L: TList);
var
  N: TCrashNode;
  I: Integer;
begin
  N := SelectedNode;
  if N = nil then
  begin
    for I := 0 to FReports.Count - 1 do L.Add(FReports[I]);
    Exit;
  end;
  while (N.Parent <> nil) and (N.Parent <> FRoot) and (N.Kind <> ckReport) do N := N.Parent;
  if N.Kind = ckGroup then
    for I := 0 to N.Reports.Count - 1 do L.Add(N.Reports[I])
  else if N.Report <> nil then
    L.Add(N.Report);
end;

function TCrashReportsView.ReportsText(L: TList): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to L.Count - 1 do Result := Result + TCrashReport(L[I]).Text + #13#10;
end;

procedure TCrashReportsView.CrashListMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  FTree.MouseDown(Button, X, Y);
end;

procedure TCrashReportsView.CrashListDblClick(Sender: TObject);
begin
  if FTree.DblClickOpens then RunCommand(aCrashGoto);
end;

procedure TCrashReportsView.CrashListKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  CommandKey(Key, Shift, False, aCrashGoto, nil, aCrashDelete);
  if Key <> 0 then FTree.KeyDown(Key);
end;

procedure TCrashReportsView.CrashListColumnClick(Sender: TObject; Column: TListColumn);
begin
  FTree.ColumnClick(Column);
end;

procedure TCrashReportsView.UpdateCommands;
var
  Any: Boolean;
begin
  Any := FReports.Count > 0;
  aCrashGoto.Enabled := Any;
  aCrashExpand.Enabled := Any;
  aCrashCollapse.Enabled := Any;
  aCrashCopy.Enabled := Any;
  aCrashSave.Enabled := Any;
  aCrashDelete.Enabled := Any;
end;

procedure TCrashReportsView.Command(Sender: TObject);
var
  N, F: TCrashNode;
  L: TList;
  Files: TStringList;
  I, Done: Integer;
  Name, Path: string;
begin
  if Sender = aCrashGoto then
  begin
    { the row chosen, else the first line of code of all the reports }
    N := SelectedNode;
    if N = nil then N := FRoot;
    F := N.FirstSourceFrame;
    if F = nil then
      MessageBox(Handle, 'No frame of these reports names a line of the program''s code: the reports of a program ' +
        'built with Report unhandled exceptions do, and the build archive names those of its earlier builds.',
        'Crash Reports', MB_OK or MB_ICONINFORMATION)
    else if Assigned(FOnOpen) then
    begin
      Path := F.Frame.SrcFile;
      if Assigned(FOnFindSource) then Path := FOnFindSource(Path);
      FOnOpen(Self, Path, F.Frame.Line);
    end;
  end
  else if Sender = aCrashRefresh then
    Refresh
  else if Sender = aCrashOpen then
  begin
    Files := TStringList.Create;
    try
      if BrowseFiles('Open Crash Reports', 'Crash reports (*.crash.txt)|*.crash.txt|Text files (*.txt)|*.txt|' +
        'All files (*.*)|*.*', Files) then OpenFiles(Files);
    finally
      Files.Free;
    end;
  end
  else if (Sender = aCrashExpand) or (Sender = aCrashCollapse) then
    FTree.OpenAll(Sender = aCrashExpand)
  else
  begin
    L := TList.Create;
    try
      RowReports(L);
      if L.Count = 0 then Exit;
      if Sender = aCrashCopy then
        Clipboard.AsText := ReportsText(L)
      else if Sender = aCrashSave then
      begin
        Name := ChangeFileExt(TCrashReport(L[0]).ProgramName, '') + '.crash.txt';
        if BrowseFile('Save Crash Reports', 'Crash reports (*.crash.txt)|*.crash.txt|Text files (*.txt)|*.txt',
          Name, bfSave, 'txt') then
          WriteFileU(Name, #$EF#$BB#$BF + ReportsText(L));
      end
      else if Sender = aCrashDelete then
      begin
        if L.Count = 1 then Name := 'Delete this report from its file?'
        else Name := Format('Delete these %d reports from their files?', [L.Count]);
        if MessageBox(Handle, PChar(Name), 'Crash Reports', MB_YESNO or MB_ICONQUESTION) <> IDYES then Exit;
        Done := 0;
        for I := 0 to L.Count - 1 do
          if DeleteCrashReport(TCrashReport(L[I])) then Inc(Done);
        if Done < L.Count then
          MessageBox(Handle, 'A report file could not be written: its reports stay.', 'Crash Reports',
            MB_OK or MB_ICONERROR);
        Refresh;
      end;
    finally
      L.Free;
    end;
  end;
end;

end.
