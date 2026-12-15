{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdLogcatView;

{ D6 Studio - the Logcat view (View | Debug Windows | Logcat): the log of the Android device a Run goes to, as adb's
  logcat gives it - its time, process, level, tag and text a row each, the newest at the end, followed while the last
  row is in view. Program Only keeps the rows of the active project's program (its process found by its package),
  Errors and Warnings those of the levels W, E and F; Pause stops taking rows, Clear empties the list, Copy puts the
  rows chosen on the clipboard. adb's logcat runs while the view is shown and stops when it is hidden; a new device or
  program starts it again. What the view asks of the IDE is TLogcatHost. A view made once (TSdView), docked by the IDE. }

interface

uses
  Windows, Messages, SysUtils, Classes, Controls, Forms, ComCtrls, ToolWin, Menus, ActnList, ExtCtrls,
  SdBaseView;

type
  { what the view asks of the IDE }
  TLogcatHost = class
  public
    { adb.exe ('' none) }
    function AdbExe: string; virtual; abstract;
    { the device a Run goes to: its serial ('' none, or several attached - the view says why in Error) }
    function Device(out Error: string): string; virtual; abstract;
    { the active project's Android package ('' none) }
    function ProgramPackage: string; virtual; abstract;
    { the view's status line }
    procedure ShowStatus(const Text: string); virtual; abstract;
  end;

  { a row of the log }
  TLogcatEntry = record
    Time, Pid, Tag, Text: string;
    Level: Char;
  end;

  TLogcatView = class(TSdView)
    Bar: TToolBar;
    tbPause: TToolButton;
    tbClear: TToolButton;
    tbSep1: TToolButton;
    tbProgram: TToolButton;
    tbErrors: TToolButton;
    tbSep2: TToolButton;
    tbCopy: TToolButton;
    LogList: TListView;
    Actions: TActionList;
    aLcPause: TAction;
    aLcClear: TAction;
    aLcProgram: TAction;
    aLcErrors: TAction;
    aLcCopy: TAction;
    LogcatPopup: TPopupMenu;
    pmPause: TMenuItem;
    pmClear: TMenuItem;
    pmSep1: TMenuItem;
    pmProgram: TMenuItem;
    pmErrors: TMenuItem;
    pmSep2: TMenuItem;
    pmCopy: TMenuItem;
    LogTimer: TTimer;
    procedure Command(Sender: TObject);
    procedure LogListData(Sender: TObject; Item: TListItem);
    procedure LogTimerTimer(Sender: TObject);
  private
    FHost: TLogcatHost;
    FEntries: array of TLogcatEntry;
    FCount: Integer;
    FShown: array of Integer;      // the rows the filters keep: their entries
    FShownCount: Integer;
    FPipe: THandle;
    FInfo: TProcessInformation;
    FPending: string;
    FDevice, FPackage, FPid: string;
    FPidChecked, FTried: Cardinal;
    FPaused, FProgramOnly, FErrorsOnly: Boolean;
    procedure Add(const Line: string);
    function Keeps(I: Integer): Boolean;
    procedure Rebuild;
    procedure ShowRows(Follow: Boolean);
    procedure CheckPid;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure UpdateCommands; override;
    { adb's logcat started on the Run's device - again when the device changed (Restart: always) }
    procedure Start(Restart: Boolean = False);
    procedure Stop;
    { a program was started on the device: its process looked for again }
    procedure ProgramStarted;
    property Host: TLogcatHost read FHost write FHost;
  end;

{ adb run with Args: its output trimmed; False when adb is missing or failed }
function AdbOutput(const Exe, Args: string; out Output: string): Boolean;
{ the process id of the package Pkg on the device ('' not running) }
function AdbPid(const Exe, Device, Pkg: string): string;
{ the device's log as logcat has it now, its last MaxLines lines in logcat's threadtime format - with ProgramOnly
  only the active project's process' -: False with the reason in Error when there is no adb, device or such process }
function LogcatLines(Host: TLogcatHost; Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean;
  out Error: string): Boolean;

implementation

uses
  SdUI, SdProject;

{$R *.dfm}

const
  { the rows kept at most: the oldest go first }
  MaxEntries = 20000;
  NoAdbText = 'Android''s adb.exe was found neither on the PATH nor in the Android SDK''s platform-tools';

constructor TLogcatView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FProgramOnly := True;
end;

destructor TLogcatView.Destroy;
begin
  Stop;
  inherited Destroy;
end;

function AdbOutput(const Exe, Args: string; out Output: string): Boolean;
var
  Code: Cardinal;
begin
  Result := (Exe <> '') and RunConsoleTool('"' + Exe + '" ' + Args, ExtractFilePath(Exe), Output, Code) and (Code = 0);
  Output := Trim(Output);
end;

function AdbPid(const Exe, Device, Pkg: string): string;
begin
  if (Pkg = '') or not AdbOutput(Exe, Format('-s %s shell pidof %s', [Device, Pkg]), Result) then Result := '';
  if Pos(' ', Result) > 0 then Result := Copy(Result, 1, Pos(' ', Result) - 1);
end;

function LogcatLines(Host: TLogcatHost; Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean;
  out Error: string): Boolean;
var
  Exe, Device, Pkg, Pid, Filter, Output: string;
begin
  Result := False;
  Exe := Host.AdbExe;
  if Exe = '' then
  begin
    Error := NoAdbText;
    Exit;
  end;
  Device := Host.Device(Error);
  if Device = '' then Exit;
  Filter := '';
  if ProgramOnly then
  begin
    Pkg := Host.ProgramPackage;
    if Pkg = '' then
    begin
      Error := 'The active project is no Android program';
      Exit;
    end;
    Pid := AdbPid(Exe, Device, Pkg);
    if Pid = '' then
    begin
      Error := Pkg + ' is not running on ' + Device;
      Exit;
    end;
    Filter := ' --pid=' + Pid;
  end;
  if MaxLines < 1 then MaxLines := 1;
  if not AdbOutput(Exe, Format('-s %s logcat -d -v threadtime -t %d%s', [Device, MaxLines, Filter]), Output) then
  begin
    Error := 'adb''s logcat failed on ' + Device;
    Exit;
  end;
  Lines.Text := Output;
  Result := True;
end;

procedure TLogcatView.Start(Restart: Boolean);
var
  Exe, Device, Error: string;
begin
  if FHost = nil then Exit;
  if not Showing then
  begin
    { started again when the view shows }
    Stop;
    Exit;
  end;
  Exe := FHost.AdbExe;
  if Exe = '' then
  begin
    Stop;
    FHost.ShowStatus(NoAdbText);
    Exit;
  end;
  Device := FHost.Device(Error);
  if Device = '' then
  begin
    Stop;
    FHost.ShowStatus(Error);
    Exit;
  end;
  if (FPipe <> 0) and (Device = FDevice) and not Restart then Exit;
  Stop;
  FDevice := Device;
  FPending := '';
  { the last lines and what comes from now on }
  if not StartPiped(Format('"%s" -s %s logcat -v threadtime -T 500', [Exe, Device]), ExtractFilePath(Exe), FPipe,
    FInfo) then
  begin
    FPipe := 0;
    FHost.ShowStatus('adb''s logcat could not be started');
    Exit;
  end;
  FPid := '';
  FPidChecked := 0;
  CheckPid;
  FHost.ShowStatus('The log of ' + Device);
end;

procedure TLogcatView.Stop;
begin
  if FPipe = 0 then Exit;
  TerminateProcess(FInfo.hProcess, 0);
  CloseHandle(FInfo.hThread);
  CloseHandle(FInfo.hProcess);
  CloseHandle(FPipe);
  FPipe := 0;
end;

procedure TLogcatView.ProgramStarted;
begin
  FPidChecked := 0;
  Start;
  CheckPid;
end;

{ the program's process on the device: looked for at most every two seconds while Program Only is on }
procedure TLogcatView.CheckPid;
var
  Pkg, Pid: string;
begin
  if (FHost = nil) or not FProgramOnly or (FDevice = '') then Exit;
  if (FPidChecked <> 0) and (GetTickCount - FPidChecked < 2000) then Exit;
  FPidChecked := GetTickCount;
  Pkg := FHost.ProgramPackage;
  Pid := AdbPid(FHost.AdbExe, FDevice, Pkg);
  if (Pid = FPid) and (Pkg = FPackage) then Exit;
  FPid := Pid;
  FPackage := Pkg;
  Rebuild;
end;

{ "12-13 10:15:42.123  1234  1250 I ActivityManager: text": its parts }
procedure TLogcatView.Add(const Line: string);
var
  E: TLogcatEntry;
  S: string;
  P: Integer;
begin
  S := Line;
  if Length(S) < 33 then Exit;
  E.Time := Copy(S, 7, 12);
  S := TrimLeft(Copy(S, 19, MaxInt));
  P := Pos(' ', S);
  E.Pid := Copy(S, 1, P - 1);
  S := TrimLeft(Copy(S, P, MaxInt));
  P := Pos(' ', S);
  S := TrimLeft(Copy(S, P, MaxInt));
  if S = '' then Exit;
  E.Level := S[1];
  S := TrimLeft(Copy(S, 2, MaxInt));
  P := Pos(': ', S);
  if P = 0 then P := Pos(':', S);
  E.Tag := TrimRight(Copy(S, 1, P - 1));
  E.Text := Copy(S, P + 2, MaxInt);
  if FCount = MaxEntries then
  begin
    { the oldest tenth goes }
    FEntries := Copy(FEntries, MaxEntries div 10, MaxEntries - MaxEntries div 10);
    FCount := Length(FEntries);
    Rebuild;
  end;
  if FCount >= Length(FEntries) then SetLength(FEntries, FCount * 2 + 256);
  FEntries[FCount] := E;
  Inc(FCount);
  if Keeps(FCount - 1) then
  begin
    if FShownCount >= Length(FShown) then SetLength(FShown, FShownCount * 2 + 256);
    FShown[FShownCount] := FCount - 1;
    Inc(FShownCount);
  end;
end;

function TLogcatView.Keeps(I: Integer): Boolean;
begin
  Result := True;
  if FErrorsOnly and not (FEntries[I].Level in ['W', 'E', 'F', 'A']) then Result := False;
  if Result and FProgramOnly and (FPackage <> '') then Result := (FPid <> '') and (FEntries[I].Pid = FPid);
end;

procedure TLogcatView.Rebuild;
var
  I: Integer;
begin
  FShownCount := 0;
  SetLength(FShown, FCount);
  for I := 0 to FCount - 1 do
    if Keeps(I) then
    begin
      FShown[FShownCount] := I;
      Inc(FShownCount);
    end;
  ShowRows(True);
end;

{ the list as long as the rows kept; Follow: the last row brought into view }
procedure TLogcatView.ShowRows(Follow: Boolean);
begin
  if LogList.Items.Count <> FShownCount then
  begin
    LogList.Items.Count := FShownCount;
    LogList.Invalidate;
  end;
  if Follow and (FShownCount > 0) then LogList.Items[FShownCount - 1].MakeVisible(False);
end;

procedure TLogcatView.LogTimerTimer(Sender: TObject);
var
  Chunk, Line: string;
  Follow: Boolean;
  Before: Integer;
begin
  { logcat runs while the view is shown: a hidden view stops it, a shown one without it tries every three seconds }
  if not Showing then
  begin
    Stop;
    FTried := 0;
    Exit;
  end;
  if FPipe = 0 then
  begin
    if (FTried = 0) or (GetTickCount - FTried >= 3000) then
    begin
      FTried := GetTickCount;
      Start;
    end;
    Exit;
  end;
  if WaitForSingleObject(FInfo.hProcess, 0) = WAIT_OBJECT_0 then
  begin
    { adb ended: the device went away }
    Stop;
    FTried := GetTickCount;
    Exit;
  end;
  Chunk := ReadPipeChunk(FPipe);
  CheckPid;
  if (Chunk = '') or FPaused then Exit;
  { followed while the last row is in view }
  Follow := (FShownCount = 0) or (LogList.TopItem = nil) or (LogList.VisibleRowCount = 0) or
    (LogList.TopItem.Index + LogList.VisibleRowCount >= FShownCount - 1);
  Before := FShownCount;
  FPending := FPending + Chunk;
  while TakeLine(FPending, Line) do Add(Line);
  if FShownCount <> Before then ShowRows(Follow);
end;

procedure TLogcatView.LogListData(Sender: TObject; Item: TListItem);
var
  E: TLogcatEntry;
begin
  if Item.Index >= FShownCount then Exit;
  E := FEntries[FShown[Item.Index]];
  Item.Caption := E.Time;
  Item.SubItems.Add(E.Pid);
  Item.SubItems.Add(E.Level);
  Item.SubItems.Add(E.Tag);
  Item.SubItems.Add(E.Text);
end;

procedure TLogcatView.UpdateCommands;
begin
  aLcPause.Checked := FPaused;
  aLcProgram.Checked := FProgramOnly;
  aLcErrors.Checked := FErrorsOnly;
  aLcClear.Enabled := FCount > 0;
  aLcCopy.Enabled := LogList.SelCount > 0;
end;

procedure TLogcatView.Command(Sender: TObject);
var
  I: Integer;
  S: string;
  E: TLogcatEntry;
begin
  if Sender = aLcPause then FPaused := not FPaused
  else if Sender = aLcClear then
  begin
    FCount := 0;
    FShownCount := 0;
    ShowRows(False);
  end
  else if Sender = aLcProgram then
  begin
    FProgramOnly := not FProgramOnly;
    FPidChecked := 0;
    CheckPid;
    Rebuild;
  end
  else if Sender = aLcErrors then
  begin
    FErrorsOnly := not FErrorsOnly;
    Rebuild;
  end
  else if Sender = aLcCopy then
  begin
    S := '';
    for I := 0 to FShownCount - 1 do
      if LogList.Items[I].Selected then
      begin
        E := FEntries[FShown[I]];
        S := S + Format('%s %s %s %s: %s', [E.Time, E.Pid, E.Level, E.Tag, E.Text]) + #13#10;
      end;
    UIClipboardSetText(S);
  end;
  UpdateCommands;
end;

end.
