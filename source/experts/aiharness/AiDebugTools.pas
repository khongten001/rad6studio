{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiDebugTools;

{ The harness's tools that run the program and debug it, through the Open Tools API:
    run_program       the project made (the IDE's build, AiCompile.BuildInIde) and its program run - under
                      the IDE's debugger as Run | Run starts it, or on its own (its console output captured
                      when it is waited for);
    debug_control     the debugger's commands: Run, Step Over, Trace Into, Run to Cursor, Program Pause,
                      Program Reset;
    debug_state       where the program stopped: the line, the source around it, the call stack, the
                      threads, the IDE's exception notification;
    debug_breakpoint  source breakpoints added, removed, listed;
    debug_evaluate    an expression evaluated in the stopped program;
    program_screenshot  the running program's window as a picture;
    program_input     keys, text, clicks, drags, the wheel given to that window - posted to its windows, or real
                      input (SendInput) with the window in front -, then its picture.
  The debugger answers an expert's command at once and runs on its own: run_program and debug_control
  wait in the worker thread - polling the debugger's state in the main thread - until the program
  stops, ends, or the time given runs out, then report the state. A stop is told from the state
  before the command by the place it stopped at, or by a run seen in between. Running code is
  approved first; reading the state, breakpoints and an evaluation without side effects are not. }

interface

{$I ..\kit\KitCompiler.inc}

uses
  AiCore;

procedure AddDebugTools(List: TAiToolList);
{ the IDE's debugger holds a program stopped (an exception, a breakpoint, a pause); main thread }
function ProgramStopped: Boolean;

var
  { the process run_program started on its own and left running (0: none) - program_screenshot's when no program is
    debugged }
  LastProgramPid: Cardinal;

implementation

uses
  Windows, Messages, SysUtils, Classes, ActnList, Forms, Menus, ToolsAPI, AiJson, AiText, AiIde, AiCompile, AiProcess,
  AiCommandTools, AiImages, AiStudioTools;

const
  NoticeCaption = 'Debugger Exception Notification';
  MaxFrames = 25;

type
  TDbgPhase = (dpNone, dpRunning, dpStopped);
  TDbgOutcome = (doStopped, doEnded, doRunning, doNotStarted, doCancelled);

  { a tool that starts the program or one of the debugger's commands, waits for it, reports the state }
  TDebugRunTool = class(TAiTool)
  protected
    FInput: TJson;
    FProblem: string;        // UTF-8
    FText: string;           // UTF-8: what the command did, before the state
    FWaits: Boolean;         // the command runs the program: wait for it
    FSettle: Cardinal;       // ms after which a stop at the old place counts as the command's own
    FMoves: Boolean;         // the command stops elsewhere (a step): a stop at the old place is not its own before FSettle
    FPhase: TDbgPhase;
    FSig: string;
    FStartPhase: TDbgPhase;
    FStartSig: string;
    FState: string;
    FAgain: Boolean;         // a step's command given a second time: the IDE had not taken the first
    procedure Poll;
    procedure Report;
    { main thread: the command; FProblem when it cannot be given }
    procedure Act; virtual; abstract;
    function Wait(Context: TAiToolContext; Seconds: Integer): TDbgOutcome;
  public
    function IsChange: Boolean; override;
    { the debugger's commands; a run of the program: akRun }
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function RunsInMainThread: Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TRunProgramTool = class(TDebugRunTool)
  private
    FExe: string;            // IDE strings
    FParams: string;
    FDir: string;
    FOther: Boolean;         // its project is not the active one (IsOtherProject)
    FAndroid: Boolean;       // an Android program (D6 Studio's): its Run builds, installs and starts it (RunOnDevice)
    procedure Prepare;
    procedure StartDebug;
    procedure RunOnDevice;
  protected
    procedure Act; override;
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function Summarize(Input: TJson): string; override;
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function ChecksCode: Boolean; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TDebugControlTool = class(TDebugRunTool)
  protected
    procedure Act; override;
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function AsksFirst(Input: TJson): Boolean; override;
    function ReadsOnly(Input: TJson): Boolean; override;
    function Summarize(Input: TJson): string; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
  end;

  TDebugStateTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TBreakpointTool = class(TAiPathTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function ReadsOnly(Input: TJson): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  TEvaluateTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function AsksFirst(Input: TJson): Boolean; override;
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function Summarize(Input: TJson): string; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  { a picture of the running program's window, for a model that sees pictures }
  TProgramScreenshotTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  { input to the running program's window - keys, text, clicks, drags, the wheel, waits -, then its picture }
  TProgramInputTool = class(TAiTool)
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function IsChange: Boolean; override;
    { the debugger's kind: Allow All of the debugger covers a session of play-testing }
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function Summarize(Input: TJson): string; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

procedure AddDebugTools(List: TAiToolList);
begin
  List.Add(TRunProgramTool.Create);
  List.Add(TDebugControlTool.Create);
  List.Add(TDebugStateTool.Create);
  List.Add(TBreakpointTool.Create);
  List.Add(TEvaluateTool.Create);
  List.Add(TProgramScreenshotTool.Create);
  List.Add(TProgramInputTool.Create);
end;

{ ---------------------------------------------------------------- program_screenshot }

type
  { the windows EnumWindows finds of one process: the visible ones with an area, the largest or the one whose title
    holds a text }
  TWindowSearch = record
    Pid: Cardinal;
    Title: string;            // lower case; '' any
    Found: HWND;
    Area: Integer;
  end;
  PWindowSearch = ^TWindowSearch;

function FindProgramWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
var
  S: PWindowSearch;
  Pid: DWORD;
  R: TRect;
  Buf: array[0..255] of Char;
  A: Integer;
begin
  Result := True;
  S := PWindowSearch(Param);
  GetWindowThreadProcessId(Wnd, @Pid);
  if (Pid <> S^.Pid) or not IsWindowVisible(Wnd) or not GetWindowRect(Wnd, R) then Exit;
  A := (R.Right - R.Left) * (R.Bottom - R.Top);
  if A <= 0 then Exit;
  if S^.Title <> '' then
  begin
    Buf[GetWindowText(Wnd, Buf, Length(Buf) - 1)] := #0;
    if Pos(S^.Title, LowerCase(Buf)) = 0 then Exit;
  end;
  if A > S^.Area then
  begin
    S^.Area := A;
    S^.Found := Wnd;
  end;
end;

{ user32's SendMessageTimeoutW, its result by a pointer: Delphi 6's and RAD Studio's Windows units declare it apart }
function SendMessageTimeout_(Wnd: HWND; Msg: UINT; WP: WPARAM; LP: LPARAM; Flags, Timeout: UINT;
  Answer: Pointer): LRESULT; stdcall; external user32 name 'SendMessageTimeoutW';

{ the process still runs }
function ProcessRuns(Pid: Cardinal): Boolean;
var
  H: THandle;
  Code: DWORD;
begin
  Result := False;
  if Pid = 0 then Exit;
  H := OpenProcess(PROCESS_QUERY_INFORMATION, False, Pid);
  if H = 0 then Exit;
  Result := GetExitCodeProcess(H, Code) and (Code = STILL_ACTIVE);
  CloseHandle(H);
end;

{ the window's thread answers a message within a second: it is not stopped in the debugger, nor busy }
function WindowAnswers(Wnd: HWND): Boolean;
var
  Answer: KitNativeUInt;
begin
  Result := SendMessageTimeout_(Wnd, WM_NULL, 0, 0, SMTO_ABORTIFHUNG or SMTO_BLOCK, 1000, @Answer) <> 0;
end;

{ the window of the program the IDE debugs, else of the one run_program left running - its largest visible one, or the
  one whose title holds Title (UTF-8) -, its thread answering; False with Problem (UTF-8) }
function ProgramWindow(const Title: string; out Wnd: HWND; out Problem: string): Boolean;
var
  P: IOTAProcess;
  S: TWindowSearch;
begin
  Result := False;
  Wnd := 0;
  Problem := '';
  FillChar(S, SizeOf(S), 0);
  P := DebugProcess;
  if P <> nil then S.Pid := P.ProcessId
  else if ProcessRuns(LastProgramPid) then S.Pid := LastProgramPid;
  if S.Pid = 0 then
  begin
    Problem := 'No program runs: start it with run_program (on its own, or under the debugger).';
    Exit;
  end;
  S.Title := LowerCase(Utf8ToIde(Title));
  EnumWindows(@FindProgramWindow, LPARAM(@S));
  if S.Found = 0 then
  begin
    if S.Title <> '' then Problem := 'The program shows no window whose title holds that text.'
    else Problem := 'The program shows no window (yet).';
    Exit;
  end;
  { a window whose thread does not answer (stopped in the debugger, busy) can neither paint nor take input }
  if not WindowAnswers(S.Found) then
  begin
    Problem := 'The program''s window does not answer: it is stopped in the debugger (continue it with debug_control) ' +
      'or busy.';
    Exit;
  end;
  Wnd := S.Found;
  Result := True;
end;

{ the window's picture as the result, Lead and SummaryLead (UTF-8) before its lines }
procedure PutWindowPicture(Wnd: HWND; const Lead, SummaryLead: string; Res: TAiToolResult);
var
  Image: TAiImage;
  Problem: string;
  Buf: array[0..255] of Char;
begin
  if not WindowImage(Wnd, Image, Problem) then
  begin
    Res.Fail(Lead + 'The picture could not be made: ' + IdeToUtf8(Problem));
    Exit;
  end;
  Buf[GetWindowText(Wnd, Buf, Length(Buf) - 1)] := #0;
  Res.Ok(Lead + IdeToUtf8(Format('The picture of the window "%s" (%d x %d) follows.', [Buf, Image.Width,
    Image.Height])), SummaryLead + Format('picture %d x %d', [Image.Width, Image.Height]));
  PutImage(Res, Image, IdeToUtf8(Buf));
end;

function TProgramScreenshotTool.Name: string;
begin
  Result := 'program_screenshot';
end;

function TProgramScreenshotTool.Description: string;
begin
  Result := 'Takes a picture of the running program''s window - the program the IDE debugs, else the one ' +
    'run_program started on its own - for a model that sees pictures: to check a change of the user interface at ' +
    'run time. Its largest visible window, or the one whose title holds window_title. A program stopped in the ' +
    'debugger cannot paint: continue it first (debug_control). Read only.';
end;

procedure TProgramScreenshotTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'window_title', 'string', 'A text the window''s title holds (default: its largest window).', False);
end;

procedure TProgramScreenshotTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  Wnd: HWND;
  Problem: string;
begin
  if ProgramWindow(Input.Str('window_title'), Wnd, Problem) then PutWindowPicture(Wnd, '', '', Res)
  else Res.Fail(Problem);
end;

{ ---------------------------------------------------------------- program_input }

type
  TInputAction = (iaKey, iaText, iaClick, iaDrag, iaWheel, iaWait);

  { one step of program_input, read from its input }
  TInputStep = record
    Action: TInputAction;
    Vk: Word;                  // key: the virtual key
    Shift: TShiftState;        // key: its modifiers
    Count: Integer;            // key: presses
    Hold: Integer;             // key: ms held down
    Text: WideString;          // text
    At, Till: TPoint;          // click, drag, wheel: the window's coordinates (-1: not given); drag: its end
    Control: string;           // click: the windowed control (its caption or class, an IDE string) whose centre is At
    Button: Integer;           // click: 0 left, 1 right, 2 middle
    Twice: Boolean;            // click: a double click
    Delta: Integer;            // wheel: notches, away from the user positive
    Ms: Integer;               // wait
  end;
  TInputSteps = array of TInputStep;

const
  InputActionNames: array[TInputAction] of string = ('key', 'text', 'click', 'drag', 'wheel', 'wait');
  ButtonNames: array[0..2] of string = ('left', 'right', 'middle');
  MaxInputSteps = 200;
  MaxInputMs = 10000;
  MaxKeyCount = 100;
  MaxInputText = 2000;
  { the names TextToShortCut does not know, as it names those keys }
  KeyAliases: array[0..8, 0..1] of string = (('escape', 'Esc'), ('return', 'Enter'), ('backspace', 'BkSp'),
    ('back', 'BkSp'), ('delete', 'Del'), ('insert', 'Ins'), ('pageup', 'PgUp'), ('pagedown', 'PgDn'),
    ('spacebar', 'Space'));
  { SendInput's flags (Delphi 6's Windows unit lacks some) }
  KeyEvExtended = $0001;
  KeyEvUp = $0002;
  KeyEvUnicode = $0004;
  MouseEvWheel = $0800;
  { the mouse messages and SendInput flags of the buttons: down, up, double click, the button's MK_ flag }
  ButtonDown: array[0..2] of UINT = (WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_MBUTTONDOWN);
  ButtonUp: array[0..2] of UINT = (WM_LBUTTONUP, WM_RBUTTONUP, WM_MBUTTONUP);
  ButtonTwice: array[0..2] of UINT = (WM_LBUTTONDBLCLK, WM_RBUTTONDBLCLK, WM_MBUTTONDBLCLK);
  ButtonKey: array[0..2] of WPARAM = (MK_LBUTTON, MK_RBUTTON, MK_MBUTTON);
  ButtonEvDown: array[0..2] of DWORD = ($0002, $0008, $0020);
  ButtonEvUp: array[0..2] of DWORD = ($0004, $0010, $0040);

function Clamp(V, Lo, Hi: Integer): Integer;
begin
  if V < Lo then Result := Lo else if V > Hi then Result := Hi else Result := V;
end;

{ Keys - "Ctrl+S", "Shift+Tab", "Enter", "Left", "F5", "a", "Ctrl++" - as a virtual key and its modifiers: the names of
  menus' shortcuts (TextToShortCut), a few more, a character }
function ParseKeys(const Keys: string; out Vk: Word; out Shift: TShiftState): Boolean;
var
  S, Part: string;
  P, I: Integer;
  Scan: SmallInt;
  C: Char;
begin
  Result := False;
  Vk := 0;
  Shift := [];
  S := Trim(Keys);
  { the modifiers before the last +, which may be the key itself (Ctrl++) }
  repeat
    P := Pos('+', S);
    if (P <= 1) or (P = Length(S)) then Break;
    Part := LowerCase(Trim(Copy(S, 1, P - 1)));
    if (Part = 'ctrl') or (Part = 'control') then Include(Shift, ssCtrl)
    else if Part = 'shift' then Include(Shift, ssShift)
    else if Part = 'alt' then Include(Shift, ssAlt)
    else Exit;
    S := Trim(Copy(S, P + 1, MaxInt));
  until False;
  if S = '' then Exit;
  if Length(S) = 1 then
  begin
    C := UpCase(S[1]);
    if ((C >= 'A') and (C <= 'Z')) or ((C >= '0') and (C <= '9')) then Vk := Ord(C)
    else
    begin
      { another character: its key and the modifiers it is typed with on this keyboard }
      Scan := VkKeyScan(S[1]);
      if Scan = -1 then Exit;
      Vk := Scan and $FF;
      if Scan and $100 <> 0 then Include(Shift, ssShift);
      if Scan and $200 <> 0 then Include(Shift, ssCtrl);
      if Scan and $400 <> 0 then Include(Shift, ssAlt);
    end;
  end
  else
  begin
    for I := 0 to High(KeyAliases) do
      if SameText(S, KeyAliases[I, 0]) then S := KeyAliases[I, 1];
    Vk := TextToShortCut(S) and $FF;
  end;
  Result := Vk <> 0;
end;

function ParseStep(J: TJson; out S: TInputStep; out Problem: string): Boolean;
var
  A: TInputAction;
  Name: string;
  I: Integer;
begin
  Problem := '';
  S.Vk := 0;
  S.Shift := [];
  S.Count := Clamp(J.Int('count', 1), 1, MaxKeyCount);
  S.Hold := Clamp(J.Int('hold_ms', 0), 0, MaxInputMs);
  S.Ms := Clamp(J.Int('ms', 0), 0, MaxInputMs);
  S.Delta := Clamp(J.Int('delta', 0), -100, 100);
  S.Text := '';
  S.Control := Trim(Utf8ToIde(J.Str('control')));
  S.At := Point(J.Int('x', -1), J.Int('y', -1));
  S.Till := Point(J.Int('to_x', -1), J.Int('to_y', -1));
  S.Twice := J.Bool('double', False);
  S.Button := -1;
  Name := LowerCase(J.Str('button', 'left'));
  for I := 0 to High(ButtonNames) do
    if Name = ButtonNames[I] then S.Button := I;
  S.Action := iaWait;
  Name := LowerCase(J.Str('action'));
  for A := Low(TInputAction) to High(TInputAction) do
    if Name = InputActionNames[A] then
    begin
      S.Action := A;
      Name := '';
    end;
  if Name <> '' then Problem := '"' + J.Str('action') + '" is no action: key, text, click, drag, wheel or wait.'
  else
    case S.Action of
      iaKey:
        if not ParseKeys(Utf8ToIde(J.Str('keys')), S.Vk, S.Shift) then
          Problem := '"' + J.Str('keys') + '" is no key: name it as Ctrl+S, Shift+Tab, Enter, Esc, Left, F5 or a ' +
            'character.';
      iaText:
        begin
          S.Text := CodePageToWide(J.Str('text'), CP_UTF8);
          if S.Text = '' then Problem := 'The step has no text.'
          else if Length(S.Text) > MaxInputText then Problem := Format('The text is longer than %d characters.', [MaxInputText]);
        end;
      iaClick:
        if S.Button < 0 then Problem := 'The button is left, right or middle.'
        else if (S.Control = '') and ((S.At.X < 0) or (S.At.Y < 0)) then Problem := 'Give x and y, or a control.';
      iaDrag:
        if (S.At.X < 0) or (S.At.Y < 0) or (S.Till.X < 0) or (S.Till.Y < 0) then Problem := 'Give x, y, to_x and to_y.';
      iaWheel:
        if S.Delta = 0 then Problem := 'Give delta, the notches to turn (positive: away from the user).';
      iaWait:
        if S.Ms <= 0 then Problem := 'Give ms, the milliseconds to wait.';
    end;
  Result := Problem = '';
end;

function ParseSteps(Input: TJson; out Steps: TInputSteps; out Problem: string): Boolean;
var
  L: TJson;
  I: Integer;
begin
  Result := False;
  Steps := nil;
  L := Input.Arr('steps');
  if (L = nil) or (L.Count = 0) then
  begin
    Problem := 'Give the steps.';
    Exit;
  end;
  if L.Count > MaxInputSteps then
  begin
    Problem := Format('At most %d steps in one call.', [MaxInputSteps]);
    Exit;
  end;
  SetLength(Steps, L.Count);
  for I := 0 to L.Count - 1 do
    if not ParseStep(L.Item(I), Steps[I], Problem) then
    begin
      Problem := Format('Step %d: %s', [I + 1, Problem]);
      Exit;
    end;
  Result := True;
end;

{ a step as the approval lists it (UTF-8) }
function StepText(J: TJson): string;
var
  A: string;
begin
  A := J.Str('action');
  if A = 'key' then
  begin
    Result := 'key ' + J.Str('keys');
    if J.Int('count', 1) > 1 then Result := Result + Format(' x%d', [J.Int('count', 1)]);
    if J.Int('hold_ms', 0) > 0 then Result := Result + Format(', held %d ms', [J.Int('hold_ms', 0)]);
  end
  else if A = 'text' then Result := 'type "' + J.Str('text') + '"'
  else if A = 'click' then
  begin
    Result := 'click';
    if J.Bool('double', False) then Result := 'double ' + Result;
    if J.Str('button', 'left') <> 'left' then Result := J.Str('button') + ' ' + Result;
    if J.Str('control') <> '' then Result := Result + ' on "' + J.Str('control') + '"'
    else Result := Result + Format(' at %d,%d', [J.Int('x', 0), J.Int('y', 0)]);
  end
  else if A = 'drag' then
    Result := Format('drag %d,%d to %d,%d', [J.Int('x', 0), J.Int('y', 0), J.Int('to_x', 0), J.Int('to_y', 0)])
  else if A = 'wheel' then
  begin
    Result := Format('wheel %d', [J.Int('delta', 0)]);
    if J.Has('x') then Result := Result + Format(' at %d,%d', [J.Int('x', 0), J.Int('y', 0)]);
  end
  else Result := Format('wait %d ms', [J.Int('ms', 0)]);
end;

{ the keys whose messages carry the extended-key flag }
function IsExtendedKey(Vk: Word): Boolean;
begin
  case Vk of
    VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN, VK_PRIOR, VK_NEXT, VK_HOME, VK_END, VK_INSERT, VK_DELETE, VK_DIVIDE, VK_NUMLOCK,
    VK_RCONTROL, VK_RMENU, VK_APPS: Result := True;
  else
    Result := False;
  end;
end;

{ a point as a mouse message's LPARAM: x in the low word, y in the high one }
function PointParam(const P: TPoint): LPARAM;
begin
  Result := LPARAM(((P.Y and $FFFF) shl 16) or (P.X and $FFFF));
end;

type
  { a thread whose input is joined with the program's thread while it lives, the modifiers held down in their common key
    state: a posted key reaches the program with Shift, Ctrl and Alt as GetKeyState tells them - TranslateMessage's
    characters, the VCL's shift state and shortcuts }
  TKeyStateThread = class(TThread)
  private
    FTarget: DWORD;
    FShift: TShiftState;
    FReady, FDone: THandle;
    procedure Mark(Down: Boolean);
  protected
    procedure Execute; override;
  public
    constructor Create(Target: DWORD; Shift: TShiftState);
    destructor Destroy; override;
  end;

  { plays the steps on the program's top-level window: posted to its windows, or with real input (SendInput) }
  TInputPlayer = class
  private
    FTop: HWND;
    FThread, FPid: DWORD;
    FReal: Boolean;
    FOldFront: HWND;
    FOldCursor: TPoint;
    function Settle: Boolean;
    function InFront: Boolean;
    function FocusWindow: HWND;
    function WindowAt(const P: TPoint): HWND;
    function PointOf(const S: TInputStep; const At: TPoint; out P: TPoint): string;
    procedure PostKey(Wnd: HWND; Vk: Word; Down, Again, Alt: Boolean);
    procedure PostMouse(Wnd: HWND; Msg: UINT; Keys: WPARAM; const P: TPoint);
    procedure SendKey(Vk: Word; Up: Boolean);
    procedure SendChar(C: WideChar; Up: Boolean);
    procedure SendMouse(Flags, Data: DWORD);
    procedure Modifiers(Wnd: HWND; Shift: TShiftState; Down: Boolean);
    function PlayKey(const S: TInputStep): string;
    function PlayText(const S: TInputStep): string;
    function PlayClick(const S: TInputStep): string;
    function PlayDrag(const S: TInputStep): string;
    function PlayWheel(const S: TInputStep): string;
  public
    constructor Create(Top: HWND; Real: Boolean);
    { real input: the window brought to the front; '' or the problem (UTF-8) }
    function Start: string;
    { real input: the pointer and the window in front of before put back }
    procedure Finish;
    { '' or the problem (UTF-8) }
    function Play(const S: TInputStep): string;
  end;

constructor TKeyStateThread.Create(Target: DWORD; Shift: TShiftState);
begin
  { the fields first: Delphi 6's TThread starts in its constructor }
  FTarget := Target;
  FShift := Shift;
  FReady := CreateEvent(nil, True, False, nil);
  FDone := CreateEvent(nil, True, False, nil);
  inherited Create(False);
  WaitForSingleObject(FReady, 2000);
end;

destructor TKeyStateThread.Destroy;
begin
  SetEvent(FDone);
  inherited Destroy;      // waits for the thread
  CloseHandle(FReady);
  CloseHandle(FDone);
end;

procedure TKeyStateThread.Mark(Down: Boolean);
var
  Keys: TKeyboardState;

  procedure SetKey(Vk: Integer);
  begin
    if Down then Keys[Vk] := Keys[Vk] or $80 else Keys[Vk] := Keys[Vk] and not $80;
  end;

begin
  GetKeyboardState(Keys);
  if ssShift in FShift then
  begin
    SetKey(VK_SHIFT);
    SetKey(VK_LSHIFT);
  end;
  if ssCtrl in FShift then
  begin
    SetKey(VK_CONTROL);
    SetKey(VK_LCONTROL);
  end;
  if ssAlt in FShift then
  begin
    SetKey(VK_MENU);
    SetKey(VK_LMENU);
  end;
  SetKeyboardState(Keys);
end;

procedure TKeyStateThread.Execute;
var
  Msg: TMsg;
  Joined: Boolean;
begin
  { a message queue: AttachThreadInput joins only threads that have one }
  PeekMessage(Msg, 0, 0, 0, PM_NOREMOVE);
  Joined := AttachThreadInput(GetCurrentThreadId, FTarget, True);
  if Joined then Mark(True);
  SetEvent(FReady);
  WaitForSingleObject(FDone, 60000);
  if Joined then
  begin
    Mark(False);
    AttachThreadInput(GetCurrentThreadId, FTarget, False);
  end;
end;

constructor TInputPlayer.Create(Top: HWND; Real: Boolean);
begin
  inherited Create;
  FTop := Top;
  FThread := GetWindowThreadProcessId(Top, @FPid);
  FReal := Real;
end;

function TInputPlayer.InFront: Boolean;
var
  Pid: DWORD;
begin
  Pid := 0;
  GetWindowThreadProcessId(GetForegroundWindow, @Pid);
  Result := Pid = FPid;
end;

function TInputPlayer.Start: string;
begin
  Result := '';
  if not FReal then Exit;
  FOldFront := GetForegroundWindow;
  GetCursorPos(FOldCursor);
  if IsIconic(FTop) then ShowWindow(FTop, SW_RESTORE);
  SetForegroundWindow(FTop);
  KitPause(150);
  if not InFront then Result := 'Windows did not let the program''s window come to the front.';
end;

procedure TInputPlayer.Finish;
begin
  if not FReal then Exit;
  SetCursorPos(FOldCursor.X, FOldCursor.Y);
  if IsWindow(FOldFront) then SetForegroundWindow(FOldFront);
end;

{ the program took what was given so far: posted messages are handled once its thread answers a second message (the
  first is answered before the posted ones are taken) }
function TInputPlayer.Settle: Boolean;
begin
  if FReal then Result := True
  else Result := WindowAnswers(FTop) and WindowAnswers(FTop);
  { a window the input closed answers nothing: the input did what it does }
  Result := Result or not IsWindow(FTop);
  KitPause(20);
end;

{ the window of the program's thread that has the keyboard, else its active window, else the top-level one }
function TInputPlayer.FocusWindow: HWND;
var
  Info: TGUIThreadInfo;
begin
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  Result := 0;
  if GetGUIThreadInfo(FThread, Info) then
  begin
    Result := Info.hwndFocus;
    if Result = 0 then Result := Info.hwndActive;
  end;
  if Result = 0 then Result := FTop;
end;

{ the deepest shown, enabled window of the top-level one under the screen point P }
function TInputPlayer.WindowAt(const P: TPoint): HWND;
var
  C: HWND;
  Pt: TPoint;
begin
  Result := FTop;
  repeat
    Pt := P;
    Windows.ScreenToClient(Result, Pt);
    C := ChildWindowFromPointEx(Result, Pt, CWP_SKIPINVISIBLE or CWP_SKIPDISABLED or CWP_SKIPTRANSPARENT);
    if (C = 0) or (C = Result) then Break;
    Result := C;
  until False;
end;

type
  { the shown child window whose caption (without its &) or class is Text (lower case) }
  TControlSearch = record
    Text: string;
    Found: HWND;
  end;
  PControlSearch = ^TControlSearch;

function FindControlWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
var
  S: PControlSearch;
  Buf: array[0..255] of Char;
begin
  Result := True;
  S := PControlSearch(Param);
  if not IsWindowVisible(Wnd) then Exit;
  Buf[GetWindowText(Wnd, Buf, Length(Buf) - 1)] := #0;
  if LowerCase(StringReplace(Buf, '&', '', [rfReplaceAll])) <> S^.Text then
  begin
    Buf[GetClassName(Wnd, Buf, Length(Buf) - 1)] := #0;
    if LowerCase(Buf) <> S^.Text then Exit;
  end;
  S^.Found := Wnd;
  Result := False;
end;

{ the screen point of a step: its control's centre, else At in the window's coordinates (its top left corner 0,0, as
  program_screenshot pictures it) }
function TInputPlayer.PointOf(const S: TInputStep; const At: TPoint; out P: TPoint): string;
var
  Search: TControlSearch;
  R: TRect;
begin
  Result := '';
  if S.Control <> '' then
  begin
    Search.Text := LowerCase(StringReplace(S.Control, '&', '', [rfReplaceAll]));
    Search.Found := 0;
    EnumChildWindows(FTop, @FindControlWindow, LPARAM(@Search));
    if Search.Found = 0 then
    begin
      Result := 'The window has no control "' + IdeToUtf8(S.Control) + '" (a windowed control, by its caption or ' +
        'class: give x and y for another).';
      Exit;
    end;
    GetWindowRect(Search.Found, R);
    P := Point((R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2);
    Exit;
  end;
  GetWindowRect(FTop, R);
  if (At.X < 0) or (At.Y < 0) then
  begin
    P := Point((R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2);
    Exit;
  end;
  P := Point(R.Left + At.X, R.Top + At.Y);
  if (P.X >= R.Right) or (P.Y >= R.Bottom) then
    Result := Format('%d,%d lies outside the window (%d x %d).', [At.X, At.Y, R.Right - R.Left, R.Bottom - R.Top])
  else if FReal and (GetAncestor(WindowFromPoint(P), GA_ROOT) <> FTop) then
    Result := Format('%d,%d is not on the window on the screen: it is covered or off the screen.', [At.X, At.Y]);
end;

procedure TInputPlayer.PostKey(Wnd: HWND; Vk: Word; Down, Again, Alt: Boolean);
var
  L: Cardinal;
  Msg: UINT;
begin
  { the repeat count 1, the scan code, the extended-key flag, the context code (Alt held), the previous state, the
    transition }
  L := 1 or (Cardinal(MapVirtualKey(Vk, 0) and $FF) shl 16);
  if IsExtendedKey(Vk) then L := L or $01000000;
  if Alt then L := L or $20000000;
  if Again then L := L or $40000000;
  if not Down then L := L or $C0000000;
  if Alt or (Vk = VK_MENU) then
  begin
    if Down then Msg := WM_SYSKEYDOWN else Msg := WM_SYSKEYUP;
  end
  else if Down then Msg := WM_KEYDOWN
  else Msg := WM_KEYUP;
  PostMessage(Wnd, Msg, Vk, LPARAM(L));
end;

procedure TInputPlayer.PostMouse(Wnd: HWND; Msg: UINT; Keys: WPARAM; const P: TPoint);
var
  Pt: TPoint;
begin
  Pt := P;
  Windows.ScreenToClient(Wnd, Pt);
  PostMessage(Wnd, Msg, Keys, PointParam(Pt));
end;

procedure TInputPlayer.SendKey(Vk: Word; Up: Boolean);
var
  I: TInput;
begin
  FillChar(I, SizeOf(I), 0);
  I.Itype := INPUT_KEYBOARD;
  I.ki.wVk := Vk;
  I.ki.wScan := MapVirtualKey(Vk, 0);
  if IsExtendedKey(Vk) then I.ki.dwFlags := KeyEvExtended;
  if Up then I.ki.dwFlags := I.ki.dwFlags or KeyEvUp;
  SendInput(1, I, SizeOf(I));
end;

procedure TInputPlayer.SendChar(C: WideChar; Up: Boolean);
var
  I: TInput;
begin
  FillChar(I, SizeOf(I), 0);
  I.Itype := INPUT_KEYBOARD;
  I.ki.wScan := Ord(C);
  I.ki.dwFlags := KeyEvUnicode;
  if Up then I.ki.dwFlags := I.ki.dwFlags or KeyEvUp;
  SendInput(1, I, SizeOf(I));
end;

procedure TInputPlayer.SendMouse(Flags, Data: DWORD);
var
  I: TInput;
begin
  FillChar(I, SizeOf(I), 0);
  I.Itype := INPUT_MOUSE;
  I.mi.dwFlags := Flags;
  I.mi.mouseData := Data;
  SendInput(1, I, SizeOf(I));
end;

{ the modifiers' keys pressed (Down: Ctrl, Alt, Shift) or let go (the other way round): posted to Wnd, or real. Alt
  is not posted: its press and release alone would open the window's menu - the keys carry it (the context code) and
  the key state holds it }
procedure TInputPlayer.Modifiers(Wnd: HWND; Shift: TShiftState; Down: Boolean);
const
  Keys: array[0..2] of Word = (VK_CONTROL, VK_MENU, VK_SHIFT);
var
  I, K: Integer;
  Has: Boolean;
begin
  for I := 0 to 2 do
  begin
    if Down then K := I else K := 2 - I;
    case K of
      0: Has := ssCtrl in Shift;
      1: Has := ssAlt in Shift;
    else
      Has := ssShift in Shift;
    end;
    if not Has then Continue;
    if FReal then SendKey(Keys[K], not Down)
    else if Keys[K] <> VK_MENU then PostKey(Wnd, Keys[K], Down, False, ssAlt in Shift);
  end;
end;

function TInputPlayer.PlayKey(const S: TInputStep): string;
var
  Wnd: HWND;
  Holder: TKeyStateThread;
  I: Integer;
  Alt: Boolean;
  Start: Cardinal;
begin
  Result := '';
  Wnd := FocusWindow;
  Alt := ssAlt in S.Shift;
  Holder := nil;
  if not FReal and (S.Shift <> []) then Holder := TKeyStateThread.Create(FThread, S.Shift);
  try
    Modifiers(Wnd, S.Shift, True);
    for I := 1 to S.Count do
    begin
      if FReal then SendKey(S.Vk, False) else PostKey(Wnd, S.Vk, True, False, Alt);
      { held: the key's repeats, as the keyboard sends them }
      if S.Hold > 0 then
      begin
        Start := GetTickCount;
        repeat
          KitPause(33);
          if FReal then SendKey(S.Vk, False) else PostKey(Wnd, S.Vk, True, True, Alt);
        until GetTickCount - Start >= Cardinal(S.Hold);
      end;
      if FReal then SendKey(S.Vk, True) else PostKey(Wnd, S.Vk, False, False, Alt);
      if not Settle then Break;
    end;
    Modifiers(Wnd, S.Shift, False);
    if not Settle then Result := 'The program''s window no longer answers.';
  finally
    Holder.Free;
  end;
end;

function TInputPlayer.PlayText(const S: TInputStep): string;
var
  Wnd: HWND;
  I: Integer;
  C: WideChar;
begin
  Result := '';
  Wnd := FocusWindow;
  for I := 1 to Length(S.Text) do
  begin
    C := S.Text[I];
    if C = #10 then
    begin
      if (I > 1) and (S.Text[I - 1] = #13) then Continue;
      C := #13;
    end;
    if not FReal then PostMessageW(Wnd, WM_CHAR, Ord(C), 1)
    else if C = #13 then
    begin
      SendKey(VK_RETURN, False);
      SendKey(VK_RETURN, True);
    end
    else
    begin
      SendChar(C, False);
      SendChar(C, True);
    end;
    if (I mod 20 = 0) and not Settle then
    begin
      Result := 'The program''s window no longer answers.';
      Exit;
    end;
  end;
  if not Settle then Result := 'The program''s window no longer answers.';
end;

function TInputPlayer.PlayClick(const S: TInputStep): string;
var
  P: TPoint;
  Wnd: HWND;
  B: Integer;
begin
  Result := PointOf(S, S.At, P);
  if Result <> '' then Exit;
  B := S.Button;
  if FReal then
  begin
    SetCursorPos(P.X, P.Y);
    KitPause(30);
    SendMouse(ButtonEvDown[B], 0);
    SendMouse(ButtonEvUp[B], 0);
    if S.Twice then
    begin
      SendMouse(ButtonEvDown[B], 0);
      SendMouse(ButtonEvUp[B], 0);
    end;
  end
  else
  begin
    Wnd := WindowAt(P);
    PostMouse(Wnd, WM_MOUSEMOVE, 0, P);
    PostMouse(Wnd, ButtonDown[B], ButtonKey[B], P);
    PostMouse(Wnd, ButtonUp[B], 0, P);
    if S.Twice then
    begin
      { the second press: a double click for a class that asks for them, else a press }
      if GetClassLong(Wnd, GCL_STYLE) and CS_DBLCLKS <> 0 then PostMouse(Wnd, ButtonTwice[B], ButtonKey[B], P)
      else PostMouse(Wnd, ButtonDown[B], ButtonKey[B], P);
      PostMouse(Wnd, ButtonUp[B], 0, P);
    end;
  end;
  if not Settle then Result := 'The program''s window no longer answers.';
end;

function TInputPlayer.PlayDrag(const S: TInputStep): string;
const
  Moves = 10;
var
  A, Z, P: TPoint;
  Wnd: HWND;
  I: Integer;
begin
  Wnd := 0;
  Result := PointOf(S, S.At, A);
  if Result = '' then Result := PointOf(S, S.Till, Z);
  if Result <> '' then Exit;
  if FReal then
  begin
    SetCursorPos(A.X, A.Y);
    KitPause(30);
    SendMouse(ButtonEvDown[0], 0);
  end
  else
  begin
    { every message to the window pressed, as the mouse's capture sends them }
    Wnd := WindowAt(A);
    PostMouse(Wnd, WM_MOUSEMOVE, 0, A);
    PostMouse(Wnd, WM_LBUTTONDOWN, MK_LBUTTON, A);
  end;
  for I := 1 to Moves do
  begin
    P := Point(A.X + MulDiv(Z.X - A.X, I, Moves), A.Y + MulDiv(Z.Y - A.Y, I, Moves));
    if FReal then SetCursorPos(P.X, P.Y) else PostMouse(Wnd, WM_MOUSEMOVE, MK_LBUTTON, P);
    KitPause(15);
  end;
  if FReal then SendMouse(ButtonEvUp[0], 0) else PostMouse(Wnd, WM_LBUTTONUP, 0, Z);
  if not Settle then Result := 'The program''s window no longer answers.';
end;

function TInputPlayer.PlayWheel(const S: TInputStep): string;
var
  P: TPoint;
begin
  Result := PointOf(S, S.At, P);
  if Result <> '' then Exit;
  if FReal then
  begin
    SetCursorPos(P.X, P.Y);
    KitPause(30);
    SendMouse(MouseEvWheel, DWORD(S.Delta * WHEEL_DELTA));
  end
  else
    PostMessage(WindowAt(P), WM_MOUSEWHEEL, WPARAM(Cardinal((S.Delta * WHEEL_DELTA) and $FFFF) shl 16), PointParam(P));
  if not Settle then Result := 'The program''s window no longer answers.';
end;

function TInputPlayer.Play(const S: TInputStep): string;
begin
  if not IsWindow(FTop) then
  begin
    Result := 'The program''s window is gone.';
    Exit;
  end;
  { real input goes to the window in front: the developer may have chosen another one meanwhile }
  if FReal and not InFront then
  begin
    Result := 'The program''s window is no longer in front.';
    Exit;
  end;
  case S.Action of
    iaKey: Result := PlayKey(S);
    iaText: Result := PlayText(S);
    iaClick: Result := PlayClick(S);
    iaDrag: Result := PlayDrag(S);
    iaWheel: Result := PlayWheel(S);
  else
    KitPause(S.Ms);
    Result := '';
  end;
end;

function TProgramInputTool.Name: string;
begin
  Result := 'program_input';
end;

function TProgramInputTool.Description: string;
begin
  Result := 'Gives the running program input as a user would - keys, typed text, mouse clicks, drags, the wheel, ' +
    'waits between them - on the window program_screenshot pictures (the program the IDE debugs, else the one ' +
    'run_program started on its own), then returns its picture (picture false: none). A point is x, y in that ' +
    'window as program_screenshot shows it at full size, its top left corner (frame included) 0,0, or for a click ' +
    'the centre of a windowed control named by its caption or class (not a TLabel or TSpeedButton: give their point). ' +
    'The input is posted to the program''s windows: it works with the window off the screen or behind others and ' +
    'never touches the developer''s mouse or keyboard, but a program that polls the keyboard (GetAsyncKeyState) or ' +
    'reads the mouse''s place does not see it - then set real true: the window comes to the front and the system''s ' +
    'mouse and keyboard are used, the pointer and the window in front put back afterwards. A program stopped in the ' +
    'debugger takes no input: continue it first (debug_control).';
end;

procedure TProgramInputTool.DefineInput(Schema: TJson);
var
  Items: TJson;
begin
  SchemaArray(Schema, 'steps', 'object', 'The steps, played in their order.', True);
  Items := Schema.Obj('properties').Obj('steps').Obj('items');
  SchemaEnum(Items, 'action', 'key|text|click|drag|wheel|wait', 'What the step does.', True);
  SchemaProp(Items, 'keys', 'string', 'key: the key with its modifiers, e.g. "Ctrl+S", "Shift+Tab", "Enter", "Esc", ' +
    '"Left", "F5", "a".', False);
  SchemaProp(Items, 'count', 'integer', 'key: how many times it is pressed (default 1).', False);
  SchemaProp(Items, 'hold_ms', 'integer', 'key: how long it is held down, repeating as a held key does (default 0).',
    False);
  SchemaProp(Items, 'text', 'string', 'text: the characters typed into the control that has the keyboard.', False);
  SchemaProp(Items, 'x', 'integer', 'click, drag (its start), wheel: the point''s x in the window (default for the ' +
    'wheel: the window''s centre).', False);
  SchemaProp(Items, 'y', 'integer', 'click, drag, wheel: the point''s y in the window.', False);
  SchemaProp(Items, 'to_x', 'integer', 'drag: where it ends, x.', False);
  SchemaProp(Items, 'to_y', 'integer', 'drag: where it ends, y.', False);
  SchemaProp(Items, 'control', 'string', 'click: a windowed control''s caption or class, clicked in its centre ' +
    '(instead of x and y).', False);
  SchemaEnum(Items, 'button', 'left|right|middle', 'click: the mouse button (default left).', False);
  SchemaProp(Items, 'double', 'boolean', 'click: a double click.', False);
  SchemaProp(Items, 'delta', 'integer', 'wheel: the notches turned, positive away from the user (up).', False);
  SchemaProp(Items, 'ms', 'integer', 'wait: the milliseconds to wait (at most 10000).', False);
  SchemaProp(Schema, 'window_title', 'string', 'A text the window''s title holds (default: its largest window).', False);
  SchemaProp(Schema, 'real', 'boolean', 'Real input through the system''s mouse and keyboard, the window brought to ' +
    'the front (default false: posted to the program''s windows).', False);
  SchemaProp(Schema, 'picture', 'boolean', 'Return the window''s picture after the last step (default true).', False);
end;

function TProgramInputTool.IsChange: Boolean;
begin
  Result := True;
end;

function TProgramInputTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akDebug;
end;

function TProgramInputTool.Summarize(Input: TJson): string;
var
  L: TJson;
begin
  L := Input.Arr('steps');
  if (L <> nil) and (L.Count = 1) then Result := StepText(L.Item(0))
  else if L <> nil then Result := Format('%d steps', [L.Count])
  else Result := '';
  if Input.Bool('real', False) then Result := Result + ' (real input)';
end;

function TProgramInputTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
var
  Steps: TInputSteps;
  Problem, Text: string;
  Wnd: HWND;
  L: TJson;
  I: Integer;
  Buf: array[0..255] of Char;
begin
  Result := ParseSteps(Input, Steps, Problem) and ProgramWindow(Input.Str('window_title'), Wnd, Problem);
  if not Result then
  begin
    Res.Fail(Problem);
    Exit;
  end;
  Buf[GetWindowText(Wnd, Buf, Length(Buf) - 1)] := #0;
  Change.IsAction := True;
  Change.Title := 'Input to the program''s window "' + string(Buf) + '"';
  L := Input.Arr('steps');
  Text := '';
  for I := 0 to L.Count - 1 do Text := Text + StepText(L.Item(I)) + #13#10;
  Change.After := Utf8ToIde(Text);
  if Input.Bool('real', False) then
    Change.Notes := 'Real input: the window comes to the front and your mouse and keyboard are used while it runs - ' +
      'do not use them meanwhile; the pointer and the window in front are put back afterwards.';
end;

procedure TProgramInputTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  Steps: TInputSteps;
  Problem, Lead: string;
  Wnd: HWND;
  Player: TInputPlayer;
  I, Done: Integer;
begin
  if not ParseSteps(Input, Steps, Problem) or not ProgramWindow(Input.Str('window_title'), Wnd, Problem) then
  begin
    Res.Fail(Problem);
    Exit;
  end;
  Done := 0;
  Player := TInputPlayer.Create(Wnd, Input.Bool('real', False));
  try
    Problem := Player.Start;
    if Problem = '' then
      for I := 0 to High(Steps) do
      begin
        if Context.Cancelled then
        begin
          Problem := 'Stopped.';
          Break;
        end;
        Problem := Player.Play(Steps[I]);
        if Problem <> '' then
        begin
          Problem := Format('Step %d: %s', [I + 1, Problem]);
          Break;
        end;
        Inc(Done);
      end;
  finally
    Player.Finish;
    Player.Free;
  end;
  Lead := Format('Did %d of %d steps.', [Done, Length(Steps)]);
  if Problem <> '' then
  begin
    Res.Fail(Lead + ' ' + Problem);
    Exit;
  end;
  if not Input.Bool('picture', True) then
  begin
    Res.Ok(Lead, Format('%d steps', [Done]));
    Exit;
  end;
  { what the input did painted first }
  KitPause(250);
  if IsWindow(Wnd) and WindowAnswers(Wnd) then PutWindowPicture(Wnd, Lead + ' ', Format('%d steps, ', [Done]), Res)
  else Res.Ok(Lead + ' The window is gone or does not answer: no picture.', Format('%d steps', [Done]));
end;

{ ---------------------------------------------------------------- the debugger's state }

function DebuggerServices: IOTADebuggerServices;
begin
  Result := BorlandIDEServices as IOTADebuggerServices;
end;

{ the thread the debugger shows: stopped or not }
function DebugThread(P: IOTAProcess): IOTAThread;
begin
  Result := nil;
  if P = nil then Exit;
  Result := P.CurrentThread;
  if (Result = nil) and (P.ThreadCount > 0) then Result := P.Threads[0];
end;

function IsStopped(T: IOTAThread): Boolean;
begin
  Result := (T <> nil) and (T.State = tsStopped);
end;

function ProgramStopped: Boolean;
begin
  Result := IsStopped(DebugThread(DebugProcess));
end;

{ where the stopped thread T stands: its file and line (none: no source there). RAD Studio's 64-bit IDE gives
  CurrentFile and CurrentLine of the stop before (none after the first): the call stack's innermost frame there }
procedure StopPlace(T: IOTAThread; out F: string; out Line: Integer);
{$IFDEF UNICODE}
var
  FrameFile: string;
  FrameLine: Integer;
{$ENDIF}
begin
  F := T.CurrentFile;
  Line := T.CurrentLine;
  {$IFDEF UNICODE}
  if T.GetCallCount > 0 then
  begin
    T.GetCallPos(1, FrameFile, FrameLine);
    if FrameFile <> '' then
    begin
      F := FrameFile;
      Line := FrameLine;
    end;
  end;
  {$ENDIF}
end;
{ the debugger's phase, and where the thread stopped (thread, file, line, address) }
function DebugPhase(out Sig: string): TDbgPhase;
var
  P: IOTAProcess;
  T: IOTAThread;
  Eip: Cardinal;
  F: string;
  Line: Integer;
  {$IFDEF UNICODE}
  Ctx: TOTAThreadContextEx;
  I: Integer;
  {$ENDIF}
begin
  Sig := '';
  P := DebugProcess;
  if P = nil then
  begin
    Result := dpNone;
    Exit;
  end;
  T := DebugThread(P);
  if not IsStopped(T) then
  begin
    Result := dpRunning;
    Exit;
  end;
  Result := dpStopped;
  try
    {$IFDEF UNICODE}
    { RAD Studio's context is the program's platform's (x86, x64): its bytes hashed (FNV-1a) - every stop changes
      them, the same stop reads the same }
    Ctx := T.OTAThreadContextEx;
    Eip := 2166136261;
    for I := 0 to SizeOf(Ctx) - 1 do Eip := (Eip xor PByte(PAnsiChar(@Ctx) + I)^) * 16777619;
    {$ELSE}
    Eip := T.Context.Eip;
    {$ENDIF}
  except
    Eip := 0;
  end;
  { the place as the state's report gives it (StopPlace), not CurrentFile / CurrentLine, which RAD Studio's 64-bit
    IDE leaves at the stop before }
  StopPlace(T, F, Line);
  Sig := Format('%d|%s|%d|%x', [T.GetOSThreadID, F, Line, Eip]);
end;


{ a file the debugger names, with its folder: as it is when it has one, else the active project's }
function SourcePath(const F: string): string;
begin
  if (F = '') or (ExtractFilePath(F) <> '') then Result := F
  else Result := ProjectFolder(ActiveProject) + F;
end;

{ the source line Line of F, trimmed (UTF-8); '' when it cannot be read }
function SourceLine(const F: string; Line: Integer): string;
var
  FromEditor, Modified: Boolean;
  Text: string;
  S: Integer;
  L: TStringList;
begin
  Result := '';
  if (F = '') or (Line < 1) or ((FindSourceEditor(F) = nil) and not FileExists(F)) then Exit;
  L := TStringList.Create;
  try
    Text := ReadFileUtf8(F, FromEditor, Modified);
    S := LineStart(Text, Line);
    if S = 0 then Exit;
    L.Text := Copy(Text, S, 2000);
    if L.Count > 0 then Result := Trim(L[0]);
  finally
    L.Free;
  end;
end;

function FindNoticeProc(Wnd: HWND; Found: LPARAM): BOOL; stdcall;
var
  Buf: array[0..255] of Char;
begin
  Result := True;
  if IsWindowVisible(Wnd) and (GetWindowText(Wnd, Buf, Length(Buf)) > 0) and (StrPas(Buf) = NoticeCaption) then
  begin
    PHandle(Found)^ := Wnd;
    Result := False;
  end;
end;

function NoticeTextProc(Wnd: HWND; Lines: LPARAM): BOOL; stdcall;
var
  Buf: array[0..1023] of Char;
  Cls: array[0..63] of Char;
begin
  Result := True;
  GetClassName(Wnd, Cls, Length(Cls));
  if SameText(StrPas(Cls), 'Static') and (GetWindowText(Wnd, Buf, Length(Buf)) > 0) then
    TStrings(Lines).Add(StrPas(Buf));
end;

{ the IDE's exception notification of this stop, when it shows one: its text where its window has
  it, else its title (UTF-8) }
function ExceptionNotice: string;
var
  Wnd: DWORD;
  L: TStringList;
begin
  Result := '';
  Wnd := 0;
  EnumThreadWindows(GetCurrentThreadId, @FindNoticeProc, LPARAM(@Wnd));
  if Wnd = 0 then Exit;
  L := TStringList.Create;
  try
    EnumChildWindows(Wnd, @NoticeTextProc, LPARAM(L));
    if L.Count > 0 then Result := IdeToUtf8(Trim(StringReplace(L.Text, #13#10, ' ', [rfReplaceAll])))
    else Result := NoticeCaption;
  finally
    L.Free;
  end;
end;

{ main thread: the debugger's state for the model (UTF-8) - with Source, the source around the stop }
function DebugStateText(Source: Boolean): string;
var
  P: IOTAProcess;
  T: IOTAThread;
  B: TStringList;
  F, Notice, FrameFile, Text: string;
  I, N, Line, FrameLine: Integer;
  FromEditor, Modified: Boolean;
begin
  P := DebugProcess;
  if P = nil then
  begin
    Result := 'The debugger runs no program.';
    Exit;
  end;
  T := DebugThread(P);
  B := TStringList.Create;
  try
    if not IsStopped(T) then
      B.Add(Format('The program (process %d) is running.', [P.ProcessId]))
    else
    begin
      StopPlace(T, F, Line);
      F := SourcePath(F);
      if (F <> '') and (Line > 0) then
        B.Add(Format('The program (process %d) is stopped in thread %d at %s(%d): %s', [P.ProcessId,
          T.GetOSThreadID, IdeToUtf8(F), Line, SourceLine(F, Line)]))
      else
        B.Add(Format('The program (process %d) is stopped in thread %d where there is no source (the CPU view ' +
          'shows the code).', [P.ProcessId, T.GetOSThreadID]));
      Notice := ExceptionNotice;
      if Notice <> '' then B.Add('The IDE notifies of an exception: ' + Notice);
      if Source and (F <> '') and (Line > 0) and ((FindSourceEditor(F) <> nil) or FileExists(F)) then
      begin
        Text := ReadFileUtf8(F, FromEditor, Modified);
        B.Add(Format('Line %d runs next:', [Line]));
        B.Add(TrimRightText(Snippet(Text, Line, Line)));
      end;
      N := T.GetCallCount;
      if N > 0 then
      begin
        B.Add('Call stack (innermost first):');
        for I := 1 to N do
        begin
          if I > MaxFrames then
          begin
            B.Add(Format('  ... %d more', [N - MaxFrames]));
            Break;
          end;
          T.GetCallPos(I, FrameFile, FrameLine);
          if FrameFile <> '' then
            B.Add(Format('  %s  %s(%d)', [IdeToUtf8(T.GetCallHeader(I)), IdeToUtf8(ExtractFileName(FrameFile)), FrameLine]))
          else
            B.Add('  ' + IdeToUtf8(T.GetCallHeader(I)));
        end;
      end;
    end;
    if P.ThreadCount > 1 then
    begin
      B.Add(Format('%d threads:', [P.ThreadCount]));
      for I := 0 to P.ThreadCount - 1 do
      begin
        T := P.Threads[I];
        StopPlace(T, FrameFile, FrameLine);
        if FrameFile <> '' then
          B.Add(Format('  %d at %s(%d)', [T.GetOSThreadID, IdeToUtf8(ExtractFileName(FrameFile)), FrameLine]))
        else
          B.Add(Format('  %d', [T.GetOSThreadID]));
      end;
    end;
    Result := TrimRightText(B.Text);
  finally
    B.Free;
  end;
end;

{ ---------------------------------------------------------------- TDebugRunTool }

function TDebugRunTool.IsChange: Boolean;
begin
  Result := True;
end;

function TDebugRunTool.RunsInMainThread: Boolean;
begin
  Result := False;
end;

procedure TDebugRunTool.Poll;
begin
  FPhase := DebugPhase(FSig);
end;

procedure TDebugRunTool.Report;
begin
  FState := DebugStateText(True);
end;

{ the place a DebugPhase signature names: its file and line, without the thread and the registers }
function SigPlace(const Sig: string): string;
var
  P: Integer;
begin
  Result := Sig;
  P := Pos('|', Result);
  Delete(Result, 1, P);
  P := Length(Result);
  while (P > 0) and (Result[P] <> '|') do Dec(P);
  if P > 0 then SetLength(Result, P - 1);
end;

{ Sig stops at another line of source than StartSig: a step's own stop (the file's name in any case) }
function MovedOn(const StartSig, Sig: string): Boolean;
begin
  Result := (Pos('|', SigPlace(Sig)) > 1) and not SameText(SigPlace(Sig), SigPlace(StartSig));
end;

{ a signature's place as the model reads places: Unit1.pas(12); '' without source }
function PlaceText(const Sig: string): string;
var
  P: Integer;
begin
  Result := SigPlace(Sig);
  P := Pos('|', Result);
  if P <= 1 then Result := ''
  else Result := ExtractFileName(Copy(Result, 1, P - 1)) + '(' + Copy(Result, P + 1, MaxInt) + ')';
end;

function TDebugRunTool.Wait(Context: TAiToolContext; Seconds: Integer): TDbgOutcome;
const
  { a step still stopped at its old place, never seen running, after this long: given again, once }
  AgainAfter = 5000;
var
  Start, Elapsed, Settle: Cardinal;
  SeenProcess, SeenRun: Boolean;
  Before: string;
begin
  Start := GetTickCount;
  { the place of the poll before: a step's new place counts once two polls agree on it }
  Before := '';
  { the old place counts before the time is up }
  if FSettle + 200 > Cardinal(Seconds) * 1000 then FSettle := Cardinal(Seconds) * 1000 - 200;
  SeenProcess := FStartPhase <> dpNone;
  SeenRun := False;
  repeat
    Sleep(100);
    if Context.Cancelled then
    begin
      Result := doCancelled;
      Exit;
    end;
    Context.RunInMainThread(Poll);
    Elapsed := GetTickCount - Start;
    case FPhase of
      dpNone:
        if SeenProcess then
        begin
          Result := doEnded;
          Exit;
        end;
      dpRunning:
        begin
          SeenProcess := True;
          SeenRun := True;
        end;
      dpStopped:
        begin
          SeenProcess := True;
          { a stop of its own: seen running since, or another stop, or still stopped after a while. A step's only at
            another line of source two polls agree on: RAD Studio's 64-bit IDE gives the stop before for a while after a
            step - its line in every thread, another thread current at times, one without source too }
          if (not FMoves and (SeenRun or (FSig <> FStartSig))) or
            (FMoves and MovedOn(FStartSig, FSig) and SameText(SigPlace(FSig), Before)) or
            (Elapsed >= FSettle) then
          begin
            Result := doStopped;
            Exit;
          end;
        end;
    end;
    if FPhase = dpStopped then Before := SigPlace(FSig) else Before := '';
    { RAD Studio's 64-bit IDE now and then does not take a step's command (after an evaluation): no run, no new place }
    if FMoves and not FAgain and not SeenRun and (Elapsed >= AgainAfter) and (FPhase = dpStopped) and
      not MovedOn(FStartSig, FSig) then
    begin
      FAgain := True;
      Settle := FSettle;
      Context.RunInMainThread(Act);
      FSettle := Settle;
    end;
  until Elapsed >= Cardinal(Seconds) * 1000;
  if SeenProcess then Result := doRunning else Result := doNotStarted;
end;

function TimeoutOf(Input: TJson): Integer;
begin
  Result := TimeoutArg(Input, 10);
end;

procedure TDebugRunTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
const
  Says: array[TDbgOutcome] of string = ('stopped', 'the program ended', 'running', 'not started', 'stopped waiting');
var
  Outcome: TDbgOutcome;
  Seconds: Integer;
  Text: string;
begin
  FInput := Input;
  FProblem := '';
  FText := '';
  FWaits := True;
  FSettle := 1500;
  FMoves := False;
  FAgain := False;
  Seconds := 0;
  Context.RunInMainThread(Poll);
  FStartPhase := FPhase;
  FStartSig := FSig;
  Context.RunInMainThread(Act);
  if FProblem <> '' then
  begin
    Res.Fail(FProblem);
    Exit;
  end;
  Outcome := doStopped;
  if FWaits then
  begin
    Seconds := TimeoutOf(Input);
    Context.Status('Waiting for the program ...');
    Outcome := Wait(Context, Seconds);
  end;
  if Outcome = doCancelled then
  begin
    { the IDE is not asked for its state now: a stopped session runs nothing in the main thread }
    Res.Ok(FText + 'The user stopped the assistant while it waited; the program may still run under the debugger.',
      Says[Outcome]);
    Exit;
  end;
  Context.RunInMainThread(Report);
  Text := FText;
  case Outcome of
    doEnded: Text := Text + 'The program ended.';
    doRunning: Text := Text + Format('It did not stop within %d seconds. ', [Seconds]);
    doNotStarted: Text := Text + Format('No program was seen under the debugger within %d seconds: it may have ' +
      'ended at once, or the IDE shows why it did not start (a message box, the Messages view).', [Seconds]);
  end;
  if Outcome <> doEnded then Text := Text + #10 + FState;
  if FMoves and (PlaceText(FStartSig) <> '') then Text := Text + #10'The step began at ' + PlaceText(FStartSig) + '.';
  if FAgain then Text := Text + ' The IDE did not take the step''s command at first; it was given again.';
  if (Outcome = doStopped) and FMoves and not MovedOn(FStartSig, FSig) then
    Text := Text + #10'It is still where it was before the step: the step may not have ended yet (debug_state shows ' +
      'where it is now), or the line runs again (a loop on one line).';
  if Outcome = doRunning then
    Text := Text + #10'It stops at a breakpoint or an exception; debug_state shows where, debug_control pauses or ends it.';
  Res.Ok(Text, Says[Outcome]);
end;

{ ---------------------------------------------------------------- run_program }

function TRunProgramTool.Name: string;
begin
  Result := 'run_program';
end;

function TRunProgramTool.Description: string;
begin
  Result := 'Builds a project open in the IDE (the active one by default) as build_project does, then runs its ' +
    'program. With debug true it runs under the IDE''s debugger as Run | Run (F9) does - with the project''s run ' +
    'parameters - and waits until the program stops at a breakpoint or an exception, ends, or timeout_seconds ' +
    'pass; then it reports where it stopped, as debug_state. Without the debugger the program runs on its own; ' +
    'with wait_for_exit it waits for its end and returns its exit code and its console output (a console ' +
    'program''s; it is ended after timeout_seconds). A library or package runs through the project''s host ' +
    'application. An Android program (D6 Studio) runs on the device adb reaches, as the active project: built, ' +
    'installed and started as Run does, under the debugger with debug true; wait_for_exit and parameters do not ' +
    'apply to it. The user is asked to approve it.';
end;

procedure TRunProgramTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'project', 'string', 'The project''s file or name, for a project of the group that is not the ' +
    'active one.', False);
  SchemaProp(Schema, 'debug', 'boolean', 'Run under the IDE''s debugger (default false).', False);
  SchemaProp(Schema, 'parameters', 'string', 'The command line parameters of a run without the debugger (default: ' +
    'the project''s Run | Parameters). Under the debugger the project''s apply: set them with set_project_option ' +
    '(RunParams).', False);
  SchemaProp(Schema, 'wait_for_exit', 'boolean', 'Without the debugger: wait for the program to end and return its ' +
    'exit code and console output (default false: it is started and left running).', False);
  SchemaProp(Schema, 'timeout_seconds', 'integer', 'How long to wait: for the debugger to stop, or for the program ' +
    'to end (default 10, at most 600).', False);
end;

function TRunProgramTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('project');
  if Input.Bool('debug', False) then Result := Trim(Result + ' (debug)');
end;

function TRunProgramTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
var
  P: IOTAProject;
begin
  Result := ProjectArgOrFail(Input, Res, P);
  if not Result then Exit;
  Change.IsAction := True;
  Change.FileName := KitProjectFile(P);
  if Input.Bool('debug', False) then Change.Title := 'Run ' + DisplayPath(KitProjectFile(P)) + ' under the debugger'
  else Change.Title := 'Build and run ' + DisplayPath(KitProjectFile(P));
  Change.After := ProjectOutputFile(P);
  if Input.Has('parameters') and not Input.Bool('debug', False) then
    Change.After := Change.After + ' ' + ArgIde(Input, 'parameters');
  Change.Notes := 'The program is built first; then it runs.';
  if AndroidProjectFile(KitProjectFile(P), Change.After) then
    Change.Notes := 'The program is built first; then it is installed on the Android device and started there.';
end;

{ main thread: built, and what runs found }
procedure TRunProgramTool.Prepare;
var
  P: IOTAProject;
  Output, Note, Host: string;
begin
  if not BuildableProject(FInput, 'The program runs under the debugger already: use debug_control (continue, or ' +
    'reset to end it).', P, FProblem) then Exit;
  FOther := IsOtherProject(KitProjectFile(P));
  FAndroid := AndroidProjectFile(KitProjectFile(P), FExe);
  if FAndroid then
  begin
    if FOther then
      FProblem := 'An Android program runs on the device as the active project only: open ' +
        IdeToUtf8(ExtractFileName(KitProjectFile(P))) + ' as the active project first (open_project).';
    Exit;
  end;
  if not BuildInIde(P, False, Output, Note) then
  begin
    FProblem := 'The build of ' + IdeToUtf8(ExtractFileName(KitProjectFile(P))) + ' failed: build_project gives its messages.';
    Exit;
  end;
  FExe := Output;
  if not SameText(ExtractFileExt(Output), '.exe') then
  begin
    Host := ExpandIdeMacros(OptionText(ProjectOptionsOf(P), 'HostApplication'));
    if Host = '' then
    begin
      FProblem := IdeToUtf8(ExtractFileName(Output)) + ' is no program: give the project a host application to ' +
        'run it with (set_project_option HostApplication).';
      Exit;
    end;
    FExe := Host;
  end;
  if not FileExists(FExe) then
  begin
    FProblem := 'There is no program ' + IdeToUtf8(FExe) + ' to run.';
    Exit;
  end;
  if FInput.Has('parameters') then FParams := ArgIde(FInput, 'parameters')
  else FParams := OptionText(ProjectOptionsOf(P), 'RunParams');
  FDir := ExtractFilePath(FExe);
  FText := IdeToUtf8(Format('Built %s (%s: %s). ', [ExtractFileName(KitProjectFile(P)), Output, Note]));
end;

{ main thread: the Android program of Prepare built, installed and started, under the debugger with debug true;
  FProblem with D6 Studio's lines when a step failed, else FText }
procedure TRunProgramTool.RunOnDevice;
var
  S: IKitStudioAndroid;
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    if StudioAndroid(S) and S.RunAndroid(FInput.Bool('debug', False), Lines) then
      FText := IdeToUtf8(Format('Built %s, installed it on the device and started it. ', [ExtractFileName(FExe)]))
    else
      FProblem := IdeToUtf8('The Run of ' + ExtractFileName(FExe) + ' on the device failed:'#10 + Trim(Lines.Text));
  finally
    Lines.Free;
  end;
end;

{ main thread: Run | Run }
procedure TRunProgramTool.StartDebug;
var
  A: TBasicAction;
begin
  if FAndroid then
  begin
    RunOnDevice;
    Exit;
  end;
  A := KitIdeAction('RunRunCommand');
  if A = nil then
    FProblem := 'The IDE has no Run | Run command to start the debugger with.'
  else if not A.Execute then
    FProblem := 'The IDE did not start the program: its Run | Run command is disabled.';
end;

procedure TRunProgramTool.Act;
begin
  Prepare;
  if (FProblem = '') and FInput.Bool('debug', False) then StartDebug;
end;

{ a program started on its own, not waited for: its process id; 0 with Problem (UTF-8) }
function StartProgram(const Exe, Params, Dir: string; out Problem: string; out ExitCode: Cardinal;
  out Ended: Boolean): Cardinal;
var
  SI: TStartupInfo;
  PI: TProcessInformation;
  Cmd: WideString;
begin
  Result := 0;
  Problem := '';
  Ended := False;
  ExitCode := 0;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  Cmd := CodePageToWide('"' + Exe + '" ' + Params, CP_ACP);
  if not CreateProcessW(nil, PWideChar(Cmd), nil, nil, False, 0, nil, PWideChar(CodePageToWide(Dir, CP_ACP)), SI, PI) then
  begin
    Problem := IdeToUtf8(Format('%s could not be started: %s', [Exe, SysErrorMessage(GetLastError)]));
    Exit;
  end;
  Result := PI.dwProcessId;
  { a program that ends at once (a failed start, a console program) is reported with its exit code }
  if WaitForSingleObject(PI.hProcess, 1500) = WAIT_OBJECT_0 then
  begin
    Ended := True;
    GetExitCodeProcess(PI.hProcess, ExitCode);
  end;
  CloseHandle(PI.hThread);
  CloseHandle(PI.hProcess);
end;

procedure TRunProgramTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  Seconds, Code: Integer;
  Pid, ExitCode: Cardinal;
  Ended: Boolean;
  RunEnd: TKitRunEnd;
  Output, Errors, Problem, Summary: string;
begin
  FOther := False;
  if Input.Bool('debug', False) then
  begin
    inherited Execute(Context, Input, Res);
    Res.OtherProject := FOther;
    Exit;
  end;
  FInput := Input;
  FProblem := '';
  FText := '';
  Context.Status('Building the project ...');
  Context.RunInMainThread(Prepare);
  Res.OtherProject := FOther;
  if (FProblem = '') and FAndroid then
  begin
    Context.Status('Running ' + IdeToUtf8(ExtractFileName(FExe)) + ' on the device ...');
    Context.RunInMainThread(RunOnDevice);
    if FProblem = '' then
    begin
      Res.Ok(FText + 'It runs without the debugger.', 'running on the device');
      Exit;
    end;
  end;
  if FProblem <> '' then
  begin
    Res.Fail(FProblem);
    Exit;
  end;
  if Input.Bool('wait_for_exit', False) then
  begin
    Seconds := TimeoutOf(Input);
    Context.Status('Running ' + IdeToUtf8(ExtractFileName(FExe)) + ' ...');
    try
      Code := RunProcessEx(CodePageToWide('"' + FExe + '" ' + FParams, CP_ACP), CodePageToWide(FDir, CP_ACP), nil, True,
        Output, Errors, Cardinal(Seconds) * 1000, Context.Cancelled, RunEnd);
    except
      on E: Exception do
      begin
        Res.Fail(FText + IdeToUtf8(FExe + ' could not be started: ' + E.Message));
        Exit;
      end;
    end;
    Output := ProcessOutcome(IdeToUtf8(FExe), Code, RunEnd, Seconds, IdeToUtf8(SystemToIde(Output)), Summary);
    Res.Ok(FText + Output, Summary);
    Exit;
  end;
  Pid := StartProgram(FExe, FParams, FDir, Problem, ExitCode, Ended);
  if Pid = 0 then Res.Fail(FText + Problem)
  else if Ended then
    Res.Ok(FText + Format('%s started and ended at once with exit code %d.', [IdeToUtf8(FExe), ExitCode]),
      Format('exit code %d', [ExitCode]))
  else
  begin
    LastProgramPid := Pid;
    Res.Ok(FText + Format('%s is running (process id %d), without the debugger.', [IdeToUtf8(FExe), Pid]), 'running');
  end;
end;

{ ---------------------------------------------------------------- debug_control }

function TDebugControlTool.Name: string;
begin
  Result := 'debug_control';
end;

function TDebugControlTool.Description: string;
begin
  Result := 'Gives the IDE''s debugger a command for the program it runs (run_program with debug true starts it): ' +
    'continue (Run, F9), step_over (F8), trace_into (F7), run_to_line (Run to Cursor, at path and line), pause ' +
    '(Program Pause), reset (Program Reset: the program ends). Then it waits until the program stops again, ' +
    'ends, or timeout_seconds pass, and reports where it stopped as debug_state does. The user is asked to ' +
    'approve every command but pause.';
end;

procedure TDebugControlTool.DefineInput(Schema: TJson);
begin
  SchemaEnum(Schema, 'action', 'continue|step_over|trace_into|run_to_line|pause|reset', 'The command.', True);
  SchemaProp(Schema, 'path', 'string', 'run_to_line: the source file.', False);
  SchemaProp(Schema, 'line', 'integer', 'run_to_line: the line (1-based).', False);
  SchemaProp(Schema, 'timeout_seconds', 'integer', 'How long to wait for the program to stop (default 10, at most ' +
    '600).', False);
end;

function TDebugRunTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akDebug;
end;

function TRunProgramTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akRun;
end;

{ a run builds the program first: a run that starts has compiled it }
function TRunProgramTool.ChecksCode: Boolean;
begin
  Result := True;
end;

{ pausing the program only stops it where it is, for its state to be read }
function TDebugControlTool.ReadsOnly(Input: TJson): Boolean;
begin
  Result := Input.Str('action') = 'pause';
end;

{ adding or removing a breakpoint changes the IDE's state }
function TBreakpointTool.ReadsOnly(Input: TJson): Boolean;
begin
  Result := Input.Str('action') = 'list';
end;

function TEvaluateTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akDebug;
end;

function TDebugControlTool.AsksFirst(Input: TJson): Boolean;
begin
  Result := Input.Str('action') <> 'pause';
end;

function TDebugControlTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('action');
  if Input.Str('path') <> '' then Result := Format('%s %s(%d)', [Result, FileNamePart(Input.Str('path')), Input.Int('line', 0)]);
end;

function TDebugControlTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
begin
  Result := DebugProcess <> nil;
  if not Result then
  begin
    Res.Fail('The debugger runs no program: start it with run_program (debug true).');
    Exit;
  end;
  Change.IsAction := True;
  Change.Title := 'Debugger: ' + StringReplace(Input.Str('action'), '_', ' ', [rfReplaceAll]);
  if Input.Str('action') = 'run_to_line' then
    Change.After := Format('%s(%d)', [ArgPath(Input, 'path'), Input.Int('line', 0)])
  else if Input.Str('action') = 'reset' then
    Change.Notes := 'The program ends.';
end;

procedure TDebugControlTool.Act;
var
  P: IOTAProcess;
  Action, F: string;
  Stopped: Boolean;
begin
  P := DebugProcess;
  if P = nil then
  begin
    FProblem := 'The debugger runs no program: start it with run_program (debug true).';
    Exit;
  end;
  Action := FInput.Str('action');
  { a step mostly stops elsewhere: RAD Studio's 64-bit IDE goes on reporting the old stop for a while - more than 10
    seconds once -, so the old place counts only at the end of the time given (Wait keeps it within it) }
  if (Action = 'step_over') or (Action = 'trace_into') then
  begin
    FSettle := 600000;
    FMoves := True;
  end;
  Stopped := IsStopped(DebugThread(P));
  if (Action = 'pause') and not Stopped then P.Pause
  else if Action = 'pause' then FWaits := False
  else if Action = 'reset' then P.Terminate
  else if not Stopped then
    FProblem := 'The program is running: pause it first (debug_control pause), or wait for a breakpoint (debug_state).'
  else if Action = 'continue' then P.Run(ormRun)
  else if Action = 'step_over' then P.Run(ormStmtStepOver)
  else if Action = 'trace_into' then P.Run(ormStmtStepInto)
  else if Action = 'run_to_line' then
  begin
    F := ArgPath(FInput, 'path');
    if (F = '') or (FInput.Int('line', 0) < 1) then
    begin
      FProblem := 'run_to_line needs path and line.';
      Exit;
    end;
    { Run to Cursor runs to the code editor's cursor }
    ShowFileAt(F, FInput.Int('line', 0), 1);
    P.Run(ormRunToCursor);
  end
  else FProblem := 'There is no action ' + Action + '.';
end;

{ ---------------------------------------------------------------- debug_state }

function TDebugStateTool.Name: string;
begin
  Result := 'debug_state';
end;

function TDebugStateTool.Description: string;
begin
  Result := 'Returns the state of the IDE''s debugger: whether it runs a program; when the program is stopped, ' +
    'the line it stopped at with the source around it, the call stack, the threads, and the IDE''s notification ' +
    'of an exception when it shows one.';
end;

procedure TDebugStateTool.DefineInput(Schema: TJson);
begin
end;

procedure TDebugStateTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
begin
  Res.Ok(DebugStateText(True), 'debugger state');
end;

{ ---------------------------------------------------------------- debug_breakpoint }

function TBreakpointTool.Name: string;
begin
  Result := 'debug_breakpoint';
end;

function TBreakpointTool.Description: string;
begin
  Result := 'Adds a source breakpoint at a line of a file (with a condition or a pass count if you like), removes ' +
    'the breakpoints of a line, or lists the IDE''s source breakpoints. They are the IDE''s own, shown in the ' +
    'editor''s gutter and the Breakpoints view. Put one on a line with code: a line without code is not stopped at.';
end;

procedure TBreakpointTool.DefineInput(Schema: TJson);
begin
  SchemaEnum(Schema, 'action', 'add|remove|list', 'What to do.', True);
  SchemaProp(Schema, 'path', 'string', 'add, remove: the source file.', False);
  SchemaProp(Schema, 'line', 'integer', 'add, remove: the line (1-based).', False);
  SchemaProp(Schema, 'condition', 'string', 'add: stop only when this expression is true.', False);
  SchemaProp(Schema, 'pass_count', 'integer', 'add: stop only at this pass.', False);
end;

{ the breakpoint is at Line of F }
function BreakpointAt(B: IOTABreakpoint; const F: string; Line: Integer): Boolean;
begin
  Result := (B.LineNumber = Line) and (SameText(B.FileName, F) or
    ((ExtractFilePath(B.FileName) = '') and SameText(B.FileName, ExtractFileName(F))));
end;

{ Delphi 6's editor command Toggle Breakpoint: ecToggleBreakpoint of its EditorActionLists; nil in
  an IDE without it (D6 Studio) }
function EditorToggleBreakpoint: TBasicAction;
var
  M, A: TComponent;
  I: Integer;
begin
  Result := nil;
  M := nil;
  for I := 0 to Screen.DataModuleCount - 1 do
    if SameText(Screen.DataModules[I].Name, 'EditorActionLists') then M := Screen.DataModules[I];
  if M = nil then M := Application.FindComponent('EditorActionLists');
  if M = nil then Exit;
  A := M.FindComponent('ecToggleBreakpoint');
  if A is TBasicAction then Result := TBasicAction(A);
end;

{ the source breakpoint at F(Line) set or taken out by Delphi 6's editor command, the file shown at
  the line first: there NewSourceBreakpoint raises EListError while no process runs, and a breakpoint
  taken out by Destruct raises "dangling reference count" once the expert lets it go. False in an IDE
  without the command }
function ToggleBreakpointInEditor(const F: string; Line: Integer): Boolean;
var
  A: TBasicAction;
begin
  A := EditorToggleBreakpoint;
  Result := A <> nil;
  if not Result then Exit;
  ShowFileAt(F, Line, 1);
  Result := A.Execute;
end;

{ the source breakpoint at F(Line); nil: none }
function BreakpointOf(D: IOTADebuggerServices; const F: string; Line: Integer): IOTABreakpoint;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to D.SourceBkptCount - 1 do
    if BreakpointAt(D.SourceBkpts[I], F, Line) then Result := D.SourceBkpts[I];
end;

{ a source breakpoint at F(Line): asked so that no reference to it is left held - Delphi 6's editor
  command may take it out next }
function HasBreakpoint(D: IOTADebuggerServices; const F: string; Line: Integer): Boolean;
begin
  Result := BreakpointOf(D, F, Line) <> nil;
end;

procedure TBreakpointTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  D: IOTADebuggerServices;
  B: IOTABreakpoint;
  Action, F, S: string;
  Line, I, N: Integer;
  L: TStringList;
begin
  D := DebuggerServices;
  Action := Input.Str('action');
  F := ArgPath(Input, 'path');
  Line := Input.Int('line', 0);
  if Action = 'list' then
  begin
    L := TStringList.Create;
    try
      for I := 0 to D.SourceBkptCount - 1 do
      begin
        B := D.SourceBkpts[I];
        S := Format('  %s(%d)', [IdeToUtf8(B.FileName), B.LineNumber]);
        if not B.Enabled then S := S + ' disabled';
        if B.Expression <> '' then S := S + ', condition ' + IdeToUtf8(B.Expression);
        if B.PassCount > 0 then S := S + Format(', pass count %d', [B.PassCount]);
        L.Add(S);
      end;
      if L.Count = 0 then Res.Ok('There are no source breakpoints.', 'none')
      else Res.Ok(Format('%d source breakpoints:', [L.Count]) + #10 + L.Text, Format('%d breakpoints', [L.Count]));
    finally
      L.Free;
    end;
    Exit;
  end;
  if (F = '') or (Line < 1) then
  begin
    Res.Fail(Action + ' needs path and line.');
    Exit;
  end;
  if Action = 'remove' then
  begin
    N := 0;
    if EditorToggleBreakpoint <> nil then
    begin
      { Delphi 6's: the editor's command takes it out }
      if HasBreakpoint(D, F, Line) then
      begin
        ToggleBreakpointInEditor(F, Line);
        N := 1;
      end;
    end
    else
      for I := D.SourceBkptCount - 1 downto 0 do
        if BreakpointAt(D.SourceBkpts[I], F, Line) then
        begin
          {$IFDEF UNICODE}D.RemoveBreakpoint(D.SourceBkpts[I]);{$ELSE}D.SourceBkpts[I].Destruct;{$ENDIF}
          Inc(N);
        end;
    if (N > 0) and HasBreakpoint(D, F, Line) then
      Res.Fail(Format('The IDE did not take out the breakpoint at %s(%d).', [IdeToUtf8(F), Line]))
    else if N = 0 then Res.Fail(Format('There is no breakpoint at %s(%d).', [IdeToUtf8(F), Line]))
    else Res.Ok(Format('Removed the breakpoint at %s(%d).', [IdeToUtf8(F), Line]), 'removed');
    Exit;
  end;
  if (FindSourceEditor(F) = nil) and not FileExists(F) then
  begin
    Res.Fail('There is no file ' + IdeToUtf8(F) + '.');
    Exit;
  end;
  for I := 0 to D.SourceBkptCount - 1 do
    if BreakpointAt(D.SourceBkpts[I], F, Line) then
    begin
      Res.Ok(Format('There is a breakpoint at %s(%d) already.', [IdeToUtf8(F), Line]), 'there already');
      Exit;
    end;
  try
    B := D.NewSourceBreakpoint(F, Line, nil);
  except
    on EListError do
    begin
      { Delphi 6's while no process runs: the editor's command sets it }
      B := nil;
      if ToggleBreakpointInEditor(F, Line) then B := BreakpointOf(D, F, Line);
    end;
  end;
  if B = nil then
  begin
    Res.Fail(Format('The IDE set no breakpoint at %s(%d).', [IdeToUtf8(F), Line]));
    Exit;
  end;
  if Input.Str('condition') <> '' then B.Expression := ArgIde(Input, 'condition');
  if Input.Int('pass_count', 0) > 0 then B.PassCount := Input.Int('pass_count', 0);
  Res.Ok(Format('Breakpoint at %s(%d): %s', [IdeToUtf8(F), Line, SourceLine(F, Line)]), 'added');
end;

{ ---------------------------------------------------------------- debug_evaluate }

function TEvaluateTool.Name: string;
begin
  Result := 'debug_evaluate';
end;

function TEvaluateTool.Description: string;
begin
  Result := 'Evaluates an expression in the program the debugger has stopped, as Evaluate/Modify does: variables, ' +
    'fields, array items, typecasts, with a format such as ",h" (hexadecimal) after it. It reads only, unless ' +
    'allow_side_effects lets it call functions and property getters in the program - then the user is asked to ' +
    'approve it.';
end;

procedure TEvaluateTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'expression', 'string', 'The expression, in Delphi''s syntax.', True);
  SchemaProp(Schema, 'allow_side_effects', 'boolean', 'Let the evaluator call functions and property getters in the ' +
    'program (default false).', False);
end;

function TEvaluateTool.AsksFirst(Input: TJson): Boolean;
begin
  Result := Input.Bool('allow_side_effects', False);
end;

function TEvaluateTool.Summarize(Input: TJson): string;
begin
  Result := TruncateUtf8(Input.Str('expression'), 60);
end;

function TEvaluateTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
begin
  Change.IsAction := True;
  Change.Title := 'Evaluate, calling code in the program';
  Change.After := ArgIde(Input, 'expression');
  Result := True;
end;

procedure TEvaluateTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  T: IOTAThread;
  Buf: array[0..8191] of Char;
  CanModify: Boolean;
  Addr, Size, Val: LongWord;
  Expr, Spec: string;
  R: TOTAEvaluateResult;
  K, I: Integer;
begin
  T := DebugThread(DebugProcess);
  if not IsStopped(T) then
  begin
    Res.Fail('The debugger has no stopped program to evaluate in: debug_state shows its state.');
    Exit;
  end;
  Expr := Trim(ArgIde(Input, 'expression'));
  { a format after the last comma - ",h", ",d", ",m" -, as Evaluate/Modify reads it }
  Spec := '';
  K := LastDelimiter(',', Expr);
  if (K > 1) and (K < Length(Expr)) and (Length(Expr) - K <= 4) then
  begin
    Spec := Trim(Copy(Expr, K + 1, MaxInt));
    for I := 1 to Length(Spec) do
      if not (Spec[I] in ['A'..'Z', 'a'..'z', '0'..'9']) then Spec := '';
    if Spec <> '' then Expr := Trim(Copy(Expr, 1, K - 1));
  end;
  FillChar(Buf, SizeOf(Buf), 0);
  R := T.Evaluate(Expr, Buf, Length(Buf), CanModify, Input.Bool('allow_side_effects', False),
    PAnsiChar({$IFDEF UNICODE}AnsiString(Spec){$ELSE}Spec{$ENDIF}), Addr,
    Size, Val);
  case R of
    erOK: Res.Ok(IdeToUtf8(Expr + ' = ' + StrPas(Buf)), TruncateUtf8(IdeToUtf8(StrPas(Buf)), 60));
    erDeferred: Res.Fail('The evaluator has to run code in the program to answer, and answers later, which this ' +
      'tool does not wait for: evaluate fields and variables rather than properties and functions.');
  else
    if StrPas(Buf) <> '' then Res.Fail(IdeToUtf8(Expr + ': ' + StrPas(Buf)))
    else Res.Fail(IdeToUtf8(Expr) + ' cannot be evaluated.');
  end;
end;

end.
