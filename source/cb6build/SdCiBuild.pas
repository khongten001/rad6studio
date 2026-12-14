{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdCiBuild;

{ cb6build.exe: Delphi 6 and C++Builder 6 projects and project groups built from the command line exactly as
  RAD Studio builds them. A Delphi 6 project gets the same compile as the IDE (SdBuildRun): sources in UTF-8 or
  UTF-16 given to the compiler in its code page or to the UTF-8 compiler, the manifest, the build configurations,
  the resource scripts, the program's header and the symbol table of the exception reports -, its DUnit tests run
  and covered (SdCiTests), the results for a build server (SdCiReport). A C++Builder 6 project (.bpr, .bpk) is built
  as the IDE builds it: bpr2mak writes its .mak, brcc32 compiles its resource scripts and make runs bcc32 and
  ilink32 over it (SdCppBuild).

  It reads RAD Studio's settings and the installed Delphi 6's library as RAD Studio does, and writes none of them. A
  build leaves the project's files as it found them: the .dof (a configuration switched to, the record of the units'
  configuration), the .cfg and the .res are written back as they were once the project is done. The version's build
  number is never raised. }

interface

{ the command line run; the exit code: 0 everything built and every test passed, 1 a build failed, 2 a test failed
  or could not run, 3 the command line or a file is wrong }
function RunCommandLine: Integer;

implementation

uses
  Windows, SysUtils, Classes, SdEncoding, SdFileNames, SdSettings, SdDelphiDir, SdEnvOptions, SdDebuggerOptions,
  SdHash, SdProject, SdProjectGroup, SdBuildConfigs, SdBuildRun, SdSysInfo, SdTests, SdCiReport, SdCiTests,
  SdCppBuild, SdDroidBuild;

const
  ExitOk = 0;
  ExitBuildFailed = 1;
  ExitTestsFailed = 2;
  ExitUsage = 3;

