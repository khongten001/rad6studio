{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdBuildRun;

{ A compile of a project as RAD Studio makes it - the IDE's and cb6build.exe's, one code for both.

  TSdBuilder lives as long as the program that compiles: the compiler driver, the scratch build (the
  copies a compile gives the compiler) and what the compiles learnt of the source files. TSdBuildJob is
  one compile of one project: the compiler and the build configuration (Start), the program's manifest,
  .res and .cfg (PrepareFiles), the compile itself - the resource scripts, the sources as the compiler
  must read them, the program's header and symbol table after the linker (Compile) - and its end
  (Finish). What lies between these steps is the caller's: the IDE takes an installed package out,
  saves, tells the experts, raises the build number.

  TSdBuildHost is what a compile takes from the program that runs it. The base class holds nothing:
  every source is its file, the compiler runs as it is (cb6build.exe). The IDE's gives the texts of its
  editor, the forms of its designer and its unsaved resources, and runs the compiler with its
  progress. }

interface

uses
  Classes, SdEncoding, SdCodeInsight, SdProject, SdDbgRemote, SdDroidBuild;

const
  KeystorePasswordVar = 'D6BUILD_KEYSTORE_PASSWORD';

{ an Android project's options, its .dof's [Android] over DroidDefaults: the package's name (AndroidPackage), label
  (the project's name), versions, SDK levels, Debuggable, Permissions (one a line) and Keystore as written there ('' the
  debug key; relative to the project's folder) }
procedure ReadAndroidOptions(P: TSdProject; var O: TDroidBuildOptions);
procedure WriteAndroidOptions(P: TSdProject; const O: TDroidBuildOptions);

type
  TSdBuildJob = class;

  TSdBuildHost = class
  public
    { the files the host holds a text of (its editor's), in its order }
    procedure HeldFiles(Files: TStrings); virtual;
    { the host holds FileName's text: the methods below give it }
    function Holds(const FileName: string): Boolean; virtual;
    { a held file's text, in its encoding E }
    function HeldText(const FileName: string; out E: TSdEncoding): string; virtual;
    function HeldEncoding(const FileName: string): TSdEncoding; virtual;
    { a held file has changes that are not saved }
    function HeldModified(const FileName: string): Boolean; virtual;
    { a held file's bytes as a save writes them }
    function HeldBytes(const FileName: string): string; virtual;
    { a held unit's form as the designer has it ('' the file's) }
    function HeldForm(const FileName: string): string; virtual;
    { the .res of ProjectFile with the host's unsaved resources ('' none; what could not be taken: a
      line of Warnings) }
    function UnsavedRes(const ProjectFile: string; Warnings: TStrings): string; virtual;
    { runs the compiler of Job (TSdCompiler.Run's arguments), or Work, a compile in this process (TSdCompiler.RunWork);
      True: it succeeded }
    function RunCompiler(Job: TSdBuildJob; const Dcc, Args, WorkDir: string; Work: TCompileWork = nil): Boolean; virtual;
    { work that takes a while begins (On) or ends }
    procedure Busy(On: Boolean); virtual;
    { a line about the compile that arises while it is under way, before the compiler's messages }
    procedure Note(const Line: string); virtual;
    { the password of an Android release keystore: the environment variable D6BUILD_KEYSTORE_PASSWORD (a program
      in UTF-8, as D6 Studio and d6build are); False: none, the build stops }
    function KeystorePassword(const Keystore: string; out Password: WideString): Boolean; virtual;
  end;

  TSdBuilder = class
  private
    FHost: TSdBuildHost;
    FCompiler: TSdCompiler;
    FScratch: TSdScratchBuild;
    FCache: TSdCompileCache;
  public
    { Host: what the compiles take from the program (the builder does not own it) }
    constructor Create(Host: TSdBuildHost);
    destructor Destroy; override;
    { the text of a file as the host has it, in its encoding E: the held one, else the file's as the
      editor would open it }
    function SourceAndEncoding(const FileName: string; out E: TSdEncoding): string;
    function SourceOf(const FileName: string): string;
    function SourceEncoding(const FileName: string): TSdEncoding;
    { TSdFirstNameFunc: the first of Names the file's text names (a held text's, else the file's -
      remembered while the file does not change) }
    function FirstNameOf(const FileName: string; const Names: array of string): Integer;
    { TSdUnsavedFunc: a held file's bytes when it has unsaved changes }
    function UnsavedFileBytes(const FileName: string; out Bytes: string): Boolean;
    { a file that dcc32 reads when it compiles P: the project source, its units and the units in the
      folders where it looks for them }
    function CompilerReads(P: TSdProject; const FileName: string): Boolean;
    property Host: TSdBuildHost read FHost;
    property Compiler: TSdCompiler read FCompiler;
    property Scratch: TSdScratchBuild read FScratch;
    property Cache: TSdCompileCache read FCache;
  end;

  { what Run | Apply Form Changes' compile found (TSdBuildJob.FormReload) }
  TSdFormChanges = class
  public
    Forms: Integer;                // the forms and frames changed: their part is in DroidReloadDexFile
    Why: string;                   // what needs the program built and run again ('' nothing)
  end;

  TSdBuildJob = class
  private
    FBuilder: TSdBuilder;
    FDroid: TDroidBuildOptions;    // CompileAndroid's options and messages, for AndroidWork
    FDroidLines: TStringList;
    FProject: TSdProject;
    FNotes: TStringList;
    FDcc: string;
    FWin64, FUtf8, FUtf8Dcc: Boolean;
    FConfigText: string;
    FQuietLines: Integer;
    FUnitDir: string;
    FStarted: Boolean;
    function CompileTarget(Warnings: TStrings; const Options: string; out HighText: Boolean): string;
    { the commands of the project's build event, their macros expanded; False when it has none, or the compile
      runs none (Syntax Check, a test host) }
    function EventCommands(Event: TSdBuildEvent; Commands: TStrings): Boolean;
    { an Android project's compile: DroidBuild into the project's .apk, its result as the compiler's messages }
    function CompileAndroid: Boolean;
    { the Android compiler's options for the project; Check: into CheckApk, signed by the debug key. False with a fatal
      line in Lines }
    function AndroidOptions(out O: TDroidBuildOptions; Lines: TStrings; Check: Boolean): Boolean;
    { the Android compiler's TDroidSourceFunc: a held unit's unsaved text as a save writes it, its form as the designer
      has it }
    function AndroidSource(const FileName: string; out Text: string): Boolean;
    { the Android compiler's TDroidProgressFunc: TSdCompiler.Reached }
    function AndroidProgress(const FileName: string; Line, TotalLines: Integer): Boolean;
    { CompileAndroid's TCompileWork, in the host's progress dialog (the compiler runs the build events around it):
      DroidBuild of FDroid, the messages - FDroidLines' and the compiler's - reported }
    function AndroidWork: Boolean;
    { the build events (Project | Options | Build Events) the next compile runs around itself, in the project's folder:
      the pre-build commands before it, the post-build ones on the finished program - part of the compile, in its dialog }
    procedure QueueEvents;
  public
    Build: Boolean;            // every unit compiled (-B); Start may set it
    ForDebug: Boolean;         // with the debug information Run needs
    SyntaxOnly: Boolean;       // Syntax Check: no program
    ForRun: Boolean;           // before Run
    { an Android program's step after a successful build, in the same Compiling dialog (Run: deployed to the device);
      its result is the compile's }
    AfterBuild: TCompileWork;
    Quiet: Boolean;            // no position reports from the compiler (-Q)
    { a test host: the project's program with the Test Explorer's runner as its main block, into the folder
      HostDir as HostExe ('' the program itself) }
    HostDir, HostExe: string;
    { room for Edit and Continue (TSdProject.EncRoom) in Run's compile of a program and in any compile of a package or
      library - with Run's debug information then -: the room added, the detailed map kept beside the TD32 information
      (the IDE's compiles; d6build's never) }
    EncRoom: Boolean;
    { Edit and Continue's shadow build: the program and its units built anew into the folder ShadowDir with Run's
      debug information and a detailed map, the project's own program and units untouched; no build events }
    ShadowDir: string;
    { Run | Apply Form Changes' compile of an Android program: the changes of its forms since the program on the device
      was built (DroidFormReload) into this; no package, no build events (nil: a compile) }
    FormReload: TSdFormChanges;
    constructor Create(Builder: TSdBuilder; P: TSdProject);
    destructor Destroy; override;
    { the compiler and the build configuration - a configuration whose unit folder holds another one's
      units makes the compile a build. False when it cannot start: Error says why (a message line, no
      kind), Status in a few words }
    function Start(out Error, Status: string): Boolean;
    { the program's manifest and .res, the .cfg - each problem a line of Notes }
    procedure PrepareFiles;
    { the compile: its messages are the compiler's (TSdCompiler.Messages), with the real file names }
    function Compile: Boolean;
    { the compile ended (also when it raised): the scratch build's folder put away; the units are the
      build configuration's when it Succeeded }
    procedure Finish(Succeeded: Boolean);
    { an Android project compiled as a check, outside the compiler's runs: the package into CheckApk - the project's own
      untouched, no build events, no dialog -, the result as lines 'error|fatal'#9'file'#9'line'#9'column'#9'text' in
      Messages; Summary the result's line }
    function CheckAndroid(Messages: TStrings; out Summary: string): Boolean;
    { where CheckAndroid writes the package: the project's name in a folder of the temporary files }
    function CheckApk: string;
    property Builder: TSdBuilder read FBuilder;
    property Project: TSdProject read FProject;
    { the lines that go before the compiler's messages, in order: the configuration, the .cfg, the
      .res, the manifest, Target Windows (the caller may add its own) }
    property Notes: TStringList read FNotes;
    { how many of Notes alone do not bring the messages forward (the configuration's line) }
    property QuietLines: Integer read FQuietLines;
    property Dcc: string read FDcc;
    property Win64: Boolean read FWin64;
    { ' [Win64] (<configuration>)' for the texts of the compile (CompileSuffix): the platform of a Win64 project,
      the configuration of one with configurations of its own; '' for neither }
    property ConfigText: string read FConfigText;
    property UnitDir: string read FUnitDir;
  end;

{ the folder of P and the folders of its search path }
procedure ProjectDirs(P: TSdProject; Dirs: TStrings);
{ the program a test host of P is built as: a folder of its own under RAD Studio's local data }
function TestHostExe(P: TSdProject): string;
{ where the sources of P's units are looked for (code insight, the debugger): P's folders (nil: none), Delphi's
  sources, Environment Options | Library's browsing path (sources) and library path - an Android project's: its folders and
  the Android runtime's }
procedure SourceSearchDirs(P: TSdProject; Dirs: TStrings);
{ code insight set for P (nil: no project): its conditional defines - the code they make active is the code read -,
  SourceSearchDirs and its units' files; each set only when it differs (a change makes code insight resolve the
  units' names again) }
procedure ConfigureCodeInsight(CI: TCodeInsight; P: TSdProject);
{ where the debugger looks for the sources of P's program (Dirs cleared first): SourceSearchDirs, the folders of P's
  units, its Debug source path, Library | Browsing path, Debugger Options | Debug Symbols Search Path (P nil: the
  last two) }
procedure DebugSourceDirsOf(P: TSdProject; Dirs: TStrings);
{ starts Exe with Params in WorkDir and the environment block Env, without a console window when Hidden; False when
  it cannot start (GetLastError says why); Process: its handle, the caller's to close }
function StartProgramWith(const Exe, Params, WorkDir, Env: string; Hidden: Boolean; out Process: THandle): Boolean;

{ The 64-bit debugger agent of this machine, through which a 32-bit program - D6 Studio, d6build - debugs, profiles and
  covers a 64-bit one: D6RemoteDebugger64.exe beside this program, else in Delphi 6's Bin ('' none) }
function Agent64Exe: string;
{ the agent started hidden on 127.0.0.1 and a free port (Port), answering no Find, in Job - made when 0 - which ends it
  and the programs it starts when this process ends (D6 Studio ends with TerminateProcess); False with Error }
function StartLocalAgent64(var Job: THandle; out Process: THandle; out Port: Word; out Error: string): Boolean;
{ the connection to the agent at Port of this machine, tried again while it starts (5 s) and runs (Process), on this
  machine (OnThisMachine); nil with Error }
function ConnectLocalAgent(Port: Word; Process: THandle; out Error: string): TDbgRemoteTarget;

const
  { the macros of the build events' commands (ExpandBuildMacros), RAD Studio's names, in any case }
  BuildMacroNames: array[0..11] of string = ('OUTPUTPATH', 'OUTPUTDIR', 'OUTPUTNAME', 'OUTPUTFILENAME', 'OUTPUTEXT',
    'PROJECTPATH', 'PROJECTDIR', 'PROJECTNAME', 'PROJECTFILENAME', 'PROJECTEXT', 'CONFIG', 'PLATFORM');

{ S with the macros of P's build: $(OUTPUTPATH) the program or package the compile writes, $(OUTPUTDIR) its folder
  (with its backslash), $(OUTPUTNAME) its name, $(OUTPUTFILENAME) with its extension, $(OUTPUTEXT) the extension
  (with its dot); the same of the project file ($(PROJECTPATH) ...); $(CONFIG) the active build configuration,
  $(PLATFORM) Win32 or Win64 - then $(DELPHI), $(BDS) and the environment variables (ExpandPathMacros) }
function ExpandBuildMacros(P: TSdProject; const S: string): string;

implementation

uses
  Windows, SysUtils, SdHash, SdFileNames, SdSettings, SdDelphiDir, SdEnvOptions, SdDebuggerOptions, SdFormSrc, SdDfmConvert,
  SdBuildConfigs, SdTests, SdStructSearch, SdRdProto, WindowsEx;

function Agent64Exe: string;
begin
  Result := ExtractFilePath(ParamStr(0)) + 'D6RemoteDebugger64.exe';
  if FileExistsU(Result) then Exit;
  Result := DelphiBin + 'D6RemoteDebugger64.exe';
  if not FileExistsU(Result) then Result := '';
end;

function StartLocalAgent64(var Job: THandle; out Process: THandle; out Port: Word; out Error: string): Boolean;
var
  Exe: string;
  Limits: TJobObjectExtendedLimitInformation;
begin
  Result := False;
  Process := 0;
  Error := '';
  Exe := Agent64Exe;
  if Exe = '' then
  begin
    Error := 'D6RemoteDebugger64.exe, the debugger of 64-bit programs, is neither beside ' +
      ExtractFileName(ParamStr(0)) + ' nor in Delphi 6''s Bin';
    Exit;
  end;
  Port := RdFreePort('127.0.0.1');
  if (Port = 0) or not StartProgramWith(Exe, Format('-Hidden -NoFind -Address 127.0.0.1 -Port %d', [Port]), '', '',
    True, Process) then
  begin
    Process := 0;
    Error := 'D6RemoteDebugger64.exe could not be started: ' + SysErrorMessage(GetLastError);
    Exit;
  end;
  if Job = 0 then
  begin
    Job := CreateJobObject(nil, nil);
    FillChar(Limits, SizeOf(Limits), 0);
    { the agent ends with the IDE; a program it profiles leaves the job (CREATE_BREAKAWAY_FROM_JOB) and runs on }
    Limits.BasicLimitInformation.LimitFlags := JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE or JOB_OBJECT_LIMIT_BREAKAWAY_OK;
    if Job <> 0 then SetInformationJobObject(Job, JobObjectExtendedLimitInformation, @Limits, SizeOf(Limits));
  end;
  if Job <> 0 then AssignProcessToJobObject(Job, Process);
  Result := True;
end;

function ConnectLocalAgent(Port: Word; Process: THandle; out Error: string): TDbgRemoteTarget;
const
  StartWait = 5000;                // ms a starting agent has to listen
var
  Start: Cardinal;
begin
  Start := GetTickCount;
  repeat
    Result := TDbgRemoteTarget.ConnectTo(Format('127.0.0.1:%d', [Port]), Error);
    if Result <> nil then
    begin
      Result.OnThisMachine := True;
      Exit;
    end;
    if WaitForSingleObject(Process, 0) <> WAIT_TIMEOUT then Exit;
    Sleep(100);
  until GetTickCount - Start > StartWait;
end;

const
  { the units that link a manifest of their own (the first one found counts), and what it declares
    besides as invoker }
  ManifestUnits: array[0..2] of string = ('ModernManUtf8', 'ModernMan', 'XPMan');
  ManifestUnitDpi: array[0..2] of TSdDpiAwareness = (daPerMonitorV2, daPerMonitorV2, daUnaware);
  ManifestUnitUtf8: array[0..2] of Boolean = (True, False, False);

procedure ProjectDirs(P: TSdProject; Dirs: TStrings);
begin
  Dirs.Add(ExcludeTrailingPathDelimiter(P.Dir));
  AddPathList(Dirs, P.SearchPathList, P.Dir);
end;

function TestHostExe(P: TSdProject): string;
begin
  Result := LocalDataDir('TestHosts') + DataFolderName(P.FileName) + '\' + ExtractFileName(P.ExeName);
end;

procedure SourceSearchDirs(P: TSdProject; Dirs: TStrings);
var
  Src: string;
begin
  if P <> nil then ProjectDirs(P, Dirs);
  if (P <> nil) and P.IsCpp then
  begin
    { a C++Builder project: Environment Options | C++ Library's browsing path - the
      sources the debugger and the class browser look for - and its include path }
    if P.Platform = spWin64 then
    begin
      AddPathList(Dirs, EnvOptions.CppWin64BrowsingPath);
      AddPathList(Dirs, EnvOptions.CppWin64IncludePath);
    end
    else
    begin
      AddPathList(Dirs, EnvOptions.CppBrowsingPath);
      AddPathList(Dirs, EnvOptions.CppIncludePath);
    end;
    { a C++ Android project also looks in the shared Android runtime for the sources of its RTL }
    if IsAndroid(P) and (AndroidRtlDir <> '') then Dirs.Add(ExcludeTrailingPathDelimiter(AndroidRtlDir));
    Exit;
  end;
  { an Android program's units are its own and its runtime's, never Delphi 6's }
  if IsAndroid(P) then
  begin
    if AndroidRtlDir <> '' then Dirs.Add(ExcludeTrailingPathDelimiter(AndroidRtlDir));
    Exit;
  end;
  Src := DelphiRoot + 'Source\';
  Dirs.Add(Src + 'Rtl\Sys');
  Dirs.Add(Src + 'Rtl\Win');
  Dirs.Add(Src + 'Rtl\Common');
  Dirs.Add(Src + 'Vcl');
  Dirs.Add(Src + 'Internet');
  Dirs.Add(Src + 'Xml');
  Dirs.Add(Src + 'Samples');
  Dirs.Add(Src + 'ToolsAPI');
  Dirs.Add(Src + 'Property Editors');
  Dirs.Add(Src + 'Extras\Jpeg');
  Dirs.Add(Src + 'Extras\ShellControls');
  AddPathList(Dirs, EnvOptions.BrowsingPath);
  AddPathList(Dirs, EnvOptions.LibraryPath);
end;

procedure ConfigureCodeInsight(CI: TCodeInsight; P: TSdProject);
var
  I: Integer;
  Defines: string;
  Dirs, Files: TStringList;
begin
  { the project's conditionals over its compiler's own (a Win64 project's dcc64: the Win64 inspections run then) }
  if P <> nil then Defines := P.Conditionals + PlatformDefines(P.Platform) else Defines := '';
  if CI.Defines.Text <> Defines then
  begin
    CI.Defines.Text := Defines;
    Inc(InspectStamp);
  end;
  { the platform's standard units: an Android program's runtime, else Delphi 6's }
  if IsAndroid(P) then CI.StdDir := AndroidRtlDir else CI.StdDir := DelphiRoot;
  { Delphi 6's CLX units: names to complete for a CLX project only }
  if IsAndroid(P) or ((P <> nil) and P.UsesClx) then CI.ClxDir := '' else CI.ClxDir := DelphiClxDir;
  Dirs := TStringList.Create;
  Files := TStringList.Create;
  try
    SourceSearchDirs(P, Dirs);
    if P <> nil then
      for I := 0 to P.UnitCount - 1 do Files.Add(P.Units[I].Name + '=' + P.Units[I].FileName);
    if not CI.SearchPath.Equals(Dirs) then CI.SearchPath.Assign(Dirs);
    if not CI.UnitFiles.Equals(Files) then CI.UnitFiles.Assign(Files);
  finally
    Files.Free;
    Dirs.Free;
  end;
end;

procedure DebugSourceDirsOf(P: TSdProject; Dirs: TStrings);
var
  I: Integer;
begin
  Dirs.Clear;
  if P <> nil then
  begin
    SourceSearchDirs(P, Dirs);             // the project's folder first
    { units compiled from unsaved text name scratch files that are gone: the debugger finds them by name
      (TSdScratchBuild) }
    for I := 0 to P.UnitCount - 1 do
      if Dirs.IndexOf(ExcludeTrailingPathDelimiter(ExtractFilePath(P.Units[I].FileName))) < 0 then
        Dirs.Add(ExcludeTrailingPathDelimiter(ExtractFilePath(P.Units[I].FileName)));
    AddPathList(Dirs, P.OptStr('Directories', 'DebugSourceDirs', ''));
  end;
  AddPathList(Dirs, EnvOptions.BrowsingPath);
  AddPathList(Dirs, DebuggerOptions.SymbolPath);
end;

function StartProgramWith(const Exe, Params, WorkDir, Env: string; Hidden: Boolean; out Process: THandle): Boolean;
var
  SI: TStartupInfo;
  PI: TProcessInformation;
  Cmd: string;
  Flags: DWORD;
  PEnv, PDir: PChar;
begin
  Process := 0;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  Cmd := '"' + Exe + '" ' + Params;
  UniqueString(Cmd);
  if Hidden then Flags := CREATE_NO_WINDOW else Flags := 0;
  { '': D6 Studio's own environment and folder (CreateProcess takes an empty string as an empty block or a wrong name) }
  if Env = '' then PEnv := nil else PEnv := PChar(Env);
  if WorkDir = '' then PDir := nil else PDir := PChar(WorkDir);
  Result := CreateProcess(nil, PChar(Cmd), nil, nil, False, Flags, PEnv, PDir, SI, PI);
  if Result then
  begin
    CloseHandle(PI.hThread);
    Process := PI.hProcess;
  end;
end;

function ExpandBuildMacros(P: TSdProject; const S: string): string;
var
  Exe: string;
  Values: TStringList;
begin
  Exe := P.ExeName;
  Values := TStringList.Create;
  try
    Values.Values[BuildMacroNames[0]] := Exe;
    Values.Values[BuildMacroNames[1]] := ExtractFilePath(Exe);
    Values.Values[BuildMacroNames[2]] := ChangeFileExt(ExtractFileName(Exe), '');
    Values.Values[BuildMacroNames[3]] := ExtractFileName(Exe);
    Values.Values[BuildMacroNames[4]] := ExtractFileExt(Exe);
    Values.Values[BuildMacroNames[5]] := P.FileName;
    Values.Values[BuildMacroNames[6]] := P.Dir;
    Values.Values[BuildMacroNames[7]] := P.Name;
    Values.Values[BuildMacroNames[8]] := ExtractFileName(P.FileName);
    Values.Values[BuildMacroNames[9]] := ExtractFileExt(P.FileName);
    Values.Values[BuildMacroNames[10]] := ActiveBuildConfig(P);
    Values.Values[BuildMacroNames[11]] := PlatformNames[P.Platform];
    Result := ExpandPathMacros(S, Values);
  finally
    Values.Free;
  end;
end;

{ ---------------------------------------------------------------- TSdBuildHost }

procedure TSdBuildHost.HeldFiles(Files: TStrings);
begin
end;

function TSdBuildHost.Holds(const FileName: string): Boolean;
begin
  Result := False;
end;

function TSdBuildHost.HeldText(const FileName: string; out E: TSdEncoding): string;
begin
  E := SystemEncoding;
  Result := '';
end;

function TSdBuildHost.HeldEncoding(const FileName: string): TSdEncoding;
begin
  Result := SystemEncoding;
end;

function TSdBuildHost.HeldModified(const FileName: string): Boolean;
begin
  Result := False;
end;

function TSdBuildHost.HeldBytes(const FileName: string): string;
begin
  Result := '';
end;

function TSdBuildHost.HeldForm(const FileName: string): string;
begin
  Result := '';
end;

function TSdBuildHost.UnsavedRes(const ProjectFile: string; Warnings: TStrings): string;
begin
  Result := '';
end;

function TSdBuildHost.RunCompiler(Job: TSdBuildJob; const Dcc, Args, WorkDir: string; Work: TCompileWork): Boolean;
begin
  if Assigned(Work) then Result := Job.Builder.Compiler.RunWork(Work)
  else Result := Job.Builder.Compiler.Run(Dcc, Args, WorkDir, Job.Project.SearchPathList);
end;

procedure TSdBuildHost.Busy(On: Boolean);
begin
end;

procedure TSdBuildHost.Note(const Line: string);
begin
end;

procedure ReadAndroidOptions(P: TSdProject; var O: TDroidBuildOptions);
begin
  FillChar(O, SizeOf(O), 0);
  DroidDefaults(O);
  O.Package := AndroidPackage(P);
  O.AppLabel := P.OptStr(AndroidSection, AndroidLabelKey, ChangeFileExt(ExtractFileName(P.FileName), ''));
  O.VersionCode := P.OptInt(AndroidSection, 'VersionCode', O.VersionCode);
  O.VersionName := P.OptStr(AndroidSection, 'VersionName', O.VersionName);
  O.MinSdk := P.OptInt(AndroidSection, 'MinSdk', O.MinSdk);
  O.TargetSdk := P.OptInt(AndroidSection, 'TargetSdk', O.TargetSdk);
  O.Debuggable := P.OptInt(AndroidSection, 'Debuggable', Ord(O.Debuggable)) <> 0;
  O.Permissions := StringReplace(P.OptStr(AndroidSection, 'Permissions', ''), ';', #13#10, [rfReplaceAll]);
  O.Keystore := P.OptStr(AndroidSection, 'Keystore', '');
  O.Bundle := P.OptInt(AndroidSection, 'Bundle', 0) <> 0;
  O.Theme := P.OptInt(AndroidSection, 'Theme', 0);
  if (O.Theme < 0) or (O.Theme > 2) then O.Theme := 0;
  O.Controls := P.OptInt(AndroidSection, 'Controls', 0);
  if (O.Controls < 0) or (O.Controls > 1) then O.Controls := 0;
  O.AppBar := P.OptInt(AndroidSection, 'AppBar', 0);
  if (O.AppBar < 0) or (O.AppBar > 3) then O.AppBar := 0;
  O.AppBarColor := P.OptInt(AndroidSection, 'AppBarColor', 0);
  O.AppBarTitleColor := P.OptInt(AndroidSection, 'AppBarTitleColor', O.AppBarTitleColor);
  O.AppBarElevation := P.OptInt(AndroidSection, 'AppBarElevation', O.AppBarElevation);
  O.AppBarSubtitle := P.OptStr(AndroidSection, 'AppBarSubtitle', '');
end;

procedure WriteAndroidOptions(P: TSdProject; const O: TDroidBuildOptions);
var
  L: TStringList;
  I: Integer;
  S: string;
begin
  { the default options, which a new project starts from, name no program }
  if P.IsDefaults then
  begin
    P.Dof.DeleteKey(AndroidSection, AndroidPackageKey);
    P.Dof.DeleteKey(AndroidSection, AndroidLabelKey);
  end
  else
  begin
    P.SetOptStr(AndroidSection, AndroidPackageKey, O.Package);
    P.SetOptStr(AndroidSection, AndroidLabelKey, O.AppLabel);
  end;
  P.SetOptInt(AndroidSection, 'VersionCode', O.VersionCode);
  P.SetOptStr(AndroidSection, 'VersionName', O.VersionName);
  P.SetOptInt(AndroidSection, 'MinSdk', O.MinSdk);
  P.SetOptInt(AndroidSection, 'TargetSdk', O.TargetSdk);
  P.SetOptInt(AndroidSection, 'Debuggable', Ord(O.Debuggable));
  L := TStringList.Create;
  try
    L.Text := O.Permissions;
    S := '';
    for I := 0 to L.Count - 1 do
      if Trim(L[I]) <> '' then
      begin
        if S <> '' then S := S + ';';
        S := S + Trim(L[I]);
      end;
  finally
    L.Free;
  end;
  P.SetOptStr(AndroidSection, 'Permissions', S);
  P.SetOptStr(AndroidSection, 'Keystore', O.Keystore);
  P.SetOptInt(AndroidSection, 'Bundle', Ord(O.Bundle));
  P.SetOptInt(AndroidSection, 'Theme', O.Theme);
  P.SetOptInt(AndroidSection, 'Controls', O.Controls);
  P.SetOptInt(AndroidSection, 'AppBar', O.AppBar);
  P.SetOptInt(AndroidSection, 'AppBarColor', O.AppBarColor);
  P.SetOptInt(AndroidSection, 'AppBarTitleColor', O.AppBarTitleColor);
  P.SetOptInt(AndroidSection, 'AppBarElevation', O.AppBarElevation);
  P.SetOptStr(AndroidSection, 'AppBarSubtitle', O.AppBarSubtitle);
end;

function TSdBuildHost.KeystorePassword(const Keystore: string; out Password: WideString): Boolean;
var
  S: string;
begin
  S := GetEnvironmentVariable(KeystorePasswordVar);
  Password := UTF8Decode(S);
  Result := S <> '';
end;

{ ---------------------------------------------------------------- TSdBuilder }

constructor TSdBuilder.Create(Host: TSdBuildHost);
begin
  inherited Create;
  FHost := Host;
  FCompiler := TSdCompiler.Create;
  FScratch := TSdScratchBuild.Create;
  FCache := TSdCompileCache.Create;
end;

destructor TSdBuilder.Destroy;
begin
  FCompiler.Free;
  FScratch.Free;
  FCache.Free;
  inherited Destroy;
end;

function TSdBuilder.SourceAndEncoding(const FileName: string; out E: TSdEncoding): string;
var
  Bytes: string;
begin
  if FHost.Holds(FileName) then Result := FHost.HeldText(FileName, E)
  else Result := ReadSourceBytes(FileName, E, Bytes);
end;

function TSdBuilder.SourceOf(const FileName: string): string;
var
  E: TSdEncoding;
begin
  Result := SourceAndEncoding(FileName, E);
end;

function TSdBuilder.SourceEncoding(const FileName: string): TSdEncoding;
begin
  if FHost.Holds(FileName) then Result := FHost.HeldEncoding(FileName)
  else if not RememberedEncoding(FileName, Result) then
    if FileExistsU(FileName) then Result := DetectEncoding(ReadFileU(FileName))
    else Result := SystemEncoding;
end;

function TSdBuilder.FirstNameOf(const FileName: string; const Names: array of string): Integer;
var
  U: TSdCompiledUnit;
  E: TSdEncoding;
  Key: string;
  I: Integer;
begin
  if FHost.Holds(FileName) then
  begin
    Result := FirstNamedWord(FHost.HeldText(FileName, E), Names);
    Exit;
  end;
  Key := '';
  for I := 0 to High(Names) do Key := Key + Names[I] + ';';
  U := FCache.Entry(FileName, SourceTextKey(FileName));
  I := U.FirstNames.IndexOf(Key);
  if I < 0 then I := U.FirstNames.AddObject(Key, TObject(TextFirstName(FileName, Names) + 1));
  Result := Integer(U.FirstNames.Objects[I]) - 1;
end;

function TSdBuilder.UnsavedFileBytes(const FileName: string; out Bytes: string): Boolean;
begin
  Result := FHost.Holds(FileName) and FHost.HeldModified(FileName);
  if Result then Bytes := FHost.HeldBytes(FileName) else Bytes := '';
end;

function TSdBuilder.CompilerReads(P: TSdProject; const FileName: string): Boolean;
var
  Dirs: TStringList;
begin
  Result := False;
  if not IsAbsolutePath(FileName) then Exit;      // untitled, marked name (SdFileNames)
  if SameText(FileName, P.FileName) or (P.FindUnit(FileName) <> nil) then
  begin
    Result := True;
    Exit;
  end;
  if not SameText(ExtractFileExt(FileName), '.pas') then Exit;
  Dirs := TStringList.Create;
  try
    ProjectDirs(P, Dirs);
    Result := Dirs.IndexOf(ExcludeTrailingPathDelimiter(ExtractFilePath(FileName))) >= 0;
  finally
    Dirs.Free;
  end;
end;

{ ---------------------------------------------------------------- the sources of a compile }

{ the form the UTF-8 compiler is given for a unit (Dfm: its text from the designer, '' = the .dfm
  file beside the unit): a text form with text beyond ASCII as a binary one whose strings beyond
  ASCII are WideStrings (DfmTextToBinary) - the UTF-8 compiler would make a byte of a code page
  U+FFFD, and write the strings as UTF-8 bytes, which only a program in UTF-8 reads right. A form
  text that is not UTF-8 is in the system code page (SystemFileToIde). '' = nothing to give: no
  form, a binary one, one of ASCII only, or one that cannot be read (the compiler reports it) }
function Utf8CompilerForm(const UnitFile, Dfm: string): string;
var
  S, F: string;
begin
  Result := '';
  try
    S := Dfm;
    if S = '' then
    begin
      F := ChangeFileExt(UnitFile, '.dfm');
      if not FileExistsU(F) then Exit;
      S := ReadFileU(F);
    end;
    if not DfmIsBinary(S) and DfmBeyondAscii(S) then Result := DfmTextToBinary(SystemFileToIde(S));
  except
    Result := '';
  end;
end;

type
  { the sources of one compile (TSdBuildJob.CompileTarget): what goes to the scratch build, the warnings about
    them, a string literal beyond ASCII among them. A file the host does not hold is read, decoded and lexed only
    when it changed since a compile learnt what it needs (TSdCompileCache, TSdScratchBuild.KeepUnit) }
  TCompileSources = class
  private
    FBuilder: TSdBuilder;
    FProject: TSdProject;
    FWarnings: TStrings;
    FIncludes: TSdIncludeCheck;
    FUtf8, FUtf8Compiler: Boolean;
    FModeKey: string;                // the compile's switches and what the include files depend on
    FAdded: TTextMap;                // the files given -> their TSdCompiledUnit (a held file's: nil)
    function ModeKeyOf(const FileName: string): string;
    procedure Give(const FileName, Code: string; const E: TSdEncoding; const Dfm: string; Held: Boolean;
      const FileBytes, Mode: string; U: TSdCompiledUnit);
  public
    Check: Boolean;                  // HighText asked: a Win32 program in UTF-8 that dcc32 compiles
    Copied, HighText: Boolean;
    constructor Create(Builder: TSdBuilder; P: TSdProject; Warnings: TStrings; Utf8, Utf8Compiler: Boolean);
    destructor Destroy; override;
    { a unit the host holds: its text, and its form as the designer has it when it is modified }
    procedure AddHeld(const FileName: string);
    { a unit's file; nil when it is not there }
    function AddFile(const FileName: string): TSdCompiledUnit;
    function Added(const FileName: string): Boolean;
    { TSdProject.OtherSourceUnitsBy's units of a file: a file it finds is given to the compile here }
    procedure UsesOf(const FileName: string; Names: TStrings);
    property Includes: TSdIncludeCheck read FIncludes;
  end;

constructor TCompileSources.Create(Builder: TSdBuilder; P: TSdProject; Warnings: TStrings; Utf8,
  Utf8Compiler: Boolean);
var
  K: string;
begin
  inherited Create;
  FBuilder := Builder;
  FProject := P;
  FWarnings := Warnings;
  FUtf8 := Utf8;
  FUtf8Compiler := Utf8Compiler;
  Check := Utf8 and not Utf8Compiler and (P.Platform = spWin32);
  FIncludes := TSdIncludeCheck.Create(P, Utf8, Warnings);
  FIncludes.FindHighLiterals := Check;
  FAdded := TTextMap.Create(256);
  K := FIncludes.Key;
  FModeKey := Format('%d%d%d|%d|%s.%d', [Ord(Utf8), Ord(Utf8Compiler), Ord(Check), SystemEncoding.CodePage,
    IntToHex(TextHash(K), 8), Length(K)]);
end;

destructor TCompileSources.Destroy;
begin
  FAdded.Free;
  FIncludes.Free;
  inherited Destroy;
end;

{ the key of the facts of how FileName goes to the compiler: the compile's, and the stamp of the form the UTF-8
  compiler may get as a copy }
function TCompileSources.ModeKeyOf(const FileName: string): string;
begin
  Result := FModeKey;
  if FUtf8Compiler then Result := Result + '|' + FileStampKey(ChangeFileExt(FileName, '.dfm'));
end;

function TCompileSources.Added(const FileName: string): Boolean;
begin
  Result := FAdded.Has(FileName);
end;

{ the source FileName given to the compile - Code its text in E, Dfm the form the designer has ('' the file's), Held:
  the host holds it (else FileBytes are the file's bytes): into the scratch build when its text is not as the
  compiler must read it (CodePageSource), when the host has unsaved changes of it, or when it has a form the UTF-8
  compiler must get as a copy. U (nil for a held file): what the next compile may take as it is - the facts of how
  it goes to the compiler under Mode (ModeKeyOf, taken before the file was read) }
procedure TCompileSources.Give(const FileName, Code: string; const E: TSdEncoding; const Dfm: string;
  Held: Boolean; const FileBytes, Mode: string; U: TSdCompiledUnit);
var
  Form, Bytes, Key: string;
  Unsaved, High, Whole, Conv: Boolean;
  Found, Warn: TStringList;
begin
  Unsaved := Held and FBuilder.Host.HeldModified(FileName);
  Found := TStringList.Create;
  Warn := TStringList.Create;
  try
    High := Check and ((U <> nil) or not HighText) and HasHighLiteral(Code);
    if High then HighText := True;
    Whole := FIncludes.Check(FileName, Code, E, Found);
    Form := '';
    if FUtf8Compiler then Form := Utf8CompilerForm(FileName, Dfm);
    Conv := CodePageSource(FileName, Code, E, Warn, Bytes, FUtf8);
    { a copy of the file's own text (an unmodified held file's too) keeps its unit while it does not change; a
      held file's key is one no copy of a file has (KeepUnit) }
    Key := '';
    if Conv or Unsaved or (Form <> '') then
    begin
      if not Conv then
        if Held then Bytes := FBuilder.Host.HeldBytes(FileName) else Bytes := FileBytes;
      if Form = '' then Form := Dfm;
      if U <> nil then Key := U.TextKey + '|' + Mode
      else if not Unsaved then Key := '*';
      FBuilder.Scratch.AddUnit(FileName, Bytes, Form, Key);
      Copied := True;
    end;
    FWarnings.AddStrings(Warn);
    if U = nil then Exit;
    U.HighLiteral := High;
    U.SetIncludes(Found);
    U.CopyKey := Key;
    U.Warnings.Assign(Warn);
    { the units it uses, for OtherSourceUnitsBy (a compile of the UTF-8 compiler only) }
    U.UsesKnown := FUtf8Compiler;
    U.UsesNames.Clear;
    if FUtf8Compiler then UsesClauseNames(Code, U.UsesNames);
    if Whole then U.ModeKey := Mode;
  finally
    Warn.Free;
    Found.Free;
  end;
end;

procedure TCompileSources.AddHeld(const FileName: string);
var
  Dfm, Code: string;
  E: TSdEncoding;
begin
  FAdded.Add(FileName, nil);
  if FBuilder.Host.HeldModified(FileName) then Dfm := FBuilder.Host.HeldForm(FileName)
  else Dfm := '';     // '': the form on the disk
  Code := FBuilder.Host.HeldText(FileName, E);
  Give(FileName, Code, E, Dfm, True, '', '', nil);
end;

function TCompileSources.AddFile(const FileName: string): TSdCompiledUnit;
var
  Key, Mode, Raw, Code: string;
  E: TSdEncoding;
begin
  Result := nil;
  Key := SourceTextKey(FileName);
  if Key = '' then Exit;
  Result := FBuilder.Cache.Entry(FileName, Key);
  Mode := ModeKeyOf(FileName);
  if not Result.ModeHolds(Mode) or
    ((Result.CopyKey <> '') and not FBuilder.Scratch.KeepUnit(FileName, Result.CopyKey)) then
  begin
    { read: its facts again, its copy written - the stamps taken first, a change while it is read is the next
      compile's }
    Result.ModeKey := '';
    Code := ReadSourceBytes(FileName, E, Raw);
    Give(FileName, Code, E, '', False, Raw, Mode, Result);
  end
  else
  begin
    { as the compile before learnt it: the include files checked, its warnings, its copy as it is }
    if Check and Result.HighLiteral then HighText := True;
    FIncludes.CheckFiles(Result.Includes);
    FWarnings.AddStrings(Result.Warnings);
    if Result.CopyKey <> '' then Copied := True;
  end;
  FAdded.Add(FileName, Result);
end;

procedure TCompileSources.UsesOf(const FileName: string; Names: TStrings);
var
  Obj: TObject;
  U: TSdCompiledUnit;
begin
  { the project source, a held text: as the host has it }
  if SameText(FileName, FProject.FileName) or FBuilder.Host.Holds(FileName) then
  begin
    UsesClauseNames(FBuilder.SourceOf(FileName), Names);
    Exit;
  end;
  if FAdded.Find(FileName, Obj) then U := TSdCompiledUnit(Obj) else U := AddFile(FileName);
  if (U <> nil) and U.UsesKnown then Names.AddStrings(U.UsesNames)
  else UsesClauseNames(FBuilder.SourceOf(FileName), Names);      // not there: raises
end;

{ ---------------------------------------------------------------- TSdBuildJob }

constructor TSdBuildJob.Create(Builder: TSdBuilder; P: TSdProject);
begin
  inherited Create;
  FBuilder := Builder;
  FProject := P;
  FNotes := TStringList.Create;
end;

destructor TSdBuildJob.Destroy;
begin
  FNotes.Free;
  inherited Destroy;
end;

function TSdBuildJob.Start(out Error, Status: string): Boolean;
var
  ConfigNote: string;
begin
  Result := False;
  Error := '';
  Status := '';
  { Win64: the dcc64 of RAD Studio; Android: D6 Studio's own compiler, in this process }
  FWin64 := FProject.Platform = spWin64;
  if FWin64 then FDcc := Dcc64Exe
  else if FProject.Platform = spAndroid then FDcc := 'Android'
  else FDcc := DelphiBin + 'dcc32.exe';
  if FDcc = '' then
  begin
    Error := 'The target platform is Win64, and ' + RadStudioMissing + ' (Project | Options | Compiler | Target platform).';
    Status := 'no 64-bit compiler.';
    Exit;
  end;
  { the platform of a Win64 project and the build configuration of a project that has configurations of its own
    in the texts of the compile; the configuration also as the first note, which does not bring the messages forward by itself (QuietLines). When the unit output
    folder holds another configuration's units - dcc32's make, which compares only times, would link them as
    they are - every unit is compiled again, and the line, a hint then, says so }
  FConfigText := CompileSuffix(FProject);
  ConfigNote := '';
  FQuietLines := 0;
  if HasBuildConfigs(FProject) then
  begin
    ConfigNote := Format('%s: build configuration %s', [ExtractFileName(FProject.FileName),
      ActiveBuildConfig(FProject)]);
    FQuietLines := 1;
  end;
  if not SyntaxOnly and not Build and BuildConfigStale(FProject) then
  begin
    Build := True;
    ConfigNote := '[Hint] ' + ConfigNote + ' - every unit is compiled again: the units were compiled last ' +
      'under another one';
    FQuietLines := 0;
  end;
  if ConfigNote <> '' then FNotes.Add(ConfigNote);
  FStarted := True;
  Result := True;
end;

{ the icon and the manifest: the visual styles, the DPI awareness, the UTF-8 code page and the execution level of
  a program. A program has one manifest: its own - the manifest of the ModernManUtf8, ModernMan or XPMan it uses
  (in the host's text, saved or not), else one RAD Studio did not write in a .res its source links - or RAD Studio's,
  in the .res of $R *.res. With its own, RAD Studio writes none (it takes its own out): what the options ask for
  that the own one does not declare is said. Utf8: the program runs in UTF-8 - its manifest says so -, and its
  sources go to dcc32 in UTF-8 (CompileTarget); else in the system code page it runs in. Not for Android }
procedure TSdBuildJob.PrepareFiles;
var
  P: TSdProject;
  I: Integer;
  Themes, OwnUtf8, HasOwn: Boolean;
  Dpi, OwnDpi: TSdDpiAwareness;
  Level, OwnLevel: TSdExecutionLevel;
  ProjSrc, Data, Whose, Missing, ResNote, DpiNote, TargetNote, CfgNote, Utf8Exe: string;
begin
  P := FProject;
  P.MakeOutputDirs;
  { an Android program has neither a Windows resource file nor a .cfg: its compiler takes the options itself }
  if P.Platform = spAndroid then Exit;
  P.ManifestOptions(Themes, Dpi, FUtf8, Level);
  ProjSrc := FBuilder.SourceOf(P.FileName);
  HasOwn := False;
  OwnDpi := daUnaware;
  OwnUtf8 := False;
  OwnLevel := elAsInvoker;
  if not P.IsLibrary and not P.IsPackage then
  begin
    I := P.FirstUsedUnitBy(ManifestUnits, FBuilder.FirstNameOf);
    if I >= 0 then
    begin
      HasOwn := True;
      OwnDpi := ManifestUnitDpi[I];
      OwnUtf8 := ManifestUnitUtf8[I];
      OwnLevel := elAsInvoker;
      Whose := Format('the program uses %s, whose manifest', [ManifestUnits[I]]);
    end
    else if P.LinkedManifest(ProjSrc, FBuilder.SourceEncoding(P.FileName), Data) then
    begin
      HasOwn := True;
      ManifestDeclares(Data, OwnDpi, OwnUtf8, OwnLevel);
      Whose := 'the program''s own manifest';
    end;
  end;
  DpiNote := '';
  TargetNote := '';
  if HasOwn then
  begin
    Missing := ManifestMisses(Dpi, FUtf8, Level, OwnDpi, OwnUtf8, OwnLevel);
    if Missing <> '' then
      DpiNote := Format('[Warning] %s: %s is linked - %s is not applied', [ExtractFileName(P.FileName), Whose,
        Missing]);
    { a manifest of UTF-8 whatever Target Windows says: the sources go to dcc32 in UTF-8, and Windows before 10
      1903 ignores the manifest's code page and shows the program's literals beyond ASCII garbled }
    if OwnUtf8 and (P.Platform = spWin32) and (P.TargetWindows <> twWindows10Utf8) then
      TargetNote := Format('[Warning] %s: %s asks for UTF-8 whatever Target Windows (%s) says - on Windows ' +
        'before 10 1903 its text beyond ASCII in code shows garbled', [ExtractFileName(P.FileName), Whose,
        TargetWindowsTexts[P.TargetWindows]]);
    FUtf8 := OwnUtf8;
    Dpi := daUnaware;
    Level := elAsInvoker;
  end
  else if not LinksProjectRes(ProjSrc) then
  begin
    { no $R *.res, no manifest of its own: the program has none, and runs in the system code page }
    if ManifestAsked(Themes, Dpi, FUtf8, Level) then
    begin
      if FUtf8 then Missing := ManifestUnits[0] else Missing := ManifestUnits[1];
      DpiNote := Format('[Warning] %s: the project source does not link its resource file with {$R *.res}, ' +
        'so the program gets no manifest - %s is not applied: add {$R *.res} to the project source, or %s ' +
        'to its uses clause', [ExtractFileName(P.FileName), ManifestSummary(Themes, Dpi, FUtf8, Level), Missing]);
    end;
    FUtf8 := False;
  end;
  EnsureProjectRes(P.FileName, ProjSrc, Themes and not HasOwn, Dpi, FUtf8 and not HasOwn, Level, ResNote);
  { a Win32 program in UTF-8 goes to the UTF-8 compiler when Delphi 6's Bin has it: dcc32 would turn its UTF-8
    text into UTF-16 (resource strings, WideString literals) with the system code page }
  if FUtf8 and not FWin64 then Utf8Exe := Dcc32Utf8Exe else Utf8Exe := '';
  FUtf8Dcc := Utf8Exe <> '';
  if FUtf8Dcc then FDcc := Utf8Exe;
  { a .cfg that cannot be written (read-only, locked): the compile goes on with the one there, and the notes say
    so. It is in the code page of the compiler that reads it }
  CfgNote := '';
  try
    P.WriteCfg('', '', FUtf8Dcc);
  except
    on E: Exception do
      CfgNote := Format('[Warning] %s: the compiler reads the options it had before (%s)',
        [ExtractFileName(ChangeFileExt(P.FileName, '.cfg')), E.Message]);
  end;
  if CfgNote <> '' then FNotes.Add(CfgNote);
  if ResNote <> '' then FNotes.Add(ResNote);
  if DpiNote <> '' then FNotes.Add(DpiNote);
  if TargetNote <> '' then FNotes.Add(TargetNote);
end;

{ The compiler compiles the text the host has and nothing is saved: unsaved files go to the scratch build
  (TSdScratchBuild) - of any project, or a package Install Component fills (a held unit of two projects goes
  into each one's compile); the project's .res with its unsaved resources; so do the sources of the project in a
  Unicode encoding, in the system code page (CodePageSource: Delphi 6 compiles code-page text only; a file with a
  character the code page lacks stays UTF-8, and its line is a line of Warnings). Linker | EXE Description is a
  directive of the compiled copy of the project source, too. FUtf8: the program runs with UTF-8 as its code page -
  every source goes to dcc32 in UTF-8. FUtf8Dcc: the UTF-8 compiler compiles it (Dcc32Utf8Exe) - a unit whose
  text form has text beyond ASCII goes to the scratch build with its form as a binary copy (Utf8CompilerForm),
  and so do the units of the search path in a code page, as UTF-8 copies (OtherSourceUnitsBy). The include files
  of these sources go as they are: one in another encoding is a line of Warnings (TSdIncludeCheck). HighText: a
  Win32 program in UTF-8 that dcc32 compiles has a string literal beyond ASCII, in a source or an include file
  (dcc32 turns such text into UTF-16 wrong). Options: what the code dcc32 makes depends on - a unit compiled from
  a copy under others, or that changed or goes, loses its .dcu (TSdScratchBuild). The files the host does not
  hold are read only when they changed since the compile before (TCompileSources). The result is the project
  file to compile. }
function TSdBuildJob.CompileTarget(Warnings: TStrings; const Options: string; out HighText: Boolean): string;
var
  I: Integer;
  Copied: Boolean;
  Src, Desc, Bytes, Res: string;
  E: TSdEncoding;
  Held, Others: TStringList;
  Sources: TCompileSources;
  P: TSdProject;
  Scratch: TSdScratchBuild;
begin
  P := FProject;
  Scratch := FBuilder.Scratch;
  Scratch.Start(P, FUnitDir, Options);
  Scratch.Utf8Compiler := FUtf8Dcc;
  { a name dcc32 takes (it reads the system code page): the short name when needed }
  Result := ExtractFileName(CompilerPath(P.FileName));
  Copied := False;
  Sources := TCompileSources.Create(FBuilder, P, Warnings, FUtf8, FUtf8Dcc);
  Held := TStringList.Create;
  try
    FBuilder.Host.HeldFiles(Held);
    for I := 0 to Held.Count - 1 do
    begin
      if not FBuilder.CompilerReads(P, Held[I]) then Continue;
      if SameText(Held[I], P.FileName) then
        Copied := Copied or FBuilder.Host.HeldModified(Held[I])
      else if not Sources.Added(Held[I]) then
        Sources.AddHeld(Held[I]);
    end;
    for I := 0 to P.UnitCount - 1 do
      if not Sources.Added(P.Units[I].FileName) then Sources.AddFile(P.Units[I].FileName);
    { the UTF-8 compiler reads every source as UTF-8: the units the program takes from its folder and the search
      path go to it as UTF-8 copies too, when they are in a code page (dcc32 read their text in the system code
      page) - each given as it is found }
    if FUtf8Dcc then
    begin
      Others := TStringList.Create;
      try
        P.OtherSourceUnitsBy(Sources.UsesOf, Others);
        for I := 0 to Others.Count - 1 do
          if not Sources.Added(Others[I]) then Sources.AddFile(Others[I]);
      finally
        Others.Free;
      end;
    end;
    Src := FBuilder.SourceAndEncoding(P.FileName, E);
    if Sources.Check and not Sources.HighText then Sources.HighText := HasHighLiteral(Src);
    Sources.Includes.Check(P.FileName, Src, E);
    HighText := Sources.HighText or Sources.Includes.HighLiterals;
    Copied := Copied or Sources.Copied;
  finally
    Held.Free;
    Sources.Free;
  end;
  if CodePageSource(P.FileName, Src, E, Warnings, Bytes, FUtf8) then
  begin
    Src := Bytes;
    Copied := True;
  end;
  Desc := P.OptStr('Linker', 'ExeDescription', '');
  if (Desc <> '') and not P.IsPackage then
  begin
    DprAddDirective(Src, '{$DESCRIPTION ''' + StringReplace(Desc, '''', '''''', [rfReplaceAll]) + '''}');
    Copied := True;
  end;
  { the project's resources with the host's unsaved ones: its .res beside the copy of the project source, where
    dcc32 looks for its $R *.res first }
  Res := FBuilder.Host.UnsavedRes(P.FileName, Warnings);
  if Res <> '' then
  begin
    Scratch.AddFile(ChangeFileExt(P.FileName, '.res'), Res);
    Copied := True;
  end;
  { a test host: the project's program with the Test Explorer's runner unit, from RAD Studio's resources, in the
    scratch build and in its uses clause, its main block the runner's call }
  if HostDir <> '' then
  begin
    Scratch.LinkUnit(Src, HostDir, TestRunnerUnit, TestRunnerSource);
    DprSetMainBlock(Src, TestRunnerCall);
    Copied := True;
  end
  { the exception reports' units, from RAD Studio's resources, linked into the program }
  else if P.ExceptionReports then
  begin
    Scratch.LinkExceptionReports(P, Src);
    Copied := True;
  end;
  { the files of the compile before that this one does not give go, with their units (Prepare's end) }
  if Copied then Result := CompilerPath(Scratch.Prepare(P, Src))
  else Scratch.DropUnused;
end;

function TSdBuildJob.EventCommands(Event: TSdBuildEvent; Commands: TStrings): Boolean;
var
  I: Integer;
begin
  Commands.Clear;
  if SyntaxOnly or (HostDir <> '') or (ShadowDir <> '') then
  begin
    Result := False;
    Exit;
  end;
  Commands.Text := FProject.BuildEvents(Event);
  for I := 0 to Commands.Count - 1 do Commands[I] := ExpandBuildMacros(FProject, Commands[I]);
  Result := Commands.Count > 0;
end;

function TSdBuildJob.Compile: Boolean;
var
  P: TSdProject;
  Compiler: TSdCompiler;
  Args, Switches, Dir, Exe, Map, RunMap, Archive: string;
  Notes, Commands: TStringList;
  ResOk, HighText, Room, ModuleDebug: Boolean;
  Major, Minor: Word;
  I: Integer;
  M: TCompilerMessage;
  U: TProjectUnit;
begin
  if FProject.Platform = spAndroid then
  begin
    Result := CompileAndroid;
    Exit;
  end;
  P := FProject;
  Compiler := FBuilder.Compiler;
  { Switches: what the code the compiler makes depends on, beside the .cfg's options (a unit compiled from a
    scratch copy under other ones is compiled again: CompileTarget) }
  Switches := '';
  { Run's debug information: TD32, which the compile moves out of the program again - dcc64's too (its types, locals
    and lines) -, and a Win64 program's detailed map besides }
  if ForDebug then
    if P.Platform = spWin64 then Switches := Switches + ' -V -GD -$D+ -$L+'
    else Switches := Switches + ' -V -$D+ -$L+';
  { a test host goes to a folder of its own: the project's program stays as it is }
  if HostDir <> '' then
    Switches := Switches + ' -E"' + CompilerPath(ExcludeTrailingPathDelimiter(HostDir)) + '"';
  { the shadow build: a folder of its own for the program and its units, every unit compiled, its TD32 information
    kept in the program, a detailed map beside it }
  if ShadowDir <> '' then
  begin
    Dir := '"' + CompilerPath(ExcludeTrailingPathDelimiter(ShadowDir)) + '"';
    Switches := Switches + ' -E' + Dir + ' -N' + Dir;
    Build := True;
  end;
  Room := EncRoom and (ForDebug or P.IsPackage or P.IsLibrary) and (HostDir = '') and (ShadowDir = '') and
    not SyntaxOnly and P.EncRoom;
  { a package's or library's room comes with Run's debug information: what the patcher reads of the module }
  ModuleDebug := Room and not ForDebug;
  if ModuleDebug then Switches := Switches + ' -V -$D+ -$L+';
  { a shadow build's .bpl and .dcp there too - a package's own, and those of the group's packages the compiler builds
    again with a program that uses them (their sources on its path): their files beside the running program are loaded
    by it }
  if ShadowDir <> '' then
    Switches := Switches + ' -LE' + Dir + ' -LN' + Dir;
  if SyntaxOnly then
  begin
    { no program: the units become C++ objects in the settings folder (no backslash before the closing quote:
      dcc64 reads \" as a quote that belongs to the argument) }
    FUnitDir := SettingsDir;
    if FWin64 then
    begin
      FUnitDir := FUnitDir + PlatformNames[spWin64] + '\';     // the units of the two compilers apart
      ForceDirectories(FUnitDir);
    end;
    Dir := '"' + CompilerPath(ExcludeTrailingPathDelimiter(FUnitDir)) + '"';
    if FWin64 then
      Switches := Switches + ' -JPHNE -NU' + Dir + ' -NO' + Dir + ' -NH' + Dir
    else
      Switches := Switches + ' -JPHNE -N' + Dir;
  end
  else if ShadowDir <> '' then
    FUnitDir := IncludeTrailingPathDelimiter(ShadowDir)
  else
    FUnitDir := P.UnitOutputDir;
  if Quiet then Args := '-Q' else Args := '';
  if Build then Args := Args + ' -B';
  Args := Args + Switches;
  { the detailed map of the running program or the shadow build: what Edit and Continue's patcher names addresses by
    (not part of Switches: the units' code does not depend on it) }
  if Room or (ShadowDir <> '') then Args := Args + ' -GD';
  Notes := TStringList.Create;
  Commands := TStringList.Create;
  try
    { the project's resource scripts ($R 'x.res' 'x.rc'): Delphi 6's brcc32 compiles the ones whose .res is out
      of date - every one for a Build - before the compiler links them. Their messages come first; an error
      stops the compile, with them in the messages }
    ResOk := True;
    if not SyntaxOnly and (P.ResScriptCount > 0) then
    begin
      FBuilder.Host.Busy(True);
      try
        ResOk := CompileResScripts(P, DelphiBin + 'brcc32.exe', Build, Notes, FBuilder.UnsavedFileBytes);
      finally
        FBuilder.Host.Busy(False);
      end;
    end;
    if not ResOk then
      Result := Compiler.Fail(Notes, FolderArg(P.Dir))
    else
    begin
      Args := Trim(Args + ' "' + CompileTarget(Notes, Switches + '|' + P.CfgText(True, '', FUtf8Dcc),
        HighText) + '"');
      if HighText then
        FBuilder.Host.Note(Format('[Warning] %s: Delphi 6''s Bin has no dcc32u8.exe, the UTF-8 compiler D6 ' +
          'Studio''s Setup puts there - text beyond ASCII in resource strings and WideString literals comes out ' +
          'garbled', [ExtractFileName(P.FileName)]));
      { what the sources dcc32 is given hold that it cannot take: its first messages }
      Compiler.Note(Notes);
      { after the linker, as part of the compile: the program's header as for Windows Vista and later (Project |
        Options | Linker | Modern program header), or with version 5.1 for one whose Target Windows is Windows XP
        (Project | Options | Application); Run's TD32 information into RAD Studio's Debug folder, not into the
        program, unless the project asks for it there (Linker | Include TD32 debug info) }
      if not SyntaxOnly and (ShadowDir = '') then
      begin
        if HostDir <> '' then Exe := HostExe else Exe := P.ExeName;
        P.HeaderVersion(Major, Minor);
        { exception reports: the symbol table of the detailed map the linker wrote beside the program }
        if (HostDir = '') and P.ExceptionReports then Map := ChangeFileExt(Exe, '.map') else Map := '';
        { the build archive keeps that map, and a library's or package's detailed map: their reports' frames are
          named from it later (SdCrashReports) }
        Archive := Map;
        if (HostDir = '') and (P.IsLibrary or P.IsPackage) and (P.OptInt('Linker', 'MapFile', 0) = 3) then
          Archive := ChangeFileExt(Exe, '.map');
        { room for Edit and Continue: the section, and the detailed map kept beside the TD32 information - taken from
          beside the program unless the project asks for a detailed map there }
        if Room then RunMap := ChangeFileExt(Exe, '.map') else RunMap := '';
        Compiler.FinishNextRun(Exe, Major, Minor, (ForDebug or ModuleDebug) and (P.OptInt('Linker', 'DebugInfo', 0) = 0),
          Map, Room, RunMap, Room and (P.OptInt('Linker', 'MapFile', 0) <> 3) and not P.ExceptionReports, Archive);
        QueueEvents;
      end;
      Result := FBuilder.Host.RunCompiler(Self, FDcc, Args, FolderArg(P.Dir));
    end;
  finally
    Commands.Free;
    Notes.Free;
  end;
  for I := 0 to Compiler.MessageCount - 1 do
  begin
    M := Compiler.Messages[I];
    M.FileName := FBuilder.Scratch.RealNames(M.FileName);
    M.Text := FBuilder.Scratch.RealNames(M.Text);
    { a path beyond ASCII comes back in another code page - dcc32 writes the OEM one, the UTF-8 compiler a
      best-fit ASCII one: the project's unit of that file name }
    if (M.FileName <> '') and not FileExistsU(M.FileName) then
    begin
      U := P.FindUnitByName(ChangeFileExt(ExtractFileName(M.FileName), ''));
      if (U <> nil) and SameText(ExtractFileName(U.FileName), ExtractFileName(M.FileName)) then
        M.FileName := U.FileName;
    end;
  end;
end;

{ the program into its ExeName, ProjectName.apk, with the runtime of AndroidRtlDir and the options of
  ReadAndroidOptions; signed by D6 Studio's debug key, made in its settings the first time; the build events around it. The
  compiler reads the
  sources as the IDE holds them - an editor's unsaved text, the designer's form (AndroidSource) }
{ the debug key's file: one per user (%LOCALAPPDATA%\D6Studio\Android\debug.key; the test instance's under D6S_HOME),
  shared by every copy of D6 Studio and d6build and kept over a new installation, as Android Studio's - a key of another
  signature cannot update a program installed on a device. The first time, the key of this copy's settings folder, where
  earlier versions kept it, goes there; without one the build makes the key }
function AndroidDebugKey: string;
var
  Old: string;
begin
  Result := LocalDataDir('Android') + 'debug.key';
  if FileExistsU(Result) then Exit;
  Old := SettingsDir + 'android-debug.key';
  if not ForceDirectoriesU(ExtractFilePath(Result)) then
  begin
    Result := Old;
    Exit;
  end;
  if FileExistsU(Old) then WriteFileU(Result, ReadFileU(Old));
end;

function TSdBuildJob.AndroidOptions(out O: TDroidBuildOptions; Lines: TStrings; Check: Boolean): Boolean;
var
  P: TSdProject;
  Dirs: TStringList;
  Icon: TMemoryStream;
begin
  Result := False;
  P := FProject;
  FillChar(O, SizeOf(O), 0);
  ReadAndroidOptions(P, O);
  O.Sources := AndroidSource;
  O.ProgramFile := P.FileName;
  if Check then O.OutApk := CheckApk else O.OutApk := P.ExeName;
  O.RtlDir := AndroidRtlDir;
  Dirs := TStringList.Create;
  try
    ProjectDirs(P, Dirs);
    O.SearchPath := StringReplace(Trim(Dirs.Text), #13#10, ';', [rfReplaceAll]);
  finally
    Dirs.Free;
  end;
  { the launcher icon: the program's icon of Project | Options | Application }
  Icon := TMemoryStream.Create;
  try
    if P.ReadIcon(Icon) then SetString(O.IconData, PChar(Icon.Memory), Icon.Size);
  finally
    Icon.Free;
  end;
  O.DebugKey := AndroidDebugKey;
  if Check then
  begin
    O.Keystore := '';
    O.Bundle := False;
  end;
  if O.Keystore <> '' then
  begin
    O.Keystore := P.FullPath(O.Keystore);
    if not FBuilder.Host.KeystorePassword(O.Keystore, O.KeystorePassword) then
    begin
      Lines.Add(Format('Fatal: no password for the keystore %s (the environment variable %s)', [O.Keystore,
        KeystorePasswordVar]));
      Exit;
    end;
  end;
  if O.RtlDir = '' then
  begin
    Lines.Add('Fatal: the Android runtime (Delphi 7''s Source\Android) is not installed');
    Exit;
  end;
  Result := True;
end;

function TSdBuildJob.CheckApk: string;
begin
  Result := TempFolder + 'D6StudioCheck\' + ChangeFileExt(ExtractFileName(FProject.FileName), '.apk');
end;

function TSdBuildJob.CheckAndroid(Messages: TStrings; out Summary: string): Boolean;
var
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  Lines: TStringList;
begin
  Result := False;
  Summary := '';
  Lines := TStringList.Create;
  try
    if not AndroidOptions(O, Lines, True) then
    begin
      Messages.Add('fatal'#9#9'0'#9'0'#9 + Copy(Lines[0], Length('Fatal: ') + 1, MaxInt));
      Exit;
    end;
  finally
    Lines.Free;
  end;
  ForceDirectories(ExtractFilePath(O.OutApk));
  R := DroidBuild(O);
  Result := R.Ok;
  if Result then
    Summary := Format('%s compiled: classes.dex %d bytes, package %d bytes', [ExtractFileName(FProject.FileName),
      R.DexSize, R.ApkSize])
  else
  begin
    if R.ErrorFile <> '' then
      Messages.Add(Format('error'#9'%s'#9'%d'#9'0'#9'%s', [R.ErrorFile, R.ErrorLine, R.ErrorText]))
    else
      Messages.Add('fatal'#9#9'0'#9'0'#9 + R.ErrorText);
    Summary := ExtractFileName(FProject.FileName) + ' failed to compile';
  end;
end;

function TSdBuildJob.CompileAndroid: Boolean;
var
  P: TSdProject;
  O: TDroidBuildOptions;
  Lines: TStringList;
begin
  P := FProject;
  Lines := TStringList.Create;
  try
    if not AndroidOptions(O, Lines, False) then
    begin
      Result := FBuilder.Compiler.Fail(Lines, FolderArg(P.Dir));
      Exit;
    end;
    O.Progress := AndroidProgress;
    FDroid := O;
    FDroidLines := Lines;
    { the build events (Project | Options | Build Events) around the compile, in its dialog; then AfterBuild }
    if FormReload = nil then QueueEvents;
    if Assigned(AfterBuild) then FBuilder.Compiler.ThenNextRun(AfterBuild);
    try
      Result := FBuilder.Host.RunCompiler(Self, '', '', FolderArg(P.Dir), AndroidWork);
    finally
      FDroidLines := nil;
    end;
  finally
    Lines.Free;
  end;
end;

function TSdBuildJob.AndroidProgress(const FileName: string; Line, TotalLines: Integer): Boolean;
begin
  Result := FBuilder.Compiler.Reached(FileName, Line, TotalLines);
end;

procedure TSdBuildJob.QueueEvents;
var
  Event: TSdBuildEvent;
  Commands: TStringList;
begin
  Commands := TStringList.Create;
  try
    for Event := Low(TSdBuildEvent) to High(TSdBuildEvent) do
      if EventCommands(Event, Commands) then FBuilder.Compiler.CommandsNextRun(Event, Commands, FolderArg(FProject.Dir));
  finally
    Commands.Free;
  end;
end;

function TSdBuildJob.AndroidWork: Boolean;
var
  R: TDroidBuildResult;
  Dir, Summary: string;
begin
  Dir := FolderArg(FProject.Dir);
  if FormReload <> nil then R := DroidFormReload(FDroid, FormReload.Forms, FormReload.Why)
  else R := DroidBuild(FDroid);
  if not R.Ok then
  begin
    if R.ErrorFile <> '' then
      FDroidLines.Add(Format('%s(%d) Error: %s', [R.ErrorFile, R.ErrorLine, R.ErrorText]))
    else
      FDroidLines.Add('Fatal: ' + R.ErrorText);
    Result := FBuilder.Compiler.Report(FDroidLines, Dir, False, '');
  end
  else if FormReload <> nil then
  begin
    if FormReload.Why <> '' then
      Summary := Format('%s: the form changes need a new Run - %s', [ExtractFileName(FProject.FileName), FormReload.Why])
    else if FormReload.Forms = 0 then
      Summary := Format('%s: no form changes', [ExtractFileName(FProject.FileName)])
    else
      Summary := Format('%s: %s changed, %s %d bytes', [ExtractFileName(FProject.FileName),
        CountText(FormReload.Forms, 'form'), ExtractFileName(DroidReloadDexFile(FDroid.OutApk)), R.DexSize]);
    Result := FBuilder.Compiler.Report(FDroidLines, Dir, True, Summary);
  end
  else
  begin
    Summary := Format('%s: classes.dex %d bytes, %s %d bytes', [ExtractFileName(FProject.FileName), R.DexSize,
      ExtractFileName(FDroid.OutApk), R.ApkSize]);
    if FDroid.Bundle then
    begin
      Summary := Summary + Format(', %s %d bytes', [ExtractFileName(DroidBundleFile(FDroid.OutApk)), R.BundleSize]);
      if FDroid.Debuggable then
        FDroidLines.Add('Warning: the App Bundle is debuggable, which Google Play refuses: turn Debuggable off ' +
          '(Project | Options | Android) for a release');
      if FDroid.Keystore = '' then
        FDroidLines.Add('Warning: the App Bundle is signed with the debug key: give a keystore (Project | Options | ' +
          'Android) to sign it with an upload key');
    end;
    Result := FBuilder.Compiler.Report(FDroidLines, Dir, True, Summary);
  end;
end;

function TSdBuildJob.AndroidSource(const FileName: string; out Text: string): Boolean;
var
  Pas: string;
begin
  Text := '';
  if SameText(ExtractFileExt(FileName), '.dfm') then
  begin
    Pas := ChangeFileExt(FileName, '.pas');
    if FBuilder.Host.Holds(Pas) then Text := FBuilder.Host.HeldForm(Pas);
    Result := Text <> '';
  end
  else
  begin
    Result := FBuilder.Host.Holds(FileName) and FBuilder.Host.HeldModified(FileName);
    if Result then Text := FBuilder.Host.HeldBytes(FileName);
  end;
end;

procedure TSdBuildJob.Finish(Succeeded: Boolean);
begin
  if not FStarted then Exit;
  FStarted := False;
  { a shadow build's units stay in its folder - the patcher takes the units it compiled from them -, the scratch
    copies' records named after no folder (the next compile of the project builds those copies again) }
  if ShadowDir <> '' then FBuilder.Scratch.Finish('')
  else FBuilder.Scratch.Finish(FUnitDir);
  { the units are the active build configuration's now }
  if Succeeded and not SyntaxOnly and (ShadowDir = '') then BuildConfigBuilt(FProject);
end;

end.
