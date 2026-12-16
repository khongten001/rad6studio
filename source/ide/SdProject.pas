{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdProject;

{ D6 Studio - project model (.dpr / .dof / .cfg) and the compiler driver (dcc32 of Delphi 6,
  dcc64 of RAD Studio for the Win64 target). }

interface

uses SdTarget,
  SdCompat,
  Windows, SysUtils, Classes, IniFiles, Contnrs, Forms, SdEncoding, SdHash, SdFileNames;

type
  { the target platform of a project: Win32 is built by Delphi 6's dcc32, Win64 by the dcc64 of
    an installed RAD Studio }
  TSdPlatform = (spWin32, spWin64, spAndroid);
  { what the manifest of a program declares about the screen's DPI (Project | Options |
    Application | DPI awareness); unaware
    declares nothing - Windows scales the program, as without the option }
  TSdDpiAwareness = (daUnaware, daSystemAware, daPerMonitor, daPerMonitorV2);
  { the rights a program asks Windows for when it starts (Project | Options | Application |
    Execution level): the rights of the user who starts it, the highest that user can have, an
    administrator's - the manifest's requestedExecutionLevel }
  TSdExecutionLevel = (elAsInvoker, elHighestAvailable, elRequireAdministrator);
  { the Windows a Win32 program is built for (Project | Options | Application | Target Windows):
    Windows 10 1903 or later with UTF-8 as its code page, Windows Vista or later in the system
    code page, Windows XP or later in the system code page with a program header of version 5.1 }
  TSdTargetWindows = (twWindows10Utf8, twVista, twWindowsXP);
  { the commands of Project | Options | Build Events: before the compiler, after a program built }
  TSdBuildEvent = (bePreBuild, bePostBuild);

  TProjectUnit = class
  public
    Name: string;        // unit name
    FileName: string;    // full path of the .pas file
    FormName: string;    // '' when the unit has no form
    function HasForm: Boolean;
    function FormFileName: string;
  end;

  { a resource script of the project source - a $R directive with two names (SdFormSrc.
    DprGetResScripts): the script, FileName, that the IDE compiles with Delphi 6's brcc32 into
    ResFileName, the .res the compiler links. Name is the script's file name, as the Project
    Manager shows it; FormName stays empty }
  TProjectResScript = class(TProjectUnit)
  public
    ResFileName: string;     // full path of the .res
    RelRes, RelRc: string;   // the two names as the directive writes them
  end;

  { the text of a file as the IDE has it (an open editor's, else the file's); raises when there
    is none }
  TSdSourceFunc = function(const FileName: string): string of object;
  { the bytes of a file as Save would write them, when an editor has it with unsaved changes
    (True); False: the file on the disk is the one to take }
  TSdUnsavedFunc = function(const FileName: string; out Bytes: string): Boolean of object;
  { the units the uses clauses of a file name (UsesClauseNames), as the IDE has its text; raises when it
    has none }
  TSdUsesFunc = procedure(const FileName: string; Names: TStrings) of object;
  { the index of the first of Names that the text of a file names as a word of its own (FirstNamedWord), as
    the IDE has the text; -1: none, or no text }
  TSdFirstNameFunc = function(const FileName: string; const Names: array of string): Integer of object;

  TSdProject = class
  private
    FFileName: string;
    FRenamedFrom: string;                    // the file before a Rename the next SaveOptions completes
    FUnits: TObjectList;
    FUnitFiles, FUnitNames: TTextMap;        // FUnits by file and by name (the first of each): FindUnit, FindUnitByName
    FDof: TMemIniFile;
    FIdeFile: string;                        // a C++Builder project's [IDEOPTIONS] in a scratch file FDof reads
    FOptionsModified: Boolean;               // FDof changed since it was read or written (OptionsChanged)
    FNewIcon: TMemoryStream;                 // an icon for the .res, not written yet (IconChanged); nil none
    FIconChanges: Integer;                   // ... counted: IconKey
    FVersionPending: Boolean;                // the version options changed, the .res not yet (VersionChanged)
    FLibPrefix, FLibSuffix: string;          // {$LIBPREFIX}/{$LIBSUFFIX} of a package
    FDescription: string;                    // {$DESCRIPTION} of a package
    FRunOnly: Boolean;                       // {$RUNONLY}
    FLibrary: Boolean;                       // the source starts with "library"
    FUsesClx: Boolean;                       // the source uses a unit of Delphi 6's CLX or requires a CLX package
    FCpp: Boolean;                           // a C++Builder project (.bpr)
    FCppExe: string;                         // the .bpr's PROJECT macro: the program it links
    FCppPlatform: TSdPlatform;               // a C++Builder project's target platform: its PLATFORM macro
    FRequires: TStringList;                  // the requires clause of a package
    FResScripts: TObjectList;                // TProjectResScript: the resource scripts
    function GetUnit(Index: Integer): TProjectUnit;
    function GetResScript(Index: Integer): TProjectResScript;
    function GetDir: string;
    function GetName: string;
    { a C++Builder project (.bpr): its FILELIST, RESFILES and the macros the build needs }
{$IFDEF RAD6}
    procedure ParseBpr(const AFileName: string);
    { a C++Builder project's options that the .bpr keeps as an INI text: its [IDEOPTIONS] block -
      the version information, the run parameters, the debugging folders - into FDof (a scratch
      file, TextWithIdeOptions writes it back) }
    procedure LoadIdeOptions;
    function TextWithIdeOptions(const Text: string): string;
    procedure WriteIdeOptions;
{$ENDIF}
    { a folder option of Directories/Conditionals as the compiler needs it: $(DELPHI), $(NAME)
      ... expanded (Delphi expands them when it writes the .cfg; dcc32 does not know them) }
    function DirOpt(const Key: string): string;
    { the .dof read (the default options for a project without one); nothing modified, nothing pending }
    procedure ReadOptions;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Load(const AFileName: string);
    { under another name in memory (Delphi 6's IOTAModule.FileName of a project): nothing written - the
      options go to the new .dof with the next SaveOptions, which copies the old .res there as well }
    procedure Rename(const AFileName: string);
    { the default options instead of a project (Project Options without a project, Install
      Packages): saved as D6 Studio's defproj.dof }
    procedure LoadDefaults;
    function IsDefaults: Boolean;
    { Project Options | Default: these options become the default ones of new projects }
    procedure SaveAsDefaults;
    { the units and resource scripts of the project source - Source: the editor's text of it, in
      its encoding E (a code page's text is its bytes); the file names become D6 Studio's text }
    procedure ParseSource(const Source: string; const E: TSdEncoding);
    { the .dof (safely: the old one stays when the write fails), the .cfg and what the .res waits for
      (WriteResChanges); the options are not modified afterwards. SaveOptions, SaveAsDefaults and
      WriteCfg raise EInOutError (the file and the reason) when a file cannot be written - nothing is
      lost silently }
    procedure SaveOptions;
    { the options were changed in memory (Project Options, Run Parameters, the build configurations,
      an expert): the project is modified, as Delphi 6's - Save writes them, closing asks about them,
      a compile takes them as they are. The default options are no project's: written at once }
    procedure OptionsChanged;
    { a record the IDE keeps in the .dof to follow the files on the disk (the version the .res has, the
      configuration a folder's units were built with): written at once while the options are not
      modified, else with them - never options the user has not saved. Raises EInOutError }
    procedure RecordChanged;
    { the options as the .dof on the disk has them again, the changes let go (a project closed without
      saving them); the .cfg follows when a compile wrote it from them }
    procedure DiscardOptions;
    { Project Options' icon and version information: the .res takes them with the options
      (SaveOptions) or at a compile (WriteResChanges), as Delphi 6 writes it }
    procedure IconChanged(Ico: TStream);
    procedure VersionChanged;
    procedure WriteResChanges;
    { the project's icon as an .ico file into Ico: the one not written yet (IconChanged), else MAINICON
      of its .res; False: none. IconKey changes with it }
    function ReadIcon(Ico: TStream): Boolean;
    function IconKey: string;
    { all the options as one text: what tells whether a dialog changed them }
    function OptionsText: string;
    property OptionsModified: Boolean read FOptionsModified;
    property VersionPending: Boolean read FVersionPending;
    { the options or the resources changed since they were last written: the .dof, the icon or the
      version information in the .res }
    function OptionsNeedSave: Boolean;
    { the options for dcc32 in <project>.cfg; a scratch build (TSdScratchBuild) writes its own
      (CfgFile) with an explicit output folder and ExtraDirs searched for include files and
      resources first. A .cfg that already says this is not written again (it may be read-only).
      Utf8: for the UTF-8 compiler (Dcc32Utf8Exe), which reads it as UTF-8; else it is in the
      system code page }
    procedure WriteCfg(const CfgFile: string = ''; const ExtraDirs: string = ''; Utf8: Boolean = False);
    { the bytes WriteCfg writes - Scratch: a scratch build's (CfgFile given) }
    function CfgText(Scratch: Boolean; const ExtraDirs: string; Utf8: Boolean): string;
    function UnitCount: Integer;
    function FindUnit(const AFileName: string): TProjectUnit;
    function FindUnitByName(const AName: string): TProjectUnit;
    { AFileName is the project's source or one of its units }
    function Owns(const AFileName: string): Boolean;
    { the resource scripts of the source last parsed, in their order; the one of a .rc, nil none }
    function ResScriptCount: Integer;
    function FindResScript(const AFileName: string): TProjectResScript;
    function ExeName: string;                // the program, library or package (.bpl) the compiler makes
    function TargetExt: string;              // ... the extension of a program or library (no dot)
    function IsLibrary: Boolean;             // of the source last parsed (Load, ParseSource)
    function IsPackage: Boolean;             // a .dpk
    { a CLX project (of the source last parsed): its uses clause names a unit of Delphi 6's CLX (DelphiClxDir), or
      it requires one of Delphi 6's CLX packages }
    function UsesClx: Boolean;
    function IsCpp: Boolean;                 // a C++Builder project (.bpr)
{$IFDEF RAD6}
    { a form unit added to the .bpr (OBJFILES, RESDEPEN, FILELIST); the units
      are read again }
    procedure AddCppUnit(const UnitName, FormName: string);
    { a file already in the project's folder tree (its name relative to the
      .bpr) added the same way }
    procedure AddCppFile(const RelFile, UnitName, FormName: string);
    { a unit taken out of the .bpr (OBJFILES, RESDEPEN, FILELIST); the file
      stays, the units are read again }
    procedure RemoveCppFile(const RelFile: string);
    { a resource script (.res, its .rc beside it) in the .bpr's RESFILES and
      FILELIST }
    procedure AddCppRes(const RelRes: string);
    procedure RemoveCppRes(const RelRes: string);
    { a macro of the .bpr (INCLUDEPATH, LIBPATH, USERDEFINES ...), and it set:
      the file is written and the units read again }
    function CppMacro(const Name: string): string;
    procedure SetCppMacro(const Name, Value: string);
{$ENDIF}
    function IsRunOnly: Boolean;             // a package with {$RUNONLY}: cannot be installed
    function IsDesignPackage: Boolean;       // a Win32 package: the IDE can install it (a Win64 build never is one)
    { the folders of a package's .bpl and .dcp: the options (Directories), else Delphi 6's
      (Tools | Environment Options | Library: Projects\Bpl) }
    function PackageOutputDir: string;
    function DcpOutputDir: string;
    { the .dcp of a required package where the compiler looks for it (the .dcp folder, the
      project's folder and search path, the library path); '' when it is in none of them }
    function FindDcp(const Package: string): string;
    function UsesThemes: Boolean;            // Project | Options | Application: runtime themes
    { the unit is named in the project source or one of its units; Source gives a file's text -
      the editor's where it has the file (unsaved changes count); nil: the files on disk }
    function UsesUnit(const UnitName: string; Source: TSdSourceFunc = nil): Boolean;
    { the first of Names (in their order) that the project source or one of its units names, each
      file read once (Source as for UsesUnit); -1: none of them }
    function FirstUsedUnit(const Names: array of string; Source: TSdSourceFunc = nil): Integer;
    { ... each file's first name given by FirstName (a cache of them: TSdCompiledUnit) }
    function FirstUsedUnitBy(const Names: array of string; FirstName: TSdFirstNameFunc): Integer;
    function Platform: TSdPlatform;          // Project | Options | Compiler: target platform
    procedure SetPlatform(Value: TSdPlatform);
    { the platform after the project's name where the IDE names it - its title bar, the Project Manager, the
      compile's texts: ' [Win64]' for a Win64 project, '' for a Win32 one }
    function PlatformTag: string;
    { Project | Options | Application: DPI awareness, as it is set (a library or a package has
      it set but gets no manifest) }
    function DpiAwareness: TSdDpiAwareness;
    procedure SetDpiAwareness(Value: TSdDpiAwareness);
    { Project | Options | Application: Execution level, as it is set (a library or a package has it
      set but gets none); as invoker by default }
    function ExecutionLevel: TSdExecutionLevel;
    procedure SetExecutionLevel(Value: TSdExecutionLevel);
    { what D6 Studio's manifest for the project asks for (Project | Options | Application): the
      visual styles, the DPI awareness, UTF-8 as the code page, the execution level - a library or
      a package runs in its host's process: none of them }
    procedure ManifestOptions(out Themes: Boolean; out Dpi: TSdDpiAwareness; out Utf8: Boolean;
      out Level: TSdExecutionLevel);
    { the file a $R of the project source names (Name: the editor's text, in E): * the project's
      name, .res when it has no extension, from the project's folder }
    function ResPath(const Name: string; const E: TSdEncoding): string;
    { the program's own manifest: the first manifest D6 Studio did not write in a .res the project
      source links (Source: the editor's text, in E) - its own .res ($R *.res), a resource
      script's, a file of its own -; False when none of them holds one }
    function LinkedManifest(const Source: string; const E: TSdEncoding; out Data: string): Boolean;
    { Project | Options | Application: Target Windows, as it is set (a Win64 program, a library or
      a package has it set, and it does nothing there). The .dof keeps it as two keys, Utf8CodePage
      and WindowsXP. A project D6 Studio makes has Utf8CodePage (InitNewProject: Windows 10 1903 or
      later by default); a .dof without it is Delphi 6's, built in the system code page as Delphi 6
      builds it }
    function TargetWindows: TSdTargetWindows;
    procedure SetTargetWindows(Value: TSdTargetWindows);
    { a project D6 Studio has just made: Utf8CodePage written into its .dof and saved - the default
      options' value, else Utf8Default -, as TargetWindows takes a .dof without it for Delphi 6's;
      EInOutError as SaveOptions }
    procedure InitNewProject;
    { Project | Options | Application: the program runs with UTF-8 as its code page - its manifest
      says so (Windows 10 1903 on) and dcc32 compiles its sources as UTF-8: Target Windows is
      Windows 10 1903 or later, a new project's default; a Win32 program only (a library or a
      package runs in its host's code page) }
    function Utf8CodePage: Boolean;
    { Project | Options | Linker: the program's PE header as for Windows Vista and later - version
      6.0, DEP, ASLR, terminal-server aware (SdPEHeader); on by default; a Win32 program only }
    function ModernHeader: Boolean;
    { the version the compile writes into the program's PE header (SdPEHeader.ModernizeHeader): 6.0 with
      ModernHeader, 5.1 with it for Windows XP; 0.0 without it - the header stays the linker's, 4.0 }
    procedure HeaderVersion(out Major, Minor: Word);
    { Project | Options | Compiler | Debugging: the debugger sets System.ReportMemoryLeaksOnShutdown in
      every module of the program, and FastMM4's leak report goes to the Memory Leaks view; on by default }
    function ReportMemoryLeaks: Boolean;
    { Project | Options | Linker: exception reports - the compile links their units into the program
      (TSdScratchBuild.LinkExceptionReports); off by default; a program only (Win32 or Win64), not a library or package }
    function ExceptionReports: Boolean;
    { Project | Options | Linker: room for Edit and Continue - a Run's compile of a program, any compile of a package or
      library, adds the empty section SdDbgPatch.PatchRoomName of PatchRoomSize bytes to the module and keeps its detailed
      map beside its TD32 information (DebugMapFile); on by default, off in a Release configuration; Win32 only }
    function EncRoom: Boolean;
    { Project | Options | Application: Target Windows is Windows XP or later - the modern header
      gets version 5.1 instead of 6.0; a Win32 program only }
    function WindowsXP: Boolean;
    { the folders of the program and of the units; for Win64 the subfolder Win64 of the options'
      folders (the units of the two compilers must not meet) }
    function OutputDir: string;
    function UnitOutputDir: string;          // '' = each unit next to its source (Win32 only)
    procedure MakeOutputDirs;                // dcc64 does not create them
    function SearchPathList: string;
    { the folders dcc32 looks for units in after the project's folder - the -U of the .cfg: the
      search path, a package's .dcp folder, Use Debug DCUs' folder, the library path (';' between
      them, relative ones from the project's folder) }
    function UnitSearchPath: string;
    { Win64: the unit scope names dcc64 gets (-NS): Directories/Conditionals | Unit scope names, else Environment
      Options | Library's (TSdEnvOptions.Win64Option(woScopes)) }
    function UnitScopes: string;
    { the source files dcc32 may compile for the project beyond its own units: the units its
      sources use - and theirs in turn - found as <name>.pas in the project's folder or along
      UnitSearchPath, dcc32's order (a unit found nowhere is a DCU's: Delphi's Lib). Source gives
      a file's text, the editor's or the file's; Files gets their full names }
    procedure OtherSourceUnits(Source: TSdSourceFunc; Files: TStrings);
    { ... each file's units given by UsesOf (a cache of them: TSdCompiledUnit); each folder listed once
      (Folders: the compile's listings, nil: a listing of its own) }
    procedure OtherSourceUnitsBy(UsesOf: TSdUsesFunc; Files: TStrings; Folders: TSdFolderFiles = nil);
    function FullPath(const Path: string): string;   // a path of the options or the source: from the project folder
    { option access (kept in the Delphi 6 .dof layout) }
    function OptStr(const Section, Key, Default: string): string;
    function OptInt(const Section, Key: string; Default: Integer): Integer;
    { the conditional defines of Directories/Conditionals, a line each (trimmed, no empty one) }
    function Conditionals: string;
    { Define among the conditional defines, the options changed (OptionsChanged); False when it was there
      already }
    function AddConditional(const Define: string): Boolean;
    procedure SetOptStr(const Section, Key, Value: string);
    procedure SetOptInt(const Section, Key: string; Value: Integer);
    { the commands of a build event, a line each ('' none) - the project's own: the default options neither give nor
      take them }
    function BuildEvents(Event: TSdBuildEvent): string;
    procedure SetBuildEvents(Event: TSdBuildEvent; const Commands: string);
    property FileName: string read FFileName;
    property Dir: string read GetDir;
    property Name: string read GetName;
    property Units[Index: Integer]: TProjectUnit read GetUnit;
    property ResScripts[Index: Integer]: TProjectResScript read GetResScript;
    property Dof: TMemIniFile read FDof;               // the options file (history lists ...)
    property Requires: TStringList read FRequires;     // the packages a package requires
    property Description: string read FDescription;    // of a package
  end;

  { a warning of Project Options | Compiler Messages: its key in the .dof [Compiler] section, its
    identifier for the compiler ($WARN, -w-), its text in the list }
  TCompilerWarning = record
    Key, Ident, Text: string;
  end;

  TMsgKind = (mkInfo, mkHint, mkWarning, mkError, mkFatal);

  TCompilerMessage = class
  public
    Kind: TMsgKind;
    FileName: string;
    Line: Integer;
    Column: Integer;    // 0: none (the compiler's); an expert's message may name one
    Text: string;       // the display line, Delphi style
    { listed in Messages: a hint, warning or error, or a line of a build event's - not the compiler's other lines
      (its banner, its summary) }
    Listed: Boolean;
  end;

  TCompileOutputEvent = procedure(const Line: string) of object;
  { the compiler reached Line of FileName; TotalLines = lines compiled so far in all files }
  TCompileProgressEvent = procedure(const FileName: string; Line, TotalLines: Integer) of object;
  { a compile made in this process (the Android compiler); True: it succeeded }
  TCompileWork = function: Boolean of object;
  { a step after the compile (an Android program deployed): Action as the Compiling dialog's label, What its text }
  TCompileStageEvent = procedure(const Action, What: string) of object;

  TSdCompiler = class
  private
    FMessages: TObjectList;
    FErrors, FWarnings, FHints: Integer;
    FSummary: string;
    FExitCode: Cardinal;
    FOnOutput: TCompileOutputEvent;
    FOnProgress: TCompileProgressEvent;
    FOnStage: TCompileStageEvent;
    FThenRun: TCompileWork;        // ThenNextRun's step
    FRunning: Boolean;
    FCancelled: Boolean;
    FProcess: THandle;
    FLineCounts: TStringList;      // file name -> highest line reported so far (sorted)
    FTotalLines: Integer;
    FNotes: TStringList;           // Note
    FRawOutput: TStringList;       // what the compiler wrote, line by line
    FNames: TTextMap;              // a file name of a message -> its index in FFullNames (FullName) ...
    FFullNames: TStringList;       // ... the full name it was found as, in the Run
    FDirs: TStringList;            // the Run's search path folders, with '\' (nil until a name needs them) ...
    FFolders: TSdFolderFiles;      // ... and their files
    FFinishExe: string;            // FinishNextRun: the program ('' none) ...
    FFinishMajor, FFinishMinor: Word;   // ... its header's version (0: the header stays)
    FFinishMoveDebug: Boolean;     // ... Run's debug information moved out
    FFinishMap: string;            // ... the detailed map whose symbol table it gets ('' none)
    FFinishRoom: Boolean;          // ... the room for Edit and Continue added
    FFinishRunMap: string;         // ... the detailed map kept as its DebugMapFile ('' none) ...
    FFinishDropMap: Boolean;       // ... and taken from beside it
    FFinishArchive: string;        // ... the detailed map the build archive keeps ('' none)
    FEventCommands: array[TSdBuildEvent] of string;   // CommandsNextRun: each build event's commands, a line each ...
    FEventDir: string;                 // ... and their folder
    FJob: THandle;                 // the job of the command RunCommands runs (0 none)
    function GetMessage(Index: Integer): TCompilerMessage;
    { Listed: a line of a build event's, shown in Messages whatever it is }
    procedure ParseLine(const Line, WorkDir, SearchPath: string; Listed: Boolean = False);
    { one command line through the command processor, its output a line of Lines each; False when it cannot start }
    function RunCommand(const CmdLine, WorkDir: string; Lines: TStrings; out Code: Cardinal): Boolean;
    function RunEvent(Event: TSdBuildEvent; const Commands, SearchPath: string): Boolean;
    function FullName(const FileName, WorkDir, SearchPath: string): string;
    procedure Reset;
    procedure Progress(const Segment: string);
  public
    constructor Create;
    destructor Destroy; override;
    { without -Q in Args dcc32 reports its position continuously (OnProgress) }
    function Run(const Dcc32, Args, WorkDir, SearchPath: string): Boolean;
    { the next Run only: when it succeeds, FinishProgram(Exe, Major, Minor, MoveDebug, SymbolMap, Room, RunMap,
      DropMap, ArchiveMap) before it returns - part of the compile, so the progress dialog stays until the program is
      finished }
    procedure FinishNextRun(const Exe: string; Major, Minor: Word; MoveDebug: Boolean; const SymbolMap: string;
      Room: Boolean = False; const RunMap: string = ''; DropMap: Boolean = False; const ArchiveMap: string = '');
    { what D6 Studio found about the sources it gives dcc32: Lines (as dcc32 writes its
      messages, with full file names) are the first messages of the next Run }
    procedure Note(Lines: TStrings);
    { the messages of a compile that failed before the compiler ran (a resource script, say):
      the notes of Note, then Lines - both as dcc32 writes its messages; False }
    function Fail(Lines: TStrings; const WorkDir: string): Boolean;
    { the messages of a compile made in this process (the Android compiler): the notes of Note, then Lines - as
      dcc32 writes its messages -, its Summary; Ok }
    function Report(Lines: TStrings; const WorkDir: string; Ok: Boolean; const ASummary: string): Boolean;
    { the commands of a build event (Title: 'Pre-build', 'Post-build'), one after another, each through the
      command processor in WorkDir: the command and what it writes go to Lines as the compiler writes its messages -
      a tool's line in MSBuild's form ("file(12): error X1: text") as the compiler's -, each with a non-nil object:
      a line Messages lists. The first command that ends with an exit code other than 0, or that cannot start, ends
      them with a fatal error of Lines; False then, or when Cancel stopped them. The application's messages are
      handled meanwhile, as in Run }
    function RunCommands(const Title: string; Commands: TStrings; const WorkDir: string; Lines: TStrings): Boolean;
    { the next Run only, as part of the compile (in its dialog, which Cancel ends): RunCommands of Event's Commands in
      WorkDir - the pre-build ones before the compiler, the post-build ones when it succeeded, after the program is
      finished; their lines are its messages, and a command that fails fails it. A Fail drops them }
    procedure CommandsNextRun(Event: TSdBuildEvent; Commands: TStrings; const WorkDir: string);
    { a compile made in this process, Running as Run's: Work tells its position through Reached, its messages
      through Report }
    function RunWork(Work: TCompileWork): Boolean;
    { the next RunWork only: Work after the work and its post-build commands succeeded, in the same run (an Android
      program deployed) }
    procedure ThenNextRun(Work: TCompileWork);
    { RunWork's position, to OnProgress, the application's messages handled meanwhile; False: Cancel asks it to stop }
    function Reached(const FileName: string; Line, TotalLines: Integer): Boolean;
    { a step of RunWork's after the compile, to OnStage, the application's messages handled; False: Cancel asks it
      to stop }
    function Stage(const Action, What: string): Boolean;
    { Lines (as dcc32 writes its messages) after the messages there are: RunWork's steps after its Report }
    procedure Append(Lines: TStrings; const WorkDir: string);
    procedure Cancel;              // stops a running compilation, or a build event's command
    function MessageCount: Integer;
    property Messages[Index: Integer]: TCompilerMessage read GetMessage;
    property Errors: Integer read FErrors;
    property Warnings: Integer read FWarnings;
    property Hints: Integer read FHints;
    property Summary: string read FSummary;
    property Running: Boolean read FRunning;
    property Cancelled: Boolean read FCancelled;
    property TotalLines: Integer read FTotalLines;
    { everything the last Run wrote, the lines as they came - a C++Builder make's output is
      read by the IDE's own parser, not by ParseLine }
    function RawOutput: string;
    property OnOutput: TCompileOutputEvent read FOnOutput write FOnOutput;
    property OnStage: TCompileStageEvent read FOnStage write FOnStage;
    property OnProgress: TCompileProgressEvent read FOnProgress write FOnProgress;
  end;

  { a file of a scratch build (TSdScratchBuild): the copy of a real file, kept from compile to compile }
  TSdScratchFile = class
  public
    RealName, ScratchName: string;
    { what the copy holds: SavedKey '' an editor's unsaved text or a file of D6 Studio's for one compile, else
      the real file's own text as of SavedKey (what the caller made it from: its stamp ...) }
    SavedKey: string;
    Hash: Cardinal;                      // the bytes written (TextHash) and their number ...
    Size: Integer;
    Stamp: string;                       // ... and the copy's stamp after the write (FileStampKey)
    Present: Boolean;                    // the copy is on the disk as written
    Used: Boolean;                       // the compile under way gives it to the compiler
    { a unit compiled from the copy of its saved text: its .dcu in UnitDir, the unit folder of that compile
      ('' beside the copy), is the copy's while it has the stamp DcuStamp it had after that compile; Options:
      what that compile's code depended on (TSdScratchBuild.Start) }
    Compiled: Boolean;
    UnitDir, DcuStamp, Options: string;
  end;

  { a project's scratch folder and its files (TSdScratchBuild) }
  TSdScratchProject = class
  public
    ProjectFile: string;
    Dir: string;                         // the folder, with its backslash, while a compile uses it ...
    IdleDir: string;                     // ... its name between the compiles
    Files: TObjectList;                  // TSdScratchFile
    ByReal, ByScratch: TTextMap;         // Files by the real file's name and by the copy's (nil: none any more)
    constructor Create(const AProjectFile, ADir: string);
    destructor Destroy; override;
    { the folder ADir from now on, no file known in it }
    procedure Reset(const ADir: string);
  end;

  { Delphi compiles what the editor shows, not what is on disk, and does not save first. A
    project with unsaved files is therefore compiled from a scratch folder: the unsaved units
    with their forms, a copy of the project source whose "in" paths point at them and the
    .cfg. dcc32 compiles that copy in the project folder: the scratch folder of the project
    source is searched first, everything else comes from the usual places. So do the units that
    go to the compiler converted (CodePageSource) or with a form converted.
    Each project has a folder of its own, kept between its compiles (TSdScratchProject): a copy whose
    bytes did not change is not written again, and its unit's .dcu stays while it is the one the compile
    from that copy left, under the same options - dcc32's make takes a unit for up to date while its source
    is older than its .dcu; a copy written anew is dated a few seconds back and loses its .dcu, so does
    the unit of a copy no longer given to the compiler, and a copy of unsaved text loses it after the
    compile. Between the compiles the folder has another name: the debug information, the map and the
    messages name the copies' paths, and what reads them (the debugger, Find Error) finds the real files by
    name, as when the copies were deleted. When the project closes, and when D6 Studio ends (ForgetAll),
    its folder goes with the .dcu files made from its copies that are still those; the scratch folder
    lists them (UnitListName) for the session after a crash. }
  TSdScratchBuild = class
  private
    FRoot: string;                       // %TEMP%\D6Studio-<pid>\, '' until the first compile that needs it
    FProjects: TObjectList;              // TSdScratchProject
    FProject: TSdScratchProject;         // the compile's (Start), nil between the compiles
    FUnitDir: string;                    // ... its unit folder ...
    FOptions: string;                    // ... and what its code depends on
    FUsed: TList;                        // the compile's files (TSdScratchFile)
    FUtf8Compiler: Boolean;
    function ProjectFor(const ProjectFile: string; Make: Boolean): TSdScratchProject;
    function FileAt(const RealName, ScratchName: string): TSdScratchFile;
    function FileFor(const RealName: string): TSdScratchFile;
    function FileBeside(F: TSdScratchFile; const Ext: string): TSdScratchFile;
    procedure Use(F: TSdScratchFile);
    procedure Put(F: TSdScratchFile; const Bytes, SavedKey: string);
    function Current(F: TSdScratchFile): Boolean;
    procedure DropDcu(F: TSdScratchFile; const UnitDir: string);
    procedure DropOwnDcu(F: TSdScratchFile);
    procedure Clean(P: TSdScratchProject);
    procedure WriteUnitList;
  public
    constructor Create;
    destructor Destroy; override;
    { a compile of Project begins - UnitDir: the folder of its units ('' beside their sources), Options: what
      the code dcc32 makes depends on (its switches, the .cfg's options): its folder of the compile before is
      taken again, no file given to the compiler yet }
    procedure Start(Project: TSdProject; const UnitDir, Options: string);
    { a unit: Bytes = the file as the compiler must read it, Dfm = its form ('' = none), SavedKey as
      TSdScratchFile's (''  unsaved text: its .dcu goes after the compile); the copy's name. The copy is
      written only when its bytes changed - and loses its unit's .dcu then }
    function AddUnit(const RealName, Bytes, Dfm: string; const SavedKey: string = ''): string;
    { the copy of RealName's saved text made under SavedKey (with its form's) is there as it was written:
      it goes to the compiler as it is (True); False: none, or another one - AddUnit makes it }
    function KeepUnit(const RealName, SavedKey: string): Boolean;
    { another file the compile reads as the IDE holds it: the project's .res with the unsaved
      resource pages (beside the project source, where dcc32 looks for its $R *.res first) }
    procedure AddFile(const RealName, Bytes: string);
    { a unit of D6 Studio's that the program does not name - the test host's runner, exception
      reports -: Text, as the file UnitName.pas of the folder Dir, into the scratch build and into
      the uses clause of the project source Src (as the compiler reads it), on its lines: the program's
      line numbers stay the file's (the map, the symbol table, the debugger) }
    procedure LinkUnit(var Src: string; const Dir, UnitName, Text: string);
    { exception reports (TSdProject.ExceptionReports): SdDiag and D6StudioExceptions linked into the
      program from D6 Studio's resources, the VCL's handler taken when the program uses Forms }
    procedure LinkExceptionReports(Project: TSdProject; var Src: string);
    { after the last file of a compile, before the compiler runs (Prepare's end, else alone): the files of
      the folder it does not give the compiler deleted - dcc32 would find a unit's in the project source's
      folder -, with the units compiled from such copies (in their unit folder and beside the copy); the
      unit of a copy it gives deleted unless it is the one the compile from that copy left, in this unit
      folder, under these options; also another project's copies' units compiled into the same unit
      folder. The units go to the compiler as their files, as copies kept or as copies compiled anew }
    procedure DropUnused;
    { writes the project source and the .cfg, then DropUnused; the result is the project file to compile }
    function Prepare(Project: TSdProject; const ProjectSource: string): string;
    { S (a file name or a message) with the real names in place of the scratch ones }
    function RealNames(const S: string): string;
    { the compile ended: from UnitDir (and beside the copies) the units compiled from copies of unsaved
      text - a later make would take them for up to date (dcc32 only checks that a source is not newer
      than its .dcu) -, the units of the copies of saved text listed, the folder under its name between
      the compiles }
    procedure Finish(const UnitDir: string);
    { the project ProjectFile is closed (or has another name): its folder goes, with the units compiled
      from its copies that are still those }
    procedure Forget(const ProjectFile: string);
    { D6 Studio ends: every project's folder goes so, then the scratch folder }
    procedure ForgetAll;
    { the compile runs the UTF-8 compiler (Dcc32Utf8Exe): Prepare writes the copies' names into
      the project source and the .cfg in UTF-8; Finish sets it back }
    property Utf8Compiler: Boolean read FUtf8Compiler write FUtf8Compiler;
  end;

  { what compiles learnt of a source file they read from the disk (not from an editor), kept while it
    holds (TSdCompileCache): a unit that did not change is not read, decoded or lexed again. TextKey is
    the file's stamp and remembered encoding (SourceTextKey), the key of the facts of its text; ModeKey
    adds the compile's switches, the form's stamp and what the include files depend on, the key of the
    facts of how it goes to the compiler - those hold while IncludeStamps are the include files' too }
  TSdCompiledUnit = class
  public
    TextKey, ModeKey: string;
    { of the text: the first of a list of names it names as a word (FirstNamedWord) - by the names (a line
      each), the index + 1 in Objects }
    FirstNames: TStringList;
    { of how it goes to the compiler: its copy's key (TSdScratchBuild's SavedKey; '' none), the lines it
      added to the compile's warnings, a string literal beyond ASCII (asked by some compiles only), the
      units its uses clauses name (some compiles only: UsesKnown), the include files it reads and their
      stamps then (FileStampKey, a line each) }
    CopyKey: string;
    Warnings: TStringList;
    HighLiteral: Boolean;
    UsesKnown: Boolean;
    UsesNames: TStringList;
    Includes: TStringList;
    IncludeStamps: string;
    constructor Create;
    destructor Destroy; override;
    { nothing known: the text of TextKey ATextKey }
    procedure Reset(const ATextKey: string);
    { the facts of how it goes to the compiler hold for ModeKey: also the include files are unchanged }
    function ModeHolds(const AModeKey: string): Boolean;
    { Includes and IncludeStamps of the include files Files (full names) }
    procedure SetIncludes(Files: TStrings);
  end;

  { TSdCompiledUnit by file, for the session; an entry whose file changed is made again }
  TSdCompileCache = class
  private
    FMap: TTextMap;
    FItems: TObjectList;
  public
    constructor Create;
    destructor Destroy; override;
    { FileName's entry - every fact of it forgotten when its TextKey is not TextKey }
    function Entry(const FileName, TextKey: string): TSdCompiledUnit;
    procedure Clear;
  end;

  { The include files ($I, $INCLUDE) of the sources a compile gives the compiler reach it as
    they are, where a unit goes to it converted (CodePageSource). Check reads a source's includes
    as dcc32 does - its conditional directives applied with Delphi 6's symbols and the project's
    conditionals; a name without extension is a .pas; found in the unit's folder, then in the -I
    folders (UnitSearchPath), then in the project's folder; a nested one from the unit's folder
    too - and one in another encoding than the units go to the compiler in (Utf8: UTF-8 without
    byte order mark, else a code page) is a warning line in Warnings, as dcc32 writes one, at its
    first character beyond ASCII: once per file. HighLiterals: an include file in the units'
    encoding has a string literal beyond ASCII (HasHighLiteral) - asked only with
    FindHighLiterals. }
  TSdIncludeCheck = class
  private
    FUtf8: Boolean;
    FWarnings: TStrings;
    FDefines: TStringList;               // the project's conditionals
    FDirs: TStringList;                  // the -I folders and the project's folder, with '\'
    FFiles, FTexts: TStringList;         // an include file read (full name) and its editor text
    FUnitDir: string;                    // the folder of the source being read ...
    FEncoding: TSdEncoding;              // ... and its encoding, the one of the names it includes
    FFound: TStrings;                    // ... the include files it reads (Check's Found), nil: not asked
    FMissing: Boolean;                   // ... it names one that is not found
    FFindHighLiterals, FHighLiterals: Boolean;
    function FindInclude(const IncName: string): string;
    function Include(const IncName: string; var Text: string): Boolean;
    function FileText(const F: string): string;
  public
    constructor Create(Project: TSdProject; Utf8: Boolean; Warnings: TStrings);
    destructor Destroy; override;
    { the includes of the source FileName, Text its editor text of encoding E; Found gets the include
      files it reads (full names; nil: not asked). False: it names one that is not found }
    function Check(const FileName, Text: string; const E: TSdEncoding; Found: TStrings = nil): Boolean;
    { the include files Check found for a source before (full names), checked as Check checks them: each
      read once per compile }
    procedure CheckFiles(Files: TStrings);
    { what the include files a source reads depend on beyond its text: the conditionals, the folders }
    function Key: string;
    property FindHighLiterals: Boolean read FFindHighLiterals write FFindHighLiterals;
    property HighLiterals: Boolean read FHighLiterals;
  end;

{ Delphi 6 compiles code-page text only: the bytes dcc32 reads for a source held in
  encoding E (Text: its editor text). False: the file's own bytes do - a code page, or UTF-8
  without byte order mark that is all ASCII (or that has to stay UTF-8, below). True: Bytes = the
  text in the system code page - a character the code page lacks becomes '?' in a comment; in a
  string, a directive or anywhere else the file stays its UTF-8 bytes, as Delphi 6 reads it (its
  byte order mark dropped), and its line is added to Warnings as dcc32 writes a warning
  (FileName: the full name). Utf8: a program with UTF-8 as its code page (TSdProject.Utf8CodePage)
  - its literals must be UTF-8: True when the file's bytes are not UTF-8 without byte order mark,
  Bytes = the text in UTF-8 (a code-page file converted; nothing is lost, no warning) }
function CodePageSource(const FileName, Text: string; const E: TSdEncoding; Warnings: TStrings;
  out Bytes: string; Utf8: Boolean = False): Boolean;
{ the value of a key of the default options (Delphi 6's defproj.dof, or D6 Studio's own after Project
  Options | Default), else Default: what a project's option is while its .dof does not have the key }
function DefaultOptStr(const Section, Key, Default: string): string;
{ a string literal of the Pascal text has characters beyond ASCII (comments do not count) }
function HasHighLiteral(const Text: string): Boolean;
{ the index of the first of Names that Text names as a word of its own, any case (not as a part of a
  longer identifier: TSdProject.FirstUsedUnit); -1: none }
function FirstNamedWord(const Text: string; const Names: array of string): Integer;
{ FirstNamedWord of a file's text: Source's (nil: the file's, ReadSourceBytes); a text that cannot be read
  names nothing }
function TextFirstName(const FileName: string; const Names: array of string; Source: TSdSourceFunc = nil): Integer;
{ a source file's text as the editor opens it, in E - the encoding chosen for it (SdSettings.FileEncoding),
  else the detected one -; Bytes: the file's bytes }
function ReadSourceBytes(const FileName: string; out E: TSdEncoding; out Bytes: string): string;
{ the key of a source file's text as the IDE reads it from the disk: its stamp and the encoding chosen
  for it (TSdCompiledUnit.TextKey); '' when the file is not there }
function SourceTextKey(const FileName: string): string;
{ a text form file has text beyond ASCII: bytes, or character codes from #128 on }
function DfmBeyondAscii(const Dfm: string): Boolean;
function IsProjectFile(const FileName: string): Boolean;  // a program/library (.dpr) or package (.dpk)
function IsPackageFile(const FileName: string): Boolean;  // a package (.dpk)
{ what Project | Add to Project takes: a unit (.pas) or a resource script (.rc) }
function IsProjectAddable(const FileName: string): Boolean;
{ a C++ source file (.cpp, .c, .cc, .cxx): a C++Builder project takes it }
function IsCppSource(const FileName: string): Boolean;
{ a C++Builder build: the .mak bpr2mak wrote, with explicit compile rules for
  the sources outside the project's folder (make's implicit rules find a source
  only in its own folder), and the folders of the C++ Library page of Environment
  Options - ExtraInclude, ExtraLib - after the project's own paths in every
  compile and link rule }
procedure AddCppMakeRules(P: TSdProject; const Mak, ExtraInclude, ExtraLib: string);
function IsAbsolutePath(const Path: string): Boolean;     // "C:..." or "\..."
{ a project source that is a library's: its first word, comments skipped, is "library" }
function SourceIsLibrary(const Source: string): Boolean;
{ the bytes of an RCDATA resource of D6 Studio's: a unit it links into the programs it compiles }
function RcDataText(const Name: string): string;
{ the project source links the project's resource file ($R *.res) }
function LinksProjectRes(const Source: string): Boolean;
{ Compiles the resource scripts of P (TSdProject.ResScripts) with Brcc32, Delphi 6's resource
  compiler, each one in its own folder - brcc32 takes the names in a script from its current
  folder: one whose .res is not there or is older than the script or than a file the script names
  (ResScriptInputs), every one for a Build, and one that an editor holds with unsaved changes
  (Unsaved: its text, compiled from a copy of the same name). Messages gets brcc32's errors and
  warnings as dcc32 writes its messages (full file names: TSdCompiler.Note, Fail). False: a script
  failed - the others are compiled all the same. }
function CompileResScripts(P: TSdProject; const Brcc32: string; Build: Boolean; Messages: TStrings;
  Unsaved: TSdUnsavedFunc = nil): Boolean;
{ the files a resource script names (icons, bitmaps, a manifest, an included header): every name
  in it, quoted or not, with a dot, that is a file from the script's folder - comments skipped }
procedure ResScriptInputs(const RcFile: string; Files: TStrings);
{ a folder for a list of folders, a compiler argument or a working directory: without its trailing
  backslash - but a drive's root keeps it ("D:" alone is the current folder of drive D) }
function FolderArg(const Dir: string): string;
function NewApplicationSource(const ProjName, UnitName, FormName: string): string;
{ a form's unit; an inherited form (visual form inheritance): the class derives from Ancestor,
  whose unit AncestorUnit joins the uses clause }
function NewFormUnitSource(const UnitName, FormName: string; const Ancestor: string = 'TForm';
  const AncestorUnit: string = ''): string;
{ a new form's .dfm: Delphi 7's size, or for an Android program (Phone) a client area of a phone's size in dp }
function NewFormDfm(const FormName: string; Phone: Boolean = False): string;
{ the .dfm of an inherited form: what it changes of its ancestor's (Delphi's "inherited") }
function NewInheritedFormDfm(const FormName: string): string;
function NewUnitSource(const UnitName: string): string;
function NewDataModuleSource(const UnitName, ModuleName: string): string;
function NewDataModuleDfm(const ModuleName: string): string;
function NewFrameSource(const UnitName, FrameName: string): string;
function NewFrameDfm(const FrameName: string): string;
{ Delphi 6's console application; LinkRes: with $R *.res after the uses clause, as Delphi 6's
  application has it - the .res that carries the program's icon and D6 Studio's manifest }
function NewConsoleSource(const ProjName: string; LinkRes: Boolean = False): string;
{ a DUnit test program (File | New | Other | Test Project): DUnit's window runs its registered tests, with  *.res }
function NewTestProjectSource(const ProjName: string): string;
{ a DUnit test unit (File | New | Other | Test Case): a TTestCase of the class AClass of the unit TestedUnit - made in
  SetUp (with Create(nil) when Component) and freed in TearDown -, or of its routines (AClass ''), a test of each of
  Methods, which fails until it is written; registered in the unit's initialization }
function NewTestCaseSource(const UnitName, TestedUnit, AClass: string; Component: Boolean; Methods: TStrings): string;
{ Requires: the packages of the requires clause, separated by commas }
function NewPackageSource(const PackageName: string; const Description: string = '';
  const Requires: string = 'rtl'): string;
{ Makes <project>.res ready for the compiler - when the project source links it ($R *.res):
  creates it with the default application icon when it does not exist, and sees that it
  carries the application manifest D6 Studio writes for the options - the visual styles of
  Windows (Themes), the DPI awareness (Dpi), UTF-8 as the code page (Utf8), the execution level
  (Level) -, or none of D6 Studio's when none is asked for. A manifest of the project's own stays
  as it is unless it declares nothing the options cannot say (written by hand before them): that
  one is replaced. Note says what was done to the manifest. }
function EnsureProjectRes(const ProjectFile, Source: string; Themes: Boolean; Dpi: TSdDpiAwareness;
  Utf8: Boolean; Level: TSdExecutionLevel; var Note: string): Boolean;
{ the .res of a new project that links it ($R *.res): the default application icon and the visual
  styles' manifest, as for every new project - its first compile gives the manifest its options }
procedure NewProjectRes(const ProjectFile: string);
{ the .res of a new C++Builder project: C++Builder 6's default application icon (the 32 x 32,
  16-colour image of the MAINICON of <DelphiRoot>\Bin\bcb.exe), as C++Builder writes Project1.res -
  that one image, not the whole icon group }
procedure NewCppProjectRes(const ProjectFile: string);
{ the default icon of a C++Builder form at design time (its .dfm has no Icon); 0 when C++Builder's
  bcb.exe has none }
function BcbDefaultFormIcon: HICON;
{ the options ask for a manifest: the visual styles, a DPI awareness other than unaware, UTF-8 or
  an execution level other than as invoker }
function ManifestAsked(Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel): Boolean;
{ what a manifest of these options does, for Messages ("the visual styles of Windows, DPI awareness
  per monitor, UTF-8 code page (Project | Options | Application)"): the DPI awareness unless
  unaware, the execution level unless as invoker }
function ManifestSummary(Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel): string;
{ what a manifest declares about the parts the options set, read from its text: the DPI awareness
  (dpiAwareness's first value, else dpiAware's), UTF-8 as the code page, the execution level - an
  element that is not there: unaware, the system code page, as invoker }
procedure ManifestDeclares(const Text: string; out Dpi: TSdDpiAwareness; out Utf8: Boolean;
  out Level: TSdExecutionLevel);
{ what the options ask for - a DPI awareness other than unaware, UTF-8, an execution level other
  than as invoker - that a manifest declaring HasDpi, HasUtf8 and HasLevel does not give, as
  ManifestSummary says it; '' when it gives all of it }
function ManifestMisses(Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel;
  HasDpi: TSdDpiAwareness; HasUtf8: Boolean; HasLevel: TSdExecutionLevel): string;
{ Run's TD32 debug information is kept apart from the program: Delphi 6's debugger takes it from its
  compiler in memory, so its programs carry
  none, but D6 Studio's debugger reads what the linker writes. The linker puts it into the last
  section, .debug; MoveDebugInfo writes the block into D6 Studio's Debug folder and takes the
  section out of the program, as Borland's tdstrp32 did. DebugInfoFile names the block kept for
  a program exactly as it is now (a hash of its bytes is part of the name: Delphi 6's linker writes
  the same link time into every program), '' when there is none. }
function MoveDebugInfo(const ExeName: string): Boolean;
function DebugInfoFile(const ExeName: string): string;
{ the detailed map of a program built with room for Edit and Continue (TSdProject.EncRoom), kept beside its TD32
  information under the same name, for the program exactly as it is now; '' when there is none }
function DebugMapFile(const ExeName: string): string;
{ the same in ExeName's bytes B (the block written, B cut short; the file stays as it is) }
function CutDebugInfo(const ExeName: string; var B: string): Boolean;
{ what is done to a program the linker wrote, in one pass over the file (read once, only its header
  and what changed at its end written back): its header modernized (ModernizeHeader with Major.Minor;
  Major 0: not), the symbol table of the detailed map SymbolMap added as a section ('' none: exception
  reports, SdDiag.ModuleSymbol), the room for Edit and Continue added (Room: SdDbgPatch.PatchRoomName), Run's
  debug information moved out (MoveDebug), the detailed map RunMap kept as the program's DebugMapFile ('' none;
  DropMap: taken from beside the program, which was not asked to have one), and the detailed map ArchiveMap kept in
  the build archive under the program's checksum - set when the linker wrote none - and image size, with its headers
  (SdCrashReports.ArchiveBuild; '' none) }
function FinishProgram(const ExeName: string; Major, Minor: Word; MoveDebug: Boolean;
  const SymbolMap: string; Room: Boolean = False; const RunMap: string = ''; DropMap: Boolean = False;
  const ArchiveMap: string = ''): Boolean;
{ Project Options | Application | Icon: the icon group MAINICON of a project's .res, replaced
  by the images of an .ico stream (other resources stay) / written to Ico as an .ico file }
function SetProjectIcon(const ResFile: string; Ico: TStream): Boolean;
function ProjectIcon(const ResFile: string; Ico: TStream): Boolean;
{ the icon the program of Project gets, as an .ico file's bytes: its icon (TSdProject.ReadIcon), else
  the icon a new project's .res is given (Project nil: that one) }
function ProgramIconOf(Project: TSdProject): string;
{ the Resources view: a 32-bit resource file (one the view may write);
  the manifest D6 Studio writes for Project | Options; the text of a new manifest of the project's
  own - what the options would give (at least the visual styles), without D6 Studio's mark }
function ValidResFile(const ResFile: string): Boolean;
function IsIdeManifest(const Data: string): Boolean;
function OwnManifestText(Project: TSdProject): string;
{ Project Options | Version Info: puts the version resource into the project's .res (or takes it
  out when "Include version information" is off). AutoIncrement (a compile): the build number
  goes up first when the option asks for it (TSdProject.RecordChanged); otherwise a compile keeps
  the version resource the .res has (an expert may have changed it) and only adds one that is
  missing. Raises EInOutError when the .dof or the .res cannot be written. }
function UpdateVersionInfo(Project: TSdProject; AutoIncrement: Boolean): Boolean;
{ the manifest of a Win32 C++Builder project in its .res (Project | Options | Application):
  the visual styles, the DPI awareness, UTF-8 as the code page when Target Windows is Windows 10
  1903 or later, and the execution level. A manifest of the project's own stays. }
function UpdateCppManifest(Project: TSdProject): Boolean;
{ the other way: the version resource of the project's .res (as an expert changed it) into the
  options - Version Info's numbers, flags, locale and keys - while the project includes version
  information and none waits for the .res (TSdProject.VersionPending); True when anything differed
  (TSdProject.RecordChanged). Raises EInOutError when the .dof cannot be written. }
function VersionInfoFromRes(Project: TSdProject): Boolean;
{ the version options as one text: what tells whether Project Options changed them }
function VersionOptionsText(Project: TSdProject): string;
{ "1.0.0.0" of the version numbers of the options }
function VersionString(Project: TSdProject): string;

{ dcc64.exe of the newest installed RAD Studio (Delphi XE2 or later), '' = none }
function Dcc64Exe: string;
{ bcc64.exe of that RAD Studio - C++Builder's 64-bit compiler, which Win64 builds of C++Builder
  projects use (RAD Studio XE3 or later); '' = none }
function Bcc64Exe: string;
{ the UTF-8 compiler: dcc32u8.exe in Delphi 6's Bin - its dcc32.exe under another name, which
  the manifest dcc32u8.exe.manifest beside it starts with UTF-8 as its code page (D6 Studio's
  Setup puts both there) - for the programs that run in UTF-8: it turns their UTF-8 text into
  UTF-16 right (resourcestring, WideString literals), where dcc32 decodes it with the system code
  page. '' = none }
function Dcc32Utf8Exe: string;
{ the folder of its 64-bit run-time packages (rtl290.bpl ...) }
function Win64PackageDir: string;
{ Environment Options | Library's library path of a platform, expanded: Delphi 6's for Win32, the Win64 one's
  (RAD Studio's macros) for Win64, then ModernWin64Dir and W11Win64Dir }
function LibraryPathFor(Platform: TSdPlatform): string;
{ the modernized RTL/VCL's own units for Win64 builds - those RAD Studio has none of (Utf8Mode, WindowsEx, FastMM4 ...),
  which compile with dcc64 too: copied from the installed Delphi 6's Source and Lib, where Setup's patch puts them, into
  D6 Studio's data (LocalDataDir's Win64), a file again when it changed there; '' when Delphi 6 has none of them }
function ModernWin64Dir: string;
{ the Windows 11 components' units for Win64 builds, which D6 Studio's Setup installs into Delphi 6's
  Components\W11\Win64 beside their Win32 ones (on Delphi 6's library path); '' when they are not there }
function W11Win64Dir: string;
{ the root folder of that RAD Studio, with its backslash; RadStudioVersion: its registration's version ('23.0');
  '' = none. A Community Edition or a trial is none: its compilers refuse the command line }
function RadStudioRoot: string;
function RadStudioVersion: string;
{ why there is no RAD Studio for Win64, as a clause ('no RAD Studio with dcc64.exe ... is installed', or that the one
  installed does not compile from the command line); '' when there is one }
function RadStudioMissing: string;
{ a value of its registration: Software\Embarcadero\BDS\<version>\<Sub> (Sub '': the key itself), the user's,
  else the machine's; Default when neither has it. RAD Studio's key is only read }
function RadStudioValue(const Sub, Name, Default: string): string;
{ a path of RAD Studio's library as it means it: $(BDS), $(BDSLIB), $(BDSBIN), $(BDSINCLUDE), $(BDSUSERDIR),
  $(BDSCOMMONDIR) and $(PLATFORM) (Win64) as RAD Studio defines them - the variables of its own Environment
  Variables first -, then the rest by ExpandPathMacros }
function ExpandRadMacros(const S: string): string;

{ the .dof's section of an Android project's options (SdBuildRun.ReadAndroidOptions) }
const
  AndroidSection = 'Android';
  { the keys of AndroidSection that name one program: never in the default options }
  AndroidPackageKey = 'Package';
  AndroidLabelKey = 'Label';

{ P is an Android project (nil: no project) }
function IsAndroid(P: TSdProject): Boolean;
{ the runtime units of Android programs (System, SysUtils, Forms ...): a development build's source\android\rtl beside
  its bin\, else the installed Delphi 6's Source\Android, where Setup installs them ('' none) }
function AndroidRtlDir: string;
{ an Android project's Java package: the .dof's [Android] Package, else org.d6studio. and the project's name in lower
  case letters and digits }
function AndroidPackage(P: TSdProject): string;
{ the platform of PlatformNames called Name, in any case; False for none }
function PlatformByName(const Name: string; out Platform: TSdPlatform): Boolean;

{ the conditional symbols of a platform's compiler as code insight takes them over Delphi 6's own (SdPasLex: -NAME
  takes one away), one a line: '' for Win32; for Win64 dcc64's - WIN64, CPUX64, CPU64BITS, UNICODE, NATIVECODE and
  its VERnnn - without WIN32, CPU386 and VER150 }
function PlatformDefines(Platform: TSdPlatform): string;

type
  { the macros of a path option expanded (the dialogs of path options): nil is SdEnvOptions.ExpandPathMacros (Delphi$16's), the Win64 options take ExpandRadMacros (RAD Studio's) }
  TSdPathExpander = function(const S: string): string;

const
  { the project options of RAD Studio in the .dof (not Delphi 6 keys: a section of their own):
    "Enable runtime themes", the DPI awareness and the target platform }
  ThemeSection = 'RAD Studio';
  ThemeKey = 'ThemeManifest';
  { Target Windows (TSdProject.TargetWindows): Utf8CodePage=1 Windows 10 1903 or later (the
    default), WindowsXP=1 Windows XP or later, neither Windows Vista or later }
  Utf8Key = 'Utf8CodePage';
  Utf8Default = 1;
  WindowsXPKey = 'WindowsXP';
  ModernHeaderKey = 'ModernHeader';
  ReportLeaksKey = 'ReportMemoryLeaks';
  ExceptReportsKey = 'ExceptionReports';
  EncRoomKey = 'EncRoom';
  DpiKey = 'DpiAwareness';
  PlatformKey = 'Platform';
  UnitScopesKey = 'UnitScopes';
  { the beginning of the names of the .dof's sections of the build configurations (SdBuildConfigs):
    they belong to one project - the default options neither give nor take them }
  BuildConfigSections = 'Build Configuration';
  { the .dof's section of the build events (a configuration's: SdBuildConfigs), a command a key: <name>1, <name>2 ... }
  BuildEventsSection = 'Build Events';
  BuildEventKeys: array[TSdBuildEvent] of string = ('PreBuild', 'PostBuild');
  { the build events as Messages names them }
  BuildEventTitles: array[TSdBuildEvent] of string = ('Pre-build', 'Post-build');
  { the DPI awareness as the .dof keeps it, and as Messages names it }
  DpiAwarenessKeys: array[TSdDpiAwareness] of string = ('Unaware', 'SystemAware', 'PerMonitor', 'PerMonitorV2');
  DpiAwarenessTexts: array[TSdDpiAwareness] of string = ('unaware', 'system aware', 'per monitor', 'per monitor v2');
  { the execution level as the .dof and the manifest's requestedExecutionLevel keep it }
  ExecutionLevelKey = 'ExecutionLevel';
  ExecutionLevelKeys: array[TSdExecutionLevel] of string = ('asInvoker', 'highestAvailable', 'requireAdministrator');
  { Target Windows as Messages names it }
  TargetWindowsTexts: array[TSdTargetWindows] of string = ('Windows 10 1903 or later', 'Windows Vista or later',
    'Windows XP or later');
  { Delphi 6's warnings, in the order of its .dof; on by default but the three "unsafe" ones }
  CompilerWarnings: array[0..47] of TCompilerWarning = (
    (Key: 'SymbolDeprecated'; Ident: 'SYMBOL_DEPRECATED'; Text: 'Deprecated symbol'),
    (Key: 'SymbolLibrary'; Ident: 'SYMBOL_LIBRARY'; Text: 'Library symbol'),
    (Key: 'SymbolPlatform'; Ident: 'SYMBOL_PLATFORM'; Text: 'Platform symbol'),
    (Key: 'UnitLibrary'; Ident: 'UNIT_LIBRARY'; Text: 'Library unit'),
    (Key: 'UnitPlatform'; Ident: 'UNIT_PLATFORM'; Text: 'Platform unit'),
    (Key: 'UnitDeprecated'; Ident: 'UNIT_DEPRECATED'; Text: 'Deprecated unit'),
    (Key: 'HResultCompat'; Ident: 'HRESULT_COMPAT'; Text: 'Integer and HRESULT interchanged'),
    (Key: 'HidingMember'; Ident: 'HIDING_MEMBER'; Text: 'Inherited member hidden'),
    (Key: 'HiddenVirtual'; Ident: 'HIDDEN_VIRTUAL'; Text: 'Inherited virtual method hidden'),
    (Key: 'Garbage'; Ident: 'GARBAGE'; Text: 'Text after final ''END.'''),
    (Key: 'BoundsError'; Ident: 'BOUNDS_ERROR'; Text: 'Constant expression violates subrange bounds'),
    (Key: 'ZeroNilCompat'; Ident: 'ZERO_NIL_COMPAT'; Text: 'Constant 0 converted to NIL'),
    (Key: 'StringConstTruncated'; Ident: 'STRING_CONST_TRUNCED'; Text: 'String constant truncated'),
    (Key: 'ForLoopVarVarPar'; Ident: 'FOR_LOOP_VAR_VARPAR'; Text: 'FOR-loop variable passed as var parameter'),
    (Key: 'TypedConstVarPar'; Ident: 'TYPED_CONST_VARPAR'; Text: 'Typed constant passed as var parameter'),
    (Key: 'AsgToTypedConst'; Ident: 'ASG_TO_TYPED_CONST'; Text: 'Assignment to typed constant'),
    (Key: 'CaseLabelRange'; Ident: 'CASE_LABEL_RANGE'; Text: 'Case label outside of range of case expression'),
    (Key: 'ForVariable'; Ident: 'FOR_VARIABLE'; Text: 'FOR-loop control variable must be a simple local variable'),
    (Key: 'ConstructingAbstract'; Ident: 'CONSTRUCTING_ABSTRACT'; Text: 'Constructing instance containing abstract methods'),
    (Key: 'ComparisonFalse'; Ident: 'COMPARISON_FALSE'; Text: 'Comparison always evaluates to False'),
    (Key: 'ComparisonTrue'; Ident: 'COMPARISON_TRUE'; Text: 'Comparison always evaluates to True'),
    (Key: 'ComparingSignedUnsigned'; Ident: 'COMPARING_SIGNED_UNSIGNED'; Text: 'Comparing signed and unsigned types'),
    (Key: 'CombiningSignedUnsigned'; Ident: 'COMBINING_SIGNED_UNSIGNED'; Text: 'Combining signed and unsigned types'),
    (Key: 'UnsupportedConstruct'; Ident: 'UNSUPPORTED_CONSTRUCT'; Text: 'Unsupported language feature'),
    (Key: 'FileOpen'; Ident: 'FILE_OPEN'; Text: 'File not found'),
    (Key: 'FileOpenUnitSrc'; Ident: 'FILE_OPEN_UNITSRC'; Text: 'Unit source file not found'),
    (Key: 'BadGlobalSymbol'; Ident: 'BAD_GLOBAL_SYMBOL'; Text: 'Bad global symbol definition'),
    (Key: 'DuplicateConstructorDestructor'; Ident: 'DUPLICATE_CTOR_DTOR'; Text: 'Duplicate constructor or destructor'),
    (Key: 'InvalidDirective'; Ident: 'INVALID_DIRECTIVE'; Text: 'Invalid compiler directive'),
    (Key: 'PackageNoLink'; Ident: 'PACKAGE_NO_LINK'; Text: 'Package will not be linked'),
    (Key: 'PackageThreadVar'; Ident: 'PACKAGED_THREADVAR'; Text: 'Packaged thread variable'),
    (Key: 'ImplicitImport'; Ident: 'IMPLICIT_IMPORT'; Text: 'Unit implicitly imported into package'),
    (Key: 'HPPEMITIgnored'; Ident: 'HPPEMIT_IGNORED'; Text: '$HPPEMIT ignored'),
    (Key: 'NoRetVal'; Ident: 'NO_RETVAL'; Text: 'Return value of function might be undefined'),
    (Key: 'UseBeforeDef'; Ident: 'USE_BEFORE_DEF'; Text: 'Variable might not have been initialized'),
    (Key: 'ForLoopVarUndef'; Ident: 'FOR_LOOP_VAR_UNDEF'; Text: 'FOR-loop variable may be undefined after loop'),
    (Key: 'UnitNameMismatch'; Ident: 'UNIT_NAME_MISMATCH'; Text: 'Unit identifier does not match file name'),
    (Key: 'NoCFGFileFound'; Ident: 'NO_CFG_FILE_FOUND'; Text: 'No configuration files found'),
    (Key: 'MessageDirective'; Ident: 'MESSAGE_DIRECTIVE'; Text: 'User-defined warnings'),
    (Key: 'ImplicitVariants'; Ident: 'IMPLICIT_VARIANTS'; Text: 'Variants unit used implicitly'),
    (Key: 'UnicodeToLocale'; Ident: 'UNICODE_TO_LOCALE'; Text: 'Error converting Unicode char to locale charset'),
    (Key: 'LocaleToUnicode'; Ident: 'LOCALE_TO_UNICODE'; Text: 'Error converting locale string to Unicode'),
    (Key: 'ImagebaseMultiple'; Ident: 'IMAGEBASE_MULTIPLE'; Text: 'Image base is not a multiple of 64k'),
    (Key: 'SuspiciousTypecast'; Ident: 'SUSPICIOUS_TYPECAST'; Text: 'Suspicious typecast'),
    (Key: 'PrivatePropAccessor'; Ident: 'PRIVATE_PROPACCESSOR'; Text: 'Property accessor is private'),
    (Key: 'UnsafeType'; Ident: 'UNSAFE_TYPE'; Text: 'Unsafe type'),
    (Key: 'UnsafeCode'; Ident: 'UNSAFE_CODE'; Text: 'Unsafe code'),
    (Key: 'UnsafeCast'; Ident: 'UNSAFE_CAST'; Text: 'Unsafe typecast'));
  PlatformNames: array[TSdPlatform] of string = ('Win32', 'Win64', 'Android');
  { Delphi 6's unit names are found in the scoped units of the newer RTL and VCL
    (Forms -> Vcl.Forms, Windows -> Winapi.Windows, Registry -> System.Win.Registry ...) }
  Win64UnitScopes = 'System;System.Win;Winapi;Vcl;Vcl.Imaging;Vcl.Samples;Vcl.Shell;Data;Data.Win;' +
    'Bde;Xml;Soap;Web';

function WarningOnByDefault(const W: TCompilerWarning): Boolean;
{ a compiler switch of the .dof's [Compiler] section when neither the project nor the default
  options (defproj.dof) have it: the compiler's own default (A = 8; Y = 1, definitions only) }
function CompilerSwitchDefault(Switch: Char): Integer;
{ runs a console program (CmdLine, in WorkDir) without a window and waits for it: what it wrote
  (its output and its errors) and its exit code; False when it cannot start }
function RunConsoleTool(const CmdLine, WorkDir: string; out Output: string; out Code: Cardinal): Boolean;
{ a console program started without a window, what it writes into a pipe (StartPiped); what it has written so far,
  without waiting (ReadPipeChunk); a whole line taken off what was read (TakeLine) }
function StartPiped(const CmdLine, WorkDir: string; out ReadPipe: THandle;
  out PI: TProcessInformation; Flags: DWORD = 0): Boolean;
function ReadPipeChunk(ReadPipe: THandle): string;
function TakeLine(var Pending: string; out Line: string): Boolean;

implementation

uses
  Registry, StrUtils, SdFormSrc, SdDelphiDir, SdSettings, SdEnvOptions,
  SdDebuggerOptions, SdPasLex, SdPEHeader, SdResImage, SdCppNew, SdCppSrc, SdDbgTD32, SdDbgPatch, SdDiag,
  SdCrashReports;

const
  CRLF = #13#10;

{ ---------------------------------------------------------------- project resource (.res) }

procedure ResPad(Res: TStream);
const
  Zero: Cardinal = 0;
begin
  if Res.Size mod 4 <> 0 then Res.Write(Zero, 4 - Res.Size mod 4);
end;

{ the header of an entry of a 32-bit .res file; the name is a string or an ordinal }
procedure ResHeader(Res: TStream; DataSize: Cardinal; ResType, NameOrd: Word; const NameStr: WideString;
  Flags: Word);
var
  HeaderSize, Z: Cardinal;
  W: Word;
  NameBytes: Integer;
begin
  if NameStr <> '' then NameBytes := (Length(NameStr) + 1) * 2 else NameBytes := 4;
  HeaderSize := 8 + 4 + Cardinal(NameBytes);
  if HeaderSize mod 4 <> 0 then Inc(HeaderSize, 4 - HeaderSize mod 4);
  Inc(HeaderSize, 16);
  Res.Write(DataSize, 4);
  Res.Write(HeaderSize, 4);
  W := $FFFF;
  Res.Write(W, 2);
  Res.Write(ResType, 2);
  if NameStr <> '' then
    Res.Write(PWideChar(NameStr)^, NameBytes)
  else
  begin
    Res.Write(W, 2);
    Res.Write(NameOrd, 2);
  end;
  ResPad(Res);
  Z := 0;
  Res.Write(Z, 4);                 // data version
  Res.Write(Flags, 2);             // memory flags
  W := 0;
  Res.Write(W, 2);                 // language: neutral
  Res.Write(Z, 4);                 // version
  Res.Write(Z, 4);                 // characteristics
end;

{ --- the entries of a 32-bit .res file (icon, version information, manifest) --- }

const
  RT_VERSION_ID = 16;

type
  TResItem = record
    TypeId, NameId: Integer;           // -1: the type / the name is a string
    TypeName, Name: string;            // upper case
    Raw: string;                       // the whole entry: header, data, padding
    Data: string;
  end;
  TResItems = array of TResItem;

{ the ordinal or the (upper-case) name at Data[P] (1-based) of a resource header; P moves on }
procedure ResId(const Data: string; var P: Integer; var Id: Integer; var Name: string);
begin
  ReadResId(Data, P, Id, Name);
  Name := UpperCase(Name);
end;

{ the entries of a 32-bit .res file; False when Data is not such a file (it starts with an
  empty entry). Raw is padded to 4 bytes also when the file's last entry was not. }
function ReadRes(const Data: string; var Items: TResItems): Boolean;
var
  P, DataSize, HeaderSize, Total, Q, N: Integer;
begin
  Items := nil;
  Result := False;
  P := 1;
  N := 0;
  while P + 16 <= Length(Data) + 1 do
  begin
    Move(Data[P], DataSize, 4);
    Move(Data[P + 4], HeaderSize, 4);
    if (HeaderSize < 16) or (DataSize < 0) or (Int64(P) - 1 + HeaderSize + DataSize > Length(Data)) then Exit;
    if (P = 1) and ((DataSize <> 0) or (HeaderSize <> 32)) then Exit;
    Total := HeaderSize + DataSize;
    if Total mod 4 <> 0 then Inc(Total, 4 - Total mod 4);
    SetLength(Items, N + 1);
    Q := P + 8;
    ResId(Data, Q, Items[N].TypeId, Items[N].TypeName);
    ResId(Data, Q, Items[N].NameId, Items[N].Name);
    Items[N].Raw := Copy(Data, P, Total);
    while Length(Items[N].Raw) < Total do Items[N].Raw := Items[N].Raw + #0;
    Items[N].Data := Copy(Data, P + HeaderSize, DataSize);
    Inc(N);
    Inc(P, Total);
  end;
  Result := N > 0;
end;

procedure DeleteResItem(var Items: TResItems; Index: Integer);
var
  I: Integer;
begin
  for I := Index to High(Items) - 1 do Items[I] := Items[I + 1];
  SetLength(Items, Length(Items) - 1);
end;

function JoinRes(const Items: TResItems): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Items) do Result := Result + Items[I].Raw;
end;

function StreamText(S: TMemoryStream): string;
begin
  SetString(Result, PChar(S.Memory), S.Size);
end;

{ one entry, ready to be appended to a .res file }
function ResEntry(ResType, NameOrd: Word; const NameStr: WideString; Flags: Word; const Data: string): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    ResHeader(S, Length(Data), ResType, NameOrd, NameStr, Flags);
    if Data <> '' then S.Write(Data[1], Length(Data));
    ResPad(S);
    Result := StreamText(S);
  finally
    S.Free;
  end;
end;

function StreamBytes(S: TStream): string;
begin
  SetLength(Result, S.Size);
  S.Position := 0;
  if Result <> '' then S.ReadBuffer(Result[1], Length(Result));
end;

{ the entries of the icon group MAINICON with the images of an .ico stream (RT_ICON ids from
  FirstId on) }
function IconEntries(Ico: TStream; FirstId: Integer): string;
var
  Entries: TSdIconEntries;
  Ids: TSdIds;
  Cursor: Boolean;
  I: Integer;
begin
  if not ReadIconFile(StreamBytes(Ico), Cursor, Entries) or Cursor then raise Exception.Create('Invalid icon data');
  SetLength(Ids, Length(Entries));
  Result := '';
  for I := 0 to High(Entries) do
  begin
    Ids[I] := FirstId + I;
    Result := Result + ResEntry(RT_ICON_ID, Ids[I], '', $1010, EntryResData(Entries[I], False));
  end;
  Result := Result + ResEntry(RT_GROUP_ICON_ID, 0, 'MAINICON', $1030, MakeGroupDir(Entries, Ids, False));
end;

{ Writes a 32-bit .res file with the images of an .ico stream as the icon group MAINICON. }
procedure WriteIconRes(Ico: TStream; const ResFile: string);
begin
  { the empty resource that marks a 32-bit file, then the icon }
  WriteFileU(ResFile, ResEntry(0, 0, '', 0, '') + IconEntries(Ico, 1));
end;

{ the ids of the images of the icon group MAINICON ('' none) }
function MainIconIds(const Items: TResItems; var Entries: TSdIconEntries; var Ids: TSdIds): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Items) do
    if (Items[I].TypeId = RT_GROUP_ICON_ID) and (Items[I].Name = 'MAINICON') then
      Result := ReadGroupDir(Items[I].Data, False, Entries, Ids);
end;

function SetProjectIcon(const ResFile: string; Ico: TStream): Boolean;
var
  Items: TResItems;
  Entries: TSdIconEntries;
  Ids: TSdIds;
  I, J, MaxId: Integer;
  Data: string;
  Old: Boolean;
begin
  Result := False;
  if FileExists(ResFile) then Data := ReadFileU(ResFile) else Data := '';
  if (Data <> '') and not ReadRes(Data, Items) then Exit;      // not a 32-bit .res: left alone
  if Data = '' then
  begin
    WriteIconRes(Ico, ResFile);
    Result := True;
    Exit;
  end;
  if not MainIconIds(Items, Entries, Ids) then Ids := nil;
  { the old group and its images go; the new images get ids after the others' }
  MaxId := 0;
  for I := High(Items) downto 0 do
  begin
    Old := (Items[I].TypeId = RT_GROUP_ICON_ID) and (Items[I].Name = 'MAINICON');
    if Items[I].TypeId = RT_ICON_ID then
      for J := 0 to High(Ids) do
        if Items[I].NameId = Ids[J] then Old := True;
    if Old then DeleteResItem(Items, I)
    else if (Items[I].TypeId = RT_ICON_ID) and (Items[I].NameId > MaxId) then MaxId := Items[I].NameId;
  end;
  WriteFileU(ResFile, JoinRes(Items) + IconEntries(Ico, MaxId + 1));
  Result := True;
end;

function ProjectIcon(const ResFile: string; Ico: TStream): Boolean;
var
  Items: TResItems;
  Entries: TSdIconEntries;
  Ids: TSdIds;
  I, J: Integer;
  S: string;
begin
  Result := False;
  if not FileExists(ResFile) or not ReadRes(ReadFileU(ResFile), Items) then Exit;
  if not MainIconIds(Items, Entries, Ids) or (Length(Entries) = 0) then Exit;
  for J := 0 to High(Ids) do
    for I := 0 to High(Items) do
      if (Items[I].TypeId = RT_ICON_ID) and (Items[I].NameId = Ids[J]) then
        SetEntryResData(Entries[J], Items[I].Data, False);
  S := WriteIconFile(Entries, False);
  Ico.Write(S[1], Length(S));
  Ico.Position := 0;
  Result := True;
end;

{ the .ico a new project's .res gets (EnsureProjectRes) }
function DefaultIconStream: TStream;
begin
  Result := TResourceStream.Create(HInstance, 'DEFAULTICON', RT_RCDATA);
end;

function ProgramIconOf(Project: TSdProject): string;
var
  S: TStream;
  Found: Boolean;
begin
  S := TMemoryStream.Create;
  try
    { a .res that cannot be read, or not as a 32-bit resource file, gives the default icon }
    try
      Found := (Project <> nil) and not Project.IsDefaults and Project.ReadIcon(S);
    except
      on Exception do Found := False;
    end;
    if not Found then
    begin
      FreeAndNil(S);
      S := DefaultIconStream;
    end;
    SetLength(Result, S.Size);
    S.Position := 0;
    if Result <> '' then S.ReadBuffer(Result[1], Length(Result));
  finally
    S.Free;
  end;
end;

{ --- version information (VS_VERSIONINFO, the layout of the Windows resource compiler) --- }

const
  VersionKeysSection = 'Version Info Keys';

procedure VAlign(S: TStream);
const
  Zero: Cardinal = 0;
begin
  if S.Position mod 4 <> 0 then S.Write(Zero, 4 - S.Position mod 4);
end;

{ the start of a block (wLength is filled in by VEnd): length, value length, type, key }
function VBegin(S: TStream; const Key: WideString; ValueLength, WType: Word): Integer;
var
  W: Word;
begin
  VAlign(S);
  Result := S.Position;
  W := 0;
  S.Write(W, 2);
  S.Write(ValueLength, 2);
  S.Write(WType, 2);
  S.Write(PWideChar(Key)^, (Length(Key) + 1) * 2);
  VAlign(S);
end;

procedure VEnd(S: TStream; Start: Integer);
var
  W: Word;
  P: Integer;
begin
  P := S.Position;
  W := P - Start;
  S.Position := Start;
  S.Write(W, 2);
  S.Position := P;
end;

function VersionString(Project: TSdProject): string;
begin
  Result := Format('%d.%d.%d.%d', [Project.OptInt('Version Info', 'MajorVer', 1),
    Project.OptInt('Version Info', 'MinorVer', 0), Project.OptInt('Version Info', 'Release', 0),
    Project.OptInt('Version Info', 'Build', 0)]);
end;

{ "1.2.3.4" as two DWORDs (MS, LS); False when it is not such a number }
function ParseVersion(const S: string; var MS, LS: Cardinal): Boolean;
var
  Parts: array[0..3] of Integer;
  I, P: Integer;
  R: string;
begin
  R := Trim(S) + '.';
  for I := 0 to 3 do
  begin
    P := Pos('.', R);
    if P = 0 then Parts[I] := 0
    else
    begin
      Parts[I] := StrToIntDef(Copy(R, 1, P - 1), -1);
      Delete(R, 1, P);
    end;
    if Parts[I] < 0 then
    begin
      Result := False;
      Exit;
    end;
  end;
  MS := Cardinal(Parts[0]) shl 16 or Cardinal(Parts[1]);
  LS := Cardinal(Parts[2]) shl 16 or Cardinal(Parts[3]);
  Result := True;
end;

function VersionResource(Project: TSdProject): string;
type
  TFixed = packed record
    Signature, StrucVersion, FileVersionMS, FileVersionLS, ProductVersionMS, ProductVersionLS,
    FileFlagsMask, FileFlags, FileOS, FileType, FileSubtype, FileDateMS, FileDateLS: Cardinal;
  end;
var
  S: TMemoryStream;
  F: TFixed;
  Keys: TStringList;
  Root, SFI, Table, Item, VFI, V, I: Integer;
  Lang, CP: Word;
  Value: WideString;
begin
  Lang := Project.OptInt('Version Info', 'Locale', 1033);
  CP := Project.OptInt('Version Info', 'CodePage', 1252);
  FillChar(F, SizeOf(F), 0);
  F.Signature := $FEEF04BD;
  F.StrucVersion := $00010000;
  ParseVersion(VersionString(Project), F.FileVersionMS, F.FileVersionLS);
  F.ProductVersionMS := F.FileVersionMS;
  F.ProductVersionLS := F.FileVersionLS;
  F.FileFlagsMask := $3F;
  if Project.OptInt('Version Info', 'Debug', 0) <> 0 then F.FileFlags := F.FileFlags or 1;
  if Project.OptInt('Version Info', 'PreRelease', 0) <> 0 then F.FileFlags := F.FileFlags or 2;
  if Project.OptInt('Version Info', 'Private', 0) <> 0 then F.FileFlags := F.FileFlags or 8;
  if Project.OptInt('Version Info', 'Special', 0) <> 0 then F.FileFlags := F.FileFlags or $20;
  F.FileOS := 4;                                         // VOS__WINDOWS32
  if (Project.OptInt('Version Info', 'DLL', 0) <> 0) or Project.IsLibrary or Project.IsPackage then
    F.FileType := 2 else F.FileType := 1;                // VFT_DLL / VFT_APP
  S := TMemoryStream.Create;
  Keys := TStringList.Create;
  try
    if Project.Dof <> nil then Project.Dof.ReadSectionValues(VersionKeysSection, Keys);
    { the product version of the keys, when it is a number }
    ParseVersion(Keys.Values['ProductVersion'], F.ProductVersionMS, F.ProductVersionLS);
    Root := VBegin(S, 'VS_VERSION_INFO', SizeOf(F), 0);
    S.Write(F, SizeOf(F));
    SFI := VBegin(S, 'StringFileInfo', 0, 1);
    Table := VBegin(S, WideString(Format('%.4x%.4x', [Lang, CP])), 0, 1);
    for I := 0 to Keys.Count - 1 do
    begin
      Value := IdeTextToWide(ValueFromIndex(Keys, I));    // the options' text (the grid's), not the version's code page
      Item := VBegin(S, ToWide(Keys.Names[I], CP_ACP), Length(Value) + 1, 1);
      S.Write(PWideChar(Value)^, (Length(Value) + 1) * 2);
      VEnd(S, Item);
    end;
    VEnd(S, Table);
    VEnd(S, SFI);
    VFI := VBegin(S, 'VarFileInfo', 0, 1);
    V := VBegin(S, 'Translation', 4, 0);
    S.Write(Lang, 2);
    S.Write(CP, 2);
    VEnd(S, V);
    VEnd(S, VFI);
    VEnd(S, Root);
    Result := StreamText(S);
  finally
    Keys.Free;
    S.Free;
  end;
end;

function UpdateVersionInfo(Project: TSdProject; AutoIncrement: Boolean): Boolean;
var
  ResFile, Data: string;
  Items: TResItems;
  I: Integer;
  Include, Bump, Has: Boolean;
begin
  Result := False;
  if (Project = nil) or Project.IsDefaults then Exit;
  Include := Project.OptInt('Version Info', 'IncludeVerInfo', 0) <> 0;
  Bump := Include and AutoIncrement and (Project.OptInt('Version Info', 'AutoIncBuild', 0) <> 0);
  if Bump then
  begin
    { the build number of the file version goes up with each compile, as in Delphi }
    if Project.Dof <> nil then
    begin
      Project.SetOptInt('Version Info', 'Build', Project.OptInt('Version Info', 'Build', 0) + 1);
      if Project.Dof.ValueExists(VersionKeysSection, 'FileVersion') then
        Project.Dof.WriteString(VersionKeysSection, 'FileVersion', VersionString(Project));
      Project.RecordChanged;                // raises when the .dof cannot be written
    end;
  end;
  ResFile := ChangeFileExt(Project.FileName, '.res');
  if not FileExists(ResFile) or not ReadRes(ReadFileU(ResFile), Items) then Exit;
  if AutoIncrement and not Bump then
  begin
    { a compile keeps the version resource as the .res has it, as Delphi does: an expert's
      IOTAIDENotifier.BeforeCompile may count builds or stamp the time there; only a .res without
      one gets it, while the project asks for version information }
    Has := False;
    for I := 0 to High(Items) do
      if Items[I].TypeId = RT_VERSION_ID then Has := True;
    if Has or not Include then Exit;
  end;
  for I := High(Items) downto 0 do
    if Items[I].TypeId = RT_VERSION_ID then DeleteResItem(Items, I);
  Data := JoinRes(Items);
  if Include then Data := Data + ResEntry(RT_VERSION_ID, 1, '', $0030, VersionResource(Project));
  WriteFileU(ResFile, Data);
  Result := True;
end;

type
  { a block of a VS_VERSIONINFO: offsets into its data, 0-based }
  TVBlock = record
    Len, ValueLen, WType, ValuePos, ChildPos, EndPos: Integer;
    Key: WideString;
  end;

{ the block at offset P of D; False when it does not fit }
function ReadVBlock(const D: string; P: Integer; var B: TVBlock): Boolean;
var
  Q: Integer;
  W: Word;
begin
  Result := False;
  if (P < 0) or (P + 6 > Length(D)) then Exit;
  Move(D[P + 1], W, 2);
  B.Len := W;
  Move(D[P + 3], W, 2);
  B.ValueLen := W;
  Move(D[P + 5], W, 2);
  B.WType := W;
  if (B.Len < 6) or (P + B.Len > Length(D)) then Exit;
  B.EndPos := P + B.Len;
  B.Key := '';
  Q := P + 6;
  while Q + 2 <= B.EndPos do
  begin
    Move(D[Q + 1], W, 2);
    Inc(Q, 2);
    if W = 0 then Break;
    B.Key := B.Key + WideChar(W);
  end;
  Q := (Q + 3) and not 3;
  B.ValuePos := Q;
  { a text's length counts characters, a binary value's bytes }
  if B.WType = 1 then Inc(Q, B.ValueLen * 2) else Inc(Q, B.ValueLen);
  B.ChildPos := (Q + 3) and not 3;
  Result := B.ValuePos <= B.EndPos;
end;

{ the child block of Parent at offset P; False when P is past Parent's children or the block does
  not end inside Parent (an empty table: P is already its end, and what lies there is the next
  sibling) }
function ReadVChild(const D: string; P: Integer; const Parent: TVBlock; var B: TVBlock): Boolean;
begin
  Result := (P < Parent.EndPos) and ReadVBlock(D, P, B) and (B.EndPos <= Parent.EndPos);
end;

{ the text value of a block: up to its first #0 (writers differ in what wValueLength counts) }
function VBlockText(const D: string; const B: TVBlock): WideString;
var
  Q: Integer;
  W: Word;
begin
  Result := '';
  Q := B.ValuePos;
  while Q + 2 <= B.EndPos do
  begin
    Move(D[Q + 1], W, 2);
    if W = 0 then Break;
    Result := Result + WideChar(W);
    Inc(Q, 2);
  end;
end;

function VersionInfoFromRes(Project: TSdProject): Boolean;
var
  Items: TResItems;
  D, ResFile: string;
  I, P, Q, Lang, CP, Found: Integer;
  Root, B, T, S: TVBlock;
  MS, LS, Flags: Cardinal;
  HasFixed: Boolean;
  Keys, Old: TStringList;
  Lost, Changed: Boolean;

  procedure SetInt(const Name: string; Value: Integer);
  begin
    if Project.OptInt('Version Info', Name, -1) <> Value then
    begin
      Project.SetOptInt('Version Info', Name, Value);
      Changed := True;
    end;
  end;

begin
  Result := False;
  Changed := False;
  if (Project = nil) or Project.IsDefaults or (Project.Dof = nil) or Project.VersionPending or
    (Project.OptInt('Version Info', 'IncludeVerInfo', 0) = 0) then Exit;
  ResFile := ChangeFileExt(Project.FileName, '.res');
  if not FileExists(ResFile) or not ReadRes(ReadFileU(ResFile), Items) then Exit;
  Found := -1;
  for I := 0 to High(Items) do
    if (Items[I].TypeId = RT_VERSION_ID) and ((Found < 0) or (Items[I].NameId = 1)) then Found := I;
  if Found < 0 then Exit;
  D := Items[Found].Data;
  if not ReadVBlock(D, 0, Root) or (Root.Key <> 'VS_VERSION_INFO') then Exit;
  { VS_FIXEDFILEINFO: signature, structure version, the file version's two DWORDs at 8, the
    product version's at 16, the flags' mask at 24 and the flags at 28 }
  HasFixed := (Root.ValueLen >= 52) and (Root.ValuePos + 52 <= Length(D));
  MS := 0;
  LS := 0;
  Flags := 0;
  if HasFixed then
  begin
    Move(D[Root.ValuePos + 1], MS, 4);
    HasFixed := MS = $FEEF04BD;
    Move(D[Root.ValuePos + 9], MS, 4);
    Move(D[Root.ValuePos + 13], LS, 4);
    Move(D[Root.ValuePos + 29], Flags, 4);
    Flags := Flags and $3F;
  end;
  Lang := -1;
  CP := -1;
  Keys := TStringList.Create;
  Old := TStringList.Create;
  try
    P := Root.ChildPos;
    while ReadVChild(D, P, Root, B) do
    begin
      if (B.Key = 'StringFileInfo') and (Keys.Count = 0) then
      begin
        { the first table: its keys, and its name the language and code page ("040904E4") }
        if ReadVChild(D, B.ChildPos, B, T) and (Length(T.Key) = 8) then
        begin
          Lang := StrToIntDef('$' + Copy(string(T.Key), 1, 4), -1);
          CP := StrToIntDef('$' + Copy(string(T.Key), 5, 4), -1);
          Q := T.ChildPos;
          while ReadVChild(D, Q, T, S) do
          begin
            Keys.Add(FromWide(S.Key, CP_ACP, Lost) + '=' + FromWide(VBlockText(D, S), CP_ACP, Lost));    // IDE text
            Q := (S.EndPos + 3) and not 3;
          end;
        end;
      end
      else if B.Key = 'VarFileInfo' then
      begin
        { Translation: language and code page, the ones Windows reads }
        if ReadVChild(D, B.ChildPos, B, T) and (T.Key = 'Translation') and (T.ValuePos + 4 <= T.EndPos) then
        begin
          Lang := Ord(D[T.ValuePos + 1]) or (Ord(D[T.ValuePos + 2]) shl 8);
          CP := Ord(D[T.ValuePos + 3]) or (Ord(D[T.ValuePos + 4]) shl 8);
        end;
      end;
      P := (B.EndPos + 3) and not 3;
    end;
    if HasFixed then
    begin
      SetInt('MajorVer', MS shr 16);
      SetInt('MinorVer', MS and $FFFF);
      SetInt('Release', LS shr 16);
      SetInt('Build', LS and $FFFF);
      SetInt('Debug', Ord(Flags and 1 <> 0));
      SetInt('PreRelease', Ord(Flags and 2 <> 0));
      SetInt('Private', Ord(Flags and 8 <> 0));
      SetInt('Special', Ord(Flags and $20 <> 0));
    end;
    if Lang > 0 then SetInt('Locale', Lang);
    if CP > 0 then SetInt('CodePage', CP);
    Project.Dof.ReadSectionValues(VersionKeysSection, Old);
    if Keys.Text <> Old.Text then
    begin
      Project.Dof.EraseSection(VersionKeysSection);
      for I := 0 to Keys.Count - 1 do
        Project.Dof.WriteString(VersionKeysSection, Keys.Names[I], ValueFromIndex(Keys, I));
      Changed := True;
    end;
    if Changed then Project.RecordChanged;
    Result := Changed;
  finally
    Old.Free;
    Keys.Free;
  end;
end;

function VersionOptionsText(Project: TSdProject): string;
var
  L: TStringList;
begin
  Result := '';
  if (Project = nil) or (Project.Dof = nil) then Exit;
  L := TStringList.Create;
  try
    Project.Dof.ReadSectionValues('Version Info', L);
    Result := L.Text + #0;
    Project.Dof.ReadSectionValues(VersionKeysSection, L);
    Result := Result + L.Text;
  finally
    L.Free;
  end;
end;

{ --- the application manifest: Windows gives a program the visual styles (common controls 6)
      only when its manifest asks for them, and takes its DPI awareness from it. Delphi 6 has
      the XPMan unit for the styles; D6 Studio puts the manifest into the project's resource
      file, like the later Delphi versions do ("Enable runtime themes", "DPI awareness"). --- }

const
  RT_MANIFEST_ID = 24;
  ManifestMark = 'added by D6 Studio';
  ManifestComment = '<!-- ' + ManifestMark + ' (Project | Options | Application) -->';

{ Delphi 6 reads the project's .res itself (coreide70's Resutils.TResEntry.LoadFromStream) and,
  after a resource's data, skips "position mod 4" bytes instead of the padding up to the next
  multiple of 4: a resource whose size is 1 or 3 more than a multiple of 4 makes it misread the
  rest of the file - the last one fails with "Invalid resource file: Error reading file", one in
  the middle shifts the entries after it. The manifest is text: trailing spaces, which XML
  ignores, bring it to a multiple of 4 (spaces it already ends with are counted again). }
function PadManifest(const S: string): string;
var
  N: Integer;
begin
  N := Length(S);
  while (N > 0) and (S[N] = ' ') do Dec(N);
  Result := Copy(S, 1, N);
  if Result <> '' then
    while Length(Result) mod 4 <> 0 do Result := Result + ' ';
end;

const
  { a DPI awareness in the manifest's values: dpiAware's (Windows Vista to 8.1; true/pm is per
    monitor), dpiAwareness's first one (Windows 10 1607 on) }
  DpiAwareValues: array[TSdDpiAwareness] of string = ('', 'true', 'true/pm', 'true/pm');
  DpiAwarenessValues: array[TSdDpiAwareness] of string = ('unaware', 'system', 'permonitor', 'permonitorv2');

{ the index of S among Values, in any case; Missing when it is none of them }
function TextIndex(const S: string; const Values: array of string; Missing: Integer): Integer;
begin
  Result := AnsiIndexText(S, Values);
  if Result < 0 then Result := Missing;
end;

function ManifestAsked(Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel): Boolean;
begin
  Result := Themes or (Dpi <> daUnaware) or Utf8 or (Level <> elAsInvoker);
end;

{ the manifest for the options, '' when they ask for none. Every manifest also carries what a
  current program declares whatever the options say:
  - requestedExecutionLevel, as invoker unless Level says otherwise: without it Windows takes a
    32-bit program for one of before Vista - its writes into Program Files and HKLM go to the
    user's VirtualStore, and a name such as setup or update asks for elevation. In the asm.v2
    namespace, which Vista and later read as asm.v3's: Windows XP before SP3 can fail on the
    element in asm.v3's;
  - supportedOS Vista to 11: without Windows 10's GUID Windows answers the program as Windows 8
    (GetVersionEx 6.2) and keeps the compatibility behaviour of older versions for it;
  - longPathAware: paths beyond MAX_PATH where Windows 10 1607 or later has long paths enabled.
  DPI awareness in Microsoft's values: dpiAware for Windows Vista to 8.1 (true: system aware,
  true/pm: per monitor), dpiAwareness from Windows 10 1607 on, which takes precedence - per monitor
  v2 (Windows 10 1703) falls back to per monitor there. UTF-8: activeCodePage (Windows 10 1903 on;
  older ones ignore it, and the mark next to it makes the modernized RTL end the program there). }
function ManifestText(const AppName: string; Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean;
  Level: TSdExecutionLevel): string;
const
  Settings2016 = 'http://schemas.microsoft.com/SMI/2016/WindowsSettings';
begin
  Result := '';
  if not ManifestAsked(Themes, Dpi, Utf8, Level) then Exit;
  Result :=
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' + CRLF +
    ManifestComment + CRLF +
    '<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">' + CRLF +
    '  <assemblyIdentity type="win32" name="' + AppName + '" version="1.0.0.0" processorArchitecture="*"/>' + CRLF;
  if Themes then
    Result := Result +
      '  <dependency>' + CRLF +
      '    <dependentAssembly>' + CRLF +
      '      <assemblyIdentity type="win32" name="Microsoft.Windows.Common-Controls" version="6.0.0.0" ' +
        'processorArchitecture="*" publicKeyToken="6595b64144ccf1df" language="*"/>' + CRLF +
      '    </dependentAssembly>' + CRLF +
      '  </dependency>' + CRLF;
  Result := Result +
    '  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v2">' + CRLF +
    '    <security>' + CRLF +
    '      <requestedPrivileges>' + CRLF +
    '        <requestedExecutionLevel level="' + ExecutionLevelKeys[Level] + '" uiAccess="false"/>' + CRLF +
    '      </requestedPrivileges>' + CRLF +
    '    </security>' + CRLF +
    '  </trustInfo>' + CRLF +
    '  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1">' + CRLF +
    '    <application>' + CRLF +
    '      <!-- Windows Vista -->' + CRLF +
    '      <supportedOS Id="{e2011457-1546-43c5-a5fe-008deee3d3f0}"/>' + CRLF +
    '      <!-- Windows 7 -->' + CRLF +
    '      <supportedOS Id="{35138b9a-5d96-4fbd-8e2d-a2440225f93a}"/>' + CRLF +
    '      <!-- Windows 8 -->' + CRLF +
    '      <supportedOS Id="{4a2f28e3-53b9-4441-ba9c-d69d4a4a6e38}"/>' + CRLF +
    '      <!-- Windows 8.1 -->' + CRLF +
    '      <supportedOS Id="{1f676c76-80e1-4239-95bb-83d0f6d0da78}"/>' + CRLF +
    '      <!-- Windows 10 and Windows 11 -->' + CRLF +
    '      <supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/>' + CRLF +
    '    </application>' + CRLF +
    '  </compatibility>' + CRLF +
    '  <application xmlns="urn:schemas-microsoft-com:asm.v3">' + CRLF +
    '    <windowsSettings>' + CRLF;
  if Dpi <> daUnaware then
    Result := Result +
      '      <dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">' + DpiAwareValues[Dpi] +
        '</dpiAware>' + CRLF;
  if Dpi = daPerMonitorV2 then
    Result := Result +
      '      <dpiAwareness xmlns="' + Settings2016 + '">PerMonitorV2, PerMonitor</dpiAwareness>' + CRLF;
  Result := Result +
    '      <longPathAware xmlns="' + Settings2016 + '">true</longPathAware>' + CRLF;
  { the comment makes the modernized RTL end the program where Windows ignores activeCodePage
    (before Windows 10 1903): its text is compiled as UTF-8 }
  if Utf8 then
    Result := Result +
      '      <!-- requires activeCodePage UTF-8: Windows 10 version 1903 or later -->' + CRLF +
      '      <activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage>' + CRLF;
  Result := PadManifest(Result +
    '    </windowsSettings>' + CRLF +
    '  </application>' + CRLF +
    '</assembly>' + CRLF);
end;

{ a manifest without D6 Studio's comment line: two that differ only there are the same (it named
  the option's page, which was given as Linker before) - no project's .res is written again for
  a comment }
function ManifestBody(const S: string): string;
var
  I, J: Integer;
begin
  Result := S;
  I := Pos('<!-- ' + ManifestMark, Result);
  if I = 0 then Exit;
  J := I;
  while (J < Length(Result)) and (Copy(Result, J, 3) <> '-->') do Inc(J);
  Delete(Result, I, J + 3 - I);
end;

{ what a manifest of the options does, for Messages }
function ManifestSummary(Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel): string;

  procedure Add(const Part: string);
  begin
    if Result <> '' then Result := Result + ', ';
    Result := Result + Part;
  end;

begin
  Result := '';
  if Themes then Add('the visual styles of Windows');
  if Dpi <> daUnaware then Add('DPI awareness ' + DpiAwarenessTexts[Dpi]);
  if Utf8 then Add('UTF-8 code page');
  if Level <> elAsInvoker then Add('execution level ' + ExecutionLevelKeys[Level]);
  Result := Result + ' (Project | Options | Application)';
end;

{ the value of the first element of the local name Element - any namespace prefix - in a manifest
  in lower case: its text, or its attribute Attribute; '' when there is none }
function ManifestValue(const Text, Element, Attribute: string): string;
var
  P, E, Q: Integer;
  Tag: string;
begin
  Result := '';
  P := Pos(Element, Text);
  while P > 0 do
  begin
    E := P + Length(Element);
    if (P > 1) and (Text[P - 1] in ['<', ':']) and (E <= Length(Text)) and
      (Text[E] in [' ', #9, #13, #10, '>', '/']) then
    begin
      while (E <= Length(Text)) and (Text[E] <> '>') do Inc(E);
      if Attribute = '' then
      begin
        Q := E + 1;
        while (Q <= Length(Text)) and (Text[Q] <> '<') do Inc(Q);
        Result := Trim(Copy(Text, E + 1, Q - E - 1));
      end
      else
      begin
        Tag := Copy(Text, P, E - P);
        Q := Pos(Attribute + '=', Tag);
        if Q > 0 then
        begin
          Tag := Copy(Tag, Q + Length(Attribute) + 2, MaxInt);      // after the opening quote
          Q := 1;
          while (Q <= Length(Tag)) and not (Tag[Q] in ['"', '''']) do Inc(Q);
          Result := Copy(Tag, 1, Q - 1);
        end;
      end;
      Exit;
    end;
    P := PosEx(Element, Text, P + 1);
  end;
end;

procedure ManifestDeclares(const Text: string; out Dpi: TSdDpiAwareness; out Utf8: Boolean;
  out Level: TSdExecutionLevel);
var
  T, S, Aware: string;
  I: Integer;
begin
  T := LowerCase(Text);
  { dpiAwareness (Windows 10 1607 on) takes precedence: Windows takes its first value it knows,
    else dpiAware's - "per monitor" is true/pm's other spelling }
  S := ManifestValue(T, 'dpiawareness', '');
  I := Pos(',', S);
  if I > 0 then S := Copy(S, 1, I - 1);
  Aware := ManifestValue(T, 'dpiaware', '');
  if Aware = 'per monitor' then Aware := DpiAwareValues[daPerMonitor];
  Dpi := TSdDpiAwareness(TextIndex(Trim(S), DpiAwarenessValues,
    TextIndex(Aware, DpiAwareValues, Ord(daUnaware))));
  Utf8 := ManifestValue(T, 'activecodepage', '') = 'utf-8';
  Level := TSdExecutionLevel(TextIndex(ManifestValue(T, 'requestedexecutionlevel', 'level'),
    ExecutionLevelKeys, Ord(elAsInvoker)));
end;

{ a manifest of the project's own that declares nothing but what the options set - the elements of
  ManifestText alone: the visual styles' dependency and no other, the execution level without uiAccess,
  supportedOS, the DPI awareness, longPathAware, activeCodePage UTF-8 or Legacy -, and nothing the
  options Themes, Dpi, Utf8 and Level would drop: the visual styles, UTF-8, a DPI awareness other than
  unaware and an execution level other than as invoker it declares are the options' too (they may add to
  it). In <project>.res the one the options give replaces it (EnsureProjectRes), losing no more than its
  identity's name and version: a manifest written by hand before the options existed then follows
  Project | Options | Application }
function AdoptableManifest(const Text: string; Themes: Boolean; Dpi: TSdDpiAwareness; Utf8: Boolean;
  Level: TSdExecutionLevel): Boolean;
const
  Elements: array[0..15] of string = ('assembly', 'assemblyidentity', 'dependency', 'dependentassembly',
    'trustinfo', 'security', 'requestedprivileges', 'requestedexecutionlevel', 'compatibility', 'application',
    'supportedos', 'windowssettings', 'dpiaware', 'dpiawareness', 'longpathaware', 'activecodepage');
var
  T, Name, CodePage: string;
  I, J, Deps: Integer;
  HasDpi: TSdDpiAwareness;
  HasUtf8: Boolean;
  HasLevel: TSdExecutionLevel;
begin
  Result := False;
  T := LowerCase(Text);
  Deps := 0;
  I := Pos('<', T);
  while I > 0 do
  begin
    if Copy(T, I, 4) = '<!--' then
    begin
      J := PosEx('-->', T, I + 4);
      if J = 0 then Exit;
      I := PosEx('<', T, J + 3);
      Continue;
    end;
    { an element's opening tag; the declaration and closing tags say nothing }
    if (I < Length(T)) and not (T[I + 1] in ['/', '?']) then
    begin
      J := I + 1;
      while (J <= Length(T)) and not (T[J] in [' ', #9, #13, #10, '/', '>']) do Inc(J);
      Name := Copy(T, I + 1, J - I - 1);
      Delete(Name, 1, Pos(':', Name));                          // a namespace prefix
      if TextIndex(Name, Elements, -1) < 0 then Exit;
      if Name = 'dependentassembly' then Inc(Deps);
    end;
    I := PosEx('<', T, I + 1);
  end;
  CodePage := ManifestValue(T, 'activecodepage', '');
  if (Deps > 1) or ((Deps = 1) and ((Pos('microsoft.windows.common-controls', T) = 0) or not Themes)) or
    (ManifestValue(T, 'requestedexecutionlevel', 'uiaccess') = 'true') or
    not ((CodePage = '') or (CodePage = 'utf-8') or (CodePage = 'legacy')) then Exit;
  ManifestDeclares(Text, HasDpi, HasUtf8, HasLevel);
  Result := (not HasUtf8 or Utf8) and ((HasDpi = daUnaware) or (HasDpi = Dpi)) and
    ((HasLevel = elAsInvoker) or (HasLevel = Level));
end;

function ManifestMisses(Dpi: TSdDpiAwareness; Utf8: Boolean; Level: TSdExecutionLevel;
  HasDpi: TSdDpiAwareness; HasUtf8: Boolean; HasLevel: TSdExecutionLevel): string;
begin
  if Dpi = HasDpi then Dpi := daUnaware;
  if Level = HasLevel then Level := elAsInvoker;
  Utf8 := Utf8 and not HasUtf8;
  if ManifestAsked(False, Dpi, Utf8, Level) then Result := ManifestSummary(False, Dpi, Utf8, Level)
  else Result := '';
end;

{ the index of the (first) manifest - a resource of type 24 - among the entries of a .res, -1 =
  none }
function ManifestIndex(const Items: TResItems): Integer;
begin
  Result := 0;
  while (Result <= High(Items)) and (Items[Result].TypeId <> RT_MANIFEST_ID) do Inc(Result);
  if Result > High(Items) then Result := -1;
end;

function ValidResFile(const ResFile: string): Boolean;
var
  Items: TResItems;
begin
  try
    Result := FileExists(ResFile) and ReadRes(ReadFileU(ResFile), Items);
  except
    Result := False;
  end;
end;

function IsIdeManifest(const Data: string): Boolean;
begin
  Result := Pos(ManifestMark, Data) > 0;
end;

function OwnManifestText(Project: TSdProject): string;
var
  Themes, Utf8: Boolean;
  Dpi: TSdDpiAwareness;
  Level: TSdExecutionLevel;
begin
  Project.ManifestOptions(Themes, Dpi, Utf8, Level);
  Result := ManifestText(ChangeFileExt(ExtractFileName(Project.FileName), ''), True, Dpi, Utf8, Level);
  Result := PadManifest(StringReplace(Result, ManifestComment + CRLF, '', []));
end;

{ ---------------------------------------------------------------- Run's debug information }

function DebugInfoDir: string;
begin
  Result := SettingsDir + 'Debug\';
end;

{ the part of the name that stays for a program: its name and a hash of its full path }
function DebugInfoStem(const ExeName: string): string;
var
  S: string;
  I: Integer;
  H: Cardinal;
begin
  S := AnsiUpperCase(ExpandFileName(ExeName));
  H := 0;
  for I := 1 to Length(S) do H := ((H shl 5) or (H shr 27)) xor Ord(S[I]);
  Result := ChangeFileExt(ExtractFileName(ExeName), '') + '-' + IntToHex(H, 8);
end;

{ the bytes of a program as a number: which build it is }
function ContentHash(const Data: string): Cardinal;
var
  I: Integer;
begin
  Result := Length(Data);
  for I := 1 to Length(Data) do Result := ((Result shl 5) or (Result shr 27)) xor Ord(Data[I]);
end;

function DebugInfoFile(const ExeName: string): string;
var
  B, Stem: string;
  SR: TSearchRec;
begin
  Result := '';
  { only a program that has Run's debug information is read: not every DLL the debugged program
    loads (MoveDebugInfo keeps one file per stem) }
  Stem := DebugInfoDir + DebugInfoStem(ExeName) + '-';
  if FindFirst(Stem + '*.tds', faAnyFile, SR) = 0 then
  begin
    FindClose(SR);
    if FileExistsU(ExeName) then
      try
        B := ReadFileU(ExeName);
        if PEOffset(B) <> 0 then
        begin
          Result := Stem + IntToHex(ContentHash(B), 8) + '.tds';
          if not FileExists(Result) then Result := '';
        end;
      except
        Result := '';
      end;
  end;
  { a C++Builder build (bpr2mak and make) leaves the TD32 block beside the program, in
    <program>.tds, instead of in it - unless that file is older than the program, a former
    build's symbols }
  if Result = '' then
  begin
    B := ChangeFileExt(ExeName, '.tds');
    if FileExistsU(B) and (FileAge(B) >= FileAge(ExeName)) then Result := B;
  end;
end;

function DebugMapFile(const ExeName: string): string;
var
  B, Stem: string;
  SR: TSearchRec;
begin
  Result := '';
  Stem := DebugInfoDir + DebugInfoStem(ExeName) + '-';
  if FindFirst(Stem + '*.map', faAnyFile, SR) <> 0 then Exit;
  FindClose(SR);
  try
    B := ReadFileU(ExeName);
  except
    Exit;
  end;
  if PEOffset(B) = 0 then Exit;
  Result := Stem + IntToHex(ContentHash(B), 8) + '.map';
  if not FileExists(Result) then Result := '';
end;

{ the detailed map Map kept as the DebugMapFile of the program whose bytes are B now - the only one of the
  program's -, taken from where the linker wrote it when Drop }
procedure KeepDebugMap(const ExeName, B, Map: string; Drop: Boolean);
var
  Stem: string;
  SR: TSearchRec;
begin
  try
    ForceDirectories(DebugInfoDir);
    Stem := DebugInfoStem(ExeName) + '-';
    if FindFirst(DebugInfoDir + Stem + '*.map', faAnyFile, SR) = 0 then
    begin
      repeat
        DeleteFile(DebugInfoDir + SR.Name);
      until FindNext(SR) <> 0;
      FindClose(SR);
    end;
    if not FileExistsU(Map) then Exit;
    WriteFileU(DebugInfoDir + Stem + IntToHex(ContentHash(B), 8) + '.map', ReadFileU(Map));
    if Drop then DeleteFileU(Map);
  except
    on E: EInOutError do ;
  end;
end;
function CutDebugInfo(const ExeName: string; var B: string): Boolean;
var
  Stem, Block: string;
  PE, Opt, Dirs, N, Last, Raw, Size, Base: Integer;
  Init: Cardinal;
  SR: TSearchRec;

  function D(Ofs: Integer): Cardinal;
  begin
    Result := PEDWord(B, Ofs);
  end;

  procedure SetD(Ofs: Integer; V: Cardinal);
  begin
    SetPEDWord(B, Ofs, V);
  end;

begin
  Result := False;
  try
    Last := TD32Section(B, Base);
    if Last = 0 then Exit;
    Size := Length(B);
    PE := PEOffset(B);
    N := PEWord(B, PE + 6);
    Opt := PE + 24;
    Dirs := PEDirectories(B, PE);
    Raw := Integer(D(Last + 20));
    ForceDirectories(DebugInfoDir);
    { only the newest build's block is kept for a program }
    Stem := DebugInfoStem(ExeName) + '-';
    if FindFirst(DebugInfoDir + Stem + '*.tds', faAnyFile, SR) = 0 then
    begin
      repeat
        DeleteFile(DebugInfoDir + SR.Name);
      until FindNext(SR) <> 0;
      FindClose(SR);
    end;
    Block := Copy(B, Base + 1, Size - Base);
    { the section out of the program: one fewer, the image ends where it began, no debug
      directory, its data no longer counted }
    if D(Last + 36) and $40 <> 0 then
    begin
      Init := D(Opt + 8);
      if Init >= D(Last + 16) then SetD(Opt + 8, Init - D(Last + 16));
    end;
    SetD(Opt + 56, D(Last + 12));
    { the debug directory (the seventh), a 32-bit or a 64-bit program's }
    SetD(Dirs + 6 * 8, 0);
    SetD(Dirs + 6 * 8 + 4, 0);
    FillChar(B[Last + 1], 40, 0);
    SetPEWord(B, PE + 6, N - 1);
    B := Copy(B, 1, Raw);
    { a header that carries a checksum (ModernizeProgramHeader) keeps a right one }
    if D(Opt + 64) <> 0 then SetPEChecksum(B, PE);
    { named after the program as it is from now on }
    WriteFileU(DebugInfoDir + Stem + IntToHex(ContentHash(B), 8) + '.tds', Block);
    Result := True;
  except
    Result := False;
  end;
end;

{ the symbol table of a detailed map file (SdDiag.TSymHeader), '' when there is none }
function MapSymbolTable(const MapName, ExeName: string): string;
var
  Info: TTD32Info;
begin
  Result := '';
  if not FileExists(MapName) then Exit;
  Info := TTD32Info.Create;
  try
    if Info.LoadFromMap(MapName, ExeName) then Result := Info.SymbolTable;
  finally
    Info.Free;
  end;
end;

function FinishProgram(const ExeName: string; Major, Minor: Word; MoveDebug: Boolean;
  const SymbolMap: string; Room: Boolean; const RunMap: string; DropMap: Boolean; const ArchiveMap: string): Boolean;
var
  H: THandle;
  B, Symbols: string;
  PE, Changed, At: Integer;
  Header: Boolean;
begin
  Result := False;
  try
    { read before the program is opened for writing: the map reader reads its section table }
    if SymbolMap <> '' then Symbols := MapSymbolTable(SymbolMap, ExeName) else Symbols := '';
    B := ReadProgram(ExeName, H);
    try
      PE := PEOffset(B);
      if PE = 0 then Exit;
      Changed := MaxInt;
      Header := (Major <> 0) and ModernizeHeader(B, Major, Minor);
      if (Symbols <> '') and AddProgramSection(B, SymSectionName, Symbols, Changed) then Result := True;
      if Room and AddProgramRoom(B, PatchRoomName, PatchRoomSize, At) then
      begin
        if At < Changed then Changed := At;
        Result := True;
      end;
      { a build the archive keeps tells its reports' builds apart by its checksum: one the linker left 0 is set }
      if (ArchiveMap <> '') and (PEDWord(B, PE + 24 + 64) = 0) then Result := True;
      { a modern header's checksum, or one the linker wrote, right for the bytes as they are }
      if Header or (Result and ((PEDWord(B, PE + 24 + 64) <> 0) or (ArchiveMap <> ''))) then
      begin
        SetPEChecksum(B, PE);
        Result := True;
      end;
      { the checksum made right again for the bytes that stay }
      if MoveDebug and CutDebugInfo(ExeName, B) then Result := True;
      if Result then WriteProgramBack(H, B, Changed);
    finally
      CloseHandle(H);
    end;
    if RunMap <> '' then KeepDebugMap(ExeName, B, RunMap, DropMap);
    if ArchiveMap <> '' then
      ArchiveBuild(ExtractFileName(ExeName), ArchiveMap, Copy(B, 1, 4096), PEDWord(B, PE + 24 + 64), PEDWord(B, PE + 80));
  except
    Result := False;
  end;
end;

function MoveDebugInfo(const ExeName: string): Boolean;
begin
  Result := FinishProgram(ExeName, 0, 0, True, '');
end;
function EnsureProjectRes(const ProjectFile, Source: string; Themes: Boolean; Dpi: TSdDpiAwareness;
  Utf8: Boolean; Level: TSdExecutionLevel; var Note: string): Boolean;
var
  ResFile, Text: string;
  RS: TStream;
  Items: TResItems;
  K: Integer;
  Ours, Adopted: Boolean;
begin
  Result := False;
  Note := '';
  ResFile := ChangeFileExt(ProjectFile, '.res');
  if not LinksProjectRes(Source) then Exit;
  try
    if not FileExists(ResFile) then
    begin
      // the Delphi IDE creates <project>.res (the application icon) when $R *.res asks for it
      RS := DefaultIconStream;
      try
        WriteIconRes(RS, ResFile);
        Result := True;
      finally
        RS.Free;
      end;
    end;
    if not ReadRes(ReadFileU(ResFile), Items) then Exit;      // not a 32-bit .res: left alone
    K := ManifestIndex(Items);
    Ours := (K >= 0) and IsIdeManifest(Items[K].Data);
    Adopted := (K >= 0) and not Ours and AdoptableManifest(Items[K].Data, Themes, Dpi, Utf8, Level);
    if Adopted then Ours := True;
    if (K >= 0) and not Ours then Exit;                         // the project's own manifest stays
    Text := ManifestText(ChangeFileExt(ExtractFileName(ProjectFile), ''), Themes, Dpi, Utf8, Level);
    { D6 Studio's manifest as the options want it: kept; another one (other options, or an
      earlier version's - the first ones were for x86 only, which a 64-bit program cannot load)
      is replaced }
    if Ours and (Text <> '') and (Pos(ManifestBody(Text), ManifestBody(Items[K].Data)) > 0) then Exit;
    if Ours then DeleteResItem(Items, K);
    if Text <> '' then
    begin
      WriteFileU(ResFile, JoinRes(Items) + ResEntry(RT_MANIFEST_ID, 1, '', $1030, Text));
      Result := True;
      if Adopted then Note := 'of the project''s own replaced'
      else if Ours then Note := 'updated'
      else Note := 'added';
      Note := Format('%s: manifest %s - %s', [ExtractFileName(ResFile), Note, ManifestSummary(Themes, Dpi, Utf8, Level)]);
    end
    else if Ours then
    begin
      WriteFileU(ResFile, JoinRes(Items));
      Result := True;
      Note := ExtractFileName(ResFile) + ': manifest removed (Project | Options | Application)';
    end;
  except
    Result := False;
  end;
end;

procedure NewProjectRes(const ProjectFile: string);
var
  Note: string;
begin
  EnsureProjectRes(ProjectFile, '{$R *.res}', True, daUnaware, False, elAsInvoker, Note);
end;

{ the icon group GroupName of the program file FileName as an .ico stream; False when it has none }
function ModuleIcon(const FileName, GroupName: string; Ico: TStream): Boolean;
var
  Lib: HMODULE;
  H: HRSRC;
  Data: string;
  Entries: TSdIconEntries;
  Ids: TSdIds;
  I: Integer;

  function ResourceData(H: HRSRC): string;
  var
    Size: DWORD;
    P: Pointer;
  begin
    Result := '';
    Size := SizeofResource(Lib, H);
    if Size = 0 then Exit;
    P := LockResource(LoadResource(Lib, H));
    if P = nil then Exit;
    SetLength(Result, Size);
    Move(P^, Result[1], Size);
  end;

begin
  Result := False;
  Lib := LoadLibraryEx(PChar(FileName), 0, LOAD_LIBRARY_AS_DATAFILE);
  if Lib = 0 then Exit;
  try
    H := FindResource(Lib, PChar(GroupName), RT_GROUP_ICON);
    if H = 0 then Exit;
    Data := ResourceData(H);
    if Data = '' then Exit;
    if not ReadGroupDir(Data, False, Entries, Ids) then Exit;
    for I := 0 to High(Entries) do
    begin
      H := FindResource(Lib, MakeIntResource(Ids[I]), RT_ICON);
      if H = 0 then Exit;
      SetEntryResData(Entries[I], ResourceData(H), False);
      if Entries[I].Data = '' then Exit;
    end;
    Data := WriteIconFile(Entries, False);
    if Data = '' then Exit;
    Ico.WriteBuffer(Data[1], Length(Data));
    Ico.Position := 0;
    Result := True;
  finally
    FreeLibrary(Lib);
  end;
end;

{ An .ico stream kept as the image C++Builder 6's Project1.res holds: its 32 x 32, 16-colour
  image - else a 32 x 32 one with the fewest colours, else the one with the fewest. C++Builder 6
  gives a new project that one image, not the whole MAINICON group of bcb.exe (which adds the
  16 x 16 and 256-colour images, about 4 KB, that its own project resources never carry); a
  stream that is no icon is left as it is. }
procedure KeepCppProjectIconImage(Ico: TMemoryStream);
var
  Entries, One: TSdIconEntries;
  Cursor: Boolean;
  Best, I: Integer;
  Data: string;
begin
  if not ReadIconFile(StreamBytes(Ico), Cursor, Entries) or Cursor or (Length(Entries) = 0) then Exit;
  Best := -1;
  for I := 0 to High(Entries) do
    if (Entries[I].Width = 32) and (Entries[I].Height = 32) and (Entries[I].BitCount = 4) then
    begin
      Best := I;
      Break;
    end;
  if Best < 0 then
    for I := 0 to High(Entries) do
      if (Entries[I].Width = 32) and (Entries[I].Height = 32) and
         ((Best < 0) or (Entries[I].BitCount < Entries[Best].BitCount)) then
        Best := I;
  if Best < 0 then
    for I := 0 to High(Entries) do
      if (Best < 0) or (Entries[I].BitCount < Entries[Best].BitCount) then Best := I;
  if Best < 0 then Exit;
  SetLength(One, 1);
  One[0] := Entries[Best];
  Data := WriteIconFile(One, False);
  if Data = '' then Exit;
  Ico.Clear;
  Ico.WriteBuffer(Data[1], Length(Data));
  Ico.Position := 0;
end;

procedure NewCppProjectRes(const ProjectFile: string);
var
  ResFile: string;
  Ico: TMemoryStream;
  RS: TResourceStream;
begin
  ResFile := ChangeFileExt(ProjectFile, '.res');
  Ico := TMemoryStream.Create;
  try
    { C++Builder 6's default icon, as its own new projects have it }
    if not ModuleIcon(DelphiRoot + '\Bin\bcb.exe', 'MAINICON', Ico) then
    begin
      { no C++Builder beside the IDE: the icon of the IDE's own new projects }
      Ico.Clear;
      RS := TResourceStream.Create(HInstance, 'DEFAULTICON', RT_RCDATA);
      try
        Ico.CopyFrom(RS, 0);
      finally
        RS.Free;
      end;
    end
    else
      KeepCppProjectIconImage(Ico);
    if Ico.Size > 0 then
    begin
      Ico.Position := 0;
      SetProjectIcon(ResFile, Ico);
    end;
  finally
    Ico.Free;
  end;
end;

{ the manifest of a Win32 C++Builder project in its .res: the options of Project | Options |
  Application. Only Target Windows Windows 10 1903 or later (UTF-8 code page) gets one - the
  older defaults (Vista, XP) keep the .res as it is. A manifest of the project's own stays;
  D6 Studio's earlier manifest is updated. }
function UpdateCppManifest(Project: TSdProject): Boolean;
var
  ResFile, Text: string;
  Items: TResItems;
  K: Integer;
  Themes, Utf8: Boolean;
  Dpi: TSdDpiAwareness;
  Level: TSdExecutionLevel;
  Ours, Adopted: Boolean;
begin
  Result := False;
  if (Project = nil) or Project.IsDefaults or not Project.IsCpp then Exit;
  if (Project.Platform <> spWin32) or SameText(ExtractFileExt(Project.FileName), '.bpk') then Exit;
  if SameText(ExtractFileExt(Project.ExeName), '.dll') then Exit;
  if Project.TargetWindows <> twWindows10Utf8 then Exit;
  ResFile := ChangeFileExt(Project.FileName, '.res');
  if not FileExists(ResFile) then Exit;
  try
    if not ReadRes(ReadFileU(ResFile), Items) then Exit;
    Project.ManifestOptions(Themes, Dpi, Utf8, Level);
    K := ManifestIndex(Items);
    Ours := (K >= 0) and IsIdeManifest(Items[K].Data);
    Adopted := (K >= 0) and not Ours and AdoptableManifest(Items[K].Data, Themes, Dpi, Utf8, Level);
    if Adopted then Ours := True;
    if (K >= 0) and not Ours then Exit;                       // the project's own manifest stays
    Text := ManifestText(ChangeFileExt(ExtractFileName(Project.FileName), ''), Themes, Dpi, Utf8, Level);
    if Text = '' then Exit;
    if Ours and (Pos(ManifestBody(Text), ManifestBody(Items[K].Data)) > 0) then Exit;
    if Ours then DeleteResItem(Items, K);
    WriteFileU(ResFile, JoinRes(Items) + ResEntry(RT_MANIFEST_ID, 1, '', $1030, Text));
    Result := True;
  except
    Result := False;
  end;
end;

var
  BcbIcon: HICON = 0;
  BcbIconTried: Boolean = False;

function BcbDefaultFormIcon: HICON;
var
  Ico: TMemoryStream;
  Entries: TSdIconEntries;
  Cursor: Boolean;
  Best, I: Integer;
  Data: string;
begin
  if BcbIconTried then
  begin
    Result := BcbIcon;
    Exit;
  end;
  BcbIconTried := True;
  Result := 0;
  Ico := TMemoryStream.Create;
  try
    if not ModuleIcon(DelphiRoot + '\Bin\bcb.exe', 'MAINICON', Ico) then Exit;
    if not ReadIconFile(StreamBytes(Ico), Cursor, Entries) or Cursor then Exit;
    Best := -1;
    for I := 0 to High(Entries) do
      if (Entries[I].Width = 32) and (Entries[I].Height = 32) and
         ((Best < 0) or (Entries[I].BitCount > Entries[Best].BitCount)) then
        Best := I;
    if Best < 0 then
      for I := 0 to High(Entries) do
        if (Best < 0) or (Entries[I].Width > Entries[Best].Width) then Best := I;
    if Best < 0 then Exit;
    Data := EntryResData(Entries[Best], False);
    if Data <> '' then
      BcbIcon := CreateIconFromResourceEx(PByte(Data), Length(Data), True, $00030000,
        0, 0, LR_DEFAULTCOLOR);
    Result := BcbIcon;
  finally
    Ico.Free;
  end;
end;

{ ---------------------------------------------------------------- templates }

function NewApplicationSource(const ProjName, UnitName, FormName: string): string;
begin
  Result :=
    'program ' + ProjName + ';' + CRLF + CRLF +
    'uses' + CRLF +
    '  Forms,' + CRLF +
    '  ' + UnitName + ' in ''' + UnitName + '.pas'' {' + FormName + '};' + CRLF + CRLF +
    '{$R *.res}' + CRLF + CRLF +
    'begin' + CRLF +
    '  Application.Initialize;' + CRLF +
    '  Application.CreateForm(T' + FormName + ', ' + FormName + ');' + CRLF +
    '  Application.Run;' + CRLF +
    'end.' + CRLF;
end;

{ the unit of a new module as Delphi 6 writes it: its uses clause Uses_ (the lines, indented,
  without the semicolon), the class T<Name> of Ancestor, the module's global variable when
  WithVar (a frame has none), its form file linked }
function ModuleUnitSource(const UnitName, Name, Ancestor, Uses_: string; WithVar: Boolean): string;
begin
  Result :=
    'unit ' + UnitName + ';' + CRLF + CRLF +
    'interface' + CRLF + CRLF +
    'uses' + CRLF +
    Uses_ + ';' + CRLF + CRLF +
    'type' + CRLF +
    '  T' + Name + ' = class(' + Ancestor + ')' + CRLF +
    '  private' + CRLF +
    '    { Private declarations }' + CRLF +
    '  public' + CRLF +
    '    { Public declarations }' + CRLF +
    '  end;' + CRLF + CRLF;
  if WithVar then Result := Result + 'var' + CRLF + '  ' + Name + ': T' + Name + ';' + CRLF + CRLF;
  Result := Result + 'implementation' + CRLF + CRLF + '{$R *.dfm}' + CRLF + CRLF + 'end.' + CRLF;
end;

function NewFormUnitSource(const UnitName, FormName: string; const Ancestor: string = 'TForm';
  const AncestorUnit: string = ''): string;
var
  Uses_: string;
begin
  Uses_ := 'Dialogs';
  if AncestorUnit <> '' then Uses_ := Uses_ + ', ' + AncestorUnit;
  Result := ModuleUnitSource(UnitName, FormName, Ancestor,
    '  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,' + CRLF + '  ' + Uses_, True);
end;

function NewFormDfm(const FormName: string; Phone: Boolean): string;
var
  Head, Size: string;
begin
  { a phone's form without AutoScroll: the VCL then stores its client size (ClientWidth / ClientHeight) at every save
    instead of the window's, so the designed size never depends on the frame of the system that saved it }
  if Phone then
  begin
    Head := '  AutoScroll = False' + CRLF;
    Size := '  ClientHeight = 640' + CRLF + '  ClientWidth = 360' + CRLF;
  end
  else
  begin
    Head := '  Width = 696' + CRLF + '  Height = 480' + CRLF;
    Size := '';
  end;
  Result :=
    'object ' + FormName + ': T' + FormName + CRLF +
    '  Left = 192' + CRLF +
    '  Top = 107' + CRLF +
    Head +
    '  Caption = ''' + FormName + '''' + CRLF +
    Size +
    '  Color = clBtnFace' + CRLF +
    '  Font.Charset = DEFAULT_CHARSET' + CRLF +
    '  Font.Color = clWindowText' + CRLF +
    '  Font.Height = -11' + CRLF +
    '  Font.Name = ''Tahoma''' + CRLF +
    '  Font.Style = []' + CRLF +
    '  OldCreateOrder = False' + CRLF +
    '  Position = poScreenCenter' + CRLF +
    '  PixelsPerInch = 96' + CRLF +
    '  TextHeight = 13' + CRLF +
    'end' + CRLF;
end;

function NewInheritedFormDfm(const FormName: string): string;
begin
  Result :=
    'inherited ' + FormName + ': T' + FormName + CRLF +
    '  Caption = ''' + FormName + '''' + CRLF +
    '  PixelsPerInch = 96' + CRLF +
    '  TextHeight = 13' + CRLF +
    'end' + CRLF;
end;

function NewUnitSource(const UnitName: string): string;
begin
  Result :=
    'unit ' + UnitName + ';' + CRLF + CRLF +
    'interface' + CRLF + CRLF +
    'implementation' + CRLF + CRLF +
    'end.' + CRLF;
end;

function NewDataModuleSource(const UnitName, ModuleName: string): string;
begin
  Result := ModuleUnitSource(UnitName, ModuleName, 'TDataModule', '  SysUtils, Classes', True);
end;

function NewDataModuleDfm(const ModuleName: string): string;
begin
  Result :=
    'object ' + ModuleName + ': T' + ModuleName + CRLF +
    '  OldCreateOrder = False' + CRLF +
    '  Left = 192' + CRLF +
    '  Top = 107' + CRLF +
    '  Height = 150' + CRLF +
    '  Width = 215' + CRLF +
    'end' + CRLF;
end;

function NewFrameSource(const UnitName, FrameName: string): string;
begin
  Result := ModuleUnitSource(UnitName, FrameName, 'TFrame',
    '  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, ' + CRLF + '  Dialogs', False);
end;

function NewFrameDfm(const FrameName: string): string;
begin
  Result :=
    'object ' + FrameName + ': T' + FrameName + CRLF +
    '  Left = 0' + CRLF +
    '  Top = 0' + CRLF +
    '  Width = 320' + CRLF +
    '  Height = 240' + CRLF +
    '  TabOrder = 0' + CRLF +
    'end' + CRLF;
end;

function NewConsoleSource(const ProjName: string; LinkRes: Boolean = False): string;
begin
  Result :=
    'program ' + ProjName + ';' + CRLF + CRLF +
    '{$APPTYPE CONSOLE}' + CRLF + CRLF +
    'uses' + CRLF +
    '  SysUtils;' + CRLF + CRLF;
  if LinkRes then Result := Result + '{$R *.res}' + CRLF + CRLF;
  Result := Result +
    'begin' + CRLF +
    '  { TODO -oUser -cConsole Main : Insert code here }' + CRLF +
    'end.' + CRLF;
end;

function NewTestProjectSource(const ProjName: string): string;
begin
  Result :=
    'program ' + ProjName + ';' + CRLF + CRLF +
    'uses' + CRLF +
    '  Forms,' + CRLF +
    '  TestFramework,' + CRLF +
    '  GUITestRunner;' + CRLF + CRLF +
    '{$R *.res}' + CRLF + CRLF +
    'begin' + CRLF +
    '  Application.Initialize;' + CRLF +
    '  GUITestRunner.RunRegisteredTests;' + CRLF +
    'end.' + CRLF;
end;

function NewTestCaseSource(const UnitName, TestedUnit, AClass: string; Component: Boolean; Methods: TStrings): string;
var
  Name, Field, Decl, Impl, Target, M: string;
  Done: TStringList;
  I: Integer;
begin
  if AClass <> '' then Target := AClass else Target := TestedUnit;
  Name := Target;
  if (Length(Name) > 1) and (UpCase(Name[1]) = 'T') and (Name[2] in ['A'..'Z']) then Delete(Name, 1, 1);
  Name := 'TTest' + Name;
  Field := '';
  if AClass <> '' then Field := 'F' + Copy(Name, 6, MaxInt);
  Decl := '';
  Impl := '';
  Done := TStringList.Create;
  try
    Done.Sorted := True;
    Done.Duplicates := dupIgnore;
    for I := 0 to Methods.Count - 1 do
    begin
      M := 'Test' + Methods[I];
      if Done.IndexOf(M) >= 0 then Continue;           // overloads: one test
      Done.Add(M);
      Decl := Decl + '    procedure ' + M + ';' + CRLF;
      Impl := Impl + 'procedure ' + Name + '.' + M + ';' + CRLF + 'begin' + CRLF +
        '  Fail(''Write the test of ' + Target + '.' + Methods[I] + ''');' + CRLF + 'end;' + CRLF + CRLF;
    end;
  finally
    Done.Free;
  end;
  Result := 'unit ' + UnitName + ';' + CRLF + CRLF +
    'interface' + CRLF + CRLF +
    'uses' + CRLF +
    '  TestFramework, ' + TestedUnit + ';' + CRLF + CRLF +
    'type' + CRLF +
    '  ' + Name + ' = class(TTestCase)' + CRLF;
  if Field <> '' then Result := Result + '  private' + CRLF + '    ' + Field + ': ' + AClass + ';' + CRLF;
  Result := Result +
    '  public' + CRLF +
    '    procedure SetUp; override;' + CRLF +
    '    procedure TearDown; override;' + CRLF +
    '  published' + CRLF + Decl +
    '  end;' + CRLF + CRLF +
    'implementation' + CRLF + CRLF +
    'procedure ' + Name + '.SetUp;' + CRLF + 'begin' + CRLF;
  if Field <> '' then
    if Component then Result := Result + '  ' + Field + ' := ' + AClass + '.Create(nil);' + CRLF
    else Result := Result + '  ' + Field + ' := ' + AClass + '.Create;' + CRLF;
  Result := Result + 'end;' + CRLF + CRLF +
    'procedure ' + Name + '.TearDown;' + CRLF + 'begin' + CRLF;
  if Field <> '' then Result := Result + '  ' + Field + '.Free;' + CRLF;
  Result := Result + 'end;' + CRLF + CRLF + Impl +
    'initialization' + CRLF +
    '  RegisterTest(' + Name + '.Suite);' + CRLF +
    'end.' + CRLF;
end;

{ Delphi 6's new package (File | New | Package): its switches written into the source, design
  and run time, requires rtl }
function NewPackageSource(const PackageName: string; const Description: string = '';
  const Requires: string = 'rtl'): string;
var
  Desc, Req: string;
begin
  if Description <> '' then
    Desc := '{$DESCRIPTION ''' + StringReplace(Description, '''', '''''', [rfReplaceAll]) + '''}' + CRLF
  else
    Desc := '';
  Req := '  ' + StringReplace(Requires, ',', ',' + CRLF + '  ', [rfReplaceAll]) + ';';
  Result :=
    'package ' + PackageName + ';' + CRLF + CRLF +
    '{$R *.res}' + CRLF +
    '{$ALIGN 8}' + CRLF +
    '{$ASSERTIONS ON}' + CRLF +
    '{$BOOLEVAL OFF}' + CRLF +
    '{$DEBUGINFO ON}' + CRLF +
    '{$EXTENDEDSYNTAX ON}' + CRLF +
    '{$IMPORTEDDATA ON}' + CRLF +
    '{$IOCHECKS ON}' + CRLF +
    '{$LOCALSYMBOLS ON}' + CRLF +
    '{$LONGSTRINGS ON}' + CRLF +
    '{$OPENSTRINGS ON}' + CRLF +
    '{$OPTIMIZATION ON}' + CRLF +
    '{$OVERFLOWCHECKS OFF}' + CRLF +
    '{$RANGECHECKS OFF}' + CRLF +
    '{$REFERENCEINFO ON}' + CRLF +
    '{$SAFEDIVIDE OFF}' + CRLF +
    '{$STACKFRAMES OFF}' + CRLF +
    '{$TYPEDADDRESS OFF}' + CRLF +
    '{$VARSTRINGCHECKS ON}' + CRLF +
    '{$WRITEABLECONST OFF}' + CRLF +
    '{$MINENUMSIZE 1}' + CRLF +
    '{$IMAGEBASE $400000}' + CRLF +
    Desc +
    '{$IMPLICITBUILD OFF}' + CRLF + CRLF +
    'requires' + CRLF +
    Req + CRLF + CRLF +
    'end.' + CRLF;
end;

// the argument of a compiler directive in a source (LIBSUFFIX '70' -> 70), '' when it is not
// there; Found says whether it is
function SourceDirective(const S, Name: string; var Found: Boolean): string;
var
  P, Q: Integer;
begin
  Result := '';
  Found := False;
  P := Pos('{$' + UpperCase(Name), UpperCase(S));
  if P = 0 then Exit;
  Inc(P, Length(Name) + 2);
  if (P <= Length(S)) and (S[P] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then Exit;   // a longer name
  Found := True;
  Q := P;
  while (Q <= Length(S)) and (S[Q] <> '}') do Inc(Q);
  Result := Trim(Copy(S, P, Q - P));
  if (Length(Result) >= 2) and (Result[1] = '''') and (Result[Length(Result)] = '''') then
    Result := Copy(Result, 2, Length(Result) - 2);
end;

{ ---------------------------------------------------------------- TProjectUnit }

function TProjectUnit.HasForm: Boolean;
begin
  Result := (FormName <> '') or FileExists(FormFileName);
end;

function TProjectUnit.FormFileName: string;
begin
  Result := ChangeFileExt(FileName, '.dfm');
end;

{ ---------------------------------------------------------------- TSdProject }

constructor TSdProject.Create;
begin
  inherited Create;
  FUnits := TObjectList.Create(True);
  FUnitFiles := TTextMap.Create;
  FUnitNames := TTextMap.Create;
  FRequires := TStringList.Create;
  FResScripts := TObjectList.Create(True);
end;

destructor TSdProject.Destroy;
begin
  FDof.Free;
  if FIdeFile <> '' then DeleteFile(FIdeFile);
  FNewIcon.Free;
  FUnits.Free;
  FUnitFiles.Free;
  FUnitNames.Free;
  FRequires.Free;
  FResScripts.Free;
  inherited;
end;

function TSdProject.GetUnit(Index: Integer): TProjectUnit;
begin
  Result := TProjectUnit(FUnits[Index]);
end;

function TSdProject.UnitCount: Integer;
begin
  Result := FUnits.Count;
end;

function TSdProject.GetResScript(Index: Integer): TProjectResScript;
begin
  Result := TProjectResScript(FResScripts[Index]);
end;

function TSdProject.ResScriptCount: Integer;
begin
  Result := FResScripts.Count;
end;

function TSdProject.FindResScript(const AFileName: string): TProjectResScript;
var
  I: Integer;
begin
  for I := 0 to FResScripts.Count - 1 do
  begin
    Result := ResScripts[I];
    if SameText(Result.FileName, AFileName) then Exit;
  end;
  Result := nil;
end;

function TSdProject.GetDir: string;
begin
  Result := ExtractFilePath(FFileName);
end;

function TSdProject.GetName: string;
begin
  Result := ChangeFileExt(ExtractFileName(FFileName), '');
end;

var
  FDefaultOptions: TMemIniFile;

function DefaultOptionsFile: string;
begin
  { a name of its own - in Delphi's Bin, defproj.dof is Delphi's }
  Result := SettingsDir + 'D6Studio.dof';
end;

function DefaultOptions: TMemIniFile;
begin
  if FDefaultOptions = nil then
  begin
    if FileExists(DefaultOptionsFile) then FDefaultOptions := OpenSystemIniFile(DefaultOptionsFile)
    else FDefaultOptions := OpenSystemIniFile(DelphiBin + 'defproj.dof');
  end;
  Result := FDefaultOptions;
end;

{ the options of From (all but the history lists, the build configurations and the build events) into To }
procedure CopyOptions(From, ToIni: TCustomIniFile);
var
  Secs, Keys: TStringList;
  I, J: Integer;
begin
  Secs := TStringList.Create;
  Keys := TStringList.Create;
  try
    From.ReadSections(Secs);
    for I := 0 to Secs.Count - 1 do
    begin
      if (Pos('HistoryLists', Secs[I]) = 1) or (Pos(BuildConfigSections, Secs[I]) = 1) or
        SameText(Secs[I], BuildEventsSection) then Continue;
      From.ReadSection(Secs[I], Keys);
      for J := 0 to Keys.Count - 1 do ToIni.WriteString(Secs[I], Keys[J], From.ReadString(Secs[I], Keys[J], ''));
    end;
  finally
    Keys.Free;
    Secs.Free;
  end;
end;

procedure TSdProject.ReadOptions;
var
  New: Boolean;
  Keys, Values: TStringList;
  I, P: Integer;
  S: string;
begin
  FreeAndNil(FDof);
  FOptionsModified := False;
  FreeAndNil(FNewIcon);
  FVersionPending := False;
{$IFDEF RAD6}
  if SameText(ExtractFileExt(FFileName), '.bpr') or SameText(ExtractFileExt(FFileName), '.bpk') then
  begin
    { a C++Builder project (.bpr, .bpk): the project is XML and its options are the macros; the
      project has no .dof. An empty in-memory one stands for the options the
      Pascal side of the IDE asks for (OutputDir ...), which stay at their
      defaults. }
    FCpp := True;
    FUsesClx := False;
    ParseBpr(FFileName);
    LoadIdeOptions;
    Exit;
  end;
{$ENDIF}
  New := not FileExists(ChangeFileExt(FFileName, '.dof'));
  FDof := OpenSystemIniFile(ChangeFileExt(FFileName, '.dof'));
  { a project without options starts with the default ones (Project Options | Default) }
  if New then CopyOptions(DefaultOptions, FDof);
  { RAD Studio 2.1 and earlier kept the options in [D6 Studio] (the port's first name): they are read from
    [RAD Studio] now, so a project of those is moved over - the platform, the DPI awareness and the rest read
    from the new section, which then also saves them }
  if not New then
  begin
    Keys := TStringList.Create;
    Values := TStringList.Create;
    try
      FDof.ReadSection(ThemeSection, Keys);
      if Keys.Count = 0 then
      begin
        FDof.ReadSectionValues('D6 Studio', Values);
        for I := 0 to Values.Count - 1 do
        begin
          S := Values[I];
          P := Pos('=', S);
          if P <= 1 then Continue;
          FDof.WriteString(ThemeSection, Copy(S, 1, P - 1), Copy(S, P + 1, Length(S)));
        end;
        if Values.Count > 0 then FDof.EraseSection('D6 Studio');
      end;
    finally
      Values.Free;
      Keys.Free;
    end;
  end;
end;

procedure TSdProject.Load(const AFileName: string);
var
  Bytes: string;
  E: TSdEncoding;
begin
  FFileName := ExpandFileName(AFileName);
  FRenamedFrom := '';
  ReadOptions;
  { the project source as the editor opens it: the encoding chosen for the file, else the
    detected one }
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  ParseSource(DecodeFile(Bytes, E, False), E);
end;

procedure TSdProject.Rename(const AFileName: string);
begin
  if FRenamedFrom = '' then FRenamedFrom := FFileName;
  FFileName := ExpandFileName(AFileName);
  if FCpp then Exit;
  if FDof <> nil then FDof.Rename(ChangeFileExt(FFileName, '.dof'), False);
end;

procedure TSdProject.LoadDefaults;
begin
  FFileName := '';
  FreeAndNil(FDof);
  FDof := OpenSystemIniFile(DefaultOptionsFile);
  if not FileExists(DefaultOptionsFile) then CopyOptions(DefaultOptions, FDof);
end;

function TSdProject.IsDefaults: Boolean;
begin
  Result := (FFileName = '') and (FDof <> nil);
end;

procedure TSdProject.SaveAsDefaults;
var
  D: TMemIniFile;
begin
  if FDof = nil then Exit;
  D := OpenSystemIniFile(DefaultOptionsFile);
  try
    D.Clear;
    CopyOptions(FDof, D);
    { the run parameters belong to one program, and so do an Android program's package name and label }
    D.EraseSection('Parameters');
    D.DeleteKey(AndroidSection, AndroidPackageKey);
    D.DeleteKey(AndroidSection, AndroidLabelKey);
    ForceDirectories(ExtractFilePath(DefaultOptionsFile));
    WriteSystemIniFile(D);
  finally
    D.Free;
  end;
  FreeAndNil(FDefaultOptions);
end;

procedure TSdProject.ParseSource(const Source: string; const E: TSdEncoding);
const
  ClxPackages: array[0..3] of string = ('visualclx', 'visualdbclx', 'dclclxstd', 'dclclxdb');   // Delphi 6's
var
  Names, Paths, Forms: TStringList;
  RunOnly: string;
  I: Integer;
  U: TProjectUnit;
  R: TProjectResScript;
  Found: Boolean;
begin
  { the .bpr's own files are parsed by ParseBpr, not from Pascal source }
  if FCpp then Exit;
  { a library: decided here once, the idle state of the commands asks for it all the time }
  FLibrary := SourceIsLibrary(Source);
  FLibPrefix := SourceDirective(Source, 'LIBPREFIX', Found);
  FLibSuffix := SourceDirective(Source, 'LIBSUFFIX', Found);
  FDescription := SourceDirective(Source, 'DESCRIPTION', Found);
  // the directive RUNONLY alone or with ON makes it run-only, with OFF not
  RunOnly := UpperCase(Trim(SourceDirective(Source, 'RUNONLY', FRunOnly)));
  FRunOnly := FRunOnly and (RunOnly <> 'OFF') and (RunOnly <> '-');
  FRequires.Clear;
  DpkGetRequires(Source, FRequires);
  FUsesClx := False;
  for I := 0 to High(ClxPackages) do
    if FRequires.IndexOf(ClxPackages[I]) >= 0 then FUsesClx := True;
  FUnits.Clear;
  FUnitFiles.Clear;
  FUnitNames.Clear;
  Names := TStringList.Create;
  Paths := TStringList.Create;
  Forms := TStringList.Create;
  try
    DprGetUnits(Source, Names, Paths, Forms);
    { the source is the editor's text: in a code page (Delphi 6's, or one chosen for the file) a
      name's characters are its bytes - a file name is D6 Studio's text (EditorToAnsi) }
    for I := 0 to Names.Count - 1 do
    begin
      if (I >= Paths.Count) or (Paths[I] = '') then
      begin
        { a library unit, not a project file: CLX's makes it a CLX project }
        if not FUsesClx and FileExistsU(DelphiClxDir + Names[I] + '.pas') then FUsesClx := True;
        Continue;
      end;
      U := TProjectUnit.Create;
      U.Name := Names[I];
      U.FileName := FullPath(EditorToAnsi(Paths[I], E));
      if I < Forms.Count then U.FormName := Forms[I];
      FUnits.Add(U);
      FUnitFiles.Add(U.FileName, U);
      FUnitNames.Add(U.Name, U);
    end;
    { the resource scripts: $R 'x.res' 'x.rc' (Names: the .res, Paths: the .rc) }
    FResScripts.Clear;
    Names.Clear;
    Paths.Clear;
    DprGetResScripts(Source, Names, Paths);
    for I := 0 to Paths.Count - 1 do
    begin
      R := TProjectResScript.Create;
      R.RelRes := Names[I];
      R.RelRc := Paths[I];
      R.ResFileName := ResPath(Names[I], E);
      R.FileName := FullPath(EditorToAnsi(Paths[I], E));
      R.Name := ExtractFileName(R.FileName);
      FResScripts.Add(R);
    end;
  finally
    Names.Free;
    Paths.Free;
    Forms.Free;
  end;
end;

{$IFDEF RAD6}
{ a C++Builder project: the XML of the .bpr. The FILELIST names the files the
  Project Manager shows (FORMNAME marks a form's unit), RESFILES the resource
  scripts, and the PROJECT macro the program the linker writes. The other
  macros (OBJFILES, PACKAGES, INCLUDEPATH ...) stay in the file: the build runs
  bpr2mak and make on it, which read the .bpr themselves. }
procedure TSdProject.ParseBpr(const AFileName: string);
var
  Bytes, S, Sub, Tag, Dir, F, Ext: string;
  E: TSdEncoding;
  P, Q: Integer;
  I: Integer;
  U: TProjectUnit;
  R: TProjectResScript;
  L: TStringList;

  { one attribute of a tag's text, as the XML writes it ("" when it is not there) }
  function AttrOf(const Tag, Name: string): string;
  var
    P, Q: Integer;
  begin
    Result := '';
    P := Pos(UpperCase(Name) + '="', UpperCase(Tag));
    if P = 0 then Exit;
    Inc(P, Length(Name) + 2);
    Q := P;
    while (Q <= Length(Tag)) and (Tag[Q] <> '"') do Inc(Q);
    Result := Copy(Tag, P, Q - P);
  end;

  { the value of a macro such as <PROJECT value="Project1.exe"/> }
  function Macro(const Name: string): string;
  var
    A, B: Integer;
  begin
    Result := '';
    A := Pos(UpperCase('<' + Name + ' value="'), UpperCase(S));
    if A = 0 then Exit;
    Inc(A, Length(Name) + 9);
    B := A;
    while (B <= Length(S)) and (S[B] <> '"') do Inc(B);
    Result := Copy(S, A, B - A);
  end;

  procedure SplitNames(const Value: string; L: TStringList);
  var
    I: Integer;
    Cur: string;
  begin
    L.Clear;
    Cur := '';
    for I := 1 to Length(Value) do
      if Value[I] in [' ', #9, #13, #10] then
      begin
        if Cur <> '' then
        begin
          L.Add(Cur);
          Cur := '';
        end;
      end
      else Cur := Cur + Value[I];
    if Cur <> '' then L.Add(Cur);
  end;

begin
  FUnits.Clear;
  FResScripts.Clear;
  FCpp := True;
  FCppPlatform := spWin32;
  Bytes := ReadFileU(AFileName);
  E := FileEncoding(AFileName, Bytes);
  S := DecodeFile(Bytes, E, False);
  if not PlatformByName(CppMacroValue(S, 'PLATFORM'), FCppPlatform) then FCppPlatform := spWin32;
  Dir := ExtractFilePath(FFileName);
  FCppExe := Macro('PROJECT');

  { FILELIST: the .cpp/.c files - the .res entries are the resource scripts below,
    the headers belong to their .cpp }
  P := Pos('<FILELIST>', UpperCase(S));
  if P > 0 then
  begin
    Q := Pos('</FILELIST>', UpperCase(S));
    if Q = 0 then Q := Length(S) + 1;
    Sub := Copy(S, P + Length('<FILELIST>'), Q - P - Length('<FILELIST>'));
    while True do
    begin
      P := Pos('<FILE ', UpperCase(Sub));
      if P = 0 then Break;
      Q := Pos('>', Sub);
      if Q = 0 then Break;
      Tag := Copy(Sub, P, Q - P + 1);
      Delete(Sub, 1, Q);
      F := AttrOf(Tag, 'FILENAME');
      Ext := LowerCase(ExtractFileExt(F));
      if (F = '') or (Ext = '.res') or (Ext = '.rc') or (Ext = '.h') or (Ext = '.hpp') then Continue;
      U := TProjectUnit.Create;
      U.Name := AttrOf(Tag, 'UNITNAME');
      if U.Name = '' then U.Name := ChangeFileExt(ExtractFileName(F), '');
      U.FileName := ExpandFileName(Dir + F);
      U.FormName := AttrOf(Tag, 'FORMNAME');
      FUnits.Add(U);
    end;
  end;

  { OBJFILES, when FILELIST named no unit (an old .bpr): Unit1.obj -> Unit1.cpp }
  if FUnits.Count = 0 then
  begin
    L := TStringList.Create;
    try
      SplitNames(Macro('OBJFILES'), L);
      for I := 0 to L.Count - 1 do
      begin
        if not SameText(ExtractFileExt(L[I]), '.obj') then Continue;
        F := ChangeFileExt(L[I], '.cpp');
        if not FileExists(ExpandFileName(Dir + F)) then
        begin
          F := ChangeFileExt(L[I], '.c');
          if not FileExists(ExpandFileName(Dir + F)) then Continue;
        end;
        U := TProjectUnit.Create;
        U.Name := ChangeFileExt(ExtractFileName(F), '');
        U.FileName := ExpandFileName(Dir + F);
        FUnits.Add(U);
      end;
    finally
      L.Free;
    end;
  end;

  { RESFILES: the .res scripts (their .rc is what the Project Manager edits) }
  L := TStringList.Create;
  try
    SplitNames(Macro('RESFILES'), L);
    for I := 0 to L.Count - 1 do
    begin
      F := L[I];
      Ext := LowerCase(ExtractFileExt(F));
      if (Ext <> '.res') and (Ext <> '.rc') then Continue;
      R := TProjectResScript.Create;
      R.FileName := ExpandFileName(Dir + F);
      R.ResFileName := ChangeFileExt(R.FileName, '.res');
      R.RelRes := F;
      R.RelRc := ChangeFileExt(F, '.rc');
      R.Name := ExtractFileName(F);
      { the script brcc32 reads is the .rc beside the .res }
      if FileExistsU(ChangeFileExt(R.FileName, '.rc')) then
        R.FileName := ChangeFileExt(R.FileName, '.rc');
      FResScripts.Add(R);
    end;
  finally
    L.Free;
  end;

  { a project whose FILELIST named no unit still shows its main source }
  if (FUnits.Count = 0) and (Macro('MAINSOURCE') <> '') then
  begin
    U := TProjectUnit.Create;
    U.FileName := ExpandFileName(Dir + Macro('MAINSOURCE'));
    U.Name := ChangeFileExt(ExtractFileName(U.FileName), '');
    FUnits.Add(U);
  end;
end;
{$ENDIF}

{$IFDEF RAD6}
{ a form unit of a C++Builder project: the .bpr's OBJFILES and RESDEPEN get it,
  FILELIST a line for it (the Project Manager's unit and its form), and the
  units are read again }
procedure TSdProject.AddCppUnit(const UnitName, FormName: string);
begin
  AddCppFile(UnitName + '.cpp', UnitName, FormName);
end;

{ a file already in the project's folder tree: FILELIST and the macros name it
  as it is relative to the .bpr }
procedure TSdProject.AddCppFile(const RelFile, UnitName, FormName: string);
var
  Bytes, S: string;
  E: TSdEncoding;
begin
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  S := DecodeFile(Bytes, E, False);
  S := CppBprAddUnit(S, UnitName, FormName, RelFile);
  WriteFileU(FFileName, S);
  { the units the Project Manager shows, read again }
  Load(FFileName);
end;

{ a unit taken out of the .bpr: its entries leave OBJFILES, RESDEPEN and
  FILELIST }
procedure TSdProject.RemoveCppFile(const RelFile: string);
var
  Bytes, S: string;
  E: TSdEncoding;
begin
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  S := DecodeFile(Bytes, E, False);
  S := CppBprRemoveUnit(S, RelFile);
  WriteFileU(FFileName, S);
  Load(FFileName);
end;

procedure TSdProject.AddCppRes(const RelRes: string);
var
  Bytes, S: string;
  E: TSdEncoding;
begin
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  S := CppBprAddRes(DecodeFile(Bytes, E, False), RelRes);
  WriteFileU(FFileName, S);
  Load(FFileName);
end;

procedure TSdProject.RemoveCppRes(const RelRes: string);
var
  Bytes, S: string;
  E: TSdEncoding;
begin
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  S := CppBprRemoveRes(DecodeFile(Bytes, E, False), RelRes);
  WriteFileU(FFileName, S);
  Load(FFileName);
end;

{ the .mak bpr2mak wrote gets explicit compile rules for the sources outside the
  project's folder: Borland make's implicit rules (.cpp.obj) find a source only in
  the folder it runs in, so "..\other\Unit.cpp" would have no rule. The folders of
  Environment Options | C++ Library are added to every rule's -I$(INCLUDEPATH) and
  -L$(LIBPATH) - quoted one by one, as bcc32.cfg and ilink32.cfg write theirs }
procedure AddCppMakeRules(P: TSdProject; const Mak, ExtraInclude, ExtraLib: string);
var
  I: Integer;
  U: TProjectUnit;
  RelSrc, RelObj, Text, IncludeSwitches, LibSwitches: string;
  Changed: Boolean;

  { Folders (separated by ';') as make and the tools take them: -I"folder" -I"folder" }
  function FolderSwitches(const Switch, Folders: string): string;
  var
    A, B: Integer;
    S: string;
  begin
    Result := '';
    S := Trim(Folders);
    A := 1;
    while A <= Length(S) do
    begin
      while (A <= Length(S)) and (S[A] = ';') do Inc(A);
      B := A;
      while (B <= Length(S)) and (S[B] <> ';') do Inc(B);
      if B > A then Result := Result + ' ' + Switch + '"' + Trim(Copy(S, A, B - A)) + '"';
      A := B;
    end;
  end;

begin
  if (P = nil) or not P.IsCpp or not FileExistsU(Mak) then Exit;
  Text := '';
  for I := 0 to P.UnitCount - 1 do
  begin
    U := P.Units[I];
    if SameText(ExcludeTrailingPathDelimiter(ExtractFileDir(U.FileName)),
      ExcludeTrailingPathDelimiter(P.Dir)) then Continue;
    RelSrc := ExtractRelativePath(IncludeTrailingPathDelimiter(P.Dir), U.FileName);
    RelObj := ChangeFileExt(RelSrc, '.obj');
    Text := Text + #13#10 + RelObj + ': ' + RelSrc + #13#10 +
      '    $(BCB)\BIN\$(BCC32) $(CFLAG1) $(WARNINGS) -I$(INCLUDEPATH) -D$(USERDEFINES);$(SYSDEFINES) -n$(@D) ' +
      RelSrc + #13#10;
  end;
  { the file's own text, the rules after it (a rule later in the file wins) }
  Changed := Text <> '';
  if Changed then Text := ReadFileU(Mak) + Text else Text := ReadFileU(Mak);
  IncludeSwitches := FolderSwitches('-I', ExtraInclude);
  if IncludeSwitches <> '' then
  begin
    Text := StringReplace(Text, '-I$(INCLUDEPATH)', '-I$(INCLUDEPATH)' + IncludeSwitches, [rfReplaceAll]);
    Changed := True;
  end;
  LibSwitches := FolderSwitches('-L', ExtraLib);
  if LibSwitches <> '' then
  begin
    Text := StringReplace(Text, '-L$(LIBPATH)', '-L$(LIBPATH)' + LibSwitches, [rfReplaceAll]);
    Changed := True;
  end;
  if Changed then WriteFileU(Mak, Text);
end;

function TSdProject.CppMacro(const Name: string): string;
var
  Bytes: string;
  E: TSdEncoding;
begin
  Result := '';
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  Result := CppMacroValue(DecodeFile(Bytes, E, False), Name);
end;

procedure TSdProject.SetCppMacro(const Name, Value: string);
var
  Bytes, S: string;
  E: TSdEncoding;
begin
  if not FCpp then Exit;
  Bytes := ReadFileU(FFileName);
  E := FileEncoding(FFileName, Bytes);
  S := DecodeFile(Bytes, E, False);
  S := CppSetMacro(S, Name, Value);
  { the .bpr's [IDEOPTIONS] (the version information, the run parameters) goes with it: a macro
    written takes the current options, not the ones the file had }
  S := TextWithIdeOptions(S);
  WriteFileU(FFileName, S);
  Load(FFileName);
end;
{$ENDIF}

function TSdProject.IsCpp: Boolean;
begin
  Result := FCpp;
end;

function TSdProject.FindUnit(const AFileName: string): TProjectUnit;
begin
  FUnitFiles.Find(AFileName, TObject(Result));
end;

function TSdProject.FindUnitByName(const AName: string): TProjectUnit;
begin
  FUnitNames.Find(AName, TObject(Result));
end;

function TSdProject.Owns(const AFileName: string): Boolean;
begin
  Result := (AFileName <> '') and (SameText(FFileName, AFileName) or (FindUnit(AFileName) <> nil));
end;

function TSdProject.IsLibrary: Boolean;
begin
  Result := (FFileName <> '') and FLibrary;
end;

function TSdProject.IsPackage: Boolean;
begin
  Result := IsPackageFile(FFileName);
end;

function TSdProject.UsesClx: Boolean;
begin
  Result := FUsesClx;
end;

function TSdProject.IsRunOnly: Boolean;
begin
  Result := IsPackage and FRunOnly;
end;

function TSdProject.IsDesignPackage: Boolean;
begin
  Result := IsPackage and (Platform = spWin32);
end;

{ a package folder option as the compiler gets it: the project's - a Win64 build into its subfolder Win64 -, else
  the one of Environment Options | Library (Delphi 6's until changed; Win64's own for Win64) }
function PackageDirOpt(Project: TSdProject; const Key: string; Bpl: Boolean): string;
var
  Win64: Boolean;
begin
  Win64 := Project.Platform = spWin64;
  Result := Project.DirOpt(Key);
  if Result <> '' then
  begin
    Result := ExcludeTrailingPathDelimiter(Project.FullPath(Result));
    if Win64 then Result := Result + '\' + PlatformNames[spWin64];
    Exit;
  end;
  if Win64 and Bpl then Result := ExpandRadMacros(EnvOptions.Win64Option(woBpl))
  else if Win64 then Result := ExpandRadMacros(EnvOptions.Win64Option(woDcp))
  else if Project.IsCpp then
  begin
    { a C++Builder package: Environment Options | C++ Library's package folders }
    if Bpl then Result := EnvOptions.CppBplOutputDir
    else Result := EnvOptions.CppDcpOutputDir;
  end
  else if Bpl then Result := ExpandPathMacros(EnvOptions.BplOutputDir)
  else Result := ExpandPathMacros(EnvOptions.DcpOutputDir);
  if Result = '' then Result := DelphiRoot + 'Projects\Bpl';
  Result := ExcludeTrailingPathDelimiter(Project.FullPath(Result));
end;

function TSdProject.PackageOutputDir: string;
begin
  Result := IncludeTrailingPathDelimiter(PackageDirOpt(Self, 'PackageDLLOutputDir', True));
end;

function TSdProject.DcpOutputDir: string;
begin
  Result := IncludeTrailingPathDelimiter(PackageDirOpt(Self, 'PackageDCPOutputDir', False));
end;

function TSdProject.FindDcp(const Package: string): string;
var
  L: TStringList;
  I: Integer;
begin
  Result := '';
  L := TStringList.Create;
  try
    L.Add(ExcludeTrailingPathDelimiter(DcpOutputDir));
    L.Add(ExcludeTrailingPathDelimiter(Dir));
    AddPathList(L, DirOpt('SearchPath'), Dir);
    AddPathList(L, LibraryPathFor(Platform));
    for I := 0 to L.Count - 1 do
      if FileExists(L[I] + '\' + Package + '.dcp') then
      begin
        Result := L[I] + '\' + Package + '.dcp';
        Exit;
      end;
  finally
    L.Free;
  end;
end;

function TSdProject.UsesThemes: Boolean;
begin
  Result := (OptInt(ThemeSection, ThemeKey, 1) <> 0) and not IsLibrary and not IsPackage;
end;

{ True when the unit is named in the project source or in one of the project's units (the
  word is looked for, not the uses clauses parsed: good enough to see that a program brings
  its own manifest with XPMan) }
function TSdProject.UsesUnit(const UnitName: string; Source: TSdSourceFunc = nil): Boolean;
begin
  Result := FirstUsedUnit([UnitName], Source) = 0;
end;

{ Word (lower case) stands in S (lower case) as a word of its own, not as a part of a longer
  identifier }
function HasWord(const S, Word: string): Boolean;
var
  P: Integer;
begin
  Result := False;
  if Word = '' then Exit;
  P := PosEx(Word, S, 1);
  while P > 0 do
  begin
    if ((P = 1) or not (S[P - 1] in ['a'..'z', '0'..'9', '_'])) and
      ((P + Length(Word) > Length(S)) or not (S[P + Length(Word)] in ['a'..'z', '0'..'9', '_'])) then
    begin
      Result := True;
      Exit;
    end;
    P := PosEx(Word, S, P + Length(Word));
  end;
end;

function FirstNamedWord(const Text: string; const Names: array of string): Integer;
var
  S: string;
  K: Integer;
begin
  Result := -1;
  S := LowerCase(Text);
  for K := 0 to High(Names) do
    if HasWord(S, LowerCase(Names[K])) then
    begin
      Result := K;
      Exit;
    end;
end;

function ReadSourceBytes(const FileName: string; out E: TSdEncoding; out Bytes: string): string;
begin
  Bytes := ReadFileU(FileName);
  E := FileEncoding(FileName, Bytes);
  Result := DecodeFile(Bytes, E, False);
end;

{ a file's text: Source's (nil: the file's, ReadSourceBytes) }
function SourceText(const FileName: string; Source: TSdSourceFunc): string;
var
  E: TSdEncoding;
  Bytes: string;
begin
  if Assigned(Source) then Result := Source(FileName) else Result := ReadSourceBytes(FileName, E, Bytes);
end;

function TextFirstName(const FileName: string; const Names: array of string; Source: TSdSourceFunc = nil): Integer;
var
  S: string;
begin
  try
    S := SourceText(FileName, Source);
  except
    S := '';
  end;
  Result := FirstNamedWord(S, Names);
end;

type
  { a file's text by a TSdSourceFunc (nil: the file on the disk), for what asks a TSdFirstNameFunc or a
    TSdUsesFunc }
  TSourceTexts = class
  public
    Source: TSdSourceFunc;
    function FirstName(const FileName: string; const Names: array of string): Integer;
    procedure UsesOf(const FileName: string; Names: TStrings);
  end;

function TSourceTexts.FirstName(const FileName: string; const Names: array of string): Integer;
begin
  Result := TextFirstName(FileName, Names, Source);
end;

procedure TSourceTexts.UsesOf(const FileName: string; Names: TStrings);
begin
  UsesClauseNames(SourceText(FileName, Source), Names);
end;

function TSdProject.FirstUsedUnit(const Names: array of string; Source: TSdSourceFunc = nil): Integer;
var
  T: TSourceTexts;
begin
  T := TSourceTexts.Create;
  try
    T.Source := Source;
    Result := FirstUsedUnitBy(Names, T.FirstName);
  finally
    T.Free;
  end;
end;

{ the project source first, then the units in their order; the first name ends the search }
function TSdProject.FirstUsedUnitBy(const Names: array of string; FirstName: TSdFirstNameFunc): Integer;
var
  I, K: Integer;
begin
  Result := -1;
  for I := -1 to UnitCount - 1 do      // -1: the project source
  begin
    if I < 0 then K := FirstName(FFileName, Names) else K := FirstName(Units[I].FileName, Names);
    if (K >= 0) and ((Result < 0) or (K < Result)) then Result := K;
    if Result = 0 then Exit;
  end;
end;

function WarningOnByDefault(const W: TCompilerWarning): Boolean;
begin
  Result := Pos('UNSAFE_', W.Ident) <> 1;
end;

function IsProjectFile(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.dpr') or IsPackageFile(FileName)
{$IFDEF RAD6}
    or SameText(ExtractFileExt(FileName), '.bpr') or SameText(ExtractFileExt(FileName), '.bpk')
{$ENDIF};
end;

function IsPackageFile(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.dpk');
end;

function IsProjectAddable(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.pas') or SameText(ExtractFileExt(FileName), '.rc');
end;

{ a C++ source file a C++Builder project can have: .cpp, .c, .cc, .cxx }
function IsCppSource(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.cpp') or SameText(ExtractFileExt(FileName), '.c') or
    SameText(ExtractFileExt(FileName), '.cc') or SameText(ExtractFileExt(FileName), '.cxx');
end;

function IsAbsolutePath(const Path: string): Boolean;
begin
  Result := (Length(Path) > 1) and ((Path[2] = ':') or (Path[1] = '\'));
end;

function RcDataText(const Name: string): string;
var
  R: TResourceStream;
begin
  R := TResourceStream.Create(HInstance, Name, RT_RCDATA);
  try
    SetLength(Result, R.Size);
    if R.Size > 0 then R.ReadBuffer(Result[1], R.Size);
  finally
    R.Free;
  end;
end;

function SourceIsLibrary(const Source: string): Boolean;
var
  Lex: TPasLexer;
begin
  Lex := TPasLexer.Create(Source);
  try
    Lex.Next;
    Result := (Lex.Tok.Kind = tkKeyword) and (Lex.Tok.Keyword = kwLibrary);
  finally
    Lex.Free;
  end;
end;

function LinksProjectRes(const Source: string): Boolean;
begin
  Result := Pos('{$r *.res}', LowerCase(Source)) > 0;
end;

function TSdProject.FullPath(const Path: string): string;
begin
  if IsAbsolutePath(Path) then Result := Path else Result := ExpandFileName(Dir + Path);
end;

function PlatformByName(const Name: string; out Platform: TSdPlatform): Boolean;
var
  P: TSdPlatform;
begin
  for P := Low(TSdPlatform) to High(TSdPlatform) do
    if SameText(Name, PlatformNames[P]) then
    begin
      Platform := P;
      Result := True;
      Exit;
    end;
  Platform := spWin32;
  Result := False;
end;

{ a package builds for Windows only: never Android, also when the default options (a package without a .dof of its own)
  say Android }
function TSdProject.Platform: TSdPlatform;
begin
  if FCpp then
  begin
    Result := FCppPlatform;
    Exit;
  end;
  PlatformByName(OptStr(ThemeSection, PlatformKey, ''), Result);
  if (Result = spAndroid) and IsPackage then Result := spWin32;
end;

procedure TSdProject.SetPlatform(Value: TSdPlatform);
begin
  if FCpp then
  begin
    if FCppPlatform <> Value then
    begin
      FCppPlatform := Value;
      SetCppMacro('PLATFORM', PlatformNames[Value]);
    end;
    Exit;
  end;
  SetOptStr(ThemeSection, PlatformKey, PlatformNames[Value]);
end;

function TSdProject.PlatformTag: string;
begin
  if Platform <> spWin32 then Result := ' [' + PlatformNames[Platform] + ']' else Result := '';
end;

{ per monitor v2 unless the project says otherwise: the modernized VCL scales the forms to the
  DPI of their monitor, where Windows would stretch an unaware program's windows as bitmaps }
function TSdProject.DpiAwareness: TSdDpiAwareness;
begin
  Result := TSdDpiAwareness(TextIndex(OptStr(ThemeSection, DpiKey, DpiAwarenessKeys[daPerMonitorV2]),
    DpiAwarenessKeys, Ord(daUnaware)));
end;

procedure TSdProject.SetDpiAwareness(Value: TSdDpiAwareness);
begin
  SetOptStr(ThemeSection, DpiKey, DpiAwarenessKeys[Value]);
end;

function TSdProject.ExecutionLevel: TSdExecutionLevel;
begin
  Result := TSdExecutionLevel(TextIndex(OptStr(ThemeSection, ExecutionLevelKey, ''), ExecutionLevelKeys,
    Ord(elAsInvoker)));
end;

procedure TSdProject.SetExecutionLevel(Value: TSdExecutionLevel);
begin
  SetOptStr(ThemeSection, ExecutionLevelKey, ExecutionLevelKeys[Value]);
end;

procedure TSdProject.ManifestOptions(out Themes: Boolean; out Dpi: TSdDpiAwareness; out Utf8: Boolean;
  out Level: TSdExecutionLevel);
begin
  Themes := UsesThemes;
  Utf8 := Utf8CodePage;
  Dpi := daUnaware;
  Level := elAsInvoker;
  if IsLibrary or IsPackage then Exit;
  Dpi := DpiAwareness;
  Level := ExecutionLevel;
end;

function TSdProject.ResPath(const Name: string; const E: TSdEncoding): string;
begin
  Result := StringReplace(EditorToAnsi(Name, E), '*', ChangeFileExt(ExtractFileName(FileName), ''), []);
  if ExtractFileExt(Result) = '' then Result := Result + '.res';
  Result := FullPath(Result);
end;

function TSdProject.LinkedManifest(const Source: string; const E: TSdEncoding; out Data: string): Boolean;
var
  Files: TStringList;
  Items: TResItems;
  I, K: Integer;
  F: string;
  Themes, Utf8: Boolean;
  Dpi: TSdDpiAwareness;
  Level: TSdExecutionLevel;
begin
  Result := False;
  Data := '';
  ManifestOptions(Themes, Dpi, Utf8, Level);
  Files := TStringList.Create;
  try
    DprGetResFiles(Source, Files);
    for I := 0 to Files.Count - 1 do
    begin
      F := ResPath(Files[I], E);
      try
        if FileExists(F) and ReadRes(ReadFileU(F), Items) then
        begin
          K := ManifestIndex(Items);
          { a manifest of <project>.res that the options can say is EnsureProjectRes's to replace }
          if (K >= 0) and not IsIdeManifest(Items[K].Data) and not (LinksProjectRes(Source) and
            SameText(F, FullPath(ChangeFileExt(ExtractFileName(FileName), '.res'))) and
            AdoptableManifest(Items[K].Data, Themes, Dpi, Utf8, Level)) then
          begin
            Data := Items[K].Data;
            Result := True;
            Exit;
          end;
        end;
      except
        { a file that cannot be read: taken as holding none }
      end;
    end;
  finally
    Files.Free;
  end;
end;

{ WindowsXP=1 is Windows XP; otherwise Utf8CodePage chooses between Windows 10 1903 and Vista - a
  .dof of before Target Windows has Utf8CodePage alone. The project's own key only, not the default
  options': a .dof without it is one Delphi 6 made, Vista (the system code page); the default
  options without it are Utf8Default, what InitNewProject gives a new project }
function TSdProject.TargetWindows: TSdTargetWindows;
var
  Utf8: Integer;
begin
  if IsDefaults then Utf8 := OptInt(ThemeSection, Utf8Key, Utf8Default)
  else if FDof <> nil then Utf8 := StrToIntDef(FDof.ReadString(ThemeSection, Utf8Key, ''), 0)
  else Utf8 := 0;
  if OptInt(ThemeSection, WindowsXPKey, 0) <> 0 then Result := twWindowsXP
  else if Utf8 <> 0 then Result := twWindows10Utf8
  else Result := twVista;
end;

procedure TSdProject.InitNewProject;
begin
  if (FDof = nil) or IsDefaults then Exit;
  { a project without a .dof has the default options' copy already (ReadOptions), which may hold it }
  if FDof.ReadString(ThemeSection, Utf8Key, '') = '' then
    SetOptInt(ThemeSection, Utf8Key, StrToIntDef(DefaultOptStr(ThemeSection, Utf8Key, ''), Utf8Default));
  SaveOptions;
end;

procedure TSdProject.SetTargetWindows(Value: TSdTargetWindows);
begin
  SetOptInt(ThemeSection, Utf8Key, Ord(Value = twWindows10Utf8));
  SetOptInt(ThemeSection, WindowsXPKey, Ord(Value = twWindowsXP));
end;

function TSdProject.Utf8CodePage: Boolean;
begin
  Result := (TargetWindows = twWindows10Utf8) and (Platform = spWin32) and not IsLibrary and
    not IsPackage;
end;

{ on unless the project says otherwise }
function TSdProject.ModernHeader: Boolean;
begin
  Result := (OptInt(ThemeSection, ModernHeaderKey, 1) <> 0) and (Platform = spWin32) and
    not IsLibrary and not IsPackage;
end;

procedure TSdProject.HeaderVersion(out Major, Minor: Word);
begin
  Major := 0;
  Minor := 0;
  if ModernHeader then
    if WindowsXP then
    begin
      Major := 5;
      Minor := 1;
    end
    else
      Major := 6;
end;

function TSdProject.ReportMemoryLeaks: Boolean;
begin
  Result := OptInt(ThemeSection, ReportLeaksKey, 1) <> 0;
end;

function TSdProject.ExceptionReports: Boolean;
begin
  Result := (OptInt(ThemeSection, ExceptReportsKey, 0) <> 0) and (Platform = spWin32) and
    not IsCpp and not IsLibrary and not IsPackage;
end;

function TSdProject.EncRoom: Boolean;
begin
  Result := (OptInt(ThemeSection, EncRoomKey, 1) <> 0) and (Platform = spWin32) and not IsCpp;
end;

function TSdProject.WindowsXP: Boolean;
begin
  Result := (TargetWindows = twWindowsXP) and (Platform = spWin32) and not IsLibrary and
    not IsPackage;
end;

{ a folder option as the compiler gets it: Win64 builds go to its subfolder Win64 }
function PlatformDirOpt(Project: TSdProject; const Key: string): string;
begin
  Result := Project.DirOpt(Key);
  if Project.Platform = spWin64 then
    if Result = '' then Result := PlatformNames[spWin64]
    else Result := IncludeTrailingPathDelimiter(Result) + PlatformNames[spWin64];
end;

function TSdProject.OutputDir: string;
begin
{$IFDEF RAD6}
  { a C++Builder project: bpr2mak and make put the program where the .bpr says; a Win64 build's
    files go to the Win64 subfolder, as a Delphi project's do }
  if FCpp then
  begin
    if Platform = spWin64 then Result := IncludeTrailingPathDelimiter(GetDir + PlatformNames[spWin64])
    else Result := IncludeTrailingPathDelimiter(GetDir);
    Exit;
  end;
{$ENDIF}
  Result := IncludeTrailingPathDelimiter(FullPath(PlatformDirOpt(Self, 'OutputDir')));
end;

function TSdProject.UnitOutputDir: string;
begin
  Result := PlatformDirOpt(Self, 'UnitOutputDir');
  if Result <> '' then Result := IncludeTrailingPathDelimiter(FullPath(Result));
end;

procedure TSdProject.MakeOutputDirs;
begin
{$IFDEF RAD6}
  if FCpp then
  begin
    ForceDirectories(GetDir);
    if Platform = spWin64 then ForceDirectories(OutputDir);
    Exit;
  end;
{$ENDIF}
  ForceDirectories(OutputDir);
  if UnitOutputDir <> '' then ForceDirectories(UnitOutputDir);
  if IsPackage then
  begin
    ForceDirectories(PackageOutputDir);
    ForceDirectories(DcpOutputDir);
  end;
end;

function TSdProject.ExeName: string;
begin
{$IFDEF RAD6}
  if FCpp then
  begin
    { a C++Builder project on Android builds an .apk (like a Pascal one); else its .exe }
    if Platform = spAndroid then
    begin Result := OutputDir + Name + '.apk'; Exit; end;
    if FCppExe = '' then Result := OutputDir + Name + '.exe'
    else Result := ExpandFileName(OutputDir + FCppExe);
    Exit;
  end;
{$ENDIF}
  if IsPackage then
    // the directives LIBPREFIX and LIBSUFFIX are part of the file name: dclusr + '70' = dclusr70.bpl
    Result := PackageOutputDir + FLibPrefix + Name + FLibSuffix + '.bpl'
  else
    Result := OutputDir + Name + '.' + TargetExt;
end;

{ the extension of the program or library the compiler writes: Application | Target file
  extension (dcc32's -TX), else exe or dll; an Android program's package is an apk, an Android library's an aar }
function TSdProject.TargetExt: string;
begin
  if FCpp then
  begin
    if Platform = spAndroid then Result := 'apk' else Result := 'exe';
    Exit;
  end;
  if Platform = spAndroid then
  begin
    if IsLibrary then Result := 'aar' else Result := 'apk';
    Exit;
  end;
  Result := Trim(OptStr(ThemeSection, 'TargetExt', ''));
  if Copy(Result, 1, 1) = '.' then Delete(Result, 1, 1);
  if Result = '' then
    if IsLibrary then Result := 'dll' else Result := 'exe';
end;

function TSdProject.SearchPathList: string;
begin
  Result := OptStr('Directories', 'SearchPath', '');
end;

function TSdProject.UnitSearchPath: string;
var
  S: string;
begin
  Result := DirOpt('SearchPath');
  { a package's .dcp folder is searched as well (Delphi's library path has it): packages of one's
    own that this one requires }
  if IsPackage then
  begin
    if Result <> '' then Result := Result + ';';
    Result := Result + FolderArg(DcpOutputDir);
  end;
  { Compiler | Use Debug DCUs: the units with debug information come first - for Win32 the folder of Debugger
    Options | Debug DCU Path, for Win64 RAD Studio's }
  if OptInt(ThemeSection, 'DebugDCUs', 0) <> 0 then
    if Platform = spWin64 then
      Result := ExpandRadMacros(EnvOptions.Win64DebugDCUPath) + ';' + Result
    else if DebuggerOptions.DCUPath <> '' then
      Result := ExpandPathMacros(DebuggerOptions.DCUPath) + ';' + Result;
  { the library path of Environment Options | Library: Delphi 6's units are for Win32, Win64 has a path of its own }
  S := LibraryPathFor(Platform);
  if S <> '' then
  begin
    if Result <> '' then Result := Result + ';';
    Result := Result + S;
  end;
end;

function LibraryPathFor(Platform: TSdPlatform): string;
var
  Modern: string;
begin
  if Platform = spAndroid then
  begin
    Result := AndroidRtlDir;
    Exit;
  end;
  if Platform = spWin64 then
  begin
    Result := ExpandRadMacros(EnvOptions.Win64Option(woLibrary));
    Modern := ModernWin64Dir;
    if (Result <> '') and (Modern <> '') then Result := Result + ';';
    Result := Result + Modern;
    Modern := W11Win64Dir;
    if (Result <> '') and (Modern <> '') then Result := Result + ';';
    Result := Result + Modern;
  end
  else
    Result := ExpandPathMacros(EnvOptions.LibraryPath);
end;

const
  { the modernized RTL/VCL's own units, compiled for Win64 too, with what they include and link, as Delphi 6 holds them once
    patched: those RAD Studio has no unit of, and those it has a unit of the same name of (DwmApi, ShellScaling, ShLwApi,
    UserEnv, WinSock2, WtsApi32), which they come before - a Win64 program that names them gets the same unit as a
    Win32 one. Borland's units the modernization changed are RAD Studio's Winapi.* / Vcl.* through the unit scopes }
  ModernWin64Files: array[0..18] of string = (
    'Source\Rtl\Win\Utf8Mode.pas', 'Source\Rtl\Win\WindowsEx.pas', 'Source\Rtl\Win\BCrypt.pas',
    'Source\Rtl\Win\PowrProf.pas', 'Source\Rtl\Win\Nsapi.pas', 'Source\Vcl\ModernMan.pas',
    'Source\Vcl\ModernManUtf8.pas', 'Lib\ModernMan.res', 'Lib\ModernManUtf8.res', 'Source\Rtl\Sys\FastMM4.pas',
    'Source\Rtl\Sys\FastMM4Messages.pas', 'Source\Rtl\Sys\FastMM4Options.inc', 'Source\Rtl\Sys\heapsnap.inc',
    'Source\Rtl\Win\DwmApi.pas', 'Source\Rtl\Win\ShellScaling.pas', 'Source\Rtl\Win\ShLwApi.pas',
    'Source\Rtl\Win\UserEnv.pas', 'Source\Rtl\Win\WinSock2.pas', 'Source\Rtl\Win\WtsApi32.pas');

{ a copy of Src at Dst unless Dst holds the same file (its size and time) }
function RefreshCopy(const Src, Dst: string): Boolean;
var
  A, B: TSearchRec;
  Same: Boolean;
begin
  Result := FindFirst(Src, faAnyFile, A) = 0;
  if not Result then Exit;
  Same := FindFirst(Dst, faAnyFile, B) = 0;
  if Same then
  begin
    Same := (A.Size = B.Size) and (A.Time = B.Time);
    FindClose(B);
  end;
  FindClose(A);
  if not Same then Result := CopyFile(PChar(Src), PChar(Dst), False);
end;

function ModernWin64Dir: string;
var
  I: Integer;
  Dir: string;
begin
  Result := '';
  if not FileExists(DelphiRoot + ModernWin64Files[0]) then Exit;
  Dir := LocalDataDir('Win64');
  if not ForceDirectories(Dir) then Exit;
  for I := Low(ModernWin64Files) to High(ModernWin64Files) do
    RefreshCopy(DelphiRoot + ModernWin64Files[I], Dir + ExtractFileName(ModernWin64Files[I]));
  Result := FolderArg(Dir);
end;

function W11Win64Dir: string;
begin
  Result := DelphiRoot + 'Components\W11\Win64';
  if DirectoryExists(Result) then
    Result := FolderArg(Result)
  else
    Result := '';
end;

function TSdProject.UnitScopes: string;
begin
  Result := Trim(OptStr(ThemeSection, UnitScopesKey, ''));
  if Result = '' then Result := EnvOptions.Win64Option(woScopes);
end;

procedure TSdProject.OtherSourceUnits(Source: TSdSourceFunc; Files: TStrings);
var
  T: TSourceTexts;
begin
  T := TSourceTexts.Create;
  try
    T.Source := Source;
    OtherSourceUnitsBy(T.UsesOf, Files);
  finally
    T.Free;
  end;
end;

procedure TSdProject.OtherSourceUnitsBy(UsesOf: TSdUsesFunc; Files: TStrings; Folders: TSdFolderFiles);
var
  Dirs, Names, Todo: TStringList;
  Seen: TTextMap;
  Own: TSdFolderFiles;
  I, J: Integer;

  { the units a source uses (its uses clauses, read from its tokens: no parse), the ones not seen
    yet for the search }
  procedure Scan(const FileName: string);
  var
    K: Integer;
  begin
    Names.Clear;
    try
      UsesOf(FileName, Names);
    except
      Exit;                      // neither a page nor a file: it names nothing
    end;
    for K := 0 to Names.Count - 1 do
      if Seen.Add(Names[K]) then Todo.Add(Names[K]);
  end;

begin
  Dirs := TStringList.Create;
  Names := TStringList.Create;
  Seen := TTextMap.Create(256);
  Todo := TStringList.Create;
  Own := nil;
  if Folders = nil then
  begin
    Own := TSdFolderFiles.Create;
    Folders := Own;
  end;
  try
    Dirs.Add(ExcludeTrailingPathDelimiter(Dir));
    AddPathList(Dirs, UnitSearchPath, Dir);
    for I := 0 to Dirs.Count - 1 do Dirs[I] := IncludeTrailingPathDelimiter(Dirs[I]);
    for I := 0 to UnitCount - 1 do Seen.Add(Units[I].Name);
    Scan(FFileName);
    for I := 0 to UnitCount - 1 do Scan(Units[I].FileName);
    { Todo grows while it is gone through: the units of each file found. A name is looked up in each
      folder's listing - most (SysUtils, Forms ...) are DCUs of no folder }
    I := 0;
    while I < Todo.Count do
    begin
      for J := 0 to Dirs.Count - 1 do
        if Folders.Has(Dirs[J], Todo[I] + '.pas') then
        begin
          Files.Add(Dirs[J] + Todo[I] + '.pas');
          Scan(Dirs[J] + Todo[I] + '.pas');
          Break;
        end;
      Inc(I);
    end;
  finally
    Own.Free;
    Dirs.Free;
    Names.Free;
    Seen.Free;
    Todo.Free;
  end;
end;

{ a Win64 project's folders take RAD Studio's macros ($(BDS) its folder, $(BDSLIB) ... as RAD Studio's projects write
  them: $(BDS)\source\DUnit\src), a Win32 project's Delphi 6's }
function TSdProject.DirOpt(const Key: string): string;
begin
  if Platform = spWin64 then Result := ExpandRadMacros(OptStr('Directories', Key, ''))
  else Result := ExpandPathMacros(OptStr('Directories', Key, ''));
end;

{ the project's value, else the default options' (Delphi's defproj.dof or D6 Studio's), else Default }
function TSdProject.OptStr(const Section, Key, Default: string): string;
begin
  { a key that is there answers its value (also an empty one), else the default #1: the
    ini file's ValueExists would read the names of the whole section first (asked at every idle) }
  if FDof <> nil then Result := FDof.ReadString(Section, Key, #1) else Result := #1;
  if Result = #1 then Result := DefaultOptStr(Section, Key, Default);
end;

function DefaultOptStr(const Section, Key, Default: string): string;
begin
  Result := DefaultOptions.ReadString(Section, Key, Default);
end;

function TSdProject.Conditionals: string;
var
  S, D: string;
  I: Integer;
begin
  Result := '';
  S := OptStr('Directories', 'Conditionals', '');
  while S <> '' do
  begin
    I := Pos(';', S);
    if I = 0 then I := Length(S) + 1;
    D := Trim(Copy(S, 1, I - 1));
    Delete(S, 1, I);
    if D <> '' then Result := Result + D + CRLF;
  end;
end;

function TSdProject.AddConditional(const Define: string): Boolean;
var
  L: TStringList;
  S: string;
begin
  L := TStringList.Create;
  try
    L.Text := Conditionals;
    Result := L.IndexOf(Define) < 0;
    if not Result then Exit;
    S := Trim(OptStr('Directories', 'Conditionals', ''));
    if S <> '' then S := S + ';';
    SetOptStr('Directories', 'Conditionals', S + Define);
    OptionsChanged;
  finally
    L.Free;
  end;
end;

function TSdProject.OptInt(const Section, Key: string; Default: Integer): Integer;
begin
  Result := StrToIntDef(OptStr(Section, Key, IntToStr(Default)), Default);
end;

procedure TSdProject.SetOptStr(const Section, Key, Value: string);
begin
  if FDof <> nil then FDof.WriteString(Section, Key, Value);
end;

procedure TSdProject.SetOptInt(const Section, Key: string; Value: Integer);
begin
  if FDof <> nil then FDof.WriteInteger(Section, Key, Value);
end;

function TSdProject.BuildEvents(Event: TSdBuildEvent): string;
var
  I: Integer;
  S: string;
begin
  Result := '';
  if FDof = nil then Exit;
  I := 1;
  repeat
    S := FDof.ReadString(BuildEventsSection, BuildEventKeys[Event] + IntToStr(I), #1);
    if S = #1 then Break;
    Result := Result + S + #13#10;
    Inc(I);
  until False;
end;

procedure TSdProject.SetBuildEvents(Event: TSdBuildEvent; const Commands: string);
var
  L: TStringList;
  I, N: Integer;
begin
  if FDof = nil then Exit;
  I := 1;
  while FDof.ValueExists(BuildEventsSection, BuildEventKeys[Event] + IntToStr(I)) do
  begin
    FDof.DeleteKey(BuildEventsSection, BuildEventKeys[Event] + IntToStr(I));
    Inc(I);
  end;
  { a key a line, the empty ones left out: the first key missing ends the list }
  L := TStringList.Create;
  try
    L.Text := Commands;
    N := 0;
    for I := 0 to L.Count - 1 do
      if Trim(L[I]) <> '' then
      begin
        Inc(N);
        FDof.WriteString(BuildEventsSection, BuildEventKeys[Event] + IntToStr(N), Trim(L[I]));
      end;
  finally
    L.Free;
  end;
end;

{ the .bpr's [IDEOPTIONS] text - the INI the IDE keeps there (the version information, the run
  parameters, the debugging folders) - into a scratch file FDof reads: TextWithIdeOptions and
  WriteIdeOptions put it back into the .bpr. A .bpr without one (RAD Studio writes none) gets an
  empty options file: the first option written adds the block to the .bpr }
procedure TSdProject.LoadIdeOptions;
var
  S, Block, Dir: string;
  A, B: Integer;
begin
  if FIdeFile <> '' then
  begin
    FreeAndNil(FDof);
    DeleteFile(FIdeFile);
    FIdeFile := '';
  end;
  S := ReadFileU(FFileName);
  A := Pos('<IDEOPTIONS>', S);
  B := Pos('</IDEOPTIONS>', S);
  if (A > 0) and (B > A) then
    Block := Copy(S, A + Length('<IDEOPTIONS>'), B - A - Length('<IDEOPTIONS>'))
  else
    Block := '';
  Dir := GetEnvironmentVariable('TEMP');
  if Dir = '' then Dir := ExtractFileDir(FFileName);
  FIdeFile := IncludeTrailingPathDelimiter(Dir) + 'd6studio-' + IntToHex(GetTickCount, 8) + '-' +
    ChangeFileExt(ExtractFileName(FFileName), '.ini');
  WriteFileU(FIdeFile, Block);
  FDof := TMemIniFile.Create(FIdeFile);
  { a C++Builder project RAD Studio made without [IDEOPTIONS] is a new project: Windows 10 1903
    or later with UTF-8 as its code page (Target Windows), as D6 Studio's new projects are. An
    older project keeps the system code page until Project Options says otherwise. }
  if ((A = 0) or (B <= A)) and (Pos('made by RAD Studio', S) > 0) then
    FDof.WriteString(ThemeSection, Utf8Key, '1');
end;

{ the .bpr text with its [IDEOPTIONS] block replaced by the options FDof holds - the block made
  before </PROJECT> when the .bpr has none and options were written }
function TSdProject.TextWithIdeOptions(const Text: string): string;
var
  A, B, P: Integer;
  Block, S: string;
begin
  Result := Text;
  if (FDof = nil) or (FIdeFile = '') then Exit;
  FDof.UpdateFile;
  Block := ReadFileU(FIdeFile);
  A := Pos('<IDEOPTIONS>', Text);
  B := Pos('</IDEOPTIONS>', Text);
  if (A > 0) and (B > A) then
  begin
    Result := Copy(Text, 1, A + Length('<IDEOPTIONS>') - 1) + #13#10 + Block + Copy(Text, B, MaxInt);
    Exit;
  end;
  if Trim(Block) = '' then Exit;
  P := Pos('</PROJECT>', Text);
  if P = 0 then
  begin
    S := Text;
    if (S <> '') and (S[Length(S)] <> #10) then S := S + #13#10;
    Result := S + '  <IDEOPTIONS>'#13#10 + Block + '  </IDEOPTIONS>'#13#10;
    Exit;
  end;
  Result := Copy(Text, 1, P - 1) + '  <IDEOPTIONS>'#13#10 + Block + '  </IDEOPTIONS>'#13#10 +
    Copy(Text, P, MaxInt);
end;

{ the project's options written where a C++Builder project keeps them: the .bpr's [IDEOPTIONS] }
procedure TSdProject.WriteIdeOptions;
var
  Text: string;
begin
  if (FDof = nil) or (FIdeFile = '') then Exit;
  Text := ReadFileU(FFileName);
  Text := TextWithIdeOptions(Text);
  WriteFileU(FFileName, Text);
end;

procedure TSdProject.SaveOptions;
begin
  if FDof = nil then Exit;
  { a C++Builder project keeps its options in the .bpr, not a .dof }
  if FCpp then
  begin
    WriteIdeOptions;
    WriteResChanges;
    FOptionsModified := False;
    Exit;
  end;
  if IsDefaults then
  begin
    ForceDirectories(ExtractFilePath(DefaultOptionsFile));
    WriteSystemIniFile(FDof);
    FreeAndNil(FDefaultOptions);
    Exit;
  end;
  if not FDof.SectionExists('FileVersion') then FDof.WriteString('FileVersion', 'Version', ProjectFileVersion);
  WriteSystemIniFile(FDof);
  WriteCfg;
  { renamed in memory (Rename): its resources go to the new name too }
  if FRenamedFrom <> '' then
  begin
    if FileExists(ChangeFileExt(FRenamedFrom, '.res')) and not FileExists(ChangeFileExt(FFileName, '.res')) then
      CopyFile(PChar(ChangeFileExt(FRenamedFrom, '.res')), PChar(ChangeFileExt(FFileName, '.res')), True);
    FRenamedFrom := '';
  end;
  FOptionsModified := False;
  WriteResChanges;
end;

{ the .dof, the icon in the .res or the version information changed since they were written }
function TSdProject.OptionsNeedSave: Boolean;
begin
  Result := FOptionsModified or (FNewIcon <> nil) or FVersionPending;
end;

procedure TSdProject.OptionsChanged;
begin
  if FDof = nil then Exit;
  if IsDefaults then SaveOptions
  else FOptionsModified := True;
end;

procedure TSdProject.RecordChanged;
begin
  if (FDof <> nil) and not FOptionsModified then
  begin
    if FCpp then WriteIdeOptions else WriteSystemIniFile(FDof);
  end;
end;

procedure TSdProject.DiscardOptions;
begin
  if (FDof = nil) or IsDefaults or not (FOptionsModified or (FNewIcon <> nil) or FVersionPending) then Exit;
  ReadOptions;
  { a .cfg that says this already is not written again }
  try
    WriteCfg;
  except
    on EInOutError do ;
  end;
end;

procedure TSdProject.IconChanged(Ico: TStream);
begin
  if FNewIcon = nil then FNewIcon := TMemoryStream.Create;
  FNewIcon.Clear;
  FNewIcon.CopyFrom(Ico, 0);
  Inc(FIconChanges);
end;

procedure TSdProject.VersionChanged;
begin
  FVersionPending := True;
end;

{ the icon first: a version resource written after it is not lost with the old icon's group. Each change
  goes before it is written, so that one which cannot be written stops no later save }
procedure TSdProject.WriteResChanges;
var
  Ico: TMemoryStream;
begin
  if IsDefaults then Exit;
  if FNewIcon <> nil then
  begin
    Ico := FNewIcon;
    FNewIcon := nil;
    try
      Ico.Position := 0;
      SetProjectIcon(ChangeFileExt(FFileName, '.res'), Ico);
    finally
      Ico.Free;
    end;
  end;
  if FVersionPending then
  begin
    FVersionPending := False;
    UpdateVersionInfo(Self, False);
  end;
  if FCpp then UpdateCppManifest(Self);
end;

function TSdProject.ReadIcon(Ico: TStream): Boolean;
begin
  Result := FNewIcon <> nil;
  if Result then
  begin
    Ico.Size := 0;
    Ico.CopyFrom(FNewIcon, 0);
    Ico.Position := 0;
  end
  else
    Result := ProjectIcon(ChangeFileExt(FFileName, '.res'), Ico);
end;

function TSdProject.IconKey: string;
begin
  Result := FileStampKey(ChangeFileExt(FFileName, '.res')) + '|' + IntToStr(FIconChanges);
end;

function TSdProject.OptionsText: string;
var
  L: TStringList;
begin
  Result := '';
  if FDof = nil then Exit;
  L := TStringList.Create;
  try
    FDof.GetStrings(L);
    Result := L.Text;
  finally
    L.Free;
  end;
end;

const
  BoolSwitches = 'BCDEFGHIJKLMNOPQRSTUVWX';
  BoolDefaults: array[1..23] of Integer = (0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 0, 0, 0, 0, 0, 1, 0, 1);

function CompilerSwitchDefault(Switch: Char): Integer;
var
  I: Integer;
begin
  case Switch of
    'A': Result := 8;
    'Y', 'Z': Result := 1;
  else
    I := Pos(Switch, BoolSwitches);
    if I > 0 then Result := BoolDefaults[I] else Result := 0;
  end;
end;

{ the file is there and holds exactly Text }
function FileHolds(const FileName, Text: string): Boolean;
begin
  try
    Result := FileExistsU(FileName) and (ReadFileU(FileName) = Text);
  except
    Result := False;
  end;
end;

{ a folder for a list of folders or a compiler argument: without its trailing backslash - but a
  drive's root keeps it ("D:" alone is the current folder of drive D, not its root) }
function FolderArg(const Dir: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(Dir);
  if (Length(Result) = 2) and (Result[2] = ':') then Result := Result + '\';
end;

procedure TSdProject.WriteCfg(const CfgFile: string = ''; const ExtraDirs: string = ''; Utf8: Boolean = False);
var
  S, T: string;
begin
  if FFileName = '' then Exit;
  T := CfgText(CfgFile <> '', ExtraDirs, Utf8);
  { a .cfg that says this already is left alone (also when it is read-only); one that cannot
    be written raises - the compiler would read stale options }
  if CfgFile <> '' then S := CfgFile else S := ChangeFileExt(FFileName, '.cfg');
  if not FileHolds(S, T) then WriteFileU(S, T);
end;

function TSdProject.CfgText(Scratch: Boolean; const ExtraDirs: string; Utf8: Boolean): string;
var
  L: TStringList;
  I, V: Integer;
  S: string;
  C: Char;
  Lost: Boolean;

  { dcc64 takes \" as a quote that belongs to the path: a path that ends with
    a backslash gets a "." ("C:\dir\." is the folder, a drive's root too). The compiler reads the
    system code page: a folder with other characters is named by its short name }
  procedure PathOpt(const Flag, Value: string);
  var
    V: string;
  begin
    V := CompilerPaths(Value);
    if (V <> '') and (V[Length(V)] = '\') and (Platform = spWin64) then V := V + '.';
    if V <> '' then L.Add('-' + Flag + '"' + V + '"');
  end;

begin
  { a C++Builder project: bpr2mak and make take the options from the .bpr }
  if FCpp then Exit;
  L := TStringList.Create;
  try
    L.Add('-$A' + IntToStr(OptInt('Compiler', 'A', CompilerSwitchDefault('A'))));
    for I := 1 to Length(BoolSwitches) do
    begin
      C := BoolSwitches[I];
      V := OptInt('Compiler', C, CompilerSwitchDefault(C));
      if V <> 0 then L.Add('-$' + C + '+') else L.Add('-$' + C + '-');
    end;
    { Delphi's pair defproj.dof / defproj.cfg: Y=1 is -$YD (definitions only), Y=2 -$Y+ }
    case OptInt('Compiler', 'Y', CompilerSwitchDefault('Y')) of
      0: L.Add('-$Y-');
      2: L.Add('-$Y+');
    else
      L.Add('-$YD');
    end;
    L.Add('-$Z' + IntToStr(OptInt('Compiler', 'Z', CompilerSwitchDefault('Z'))));
    if OptInt('Linker', 'ConsoleApp', 1) = 0 then L.Add('-cc') else L.Add('-cg');
    S := OptStr('Compiler', 'UnitAliases', 'WinTypes=Windows;WinProcs=Windows;DbiTypes=BDE;DbiProcs=BDE;DbiErrs=BDE;');
    if S <> '' then L.Add('-A' + S);
    if OptInt('Compiler', 'ShowHints', 1) <> 0 then L.Add('-H+') else L.Add('-H-');
    if OptInt('Compiler', 'ShowWarnings', 1) <> 0 then L.Add('-W+') else L.Add('-W-');
    L.Add('-M');
    L.Add(Format('-$M%d,%d', [OptInt('Linker', 'MinStackSize', 16384), OptInt('Linker', 'MaxStackSize', 1048576)]));
    L.Add('-K$' + IntToHex(OptInt('Linker', 'ImageBase', $400000), 8));
    { exception reports: the program's symbol table is made from a detailed map }
    if ExceptionReports then L.Add('-GD')
    else case OptInt('Linker', 'MapFile', 0) of
      1: L.Add('-GS');
      2: L.Add('-GP');
      3: L.Add('-GD');
    end;
    if OptInt('Linker', 'DebugInfo', 0) <> 0 then L.Add('-V');
    if OptInt('Linker', 'RemoteSymbols', 0) <> 0 then L.Add('-VR');
    { Linker | Linker output: DCUs, C object files (-J) or C++ object files with their headers
      (-JPH, N = namespaces, E = export all symbols) }
    case OptInt('Linker', 'OutputObjs', 0) of
      1: L.Add('-J');
      2:
        begin
          S := '-JPH';
          if OptInt(ThemeSection, 'ObjNamespaces', 0) <> 0 then S := S + 'N';
          if OptInt(ThemeSection, 'ObjExportAll', 0) <> 0 then S := S + 'E';
          L.Add(S);
        end;
    end;
    { Application | Target file extension }
    if Trim(OptStr(ThemeSection, 'TargetExt', '')) <> '' then L.Add('-TX' + TargetExt);
    { Compiler Messages: Delphi 6's dcc32 takes one switch per warning (-W+IDENT / -W-IDENT);
      Delphi 6's only has -W for warnings in general (the -W+ above), and refuses those with
      "Invalid compiler directive": its warnings are the compiler's own, not each switchable }
    if CompilerHasWarningSwitches then
      for I := Low(CompilerWarnings) to High(CompilerWarnings) do
      begin
        V := OptInt('Compiler', CompilerWarnings[I].Key, Ord(WarningOnByDefault(CompilerWarnings[I])));
        if V <> 0 then L.Add('-W+' + CompilerWarnings[I].Ident) else L.Add('-W-' + CompilerWarnings[I].Ident);
      end;
    { without -E the program would be written next to the scratch copy of the project source }
    if Scratch then PathOpt('E', FolderArg(OutputDir))
    else PathOpt('E', PlatformDirOpt(Self, 'OutputDir'));
    if Platform = spWin64 then
    begin
      PathOpt('NU', PlatformDirOpt(Self, 'UnitOutputDir'));
      L.Add('-NS' + UnitScopes);
    end
    else
      PathOpt('N', DirOpt('UnitOutputDir'));
    { the .bpl and .dcp of a package go where the IDE finds them }
    if IsPackage then
    begin
      PathOpt('LE', FolderArg(PackageOutputDir));
      PathOpt('LN', FolderArg(DcpOutputDir));
    end;
    S := UnitSearchPath;
    PathOpt('U', S);
    PathOpt('O', S);
    if (ExtraDirs <> '') and (S <> '') then S := ExtraDirs + ';' + S else S := ExtraDirs + S;
    PathOpt('I', S);
    PathOpt('R', S);
    S := OptStr('Directories', 'Conditionals', '');
    if S <> '' then L.Add('-D' + S);
    if OptInt('Directories', 'UsePackages', 0) <> 0 then
    begin
      S := OptStr('Directories', 'Packages', '');
      if S <> '' then L.Add('-LU' + S);
    end;
    { in the compiler's code page: the system's for dcc32, UTF-8 - D6 Studio's text - for the UTF-8
      compiler }
    if Utf8 then Result := L.Text else Result := IdeToSystem(L.Text, Lost);
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- RAD Studio (Win64) }

const
  { a Community Edition's and a trial's dcc32 and dcc64 refuse to compile from the command line - they print this and
    exit with 0; a Community Edition registers as the edition Starter }
  RadNoCommandLineEdition = 'Starter';
  RadCommandLineRefused = 'does not support command line compiling';
  RadRefusedText = 'does not compile from the command line (a Community Edition or a trial): Win64 builds need ' +
    'RAD Studio or Delphi Professional or a higher edition, licensed';

var
  RadRoot, RadVersion: string;
  RadRefused: string;   // the newest RAD Studio passed over: its compilers refuse the command line ('' none)
  RadRootDone: Boolean;

{ the dcc64.exe Exe compiles from the command line: run once without arguments, it does not refuse }
function CommandLineAllowed(const Exe: string): Boolean;
var
  Output: string;
  Code: Cardinal;
begin
  Result := not RunConsoleTool('"' + Exe + '"', ExtractFilePath(Exe), Output, Code) or
    (Pos(RadCommandLineRefused, Output) = 0);
end;

const
  RadStudioKey = 'Software\Embarcadero\BDS';

{ "23.0" > "9.0": compares the numbers before and after the dot (no StrToFloat: the decimal
  separator of the locale) }
function NewerVersion(const A, B: string): Boolean;
var
  MA, MB: Integer;
begin
  MA := StrToIntDef(Copy(A, 1, Pos('.', A + '.') - 1), -1);
  MB := StrToIntDef(Copy(B, 1, Pos('.', B + '.') - 1), -1);
  if MA <> MB then Result := MA > MB
  else Result := StrToIntDef(Copy(A, Pos('.', A + '.') + 1, 9), 0) > StrToIntDef(Copy(B, Pos('.', B + '.') + 1, 9), 0);
end;

{ the root folder of the newest RAD Studio that has dcc64 and compiles from the command line - not a Community
  Edition or a trial: its edition, else its dcc64 run once -, from its registration (the user's and the machine's: HKLM
  is read through WOW6432Node by this 32-bit program) }
function RadStudioRoot: string;
const
  Roots: array[0..1] of HKEY = (HKEY_CURRENT_USER, HKEY_LOCAL_MACHINE);
var
  R: TRegistry;
  Keys: TStringList;
  I, J: Integer;
  Best, Dir, Edition: string;
begin
{$IFDEF RAD6}
  if not RadRootDone then
  begin
    RadRootDone := True;
    Best := '';
    Keys := TStringList.Create;
    R := TRegistry.Create(KEY_READ);
    try
      for I := Low(Roots) to High(Roots) do
      begin
        R.RootKey := Roots[I];
        if not R.OpenKeyReadOnly(RadStudioKey) then Continue;
        R.GetKeyNames(Keys);
        R.CloseKey;
        for J := 0 to Keys.Count - 1 do
          if (Best = '') or NewerVersion(Keys[J], Best) then
            if R.OpenKeyReadOnly(RadStudioKey + '\' + Keys[J]) then
            begin
              Dir := IncludeTrailingPathDelimiter(R.ReadString('RootDir'));
              Edition := R.ReadString('Edition');
              R.CloseKey;
              if not FileExists(Dir + 'bin\dcc64.exe') then Continue;
              { Win64 builds take RAD Studio XE3 or later: its bcc64 compiles a C++Builder project
                for Win64 (XE2 has the dcc64 but no bcc64) }
              if not FileExists(Dir + 'bin\bcc64.exe') then Continue;
              if SameText(Edition, RadNoCommandLineEdition) or not CommandLineAllowed(Dir + 'bin\dcc64.exe') then
              begin
                if (RadRefused = '') or NewerVersion(Keys[J], RadRefused) then RadRefused := Keys[J];
              end
              else
              begin
                Best := Keys[J];
                RadRoot := Dir;
                RadVersion := Keys[J];
              end;
            end;
      end;
    finally
      R.Free;
      Keys.Free;
    end;
  end;
  Result := RadRoot;
{$ELSE}
  if not RadRootDone then
  begin
    RadRootDone := True;
    Best := '';
    Keys := TStringList.Create;
    R := TRegistry.Create(KEY_READ);
    try
      for I := Low(Roots) to High(Roots) do
      begin
        R.RootKey := Roots[I];
        if not R.OpenKeyReadOnly(RadStudioKey) then Continue;
        R.GetKeyNames(Keys);
        R.CloseKey;
        for J := 0 to Keys.Count - 1 do
          if (Best = '') or NewerVersion(Keys[J], Best) then
            if R.OpenKeyReadOnly(RadStudioKey + '\' + Keys[J]) then
            begin
              Dir := IncludeTrailingPathDelimiter(R.ReadString('RootDir'));
              Edition := R.ReadString('Edition');
              R.CloseKey;
              if not FileExists(Dir + 'bin\dcc64.exe') then Continue;
              if SameText(Edition, RadNoCommandLineEdition) or not CommandLineAllowed(Dir + 'bin\dcc64.exe') then
              begin
                if (RadRefused = '') or NewerVersion(Keys[J], RadRefused) then RadRefused := Keys[J];
              end
              else
              begin
                Best := Keys[J];
                RadRoot := Dir;
                RadVersion := Keys[J];
              end;
            end;
      end;
    finally
      R.Free;
      Keys.Free;
    end;
  end;
  Result := RadRoot;
{$ENDIF}
end;

function RadStudioMissing: string;
begin
{$IFDEF RAD6}
  if RadStudioRoot <> '' then Result := ''
  else if RadRefused <> '' then
    Result := Format('the RAD Studio installed (%s) %s', [RadRefused, RadRefusedText])
  else Result := 'no RAD Studio with bcc64.exe (C++Builder XE3 or later) is installed';
{$ELSE}
  if RadStudioRoot <> '' then Result := ''
  else if RadRefused <> '' then
    Result := Format('the RAD Studio installed (%s) %s', [RadRefused, RadRefusedText])
  else Result := 'no RAD Studio with dcc64.exe (Delphi XE2 or later) is installed';
{$ENDIF}
end;

function Dcc64Exe: string;
begin
  if RadStudioRoot <> '' then Result := RadStudioRoot + 'bin\dcc64.exe' else Result := '';
end;

function Bcc64Exe: string;
begin
  if RadStudioRoot <> '' then Result := RadStudioRoot + 'bin\bcc64.exe' else Result := '';
end;

function Dcc32Utf8Exe: string;
begin
  Result := DelphiBin + 'dcc32u8.exe';
  if not FileExists(Result) or not FileExists(Result + '.manifest') then Result := '';
end;

function Win64PackageDir: string;
begin
  if RadStudioRoot <> '' then Result := RadStudioRoot + 'bin64' else Result := '';
end;

function RadStudioVersion: string;
begin
  RadStudioRoot;
  Result := RadVersion;
end;

function RadStudioValue(const Sub, Name, Default: string): string;
const
  Roots: array[0..1] of HKEY = (HKEY_CURRENT_USER, HKEY_LOCAL_MACHINE);
var
  R: TRegistry;
  I: Integer;
  Key: string;
begin
  Result := Default;
  if RadStudioVersion = '' then Exit;
  Key := RadStudioKey + '\' + RadVersion;
  if Sub <> '' then Key := Key + '\' + Sub;
  R := TRegistry.Create(KEY_READ);
  try
    for I := Low(Roots) to High(Roots) do
    begin
      R.RootKey := Roots[I];
      if R.OpenKeyReadOnly(Key) then
      try
        if R.ValueExists(Name) then
        begin
          Result := R.ReadString(Name);
          Exit;
        end;
      finally
        R.CloseKey;
      end;
    end;
  finally
    R.Free;
  end;
end;

{ the folder RAD Studio keeps under a shell folder for its version: Embarcadero\Studio\<version> since 10 Seattle
  (17.0), Embarcadero\RAD Studio\<version> before }
function RadStudioDataDir(CSIDL: Integer): string;
begin
  Result := ShellFolder(CSIDL);
  if Result = '' then Exit;
  if NewerVersion('17.0', RadVersion) then Result := Result + 'Embarcadero\RAD Studio\' + RadVersion
  else Result := Result + 'Embarcadero\Studio\' + RadVersion;
end;

{ the value of one of RAD Studio's own macros; False for a name that is none of them }
function RadMacro(const Name: string; out Value: string): Boolean;
const
  CSIDL_PERSONAL = $0005;
  CSIDL_COMMON_DOCUMENTS = $002E;
var
  Root: string;
begin
  Root := ExcludeTrailingPathDelimiter(RadStudioRoot);
  Result := True;
  { a variable of RAD Studio's Environment Variables overrides its own (BDSCOMMONDIR moved elsewhere) }
  Value := RadStudioValue('Environment Variables', Name, #1);
  if Value <> #1 then Exit;
  if SameText(Name, 'BDS') then Value := Root
  else if SameText(Name, 'BDSLIB') then Value := Root + '\lib'
  else if SameText(Name, 'BDSBIN') then Value := Root + '\bin'
  else if SameText(Name, 'BDSINCLUDE') then Value := Root + '\include'
  else if SameText(Name, 'BDSUSERDIR') then Value := RadStudioDataDir(CSIDL_PERSONAL)
  else if SameText(Name, 'BDSCOMMONDIR') then Value := RadStudioDataDir(CSIDL_COMMON_DOCUMENTS)
  else if SameText(Name, 'PLATFORM') then Value := PlatformNames[spWin64]
  else Result := False;
end;

function AndroidRtlDir: string;
begin
  { an explicit one (the tests, a tree laid out differently) }
  Result := GetEnvironmentVariable('D6S_ANDROID_RTL');
  if (Result <> '') and DirectoryExists(Result) then
  begin
    Result := IncludeTrailingPathDelimiter(ExpandFileName(Result));
    Exit;
  end;
  { beside the IDE (Setup installs Source\Android there), the sources of a development build (work\p2\ide ->
    <repo>\source\android\rtl), and Delphi's own folder }
  Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\source\android\rtl');
  if not DirectoryExists(Result) then
    Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\..\..\source\android\rtl');
  if not DirectoryExists(Result) then
    Result := IncludeTrailingPathDelimiter(DelphiRoot) + 'Source\Android';
  if not DirectoryExists(Result) then Result := '';
end;

function IsAndroid(P: TSdProject): Boolean;
begin
  Result := (P <> nil) and (P.Platform = spAndroid);
end;

function AndroidPackage(P: TSdProject): string;
var
  Name: string;
  I: Integer;
begin
  Name := ChangeFileExt(ExtractFileName(P.FileName), '');
  Result := '';
  for I := 1 to Length(Name) do
    if Name[I] in ['a'..'z', 'A'..'Z', '0'..'9'] then Result := Result + LowerCase(Name[I]);
  if (Result = '') or (Result[1] in ['0'..'9']) then Result := 'app' + Result;
  Result := P.OptStr(AndroidSection, AndroidPackageKey, 'org.d6studio.' + Result);
end;

function PlatformDefines(Platform: TSdPlatform): string;
var
  Bds: Integer;
begin
  Result := '';
  if Platform = spAndroid then
  begin
    Result := '-WIN32'#13#10'-MSWINDOWS'#13#10'-CPU386'#13#10'ANDROID'#13#10'D7DROID'#13#10;
    Exit;
  end;
  if Platform <> spWin64 then Exit;
  Result := '-WIN32'#13#10'-CPU386'#13#10'-VER150'#13#10'WIN64'#13#10'CPUX64'#13#10'CPU64BITS'#13#10'UNICODE'#13#10 +
    'NATIVECODE'#13#10;
  { the compiler's version from RAD Studio's: XE2's registration 9.0 is CompilerVersion 23, from XE6 (14.0; 13.0 was
    never used) to 12 the compiler's is the registration's + 13 - RAD Studio 12's 23.0 is 36 -, and RAD Studio 13 registers
    as 37.0, its compiler's version }
  Bds := StrToIntDef(Copy(RadStudioVersion, 1, Pos('.', RadStudioVersion + '.') - 1), 0);
  if Bds >= 37 then Result := Result + 'VER' + IntToStr(Bds * 10) + #13#10
  else if Bds >= 14 then Result := Result + 'VER' + IntToStr((Bds + 13) * 10) + #13#10
  else if Bds >= 9 then Result := Result + 'VER' + IntToStr((Bds + 14) * 10) + #13#10;
end;

function ExpandRadMacros(const S: string): string;
var
  I, Q: Integer;
  Value: string;
begin
  Result := '';
  if RadStudioRoot = '' then
  begin
    Result := ExpandPathMacros(S);
    Exit;
  end;
  { RAD Studio's names first: ExpandPathMacros would take $(BDS) for Delphi 6's folder. Their values may name
    others ($(BDSLIB) in a variable of its own), expanded in turn by ExpandPathMacros }
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '$') and (I < Length(S)) and (S[I + 1] = '(') then
    begin
      Q := PosEx(')', S, I + 2);
      if (Q > 0) and RadMacro(Copy(S, I + 2, Q - I - 2), Value) then
      begin
        Result := Result + Value;
        I := Q + 1;
        Continue;
      end;
    end;
    Result := Result + S[I];
    Inc(I);
  end;
  Result := ExpandPathMacros(Result);
end;

{ ---------------------------------------------------------------- TSdCompiler }

constructor TSdCompiler.Create;
begin
  inherited Create;
  FMessages := TObjectList.Create(True);
  FLineCounts := TStringList.Create;
  FLineCounts.Sorted := True;
  FLineCounts.Duplicates := dupIgnore;
  FNotes := TStringList.Create;
  FRawOutput := TStringList.Create;
  FNames := TTextMap.Create(256);
  FFullNames := TStringList.Create;
end;

destructor TSdCompiler.Destroy;
begin
  FRawOutput.Free;
  FFolders.Free;
  FDirs.Free;
  FFullNames.Free;
  FNames.Free;
  FNotes.Free;
  FLineCounts.Free;
  FMessages.Free;
  inherited;
end;

{ a Run or Fail begins: no message, nothing counted, no file name resolved }
procedure TSdCompiler.Reset;
begin
  FMessages.Clear;
  FErrors := 0;
  FWarnings := 0;
  FHints := 0;
  FSummary := '';
  FCancelled := False;
  FLineCounts.Clear;
  FTotalLines := 0;
  FNames.Clear;
  FFullNames.Clear;
  FreeAndNil(FDirs);
  FreeAndNil(FFolders);
end;

{ the file a message names (as the compiler wrote it): from WorkDir, else from a folder of SearchPath
  (relative ones from WorkDir) - each name resolved once per Run, the folders listed once }
function TSdCompiler.FullName(const FileName, WorkDir, SearchPath: string): string;
var
  Obj: TObject;
  I: Integer;
begin
  if FNames.Find(FileName, Obj) then
  begin
    Result := FFullNames[Integer(Obj)];
    Exit;
  end;
  if IsAbsolutePath(FileName) then
    Result := FileName
  else
    Result := ExpandFileName(IncludeTrailingPathDelimiter(WorkDir) + FileName);
  if not FileExists(Result) then
  begin
    if FDirs = nil then
    begin
      FDirs := TStringList.Create;
      AddPathList(FDirs, SearchPath, WorkDir);
      for I := 0 to FDirs.Count - 1 do FDirs[I] := IncludeTrailingPathDelimiter(FDirs[I]);
      FFolders := TSdFolderFiles.Create;
    end;
    { a name the listing does not have (a short 8.3 name is in none) is looked for on the disk }
    for I := 0 to FDirs.Count - 1 do
      if FFolders.Has(FDirs[I], ExtractFileName(FileName)) or FileExists(FDirs[I] + ExtractFileName(FileName)) then
      begin
        Result := FDirs[I] + ExtractFileName(FileName);
        Break;
      end;
  end;
  FNames.Add(FileName, TObject(FFullNames.Add(Result)));
end;

{ "C:\Program Files (x86)\x\Unit1.pas(123) Error: text" -> file, 123, "Error: text".
  The line number is the first "(digits)" right after a name (not after a blank) that is followed
  by a blank or ends the text - the path itself may contain parentheses ("New folder (2) x"). }
function SplitFileLine(const S: string; var FileName: string; var LineNo: Integer; var Rest: string): Boolean;
var
  I, J: Integer;
  T: string;
begin
  Result := False;
  { C++Builder writes "Error E2449 .\Unit1.cpp 18: text" and "Warning W8004 ..." - the code,
    then the file and the line }
  T := TrimLeft(S);
  if (Pos('Error ', T) = 1) or (Pos('Warning ', T) = 1) or (Pos('Hint ', T) = 1) then
  begin
    I := Pos(' ', T);
    if I > 0 then
    begin
      Rest := Copy(T, I + 1, MaxInt);        // the code and what follows
      I := Pos(' ', Rest);
      if I > 0 then
      begin
        Rest := Copy(Rest, I + 1, MaxInt);   // the file, the line and the message
        J := Pos(': ', Rest);
        if J > 0 then
        begin
          I := J - 1;
          while (I > 0) and (Rest[I] in ['0'..'9']) do Dec(I);
          if (I > 0) and (Rest[I] = ' ') and (I < J - 1) then
          begin
            FileName := Copy(Rest, 1, I - 1);
            LineNo := StrToIntDef(Copy(Rest, I + 1, J - I - 1), 0);
            Rest := Copy(Rest, J + 2, MaxInt);
            Result := True;
            Exit;
          end;
        end;
      end;
    end;
  end;
  for I := 2 to Length(S) do
    if S[I] = ')' then
    begin
      J := I - 1;
      while (J > 0) and (S[J] in ['0'..'9']) do Dec(J);
      if (J > 1) and (J < I - 1) and (S[J] = '(') and (S[J - 1] <> ' ') and
         ((I = Length(S)) or (S[I + 1] in [' ', ':'])) then
      begin
        FileName := Copy(S, 1, J - 1);
        LineNo := StrToIntDef(Copy(S, J + 1, I - J - 1), 0);
        Rest := Copy(S, I + 2, MaxInt);
        Result := True;
        Exit;
      end;
    end;
end;

procedure TSdCompiler.Progress(const Segment: string);
var
  F, Rest: string;
  N, I, Old: Integer;
begin
  if not SplitFileLine(Segment, F, N, Rest) then Exit;
  { the compiler comes back to a file after the units it uses: count each file once, up to the
    highest line seen }
  I := FLineCounts.IndexOf(F);
  if I < 0 then I := FLineCounts.AddObject(F, nil);
  Old := Integer(FLineCounts.Objects[I]);
  if N > Old then
  begin
    FLineCounts.Objects[I] := TObject(N);
    Inc(FTotalLines, N - Old);
  end;
  if Assigned(FOnProgress) then FOnProgress(F, N, FTotalLines);
end;

function CreateJobObject(lpJobAttributes: PSecurityAttributes; lpName: PChar): THandle; stdcall;
  external kernel32 name 'CreateJobObjectA';
function AssignProcessToJobObject(hJob, hProcess: THandle): BOOL; stdcall;
  external kernel32 name 'AssignProcessToJobObject';
function TerminateJobObject(hJob: THandle; uExitCode: UINT): BOOL; stdcall;
  external kernel32 name 'TerminateJobObject';

procedure TSdCompiler.Cancel;
begin
  if not FRunning then Exit;
  FCancelled := True;
  { a build event's command: the command processor and what it started; RunWork's work stops at its next Reached }
  if FJob <> 0 then TerminateJobObject(FJob, 1)
  else if FProcess <> 0 then TerminateProcess(FProcess, 1);
end;

function TSdCompiler.RunWork(Work: TCompileWork): Boolean;
var
  Before, After: string;
  Next: TCompileWork;
begin
  { CommandsNextRun's commands and ThenNextRun's step are this run's alone }
  Before := FEventCommands[bePreBuild];
  After := FEventCommands[bePostBuild];
  FEventCommands[bePreBuild] := '';
  FEventCommands[bePostBuild] := '';
  Next := FThenRun;
  FThenRun := nil;
  Reset;
  FRunning := True;
  try
    { the build events around the work, as Run runs them around dcc32; the step after them }
    Result := RunEvent(bePreBuild, Before, '') and Work;
    if Result then Result := RunEvent(bePostBuild, After, '');
    if Result and Assigned(Next) then Result := Next;
  finally
    FRunning := False;
  end;
end;

procedure TSdCompiler.ThenNextRun(Work: TCompileWork);
begin
  FThenRun := Work;
end;

function TSdCompiler.Stage(const Action, What: string): Boolean;
begin
  if Assigned(FOnStage) then FOnStage(Action, What);
  Application.ProcessMessages;
  Result := not FCancelled;
end;

procedure TSdCompiler.Append(Lines: TStrings; const WorkDir: string);
var
  I: Integer;
begin
  for I := 0 to Lines.Count - 1 do ParseLine(Lines[I], WorkDir, '', Lines.Objects[I] <> nil);
end;

function TSdCompiler.Reached(const FileName: string; Line, TotalLines: Integer): Boolean;
begin
  FTotalLines := TotalLines;
  if Assigned(FOnProgress) then FOnProgress(FileName, Line, TotalLines);
  Application.ProcessMessages;
  Result := not FCancelled;
end;

function TSdCompiler.GetMessage(Index: Integer): TCompilerMessage;
begin
  Result := TCompilerMessage(FMessages[Index]);
end;

function TSdCompiler.MessageCount: Integer;
begin
  Result := FMessages.Count;
end;

function TSdCompiler.RawOutput: string;
begin
  Result := FRawOutput.Text;
end;

const
  MsgKindTexts: array[TMsgKind] of string = ('', '[Hint]', '[Warning]', '[Error]', '[Fatal Error]');

procedure TSdCompiler.ParseLine(const Line, WorkDir, SearchPath: string; Listed: Boolean);
var
  P, LineNo: Integer;
  FileName, Rest, KindStr, Text: string;
  Kind: TMsgKind;
  M: TCompilerMessage;
  T: string;
begin
  if Trim(Line) = '' then Exit;
  { a Community Edition's or a trial's compiler refuses to run and exits with 0: an error all the same }
  if (Pos(RadCommandLineRefused, Line) > 0) and (Copy(TrimLeft(Line), 1, 6) <> 'Fatal:') then
  begin
    ParseLine('Fatal: ' + Trim(Line) + ' The compiler ' + RadRefusedText + '.', WorkDir, SearchPath, Listed);
    Exit;
  end;
  { "File.pas(123) Error: text"  /  "Fatal: text"  /  "N lines, 0.05 seconds, ..." }
  Kind := mkInfo;
  FileName := '';
  LineNo := 0;
  Text := Line;
  if SplitFileLine(Line, FileName, LineNo, Rest) then
  begin
    { "Unit1.pas(41) " alone is the progress report of a finished unit, not a message }
    if Trim(Rest) = '' then Exit;
  end
  else
  begin
    FileName := '';
    LineNo := 0;
    Rest := Line;
  end;
  { C++Builder's "Error E2449 file line: text" / "Warning W8004 ..." }
  T := TrimLeft(Line);
  if Pos('Error ', T) = 1 then Kind := mkError
  else if Pos('Warning ', T) = 1 then Kind := mkWarning
  else if Pos('Hint ', T) = 1 then Kind := mkHint;
  if (Kind <> mkInfo) and (FileName <> '') then Text := Rest;
  { C++Builder: "Unit1.cpp(12): E2451 ..." / "...: W8004 ..." - the code's first letter is the
    kind, the rest is the message }
  if FileName <> '' then
  begin
    Rest := TrimLeft(Rest);
    if (Length(Rest) >= 2) and (Rest[1] in ['E', 'W', 'H']) and (Rest[2] in ['0'..'9']) then
    begin
      if Rest[1] = 'E' then Kind := mkError
      else if Rest[1] = 'W' then Kind := mkWarning
      else Kind := mkHint;
      Text := Rest;
    end;
  end;
  if Kind = mkInfo then
  begin
    P := Pos(': ', Rest);
    if P > 0 then
    begin
      KindStr := Copy(Rest, 1, P - 1);
      if KindStr = 'Error' then Kind := mkError
      else if KindStr = 'Fatal' then Kind := mkFatal
      else if KindStr = 'Warning' then Kind := mkWarning
      else if KindStr = 'Hint' then Kind := mkHint;
      if Kind <> mkInfo then Text := Copy(Rest, P + 2, MaxInt);
    end;
  end;
  if Kind = mkInfo then
  begin
    if not Listed then
    begin
      if (Pos(' lines, ', Line) > 0) and (Pos(' seconds', Line) > 0) then FSummary := Line;
      if (Pos('Borland Delphi', Line) = 1) or (Pos('Embarcadero Delphi', Line) = 1) or
        (Pos('Copyright (c)', Line) = 1) then Exit;
    end;
    FileName := '';
    LineNo := 0;
  end;
  M := TCompilerMessage.Create;
  M.Kind := Kind;
  M.Listed := Listed or (Kind <> mkInfo);
  M.Line := LineNo;
  if FileName <> '' then M.FileName := FullName(FileName, WorkDir, SearchPath);
  case Kind of
    mkError, mkFatal: Inc(FErrors);
    mkWarning: Inc(FWarnings);
    mkHint: Inc(FHints);
  end;
  if Kind = mkInfo then
    M.Text := Line
  { a message that names no file (a tool's "Warning: text") without a place }
  else if FileName = '' then
    M.Text := MsgKindTexts[Kind] + ' ' + Text
  else
    M.Text := Format('%s %s(%d): %s', [MsgKindTexts[Kind], ExtractFileName(FileName), LineNo, Text]);
  FMessages.Add(M);
  if Assigned(FOnOutput) then FOnOutput(M.Text);
end;

procedure TSdCompiler.Note(Lines: TStrings);
begin
  FNotes.Assign(Lines);
end;

function TSdCompiler.Fail(Lines: TStrings; const WorkDir: string): Boolean;
begin
  Result := Report(Lines, WorkDir, False, '');
end;

function TSdCompiler.Report(Lines: TStrings; const WorkDir: string; Ok: Boolean; const ASummary: string): Boolean;
var
  I: Integer;
begin
  { inside RunWork the messages come after the pre-build commands' and the run's Cancel and lines stay }
  if not FRunning then Reset;
  if Ok then FExitCode := 0 else FExitCode := 1;
  FEventCommands[bePreBuild] := '';
  FEventCommands[bePostBuild] := '';
  for I := 0 to FNotes.Count - 1 do ParseLine(FNotes[I], WorkDir, '', FNotes.Objects[I] <> nil);
  FNotes.Clear;
  for I := 0 to Lines.Count - 1 do ParseLine(Lines[I], WorkDir, '', Lines.Objects[I] <> nil);
  if ASummary <> '' then FSummary := ASummary;
  Result := Ok;
end;

{ starts the console program CmdLine in WorkDir without a window, what it writes to stdout and
  stderr into one pipe: ReadPipe its reading end, which the program does not inherit. Only the
  program keeps the writing end, so the pipe ends when the program has ended. False when the pipe
  or the program cannot be made: nothing is left open then, GetLastError tells why. Flags: more of
  CreateProcess's (CREATE_SUSPENDED) }
function StartPiped(const CmdLine, WorkDir: string; out ReadPipe: THandle;
  out PI: TProcessInformation; Flags: DWORD): Boolean;
var
  SA: TSecurityAttributes;
  WritePipe: THandle;
  SI: TStartupInfo;
  Cmd: string;
  Error: DWORD;
begin
  Result := False;
  SA.nLength := SizeOf(SA);
  SA.lpSecurityDescriptor := nil;
  SA.bInheritHandle := True;
  if not CreatePipe(ReadPipe, WritePipe, @SA, 65536) then
  begin
    ReadPipe := 0;
    Exit;
  end;
  SetHandleInformation(ReadPipe, HANDLE_FLAG_INHERIT, 0);
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  SI.dwFlags := STARTF_USESTDHANDLES or STARTF_USESHOWWINDOW;
  SI.wShowWindow := SW_HIDE;
  SI.hStdOutput := WritePipe;
  SI.hStdError := WritePipe;
  SI.hStdInput := GetStdHandle(STD_INPUT_HANDLE);
  Cmd := CmdLine;
  UniqueString(Cmd);                   // CreateProcess may write into the command line
  Result := CreateProcess(nil, PChar(Cmd), nil, nil, True, CREATE_NO_WINDOW or Flags, nil, PChar(WorkDir), SI, PI);
  Error := GetLastError;
  CloseHandle(WritePipe);
  if not Result then
  begin
    CloseHandle(ReadPipe);
    ReadPipe := 0;
    SetLastError(Error);
  end;
end;

{ what a program has written into the pipe ReadPipe so far ('' nothing yet), without waiting }
function ReadPipeChunk(ReadPipe: THandle): string;
var
  Buf: string;
  Avail, Got: DWORD;
begin
  Result := '';
  while PeekNamedPipe(ReadPipe, nil, 0, nil, @Avail, nil) and (Avail > 0) do
  begin
    SetLength(Buf, Avail);
    if not ReadFile(ReadPipe, Buf[1], Avail, Got, nil) or (Got = 0) then Break;
    Result := Result + Copy(Buf, 1, Got);
  end;
end;

{ the first whole line of Pending - up to a line feed, without it and a carriage return before it - taken off
  Pending; False: Pending holds no whole line }
function TakeLine(var Pending: string; out Line: string): Boolean;
var
  P: Integer;
begin
  P := Pos(#10, Pending);
  Result := P > 0;
  if not Result then Exit;
  Line := Copy(Pending, 1, P - 1);
  Delete(Pending, 1, P);
  if (Line <> '') and (Line[Length(Line)] = #13) then SetLength(Line, Length(Line) - 1);
end;

{ a line of a build event's tool in MSBuild's form of a message - "file(12): error X1: text", "file(12,5): warning
  X2: text", "file(12): fatal error X3: text" - as the compiler writes its messages ("file(12) Error: X1: text"),
  so that Messages opens its place; another line as it is }
function ToolMessageLine(const Line: string): string;
const
  Kinds: array[0..2] of string = ('fatal error', 'error', 'warning');
  DccKinds: array[0..2] of string = ('Fatal', 'Error', 'Warning');
var
  P, Q, I, K: Integer;
  Rest, LineNo: string;
begin
  Result := Line;
  P := Pos('): ', Line);
  if P = 0 then Exit;
  Q := P - 1;
  while (Q > 1) and (Line[Q] <> '(') do Dec(Q);
  if (Q <= 1) or (Q = P - 1) then Exit;
  for I := Q + 1 to P - 1 do
    if not (Line[I] in ['0'..'9', ',']) then Exit;
  LineNo := Copy(Line, Q + 1, P - Q - 1);
  if Pos(',', LineNo) > 0 then LineNo := Copy(LineNo, 1, Pos(',', LineNo) - 1);
  if LineNo = '' then Exit;
  Rest := Copy(Line, P + 3, MaxInt);
  for K := 0 to High(Kinds) do
    if SameText(Copy(Rest, 1, Length(Kinds[K])), Kinds[K]) and
      ((Length(Rest) = Length(Kinds[K])) or (Rest[Length(Kinds[K]) + 1] in [' ', ':'])) then
    begin
      Rest := TrimLeft(Copy(Rest, Length(Kinds[K]) + 1, MaxInt));
      if Copy(Rest, 1, 1) = ':' then Rest := TrimLeft(Copy(Rest, 2, MaxInt));
      Result := Copy(Line, 1, Q - 1) + '(' + LineNo + ') ' + DccKinds[K] + ': ' + Rest;
      Exit;
    end;
end;

{ a line a build event's command wrote, as IDE text: UTF-8 as it is, else the console's OEM code page (the command
  processor's own lines, most console programs') }
function ToolTextToIde(const Line: string): string;
begin
  if not HasHighBytes(Line) then Result := Line
  else if IsValidUtf8(Line) then Result := WideToIde(ToWide(Line, CP_UTF8))
  else Result := WideToIde(ToWide(Line, GetOEMCP));
end;

function TSdCompiler.RunCommand(const CmdLine, WorkDir: string; Lines: TStrings; out Code: Cardinal): Boolean;
var
  ReadPipe: THandle;
  PI: TProcessInformation;
  Pending: string;
  Done: Boolean;

  { the lines of Pending that are whole - Final: the rest too }
  procedure Take(Final: Boolean);
  var
    Line: string;
  begin
    if Final and (Pending <> '') then Pending := Pending + #10;
    while TakeLine(Pending, Line) do
      if Trim(Line) <> '' then Lines.AddObject(ToolMessageLine(ToolTextToIde(Line)), Lines);
  end;

begin
  Code := Cardinal(-1);
  { started suspended and put into a job before it runs: Cancel ends what it starts too }
  Result := StartPiped(CmdLine, WorkDir, ReadPipe, PI, CREATE_SUSPENDED);
  if not Result then Exit;
  FJob := CreateJobObject(nil, nil);
  { a job D6 Studio runs in itself may refuse it (Windows 7): then Cancel ends the command processor alone }
  if (FJob <> 0) and not AssignProcessToJobObject(FJob, PI.hProcess) then
  begin
    CloseHandle(FJob);
    FJob := 0;
  end;
  ResumeThread(PI.hThread);
  FProcess := PI.hProcess;
  try
    Pending := '';
    repeat
      Done := WaitForSingleObject(PI.hProcess, 30) <> WAIT_TIMEOUT;
      Pending := Pending + ReadPipeChunk(ReadPipe);
      Take(False);
      Application.ProcessMessages;
    until Done;
    { what started in the background keeps running (the job ends nothing when it is closed); what it wrote so far
      is taken }
    Pending := Pending + ReadPipeChunk(ReadPipe);
    Take(True);
    GetExitCodeProcess(PI.hProcess, Code);
  finally
    if WaitForSingleObject(PI.hProcess, 0) = WAIT_TIMEOUT then
      if FJob <> 0 then TerminateJobObject(FJob, 1) else TerminateProcess(PI.hProcess, 1);
    if FJob <> 0 then CloseHandle(FJob);
    FJob := 0;
    FProcess := 0;
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
    CloseHandle(ReadPipe);
  end;
end;

function TSdCompiler.RunCommands(const Title: string; Commands: TStrings; const WorkDir: string;
  Lines: TStrings): Boolean;
var
  I: Integer;
  Shell, Cmd: string;
  Code: Cardinal;
  WasRunning: Boolean;
begin
  Result := True;
  Shell := GetEnvironmentVariable('ComSpec');
  if Shell = '' then Shell := 'cmd.exe';
  WasRunning := FRunning;
  { a cancel of an earlier compile is not this one's }
  if not WasRunning then FCancelled := False;
  FRunning := True;
  try
    for I := 0 to Commands.Count - 1 do
    begin
      Cmd := Trim(Commands[I]);
      if Cmd = '' then Continue;
      Lines.AddObject(Title + ': ' + Cmd, Lines);
      { /S /C "...": the command processor takes the command line between the outer quotes as it is - quotes of
        its own too. The line is IDE text, which CreateProcess reads in D6 Studio's code page }
      if not RunCommand('"' + Shell + '" /S /C "' + Cmd + '"', WorkDir, Lines, Code) then
      begin
        Lines.AddObject(Format('Fatal: The %s command could not start (%s): %s', [LowerCase(Title),
          SysErrorMessage(GetLastError), Cmd]), Lines);
        Result := False;
      end
      else if FCancelled then
      begin
        Lines.AddObject(Format('Fatal: The %s command was cancelled: %s', [LowerCase(Title), Cmd]), Lines);
        Result := False;
      end
      else if Code <> 0 then
      begin
        Lines.AddObject(Format('Fatal: The %s command exited with code %d: %s', [LowerCase(Title), Integer(Code),
          Cmd]), Lines);
        Result := False;
      end;
      if not Result then Break;
    end;
  finally
    FRunning := WasRunning;
  end;
end;

procedure TSdCompiler.CommandsNextRun(Event: TSdBuildEvent; Commands: TStrings; const WorkDir: string);
begin
  FEventCommands[Event] := Commands.Text;
  FEventDir := WorkDir;
end;

{ the build event's commands of this Run (Commands' text): their lines its messages; False when one failed }
function TSdCompiler.RunEvent(Event: TSdBuildEvent; const Commands, SearchPath: string): Boolean;
var
  L, Lines: TStringList;
  I: Integer;
begin
  Result := True;
  if Trim(Commands) = '' then Exit;
  L := TStringList.Create;
  Lines := TStringList.Create;
  try
    L.Text := Commands;
    Result := RunCommands(BuildEventTitles[Event], L, FEventDir, Lines);
    for I := 0 to Lines.Count - 1 do ParseLine(Lines[I], FEventDir, SearchPath, True);
    Result := Result and (FErrors = 0) and not FCancelled;
  finally
    Lines.Free;
    L.Free;
  end;
end;

procedure TSdCompiler.FinishNextRun(const Exe: string; Major, Minor: Word; MoveDebug: Boolean;
  const SymbolMap: string; Room: Boolean; const RunMap: string; DropMap: Boolean; const ArchiveMap: string);
begin
  FFinishExe := Exe;
  FFinishMajor := Major;
  FFinishMinor := Minor;
  FFinishMoveDebug := MoveDebug;
  FFinishMap := SymbolMap;
  FFinishRoom := Room;
  FFinishRunMap := RunMap;
  FFinishDropMap := DropMap;
  FFinishArchive := ArchiveMap;
end;

function TSdCompiler.Run(const Dcc32, Args, WorkDir, SearchPath: string): Boolean;
var
  ReadPipe: THandle;
  PI: TProcessInformation;
  Cmd, Pending, Line, Exe, Before, After: string;
  P, I: Integer;
  Done: Boolean;

  procedure Drain;
  var
    Chunk: string;
  begin
    Chunk := ReadPipeChunk(ReadPipe);
    if Chunk <> '' then
    begin
      Pending := Pending + Chunk;
      while TakeLine(Pending, Line) do
      begin
        { the compiler writes in the system code page, D6 Studio's text is UTF-8 (UTF-8 mode) }
        Line := SystemToIde(Line);
        FRawOutput.Add(Line);
        { "file(line) " position reports overwrite each other with carriage returns; the last
          segment of the line is the final position, possibly followed by a message }
        while Pos(#13, Line) > 0 do
        begin
          P := Pos(#13, Line);
          if P > 1 then Progress(Copy(Line, 1, P - 1));
          Delete(Line, 1, P);
        end;
        Progress(Line);
        ParseLine(Line, WorkDir, SearchPath);
      end;
      { position reports of the unit that is still being compiled (no line end yet); a
        carriage return at the very end may be the first half of a CR LF }
      repeat
        P := Pos(#13, Pending);
        if (P = 0) or (P = Length(Pending)) then Break;
        if P > 1 then Progress(SystemToIde(Copy(Pending, 1, P - 1)));
        Delete(Pending, 1, P);
      until False;
    end;
  end;

begin
  Result := False;
  { FinishNextRun's program and CommandsNextRun's commands are this Run's alone }
  Exe := FFinishExe;
  FFinishExe := '';
  Before := FEventCommands[bePreBuild];
  After := FEventCommands[bePostBuild];
  FEventCommands[bePreBuild] := '';
  FEventCommands[bePostBuild] := '';
  Reset;
  FRawOutput.Clear;
  FExitCode := Cardinal(-1);
  for I := 0 to FNotes.Count - 1 do ParseLine(FNotes[I], WorkDir, SearchPath, FNotes.Objects[I] <> nil);
  FNotes.Clear;
  { the pre-build commands: one that fails, or Cancel, ends the compile before the compiler runs }
  if not RunEvent(bePreBuild, Before, SearchPath) then Exit;
  if not FileExists(Dcc32) then
  begin
    ParseLine('Fatal: Compiler not found: ' + Dcc32, WorkDir, '');
    Exit;
  end;
  Cmd := '"' + Dcc32 + '" ' + Args;
  FRunning := True;
  try
    if not StartPiped(Cmd, WorkDir, ReadPipe, PI) then
    begin
      ParseLine('Fatal: Cannot start the compiler (' + SysErrorMessage(GetLastError) + ')', WorkDir, '');
      Exit;
    end;
    FProcess := PI.hProcess;
    try
      Pending := '';
      repeat
        Done := WaitForSingleObject(PI.hProcess, 30) <> WAIT_TIMEOUT;
        Drain;
        Application.ProcessMessages;
      until Done;
      Drain;
      if Pending <> '' then
      begin
        while Pos(#13, Pending) > 0 do Delete(Pending, 1, Pos(#13, Pending));
        FRawOutput.Add(SystemToIde(Pending));
        ParseLine(Pending, WorkDir, SearchPath);
      end;
      GetExitCodeProcess(PI.hProcess, FExitCode);
    finally
      { also after an exception (in a handler of OnOutput or OnProgress): no compiler is left
        running, no handle open }
      if WaitForSingleObject(PI.hProcess, 0) = WAIT_TIMEOUT then TerminateProcess(PI.hProcess, 1);
      CloseHandle(PI.hThread);
      CloseHandle(PI.hProcess);
      CloseHandle(ReadPipe);
    end;
  finally
    FProcess := 0;
    FRunning := False;
  end;
  { the "N lines" of the summary is the exact total }
  P := Pos(' lines, ', FSummary);
  if P > 1 then FTotalLines := StrToIntDef(Trim(Copy(FSummary, 1, P - 1)), FTotalLines);
  Result := (FExitCode = 0) and (FErrors = 0) and not FCancelled;
  if Result and (Exe <> '') and ((FFinishMajor <> 0) or FFinishMoveDebug or (FFinishMap <> '') or FFinishRoom or
    (FFinishRunMap <> '') or (FFinishArchive <> '')) then
    FinishProgram(Exe, FFinishMajor, FFinishMinor, FFinishMoveDebug, FFinishMap, FFinishRoom, FFinishRunMap,
      FFinishDropMap, FFinishArchive);
  { the post-build commands: on the finished program, their lines after the compiler's messages }
  if Result then Result := RunEvent(bePostBuild, After, SearchPath);
end;

{ ---------------------------------------------------------------- resource scripts }

{ runs a console program (CmdLine, in WorkDir) without a window and waits for it - brcc32 takes
  a moment: what it wrote (its output and its errors) and its exit code; False when it cannot
  start }
function RunConsoleTool(const CmdLine, WorkDir: string; out Output: string; out Code: Cardinal): Boolean;
var
  ReadPipe: THandle;
  PI: TProcessInformation;
  Chunk: string;
  Buf: array[0..4095] of Char;
  Got: DWORD;
begin
  Output := '';
  Code := Cardinal(-1);
  Result := StartPiped(CmdLine, WorkDir, ReadPipe, PI);
  if not Result then Exit;
  try
    try
      while ReadFile(ReadPipe, Buf, SizeOf(Buf), Got, nil) and (Got > 0) do
      begin
        SetString(Chunk, Buf, Got);
        Output := Output + Chunk;
      end;
      WaitForSingleObject(PI.hProcess, INFINITE);
      GetExitCodeProcess(PI.hProcess, Code);
    finally
      CloseHandle(PI.hThread);
      CloseHandle(PI.hProcess);
    end;
  finally
    CloseHandle(ReadPipe);
  end;
end;

{ a line of brcc32's: "Error <file> <line> <column>: <text>" (Warning, Fatal) - False for
  another one (its banner); FileName '' when it names no place ("Error Could not open input file
  x.rc") }
function ParseBrccLine(const Line: string; out Kind, FileName: string; out LineNo: Integer;
  out Text: string): Boolean;
var
  P, Q: Integer;
  Head: string;
begin
  Result := False;
  FileName := '';
  LineNo := 0;
  P := Pos(' ', Line);
  if P = 0 then Exit;
  Kind := Copy(Line, 1, P - 1);
  if (Kind <> 'Error') and (Kind <> 'Warning') and (Kind <> 'Fatal') then Exit;
  Result := True;
  Text := Trim(Copy(Line, P + 1, MaxInt));
  Q := Pos(': ', Text);
  if Q = 0 then Exit;
  Head := Copy(Text, 1, Q - 1);                // "<file> <line> <column>": the file may have blanks
  P := LastDelimiter(' ', Head);
  if (P = 0) or (StrToIntDef(Copy(Head, P + 1, MaxInt), -1) < 0) then Exit;
  Head := Copy(Head, 1, P - 1);
  P := LastDelimiter(' ', Head);
  if (P = 0) or (StrToIntDef(Copy(Head, P + 1, MaxInt), -1) < 0) then Exit;
  LineNo := StrToInt(Copy(Head, P + 1, MaxInt));
  FileName := Copy(Head, 1, P - 1);
  Text := Copy(Text, Q + 2, MaxInt);
end;

{ the last write of a file (FILETIME, UTC); -1 when it is not there }
function StampTime(const FileName: string): Int64;
var
  S: TSdFileStamp;
begin
  S := FileStampU(FileName);
  if S.Exists then Result := Int64(S.Time) else Result := -1;
end;

procedure ResScriptInputs(const RcFile: string; Files: TStrings);
var
  S, Dir, W: string;
  I, J, N: Integer;

  { a name of the script: a file, as written or with its \\ escapes undone }
  procedure Take(const Name: string);
  var
    K: Integer;
    F: string;
  begin
    if Pos('.', Name) = 0 then Exit;
    for K := 0 to 1 do
    begin
      if K = 0 then F := Name
      else
      begin
        F := StringReplace(Name, '\\', '\', [rfReplaceAll]);
        if F = Name then Exit;
      end;
      if not IsAbsolutePath(F) then F := ExpandFileName(Dir + F);
      if not SameText(F, RcFile) and FileExistsU(F) then
      begin
        if Files.IndexOf(F) < 0 then Files.Add(F);
        Exit;
      end;
    end;
  end;

begin
  Files.Clear;
  try
    S := ReadFileU(RcFile);
  except
    Exit;
  end;
  Dir := ExtractFilePath(RcFile);
  N := Length(S);
  I := 1;
  while I <= N do
    if S[I] <= ' ' then Inc(I)
    else if (S[I] = '/') and (I < N) and (S[I + 1] = '*') then
    begin
      J := PosEx('*/', S, I + 2);
      if J = 0 then Break;
      I := J + 2;
    end
    else if (S[I] = '/') and (I < N) and (S[I + 1] = '/') then
    begin
      while (I <= N) and not (S[I] in [#10, #13]) do Inc(I);
    end
    else if S[I] = '"' then
    begin
      { a string: "" is a quote, a backslash takes the next character along }
      W := '';
      Inc(I);
      while (I <= N) and not (S[I] in [#10, #13]) do
        if (S[I] = '\') and (I < N) then
        begin
          W := W + S[I] + S[I + 1];
          Inc(I, 2);
        end
        else if S[I] <> '"' then
        begin
          W := W + S[I];
          Inc(I);
        end
        else if (I < N) and (S[I + 1] = '"') then
        begin
          W := W + '"';
          Inc(I, 2);
        end
        else
        begin
          Inc(I);
          Break;
        end;
      Take(W);
    end
    else
    begin
      J := I;
      while (I <= N) and (S[I] > ' ') and not (S[I] in [',', '"']) do Inc(I);
      if I = J then Inc(I) else Take(Copy(S, J, I - J));
    end;
end;

{ one resource script compiled by brcc32 in its folder - from a copy of Bytes of the same name in
  a temporary folder when Unsaved -, its messages added to Messages }
function CompileResScript(R: TProjectResScript; const Brcc32: string; Messages: TStrings;
  Unsaved: Boolean; const Bytes: string): Boolean;
var
  Dir, Scratch, Input, Cmd, Output, Kind, F, Text, CodeText: string;
  Status: Cardinal;
  Lines: TStringList;
  I, LineNo, Errors: Integer;
begin
  Result := False;
  if not FileExistsU(Brcc32) then
  begin
    Messages.Add('Fatal: Resource compiler not found: ' + Brcc32);
    Exit;
  end;
  Dir := ExtractFilePath(R.FileName);
  ForceDirectories(ExtractFilePath(R.ResFileName));
  Scratch := '';
  if Unsaved then
  begin
    Scratch := TempFolder + 'D6Studio-rc' + IntToStr(GetCurrentProcessId) + '\';
    ForceDirectories(Scratch);
    WriteFileU(Scratch + ExtractFileName(R.FileName), Bytes);
    Input := CompilerPath(Scratch + ExtractFileName(R.FileName));
  end
  else
    Input := ExtractFileName(CompilerPath(R.FileName));
  { brcc32 reads its command line in the system code page: names it takes (CompilerPath) }
  Cmd := '"' + CompilerPath(Brcc32) + '" -fo"' + CompilerPath(ExcludeTrailingPathDelimiter(ExtractFilePath(R.ResFileName))) +
    '\' + ExtractFileName(R.ResFileName) + '" "' + Input + '"';
  try
    if not RunConsoleTool(Cmd, FolderArg(Dir), Output, Status) then
    begin
      Messages.Add('Fatal: Cannot start the resource compiler (' + SysErrorMessage(GetLastError) + ')');
      Exit;
    end;
  finally
    if Scratch <> '' then
    begin
      DeleteFile(Scratch + ExtractFileName(R.FileName));
      RemoveDir(Scratch);
    end;
  end;
  Errors := 0;
  Lines := TStringList.Create;
  try
    Lines.Text := SystemToIde(Output);
    for I := 0 to Lines.Count - 1 do
    begin
      if not ParseBrccLine(Trim(Lines[I]), Kind, F, LineNo, Text) then Continue;
      if Kind <> 'Warning' then Inc(Errors);
      if F = '' then
      begin
        if Kind = 'Warning' then Messages.Add(Format('%s(1) Warning: %s', [R.FileName, Text]))
        else Messages.Add(Format('Fatal: %s: %s', [ExtractFileName(R.FileName), Text]));
        Continue;
      end;
      { the script by the name brcc32 had, else a file it names, from the script's folder }
      if SameText(F, ExtractFileName(Input)) or SameText(F, Input) then F := R.FileName
      else if not IsAbsolutePath(F) then F := ExpandFileName(Dir + F);
      Messages.Add(Format('%s(%d) %s: %s', [F, LineNo, Kind, Text]));
    end;
  finally
    Lines.Free;
  end;
  Result := (Status = 0) and (Errors = 0);
  if not Result and (Errors = 0) then
  begin
    if Status >= $C0000000 then CodeText := '$' + IntToHex(Status, 8) else CodeText := IntToStr(Status);
    Messages.Add(Format('Fatal: %s: brcc32 ended with exit code %s', [ExtractFileName(R.FileName), CodeText]));
  end;
  { brcc32 writes a .res without resources, and says nothing, when its folder lies in a folder
    whose name begins with a dot }
  if Result and (FileStampU(R.ResFileName).Size <= 32) then
    Messages.Add(Format('%s(1) Warning: brcc32 wrote no resources into %s', [R.FileName, ExtractFileName(R.ResFileName)]));
end;

function CompileResScripts(P: TSdProject; const Brcc32: string; Build: Boolean; Messages: TStrings;
  Unsaved: TSdUnsavedFunc): Boolean;
var
  I, K: Integer;
  R: TProjectResScript;
  Inputs: TStringList;
  ResTime: Int64;
  Stale, Modified: Boolean;
  Bytes: string;
begin
  Result := True;
  Inputs := TStringList.Create;
  try
    for I := 0 to P.ResScriptCount - 1 do
    begin
      R := P.ResScripts[I];
      { a C++Builder project's RESFILES may name a .res that has no .rc beside
        it (made elsewhere): nothing to compile }
      if P.IsCpp and SameText(ExtractFileExt(R.FileName), '.res') then Continue;
      Bytes := '';
      Modified := Assigned(Unsaved) and Unsaved(R.FileName, Bytes);
      if not Modified and not FileExistsU(R.FileName) then
      begin
        Messages.Add(Format('Fatal: File not found: ''%s''', [R.RelRc]));
        Result := False;
        Continue;
      end;
      ResTime := StampTime(R.ResFileName);
      Stale := Build or Modified or (ResTime < 0) or (StampTime(R.FileName) > ResTime);
      if not Stale then
      begin
        ResScriptInputs(R.FileName, Inputs);
        for K := 0 to Inputs.Count - 1 do
          if StampTime(Inputs[K]) > ResTime then
          begin
            Stale := True;
            Break;
          end;
      end;
      if Stale and not CompileResScript(R, Brcc32, Messages, Modified, Bytes) then Result := False;
    end;
  finally
    Inputs.Free;
  end;
end;

{ ---------------------------------------------------------------- code-page sources }

{ a source held in encoding E (Text: its editor text) is not as the compiler must read it - Utf8:
  UTF-8 without byte order mark, for a program in UTF-8; else a code page. The editor text of a
  Unicode encoding is UTF-8: its bytes are dcc32's when the file is UTF-8 without byte order mark
  (Delphi 6 refuses one) and, for a code page, all ASCII }
function SourceNeedsCopy(const Text: string; const E: TSdEncoding; Utf8: Boolean): Boolean;
begin
  if not Utf8 then
    Result := IsUnicodeEncoding(E) and ((E.CodePage <> CP_UTF8) or E.BOM or HasHighBytes(Text))
  else if IsUnicodeEncoding(E) then
    Result := (E.CodePage <> CP_UTF8) or E.BOM
  else
    Result := HasHighBytes(Text);
end;

function CodePageSource(const FileName, Text: string; const E: TSdEncoding; Warnings: TStrings;
  out Bytes: string; Utf8: Boolean = False): Boolean;
var
  Toks: TRawToks;
  Lost, AsIs: Boolean;
  I, Line: Integer;
  S: string;
begin
  Bytes := '';
  Result := SourceNeedsCopy(Text, E, Utf8);
  if not Result then Exit;
  if Utf8 then
  begin
    { a program in UTF-8: the editor text of a Unicode encoding is its UTF-8 already (a byte order
      mark dropped), a code-page file's characters become UTF-8 }
    if IsUnicodeEncoding(E) then Bytes := Text
    else Bytes := FromWide(ToWide(Text, E.CodePage), CP_UTF8, Lost);
    Exit;
  end;
  Bytes := FromWide(ToWide(Text, CP_UTF8), SystemEncoding.CodePage, Lost);
  if not Lost then Exit;
  { where: a comment may lose characters (they mean nothing to the compiler); a string, a
    directive (a file name) or anything else may not - the file is compiled as Delphi 6 compiles
    it, one warning per line }
  AsIs := False;
  Toks := TRawToks.Create(Text);
  try
    Line := 0;
    for I := 0 to Toks.N - 1 do
    begin
      if (Toks.T[I].Line = Line) or ((Toks.T[I].Kind = tkComment) and not Toks.IsDirective(I)) then Continue;
      S := Toks.Txt(I);
      if not HasHighBytes(S) then Continue;
      FromWide(ToWide(S, CP_UTF8), SystemEncoding.CodePage, Lost);
      if not Lost then Continue;
      Line := Toks.T[I].Line;
      AsIs := True;
      Warnings.Add(Format('%s(%d) Warning: Character not in the system code page (%s): the file is ' +
        'compiled as its UTF-8 bytes, as Delphi 6 reads it', [FileName, Line, EncodingShortName(SystemEncoding)]));
    end;
  finally
    Toks.Free;
  end;
  if not AsIs then Exit;
  { UTF-8 without byte order mark: the file's own bytes }
  Result := (E.CodePage <> CP_UTF8) or E.BOM;
  if Result then Bytes := Text else Bytes := '';
end;

function HasHighLiteral(const Text: string): Boolean;
var
  Toks: TRawToks;
  I: Integer;
begin
  Result := False;
  if not HasHighBytes(Text) then Exit;
  Toks := TRawToks.Create(Text);
  try
    for I := 0 to Toks.N - 1 do
      if (Toks.T[I].Kind = tkString) and HasHighBytes(Toks.Txt(I)) then
      begin
        Result := True;
        Exit;
      end;
  finally
    Toks.Free;
  end;
end;

function DfmBeyondAscii(const Dfm: string): Boolean;
var
  I, V: Integer;
begin
  Result := HasHighBytes(Dfm);
  I := 1;
  while not Result and (I <= Length(Dfm)) do
  begin
    if Dfm[I] <> '#' then
    begin
      Inc(I);
      Continue;
    end;
    { #233, #$E9: a character code (only strings have them) }
    Inc(I);
    V := 0;
    if (I <= Length(Dfm)) and (Dfm[I] = '$') then
    begin
      Inc(I);
      while (I <= Length(Dfm)) and (V < $10000) do
      begin
        case Dfm[I] of
          '0'..'9': V := V * 16 + Ord(Dfm[I]) - Ord('0');
          'A'..'F': V := V * 16 + Ord(Dfm[I]) - Ord('A') + 10;
          'a'..'f': V := V * 16 + Ord(Dfm[I]) - Ord('a') + 10;
        else
          Break;
        end;
        Inc(I);
      end;
    end
    else
      while (I <= Length(Dfm)) and (Dfm[I] in ['0'..'9']) and (V < $10000) do
      begin
        V := V * 10 + Ord(Dfm[I]) - Ord('0');
        Inc(I);
      end;
    Result := V >= 128;
  end;
end;

{ ---------------------------------------------------------------- TSdScratchBuild }

const
  { the list in the scratch folder of the units compiled from copies into unit folders: a line each,
    <.dcu>|<its stamp after that compile> (TSdScratchBuild.WriteUnitList, RemoveOrphanRoots) }
  UnitListName = 'units.txt';

{ a scratch file written as it is, without WriteFileU's safe save and flush: nothing is lost when the write
  fails - the next compile makes the copy again (its stamp is not the one written). Its last write time is
  4 seconds back: older than the .dcu any later compile makes of it - dcc32's make compares DOS times
  (2 seconds apart) and compiles a unit whose source is not older than its .dcu -, newer than a .dcu made
  before (one dcc32 finds outside the folders whose .dcu a new copy deletes: beside a search path unit) }
procedure WriteScratchFile(const Path, Data: string);
const
  FILE_WRITE_ATTRIBUTES = $0100;
var
  H: THandle;
  Done: DWORD;
  T: TFileTime;
begin
  ForceDirectoriesU(ExtractFilePath(Path));
  H := OpenU(Path, GENERIC_WRITE, CREATE_ALWAYS);
  try
    if (Data <> '') and not (WriteFile(H, Data[1], Length(Data), Done, nil) and (Done = DWORD(Length(Data)))) then
      RaiseLastOSError;
  finally
    CloseHandle(H);
  end;
  GetSystemTimeAsFileTime(T);
  Int64(T) := Int64(T) - 4 * 10000000;
  H := OpenU(Path, FILE_WRITE_ATTRIBUTES, OPEN_EXISTING);
  try
    SetFileTime(H, nil, nil, @T);
  finally
    CloseHandle(H);
  end;
end;

function IsUnitFile(const FileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(FileName), '.pas');
end;

{ the .dcu files the list of the scratch folder Root names (UnitListName) deleted while they have the stamp
  it gives them }
procedure DropListedUnits(const Root: string);
var
  L: TStringList;
  I, P: Integer;
begin
  if not FileExistsU(Root + UnitListName) then Exit;
  L := TStringList.Create;
  try
    L.Text := ReadFileU(Root + UnitListName);
    for I := 0 to L.Count - 1 do
    begin
      P := LastDelimiter('|', L[I]);
      if (P > 1) and (FileStampKey(Copy(L[I], 1, P - 1)) = Copy(L[I], P + 1, MaxInt)) then
        DeleteFileU(Copy(L[I], 1, P - 1));
    end;
  finally
    L.Free;
  end;
end;

{ the scratch folders (D6Studio-<pid>) in Temp of D6 Studio processes that are gone - ended without removing
  theirs (ended from outside, crashed) -, with the units compiled from their copies that are still those
  (DropListedUnits); a folder whose process id is in use (by D6 Studio or not) stays }
procedure RemoveOrphanRoots(const Temp: string);
var
  SR: TSearchRec;
  Pid: Integer;
  H: THandle;
begin
  if FindFirst(Temp + 'D6Studio-*', faDirectory, SR) <> 0 then Exit;
  try
    repeat
      if SR.Attr and faDirectory = 0 then Continue;
      Pid := StrToIntDef(Copy(SR.Name, Length('D6Studio-') + 1, MaxInt), 0);
      if Pid <= 0 then Continue;
      H := OpenProcess(SYNCHRONIZE, False, Pid);
      if H <> 0 then CloseHandle(H)
      else if GetLastError = ERROR_INVALID_PARAMETER then
      begin
        DropListedUnits(Temp + SR.Name + '\');
        RemoveTree(Temp + SR.Name + '\');
      end;
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

{ the files of the folder Dir (with its backslash) and its subfolders that Keep does not name deleted, the
  subfolders left empty removed }
procedure SweepFolder(const Dir: string; Keep: TTextMap);
var
  SR: TSearchRec;
begin
  if FindFirst(Dir + '*', faAnyFile, SR) <> 0 then Exit;
  try
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then Continue;
      if SR.Attr and faDirectory <> 0 then
      begin
        SweepFolder(Dir + SR.Name + '\', Keep);
        RemoveDir(Dir + SR.Name);
      end
      else if not Keep.Has(Dir + SR.Name) then
        DeleteFileU(Dir + SR.Name);
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

{ Base (no backslash), or Base-2, Base-3 ...: the first name of which neither the folder nor its idle name
  (TSdScratchProject) is there; with its backslash }
function UnusedDir(const Base: string): string;
var
  N: Integer;
begin
  Result := Base;
  N := 1;
  while DirectoryExists(Result) or DirectoryExists(Result + '.idle') do
  begin
    Inc(N);
    Result := Base + '-' + IntToStr(N);
  end;
  Result := Result + '\';
end;

{ the .dcu the compiler makes of a unit copy F with UnitDir its unit folder ('' beside the copy) }
function DcuOf(F: TSdScratchFile; const UnitDir: string): string;
begin
  if UnitDir <> '' then Result := UnitDir + ChangeFileExt(ExtractFileName(F.ScratchName), '.dcu')
  else Result := ChangeFileExt(F.ScratchName, '.dcu');
end;

constructor TSdScratchProject.Create(const AProjectFile, ADir: string);
begin
  inherited Create;
  ProjectFile := AProjectFile;
  Files := TObjectList.Create(True);
  ByReal := TTextMap.Create(64);
  ByScratch := TTextMap.Create(64);
  Reset(ADir);
end;

destructor TSdScratchProject.Destroy;
begin
  ByScratch.Free;
  ByReal.Free;
  Files.Free;
  inherited Destroy;
end;

procedure TSdScratchProject.Reset(const ADir: string);
begin
  ByScratch.Clear;
  ByReal.Clear;
  Files.Clear;
  Dir := ADir;
  IdleDir := ExcludeTrailingPathDelimiter(ADir) + '.idle\';
end;

constructor TSdScratchBuild.Create;
begin
  inherited Create;
  FProjects := TObjectList.Create(True);
  FUsed := TList.Create;
end;

destructor TSdScratchBuild.Destroy;
begin
  ForgetAll;
  FUsed.Free;
  FProjects.Free;
  inherited;
end;

{ the folder of the project ProjectFile's copies (Make: made when it has none; else nil) }
function TSdScratchBuild.ProjectFor(const ProjectFile: string; Make: Boolean): TSdScratchProject;
var
  I: Integer;
begin
  for I := 0 to FProjects.Count - 1 do
  begin
    Result := TSdScratchProject(FProjects[I]);
    if SameText(Result.ProjectFile, ProjectFile) then Exit;
  end;
  Result := nil;
  if not Make then Exit;
  if FRoot = '' then
  begin
    { a folder dcc32 can open (it reads the system code page): the short name of a temporary
      folder with other characters - the copies keep that name in the project source and in
      dcc32's messages (RealNames) }
    FRoot := IncludeTrailingPathDelimiter(CompilerPath(TempFolder)) + Format('D6Studio-%d\', [GetCurrentProcessId]);
    RemoveTree(FRoot);     // left over by an instance that crashed
    RemoveOrphanRoots(ExtractFilePath(ExcludeTrailingPathDelimiter(FRoot)));
  end;
  { named for the project file's name and the hash of its path: ASCII, as dcc32 takes it }
  Result := TSdScratchProject.Create(ProjectFile, UnusedDir(FRoot + DataFolderName(ProjectFile)));
  FProjects.Add(Result);
end;

{ the copy of RealName named ScratchName. A file of another real file that holds the name gives it up - not
  one given to the compile under way: its unit's .dcu made from it goes, its copy is written over }
function TSdScratchBuild.FileAt(const RealName, ScratchName: string): TSdScratchFile;
var
  Obj: TObject;
begin
  if FProject.ByScratch.Find(ScratchName, Obj) and (Obj <> nil) then
  begin
    DropOwnDcu(TSdScratchFile(Obj));
    FProject.ByReal.Put(TSdScratchFile(Obj).RealName, nil);
    if not TSdScratchFile(Obj).Used then FProject.Files.Remove(Obj);
  end;
  Result := TSdScratchFile.Create;
  Result.RealName := RealName;
  Result.ScratchName := ScratchName;
  FProject.Files.Add(Result);
  FProject.ByReal.Put(RealName, Result);
  FProject.ByScratch.Put(ScratchName, Result);
end;

{ the copy of RealName: in the folder under its own name, the same at every compile - search path units
  must keep it, dcc32 finds them by their names in the project source's folder; one of the same name from
  another folder given to the same compile goes to a subfolder (a project's unit, named by its in path) }
function TSdScratchBuild.FileFor(const RealName: string): TSdScratchFile;
var
  Obj: TObject;
  Name: string;
  N: Integer;
begin
  if FProject = nil then raise Exception.Create('TSdScratchBuild: no compile was started');
  if FProject.ByReal.Find(RealName, Obj) and (Obj <> nil) then
  begin
    Result := TSdScratchFile(Obj);
    Exit;
  end;
  Name := FProject.Dir + ExtractFileName(RealName);
  N := 1;
  while FProject.ByScratch.Find(Name, Obj) and (Obj <> nil) and TSdScratchFile(Obj).Used do
  begin
    Inc(N);
    Name := FProject.Dir + IntToStr(N) + '\' + ExtractFileName(RealName);
  end;
  Result := FileAt(RealName, Name);
end;

{ the file of F's real file with the extension Ext (a unit's form, the project source's .cfg), beside F's copy }
function TSdScratchBuild.FileBeside(F: TSdScratchFile; const Ext: string): TSdScratchFile;
var
  Obj: TObject;
begin
  if FProject.ByScratch.Find(ChangeFileExt(F.ScratchName, Ext), Obj) and (Obj <> nil) and
    SameText(TSdScratchFile(Obj).RealName, ChangeFileExt(F.RealName, Ext)) then
    Result := TSdScratchFile(Obj)
  else
    Result := FileAt(ChangeFileExt(F.RealName, Ext), ChangeFileExt(F.ScratchName, Ext));
end;

procedure TSdScratchBuild.Use(F: TSdScratchFile);
begin
  if F.Used then Exit;
  F.Used := True;
  FUsed.Add(F);
end;

{ the copy is on the disk as it was written }
function TSdScratchBuild.Current(F: TSdScratchFile): Boolean;
begin
  Result := F.Present and (FileStampKey(F.ScratchName) = F.Stamp);
end;

{ a unit copy's .dcu deleted: beside the copy, and in UnitDir ('' none) }
procedure TSdScratchBuild.DropDcu(F: TSdScratchFile; const UnitDir: string);
begin
  F.Compiled := False;
  if not IsUnitFile(F.ScratchName) then Exit;
  DeleteFileU(DcuOf(F, ''));
  if UnitDir <> '' then DeleteFileU(DcuOf(F, UnitDir));
end;

{ the .dcu the unit of F's copy was compiled into (Compiled) deleted in its unit folder while it is still that
  one (beside the copy it goes with the folder) }
procedure TSdScratchBuild.DropOwnDcu(F: TSdScratchFile);
begin
  if F.Compiled and (F.UnitDir <> '') and (FileStampKey(DcuOf(F, F.UnitDir)) = F.DcuStamp) then
    DeleteFileU(DcuOf(F, F.UnitDir));
  F.Compiled := False;
end;

{ F holds Bytes: written when it held other ones (the same hash and size are compared byte for byte) }
procedure TSdScratchBuild.Put(F: TSdScratchFile; const Bytes, SavedKey: string);
var
  H: Cardinal;
  Same: Boolean;
begin
  H := TextHash(Bytes);
  Same := Current(F) and (F.Hash = H) and (F.Size = Length(Bytes));
  if Same then
    try
      Same := ReadFileU(F.ScratchName) = Bytes;
    except
      Same := False;
    end;
  if not Same then
  begin
    { a unit's new text: its .dcu, made of what was there, goes - beside the copy and in the unit folder }
    DropOwnDcu(F);
    DropDcu(F, FUnitDir);
    F.Present := False;
    WriteScratchFile(F.ScratchName, Bytes);
    F.Hash := H;
    F.Size := Length(Bytes);
    F.Stamp := FileStampKey(F.ScratchName);
    F.Present := True;
  end;
  F.SavedKey := SavedKey;
  Use(F);
end;

{ P's folder goes, under either name, with the units compiled from its copies of saved text in their unit
  folders that are still those: their text is not the files' (converted), and a later make - of Delphi 6
  too - would take them for up to date }
procedure TSdScratchBuild.Clean(P: TSdScratchProject);
var
  I: Integer;
  F: TSdScratchFile;
begin
  for I := 0 to P.Files.Count - 1 do
  begin
    F := TSdScratchFile(P.Files[I]);
    DropOwnDcu(F);
    F.Present := False;
    F.Used := False;
  end;
  RemoveTree(P.Dir);
  RemoveTree(P.IdleDir);
end;

{ the list of the units compiled from copies into unit folders (UnitListName), for the session after a
  crash (RemoveOrphanRoots); none: no list }
procedure TSdScratchBuild.WriteUnitList;
var
  I, J: Integer;
  F: TSdScratchFile;
  L: TStringList;
begin
  if FRoot = '' then Exit;
  L := TStringList.Create;
  try
    for I := 0 to FProjects.Count - 1 do
      with TSdScratchProject(FProjects[I]) do
        for J := 0 to Files.Count - 1 do
        begin
          F := TSdScratchFile(Files[J]);
          if F.Compiled and (F.UnitDir <> '') and (F.DcuStamp <> '') then
            L.Add(DcuOf(F, F.UnitDir) + '|' + F.DcuStamp);
        end;
    try
      if L.Count = 0 then DeleteFileU(FRoot + UnitListName)
      else WriteScratchFile(FRoot + UnitListName, L.Text);
    except
      { a help for after a crash: no compile fails for it }
    end;
  finally
    L.Free;
  end;
end;

procedure TSdScratchBuild.Start(Project: TSdProject; const UnitDir, Options: string);
var
  I: Integer;
  P: TSdScratchProject;
begin
  FUsed.Clear;
  FUnitDir := UnitDir;
  FOptions := Options;
  P := ProjectFor(Project.FileName, True);
  FProject := P;
  for I := 0 to P.Files.Count - 1 do TSdScratchFile(P.Files[I]).Used := False;
  { the folder under its name for the compile. One that cannot be named so - or under that name already,
    as a cleanup left it - goes, with what was made of it; when a part of it stays (a file in use), the
    project takes another folder: what lies in a folder dcc32 reads is what was written there }
  if DirectoryExists(ExcludeTrailingPathDelimiter(P.Dir)) or
    (DirectoryExists(ExcludeTrailingPathDelimiter(P.IdleDir)) and
    not RenameFileU(ExcludeTrailingPathDelimiter(P.IdleDir), ExcludeTrailingPathDelimiter(P.Dir))) then
  begin
    Clean(P);
    if DirectoryExists(ExcludeTrailingPathDelimiter(P.Dir)) or DirectoryExists(ExcludeTrailingPathDelimiter(P.IdleDir)) then
      P.Reset(UnusedDir(FRoot + DataFolderName(P.ProjectFile)));
  end;
end;

function TSdScratchBuild.AddUnit(const RealName, Bytes, Dfm: string; const SavedKey: string): string;
var
  F: TSdScratchFile;
begin
  F := FileFor(RealName);
  Put(F, Bytes, SavedKey);
  if Dfm <> '' then Put(FileBeside(F, '.dfm'), Dfm, SavedKey);
  Result := F.ScratchName;
end;

function TSdScratchBuild.KeepUnit(const RealName, SavedKey: string): Boolean;
var
  Obj: TObject;
  F, Form: TSdScratchFile;
begin
  Result := False;
  if (SavedKey = '') or (FProject = nil) or not FProject.ByReal.Find(RealName, Obj) or (Obj = nil) then Exit;
  F := TSdScratchFile(Obj);
  if (F.SavedKey <> SavedKey) or not Current(F) then Exit;
  { its form's copy, made with it }
  Form := nil;
  if FProject.ByReal.Find(ChangeFileExt(RealName, '.dfm'), Obj) and (Obj <> nil) and TSdScratchFile(Obj).Present and
    (TSdScratchFile(Obj).SavedKey = SavedKey) then
  begin
    Form := TSdScratchFile(Obj);
    if not Current(Form) then Exit;
  end;
  Use(F);
  if Form <> nil then Use(Form);
  Result := True;
end;

procedure TSdScratchBuild.AddFile(const RealName, Bytes: string);
begin
  Put(FileFor(RealName), Bytes, '');
end;

procedure TSdScratchBuild.LinkUnit(var Src: string; const Dir, UnitName, Text: string);
var
  Path: string;
  Lost: Boolean;
begin
  Path := AddUnit(Dir + UnitName + '.pas', Text, '');
  if not FUtf8Compiler then Path := IdeToSystem(Path, Lost);
  DprAddUnit(Src, UnitName, Path, '', True);
end;

procedure TSdScratchBuild.LinkExceptionReports(Project: TSdProject; var Src: string);
const
  { the units in their order, each with its resource of D6Studio.exe (D6StudioRes.rc) }
  Units: array[0..1] of array[0..1] of string = (('SdDiag', 'D6SDIAG'), ('D6StudioExceptions', 'D6SEXCEPTIONS'));
  Heading = 'unit D6StudioExceptions;';
var
  I: Integer;
  Text: string;
  Used: TStringList;
begin
  Used := TStringList.Create;
  try
    DprGetUnits(Src, Used, nil, nil);
    for I := Low(Units) to High(Units) do
    begin
      Text := RcDataText(Units[I][1]);
      if (Units[I][0] = 'D6StudioExceptions') and ((Used.IndexOf('Forms') >= 0) or (Used.IndexOf('Vcl.Forms') >= 0)) then
        Text := StringReplace(Text, Heading, Heading + ' {$DEFINE D6S_VCL}', []);
      LinkUnit(Src, Project.Dir, Units[I][0], Text);
    end;
  finally
    Used.Free;
  end;
end;

procedure TSdScratchBuild.DropUnused;
var
  I, J: Integer;
  P: TSdScratchProject;
  F: TSdScratchFile;
  Keep: TTextMap;
begin
  if FProject = nil then Exit;
  Keep := TTextMap.Create(256);
  try
    for I := 0 to FProjects.Count - 1 do
    begin
      P := TSdScratchProject(FProjects[I]);
      for J := 0 to P.Files.Count - 1 do
      begin
        F := TSdScratchFile(P.Files[J]);
        if P <> FProject then
        begin
          { another project's unit compiled into this compile's unit folder: the compile makes its own there }
          if F.Compiled and (FUnitDir <> '') and SameText(F.UnitDir, FUnitDir) then DropOwnDcu(F);
        end
        else if F.Used then
        begin
          Keep.Add(F.ScratchName);
          if not IsUnitFile(F.ScratchName) then Continue;
          Keep.Add(DcuOf(F, ''));
          { its .dcu stays only when it is the one the compile from this copy left, in this unit folder,
            under these options - another compile (of another project, of Delphi 6) may have made it again }
          if not (F.Compiled and SameText(F.UnitDir, FUnitDir) and (F.Options = FOptions) and
            (FileStampKey(DcuOf(F, FUnitDir)) = F.DcuStamp)) then
          begin
            DropOwnDcu(F);
            DropDcu(F, FUnitDir);
          end;
        end
        else if F.Present then
        begin
          DropOwnDcu(F);
          F.Present := False;
        end;
      end;
    end;
    { the rest of the folder: the copies this compile does not give and their units, what a write that
      failed left }
    SweepFolder(FProject.Dir, Keep);
  finally
    Keep.Free;
  end;
end;

function TSdScratchBuild.Prepare(Project: TSdProject; const ProjectSource: string): string;
var
  Src, Dirs, D: string;
  I: Integer;
  Lost: Boolean;
  Obj: TObject;
  F: TSdScratchFile;
  Names, Paths: TStringList;
begin
  Src := ProjectSource;
  { the copies' names as the compiler opens files: dcc32 in the system code page (also in a
    source that goes to it in UTF-8), the UTF-8 compiler in UTF-8; every unit renamed in one pass }
  Names := TStringList.Create;
  Paths := TStringList.Create;
  try
    for I := 0 to Project.UnitCount - 1 do
      if FProject.ByReal.Find(Project.Units[I].FileName, Obj) and (Obj <> nil) and TSdScratchFile(Obj).Used then
      begin
        D := TSdScratchFile(Obj).ScratchName;
        if not FUtf8Compiler then D := IdeToSystem(D, Lost);
        Names.Add(Project.Units[I].Name);
        Paths.Add(D);
      end;
    DprRenameUnits(Src, Names, Names, Paths);
  finally
    Paths.Free;
    Names.Free;
  end;
  { include files and resources of the scratch units are found in their real folders }
  Dirs := FolderArg(Project.Dir);
  for I := 0 to FUsed.Count - 1 do
  begin
    D := FolderArg(ExtractFilePath(TSdScratchFile(FUsed[I]).RealName));
    if not PathHasDir(Dirs, D) then Dirs := Dirs + ';' + D;
  end;
  F := FileFor(Project.FileName);
  Put(F, Src, '');
  Put(FileBeside(F, '.cfg'), Project.CfgText(True, Dirs, FUtf8Compiler), '');
  Result := F.ScratchName;
  DropUnused;
end;

function TSdScratchBuild.RealNames(const S: string): string;
const
  NameEnds = [' ', #9, '(', ')', '''', '"', ',', ';', ':', '<', '>'];
var
  U, R, Real: string;
  P, E, I, Best: Integer;
  Obj: TObject;
begin
  Result := S;
  if FProject = nil then Exit;
  { a file name: its copy's }
  if FProject.ByScratch.Find(S, Obj) and (Obj <> nil) then
  begin
    Result := TSdScratchFile(Obj).RealName;
    Exit;
  end;
  { a message: every copy's name in it, the longest at each place - they all start with the folder: a text
    without it has none (two calls per compiler message) }
  R := UpperCase(ExcludeTrailingPathDelimiter(FProject.Dir));
  U := UpperCase(S);
  if Pos(R, U) = 0 then Exit;
  Result := '';
  P := 1;
  repeat
    E := PosEx(R, U, P);
    if E = 0 then Break;
    Best := 0;
    for I := E + Length(R) to Length(S) do
      if ((I = Length(S)) or (S[I + 1] in NameEnds)) and FProject.ByScratch.Find(Copy(S, E, I - E + 1), Obj) and
        (Obj <> nil) then
      begin
        Best := I;
        Real := TSdScratchFile(Obj).RealName;
      end;
    if Best = 0 then
    begin
      Result := Result + Copy(S, P, E + Length(R) - P);
      P := E + Length(R);
    end
    else
    begin
      Result := Result + Copy(S, P, E - P) + Real;
      P := Best + 1;
    end;
  until False;
  Result := Result + Copy(S, P, MaxInt);
end;

procedure TSdScratchBuild.Finish(const UnitDir: string);
var
  I: Integer;
  F: TSdScratchFile;
begin
  for I := 0 to FUsed.Count - 1 do
  begin
    F := TSdScratchFile(FUsed[I]);
    if not IsUnitFile(F.ScratchName) then Continue;
    if F.SavedKey = '' then
      DropDcu(F, UnitDir)
    else
    begin
      { the unit is the copy's now: what tells it later (DropUnused) }
      F.Compiled := True;
      F.UnitDir := UnitDir;
      F.DcuStamp := FileStampKey(DcuOf(F, UnitDir));
      F.Options := FOptions;
    end;
  end;
  FUsed.Clear;
  WriteUnitList;
  { between the compiles under another name (one left from before goes first); a folder that cannot be
    renamed goes, with what was made of it }
  if (FProject <> nil) and DirectoryExists(ExcludeTrailingPathDelimiter(FProject.Dir)) then
  begin
    RemoveTree(FProject.IdleDir);
    if not RenameFileU(ExcludeTrailingPathDelimiter(FProject.Dir), ExcludeTrailingPathDelimiter(FProject.IdleDir)) then
      Clean(FProject);
  end;
  FProject := nil;
  FUtf8Compiler := False;
end;

procedure TSdScratchBuild.Forget(const ProjectFile: string);
var
  P: TSdScratchProject;
begin
  P := ProjectFor(ProjectFile, False);
  if P = nil then Exit;
  Clean(P);
  if FProject = P then FProject := nil;
  FProjects.Remove(P);
  WriteUnitList;
end;

procedure TSdScratchBuild.ForgetAll;
begin
  FUsed.Clear;
  FProject := nil;
  while FProjects.Count > 0 do
  begin
    Clean(TSdScratchProject(FProjects[0]));
    FProjects.Delete(0);
  end;
  if FRoot <> '' then RemoveTree(FRoot);
  FRoot := '';
end;

{ ---------------------------------------------------------------- TSdCompileCache }

{ the stamps of the files Files as a text }
function StampsOf(Files: TStrings): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Files.Count - 1 do Result := Result + FileStampKey(Files[I]) + #13#10;
end;

constructor TSdCompiledUnit.Create;
begin
  inherited Create;
  FirstNames := TStringList.Create;
  Warnings := TStringList.Create;
  UsesNames := TStringList.Create;
  Includes := TStringList.Create;
end;

destructor TSdCompiledUnit.Destroy;
begin
  Includes.Free;
  UsesNames.Free;
  Warnings.Free;
  FirstNames.Free;
  inherited Destroy;
end;

procedure TSdCompiledUnit.Reset(const ATextKey: string);
begin
  TextKey := ATextKey;
  ModeKey := '';
  FirstNames.Clear;
  CopyKey := '';
  Warnings.Clear;
  HighLiteral := False;
  UsesKnown := False;
  UsesNames.Clear;
  Includes.Clear;
  IncludeStamps := '';
end;

function TSdCompiledUnit.ModeHolds(const AModeKey: string): Boolean;
begin
  Result := (ModeKey <> '') and (ModeKey = AModeKey) and (StampsOf(Includes) = IncludeStamps);
end;

procedure TSdCompiledUnit.SetIncludes(Files: TStrings);
begin
  Includes.Assign(Files);
  IncludeStamps := StampsOf(Includes);
end;

constructor TSdCompileCache.Create;
begin
  inherited Create;
  FMap := TTextMap.Create(256);
  FItems := TObjectList.Create(True);
end;

destructor TSdCompileCache.Destroy;
begin
  FItems.Free;
  FMap.Free;
  inherited Destroy;
end;

function TSdCompileCache.Entry(const FileName, TextKey: string): TSdCompiledUnit;
var
  Obj: TObject;
begin
  if FMap.Find(FileName, Obj) then
  begin
    Result := TSdCompiledUnit(Obj);
    if Result.TextKey <> TextKey then Result.Reset(TextKey);     // the file changed: nothing known of it
    Exit;
  end;
  Result := TSdCompiledUnit.Create;
  Result.Reset(TextKey);
  FItems.Add(Result);
  FMap.Add(FileName, Result);
end;

procedure TSdCompileCache.Clear;
begin
  FMap.Clear;
  FItems.Clear;
end;

function SourceTextKey(const FileName: string): string;
var
  E: TSdEncoding;
begin
  Result := FileStampKey(FileName);
  if (Result <> '') and RememberedEncoding(FileName, E) then Result := Result + '|' + EncodingToSetting(E);
end;

{ ---------------------------------------------------------------- TSdIncludeCheck }

{ the text may include a file - $I or $INCLUDE followed by a name, as TPasLexer reads the directive (not
  $I+ / $I-, $IF, $IFDEF ...); a cheap test that misses none: '$' anywhere, comments and strings too }
function MayInclude(const Text: string): Boolean;
var
  P, I, N: Integer;
begin
  Result := True;
  N := Length(Text);
  P := Pos('$', Text);
  while P > 0 do
  begin
    I := P + 1;
    if (I <= N) and (Text[I] in ['I', 'i']) then
    begin
      Inc(I);
      if (I <= N) and (Text[I] in ['A'..'Z', 'a'..'z']) then
      begin
        { a longer directive name: INCLUDE alone }
        if SameText(Copy(Text, I, 6), 'NCLUDE') and ((I + 6 > N) or not (Text[I + 6] in ['A'..'Z', 'a'..'z'])) then Exit;
      end
      else
      begin
        while (I <= N) and (Text[I] <= ' ') do Inc(I);
        if (I <= N) and not (Text[I] in ['+', '-']) then Exit;
      end;
    end;
    P := PosEx('$', Text, P + 1);
  end;
  Result := False;
end;

constructor TSdIncludeCheck.Create(Project: TSdProject; Utf8: Boolean; Warnings: TStrings);
var
  I: Integer;
begin
  inherited Create;
  FUtf8 := Utf8;
  FWarnings := Warnings;
  FDefines := TStringList.Create;
  FDefines.Text := Project.Conditionals;
  FDirs := TStringList.Create;
  AddPathList(FDirs, Project.UnitSearchPath + ';' + Project.Dir, Project.Dir);
  for I := 0 to FDirs.Count - 1 do FDirs[I] := IncludeTrailingPathDelimiter(FDirs[I]);
  FFiles := TStringList.Create;
  FTexts := TStringList.Create;
end;

destructor TSdIncludeCheck.Destroy;
begin
  FTexts.Free;
  FFiles.Free;
  FDirs.Free;
  FDefines.Free;
  inherited Destroy;
end;

function TSdIncludeCheck.Key: string;
begin
  Result := FDefines.Text + '|' + FDirs.Text;
end;

function TSdIncludeCheck.FindInclude(const IncName: string): string;
var
  N: string;
  I: Integer;
begin
  N := IncName;
  if ExtractFileExt(N) = '' then N := N + '.pas';
  if IsAbsolutePath(N) then
  begin
    if FileExistsU(N) then Result := N else Result := '';
    Exit;
  end;
  Result := FUnitDir + N;
  if (FUnitDir <> '') and FileExistsU(Result) then Exit;
  for I := 0 to FDirs.Count - 1 do
  begin
    Result := FDirs[I] + N;
    if FileExistsU(Result) then Exit;
  end;
  Result := '';
end;

{ the editor text of the include file F (a full name), checked when it is read the first time in the compile }
function TSdIncludeCheck.FileText(const F: string): string;
var
  Bytes, Target, Text: string;
  I, K, Line: Integer;
  E: TSdEncoding;
  Wrong: Boolean;
begin
  I := FFiles.IndexOf(F);
  if I < 0 then
  begin
    Text := ReadSourceBytes(F, E, Bytes);
    Wrong := SourceNeedsCopy(Text, E, FUtf8);
    if Wrong then
    begin
      { at its first character beyond ASCII; on the first line when it has none (its byte order
        mark is what the compiler misreads) }
      K := 1;
      while (K <= Length(Text)) and (Text[K] < #128) do Inc(K);
      Line := 1;
      if K <= Length(Text) then
        for I := 1 to K - 1 do
          if Text[I] = #10 then Inc(Line);
      if FUtf8 then Target := 'UTF-8' else Target := EncodingShortName(SystemEncoding);
      FWarnings.Add(Format('%s(%d) Warning: Include file in %s, the compiler gets the sources in %s and ' +
        'misreads it - convert it to %3:s (File | Convert to Encoding)', [F, Line, EncodingShortName(E), Target]));
    end
    else if FFindHighLiterals and not FHighLiterals then
      FHighLiterals := HasHighLiteral(Text);
    FFiles.Add(F);
    I := FTexts.Add(Text);
  end;
  Result := FTexts[I];
end;

{ TPasLexer's OnInclude: the include file's editor text, checked when it is read the first time }
function TSdIncludeCheck.Include(const IncName: string; var Text: string): Boolean;
var
  F: string;
begin
  F := FindInclude(EditorToAnsi(IncName, FEncoding));
  Result := F <> '';
  if not Result then
  begin
    FMissing := True;
    Exit;
  end;
  F := ExpandPathU(F);
  Text := FileText(F);
  if (FFound <> nil) and (FFound.IndexOf(F) < 0) then FFound.Add(F);
end;

function TSdIncludeCheck.Check(const FileName, Text: string; const E: TSdEncoding; Found: TStrings): Boolean;
var
  Lex: TPasLexer;
begin
  Result := True;
  { no directive of the text can include a file }
  if not MayInclude(Text) then Exit;
  FUnitDir := ExtractFilePath(FileName);
  FEncoding := E;
  FFound := Found;
  FMissing := False;
  Lex := TPasLexer.Create(Text);
  try
    Lex.AddDefines(FDefines);
    Lex.OnInclude := Include;
    Lex.AutoAsm := True;
    try
      repeat
        Lex.Next;
      until Lex.Tok.Kind = tkEOF;
    except
      { a text the lexer cannot read to its end: the includes found so far are checked }
      FMissing := True;
    end;
  finally
    Lex.Free;
    FFound := nil;
  end;
  Result := not FMissing;
end;

procedure TSdIncludeCheck.CheckFiles(Files: TStrings);
var
  I: Integer;
begin
  for I := 0 to Files.Count - 1 do
    try
      FileText(Files[I]);
    except
      { gone since: the cache's stamps see it at the next compile }
    end;
end;

initialization
  { the debugger, the test runs and the crash log find Run's debug information where MoveDebugInfo keeps it }
  TD32SideFile := DebugInfoFile;
  MapSideFile := DebugMapFile;
end.
