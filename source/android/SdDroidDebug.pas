{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidDebug;

{ D6 Studio - the debugger of Android programs: a session with a program Run started on the device waiting for a
  debugger (am start -D), over JDWP (SdDbgJdwp) through the port adb forwards to it. It gives the debugger's front end
  what the Win32 engine gives - the source breakpoints of the engine's list, stops, steps, the call stack, the local
  variables with their fields and elements, the program's log lines (logcat) - in the engine's types. Each unit is a
  Java package of its own (Lunit1/TForm1;): the classes of the units that hold breakpoints are watched as they are
  prepared, and System's for its exceptions. }

interface

uses
  Windows, SysUtils, Classes, ExtCtrls, SdDbgEngine, SdDbgJdwp, SdDroidSyms, SdDroidCppExpr;

type
  { a class of the program as the session knows it: its methods, their lines and variables read when first needed }
  TDroidClass = class
  public
    Id: TJdwpId;
    Signature, SourceFile, FileName: string;  // FileName: the source's full path ('' not found)
    Methods: TJdwpMembers;
    MethodsRead: Boolean;
    Lines: array of TJdwpLines;
    LinesRead: array of Boolean;
    Vars: array of TJdwpVariables;
    VarsRead: array of Boolean;
    Fields: TJdwpMembers;
    FieldsRead: Boolean;
    Super: TJdwpId;
    SuperRead: Boolean;
  end;

  { a variable of the frame shown: its name, signature, value, slot (-1: Self) }
  TDroidLocal = record
    Name, Signature: string;
    Value: TJdwpValue;
    Slot: Integer;               // -1: none (Self, a variable in a box)
    Box: TJdwpId;                // the box (an array of one) a variable that nested routines share lives in; 0: none
  end;

  { where a value Resolve found lives: what Modify changes }
  TDroidPlaceKind = (dpNone, dpSlot, dpField, dpStatic, dpElement);
  TDroidPlace = record
    Kind: TDroidPlaceKind;
    Slot, Index: Integer;
    Obj, Cls, Field: TJdwpId;
  end;
  TDroidLocals = array of TDroidLocal;

  { a field of a record's variant part, read from the part's bytes: its value as JDWP's (Tag 'V': none - other bytes,
    their text in Text), signature and Pascal type }
  TDroidVarField = record
    Name, Sig, TypeName, Text: string;
    Value: TJdwpValue;
  end;
  TDroidVarFields = array of TDroidVarField;

  TDroidDebugSession = class(TDbgSession)
  private
    FEngine: TDebugger;
    FClient: TJdwpClient;
    FTimer: TTimer;
    FState: TDbgState;
    FAdb, FPackage, FPid, FTitle: string;
    FPort: Word;
    FSourceDirs: TStringList;
    FClasses: TList;
    FPackages: TStringList;           // the units whose classes are watched being prepared
    FStepExcluded: TStringList;       // the classes a step does not stop in: Java's, Android's, the runtime's units
    FBpIds: array of Integer;         // the breakpoint requests set ...
    FBpOwners: array of TDbgBreakpoint; // ... and the engine's breakpoints they are of ...
    FBpKinds: array of Byte;          // ... and their events' kinds (jeBreakpoint, jeFieldModification)
    FBpSignature: string;               // ... the engine's list as they were set for (BreakpointSignature)
    FBpResolved: Boolean;               // a breakpoint's Valid changed: the IDE shows them again (BreakpointsShown)
    FIgnoreExceptions: Boolean;         // a breakpoint's 'Ignore subsequent exceptions' (its 'Handle' ends it)
    FPlace: TDroidPlace;              // the place of the value Resolve found last
    FStepId, FRunToId: Integer;
    FMainThread, FThread: TJdwpId;
    FThreadIds: array of TJdwpId;     // the Java threads the IDE named, its thread id each one's index + 1
    FFrames: TJdwpFrames;
    FCurrent: Integer;
    FStands: Integer;                 // the stops so far (StandCount)
    FStopOnExceptions: Boolean;
    FCppProgram: Boolean;             // the program is a C++ one: Evaluate/Modify use the C++ expression evaluator
    FCppPlace: TSdCppPlace;           // the place the C++ evaluator found last (what Modify changes)
    FPascalThrow: TJdwpId;            // System's TPascalThrow, once prepared
    FLogPipe: THandle;
    FLogInfo: TProcessInformation;
    FLogPending: string;
    FOnStop: TDbgStopEvent;
    FOnExit: TDbgExitEvent;
    FOnLog: TDbgLogEvent;
    FOnStateChange: TNotifyEvent;
    function Adb(const Args: string; out Output: string): Boolean;
    procedure Log(Kind: TDbgLogKind; const Text: string);
    procedure SetState(Value: TDbgState);
    procedure Poll(Sender: TObject);
    procedure Ended(Code: Cardinal);
    procedure WatchPackage(const Pkg: string);
    procedure WatchBreakpointFiles;
    { the engine's source breakpoints, where and whether on: the requests are set again when it changes - a breakpoint
      added, removed or switched by whatever part of the IDE }
    function BreakpointSignature: string;
    { the engine's breakpoints shown again when one was set or cleared in the program (FBpResolved) }
    procedure BreakpointsShown;
    function FindClass(Id: TJdwpId): TDroidClass;
    function ClassOf(Id: TJdwpId): TDroidClass;
    function AddClass(Id: TJdwpId; const Signature: string): TDroidClass;
    procedure ReadMethods(C: TDroidClass);
    function MethodIndex(C: TDroidClass; Method: TJdwpId): Integer;
    function LinesOf(C: TDroidClass; M: Integer): TJdwpLines;
    function VarsOf(C: TDroidClass; M: Integer): TJdwpVariables;
    function FindSource(const Name: string): string;
    function LineAt(C: TDroidClass; M: Integer; Index: Int64): Integer;
    function LocationOf(C: TDroidClass; Line: Integer; var L: TJdwpLocation): Boolean;
    procedure SetBreakpointsIn(C: TDroidClass);
    { a request for BP (an event of Kind) kept with it }
    procedure AddRequest(Kind: Byte; Id: Integer; BP: TDbgBreakpoint);
    { the data breakpoints (Break When Changed's): their expressions' fields watched - a global's, an object's }
    procedure SetDataBreakpoints;
    { the request's breakpoint (nil: none any more) }
    function RequestOwner(RequestId: Integer): TDbgBreakpoint;
    procedure ClearRequests;
    procedure Stopped(Reason: TDbgStopReason; Thread: TJdwpId; const Msg: string);
    function MakeFrame(I: Integer): TDbgFrame;
    { a frame of any thread as the IDE's }
    function FrameOf(const F: TJdwpFrame): TDbgFrame;
    { Thread the one inspected: its frames, the top one chosen }
    procedure TakeThread(Thread: TJdwpId);
    { a Java thread's id for the IDE, the same for the session's life; and back (0: none) }
    function IdOf(Thread: TJdwpId): Cardinal;
    function ThreadOf(Id: Cardinal): TJdwpId;
    function FrameLocals(out L: TDroidLocals): Boolean;
    function ExceptionText(const E: TJdwpValue): string;
    function FieldValue(Obj: TJdwpId; const Name: string; out V: TJdwpValue; out Sig: string): Boolean;
    procedure ReadFields(C: TDroidClass);
    { the index of C's own field Name in C.Fields, static or not (-1: none) }
    function FindField(C: TDroidClass; const Name: string; Static: Boolean): Integer;
    { C's superclass (0: none), asked once }
    function SuperOf(C: TDroidClass): TJdwpId;
    { C's superclass chain reaches java.lang.Throwable (so an instance of C can be thrown) }
    function ExtendsThrowable(C: TDroidClass): Boolean;
    { the engine's source breakpoints marked as set in no program (FBpResolved when one was) }
    procedure ForgetBreakpoints;
    { the process as the Event Log names it: "name (pid)" }
    function ProcessText: string;
    function UnitClassOf(Frame: TDroidClass): TJdwpId;
    function GlobalValue(const Name: string; out V: TJdwpValue; out Sig: string): Boolean;
    function ThreadVarValue(C: TDroidClass; const Name: string; out V: TJdwpValue; out Sig: string): Boolean;
    function BoxValue(Box: TJdwpId; const BoxSig: string; out V: TJdwpValue; out Sig: string): Boolean;
    function Resolve(const Expr: string; out V: TJdwpValue; out Sig: string): Boolean;
    { a pointer of the program's (System's TPtr: an array and an index): the value it points at, as text }
    function PointerText(Obj: TJdwpId): string;
    { the fields of the variant part of the record Obj (of class C), which lie in its bytes, the field $v: the static
      fields $vf$Name$Offset$Kind of C (the compiler's) name and place them }
    function VariantFields(Obj: TJdwpId; C: TDroidClass): TDroidVarFields;
    function MakeVar(const Name, Expr, Sig: string; const V: TJdwpValue): TDbgVar;
    procedure Step(Depth: Integer);
    function ParseValue(const Text, Sig: string; out V: TJdwpValue; out Err: string): Boolean;
    function Compare(const A, B: TJdwpValue): Integer;
    function ConditionHolds(const Cond: string): Boolean;
    function BreakpointStops(RequestId: Integer; Thread: TJdwpId): Boolean;
  public
    { Engine: the IDE's engine, whose breakpoints the session sets }
    constructor Create(Engine: TDebugger);
    destructor Destroy; override;
    { the program Package, started by "am start -D" and waiting for a debugger, attached to through the adb of
      AdbExe; SourceDirs: where its sources are. False with Error }
    function Start(const AdbExe, Package, Title: string; SourceDirs: TStrings; out Error: string): Boolean;
    function SessionState: TDbgState; override;
    procedure Resume; override;
    procedure Pause; override;
    procedure Stop; override;
    procedure Detach; override;
    procedure StepOver; override;
    procedure StepInto; override;
    procedure StepOut; override;
    procedure RunToLine(const FileName: string; Line: Integer); override;
    { the engine's breakpoints changed: the requests set again }
    procedure BreakpointsChanged;
    function GetCallStack(out Frames: TDbgFrameArray): Boolean; override;
    function GetLocals(out Vars: TDbgVarArray): Boolean; override;
    { the program's code is never called, no visualizer is used }
    function Evaluate(const Expr: string; out V: TDbgVar; out Err: string; Calls, Visualize: Boolean): Boolean;
      override;
    function GetChildren(const Expr: string; out Vars: TDbgVarArray; Calls, Visualize: Boolean): Boolean; override;
    { Expr's variable, field or element given the value of the text Value }
    function Modify(const Expr, Value: string; out Err: string; Calls: Boolean = True): Boolean; override;
    { the program's threads as the IDE's other parts see them: a number each (IdOf), the one inspected current }
    function ProcessId: Cardinal; override;
    function GetThreads(out Threads: TDbgThreadArray; Places: Boolean = False): Boolean; override;
    function CurrentThreadId: Cardinal; override;
    function SelectThread(ThreadId: Cardinal): Boolean; override;
    { Expr can be watched by a data breakpoint: a global variable or an object's field (Err: why not) }
    function CanWatch(const Expr: string; out Err: string): Boolean;
    function StandCount: Integer; override;
    function FrameIndex: Integer; override;
    procedure SelectFrame(I: Integer); override;
    property State: TDbgState read FState;
    { stop at the exceptions Pascal code raises, caught or not (Java's uncaught exceptions always) }
    property StopOnExceptions: Boolean read FStopOnExceptions write FStopOnExceptions;
    { the program is a C++Builder one: Evaluate/Modify evaluate C++ expressions (SdDroidCppExpr) instead of a Pascal
      variable/field/element path }
    property CppProgram: Boolean read FCppProgram write FCppProgram;
    property OnStop: TDbgStopEvent read FOnStop write FOnStop;
    property OnExit: TDbgExitEvent read FOnExit write FOnExit;
    property OnLog: TDbgLogEvent read FOnLog write FOnLog;
    property OnStateChange: TNotifyEvent read FOnStateChange write FOnStateChange;
  end;

implementation

uses
  SdRdProto, SdProject;

const
  { the classes whose code a step does not stop in: Android's and Java's }
  StepExcluded: array[0..8] of string = ('java.*', 'javax.*', 'android.*', 'androidx.*', 'dalvik.*', 'libcore.*',
    'sun.*', 'com.android.*', 'kotlin.*');
  PascalThrowSig = 'Lsystem/TPascalThrow;';
  ChildLimit = 200;                   // the elements of an array shown

{ a signature as a Pascal type's name }
function PascalType(const Sig: string): string;
begin
  case JdwpTagOf(Sig) of
    'I': Result := 'Integer';
    'J': Result := 'Int64';
    'D': Result := 'Double';
    'F': Result := 'Single';
    'Z': Result := 'Boolean';
    'C': Result := 'Char';
    'B': Result := 'ShortInt';
    'S': Result := 'SmallInt';
    '[': Result := 'array of ' + PascalType(Copy(Sig, 2, MaxInt));
    'L':
      if Sig = 'Ljava/lang/String;' then Result := 'string' else Result := DescSimpleName(Sig);
  else
    Result := Sig;
  end;
end;

{ the program's own classes (a unit's package), not Java's or Android's }
function IsOwnClass(const Sig: string): Boolean;
var
  I: Integer;
  Dotted: string;
begin
  Result := (Sig <> '') and (Sig[1] = 'L');
  if not Result then Exit;
  Dotted := StringReplace(Copy(Sig, 2, MaxInt), '/', '.', [rfReplaceAll]);
  for I := Low(StepExcluded) to High(StepExcluded) do
    if Copy(Dotted, 1, Length(StepExcluded[I]) - 1) = Copy(StepExcluded[I], 1, Length(StepExcluded[I]) - 1) then
    begin
      Result := False;
      Exit;
    end;
end;


{ ---------------------------------------------------------------- TDroidDebugSession }

constructor TDroidDebugSession.Create(Engine: TDebugger);
begin
  inherited Create;
  FEngine := Engine;
  FSourceDirs := TStringList.Create;
  FClasses := TList.Create;
  FPackages := TStringList.Create;
  FPackages.Sorted := True;
  FStepExcluded := TStringList.Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := 30;
  FTimer.OnTimer := Poll;
  FStopOnExceptions := True;
end;

destructor TDroidDebugSession.Destroy;
var
  I: Integer;
begin
  { its program ends with the IDE, which is told nothing any more }
  FOnStop := nil;
  FOnExit := nil;
  FOnLog := nil;
  FOnStateChange := nil;
  if FState <> dsNone then Stop;
  FTimer.Free;
  for I := 0 to FClasses.Count - 1 do TDroidClass(FClasses[I]).Free;
  FClasses.Free;
  FPackages.Free;
  FStepExcluded.Free;
  FSourceDirs.Free;
  inherited Destroy;
end;

function TDroidDebugSession.Adb(const Args: string; out Output: string): Boolean;
var
  Code: Cardinal;
begin
  Result := RunConsoleTool('"' + FAdb + '" ' + Args, ExtractFilePath(FAdb), Output, Code) and (Code = 0);
  Output := Trim(Output);
end;

procedure TDroidDebugSession.Log(Kind: TDbgLogKind; const Text: string);
begin
  if Assigned(FOnLog) then FOnLog(Self, Kind, Text);
end;

procedure TDroidDebugSession.SetState(Value: TDbgState);
begin
  FState := Value;
  if Assigned(FOnStateChange) then FOnStateChange(Self);
end;

function TDroidDebugSession.Start(const AdbExe, Package, Title: string; SourceDirs: TStrings;
  out Error: string): Boolean;
var
  Out: string;
  I: Integer;
  Classes: TJdwpClasses;
  Found: TSearchRec;
begin
  Result := False;
  Error := '';
  FAdb := AdbExe;
  FPackage := Package;
  FTitle := Title;
  FSourceDirs.Assign(SourceDirs);
  { a step goes over the runtime's units as Delphi's goes over the VCL without its debug units }
  FStepExcluded.Clear;
  for I := Low(StepExcluded) to High(StepExcluded) do FStepExcluded.Add(StepExcluded[I]);
  if AndroidRtlDir <> '' then
    if FindFirst(IncludeTrailingPathDelimiter(AndroidRtlDir) + '*.pas', faAnyFile, Found) = 0 then
    begin
      repeat
        FStepExcluded.Add(LowerCase(ChangeFileExt(Found.Name, '')) + '.*');
      until FindNext(Found) <> 0;
      FindClose(Found);
    end;
  { the program's process: am start -D made it wait for a debugger }
  FPid := '';
  for I := 1 to 50 do
  begin
    if Adb('shell pidof ' + Package, Out) and (StrToIntDef(Out, 0) > 0) then
    begin
      FPid := Out;
      Break;
    end;
    Sleep(100);
  end;
  if FPid = '' then
  begin
    Error := Format('The program %s did not start on the device', [Package]);
    Exit;
  end;
  FPort := RdFreePort('127.0.0.1');
  if not Adb(Format('forward tcp:%d jdwp:%s', [FPort, FPid]), Out) then
  begin
    Error := 'adb could not forward the program''s debugger port: ' + Out;
    Exit;
  end;
  try
    FClient := TJdwpClient.Create(FPort);
    { a C++ program's Run starts the app normally and attaches to the running process (am start -D is unreliable on
      some devices): hold the VM while we set the breakpoints and exception requests below, then Resume - as a
      wait-for-debugger start would, so a breakpoint hit right after does not race the setup }
    if FCppProgram then FClient.Suspend;
    { the program's units with breakpoints, and System for its exceptions, as their classes are prepared; those
      prepared already }
    FBpSignature := BreakpointSignature;
    WatchBreakpointFiles;
    WatchPackage('system');
    Classes := FClient.AllClasses;
    for I := 0 to High(Classes) do
      if (FPackages.IndexOf(DescPackage(Classes[I].Signature)) >= 0) or
         (FCppProgram and IsOwnClass(Classes[I].Signature)) then
        AddClass(Classes[I].Id, Classes[I].Signature);
    { what nobody catches, Java's included }
    FClient.SetEvent(jeException, jsAll, [FClient.ModException(0, False, True)]);
    FClient.Resume;
  except
    on E: EJdwp do
    begin
      Error := E.Message;
      FreeAndNil(FClient);
      Adb(Format('forward --remove tcp:%d', [FPort]), Out);
      Exit;
    end;
  end;
  { the program's lines: its Writeln (the tag D7) and the runtime's errors }
  FLogPending := '';
  if not StartPiped(Format('"%s" logcat -v brief --pid=%s D7:V AndroidRuntime:E *:S', [FAdb, FPid]),
    ExtractFilePath(FAdb), FLogPipe, FLogInfo) then
    FLogPipe := 0;
  Log(lkProcess, Format('Process %s, on the device through adb', [ProcessText]));
  FTimer.Enabled := True;
  SetState(dsRunning);
  Result := True;
end;

procedure TDroidDebugSession.Ended(Code: Cardinal);
var
  Out: string;
  I: Integer;
begin
  FTimer.Enabled := False;
  FreeAndNil(FClient);
  if FLogPipe <> 0 then
  begin
    TerminateProcess(FLogInfo.hProcess, 0);
    CloseHandle(FLogInfo.hThread);
    CloseHandle(FLogInfo.hProcess);
    CloseHandle(FLogPipe);
    FLogPipe := 0;
  end;
  if FPort <> 0 then Adb(Format('forward --remove tcp:%d', [FPort]), Out);
  FPort := 0;
  FFrames := nil;
  ForgetBreakpoints;
  FBpIds := nil;
  FBpOwners := nil;
  FBpKinds := nil;
  FStepId := 0;
  FRunToId := 0;
  FPackages.Clear;
  { the IDs are the ended process's }
  for I := 0 to FClasses.Count - 1 do TDroidClass(FClasses[I]).Free;
  FClasses.Clear;
  FMainThread := 0;
  FThread := 0;
  FThreadIds := nil;
  { a data breakpoint watched a field of this run's objects: off with the session, as Delphi 7's }
  for I := 0 to FEngine.BreakpointCount - 1 do
    if FEngine.Breakpoints[I].Kind = bkData then FEngine.Breakpoints[I].Enabled := False;
  FPascalThrow := 0;
  FState := dsNone;
  if Assigned(FOnExit) then FOnExit(Self, Code);
end;

procedure TDroidDebugSession.WatchPackage(const Pkg: string);
begin
  if (Pkg = '') or (FPackages.IndexOf(Pkg) >= 0) then Exit;
  FPackages.Add(Pkg);
  FClient.SetEvent(jeClassPrepare, jsAll, [FClient.ModClassMatch(Pkg + '.*')]);
end;

{ the packages of the units the source breakpoints are in }
procedure TDroidDebugSession.WatchBreakpointFiles;
var
  I: Integer;
  BP: TDbgBreakpoint;
begin
  for I := 0 to FEngine.BreakpointCount - 1 do
  begin
    BP := FEngine.Breakpoints[I];
    if BP.Kind = bkSource then WatchPackage(LowerCase(ChangeFileExt(ExtractFileName(BP.FileName), '')));
  end;
end;

function TDroidDebugSession.FindClass(Id: TJdwpId): TDroidClass;
var
  I: Integer;
begin
  for I := 0 to FClasses.Count - 1 do
  begin
    Result := FClasses[I];
    if Result.Id = Id then Exit;
  end;
  Result := nil;
end;

function TDroidDebugSession.ClassOf(Id: TJdwpId): TDroidClass;
begin
  Result := FindClass(Id);
  if Result = nil then Result := AddClass(Id, FClient.Signature(Id));
end;

function TDroidDebugSession.AddClass(Id: TJdwpId; const Signature: string): TDroidClass;
begin
  Result := FindClass(Id);
  if Result <> nil then Exit;
  Result := TDroidClass.Create;
  Result.Id := Id;
  Result.Signature := Signature;
  FClasses.Add(Result);
  if IsOwnClass(Signature) then
  begin
    Result.SourceFile := FClient.SourceFile(Id);
    Result.FileName := FindSource(Result.SourceFile);
    Log(lkModule, Format('Class load: %s (%s)', [DescSimpleName(Signature), DescPackage(Signature)]));
  end;
  SetBreakpointsIn(Result);
  if Signature = PascalThrowSig then
  begin
    FPascalThrow := Id;
    if FStopOnExceptions then FClient.SetEvent(jeException, jsAll, [FClient.ModException(Id, True, True)]);
  end;
  { a C++ program's own exception classes (a class that is thrown extends Throwable, and has no single wrapper the way
    Pascal's exceptions have TPascalThrow): stop when one is raised, caught or not, as Stop on Language Exceptions does -
    the per-class request covers it }
  if FCppProgram and FStopOnExceptions and (Signature <> PascalThrowSig) and IsOwnClass(Signature) and
     ExtendsThrowable(Result) then
    FClient.SetEvent(jeException, jsAll, [FClient.ModException(Id, True, True)]);
end;

{ C's superclass chain reaches java.lang.Throwable (so an instance of C can be thrown and caught) }
function TDroidDebugSession.ExtendsThrowable(C: TDroidClass): Boolean;
var
  Id: TJdwpId;
  K: Integer;
begin
  Result := False;
  Id := C.Id;
  K := 0;
  while (Id <> 0) and (K < 64) do
  begin
    if FClient.Signature(Id) = 'Ljava/lang/Throwable;' then begin Result := True; Exit; end;
    Id := FClient.Superclass(Id);
    Inc(K);
  end;
end;

procedure TDroidDebugSession.ReadMethods(C: TDroidClass);
begin
  if C.MethodsRead then Exit;
  C.MethodsRead := True;
  C.Methods := FClient.Methods(C.Id);
  SetLength(C.Lines, Length(C.Methods));
  SetLength(C.LinesRead, Length(C.Methods));
  SetLength(C.Vars, Length(C.Methods));
  SetLength(C.VarsRead, Length(C.Methods));
end;

function TDroidDebugSession.MethodIndex(C: TDroidClass; Method: TJdwpId): Integer;
begin
  ReadMethods(C);
  for Result := 0 to High(C.Methods) do
    if C.Methods[Result].Id = Method then Exit;
  Result := -1;
end;

function TDroidDebugSession.LinesOf(C: TDroidClass; M: Integer): TJdwpLines;
begin
  if not C.LinesRead[M] then
  begin
    C.LinesRead[M] := True;
    C.Lines[M] := FClient.LineTable(C.Id, C.Methods[M].Id);
  end;
  Result := C.Lines[M];
end;

function TDroidDebugSession.VarsOf(C: TDroidClass; M: Integer): TJdwpVariables;
begin
  if not C.VarsRead[M] then
  begin
    C.VarsRead[M] := True;
    C.Vars[M] := FClient.VariableTable(C.Id, C.Methods[M].Id);
  end;
  Result := C.Vars[M];
end;

function TDroidDebugSession.FindSource(const Name: string): string;
var
  I: Integer;
begin
  Result := '';
  if Name = '' then Exit;
  for I := 0 to FSourceDirs.Count - 1 do
    if FileExists(IncludeTrailingPathDelimiter(FSourceDirs[I]) + Name) then
    begin
      Result := IncludeTrailingPathDelimiter(FSourceDirs[I]) + Name;
      Exit;
    end;
end;

{ the line of the code unit Index of a method: the last entry of its line table at or before it }
function TDroidDebugSession.LineAt(C: TDroidClass; M: Integer; Index: Int64): Integer;
var
  L: TJdwpLines;
  I: Integer;
  Best: Int64;
begin
  Result := 0;
  if M < 0 then Exit;
  L := LinesOf(C, M);
  Best := -1;
  for I := 0 to High(L) do
    if (L[I].Index <= Index) and (L[I].Index >= Best) then
    begin
      Best := L[I].Index;
      Result := L[I].Line;
    end;
end;

{ the first code unit of Line in the first of the class's methods that has the line }
function TDroidDebugSession.LocationOf(C: TDroidClass; Line: Integer; var L: TJdwpLocation): Boolean;
var
  M, I: Integer;
  Lines: TJdwpLines;
begin
  Result := False;
  ReadMethods(C);
  for M := 0 to High(C.Methods) do
  begin
    Lines := LinesOf(C, M);
    for I := 0 to High(Lines) do
      if (Lines[I].Line = Line) and (not Result or (Lines[I].Index < L.Index)) then
      begin
        L.Tag := 1;
        L.Cls := C.Id;
        L.Method := C.Methods[M].Id;
        L.Index := Lines[I].Index;
        Result := True;
      end;
    if Result then Exit;
  end;
end;

procedure TDroidDebugSession.SetBreakpointsIn(C: TDroidClass);
var
  I: Integer;
  BP: TDbgBreakpoint;
  L: TJdwpLocation;
begin
  if C.SourceFile = '' then Exit;
  for I := 0 to FEngine.BreakpointCount - 1 do
  begin
    BP := FEngine.Breakpoints[I];
    if (BP.Kind <> bkSource) or not BP.Enabled or not SameText(ExtractFileName(BP.FileName), C.SourceFile) then
      Continue;
    if LocationOf(C, BP.Line, L) then
    begin
      { set in the program: the gutter shows it as resolved }
      if not BP.Valid then
      begin
        BP.Valid := True;
        FBpResolved := True;
      end;
      AddRequest(jeBreakpoint, FClient.SetEvent(jeBreakpoint, jsAll, [FClient.ModLocation(L)]), BP);
    end;
  end;
end;

procedure TDroidDebugSession.AddRequest(Kind: Byte; Id: Integer; BP: TDbgBreakpoint);
var
  K: Integer;
begin
  K := Length(FBpIds);
  SetLength(FBpIds, K + 1);
  SetLength(FBpOwners, K + 1);
  SetLength(FBpKinds, K + 1);
  FBpIds[K] := Id;
  FBpOwners[K] := BP;
  FBpKinds[K] := Kind;
end;

function TDroidDebugSession.RequestOwner(RequestId: Integer): TDbgBreakpoint;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to High(FBpIds) do
    if FBpIds[I] = RequestId then Result := FBpOwners[I];
end;

{ a data breakpoint's expression is a field on the JVM - a unit's variable a static field, an object's field that
  object's (InstanceOnly) -; a local variable, an element or a variable whose address is taken (a box's element)
  cannot be watched: the breakpoint stays unresolved }
procedure TDroidDebugSession.SetDataBreakpoints;
var
  I: Integer;
  BP: TDbgBreakpoint;
  V: TJdwpValue;
  Sig: string;
begin
  for I := 0 to FEngine.BreakpointCount - 1 do
  begin
    BP := FEngine.Breakpoints[I];
    if (BP.Kind <> bkData) or not BP.Enabled or (BP.Watch = '') then Continue;
    if not Resolve(BP.Watch, V, Sig) or not (FPlace.Kind in [dpField, dpStatic]) then
    begin
      Log(lkBreakpoint, Format('Data breakpoint %s: only a global variable or an object''s field can be watched',
        [BP.Watch]));
      Continue;
    end;
    if FPlace.Kind = dpField then
      AddRequest(jeFieldModification, FClient.SetEvent(jeFieldModification, jsAll,
        [FClient.ModField(FPlace.Cls, FPlace.Field), FClient.ModInstance(FPlace.Obj)]), BP)
    else
      AddRequest(jeFieldModification, FClient.SetEvent(jeFieldModification, jsAll,
        [FClient.ModField(FPlace.Cls, FPlace.Field)]), BP);
    if not BP.Valid then
    begin
      BP.Valid := True;
      FBpResolved := True;
    end;
  end;
end;

{ through the engine's list: an owner of a request may be gone }
procedure TDroidDebugSession.ForgetBreakpoints;
var
  I: Integer;
begin
  for I := 0 to FEngine.BreakpointCount - 1 do
    if (FEngine.Breakpoints[I].Kind in [bkSource, bkData]) and FEngine.Breakpoints[I].Valid then
    begin
      FEngine.Breakpoints[I].Valid := False;
      FBpResolved := True;
    end;
end;

function TDroidDebugSession.ProcessText: string;
begin
  Result := Format('%s (%s)', [FTitle, FPid]);
end;

procedure TDroidDebugSession.ClearRequests;
var
  I: Integer;
begin
  ForgetBreakpoints;
  for I := 0 to High(FBpIds) do FClient.ClearEvent(FBpKinds[I], FBpIds[I]);
  FBpIds := nil;
  FBpOwners := nil;
  FBpKinds := nil;
end;

procedure TDroidDebugSession.BreakpointsShown;
begin
  if not FBpResolved then Exit;
  FBpResolved := False;
  if Assigned(FEngine.OnBreakpointsChanged) then FEngine.OnBreakpointsChanged(FEngine);
end;

function TDroidDebugSession.BreakpointSignature: string;
var
  I: Integer;
  BP: TDbgBreakpoint;
begin
  Result := '';
  for I := 0 to FEngine.BreakpointCount - 1 do
  begin
    BP := FEngine.Breakpoints[I];
    if BP.Kind = bkSource then
      Result := Result + IntToHex(Integer(BP), 8) + IntToStr(Ord(BP.Enabled)) + IntToStr(BP.Line) + BP.FileName + '|'
    else if BP.Kind = bkData then
      Result := Result + IntToHex(Integer(BP), 8) + IntToStr(Ord(BP.Enabled)) + BP.Watch + '|';
  end;
end;

procedure TDroidDebugSession.BreakpointsChanged;
var
  I: Integer;
begin
  if FClient = nil then Exit;
  FBpSignature := BreakpointSignature;
  try
    ClearRequests;
    WatchBreakpointFiles;
    for I := 0 to FClasses.Count - 1 do SetBreakpointsIn(FClasses[I]);
    SetDataBreakpoints;
  except
    on E: EJdwp do Log(lkProcess, E.Message);
  end;
  BreakpointsShown;
end;

{ the events that arrived; the program goes on after classes were prepared, unless one of them stopped it }
procedure TDroidDebugSession.Poll(Sender: TObject);
var
  Events: TJdwpEvents;
  I: Integer;
  Chunk, Line: string;
  Reason: TDbgStopReason;
  Thread: TJdwpId;
  Msg: string;
  Prepared, Stop: Boolean;
begin
  if FLogPipe <> 0 then
  begin
    Chunk := ReadPipeChunk(FLogPipe);
    if Chunk <> '' then
    begin
      FLogPending := FLogPending + Chunk;
      while TakeLine(FLogPending, Line) do
      begin
        { "I/D7      ( 1234): text": the text }
        if Pos('): ', Line) > 0 then Line := Copy(Line, Pos('): ', Line) + 3, MaxInt);
        Log(lkDebugString, Line);
      end;
    end;
  end;
  if FClient = nil then Exit;
  if BreakpointSignature <> FBpSignature then BreakpointsChanged;
  { the breakpoints the classes prepared since set }
  BreakpointsShown;
  try
    if not FClient.PollEvents(Events) then
    begin
      Log(lkProcess, Format('Process %s ended', [FTitle]));
      Ended(0);
      Exit;
    end;
    Prepared := False;
    Stop := False;
    Reason := srNone;
    Thread := 0;
    Msg := '';
    for I := 0 to High(Events) do
      case Events[I].Kind of
        jeClassPrepare:
          begin
            if FMainThread = 0 then
              if FClient.ThreadName(Events[I].Thread) = 'main' then FMainThread := Events[I].Thread;
            AddClass(Events[I].RefType, Events[I].Signature);
            Prepared := True;
          end;
        jeBreakpoint, jeSingleStep, jeException, jeFieldModification:
          if not Stop then
          begin
            Stop := True;
            Thread := Events[I].Thread;
            if Events[I].Kind = jeSingleStep then Reason := srStep
            else if (Events[I].Kind = jeException) and not FIgnoreExceptions then
            begin
              Reason := srException;
              Msg := ExceptionText(Events[I].Exception);
            end
            else if Events[I].Kind = jeException then
            begin
              { a breakpoint's 'Ignore subsequent exceptions': the program goes on }
              Stop := False;
              Prepared := True;
            end
            else if (FRunToId <> 0) and (Events[I].RequestId = FRunToId) then Reason := srRunToLine
            else if (Events[I].Kind = jeFieldModification) and BreakpointStops(Events[I].RequestId, Events[I].Thread) then
            begin
              { the field about to be written, at the line that writes it }
              Reason := srBreakpoint;
              Msg := 'Data breakpoint: ' + RequestOwner(Events[I].RequestId).Watch;
            end
            else if Events[I].Kind = jeFieldModification then
            begin
              Stop := False;
              Prepared := True;
            end
            else if BreakpointStops(Events[I].RequestId, Events[I].Thread) then Reason := srBreakpoint
            else
            begin
              { a breakpoint that does not stop: the program goes on }
              Stop := False;
              Prepared := True;
            end;
          end;
        jeVmDeath:
          begin
            Log(lkProcess, Format('Process %s ended', [FTitle]));
            Ended(0);
            Exit;
          end;
      end;
    if Stop then Stopped(Reason, Thread, Msg)
    else if Prepared then FClient.Resume;
  except
    on E: EJdwp do
    begin
      Log(lkProcess, E.Message);
      if FClient.Closed then Ended(1);
    end;
  end;
end;

procedure TDroidDebugSession.Stopped(Reason: TDbgStopReason; Thread: TJdwpId; const Msg: string);
var
  I: Integer;
  F: TDbgFrame;
begin
  if FStepId <> 0 then FClient.ClearEvent(jeSingleStep, FStepId);
  FStepId := 0;
  if FRunToId <> 0 then FClient.ClearEvent(jeBreakpoint, FRunToId);
  FRunToId := 0;
  TakeThread(Thread);
  Inc(FStands);
  { an exception is shown where the program raised it: the first frame of its own sources outside System }
  if Reason = srException then
    for I := 0 to High(FFrames) do
    begin
      F := MakeFrame(I);
      if (F.Line > 0) and not SameText(ExtractFileName(F.FileName), 'System.pas') then
      begin
        FCurrent := I;
        Break;
      end;
    end;
  FState := dsPaused;
  if Assigned(FOnStop) then
    if Length(FFrames) > 0 then FOnStop(Self, Reason, MakeFrame(FCurrent), Msg)
    else FOnStop(Self, Reason, MakeFrame(-1), Msg);
end;

function TDroidDebugSession.MakeFrame(I: Integer): TDbgFrame;
begin
  if (I < 0) or (I > High(FFrames)) then FillChar(Result, SizeOf(Result), 0)
  else Result := FrameOf(FFrames[I]);
end;

function TDroidDebugSession.FrameOf(const F: TJdwpFrame): TDbgFrame;
var
  C: TDroidClass;
  M: Integer;
  N, U: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  C := ClassOf(F.Loc.Cls);
  M := MethodIndex(C, F.Loc.Method);
  Result.Address := Cardinal(F.Loc.Index);
  Result.ModuleName := DescPackage(C.Signature);
  if M >= 0 then N := C.Methods[M].Name else N := '?';
  { Unit1.TForm1.Button1Click; a unit's own routine Unit1.Name }
  U := ChangeFileExt(C.SourceFile, '');
  if U = '' then Result.ProcName := StringReplace(Copy(C.Signature, 2, Length(C.Signature) - 2), '/', '.',
    [rfReplaceAll]) + '.' + N
  else if SameText(DescSimpleName(C.Signature), U) then Result.ProcName := U + '.' + N
  else Result.ProcName := U + '.' + DescSimpleName(C.Signature) + '.' + N;
  Result.FileName := C.FileName;
  if Result.FileName = '' then Result.FileName := C.SourceFile;
  if C.SourceFile <> '' then Result.Line := LineAt(C, M, F.Loc.Index);
end;

procedure TDroidDebugSession.TakeThread(Thread: TJdwpId);
begin
  FThread := Thread;
  FFrames := FClient.Frames(Thread);
  FCurrent := 0;
end;

function TDroidDebugSession.IdOf(Thread: TJdwpId): Cardinal;
var
  I: Integer;
begin
  for I := 0 to High(FThreadIds) do
    if FThreadIds[I] = Thread then
    begin
      Result := I + 1;
      Exit;
    end;
  SetLength(FThreadIds, Length(FThreadIds) + 1);
  FThreadIds[High(FThreadIds)] := Thread;
  Result := Length(FThreadIds);
end;

function TDroidDebugSession.ThreadOf(Id: Cardinal): TJdwpId;
begin
  if (Id >= 1) and (Integer(Id) <= Length(FThreadIds)) then Result := FThreadIds[Id - 1] else Result := 0;
end;

function TDroidDebugSession.SessionState: TDbgState;
begin
  Result := FState;
end;

function TDroidDebugSession.FrameIndex: Integer;
begin
  Result := FCurrent;
end;

procedure TDroidDebugSession.SelectFrame(I: Integer);
begin
  if (I >= 0) and (I <= High(FFrames)) then FCurrent := I;
end;

function TDroidDebugSession.GetCallStack(out Frames: TDbgFrameArray): Boolean;
var
  I: Integer;
begin
  Result := FState = dsPaused;
  Frames := nil;
  if not Result then Exit;
  try
    SetLength(Frames, Length(FFrames));
    for I := 0 to High(FFrames) do Frames[I] := MakeFrame(I);
  except
    on EJdwp do Result := False;
  end;
end;

{ the variables live at the frame shown's place, Self first in a method of an object }
function TDroidDebugSession.FrameLocals(out L: TDroidLocals): Boolean;
var
  C: TDroidClass;
  M, I, K: Integer;
  Vars: TJdwpVariables;
  Slots: array of Integer;
  Tags: string;
  Live: array of Integer;
  Values: TJdwpValues;
  Index: Int64;
begin
  L := nil;
  Result := (FState = dsPaused) and (FCurrent >= 0) and (FCurrent <= High(FFrames));
  if not Result then Exit;
  C := ClassOf(FFrames[FCurrent].Loc.Cls);
  M := MethodIndex(C, FFrames[FCurrent].Loc.Method);
  if M < 0 then Exit;
  if C.Methods[M].Modifiers and 8 = 0 then
  begin
    SetLength(L, 1);
    L[0].Name := 'Self';
    L[0].Value := FClient.ThisObject(FThread, FFrames[FCurrent].Id);
    L[0].Signature := C.Signature;
    L[0].Slot := -1;
  end;
  Vars := VarsOf(C, M);
  Index := FFrames[FCurrent].Loc.Index;
  Tags := '';
  for I := 0 to High(Vars) do
    if (Vars[I].Index <= Index) and (Index < Vars[I].Index + Vars[I].Length) and (Vars[I].Name <> 'this') and
      (Copy(Vars[I].Name, 1, 1) <> '$') then
    begin
      K := Length(Live);
      SetLength(Live, K + 1);
      Live[K] := I;
      SetLength(Slots, K + 1);
      Slots[K] := Vars[I].Slot;
      Tags := Tags + JdwpTagOf(Vars[I].Signature);
    end;
  if Length(Live) = 0 then Exit;
  Values := FClient.FrameValues(FThread, FFrames[FCurrent].Id, Slots, Tags);
  K := Length(L);
  SetLength(L, K + Length(Live));
  for I := 0 to High(Live) do
  begin
    L[K + I].Name := Vars[Live[I]].Name;
    L[K + I].Signature := Vars[Live[I]].Signature;
    L[K + I].Slot := Vars[Live[I]].Slot;
    L[K + I].Box := 0;
    if I <= High(Values) then L[K + I].Value := Values[I];
    { Name$box: the variable is the box's one element }
    if (Copy(L[K + I].Name, Length(L[K + I].Name) - 3, 4) = '$box') and (L[K + I].Value.Obj <> 0) then
    begin
      SetLength(L[K + I].Name, Length(L[K + I].Name) - 4);
      L[K + I].Signature := Copy(L[K + I].Signature, 2, MaxInt);
      L[K + I].Slot := -1;
      L[K + I].Box := L[K + I].Value.Obj;
      L[K + I].Value := FClient.ArrayValues(L[K + I].Box, 0, 1)[0];
    end;
  end;
end;

function TDroidDebugSession.GetLocals(out Vars: TDbgVarArray): Boolean;
var
  L: TDroidLocals;
  I: Integer;
begin
  Vars := nil;
  try
    Result := FrameLocals(L);
    SetLength(Vars, Length(L));
    for I := 0 to High(L) do Vars[I] := MakeVar(L[I].Name, L[I].Name, L[I].Signature, L[I].Value);
  except
    on EJdwp do Result := False;
  end;
end;

{ "raised exception class EConvertError with message '...'", as Delphi's debugger says it }
function TDroidDebugSession.ExceptionText(const E: TJdwpValue): string;
var
  Cls, Text, Sig: string;
  V: TJdwpValue;
begin
  Result := '';
  try
    Cls := DescSimpleName(FClient.ObjectSignature(E.Obj));
    Text := '';
    { Pascal's object inside System's TPascalThrow, else the Java exception and its detailMessage }
    if FieldValue(E.Obj, 'Obj', V, Sig) and (V.Obj <> 0) then
    begin
      Cls := DescSimpleName(FClient.ObjectSignature(V.Obj));
      if FieldValue(V.Obj, 'FMessage', V, Sig) and (V.Obj <> 0) then Text := FClient.StringValue(V.Obj);
    end
    else if FieldValue(E.Obj, 'detailMessage', V, Sig) and (V.Obj <> 0) then
      Text := FClient.StringValue(V.Obj);
    Result := Format('Project %s raised exception class %s with message ''%s''.', [FTitle, Cls, Text]);
  except
    on EJdwp do Result := Format('Project %s raised an exception.', [FTitle]);
  end;
end;

{ the field Name of the object Obj (of its class or a superclass; case does not matter) }
function TDroidDebugSession.FieldValue(Obj: TJdwpId; const Name: string; out V: TJdwpValue;
  out Sig: string): Boolean;
var
  C: TDroidClass;
  Id: TJdwpId;
  I: Integer;
  Values: TJdwpValues;
begin
  Result := False;
  Id := FClient.ObjectType(Obj);
  while Id <> 0 do
  begin
    C := ClassOf(Id);
    I := FindField(C, Name, False);
    if I >= 0 then
      begin
        Values := FClient.ObjectValues(Obj, [C.Fields[I].Id]);
        if Length(Values) = 0 then Exit;
        V := Values[0];
        Sig := C.Fields[I].Signature;
        FPlace.Kind := dpField;
        FPlace.Obj := Obj;
        FPlace.Cls := C.Id;
        FPlace.Field := C.Fields[I].Id;
        Result := True;
        Exit;
      end;
    Id := SuperOf(C);
  end;
end;

procedure TDroidDebugSession.ReadFields(C: TDroidClass);
begin
  if C.FieldsRead then Exit;
  C.FieldsRead := True;
  C.Fields := FClient.Fields(C.Id);
end;

function TDroidDebugSession.FindField(C: TDroidClass; const Name: string; Static: Boolean): Integer;
begin
  ReadFields(C);
  for Result := 0 to High(C.Fields) do
    if SameText(C.Fields[Result].Name, Name) and ((C.Fields[Result].Modifiers and 8 <> 0) = Static) then Exit;
  Result := -1;
end;

function TDroidDebugSession.SuperOf(C: TDroidClass): TJdwpId;
begin
  if not C.SuperRead then
  begin
    C.SuperRead := True;
    C.Super := FClient.Superclass(C.Id);
  end;
  Result := C.Super;
end;

{ the class of the unit whose source declares Frame's class: named as its file (Lunit1/Unit1;), or - a program, whose class
  is named as its program line (Threads of threads.dpr) - a loaded class of the package by that name in another case;
  0: none }
function TDroidDebugSession.UnitClassOf(Frame: TDroidClass): TJdwpId;
var
  Pkg, Name: string;
  I: Integer;
  C: TDroidClass;
begin
  Pkg := DescPackage(Frame.Signature);
  Name := ChangeFileExt(Frame.SourceFile, '');
  Result := FClient.ClassBySignature(ClassDesc(Pkg, Name));
  if Result <> 0 then Exit;
  for I := 0 to FClasses.Count - 1 do
  begin
    C := TDroidClass(FClasses[I]);
    if (DescPackage(C.Signature) = Pkg) and SameText(DescSimpleName(C.Signature), Name) then
    begin
      Result := C.Id;
      Exit;
    end;
  end;
end;
{ a global variable of the frame's unit: a static field of the unit's class (Lunit1/Unit1;), or of the frame's class }
function TDroidDebugSession.GlobalValue(const Name: string; out V: TJdwpValue; out Sig: string): Boolean;
var
  Frame: TDroidClass;
  Ids: array[0..1] of TJdwpId;
  K, I: Integer;
  C: TDroidClass;
  Values: TJdwpValues;
  Box: TJdwpId;
  BoxSig: string;
begin
  Result := False;
  if (FCurrent < 0) or (FCurrent > High(FFrames)) then Exit;
  Frame := ClassOf(FFrames[FCurrent].Loc.Cls);
  Ids[0] := Frame.Id;
  Ids[1] := 0;
  if Frame.SourceFile <> '' then Ids[1] := UnitClassOf(Frame);
  for K := 0 to 1 do
  begin
    if Ids[K] = 0 then Continue;
    C := ClassOf(Ids[K]);
    I := FindField(C, Name, True);
    if I >= 0 then
      begin
        Values := FClient.StaticValues(C.Id, [C.Fields[I].Id]);
        if Length(Values) = 0 then Exit;
        V := Values[0];
        Sig := C.Fields[I].Signature;
        FPlace.Kind := dpStatic;
        FPlace.Cls := C.Id;
        FPlace.Field := C.Fields[I].Id;
        { a variable whose address is taken: its box, the value in it }
        if (FindField(C, '$box$' + C.Fields[I].Name, True) >= 0) and (V.Obj <> 0) then
        begin
          Box := V.Obj;
          BoxSig := Sig;
          Result := BoxValue(Box, BoxSig, V, Sig);
        end
        else
          Result := True;
        Exit;
      end;
    if ThreadVarValue(C, Name, V, Sig) then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

{ the value in Box, a variable's box (an array of one) of signature BoxSig; the place Modify changes its element }
function TDroidDebugSession.BoxValue(Box: TJdwpId; const BoxSig: string; out V: TJdwpValue; out Sig: string): Boolean;
var
  Values: TJdwpValues;
begin
  Values := FClient.ArrayValues(Box, 0, 1);
  Result := Length(Values) > 0;
  if not Result then Exit;
  V := Values[0];
  Sig := Copy(BoxSig, 2, MaxInt);
  FPlace.Kind := dpElement;
  FPlace.Obj := Box;
  FPlace.Index := 0;
end;

{ a threadvar of class C - a unit's -, the stopped thread's: its unit's ThreadLocal ($tv) is the key of an entry of the
  thread's table of thread locals (Thread.threadLocals, a ThreadLocalMap), whose value is the array of the thread's
  boxes; the box at the threadvar's slot - the field $tv$<name>$<slot> the compiler declares, its type the box's - holds
  the value. False: no such threadvar, or the thread has not used its unit's threadvars yet }
function TDroidDebugSession.ThreadVarValue(C: TDroidClass; const Name: string; out V: TJdwpValue;
  out Sig: string): Boolean;
var
  Tv: TJdwpId;
  I, Slot, K: Integer;
  Prefix, BoxSig, S: string;
  Values, Entries: TJdwpValues;
  X: TJdwpValue;
begin
  Result := False;
  ReadFields(C);
  Prefix := LowerCase('$tv$' + Name + '$');
  Slot := -1;
  for I := 0 to High(C.Fields) do
    if Copy(LowerCase(C.Fields[I].Name), 1, Length(Prefix)) = Prefix then
    begin
      Slot := StrToIntDef(Copy(C.Fields[I].Name, Length(Prefix) + 1, MaxInt), -1);
      BoxSig := C.Fields[I].Signature;
    end;
  I := FindField(C, '$tv', True);
  if (Slot < 0) or (I < 0) then Exit;
  Values := FClient.StaticValues(C.Id, [C.Fields[I].Id]);
  if (Length(Values) = 0) or (Values[0].Obj = 0) then Exit;
  Tv := Values[0].Obj;
  if not FieldValue(FThread, 'threadLocals', X, S) or (X.Obj = 0) then Exit;
  if not FieldValue(X.Obj, 'table', X, S) or (X.Obj = 0) then Exit;
  Entries := FClient.ArrayValues(X.Obj, 0, FClient.ArrayLength(X.Obj));
  for K := 0 to High(Entries) do
  begin
    if Entries[K].Obj = 0 then Continue;
    if not FieldValue(Entries[K].Obj, 'referent', X, S) or (X.Obj <> Tv) then Continue;
    if not FieldValue(Entries[K].Obj, 'value', X, S) or (X.Obj = 0) then Exit;
    Values := FClient.ArrayValues(X.Obj, Slot, 1);
    if (Length(Values) = 0) or (Values[0].Obj = 0) then Exit;
    Result := BoxValue(Values[0].Obj, BoxSig, V, Sig);
    Exit;
  end;
end;

{ Expr's value at the frame shown: a variable, a field of Self or a global of the unit, then .Field and [Index] after it }
function TDroidDebugSession.Resolve(const Expr: string; out V: TJdwpValue; out Sig: string): Boolean;
var
  L: TDroidLocals;
  P, Q, I, N: Integer;
  Name: string;
  Values: TJdwpValues;
  Obj: TJdwpId;
  Vf: TDroidVarFields;
begin
  Result := False;
  P := 1;
  while (P <= Length(Expr)) and (Expr[P] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(P);
  Name := Copy(Expr, 1, P - 1);
  if (Name = '') or not FrameLocals(L) then Exit;
  I := 0;
  while (I <= High(L)) and not SameText(L[I].Name, Name) do Inc(I);
  FPlace.Kind := dpNone;
  if I <= High(L) then
  begin
    V := L[I].Value;
    Sig := L[I].Signature;
    if L[I].Slot >= 0 then
    begin
      FPlace.Kind := dpSlot;
      FPlace.Slot := L[I].Slot;
    end
    else if L[I].Box <> 0 then
    begin
      FPlace.Kind := dpElement;
      FPlace.Obj := L[I].Box;
      FPlace.Index := 0;
    end;
  end
  { a field of Self, named without it in a method }
  else if ((Length(L) = 0) or (L[0].Name <> 'Self') or (L[0].Value.Obj = 0) or
    not FieldValue(L[0].Value.Obj, Name, V, Sig)) and not GlobalValue(Name, V, Sig) then
    Exit;
  while P <= Length(Expr) do
    case Expr[P] of
      '.':
        begin
          Q := P + 1;
          while (Q <= Length(Expr)) and (Expr[Q] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) do Inc(Q);
          if not JdwpIsObject(V.Tag) or (V.Obj = 0) then Exit;
          Obj := V.Obj;
          Name := Copy(Expr, P + 1, Q - P - 1);
          if not FieldValue(Obj, Name, V, Sig) then
          begin
            { a field of a record's variant part, in its bytes }
            Vf := VariantFields(Obj, ClassOf(FClient.ObjectType(Obj)));
            N := 0;
            while (N <= High(Vf)) and not SameText(Vf[N].Name, Name) do Inc(N);
            if (N > High(Vf)) or (Vf[N].Value.Tag = 'V') then Exit;
            V := Vf[N].Value;
            Sig := Vf[N].Sig;
            FPlace.Kind := dpNone;
          end;
          P := Q;
        end;
      '[':
        begin
          Q := P + 1;
          while (Q <= Length(Expr)) and (Expr[Q] <> ']') do Inc(Q);
          N := StrToIntDef(Trim(Copy(Expr, P + 1, Q - P - 1)), -1);
          if (V.Tag <> '[') or (V.Obj = 0) or (N < 0) or (N >= FClient.ArrayLength(V.Obj)) then Exit;
          if (Sig = '') or (Sig[1] <> '[') then Sig := FClient.ObjectSignature(V.Obj);
          Values := FClient.ArrayValues(V.Obj, N, 1);
          if Length(Values) = 0 then Exit;
          FPlace.Kind := dpElement;
          FPlace.Obj := V.Obj;
          FPlace.Index := N;
          V := Values[0];
          Sig := Copy(Sig, 2, MaxInt);
          P := Q + 1;
        end;
      ' ': Inc(P);
    else
      Exit;
    end;
  Result := True;
end;

function TDroidDebugSession.PointerText(Obj: TJdwpId): string;
var
  C: TDroidClass;
  I: Integer;
  Vals: TJdwpValues;
  Arr: TJdwpId;
  Idx: Int64;
begin
  Result := '(pointer)';
  C := ClassOf(FClient.ObjectType(Obj));
  ReadFields(C);
  Arr := 0;
  Idx := -1;
  for I := 0 to High(C.Fields) do
    if (C.Fields[I].Name = 'A') or (C.Fields[I].Name = 'I') then
    begin
      Vals := FClient.ObjectValues(Obj, [C.Fields[I].Id]);
      if Length(Vals) = 0 then Continue;
      if C.Fields[I].Name = 'A' then Arr := Vals[0].Obj else Idx := Vals[0].Int;
    end;
  if (Arr = 0) or (Idx < 0) then Exit;
  if Idx >= FClient.ArrayLength(Arr) then
  begin
    Result := '(past the end)';
    Exit;
  end;
  Vals := FClient.ArrayValues(Arr, Idx, 1);
  if Length(Vals) > 0 then
    Result := '-> ' + MakeVar('', '', Copy(FClient.ObjectSignature(Arr), 2, MaxInt), Vals[0]).Value;
end;

function TDroidDebugSession.VariantFields(Obj: TJdwpId; C: TDroidClass): TDroidVarFields;
const
  Ints: array[Boolean, 1..8] of string = (('ShortInt', 'SmallInt', '', 'Integer', '', '', '', 'Int64'),
    ('Byte', 'Word', '', 'Cardinal', '', '', '', 'Int64'));
var
  I, J, K, P, Off, Size: Integer;
  Rest, Kind: string;
  Arr: TJdwpValue;
  Sig: string;
  Bytes: TJdwpValues;
  Bits: Int64;
  F: TDroidVarField;
  Sg: Single;
  SgBits: Integer absolute Sg;
  Db: Double;
  DbBits: Int64 absolute Db;
  Place: TDroidPlace;
begin
  Result := nil;
  Bytes := nil;
  Place := FPlace;
  ReadFields(C);
  for I := 0 to High(C.Fields) do
  begin
    if Copy(C.Fields[I].Name, 1, 4) <> '$vf$' then Continue;
    { Name$Offset$Kind }
    Rest := Copy(C.Fields[I].Name, 5, MaxInt);
    P := Pos('$', Rest);
    F.Name := Copy(Rest, 1, P - 1);
    Rest := Copy(Rest, P + 1, MaxInt);
    P := Pos('$', Rest);
    Off := StrToIntDef(Copy(Rest, 1, P - 1), -1);
    Kind := Copy(Rest, P + 1, MaxInt);
    if (F.Name = '') or (Off < 0) or (Kind = '') then Continue;
    Size := StrToIntDef(Copy(Kind, 2, MaxInt), 0);
    if Kind[1] = 'D' then Size := 8;
    if Bytes = nil then
    begin
      if not FieldValue(Obj, '$v', Arr, Sig) or (Arr.Obj = 0) then Break;
      Bytes := FClient.ArrayValues(Arr.Obj, 0, FClient.ArrayLength(Arr.Obj));
    end;
    if (Size <= 0) or (Off + Size > Length(Bytes)) then Continue;
    { little-endian, as Delphi 7 lays them out }
    Bits := 0;
    if Size <= 8 then
      for J := Size - 1 downto 0 do Bits := Bits shl 8 or (Bytes[Off + J].Int and $FF);
    FillChar(F.Value, SizeOf(F.Value), 0);
    F.Text := '';
    case Kind[1] of
      'S', 'U':
        begin
          if (Kind[1] = 'S') and (Size < 8) and (Bits and (Int64(1) shl (8 * Size - 1)) <> 0) then
            Bits := Bits - Int64(1) shl (8 * Size);
          F.Value.Tag := 'J';
          F.Value.Int := Bits;
          F.Sig := 'J';
          if Size in [1, 2, 4, 8] then F.TypeName := Ints[Kind[1] = 'U', Size] else F.TypeName := 'Integer';
        end;
      'E':
        begin
          F.Value.Tag := 'I';
          F.Value.Int := Bits;
          F.Sig := 'I';
          F.TypeName := '(ordinal)';
        end;
      'Z':
        begin
          F.Value.Tag := 'Z';
          F.Value.Int := Ord(Bits <> 0);
          F.Sig := 'Z';
          F.TypeName := 'Boolean';
        end;
      'C':
        begin
          F.Value.Tag := 'C';
          F.Value.Int := Bits;
          F.Sig := 'C';
          F.TypeName := 'Char';
        end;
      'F':
        begin
          SgBits := Integer(Bits);
          F.Value.Tag := 'F';
          F.Value.Float := Sg;
          F.Sig := 'F';
          F.TypeName := 'Single';
        end;
      'D':
        begin
          DbBits := Bits;
          F.Value.Tag := 'D';
          F.Value.Float := Db;
          F.Sig := 'D';
          F.TypeName := 'Double';
        end;
    else
      { a set, an array, a record: its bytes }
      F.Value.Tag := 'V';
      F.Sig := '';
      F.TypeName := Format('(%d bytes)', [Size]);
      F.Text := '(';
      for J := Off to Off + Size - 1 do
      begin
        if J > Off then F.Text := F.Text + ' ';
        F.Text := F.Text + '$' + IntToHex(Bytes[J].Int and $FF, 2);
      end;
      F.Text := F.Text + ')';
    end;
    K := Length(Result);
    SetLength(Result, K + 1);
    Result[K] := F;
  end;
  { a value read from the bytes is no place Modify can change }
  FPlace := Place;
end;

function TDroidDebugSession.MakeVar(const Name, Expr, Sig: string; const V: TJdwpValue): TDbgVar;
var
  S, T: string;
  N: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Name := Name;
  Result.Expr := Expr;
  T := Sig;
  case V.Tag of
    'Z': if V.Int <> 0 then S := 'True' else S := 'False';
    'C': if (V.Int >= 32) and (V.Int < 127) then S := QuotedStr(Chr(V.Int)) else S := '#' + IntToStr(V.Int);
    'B', 'S', 'I', 'J': S := IntToStr(V.Int);
    'F', 'D': S := FloatToStr(V.Float);
    's':
      begin
        if V.Obj = 0 then S := '''''' else S := QuotedStr(FClient.StringValue(V.Obj));
        T := 'Ljava/lang/String;';
      end;
  else
    if not JdwpIsObject(V.Tag) then S := ''
    else if V.Obj = 0 then S := 'nil'
    else
    begin
      if (T = '') or (T = 'Ljava/lang/Object;') then T := FClient.ObjectSignature(V.Obj);
      if V.Tag = '[' then
      begin
        N := FClient.ArrayLength(V.Obj);
        if N = 0 then S := '()' else S := Format('array[0..%d]', [N - 1]);
        Result.Expandable := N > 0;
      end
      else if T = 'Lsystem/TPtr;' then
        S := PointerText(V.Obj)
      else
      begin
        if IsOwnClass(T) then
        begin
          S := '(' + DescSimpleName(T) + ')';
          Result.Expandable := True;
        end
        else S := '(' + DescSimpleName(T) + ')';
      end;
    end;
  end;
  Result.Value := S;
  Result.TypeName := PascalType(T);
end;

{ the environment SdDroidCppExpr reads a C++ expression through: names/members/elements resolved to the frame's JDWP
  values and places, so Evaluate/Modify work on C++ like on Pascal - and an lvalue's place is what Modify writes. It
  reuses the session's own frame/field/global readers and places. }
type
  TDroidCppEvalEnv = class(TSdCppEvalEnv)
  private
    FS: TDroidDebugSession;
  public
    constructor Create(S: TDroidDebugSession);
    function Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean; override;
    function Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function MakeString(const S: string): TJdwpValue; override;
    function StringEquals(const A, B: TJdwpValue): Boolean; override;
  end;

constructor TDroidCppEvalEnv.Create(S: TDroidDebugSession);
begin
  inherited Create;
  FS := S;
end;

function TDroidCppEvalEnv.Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean;
var
  L: TDroidLocals;
  I: Integer;
begin
  Result := False;
  FillChar(V, SizeOf(V), 0);
  Sig := '';
  FillChar(Place, SizeOf(Place), 0);
  Place.Kind := cpNone;
  if not FS.FrameLocals(L) then Exit;
  { a local (its name read from the DEX's variable table), or 'this' - the frame's Self }
  for I := 0 to High(L) do
  begin
    if N = 'this' then
    begin
      if L[I].Name <> 'Self' then Continue;
    end
    else if (L[I].Name = 'Self') or (L[I].Name <> N) then
      Continue;
    V := L[I].Value;
    Sig := L[I].Signature;
    if L[I].Slot >= 0 then begin Place.Kind := cpSlot; Place.Slot := L[I].Slot; end
    else if L[I].Box <> 0 then begin Place.Kind := cpElement; Place.Obj := L[I].Box; Place.Index := 0; end;
    Result := True;
    Exit;
  end;
  { a member of this, named without it in a method }
  for I := 0 to High(L) do
    if L[I].Name = 'Self' then
    begin
      if (L[I].Value.Obj <> 0) and FS.FieldValue(L[I].Value.Obj, N, V, Sig) then
      begin
        Place.Kind := cpField;
        Place.Obj := FS.FPlace.Obj;
        Place.Field := FS.FPlace.Field;
        Result := True;
      end;
      Exit;
    end;
  { a global of the frame's unit }
  if FS.GlobalValue(N, V, Sig) then
  begin
    Place.Kind := cpStatic;
    Place.Cls := FS.FPlace.Cls;
    Place.Field := FS.FPlace.Field;
    Result := True;
  end;
end;

function TDroidCppEvalEnv.Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace): Boolean;
begin
  Result := False;
  FillChar(V, SizeOf(V), 0);
  Sig := '';
  FillChar(Place, SizeOf(Place), 0);
  Place.Kind := cpNone;
  { a class pointer/reference IS the object reference, so a.b and a->b are the same read }
  if not JdwpIsObject(Recv.Tag) or (Recv.Obj = 0) then Exit;
  if FS.FieldValue(Recv.Obj, N, V, Sig) then
  begin
    Place.Kind := cpField;
    Place.Obj := FS.FPlace.Obj;
    Place.Field := FS.FPlace.Field;
    Result := True;
  end;
end;

function TDroidCppEvalEnv.Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue;
  out Sig: string; out Place: TSdCppPlace): Boolean;
var
  S: string;
  Values: TJdwpValues;
begin
  Result := False;
  FillChar(V, SizeOf(V), 0);
  Sig := '';
  FillChar(Place, SizeOf(Place), 0);
  Place.Kind := cpNone;
  if (Arr.Tag <> '[') or (Arr.Obj = 0) or (Idx < 0) or (Idx >= FS.FClient.ArrayLength(Arr.Obj)) then Exit;
  S := ArrSig;
  if (S = '') or (S[1] <> '[') then S := FS.FClient.ObjectSignature(Arr.Obj);
  Values := FS.FClient.ArrayValues(Arr.Obj, Idx, 1);
  if Length(Values) = 0 then Exit;
  V := Values[0];
  Sig := Copy(S, 2, MaxInt);
  Place.Kind := cpElement;
  Place.Obj := Arr.Obj;
  Place.Index := Idx;
  Result := True;
end;

function TDroidCppEvalEnv.MakeString(const S: string): TJdwpValue;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Tag := 's';
  Result.Obj := FS.FClient.CreateString(S);
end;

function TDroidCppEvalEnv.StringEquals(const A, B: TJdwpValue): Boolean;
var
  SA, SB: string;
begin
  if (A.Tag = 's') and (A.Obj <> 0) then SA := FS.FClient.StringValue(A.Obj) else SA := '';
  if (B.Tag = 's') and (B.Obj <> 0) then SB := FS.FClient.StringValue(B.Obj) else SB := '';
  Result := SA = SB;
end;

function TDroidDebugSession.Evaluate(const Expr: string; out V: TDbgVar; out Err: string; Calls,
  Visualize: Boolean): Boolean;
var
  Value: TJdwpValue;
  Sig: string;
  Env: TDroidCppEvalEnv;
  Asg: Boolean;
  CErr: string;
begin
  Err := '';
  FillChar(V, SizeOf(V), 0);
  try
    if FCppProgram then
    begin
      Env := TDroidCppEvalEnv.Create(Self);
      try
        Result := SdCppEval(Env, Trim(Expr), Value, Sig, FCppPlace, Asg, CErr);
      finally
        Env.Free;
      end;
      if Result then V := MakeVar(Trim(Expr), Trim(Expr), Sig, Value) else Err := CErr;
    end
    else
    begin
      Result := Resolve(Trim(Expr), Value, Sig);
      if Result then V := MakeVar(Trim(Expr), Trim(Expr), Sig, Value)
      else Err := 'An Android program''s variables, their fields and elements can be evaluated, not expressions';
    end;
  except
    on E: EJdwp do
    begin
      Result := False;
      Err := E.Message;
    end;
  end;
end;

function TDroidDebugSession.GetChildren(const Expr: string; out Vars: TDbgVarArray; Calls,
  Visualize: Boolean): Boolean;
var
  V: TJdwpValue;
  Sig: string;
  Values: TJdwpValues;
  C: TDroidClass;
  Id: TJdwpId;
  I, K, N: Integer;
  Vf: TDroidVarFields;
begin
  Vars := nil;
  Result := False;
  try
    if not Resolve(Trim(Expr), V, Sig) or not JdwpIsObject(V.Tag) or (V.Obj = 0) then Exit;
    if V.Tag = '[' then
    begin
      if (Sig = '') or (Sig[1] <> '[') then Sig := FClient.ObjectSignature(V.Obj);
      N := FClient.ArrayLength(V.Obj);
      if N > ChildLimit then N := ChildLimit;
      Values := FClient.ArrayValues(V.Obj, 0, N);
      SetLength(Vars, Length(Values));
      for I := 0 to High(Values) do
        Vars[I] := MakeVar(Format('[%d]', [I]), Format('%s[%d]', [Trim(Expr), I]), Copy(Sig, 2, MaxInt), Values[I]);
    end
    else
    begin
      { the fields of the object's class and of its classes above, the program's own }
      Id := FClient.ObjectType(V.Obj);
      while Id <> 0 do
      begin
        C := ClassOf(Id);
        if not IsOwnClass(C.Signature) then Break;
        ReadFields(C);
        for I := 0 to High(C.Fields) do
          if (C.Fields[I].Modifiers and 8 = 0) and (Copy(C.Fields[I].Name, 1, 1) <> '$') then
          begin
            Values := FClient.ObjectValues(V.Obj, [C.Fields[I].Id]);
            if Length(Values) = 0 then Continue;
            K := Length(Vars);
            SetLength(Vars, K + 1);
            Vars[K] := MakeVar(C.Fields[I].Name, Trim(Expr) + '.' + C.Fields[I].Name, C.Fields[I].Signature, Values[0]);
          end;
        { the variant part's fields, from its bytes }
        Vf := VariantFields(V.Obj, C);
        for I := 0 to High(Vf) do
        begin
          K := Length(Vars);
          SetLength(Vars, K + 1);
          Vars[K] := MakeVar(Vf[I].Name, Trim(Expr) + '.' + Vf[I].Name, Vf[I].Sig, Vf[I].Value);
          if Vf[I].Text <> '' then Vars[K].Value := Vf[I].Text;
          Vars[K].TypeName := Vf[I].TypeName;
        end;
        Id := SuperOf(C);
      end;
    end;
    Result := True;
  except
    on EJdwp do Result := False;
  end;
end;

{ Text as a value of the signature Sig: numbers, True / False, a character ('c' or #n), a quoted string, nil }
function TDroidDebugSession.ParseValue(const Text, Sig: string; out V: TJdwpValue; out Err: string): Boolean;
var
  S: string;
  Tag: Char;
begin
  Result := False;
  Err := '';
  FillChar(V, SizeOf(V), 0);
  S := Trim(Text);
  Tag := JdwpTagOf(Sig);
  if Sig = 'Ljava/lang/String;' then Tag := 's';
  V.Tag := Tag;
  try
    case Tag of
      'Z':
        if SameText(S, 'True') then V.Int := 1
        else if SameText(S, 'False') then V.Int := 0
        else raise EConvertError.Create('True or False expected');
      'C':
        if (Length(S) = 3) and (S[1] = '''') and (S[3] = '''') then V.Int := Ord(S[2])
        else if (S <> '') and (S[1] = '#') then V.Int := StrToInt(Copy(S, 2, MaxInt))
        else if Length(S) = 1 then V.Int := Ord(S[1])
        else raise EConvertError.Create('A character expected');
      'B', 'S', 'I', 'J': V.Int := StrToInt64(S);
      'F', 'D': V.Float := StrToFloat(S);
      's':
        begin
          V.Obj := FClient.CreateString(AnsiDequotedStr(S, ''''));
        end;
    else
      if SameText(S, 'nil') then V.Obj := 0
      else raise EConvertError.Create('Only nil can be given to an object');
    end;
    Result := True;
  except
    on E: Exception do Err := E.Message;
  end;
end;

function TDroidDebugSession.ProcessId: Cardinal;
begin
  Result := StrToIntDef(FPid, 0);
end;

{ every thread of the program while it stands: its name, what it does (Java's status), its place - the first frame of
  the program's own sources -, the one inspected }
function TDroidDebugSession.GetThreads(out Threads: TDbgThreadArray; Places: Boolean): Boolean;
const
  States: array[0..4] of string = ('Ended', 'Running', 'Sleeping', 'Waiting for a lock', 'Waiting');
var
  All: TJdwpValues;
  Frames: TJdwpFrames;
  F: TDbgFrame;
  I, J, S: Integer;
begin
  Threads := nil;
  Result := FState = dsPaused;
  if not Result then Exit;
  try
    All := FClient.AllThreads;
    SetLength(Threads, Length(All));
    for I := 0 to High(All) do
    begin
      Threads[I].ThreadId := IdOf(All[I].Obj);
      Threads[I].IsCurrent := All[I].Obj = FThread;
      Threads[I].Name := FClient.ThreadName(All[I].Obj);
      S := FClient.ThreadStatus(All[I].Obj);
      if (S >= 0) and (S <= High(States)) then Threads[I].Status := States[S];
      if Places then
      begin
        Frames := FClient.Frames(All[I].Obj);
        for J := 0 to High(Frames) do
        begin
          F := FrameOf(Frames[J]);
          if F.Line > 0 then
          begin
            Threads[I].Location := Format('%s(%d) %s', [ExtractFileName(F.FileName), F.Line, F.ProcName]);
            Break;
          end;
        end;
      end;
    end;
  except
    on E: EJdwp do Log(lkProcess, E.Message);
  end;
end;

function TDroidDebugSession.CurrentThreadId: Cardinal;
begin
  if FState = dsPaused then Result := IdOf(FThread) else Result := 0;
end;

function TDroidDebugSession.CanWatch(const Expr: string; out Err: string): Boolean;
var
  V: TJdwpValue;
  Sig: string;
begin
  Err := '';
  Result := (FState = dsPaused) and Resolve(Trim(Expr), V, Sig) and (FPlace.Kind in [dpField, dpStatic]);
  if not Result then
    Err := Format('''%s'' cannot be watched: on Android a data breakpoint watches a global variable or an ' +
      'object''s field', [Expr]);
end;

{ another thread inspected: its call stack, its first frame of the program's own sources chosen }
function TDroidDebugSession.SelectThread(ThreadId: Cardinal): Boolean;
var
  T: TJdwpId;
  I: Integer;
begin
  T := ThreadOf(ThreadId);
  Result := (FState = dsPaused) and (T <> 0);
  if not Result then Exit;
  try
    TakeThread(T);
  except
    on E: EJdwp do
    begin
      Result := False;
      Exit;
    end;
  end;
  for I := 0 to High(FFrames) do
    if MakeFrame(I).Line > 0 then
    begin
      FCurrent := I;
      Break;
    end;
  Inc(FStands);
end;

function TDroidDebugSession.StandCount: Integer;
begin
  Result := FStands;
end;

function TDroidDebugSession.Modify(const Expr, Value: string; out Err: string; Calls: Boolean): Boolean;
var
  Old, V: TJdwpValue;
  Sig: string;
  Env: TDroidCppEvalEnv;
  Cp: TSdCppPlace;
  Asg: Boolean;
  CErr: string;
begin
  Result := False;
  try
    if FCppProgram then
    begin
      { evaluate the expression to find its place; only a single assignable name/member/element can be changed }
      Env := TDroidCppEvalEnv.Create(Self);
      try
        if not SdCppEval(Env, Trim(Expr), Old, Sig, Cp, Asg, CErr) then begin Err := CErr; Exit; end;
      finally
        Env.Free;
      end;
      if not Asg then
      begin
        Err := 'Only a variable, a field or an element can be changed';
        Exit;
      end;
      if not ParseValue(Value, Sig, V, Err) then Exit;
      case Cp.Kind of
        cpSlot: FClient.SetFrameValue(FThread, FFrames[FCurrent].Id, Cp.Slot, V);
        cpField: FClient.SetObjectValue(Cp.Obj, Cp.Field, V);
        cpStatic: FClient.SetStaticValue(Cp.Cls, Cp.Field, V);
        cpElement: FClient.SetArrayValue(Cp.Obj, Cp.Index, V);
      end;
      Result := True;
      Exit;
    end;
    if not Resolve(Trim(Expr), Old, Sig) or (FPlace.Kind = dpNone) then
    begin
      Err := 'Only a variable, a field or an element can be changed';
      Exit;
    end;
    if not ParseValue(Value, Sig, V, Err) then Exit;
    case FPlace.Kind of
      dpSlot: FClient.SetFrameValue(FThread, FFrames[FCurrent].Id, FPlace.Slot, V);
      dpField: FClient.SetObjectValue(FPlace.Obj, FPlace.Field, V);
      dpStatic: FClient.SetStaticValue(FPlace.Cls, FPlace.Field, V);
      dpElement: FClient.SetArrayValue(FPlace.Obj, FPlace.Index, V);
    end;
    Result := True;
  except
    on E: EJdwp do Err := E.Message;
  end;
end;

{ A < B: -1, = 0, > 1 - numbers as numbers, the rest by their text }
function TDroidDebugSession.Compare(const A, B: TJdwpValue): Integer;
var
  X, Y: Double;
  SA, SB: string;
begin
  if (A.Tag in ['B', 'S', 'I', 'J', 'C', 'Z', 'F', 'D']) and (B.Tag in ['B', 'S', 'I', 'J', 'C', 'Z', 'F', 'D']) then
  begin
    if A.Tag in ['F', 'D'] then X := A.Float else X := A.Int;
    if B.Tag in ['F', 'D'] then Y := B.Float else Y := B.Int;
    if X < Y then Result := -1 else if X > Y then Result := 1 else Result := 0;
  end
  else if JdwpIsObject(A.Tag) and JdwpIsObject(B.Tag) and (A.Tag <> 's') and (B.Tag <> 's') then
  begin
    if A.Obj = B.Obj then Result := 0 else Result := 1;
  end
  else
  begin
    if (A.Tag = 's') and (A.Obj <> 0) then SA := FClient.StringValue(A.Obj) else SA := '';
    if (B.Tag = 's') and (B.Obj <> 0) then SB := FClient.StringValue(B.Obj) else SB := '';
    Result := CompareStr(SA, SB);
  end;
end;

{ a breakpoint's condition: a Boolean variable, "not" one, or two sides compared (= <> < > <= >=), a side a variable
  or a literal; True when it cannot be read, so that the stop shows why }
function TDroidDebugSession.ConditionHolds(const Cond: string): Boolean;
const
  Ops: array[0..5] of string = ('<>', '<=', '>=', '=', '<', '>');
var
  I, P: Integer;
  L, R, Sig: string;
  A, B: TJdwpValue;
  Err: string;
  C: Integer;
begin
  Result := True;
  L := Trim(Cond);
  try
    for I := Low(Ops) to High(Ops) do
    begin
      P := Pos(Ops[I], L);
      if P = 0 then Continue;
      R := Trim(Copy(L, P + Length(Ops[I]), MaxInt));
      L := Trim(Copy(L, 1, P - 1));
      if not Resolve(L, A, Sig) then
      begin
        Log(lkBreakpoint, 'Condition not evaluated: ' + Cond);
        Exit;
      end;
      if not Resolve(R, B, Err) and not ParseValue(R, Sig, B, Err) then
      begin
        Log(lkBreakpoint, 'Condition not evaluated: ' + Cond);
        Exit;
      end;
      C := Compare(A, B);
      case I of
        0: Result := C <> 0;
        1: Result := C <= 0;
        2: Result := C >= 0;
        3: Result := C = 0;
        4: Result := C < 0;
      else
        Result := C > 0;
      end;
      Exit;
    end;
    if SameText(Copy(L, 1, 4), 'not ') then
    begin
      if Resolve(Trim(Copy(L, 5, MaxInt)), A, Sig) and (A.Tag = 'Z') then Result := A.Int = 0;
    end
    else if Resolve(L, A, Sig) and (A.Tag = 'Z') then Result := A.Int <> 0
    else Log(lkBreakpoint, 'Condition not evaluated: ' + Cond);
  except
    on E: EJdwp do Log(lkBreakpoint, E.Message);
  end;
end;

{ a breakpoint's hit: its condition, its pass count (Delphi's: HitCount 1 at the first hit, PassCount at the stop,
  1 again after it) and its actions - a message, an expression logged, no stop }
function TDroidDebugSession.BreakpointStops(RequestId: Integer; Thread: TJdwpId): Boolean;
var
  BP: TDbgBreakpoint;
  V: TDbgVar;
  Err: string;
  Was: TDbgState;
begin
  BP := RequestOwner(RequestId);
  { a request cleared since: its breakpoint was removed or switched off }
  Result := BP <> nil;
  if not Result then Exit;
  Was := FState;
  FState := dsPaused;
  try
    TakeThread(Thread);
    if (BP.Condition <> '') and not ConditionHolds(BP.Condition) then
    begin
      Result := False;
      Exit;
    end;
    if not BP.CountHit then
    begin
      Result := False;
      Exit;
    end;
    { the actions, as the engine's (TDebugger.DefaultHit) }
    if BP.IgnoreExceptions then FIgnoreExceptions := True;
    if BP.HandleExceptions then FIgnoreExceptions := False;
    if BP.LogMessage <> '' then Log(lkBreakpoint, BreakpointMessageLine(BP.LogMessage, ProcessText));
    if BP.EvalExpr <> '' then
    begin
      if not Evaluate(BP.EvalExpr, V, Err, False, False) then V.Value := Err;
      if BP.LogResult then Log(lkBreakpoint, BreakpointExprLine(BP.EvalExpr, V.Value, ProcessText));
    end;
    if (BP.EnableGroup <> '') or (BP.DisableGroup <> '') then FEngine.SetGroups(BP.EnableGroup, BP.DisableGroup);
    Result := BP.DoBreak;
  finally
    FState := Was;
    if not Result then FFrames := nil;
  end;
end;

procedure TDroidDebugSession.Resume;
begin
  if FState <> dsPaused then Exit;
  FFrames := nil;
  FState := dsRunning;
  try
    FClient.Resume;
  except
    on E: EJdwp do Log(lkProcess, E.Message);
  end;
  SetState(dsRunning);
end;

procedure TDroidDebugSession.Step(Depth: Integer);
var
  Mods: array of string;
  I: Integer;
begin
  if FState <> dsPaused then Exit;
  SetLength(Mods, 2 + FStepExcluded.Count);
  Mods[0] := FClient.ModStep(FThread, jsLine, Depth);
  Mods[1] := FClient.ModCount(1);
  for I := 0 to FStepExcluded.Count - 1 do Mods[2 + I] := FClient.ModClassExclude(FStepExcluded[I]);
  try
    FStepId := FClient.SetEvent(jeSingleStep, jsAll, Mods);
  except
    on E: EJdwp do
    begin
      Log(lkProcess, E.Message);
      Exit;
    end;
  end;
  Resume;
end;

procedure TDroidDebugSession.StepOver;
begin
  Step(jdOver);
end;

procedure TDroidDebugSession.StepInto;
begin
  Step(jdInto);
end;

procedure TDroidDebugSession.StepOut;
begin
  Step(jdOut);
end;

procedure TDroidDebugSession.RunToLine(const FileName: string; Line: Integer);
var
  I: Integer;
  C: TDroidClass;
  L: TJdwpLocation;
begin
  if FState <> dsPaused then Exit;
  try
    for I := 0 to FClasses.Count - 1 do
    begin
      C := FClasses[I];
      if SameText(C.SourceFile, ExtractFileName(FileName)) and LocationOf(C, Line, L) then
      begin
        FRunToId := FClient.SetEvent(jeBreakpoint, jsAll, [FClient.ModLocation(L), FClient.ModCount(1)]);
        Break;
      end;
    end;
  except
    on E: EJdwp do Log(lkProcess, E.Message);
  end;
  Resume;
end;

procedure TDroidDebugSession.Pause;
var
  Threads: TJdwpValues;
  I: Integer;
begin
  if FState <> dsRunning then Exit;
  try
    FClient.Suspend;
    if FMainThread = 0 then
    begin
      Threads := FClient.AllThreads;
      for I := 0 to High(Threads) do
        if FClient.ThreadName(Threads[I].Obj) = 'main' then FMainThread := Threads[I].Obj;
    end;
    Stopped(srPause, FMainThread, '');
  except
    on E: EJdwp do Log(lkProcess, E.Message);
  end;
end;

procedure TDroidDebugSession.Stop;
var
  Out: string;
begin
  if FState = dsNone then Exit;
  try
    if FClient <> nil then FClient.ExitVm(1);
  except
    on EJdwp do;
  end;
  Adb('shell am force-stop ' + FPackage, Out);
  Log(lkProcess, Format('Process %s ended', [FTitle]));
  Ended(1);
end;

procedure TDroidDebugSession.Detach;
begin
  if FState = dsNone then Exit;
  try
    ClearRequests;
    if FState = dsPaused then FClient.Resume;
    FClient.Request(1, 6, '').Free;        // VirtualMachine.Dispose: the program runs on
  except
    on EJdwp do;
  end;
  Log(lkProcess, Format('Detached from %s: it runs on', [FTitle]));
  Ended(0);
end;

end.