type
  TCiOptions = record
    Target: string;               // the project or project group (full name)
    Make: Boolean;                // only what changed (dcc32's make); else everything (-B)
    Config: string;               // the build configuration ('' each project's active one)
    AllConfigs: Boolean;          // every configuration of each project
    Platform: string;             // the target platform, Win32, Win64 or Android ('' each project's own)
    Tests: Boolean;               // the DUnit tests of the test projects run after their build
    Coverage: Boolean;            // ... with the coverage of the project's other units
    JUnit, Cobertura: string;     // the reports' files ('' none)
    Format: TCiFormat;
    Quiet: Boolean;               // errors only (and the summary)
    TimeoutSec: Integer;          // a test host's run at most
  end;

  { a compile's host for the console: every source is its file, the notes go to the output }
  TCiBuildHost = class(TSdBuildHost)
  public
    Format: TCiFormat;
    Quiet: Boolean;
    Dir: string;                  // the folder of the project compiled, with its backslash
    procedure Note(const Line: string); override;
  end;

  { the files a build writes into the project's folder, kept to be written back }
  TKeptFile = class
  public
    FileName, Bytes: string;
  end;

var
  Opt: TCiOptions;
  CiHost: TCiBuildHost;            // the compiles' host (RunCommandLine's)

{ a note line of the compile of a project in the folder Dir ("[Warning] App.res: ..."), in the output's format: on the
  file of that folder it begins with }
procedure WriteNote(const Line, Dir: string; Format: TCiFormat; Quiet: Boolean);
var
  Kind: TMsgKind;
  Body, FileName: string;
  I: Integer;
begin
  Kind := mkInfo;
  if Copy(Line, 1, 6) = '[Hint]' then Kind := mkHint
  else if Copy(Line, 1, 9) = '[Warning]' then Kind := mkWarning
  else if (Copy(Line, 1, 7) = '[Error]') or (Copy(Line, 1, 13) = '[Fatal Error]') then Kind := mkError;
  if Quiet and (Kind < mkError) then Exit;
  { a line that is no hint, warning or error (the configuration's, a manifest added) stays a line of the log }
  if (Format = cfText) or (Kind = mkInfo) then
  begin
    CiWrite(Line);
    Exit;
  end;
  Body := CiMessageBody(Line);
  FileName := '';
  I := Pos(': ', Body);
  if (I > 1) and (Dir <> '') and FileExistsU(Dir + Copy(Body, 1, I - 1)) then
  begin
    FileName := Dir + Copy(Body, 1, I - 1);
    Delete(Body, 1, I + 1);
  end;
  CiWrite(CiMessage(Format, Kind, FileName, 0, 0, Body));
end;

procedure TCiBuildHost.Note(const Line: string);
begin
  WriteNote(Line, Dir, Format, Quiet);
end;

procedure Usage;
begin
  CiWrite('RAD Studio command-line build ' + ProgramVersion);
  CiWrite('');
  CiWrite('cb6build <project.dpr | package.dpk | project.bpr | package.bpk | group.bpg> [options]');
  CiWrite('');
  CiWrite('  a .dpr, .dpk or .bpg of them is built as the IDE builds it; a .bpr or .bpk through bpr2mak and make');
  CiWrite('');
  CiWrite('  -make              compile only what changed (default: build everything)');
  CiWrite('  -config <name>     build the configuration <name> of each project (default: its active one)');
  CiWrite('  -all-configs       build every configuration of each project');
  CiWrite('  -platform <p>      build for Win32, Win64 or Android (default: each project''s target platform)');
  CiWrite('  -tests             run the DUnit tests of the test projects after their build');
  CiWrite('  -coverage          ... and measure the coverage of their projects'' other units');
  CiWrite('  -junit <file>      write the test results as JUnit XML (runs the tests)');
  CiWrite('  -cobertura <file>  write the coverage as Cobertura XML (runs the tests with coverage)');
  CiWrite('  -config, -all-configs, -tests, -coverage, -junit and -cobertura are for Delphi 6 projects (a');
  CiWrite('  C++Builder 6 project has no build configurations and no DUnit tests)');
  CiWrite('  -format <f>        messages as text (Delphi''s, the default), msbuild or github');
  CiWrite('  -timeout <s>       stop a test run after <s> seconds (default 600; 0: no limit)');
  CiWrite('  -quiet             errors only');
  CiWrite('');
  CiWrite('Exit code: 0 all built and every test passed, 1 a build failed, 2 a test failed, 3 a wrong command line.');
end;

{ the options of the command line; False when there is nothing to build - Code: 0 after -help, else ExitUsage (why on
  the error output) }
function ParseOptions(out Code: Integer): Boolean;
var
  I: Integer;
  A, Name: string;
  F: TCiFormat;
  Found: Boolean;
  Plat: TSdPlatform;

  function Value(out S: string): Boolean;
  begin
    Result := I < ParamCount;
    if Result then
    begin
      Inc(I);
      S := ParamStr(I);
    end
    else
      CiWrite('cb6build: ' + A + ' needs a value', True);
  end;

begin
  Result := False;
  Code := ExitUsage;
  Opt.Target := '';
  Opt.Make := False;
  Opt.Config := '';
  Opt.AllConfigs := False;
  Opt.Platform := '';
  Opt.Tests := False;
  Opt.Coverage := False;
  Opt.JUnit := '';
  Opt.Cobertura := '';
  Opt.Format := cfText;
  Opt.Quiet := False;
  Opt.TimeoutSec := 600;
  I := 1;
  while I <= ParamCount do
  begin
    A := ParamStr(I);
    if (A <> '') and (A[1] in ['-', '/']) then
    begin
      Name := LowerCase(A);
      while (Name <> '') and (Name[1] in ['-', '/']) do Delete(Name, 1, 1);
      if (Name = 'make') then Opt.Make := True
      else if Name = 'config' then begin if not Value(Opt.Config) then Exit end
      else if (Name = 'all-configs') or (Name = 'allconfigs') then Opt.AllConfigs := True
      else if Name = 'platform' then
      begin
        if not Value(Opt.Platform) then Exit;
        if PlatformByName(Opt.Platform, Plat) then Opt.Platform := PlatformNames[Plat]
        else
        begin
          CiWrite('cb6build: unknown platform ' + Opt.Platform + ' (Win32, Win64 or Android)', True);
          Exit;
        end;
      end
      else if Name = 'tests' then Opt.Tests := True
      else if Name = 'coverage' then
      begin
        Opt.Tests := True;
        Opt.Coverage := True;
      end
      else if Name = 'junit' then
      begin
        if not Value(Opt.JUnit) then Exit;
        Opt.Tests := True;
      end
      else if Name = 'cobertura' then
      begin
        if not Value(Opt.Cobertura) then Exit;
        Opt.Tests := True;
        Opt.Coverage := True;
      end
      else if Name = 'format' then
      begin
        if not Value(Name) then Exit;
        Found := False;
        for F := Low(TCiFormat) to High(TCiFormat) do
          if SameText(Name, CiFormatNames[F]) then
          begin
            Opt.Format := F;
            Found := True;
          end;
        if not Found then
        begin
          CiWrite('cb6build: unknown format ' + Name + ' (text, msbuild or github)', True);
          Exit;
        end;
      end
      else if Name = 'timeout' then
      begin
        if not Value(Name) then Exit;
        Opt.TimeoutSec := StrToIntDef(Name, -1);
        if Opt.TimeoutSec < 0 then
        begin
          CiWrite('cb6build: -timeout needs a number of seconds', True);
          Exit;
        end;
      end
      else if Name = 'quiet' then Opt.Quiet := True
      else if (Name = '?') or (Name = 'h') or (Name = 'help') then
      begin
        Usage;
        Code := ExitOk;
        Exit;
      end
      else
      begin
        CiWrite('cb6build: unknown option ' + A + ' (cb6build -help lists them)', True);
        Exit;
      end;
    end
    else if Opt.Target = '' then
      Opt.Target := ExpandFileName(A)
    else
    begin
      CiWrite('cb6build: one project or project group at a time (' + A + ')', True);
      Exit;
    end;
    Inc(I);
  end;
  if Opt.Target = '' then
  begin
    Usage;
    Exit;
  end;
  if (Opt.Config <> '') and Opt.AllConfigs then
  begin
    CiWrite('cb6build: -config and -all-configs exclude each other', True);
    Exit;
  end;
  if not FileExistsU(Opt.Target) then
  begin
    CiWrite('cb6build: no such file: ' + Opt.Target, True);
    Exit;
  end;
  Result := True;
end;

{ ---------------------------------------------------------------- one compile }

{ compiles P as RAD Studio does - HostExe: a test host's program ('' the program itself) -, its messages on the
  output; True when it succeeded }
function CompileProject(Builder: TSdBuilder; P: TSdProject; const HostExe: string): Boolean;
var
  Job: TSdBuildJob;
  Err, Status, What: string;
  I: Integer;
  M: TCompilerMessage;
  C: TSdCompiler;
begin
  Result := False;
  C := Builder.Compiler;
  What := ExtractFileName(P.FileName) + CompileSuffix(P);
  if HostExe <> '' then What := What + ' - test host';
  CiHost.Dir := P.Dir;
  Job := TSdBuildJob.Create(Builder, P);
  try
    Job.Build := not Opt.Make;
    Job.Quiet := True;
    if HostExe <> '' then
    begin
      { as the Test Explorer builds it: with Run's debug information, which says where a check failed and which
        lines the coverage counts }
      Job.ForDebug := True;
      Job.ForRun := True;
      Job.HostExe := HostExe;
      Job.HostDir := ExtractFilePath(HostExe);
      ForceDirectories(Job.HostDir);
    end;
    if not Job.Start(Err, Status) then
    begin
      CiWrite(CiMessage(Opt.Format, mkFatal, P.FileName, 0, 0, Err));
      CiWrite(What + ': compile failed - ' + Status);
      Exit;
    end;
    try
      try
        Job.PrepareFiles;
        { the version resource as the options have it - the build number is never raised }
        if HostExe = '' then
          try
            UpdateVersionInfo(P, False);
          except
            on E: Exception do
              Job.Notes.Add(Format('[Warning] %s: the version information is not in the .res (%s)',
                [ExtractFileName(P.FileName), E.Message]));
          end;
        for I := 0 to Job.Notes.Count - 1 do WriteNote(Job.Notes[I], P.Dir, Opt.Format, Opt.Quiet);
        Result := Job.Compile;
      except
        on E: Exception do
        begin
          CiWrite(CiMessage(Opt.Format, mkFatal, P.FileName, 0, 0, E.Message));
          Result := False;
        end;
      end;
    finally
      Job.Finish(Result);
    end;
    for I := 0 to C.MessageCount - 1 do
    begin
      M := C.Messages[I];
      if not M.Listed then Continue;
      if Opt.Quiet and (M.Kind < mkError) then Continue;
      { a line of a build event's that is no message stays a line of the log, as a note's }
      if M.Kind = mkInfo then CiWrite(M.Text)
      else CiWrite(CiCompilerMessage(Opt.Format, M));
    end;
    if Result then
    begin
      if C.Summary <> '' then CiWrite(Format('%s: built - %s (%d hints, %d warnings)', [What, C.Summary, C.Hints,
        C.Warnings]))
      else CiWrite(What + ': built');
    end
    else if C.Errors = 1 then CiWrite(What + ': compile failed - 1 error')
    else CiWrite(Format('%s: compile failed - %d errors', [What, C.Errors]));
  finally
    Job.Free;
  end;
end;

{ ---------------------------------------------------------------- the project's files }

procedure KeepFile(Kept: TList; const FileName: string);
var
  K: TKeptFile;
begin
  if not FileExistsU(FileName) then Exit;
  K := TKeptFile.Create;
  K.FileName := FileName;
  K.Bytes := ReadFileU(FileName);
  Kept.Add(K);
end;

{ the files kept written back where a build changed them }
procedure RestoreFiles(Kept: TList);
var
  I: Integer;
  K: TKeptFile;
begin
  for I := 0 to Kept.Count - 1 do
  begin
    K := TKeptFile(Kept[I]);
    try
      if not FileExistsU(K.FileName) or (ReadFileU(K.FileName) <> K.Bytes) then WriteFileU(K.FileName, K.Bytes);
    except
      on E: Exception do
        CiWrite(CiMessage(Opt.Format, mkWarning, K.FileName, 0, 0, 'could not be written back: ' + E.Message));
    end;
    K.Free;
  end;
  Kept.Clear;
end;

{ ---------------------------------------------------------------- a project }

{ the test host's results on the output: the failed tests and a summary }
procedure WriteTestResults(Run: TCiTestRun);
var
  L: TList;
  I, Total, Failed, Errors, Skipped: Integer;
  T: TSdTestNode;
  F, S: string;
  Ln: Integer;
begin
  if Run.Problem <> '' then
    CiWrite(CiMessage(Opt.Format, mkError, Run.ProjectFile, 0, 0, Run.Problem));
  L := TList.Create;
  try
    if Run.Project <> nil then Run.Project.Tests(L);
    for I := 0 to L.Count - 1 do
    begin
      T := TSdTestNode(L[I]);
      if not (T.State in [tsFailed, tsError]) then Continue;
      TestFailurePlace(T, F, Ln);
      if T.State = tsFailed then S := 'Test failed: ' else S := 'Test error: ';
      CiWrite(CiMessage(Opt.Format, mkError, F, Ln, 0, S + TestFailureText(T)));
    end;
  finally
    L.Free;
  end;
  Run.Counts(Total, Failed, Errors, Skipped);
  CiWrite(Format('%s: %s, %d passed, %d failed, %s, %d not run (%.2f s)', [ExtractFileName(Run.ProjectFile),
    CountText(Total, 'test'), Total - Failed - Errors - Skipped, Failed, CountText(Errors, 'error'), Skipped,
    Run.Seconds]));
end;

{ builds the project ProjectFile - its configurations as the options ask -, then its tests; Runs gets its test run }
function DoProject(Builder: TSdBuilder; const ProjectFile: string; Runs: TList): Integer;
var
  P: TSdProject;
  Kept: TList;
  Configs: TStringList;
  Active, Name, Host: string;
  I, Total, Failed, Errors, Skipped: Integer;
  Run: TCiTestRun;
  Plat: TSdPlatform;
begin
  Result := ExitOk;
  P := TSdProject.Create;
  Kept := TList.Create;
  Configs := TStringList.Create;
  try
    try
      P.Load(ProjectFile);
    except
      on E: Exception do
      begin
        CiWrite(CiMessage(Opt.Format, mkFatal, ProjectFile, 0, 0, 'cannot be read: ' + E.Message));
        Result := ExitBuildFailed;
        Exit;
      end;
    end;
    KeepFile(Kept, ChangeFileExt(P.FileName, '.dof'));
    KeepFile(Kept, ChangeFileExt(P.FileName, '.cfg'));
    KeepFile(Kept, ChangeFileExt(P.FileName, '.res'));
    try
      { -platform: the project built for it, its .dof written back afterwards as every other change }
      if PlatformByName(Opt.Platform, Plat) then P.SetPlatform(Plat);
      Active := ActiveBuildConfig(P);
      if Opt.AllConfigs then BuildConfigNames(P, Configs)
      else if Opt.Config <> '' then
      begin
        Name := FindBuildConfig(P, Opt.Config);
        if Name = '' then
        begin
          CiWrite(CiMessage(Opt.Format, mkFatal, P.FileName, 0, 0, Format('the project has no build configuration %s',
            [Opt.Config])));
          Result := ExitBuildFailed;
          Exit;
        end;
        Configs.Add(Name);
      end
      else
        Configs.Add(Active);
      for I := 0 to Configs.Count - 1 do
        try
          if not SameText(Configs[I], ActiveBuildConfig(P)) then ActivateBuildConfig(P, Configs[I]);
          if not CompileProject(Builder, P, '') then Result := ExitBuildFailed;
        except
          { the options of a configuration cannot be written (a read-only .dof) }
          on E: Exception do
          begin
            CiWrite(CiMessage(Opt.Format, mkFatal, P.FileName, 0, 0, E.Message));
            Result := ExitBuildFailed;
          end;
        end;
      if (Result = ExitOk) and Opt.Tests and IsTestProject(P, Builder.FirstNameOf) then
      begin
        { the tests under the configuration asked for, else the active one }
        if Opt.Config = '' then Name := Active else Name := Configs[0];
        Run := TCiTestRun.Create(P.FileName);
        Runs.Add(Run);
        Host := TestHostExe(P);
        try
          if not SameText(Name, ActiveBuildConfig(P)) then ActivateBuildConfig(P, Name);
        except
          on E: Exception do Run.Problem := E.Message;
        end;
        if (Run.Problem = '') and not CompileProject(Builder, P, Host) then
        begin
          if MissingDUnit(Builder.Compiler) then Run.Problem := DUnitMissingText(P)
          else Run.Problem := 'The test host could not be built';
        end;
        if Run.Problem = '' then
        begin
          if Opt.Coverage then CiWrite(ExtractFileName(P.FileName) + ': running the tests with coverage...')
          else CiWrite(ExtractFileName(P.FileName) + ': running the tests...');
          RunTestHost(P, Host, Opt.Coverage, Opt.TimeoutSec, Run);
        end;
        WriteTestResults(Run);
        Run.Counts(Total, Failed, Errors, Skipped);
        if (Run.Problem <> '') or (Failed + Errors > 0) then Result := ExitTestsFailed;
      end;
    finally
      RestoreFiles(Kept);
    end;
  finally
    Configs.Free;
    Kept.Free;
    P.Free;
  end;
end;

{ a C++Builder 6 project whose target platform is Android: its package .apk, built by the C++ front end - a VCL
  project (USEFORM names its form unit) or one with a .dfm form - signed with RAD Studio's debug key }
function BuildCppAndroidProject(P: TSdProject; out ErrText: string): Boolean;
var
  MainCpp, Dfm, Rtl, Key, Pkg, Src: string;
begin
  Result := False;
  ErrText := '';
  MainCpp := ChangeFileExt(ExpandFileName(P.FileName), '.cpp');
  Dfm := ChangeFileExt(ExpandFileName(P.FileName), '.dfm');
  Rtl := AndroidRtlDir;
  Key := AndroidDebugKeyFile;
  Pkg := AndroidPackage(P);
  if not FileExists(MainCpp) then
  begin
    ErrText := 'no project source: ' + MainCpp;
    Exit;
  end;
  if Rtl = '' then
  begin
    ErrText := 'the Android runtime''s sources were not found - install RAD Studio, or set D6S_ANDROID_RTL';
    Exit;
  end;
  Src := ReadFileU(MainCpp);
  if Pos('USEFORM(', Src) > 0 then
    Result := BuildCppVclProject(MainCpp, P.ExeName, Rtl, Key, Pkg, ErrText)
  else if FileExists(Dfm) then
    Result := BuildCppFormFromDfm(Dfm, P.ExeName, Rtl, Key, Pkg, ErrText)
  else
    ErrText := 'a C++ Android project needs USEFORM("Unit1.cpp", Form1) naming its form unit, or a .dfm form';
end;

{ a C++Builder 6 project (.bpr): bpr2mak and make (SdCppBuild); the summary on the output }
function DoCppProject(const ProjectFile: string; Format: TCiFormat; Quiet: Boolean): Integer;
var
  P: TSdProject;
  Plat: TSdPlatform;
  BuildErr: string;
begin
  Result := ExitOk;
  P := TSdProject.Create;
  try
    try
      P.Load(ProjectFile);
    except
      on E: Exception do
      begin
        CiWrite(CiMessage(Format, mkFatal, ProjectFile, 0, 0, 'cannot be read: ' + E.Message));
        Result := ExitBuildFailed;
        Exit;
      end;
    end;
    if not P.IsCpp then
    begin
      CiWrite(CiMessage(Format, mkFatal, ProjectFile, 0, 0, 'not a C++Builder project (.bpr, .bpk)'));
      Result := ExitBuildFailed;
      Exit;
    end;
    { -platform: the project built for it - Android builds the package (.apk) with the C++ front end, Win32/Win64
      with bpr2mak and make }
    if PlatformByName(Opt.Platform, Plat) then P.SetPlatform(Plat);
    if not Quiet then CiWrite(ExtractFileName(P.FileName) + ': building...');
    if P.Platform = spAndroid then
    begin
      if BuildCppAndroidProject(P, BuildErr) then
        CiWrite(ExtractFileName(P.FileName) + ': built ' + ExtractFileName(P.ExeName))
      else
      begin
        CiWrite(CiMessage(Format, mkError, ProjectFile, 0, 0, BuildErr));
        CiWrite(ExtractFileName(P.FileName) + ': compile failed');
        Result := ExitBuildFailed;
      end;
    end
    else if BuildCppProject(P, not Opt.Make, Format, Quiet) then
      CiWrite(ExtractFileName(P.FileName) + ': built')
    else
    begin
      CiWrite(ExtractFileName(P.FileName) + ': compile failed');
      Result := ExitBuildFailed;
    end;
  finally
    P.Free;
  end;
end;

{ the first option a C++Builder 6 project has no use for - BCB 6 has no build configurations and its
  projects have no DUnit tests -, in a sentence; '' when the options fit }
function CppOptionProblem: string;
begin
  if Opt.Config <> '' then
    Result := '-config is for Delphi 6 projects: a C++Builder 6 project has no build configurations'
  else if Opt.AllConfigs then
    Result := '-all-configs is for Delphi 6 projects: a C++Builder 6 project has no build configurations'
  else if Opt.Coverage then
    Result := '-coverage is for Delphi 6 projects: a C++Builder 6 project has no DUnit tests'
  else if Opt.JUnit <> '' then
    Result := '-junit is for Delphi 6 projects: a C++Builder 6 project has no DUnit tests'
  else if Opt.Cobertura <> '' then
    Result := '-cobertura is for Delphi 6 projects: a C++Builder 6 project has no DUnit tests'
  else if Opt.Tests then
    Result := '-tests is for Delphi 6 projects: a C++Builder 6 project has no DUnit tests'
  else
    Result := '';
end;

function RunCommandLine: Integer;
var
  Files: TStringList;
  Group: TSdProjectGroup;
  Builder: TSdBuilder;
  Host: TCiBuildHost;
  Runs: TList;
  I, R: Integer;
begin
  if not ParseOptions(Result) then Exit;
  { RAD Studio's settings (beside this program, as RAD Studio's: the library and the variables are Delphi 6's) - read,
    never written }
  LoadSettings;
  EnvOptions.Load;
  { the variables Delphi 6's Environment Variables override, as in the IDE: the paths' $(...) and the build events'
    commands see them }
  EnvOptions.ApplyVariables;
  LoadDebuggerOptions(Settings);
  if not FileExistsU(DelphiBin + 'dcc32.exe') then
  begin
    CiWrite('cb6build: no Delphi 6 compiler in ' + DelphiBin + ' (is Delphi 6 installed?)', True);
    Result := ExitUsage;
    Exit;
  end;
  Files := TStringList.Create;
  Runs := TList.Create;
  Host := TCiBuildHost.Create;
  CiHost := Host;
  Builder := TSdBuilder.Create(Host);
  try
    Host.Format := Opt.Format;
    Host.Quiet := Opt.Quiet;
    if IsProjectGroupFile(Opt.Target) then
    begin
      Group := TSdProjectGroup.Create;
      try
        Group.Load(Opt.Target);
        Files.Assign(Group.Projects);
      finally
        Group.Free;
      end;
    end
    else if IsProjectFile(Opt.Target) then
      Files.Add(Opt.Target)
    else
    begin
      CiWrite('cb6build: not a project (.dpr, .dpk, .bpr, .bpk) or a project group (.bpg): ' + Opt.Target, True);
      Result := ExitUsage;
      Exit;
    end;
    { a C++Builder 6 project: bpr2mak and make; the options that only a Delphi 6 project can take are refused }
    for I := 0 to Files.Count - 1 do
      if IsCppProjectFile(Files[I]) then
      begin
        if CppOptionProblem <> '' then
        begin
          CiWrite('cb6build: ' + CppOptionProblem, True);
          Result := ExitUsage;
          Exit;
        end;
        if not (FileExistsU(DelphiBin + 'bpr2mak.exe') and FileExistsU(DelphiBin + 'make.exe')) then
        begin
          CiWrite('cb6build: no C++Builder 6 compiler in ' + DelphiBin + ' (is C++Builder 6 installed?)', True);
          Result := ExitUsage;
          Exit;
        end;
        Break;
      end;
    Result := ExitOk;
    for I := 0 to Files.Count - 1 do
    begin
      if IsCppProjectFile(Files[I]) then
        R := DoCppProject(Files[I], Host.Format, Host.Quiet)
      else
        R := DoProject(Builder, Files[I], Runs);
      if (R = ExitBuildFailed) or ((R = ExitTestsFailed) and (Result = ExitOk)) then Result := R;
    end;
    Builder.Scratch.ForgetAll;
    if Opt.JUnit <> '' then
      try
        WriteJUnit(Opt.JUnit, ExtractFileName(Opt.Target), Runs);
      except
        on E: Exception do CiWrite('cb6build: ' + Opt.JUnit + ' cannot be written: ' + E.Message, True);
      end;
    if Opt.Cobertura <> '' then
      try
        WriteCobertura(Opt.Cobertura, ExtractFilePath(Opt.Target), Runs);
      except
        on E: Exception do CiWrite('cb6build: ' + Opt.Cobertura + ' cannot be written: ' + E.Message, True);
      end;
  finally
    for I := 0 to Runs.Count - 1 do TObject(Runs[I]).Free;
    Runs.Free;
    Builder.Free;
    Host.Free;
    Files.Free;
  end;
end;

end.
