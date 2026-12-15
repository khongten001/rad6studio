{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdCrashLog;

{ D6 Studio - exception stack log.

  SdDiag's stack captures keep the stacks of the latest exceptions of every thread. ExceptionStack
  walks an exception's capture as the debugger walks a stack (SdDiag's TStackWalker; the IDE's routines
  by its map), its frames resolved against the export tables of the
  loaded packages (D6 Studio's process seen as the debugger sees a program, TDbgProcessView) and, when
  the detailed map file (bin\D6Studio.map) exists, against the IDE's own procedures and lines (read by
  the debugger's map reader, TTD32Info.LoadFromMap). LogException appends the result to
  <settings>\error.log.
  An entry begins with a line "yyyy-mm-dd hh:nn:ss  [<version>]  <context>  <class>: <message>": the
  program's file version in brackets tells which build logged it, as the log outlives updates (no
  brackets when the program has no version resource; entries of older versions have none). }

interface

uses
  Windows, SysUtils, SdDbgTD32, SdDbgModules;

const
  { the time at the start of an entry of the log }
  CrashTimeFormat = 'yyyy-mm-dd hh:nn:ss';

procedure InstallCrashLog(const LogFile: string);
procedure LogException(E: Exception; const Context, LogFile: string);
{ an error that is no exception (a package that cannot be loaded) as an entry of the log: the line an
  exception of the class Exception with the message Text would have, without a stack - a stack taken
  now would be another exception's }
procedure LogMessage(const Context, Text, LogFile: string);


{ a frame's symbol as the log writes it: Name, then "  (<file>:<line>)" when Line > 0 }
function FrameSymbolText(const Name, SrcFile: string; Line: Integer): string;
{ a frame's line of the log without its indent: the module padded to 18, the offset from its base,
  then the symbol when there is one }
function FrameText(const Module: string; Offset: Cardinal; const Symbol: string): string;

implementation

uses
  SdSysInfo, SdDiag, SdCrashReports;

const
  MaxFrames = 60;

type
  PCrashExceptionPointers = ^TExceptionPointers;

var
  MapInfo: TTD32Info;            // the program's map file (MapLookup)
  MapLoaded: Boolean;
  VersionTag: string;            // "[1.0.0.0]  " of every entry (LogVersionTag)
  VersionRead: Boolean;
  CrashLogFile: string;          // where a hard crash (no Delphi exception) is written

{ an exception no Delphi code handled: logged (and dumped) at its address, then Windows' own
  handling continues - the AV in a package the IDE only called, which closed it without a word }
function CrashFilter(ExceptionInfo: PCrashExceptionPointers): Longint; stdcall; forward;

procedure InstallCrashLog(const LogFile: string);
begin
  InstallStackCaptures;
  CrashLogFile := LogFile;
  SetUnhandledExceptionFilter(Pointer(@CrashFilter));
end;

{ ---------------------------------------------------------------- address resolution }

type
  { D6 Studio's own process as the debugger sees a program: its memory read in place, a module
    registered when an address of its code is met (ModuleOf) }
  TOwnProcess = class(TDbgProcessView)
  protected
    function ReadMemRaw(Addr: Cardinal; var Buf; Size: Integer): Boolean; override;
  public
    function IsCodeAddr(Addr: Cardinal): Boolean; override;
    { the module of the code at P, nil when P is no code of a module }
    function ModuleOf(P: Pointer): TDbgModule;
  end;

var
  OwnProcess: TOwnProcess;

function TOwnProcess.ReadMemRaw(Addr: Cardinal; var Buf; Size: Integer): Boolean;
begin
  Result := ReadOwnMem(Addr, Buf, Size);
end;

function TOwnProcess.IsCodeAddr(Addr: Cardinal): Boolean;
var
  Base, Region: Cardinal;
begin
  Result := OwnCodeRegion(Addr, Base, Region);
end;

function TOwnProcess.ModuleOf(P: Pointer): TDbgModule;
var
  Base, Region: Cardinal;
  Buf: array[0..MAX_PATH] of Char;
  Path: string;
begin
  Result := nil;
  if not OwnCodeRegion(Cardinal(P), Base, Region) then Exit;
  Path := '?';
  if GetModuleFileName(Base, Buf, MAX_PATH) > 0 then Path := Buf;
  Result := ModuleByBase(Base);
  { a package unloaded since, another one loaded at its address: that one's exports }
  if (Result <> nil) and not SameText(Result.Path, Path) then
  begin
    RemoveModule(Base);
    Result := nil;
  end;
  if Result = nil then Result := AddModule(Base, Path, nil, False);
end;

function Own: TOwnProcess;
begin
  if OwnProcess = nil then OwnProcess := TOwnProcess.Create;
  Result := OwnProcess;
end;

function FrameSymbolText(const Name, SrcFile: string; Line: Integer): string;
begin
  Result := Name;
  if Line > 0 then Result := Result + Format('  (%s:%d)', [ExtractFileName(SrcFile), Line]);
end;

function FrameText(const Module: string; Offset: Cardinal; const Symbol: string): string;
begin
  Result := Format(StackFrameFormat, [Module, Offset]);
  if Symbol <> '' then Result := Result + '  ' + Symbol;
end;

{ D6 Studio's own map, read the first time it is needed }
function ProgramMap: TTD32Info;
begin
  if not MapLoaded then
  begin
    MapLoaded := True;
    MapInfo := TTD32Info.Create;
    if not MapInfo.LoadFromMap(ChangeFileExt(ParamStr(0), '.map'), ParamStr(0)) then MapInfo.Clear;
  end;
  Result := MapInfo;
end;

function MapLookup(RVA: Cardinal): string;
var
  Name, SrcFile: string;
  Line: Integer;
begin
  MapAddress(ProgramMap, RVA, Name, SrcFile, Line);
  Result := FrameSymbolText(Name, SrcFile, Line);
end;

type
  { the walk of D6 Studio's own stacks: the program's routines by its map }
  TCrashWalker = class(TOwnStackWalker)
  protected
    function ProcAt(Addr: Cardinal; out Start: Cardinal): Boolean; override;
  end;

function TCrashWalker.ProcAt(Addr: Cardinal; out Start: Cardinal): Boolean;
var
  I: Integer;
  Base, Region: Cardinal;
begin
  if OwnCodeRegion(Addr, Base, Region) and (Base = HInstance) then
  begin
    Start := 0;
    I := ProgramMap.ProcByAddr(Addr - HInstance);
    Result := I >= 0;
    if Result then Start := HInstance + ProgramMap.Procs[I]^.Start;
  end
  else
    Result := inherited ProcAt(Addr, Start);
end;

function Describe(P: Pointer): string;
var
  Disp: Cardinal;
  M: TDbgModule;
  Sym: string;
begin
  Result := '';
  M := Own.ModuleOf(P);
  if M = nil then Exit;
  Sym := '';
  if M.Base = HInstance then
    Sym := MapLookup(Cardinal(P) - M.Base)
  else if Own.ExportAt(M, Cardinal(P), Sym, Disp) then
    Sym := Format('%s + %x', [Sym, Disp]);
  Result := FrameText(M.Name, Cardinal(P) - M.Base, Sym);
end;

function ExceptionStack(E: TObject): string;
var
  C: PStackCapture;
  W: TCrashWalker;
  F: TFrameExArray;
  I: Integer;
  S: string;
begin
  Result := '';
  C := FindStackCapture(E, nil);
  if C = nil then Exit;
  W := TCrashWalker.Create;
  try
    F := WalkCapture(W, C, MaxFrames);
  finally
    W.Free;
  end;
  for I := 0 to High(F) do
  begin
    S := Describe(Pointer(F[I].Addr));
    if S <> '' then Result := Result + '  ' + S + #13#10;
  end;
end;
{ the program's version as an entry carries it after the time, "[1.0.0.0]  "; '' without a version
  resource - read once }
function LogVersionTag: string;
var
  V: string;
begin
  if not VersionRead then
  begin
    VersionRead := True;
    V := ProgramVersion;
    if V <> '' then VersionTag := '[' + V + ']  ';
  end;
  Result := VersionTag;
end;

{ an entry appended to the log: the time, the version and Head, then Stack ('' none) and an empty
  line }
procedure WriteEntry(const LogFile, Head, Stack: string);
var
  F: TextFile;
  Tag: string;
begin
  try
    Tag := LogVersionTag;
    AssignFile(F, LogFile);
    if FileExists(LogFile) then Append(F) else Rewrite(F);
    try
      Writeln(F, FormatDateTime(CrashTimeFormat, Now), '  ', Tag, Head);
      Write(F, Stack);
      Writeln(F);
    finally
      CloseFile(F);
    end;
  except
  end;
end;

procedure LogException(E: Exception; const Context, LogFile: string);
var
  Stack: string;
begin
  try
    Stack := ExceptionStack(E);
  except
    Stack := '';
  end;
  WriteEntry(LogFile, Context + '  ' + E.ClassName + ': ' + E.Message, Stack);
end;

procedure LogMessage(const Context, Text, LogFile: string);
begin
  WriteEntry(LogFile, Context + '  Exception: ' + Text, '');
end;

{ ---------------------------------------------------------------- a hard crash }

type
  TMINIDUMPWRITEDUMP = function(hProcess: THandle; ProcessId: DWORD; hFile: THandle;
    DumpType: DWORD; ExceptionParam, UserStreamParam, CallbackParam: Pointer): BOOL; stdcall;

  { dbghelp's, not Windows': the exception the dump records, and the thread it was in }
  TMinidumpExceptionInformation = record
    ThreadId: DWORD;
    ExceptionPointers: PCrashExceptionPointers;
    ClientPointers: BOOL;
  end;

const
  MiniDumpWithDataSegs = $1;
  MiniDumpWithThreadInfo = $1000;
  EXCEPTION_CONTINUE_SEARCH = 0;

{ the process as it is, its faulting thread and its stacks, in FileName: the dump a debugger
  opens; False when dbghelp or the file is not there }
function WriteCrashDump(ExceptionInfo: PCrashExceptionPointers; const FileName: string): Boolean;
var
  Lib: HMODULE;
  Fn: TMINIDUMPWRITEDUMP;
  F: THandle;
  Info: TMinidumpExceptionInformation;
begin
  Result := False;
  Lib := LoadLibrary('dbghelp.dll');
  if Lib = 0 then Exit;
  try
    Fn := GetProcAddress(Lib, 'MiniDumpWriteDump');
    if not Assigned(Fn) then Exit;
    F := CreateFile(PChar(FileName), GENERIC_WRITE, 0, nil, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
    if F = INVALID_HANDLE_VALUE then Exit;
    try
      Info.ThreadId := GetCurrentThreadId;
      Info.ExceptionPointers := ExceptionInfo;
      Info.ClientPointers := False;
      Result := Fn(GetCurrentProcess, GetCurrentProcessId, F,
        MiniDumpWithDataSegs or MiniDumpWithThreadInfo, @Info, nil, nil);
    finally
      CloseHandle(F);
    end;
  finally
    FreeLibrary(Lib);
  end;
end;

function CrashFilter(ExceptionInfo: PCrashExceptionPointers): Longint; stdcall;
var
  Rec: PExceptionRecord;
  Kind, Where, Dump: string;
begin
  Result := EXCEPTION_CONTINUE_SEARCH;
  try
    if (ExceptionInfo = nil) or (ExceptionInfo^.ExceptionRecord = nil) then Exit;
    Rec := PExceptionRecord(ExceptionInfo^.ExceptionRecord);
    Where := Describe(Rec^.ExceptionAddress);
    if Rec^.ExceptionCode = $C0000005 then
    begin
      Kind := 'Access violation';
      if Rec^.ExceptionInformation[0] = 0 then
        Kind := Kind + Format(' reading 0x%.8x', [Rec^.ExceptionInformation[1]])
      else if Rec^.ExceptionInformation[0] = 1 then
        Kind := Kind + Format(' writing 0x%.8x', [Rec^.ExceptionInformation[1]]);
    end
    else
      Kind := Format('Exception 0x%.8x', [Rec^.ExceptionCode]);
    Dump := ChangeFileExt(CrashLogFile, '') + '-' + FormatDateTime('yyyymmdd-hhnnss', Now) + '.dmp';
    if not WriteCrashDump(ExceptionInfo, Dump) then
    begin
      DeleteFile(PChar(Dump));
      Dump := '';
    end;
    if Dump <> '' then
      WriteEntry(CrashLogFile, 'crash  ' + Kind + '  (' + Where + '); dump: ' + Dump, '')
    else
      WriteEntry(CrashLogFile, 'crash  ' + Kind + '  (' + Where + ')', '');
  except
  end;
end;

initialization

finalization
  FreeAndNil(MapInfo);
  FreeAndNil(OwnProcess);

end.