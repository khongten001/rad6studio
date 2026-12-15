{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdRunTools;

{ D6 Studio - the program the IDE runs, watched, for the main window: Run | Profile (SdProfSampler's sampling, the
  Profiler view, the profiles' heat in the editor), the Diagnostic Tools (the program's processor and memory, the
  debugger's events on its lane), FastMM4's leak reports of the programs debugged (the Memory Leaks view), the
  snapshots of their heap (the Heap Snapshots view) and the exception reports of the programs built with them (the
  Crash Reports view). The main form (SdMain's TAppBuilder) owns one TSdRunTools. }

interface

uses
  Windows, Classes, Forms, SdDock, SdEditorPage, SdDbgEngine, SdDbgLeaks, SdDbgHeap, SdProfSampler, SdProfile,
  SdProfilerView, SdLeaksView, SdHeapView, SdDiagView, SdCrashView, SdProject;

type
  TSdRunTools = class
  private
    FMain: TForm;                    // the main form (TAppBuilder: this unit's interface cannot name it)
    FProfView: TProfilerView;        // Run | Profile: the profiles
    FProfPanel: TSdDockPanel;        // ... its view of the dock
    FLeaksView: TLeaksView;          // FastMM4's leak reports of the programs debugged
    FLeaksPanel: TSdDockPanel;       // ... its view of the dock
    FHeapView: THeapView;            // the snapshots of the heap of the programs debugged
    FHeapPanel: TSdDockPanel;        // ... its view of the dock
    FHeapDirProject: string;         // the project the view's SnapshotDir is of
    FCrashView: TCrashReportsView;   // the exception reports of the programs built with them
    FCrashPanel: TSdDockPanel;       // ... its view of the dock
    FDiagView: TDiagToolsView;       // the processor and memory of the program the IDE runs
    FDiagPanel: TSdDockPanel;        // ... its view of the dock
    FDiagPid: Cardinal;              // ... the process it follows (0: none)
    FDiagStops: Integer;             // ... the debugger's StopCount it has marked
    FSampler: TSdSamplerBase;        // the run being profiled (nil: none)
    FProfProcess: THandle;           // ... its program
    FProfProject: string;            // ... its project
    FProfDirProject: string;         // the project the view's ProfileDir is of
    procedure ProfileStop(Sender: TObject);
    procedure ProfileSnapshot(Sender: TObject);
    procedure ProfileTick(Sender: TObject);
    procedure ProfileHeatChanged(Sender: TObject);
    procedure ProfileFinish;
    function ProfileWin64(P: TSdProject; const Exe: string; Dirs: TStrings): TSdSamplerBase;
    procedure ProfileShow(P: TSdProfile);
    procedure LeaksChanged(Sender: TObject);
    procedure LeaksRecordStacks(Sender: TObject);
    procedure CrashChanged(Sender: TObject);
    function CrashProgram: string;
    function CrashFindSource(const Name: string): string;
    procedure HeapTake(Sender: TObject);
    procedure HeapChanged(Sender: TObject);
    procedure DiagTick(Sender: TObject);
  public
    constructor Create(Main: TForm);
    { the Profiler, Memory Leaks, Heap Snapshots and Crash Reports views as tabs of Bottom's group in Dock, the
      Diagnostic Tools in RightFull: hidden }
    procedure MakeViews(Dock: TSdDock; Bottom: TSdDockPanel; RightFull: TSdDockArea);
    { the main form closes: the sampling ends, the program runs on }
    procedure EndRuns;
    { Run | Profile and the view's Run }
    procedure ProfileRun(Sender: TObject);
    { the profile's heat on Page while the view shows it }
    procedure ApplyProfileHeat(Page: TEditorPage);
    { the debugger's report of FastMM4's leaks (TDebugger.OnLeaks) }
    procedure DebugLeaks(Sender: TObject; Report: TDbgLeakNode);
    { the debugger's snapshot of the program's heap (TDebugger.OnHeapSnapshot) }
    procedure DebugHeap(Sender: TObject; Snapshot: TDbgHeapSnapshot; const Error: string);
    { the Diagnostic Tools follow the program of the debug session }
    procedure DiagFollowDebugger;
    { an event of the debugger's log on the Diagnostic Tools' lane (TDebugController.OnLogEvent) }
    procedure DiagLogEvent(Sender: TObject; Kind: TDbgLogKind; const Text: string);
    { the Diagnostic Tools follow the program started with process id Pid, called Name }
    procedure DiagStart(Pid: Cardinal; const Name: string);
    { the Profiler and Heap Snapshots views' commands' state, their folders of profiles and snapshots the active
      project's }
    procedure UpdateActions(CanRun: Boolean);
    property Sampler: TSdSamplerBase read FSampler;
    property ProfView: TProfilerView read FProfView;
    property ProfPanel: TSdDockPanel read FProfPanel;
    property LeaksView: TLeaksView read FLeaksView;
    property LeaksPanel: TSdDockPanel read FLeaksPanel;
    property HeapView: THeapView read FHeapView;
    property HeapPanel: TSdDockPanel read FHeapPanel;
    property CrashView: TCrashReportsView read FCrashView;
    property CrashPanel: TSdDockPanel read FCrashPanel;
    property DiagView: TDiagToolsView read FDiagView;
    property DiagPanel: TSdDockPanel read FDiagPanel;
  end;

implementation

uses
  SysUtils, Graphics, Controls, WindowsEx, SdMain, SdUI, SdSettings, SdFileNames, SdDialogs, SdRefactor,
  SdDebugUI, SdDebuggerOptions, SdProcStats, SdDbgRemote, SdEnvOptions, SdEncoding;

constructor TSdRunTools.Create(Main: TForm);
begin
  inherited Create;
  FMain := Main;
end;

procedure TSdRunTools.MakeViews(Dock: TSdDock; Bottom: TSdDockPanel; RightFull: TSdDockArea);
var
  App: TAppBuilder;
begin
  App := TAppBuilder(FMain);
  { Run | Profile: the profiles of the runs, saved ones, their heat in the editor }
  FProfView := TProfilerView.Create(App);
  FProfView.OnMenuPopup := App.PaneMenuPopup;
  FProfView.OnRun := ProfileRun;
  FProfView.OnStop := ProfileStop;
  FProfView.OnSnapshot := ProfileSnapshot;
  FProfView.OnTick := ProfileTick;
  FProfView.OnHeatChanged := ProfileHeatChanged;
  FProfView.OnOpen := App.SearchOpen;
  FProfPanel := Dock.AddTab(FProfView, 'Profiler', 'Profiler', Bottom);
  FProfPanel.ToolBar := FProfView.Bar;
  FProfPanel.FocusControl := FProfView.ProfList;
  FProfPanel.PopupMenu := FProfView.ProfPopup;
  FProfPanel.ShowStatus := True;
  Dock.HidePanel(FProfPanel);
  { FastMM4's leak reports of the programs run under the debugger }
  FLeaksView := TLeaksView.Create(App);
  FLeaksView.OnMenuPopup := App.PaneMenuPopup;
  FLeaksView.OnOpen := App.SearchOpen;
  FLeaksView.OnChanged := LeaksChanged;
  FLeaksView.OnRecordStacks := LeaksRecordStacks;
  FLeaksPanel := Dock.AddTab(FLeaksView, 'MemoryLeaks', 'Memory Leaks', Bottom);
  FLeaksPanel.ToolBar := FLeaksView.Bar;
  FLeaksPanel.FocusControl := FLeaksView.LeakList;
  FLeaksPanel.PopupMenu := FLeaksView.LeakPopup;
  FLeaksPanel.StatusAction := FLeaksView.aLeakStacks;
  FLeaksPanel.ShowStatus := True;
  Dock.HidePanel(FLeaksPanel);
  { the exception reports of the programs built with them: the active project's, files opened }
  FCrashView := TCrashReportsView.Create(App);
  FCrashView.OnMenuPopup := App.PaneMenuPopup;
  FCrashView.OnOpen := App.SearchOpen;
  FCrashView.OnProgram := CrashProgram;
  FCrashView.OnFindSource := CrashFindSource;
  FCrashView.OnChanged := CrashChanged;
  FCrashPanel := Dock.AddTab(FCrashView, 'CrashReports', 'Crash Reports', Bottom);
  FCrashPanel.ToolBar := FCrashView.Bar;
  FCrashPanel.FocusControl := FCrashView.CrashList;
  FCrashPanel.PopupMenu := FCrashView.CrashPopup;
  FCrashPanel.ShowStatus := True;
  Dock.HidePanel(FCrashPanel);
  { the snapshots of the heap of the programs run under the debugger }
  FHeapView := THeapView.Create(App);
  FHeapView.OnMenuPopup := App.PaneMenuPopup;
  FHeapView.OnOpen := App.SearchOpen;
  FHeapView.OnTake := HeapTake;
  FHeapView.OnChanged := HeapChanged;
  FHeapPanel := Dock.AddTab(FHeapView, 'HeapSnapshots', 'Heap Snapshots', Bottom);
  FHeapPanel.ToolBar := FHeapView.Bar;
  FHeapPanel.FocusControl := FHeapView.HeapList;
  FHeapPanel.PopupMenu := FHeapView.HeapPopup;
  FHeapPanel.ShowStatus := True;
  Dock.HidePanel(FHeapPanel);
  { the processor and memory of the program the IDE runs: a column of its own at the window's right edge, the whole
    height, beside the right area's views (an arrangement that does not name it leaves it there) }
  FDiagView := TDiagToolsView.Create(App);
  FDiagView.OnMenuPopup := App.PaneMenuPopup;
  FDiagView.OnTick := DiagTick;
  FDiagPanel := Dock.AddPanel(FDiagView, 'DiagnosticTools', 'Diagnostic Tools', RightFull);
  FDiagPanel.ToolBar := FDiagView.Bar;
  FDiagPanel.FocusControl := FDiagView.CounterList;
  FDiagPanel.PopupMenu := FDiagView.DiagPopup;
  FDiagPanel.ShowStatus := True;
  Dock.HidePanel(FDiagPanel);
end;

procedure TSdRunTools.EndRuns;
begin
  FreeAndNil(FSampler);
  if FProfProcess <> 0 then CloseHandle(FProfProcess);
  FProfProcess := 0;
end;

procedure TSdRunTools.UpdateActions(CanRun: Boolean);
var
  P: TSdProject;
begin
  if FProfView = nil then Exit;
  FProfView.SetState(CanRun, FSampler <> nil);
  FHeapView.SetState(TAppBuilder(FMain).DebugControl.Active);
  P := TAppBuilder(FMain).CurrentProject;
  if (P <> nil) and (FProfDirProject <> P.FileName) then
  begin
    FProfDirProject := P.FileName;
    FProfView.ProfileDir := ProfileFolder(LocalDataDir('Profiles'), P.FileName);
  end;
  if (P <> nil) and (FHeapDirProject <> P.FileName) then
  begin
    FHeapDirProject := P.FileName;
    FHeapView.SnapshotDir := ProfileFolder(LocalDataDir('HeapSnapshots'), P.FileName);
  end;
end;

{ Take Snapshot of the Heap Snapshots view: the debugger asks the program's memory manager (DebugHeap brings it) }
procedure TSdRunTools.HeapTake(Sender: TObject);
begin
  if TAppBuilder(FMain).DebugControl.Active then TAppBuilder(FMain).DebugControl.Debugger.TakeHeapSnapshot
  else FHeapView.ShowSnapshot(nil, '', False);
end;

{ a snapshot of the heap of the program debugged: saved in D6 Studio's data folder (HeapSnapshots, a folder per
  project), shown compared with the one before it of the same project; none: why, in the view's status line }
procedure TSdRunTools.DebugHeap(Sender: TObject; Snapshot: TDbgHeapSnapshot; const Error: string);
var
  P: TSdProject;
  F: string;
  Same: Boolean;
begin
  if TAppBuilder(FMain).IsClosing then
  begin
    Snapshot.Free;
    Exit;
  end;
  if Snapshot = nil then
  begin
    FHeapView.ShowSnapshot(nil, '', False);
    TAppBuilder(FMain).ViewDockPanel(FHeapPanel);
    FHeapPanel.StatusText := Error;
    Exit;
  end;
  P := TAppBuilder(FMain).CurrentProject;
  F := '';
  if P <> nil then
  begin
    Snapshot.Project := P.FileName;
    F := NewProfileFile(LocalDataDir('HeapSnapshots'), P.FileName, Snapshot.Taken, HeapSnapshotExt);
    try
      Snapshot.SaveToFile(F);
    except
      on E: Exception do
      begin
        TAppBuilder(FMain).AddMessage('[Warning] The heap snapshot could not be saved: ' + E.Message, nil);
        F := '';
      end;
    end;
  end;
  Same := (FHeapView.Snapshot <> nil) and SameText(FHeapView.Snapshot.Project, Snapshot.Project) and
    SameText(FHeapView.Snapshot.Module, Snapshot.Module);
  FHeapView.ShowSnapshot(Snapshot, F, Same);
  TAppBuilder(FMain).ViewDockPanel(FHeapPanel);
end;

{ the Heap Snapshots view's status line: the snapshot's counts and changes }
procedure TSdRunTools.HeapChanged(Sender: TObject);
begin
  if (FHeapPanel = nil) or TAppBuilder(FMain).IsClosing then Exit;
  FHeapPanel.StatusText := FHeapView.Summary;
end;

{ FastMM4's leak report of a module of the program debugged (the debugger caught its box) }
procedure TSdRunTools.DebugLeaks(Sender: TObject; Report: TDbgLeakNode);
begin
  if TAppBuilder(FMain).IsClosing then
  begin
    Report.Free;
    Exit;
  end;
  FLeaksView.AddReport(Report);
  TAppBuilder(FMain).ShowDockPanel(FLeaksPanel);
end;

{ the Memory Leaks view's tab is red while it holds leaks, as the Error List's while it holds errors; its
  status line counts them, and says how to get their stacks when the reports have none }
procedure TSdRunTools.LeaksChanged(Sender: TObject);
begin
  if (FLeaksPanel = nil) or TAppBuilder(FMain).IsClosing then Exit;
  if FLeaksView.Root.ChildCount > 0 then FLeaksPanel.TabTextColor := UIErrorTabText
  else FLeaksPanel.TabTextColor := clNone;
  if FLeaksView.NeedsStacks then
    FLeaksPanel.StatusText := FLeaksView.Summary + ' - no stacks: click here to record them'
  else
    FLeaksPanel.StatusText := FLeaksView.Summary;
end;

procedure TSdRunTools.CrashChanged(Sender: TObject);
begin
  if (FCrashPanel = nil) or TAppBuilder(FMain).IsClosing then Exit;
  if FCrashView.Summary <> '' then FCrashPanel.TabTextColor := UIErrorTabText else FCrashPanel.TabTextColor := clNone;
  FCrashPanel.StatusText := FCrashView.Summary;
end;

{ the program of the active project, whose reports the view reads ('' none) }
function TSdRunTools.CrashProgram: string;
begin
  if TAppBuilder(FMain).CurrentProject = nil then Result := ''
  else Result := TAppBuilder(FMain).CurrentProject.ExeName;
end;

{ a source file a report names without its folder: in the active project's folders and search path, as the debugger
  finds its sources; Name itself when none has it }
function TSdRunTools.CrashFindSource(const Name: string): string;
var
  Dirs: TStringList;
  I: Integer;
begin
  Result := Name;
  if (Name = '') or FileExistsU(Name) then Exit;
  Dirs := TStringList.Create;
  try
    TAppBuilder(FMain).DebugSourceDirs(Dirs);
    for I := 0 to Dirs.Count - 1 do
      if FileExistsU(IncludeTrailingPathDelimiter(Dirs[I]) + ExtractFileName(Name)) then
      begin
        Result := IncludeTrailingPathDelimiter(Dirs[I]) + ExtractFileName(Name);
        Exit;
      end;
  finally
    Dirs.Free;
  end;
end;

{ the Diagnostic Tools follow the program Pid the IDE started on this machine (Name: its file's name) - with the
  debugger, without it, profiled, a test host -, shown or not: a run does not bring the view forward (the Debug
  desktop shows it while the debugger runs) }
procedure TSdRunTools.DiagStart(Pid: Cardinal; const Name: string);
begin
  if (FDiagView = nil) or TAppBuilder(FMain).IsClosing or (Pid = 0) or (Pid = FDiagView.ProcessId) then Exit;
  FDiagPid := Pid;
  FDiagStops := TAppBuilder(FMain).DebugControl.StopCount;
  if Name = '' then FDiagView.Start(Pid, Format('Process %d', [Pid]))
  else FDiagView.Start(Pid, Name);
end;

{ the debugger's session (its state changed): its program followed - one on another machine cannot be read from
  here -, its stops marked as long as they last }
procedure TSdRunTools.DiagFollowDebugger;
const
  StopNames: array[TDbgStopReason] of string = ('Stopped', 'Entry point', 'Breakpoint', 'Step', 'Paused',
    'Exception', 'Run to cursor');
var
  D: TDebugger;
  S: string;
begin
  if (FDiagView = nil) or not TAppBuilder(FMain).DebugControl.Active then Exit;
  D := TAppBuilder(FMain).DebugControl.Debugger;
  if (D.ProcessId <> 0) and (D.ProcessId <> FDiagPid) then
    if (D.Target <> nil) and D.Target.IsRemote then
    begin
      FDiagPid := D.ProcessId;
      FDiagView.Unavailable(ExtractFileName(D.ExeName) + ' runs on another machine: the Diagnostic Tools read ' +
        'programs that run on this one.');
    end
    else
      DiagStart(D.ProcessId, ExtractFileName(D.ExeName));
  if D.ProcessId <> FDiagPid then Exit;
  if not TAppBuilder(FMain).DebugControl.Paused then
    FDiagView.Resumed
  else if TAppBuilder(FMain).DebugControl.StopCount <> FDiagStops then
  begin
    FDiagStops := TAppBuilder(FMain).DebugControl.StopCount;
    S := StopNames[TAppBuilder(FMain).DebugControl.StopReason];
    if TAppBuilder(FMain).DebugControl.ExecFile <> '' then S := Format('%s at %s, line %d', [S, ExtractFileName(TAppBuilder(FMain).DebugControl.ExecFile),
      TAppBuilder(FMain).DebugControl.ExecLine]);
    FDiagView.Stopped(S);
  end;
end;

{ the debugger's exceptions and debug strings: events of the program the Diagnostic Tools follow }
procedure TSdRunTools.DiagLogEvent(Sender: TObject; Kind: TDbgLogKind; const Text: string);
begin
  if (FDiagView = nil) or (TAppBuilder(FMain).DebugControl.Debugger.ProcessId <> FDiagPid) then Exit;
  case Kind of
    lkException: FDiagView.AddEvent(peException, Text);
    lkDebugString: FDiagView.AddEvent(peOutput, Text);
  end;
end;

{ a sample of the Diagnostic Tools: their status line }
procedure TSdRunTools.DiagTick(Sender: TObject);
begin
  if (FDiagPanel = nil) or TAppBuilder(FMain).IsClosing then Exit;
  FDiagPanel.StatusText := FDiagView.Summary;
end;

{ Record Stacks of the Memory Leaks view (also its Go to Code on a report without stacks and its status line):
  the active program's FastMM4 in FullDebugMode - the FastMM4 unit first in its uses clause under the define
  FULLDEBUG, FULLDEBUG among its conditional defines, a release build drops the define -, then it runs again under
  the debugger; asked first }
procedure TSdRunTools.LeaksRecordStacks(Sender: TObject);
const
  Define = 'FULLDEBUG';
  Box = 'Record Stacks';
var
  Prj: TSdProject;
  P: TEditorPage;
  R: TRefactoring;
  Err, Name: string;
begin
  Prj := TAppBuilder(FMain).CurrentProject;
  if Prj = nil then Exit;
  Name := ExtractFileName(Prj.FileName);
  if TAppBuilder(FMain).DebugControl.Active then
  begin
    MessageBox(TAppBuilder(FMain).Handle, 'The program runs: record the stacks after it ends.', Box, MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  if Prj.IsPackage then
  begin
    MessageBox(TAppBuilder(FMain).Handle, PChar(Format('%s is a package: its blocks leak in the program that loads it, and that ' +
      'program records their stacks.', [Name])), Box, MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  if MessageBox(TAppBuilder(FMain).Handle, PChar(Format('FastMM4 records where each block was allocated only in FullDebugMode.' +
    #13#10#13#10'Put the FastMM4 unit first in the uses clause of %s, under the define %s, add %s to the ' +
    'project''s conditional defines and run the program again?', [Name, Define, Define])), Box,
    MB_YESNO or MB_ICONQUESTION) <> IDYES then Exit;
  TAppBuilder(FMain).ViewProjectSource(Prj);
  P := TAppBuilder(FMain).FindPage(Prj.FileName);
  if P = nil then Exit;
  R := TRefactoring.Create(TAppBuilder(FMain).Refactorings.RefGetSource);
  try
    if not PlanFirstUses(R, TAppBuilder(FMain).CodeInsightEngine, P.FileName, P.GetSource, 'FastMM4', Define, Err) then
    begin
      MessageBox(TAppBuilder(FMain).Handle, PChar(Err), Box, MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    if R.Edits.Count > 0 then TAppBuilder(FMain).Refactorings.RefEditPage(P, R, P.FileName);
  finally
    R.Free;
  end;
  Prj.AddConditional(Define);
  TAppBuilder(FMain).RunRunCommand.Execute;
end;

{ Run | Profile: the active project built with Run's debug information (its routines and lines) and started without
  the debugger, its processor time sampled (SdProfSampler) until it ends or the Profiler view's Stop; Snapshot shows
  what was gathered so far. Each profile is saved in D6 Studio's data folder (Profiles, a folder per project:
  ProfileFolder) and shown in the Profiler view, its heat in the code editor }
procedure TSdRunTools.ProfileRun(Sender: TObject);
var
  Exe: string;
  Dirs: TStringList;
  Process: THandle;
  P: TSdProject;
begin
  if (TAppBuilder(FMain).CurrentProject = nil) or (FSampler <> nil) or TAppBuilder(FMain).DebugControl.Active then Exit;
  if not TAppBuilder(FMain).RunTarget(Exe) then Exit;
  P := TAppBuilder(FMain).CurrentProject;
  if not TAppBuilder(FMain).DoCompile(False, True, False, True) or (TAppBuilder(FMain).CurrentProject <> P) then Exit;
  Process := 0;
  Dirs := TStringList.Create;
  try
    TAppBuilder(FMain).DebugSourceDirs(Dirs);
    if P.Platform = spWin64 then
      FSampler := ProfileWin64(P, Exe, Dirs)
    else if TAppBuilder(FMain).StartProgram(P, Exe, Process) and (Process <> 0) then
      FSampler := TSdSampler.Create(Process, GetProcessId(Process), Exe, Dirs);
  finally
    Dirs.Free;
  end;
  if FSampler = nil then Exit;
  FProfProcess := Process;
  FProfProject := P.FileName;
  FSampler.Start;
  TAppBuilder(FMain).ViewDockPanel(FProfPanel);
  FProfPanel.StatusText := 'Profiling ' + ExtractFileName(Exe) + '...';
  TAppBuilder(FMain).UpdateActionStates;
end;

{ a Win64 program: Windows does not let D6 Studio, a 32-bit program, sample a 64-bit one; the 64-bit debugger agent
  (the debugger's, its connection lent: TDebugController.LendAgent64) starts it as Run | Parameters say and samples it,
  D6 Studio names its stacks (TSdRemoteSampler, which frees the connection). Nil, with a message, when the agent
  cannot }
function TSdRunTools.ProfileWin64(P: TSdProject; const Exe: string; Dirs: TStrings): TSdSamplerBase;
var
  Params, WorkDir, Env, Error: string;
  Target: TDbgRemoteTarget;
  Pid: Cardinal;
begin
  Result := nil;
  Target := TAppBuilder(FMain).DebugControl.LendAgent64(Error);
  if Target = nil then
  begin
    MessageBox(TAppBuilder(FMain).Handle, PChar('Unable to profile the 64-bit program:'#13#10 + Error), 'Error',
      MB_OK or MB_ICONERROR);
    Exit;
  end;
  TAppBuilder(FMain).ProgramStartInfo(P, Exe, '', Params, WorkDir);
  { the agent's environment is the IDE's of when it started: a PATH changed since goes as a block of its own }
  Env := ProjectEnvironment(P);
  if (Env = '') and (P.OptInt('Directories', 'UsePackages', 0) <> 0) then
    Env := ProjectEnvironmentWith(P, 'PATH', GetEnvironmentVariable('PATH'));
  if not Target.ProfileStart(ToWide('"' + Exe + '" ' + Params, CP_ACP), ToWide(WorkDir, CP_ACP), Env, SW_SHOWNORMAL, 1,
    Pid, Error) then
  begin
    Target.Free;
    MessageBox(TAppBuilder(FMain).Handle, PChar('Cannot run ' + Exe + #13#10 + Error), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  TAppBuilder(FMain).DiagStart(Pid, ExtractFileName(Exe));
  Result := TSdRemoteSampler.Create(Target, Exe, Dirs);
end;

procedure TSdRunTools.ProfileTick(Sender: TObject);
begin
  if FSampler = nil then Exit;
  if not FSampler.Sampling then
    ProfileFinish
  else
    FProfPanel.StatusText := Format('Profiling: %d samples, %.1f s - Stop or Snapshot shows them',
      [FSampler.SampleCount, FSampler.Seconds]);
end;

procedure TSdRunTools.ProfileStop(Sender: TObject);
begin
  if FSampler <> nil then ProfileFinish;
end;

procedure TSdRunTools.ProfileSnapshot(Sender: TObject);
begin
  if FSampler <> nil then ProfileShow(FSampler.TakeProfile);
end;

{ the sampling ends (the program ended, or Stop - it runs on): its profile saved and shown }
procedure TSdRunTools.ProfileFinish;
var
  P: TSdProfile;
begin
  FSampler.Stop;
  P := FSampler.TakeProfile;
  FreeAndNil(FSampler);
  if FProfProcess <> 0 then CloseHandle(FProfProcess);
  FProfProcess := 0;
  ProfileShow(P);
  TAppBuilder(FMain).UpdateActionStates;
end;

{ P saved as a new profile of its project and shown (the view owns it) }
procedure TSdRunTools.ProfileShow(P: TSdProfile);
var
  F: string;
begin
  P.Project := FProfProject;
  F := NewProfileFile(LocalDataDir('Profiles'), FProfProject, P.Started);
  try
    P.SaveToFile(F);
  except
    on E: Exception do
    begin
      TAppBuilder(FMain).AddMessage('[Warning] The profile could not be saved: ' + E.Message, nil);
      F := '';
    end;
  end;
  FProfView.ShowProfile(P, F);
  TAppBuilder(FMain).ViewDockPanel(FProfPanel);
  if P.Samples = 0 then
    FProfPanel.StatusText := 'No samples: the program used no processor time, or it runs with rights the IDE lacks'
  else
    FProfPanel.StatusText := FProfView.Summary;
end;

procedure TSdRunTools.ProfileHeatChanged(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to TAppBuilder(FMain).PageCount - 1 do ApplyProfileHeat(TAppBuilder(FMain).Pages[I]);
end;

{ the heat of the profile shown in Page's code (none while Show Heat in Editor is off) }
procedure TSdRunTools.ApplyProfileHeat(Page: TEditorPage);
begin
  if (FProfView = nil) or (Page = nil) then Exit;
  if FProfView.aProfHeat.Checked then Page.ShowProfileHeat(FProfView.Profile)
  else Page.ShowProfileHeat(nil);
end;

end.
