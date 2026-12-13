{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiCompile;

{ The harness's compile tool (compile_project): the project compiled by Delphi's command-line
  compiler, dcc32, with what the editor holds - unsaved changes included - and its messages
  returned with file and line.

  The project's own output is not touched: everything goes to a scratch folder
  (AiCompileCore.ScratchFolder) -
    src\<project file>  a copy of the project file whose "in" paths are absolute and name the
                        scratch copies (src\m<n>\) of the units with unsaved changes (text or
                        form) and of the units dcc32 cannot read as they are (a BOM, UTF-16);
    src\<project>.cfg   the project's .cfg (written by the IDE when the project is saved): the
                        project's folder and the copied units' own folders first on the unit,
                        include, resource and object paths, then the .cfg's own, then the IDE's
                        library path (Delphi 6 writes the .cfg without it); the output folders
                        replaced;
    dcp\                copies of the .dcp files of the run-time packages the .cfg builds with
                        (-LU), first on the paths: Delphi 6's IDE holds the packages it compiled
                        with open for writing, and dcc32, which opens a .dcp denying writes, then
                        reports "Required package ... not found" for the original. A copy is
                        refreshed when its package's time or size changes;
    out\, dcu\          what the compiler writes.
  It makes the project (-M) like the IDE: units whose .dcu is up to date are not compiled again.
  The .dcu of every unit copied, this time or the last time, is deleted first, so that one
  compiled from changes that were undone since is not used. dcc32 runs in the project's folder,
  so the relative paths of the .cfg stay right. dcc32 reads its files and arguments in the
  system code page: the paths it gets are the short (8.3) ones when they hold other characters
  (the IDE's strings are UTF-8 in D6 Studio), and the files written for it are in the system
  code page; the names it prints are mapped back. Files with unsaved changes that the project
  file does not name (include files, units found on the search path) are compiled from disk; the
  result says so.
  The compiler runs in the worker thread (the IDE stays responsive); the IDE's parts run in the
  main thread. The messages also go to the IDE's Messages view, in the group "AI Harness".
  A project file that is not open is compiled from disk the same way.
  RAD Studio keeps no .cfg: its dcc32 or dcc64 - the project's platform - gets the options of the project's active
  build configuration (RadCfgText), its files in UTF-8 with a byte order mark (it prints names in the system code
  page: the short paths stay), a scratch folder of each platform's own.
  An Android program open in D6 Studio is compiled by D6 Studio's Android compiler instead, as the IDE holds its files,
  into a scratch package (IKitStudioAndroid.CheckAndroid), in the main thread.

  build_project builds an open project with the IDE's own compiler into the project's own output
  (Project | Compile, Project | Build); when that fails, the compile above gives the messages with
  file and line, which the IDE's builder does not hand to an expert. }

interface

uses
  ToolsAPI, AiJson, AiCore;

procedure AddCompileTools(List: TAiToolList);

{ builds P with the IDE's compiler into its own output - a make, or with Full a build of every unit -
  as Project | Compile and Project | Build do; True when it succeeded. Output: the file the build
  writes; Note: what became of it. Main thread. }
function BuildInIde(P: IOTAProject; Full: Boolean; out Output, Note: string): Boolean;
{ the project of a tool's input member 'project' that the IDE can build now - none runs under the debugger
  (Debugging: what to say then); False with Problem (UTF-8). Main thread. }
function BuildableProject(Input: TJson; const Debugging: string; out P: IOTAProject; out Problem: string): Boolean;

implementation

uses
  Windows, SysUtils, Classes, AiText, AiIde, AiCompileCore, AiProcess, AiStudioTools;

const
  GroupName = 'AI Harness';
  MaxListed = 100;
  MirroredList = 'mirrored.txt';
  CompileTimeout = 10 * 60;    // seconds dcc32 may take

type
  TCompileTool = class(TAiTool)
  private
    FInput: TJson;
    FProblem: string;
    FDcc: string;
    FCmd: string;
    FDir: string;              // the project's folder
    FRunDir: string;           // the same as dcc32 names it
    FProjFile: string;
    FOther: Boolean;          // FProjFile is not the active project (IsOtherProject)
    FScratch: string;
    FCompileFile: string;
    FMap: TStringList;         // original=scratch copy (IDE strings)
    FBack: TStringList;        // a scratch copy as dcc32 names it=original
    FFound: TStringList;       // the project file's units (originals)
    FNotIncluded: TStringList;
    FIncluded: Integer;
    FOutput: string;
    FExitCode: Integer;
    FEnded: TKitRunEnd;
    FResultText: string;
    FSummary: string;
    FAndroid: Boolean;        // FProjFile is an Android program's: D6 Studio's compiler (CompileAndroid)
    FAndroidLines: TStringList;
    FAndroidSummary: string;
    procedure Mirror(const F, Text: string; FE: IOTAFormEditor);
    procedure Prepare;
    procedure CompileAndroid;
    procedure ReadMessages(Msgs: TAiCompilerMessages);
    procedure Report;
    function OriginalOf(const FileName: string): string;
  public
    constructor Create;
    destructor Destroy; override;
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function Summarize(Input: TJson): string; override;
    function RunsInMainThread: Boolean; override;
    function ChecksCode: Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

  { the IDE's build into the project's output; the compile tool's messages when it fails }
  TBuildTool = class(TCompileTool)
  private
    FBuilt: Boolean;
    FOutputFile: string;
    FOutputNote: string;
    procedure Build;
  public
    function Name: string; override;
    function Description: string; override;
    procedure DefineInput(Schema: TJson); override;
    function IsChange: Boolean; override;
    function ApprovalKind(Input: TJson): TAiApprovalKind; override;
    function Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean; override;
    procedure Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult); override;
  end;

procedure AddCompileTools(List: TAiToolList);
begin
  List.Add(TCompileTool.Create);
  List.Add(TBuildTool.Create);
end;

{$IFDEF UNICODE}

{ RAD Studio takes a unit whose unsaved change is no newer than its .dcu in DOS time (2 s steps) as built, and a make
  then keeps the .dcu: the .dcu files of P's units with unsaved changes go, so that it compiles them from the editor }
procedure DeleteModifiedDcus(P: IOTAProject);
var
  L: TStringList;
  I: Integer;
  Dir: string;
begin
  Dir := RadOptionValue(P, ProjectPlatform(P), ProjectConfig(P), 'DCC_DcuOutput');
  if Dir = '' then Dir := ProjectFolder(P) else Dir := AiPathAgainst(ProjectFolder(P), Dir);
  L := TStringList.Create;
  try
    ModifiedFiles(L);
    for I := 0 to L.Count - 1 do
      if SameText(ExtractFileExt(L[I]), '.pas') and ProjectHasFile(P, L[I]) then
        DeleteFile(IncludeTrailingPathDelimiter(Dir) + ChangeFileExt(ExtractFileName(L[I]), '.dcu'));
  finally
    L.Free;
  end;
end;
{$ENDIF}

function BuildInIde(P: IOTAProject; Full: Boolean; out Output, Note: string): Boolean;
var
  Before: Integer;
  Mode: TOTACompileMode;
  {$IFDEF UNICODE}
  CS: IOTACompileServices;
  {$ENDIF}
begin
  Output := ProjectOutputFile(P);
  Before := KitFileAge(Output);
  if Full then Mode := cmOTABuild else Mode := cmOTAMake;
  {$IFDEF UNICODE}
  { RAD Studio's compile services give the compile's result, after a compile in the background too }
  DeleteModifiedDcus(P);
  if Supports(BorlandIDEServices, IOTACompileServices, CS) then
    Result := CS.CompileProjects([P], Mode, True, True) = crOTASucceeded
  else
  {$ENDIF}
  Result := P.ProjectBuilder.BuildProject(Mode, False, True);
  if not FileExists(Output) then Note := 'it is not there'
  else if KitFileAge(Output) <> Before then Note := 'written now'
  else Note := 'up to date, not written again';
end;

procedure DeleteTree(const Dir: string);
var
  SR: TSearchRec;
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(D + '*', faAnyFile, SR) = 0 then
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then Continue;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          DeleteTree(D + SR.Name);
          RemoveDir(D + SR.Name);
        end
        else DeleteFile(D + SR.Name);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
end;

function GetShortPathNameW_(lpszLongPath, lpszShortPath: PWideChar; cchBuffer: DWORD): DWORD; stdcall;
  external kernel32 name 'GetShortPathNameW';
function GetLongPathNameW_(lpszShortPath, lpszLongPath: PWideChar; cchBuffer: DWORD): DWORD; stdcall;
  external kernel32 name 'GetLongPathNameW';

{ a path as dcc32 can read it (an IDE string): itself when it is ASCII, else its short (8.3)
  form when the volume has one }
function CompilerPath(const P: string): string;
var
  Buf: array[0..1023] of WideChar;
  N: DWORD;
begin
  Result := P;
  if not HasHighBytes(P) then Exit;
  N := GetShortPathNameW_(PWideChar(CodePageToWide(P, CP_ACP)), Buf, Length(Buf));
  if (N > 0) and (N < DWORD(Length(Buf))) then Result := WideToCodePage(PWideChar(@Buf[0]), CP_ACP);
end;

{ the text dcc32 is given, from the IDE's and back: Delphi 6's reads its files in the system code page; RAD Studio's
  reads UTF-8 files that begin with a byte order mark (CompilerFileBytes), so they hold the IDE's strings as they are }
function IdeToCompiler(const S: string): string;
begin
  {$IFDEF UNICODE}
  Result := S;
  {$ELSE}
  Result := IdeToSystem(S);
  {$ENDIF}
end;

function CompilerToIde(const S: string): string;
begin
  {$IFDEF UNICODE}
  Result := S;
  {$ELSE}
  Result := SystemToIde(S);
  {$ENDIF}
end;

{ a file the compiler reads, as its bytes: Delphi 6's in the system code page as it is; RAD Studio's in UTF-8 with a
  byte order mark }
function CompilerFileBytes(const Text: string): string;
begin
  {$IFDEF UNICODE}
  Result := #$00EF#$00BB#$00BF + IdeToUtf8(Text);
  {$ELSE}
  Result := Text;
  {$ENDIF}
end;

{ a path for a file dcc32 reads: the compiler's form in its text }
function CompilerText(const P: string): string;
begin
  Result := IdeToCompiler(CompilerPath(P));
end;

{ the long form of a path (an IDE string) that may hold short (8.3) names }
function LongPath(const P: string): string;
var
  Buf: array[0..1023] of WideChar;
  N: DWORD;
begin
  Result := P;
  if Pos('~', P) = 0 then Exit;
  N := GetLongPathNameW_(PWideChar(CodePageToWide(P, CP_ACP)), Buf, Length(Buf));
  if (N > 0) and (N < DWORD(Length(Buf))) then Result := WideToCodePage(PWideChar(@Buf[0]), CP_ACP);
end;

function NoSlash(const Dir: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(Dir);
  if (Length(Result) = 2) and (Result[2] = ':') then Result := Result + '\';
end;

{ each folder of a ';' list (an IDE string) in the compiler's form and code page }
function CompilerList(const Dirs: string): string;
var
  L: TStringList;
  I: Integer;
begin
  Result := '';
  L := TStringList.Create;
  try
    AiSplitList(Dirs, L);
    for I := 0 to L.Count - 1 do
    begin
      if Result <> '' then Result := Result + ';';
      Result := Result + CompilerText(NoSlash(L[I]));
    end;
  finally
    L.Free;
  end;
end;

{ a path of the system code page (a unit's in the project file) in the one form CompilerText gives every
  path - its long names made short where it has characters beyond ASCII -, so that two spellings of one
  file compare equal }
function CompilerForm(const SysPath: string): string;
begin
  Result := CompilerText(LongPath(CompilerToIde(SysPath)));
end;

{ the project's .cfg (CfgText) for the scratch build: Front (the project's folder and the copied units'
  folders) first on the paths, then the .cfg's own, then LibPath (the IDE's library path); the
  outputs replaced. Front, LibPath and Scratch are the compiler's text already. }
function ScratchCfg(const CfgText, Front, LibPath, Scratch: string): string;
var
  L, R: TStringList;
  I, K: Integer;
  S, Flag, Value, Tail: string;
  Seen: array[0..3] of Boolean;
const
  PathFlags: array[0..3] of string = ('-U', '-I', '-R', '-O');
begin
  L := TStringList.Create;
  R := TStringList.Create;
  try
    L.Text := CfgText;
    if LibPath <> '' then Tail := ';' + LibPath else Tail := '';
    for K := 0 to 3 do Seen[K] := False;
    for I := 0 to L.Count - 1 do
    begin
      S := Trim(L[I]);
      if S = '' then Continue;
      Flag := UpperCase(Copy(S, 1, 3));
      { the outputs (-N, RAD Studio's -NU / -NB / -NH / -NO too), not the unit scope names (-NS) }
      if (Flag = '-LE') or (Flag = '-LN') or (UpperCase(Copy(S, 1, 2)) = '-E') or
        ((UpperCase(Copy(S, 1, 2)) = '-N') and (Flag <> '-NS')) then
        Continue;
      Flag := UpperCase(Copy(S, 1, 2));
      for K := 0 to 3 do
        if (Flag = PathFlags[K]) and not ((K = 2) and (UpperCase(Copy(S, 1, 3)) = '-R+')) then
        begin
          Value := Copy(S, 3, MaxInt);
          if (Length(Value) >= 2) and (Value[1] = '"') and (Value[Length(Value)] = '"') then
            Value := Copy(Value, 2, Length(Value) - 2);
          S := PathFlags[K] + '"' + Front + ';' + Value + Tail + '"';
          Seen[K] := True;
          Break;
        end;
      R.Add(S);
    end;
    for K := 0 to 3 do
      if not Seen[K] then R.Add(PathFlags[K] + '"' + Front + Tail + '"');
    R.Add('-E"' + NoSlash(Scratch + 'out') + '"');
    R.Add('-N"' + NoSlash(Scratch + 'dcu') + '"');
    R.Add('-LE"' + NoSlash(Scratch + 'out') + '"');
    R.Add('-LN"' + NoSlash(Scratch + 'out') + '"');
    Result := R.Text;
  finally
    R.Free;
    L.Free;
  end;
end;

{ the form of a form editor as a form file, as INTAFormEditor.GetFormResource gives it - in the
  form file's format: its text, or the binary form file (the resource header before the TPF0
  stream; RLINK32 cannot open the stream alone); '' when there is none }
function FormFile(FE: IOTAFormEditor): string;
var
  N: INTAFormEditor;
  S: TMemoryStream;
begin
  Result := '';
  if not Supports(FE, INTAFormEditor, N) then Exit;
  S := TMemoryStream.Create;
  try
    N.GetFormResource(S);
    Result := KitWidenBuf(S.Memory, S.Size);
  finally
    S.Free;
  end;
end;

{ the file starts with a byte order mark: dcc32 cannot read it as it is }
function HasBom(const FileName: string): Boolean;
var
  F: TFileStream;
  Head: string;
  Buf: array[0..2] of AnsiChar;
  Enc: TKitFileEncoding;
begin
  Result := False;
  try
    F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      Head := KitWidenBuf(@Buf, F.Read(Buf, 3));
    finally
      F.Free;
    end;
  except
    Exit;
  end;
  Result := KitBomEncoding(Head, Enc);
end;

{ a file's text as the compiler's text (IdeToCompiler), the encoding it has on disk converted }
function CompilerSourceText(const FileName: string): string;
var
  Enc: TKitFileEncoding;
begin
  {$IFDEF UNICODE}
  Result := Utf8ToIde(ReadTextFile(FileName, Enc));
  {$ELSE}
  Result := EncodeText(ReadTextFile(FileName, Enc), feAnsi);
  {$ENDIF}
end;

{ ---------------------------------------------------------------- TCompileTool }

constructor TCompileTool.Create;
begin
  inherited Create;
  FMap := TStringList.Create;
  FBack := TStringList.Create;
  FFound := TStringList.Create;
  FNotIncluded := TStringList.Create;
  FAndroidLines := TStringList.Create;
end;

destructor TCompileTool.Destroy;
begin
  FAndroidLines.Free;
  FMap.Free;
  FBack.Free;
  FFound.Free;
  FNotIncluded.Free;
  inherited;
end;

function TCompileTool.Name: string;
begin
  Result := 'compile_project';
end;

function TCompileTool.Description: string;
begin
  Result := 'Compiles a project (the active one by default) with the IDE''s command-line compiler (Delphi 6''s dcc32; ' +
    'RAD Studio''s dcc32 or dcc64 for the project''s platform, with the options of its active build configuration) and returns its ' +
    'errors, warnings and hints with file and line. It compiles what the editor holds, unsaved changes included, ' +
    'and writes the program and the .dcu files to a scratch folder: the project''s own output folders and files ' +
    'are not touched. A project file that is not open in the IDE is compiled from disk. Call it after you change ' +
    'code to check the change, and fix what it reports. To make the program itself, use build_project.';
end;

procedure TCompileTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'project', 'string', 'The project''s file or name, for a project of the group that is not the ' +
    'active one, or the path of a project file (.dpr, .dpk) that is not open.', False);
  SchemaProp(Schema, 'show_in_ide', 'boolean', 'Also list the messages in the IDE''s Messages view (default true).', False);
end;

function TCompileTool.Summarize(Input: TJson): string;
begin
  Result := Input.Str('project');
end;

function TCompileTool.RunsInMainThread: Boolean;
begin
  Result := False;
end;

function TCompileTool.ChecksCode: Boolean;
begin
  Result := True;
end;

procedure TCompileTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
begin
  FInput := Input;
  FProblem := '';
  Context.RunInMainThread(Prepare);
  Res.OtherProject := FOther;
  if FProblem <> '' then
  begin
    Res.Fail(FProblem);
    Exit;
  end;
  Context.Status('Compiling ' + IdeToUtf8(ExtractFileName(FProjFile)) + ' ...');
  if FAndroid then Context.RunInMainThread(CompileAndroid)
  else FExitCode := RunConsole(FCmd, FRunDir, FOutput, CompileTimeout * 1000, Context.Cancelled, FEnded);
  if Context.Cancelled or (FEnded = reCancelled) then
  begin
    Res.Fail('The compile was stopped.');
    Exit;
  end;
  Context.RunInMainThread(Report);
  Res.Ok(FResultText, FSummary);
  Res.Problems := FExitCode <> 0;
end;

{ a scratch copy of the unit F with Text (the compiler's text) and its form: the designer's
  when it has unsaved changes, else the file's }
procedure TCompileTool.Mirror(const F, Text: string; FE: IOTAFormEditor);
var
  Copy_, Form, Dfm: string;
begin
  Copy_ := FScratch + 'src\m' + IntToStr(FMap.Count + 1) + '\' + ExtractFileName(F);
  ForceDirectories(ExtractFilePath(Copy_));
  WriteFileBytes(Copy_, CompilerFileBytes(Text));
  Form := ChangeFileExt(F, '.dfm');
  Dfm := '';
  if (FE <> nil) and (FE.Modified or not FileExists(Form)) then Dfm := FormFile(FE);
  if Dfm <> '' then WriteFileBytes(ChangeFileExt(Copy_, '.dfm'), Dfm)
  else if FileExists(Form) then CopyFile(PChar(Form), PChar(ChangeFileExt(Copy_, '.dfm')), False);
  FMap.Add(F + '=' + Copy_);
end;

{ the run-time packages a .cfg (CfgText) builds with: the names of its -LU option, ';' between them ('' none) }
function CfgPackages(const CfgText: string): string;
var
  L: TStringList;
  I: Integer;
  S: string;
begin
  Result := '';
  L := TStringList.Create;
  try
    L.Text := CfgText;
    for I := 0 to L.Count - 1 do
    begin
      S := Trim(L[I]);
      if UpperCase(Copy(S, 1, 3)) = '-LU' then Result := StringReplace(Copy(S, 4, MaxInt), '"', '', [rfReplaceAll]);
    end;
  finally
    L.Free;
  end;
end;

{ Src copied to Dst, Src opened sharing reading and writing (an IDE may hold it open for writing),
  Dst given Src's time }
procedure CopyShared(const Src, Dst: string);
var
  S, D: TFileStream;
  Age: Integer;
begin
  Age := KitFileAge(Src);
  S := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
  try
    D := TFileStream.Create(Dst, fmCreate);
    try
      D.CopyFrom(S, 0);
      {$WARN SYMBOL_PLATFORM OFF}
      if Age <> -1 then FileSetDate(D.Handle, Age);
      {$WARN SYMBOL_PLATFORM ON}
    finally
      D.Free;
    end;
  finally
    S.Free;
  end;
end;

function FileSizeOf(const F: string): Int64;
var
  SR: TSearchRec;
begin
  Result := -1;
  if FindFirst(F, faAnyFile, SR) = 0 then
  begin
    Result := SR.Size;
    FindClose(SR);
  end;
end;

{ Folder given a copy of the .dcp of each package of Packages (';' between them), the first found along
  Dirs (';' between them): one there already stays while its package's time and size are the same.
  True when Folder holds one }
function CopyPackages(const Packages, Dirs, Folder: string): Boolean;
var
  Names, Paths: TStringList;
  I, K: Integer;
  Src, Dst: string;
begin
  Result := False;
  Names := TStringList.Create;
  Paths := TStringList.Create;
  try
    AiSplitList(Packages, Names);
    AiSplitList(Dirs, Paths);
    for I := 0 to Names.Count - 1 do
    begin
      for K := 0 to Paths.Count - 1 do
      begin
        Src := IncludeTrailingPathDelimiter(Paths[K]) + Names[I] + '.dcp';
        if not FileExists(Src) then Continue;
        ForceDirectories(Folder);
        Dst := Folder + Names[I] + '.dcp';
        try
          if not FileExists(Dst) or (KitFileAge(Dst) <> KitFileAge(Src)) or (FileSizeOf(Dst) <> FileSizeOf(Src)) then
            CopyShared(Src, Dst);
          Result := True;
        except
          { not read: dcc32 is left to the original, and says so }
          DeleteFile(Dst);
        end;
        Break;
      end;
    end;
  finally
    Paths.Free;
    Names.Free;
  end;
end;

{$IFDEF UNICODE}
type
  TRadSwitch = record
    Prop: string;              // the option of the project
    Letter: string;            // the compiler's switch -$<letter>+ / -
  end;

const
  { the project's options that are the compiler's switches of one letter, True / False }
  RadSwitches: array[0..15] of TRadSwitch = (
    (Prop: 'DCC_Optimize'; Letter: 'O'), (Prop: 'DCC_LocalDebugSymbols'; Letter: 'L'),
    (Prop: 'DCC_RangeChecking'; Letter: 'R'), (Prop: 'DCC_IntegerOverflowCheck'; Letter: 'Q'),
    (Prop: 'DCC_IOChecking'; Letter: 'I'), (Prop: 'DCC_AssertionsAtRuntime'; Letter: 'C'),
    (Prop: 'DCC_GenerateStackFrames'; Letter: 'W'), (Prop: 'DCC_WriteableConstants'; Letter: 'J'),
    (Prop: 'DCC_TypedAtParameter'; Letter: 'T'), (Prop: 'DCC_LongStrings'; Letter: 'H'),
    (Prop: 'DCC_OpenStringParams'; Letter: 'P'), (Prop: 'DCC_ExtendedSyntax'; Letter: 'X'),
    (Prop: 'DCC_StrictVarStrings'; Letter: 'V'), (Prop: 'DCC_FullBooleanEvaluations'; Letter: 'B'),
    (Prop: 'DCC_ImportedDataReferences'; Letter: 'G'), (Prop: 'DCC_RunTimeTypeInfo'; Letter: 'M'));

{ RAD Studio: the options of P's configuration Config for Platform as the lines of a .cfg - its paths, defines, unit
  scope names, aliases, run-time packages and switches -, their macros expanded, what stays unresolved left out: RAD
  Studio keeps no .cfg, and the scratch build takes these as Delphi 6's (ScratchCfg) }
function RadCfgText(P: IOTAProject; const Platform, Config: string): string;
var
  L: TStringList;
  Units, V: string;
  I: Integer;

  function Value(const Name: string): string;
  begin
    Result := RadOptionValue(P, Platform, Config, Name);
  end;

  { a ';' list's items, the empty ones and those of a macro the build did not resolve left out }
  function ListValue(const Name: string): string;
  var
    Parts: TStringList;
    K: Integer;
  begin
    Result := '';
    Parts := TStringList.Create;
    try
      AiSplitList(Value(Name), Parts);
      for K := 0 to Parts.Count - 1 do
        if Pos('$(', Parts[K]) = 0 then
        begin
          if Result <> '' then Result := Result + ';';
          Result := Result + Parts[K];
        end;
    finally
      Parts.Free;
    end;
  end;

  procedure AddList(const Flag, Name, Default: string);
  var
    S: string;
  begin
    S := ListValue(Name);
    if S = '' then S := Default;
    if S <> '' then L.Add(Flag + '"' + S + '"');
  end;

begin
  L := TStringList.Create;
  try
    Units := ListValue('DCC_UnitSearchPath');
    AddList('-U', 'DCC_UnitSearchPath', '');
    AddList('-I', 'DCC_IncludePath', Units);
    AddList('-R', 'DCC_ResourcePath', Units);
    AddList('-O', 'DCC_ObjPath', Units);
    AddList('-D', 'DCC_Define', '');
    AddList('-NS', 'DCC_Namespace', '');
    AddList('-A', 'DCC_UnitAlias', '');
    if SameText(Value('UsePackages'), 'true') then AddList('-LU', 'DCC_UsePackage', '');
    for I := Low(RadSwitches) to High(RadSwitches) do
    begin
      V := LowerCase(Value(RadSwitches[I].Prop));
      if V = 'true' then L.Add('-$' + RadSwitches[I].Letter + '+')
      else if V = 'false' then L.Add('-$' + RadSwitches[I].Letter + '-');
    end;
    { debug information 0 / 1 / 2 (or a flag), references 0 / 1 (definitions only) / 2, alignment and enum sizes as
      numbers }
    V := LowerCase(Value('DCC_DebugInformation'));
    if (V = '0') or (V = 'false') then L.Add('-$D-') else if V <> '' then L.Add('-$D+');
    V := Value('DCC_SymbolReferenceInfo');
    if V = '0' then L.Add('-$Y-') else if V = '1' then L.Add('-$YD') else if V = '2' then L.Add('-$Y+');
    V := LowerCase(Value('DCC_Alignment'));
    if V = 'true' then V := '8' else if V = 'false' then V := '1';
    if (V = '1') or (V = '2') or (V = '4') or (V = '8') or (V = '16') then L.Add('-$A' + V);
    V := Value('DCC_MinimumEnumSize');
    if (V = '1') or (V = '2') or (V = '4') then L.Add('-$Z' + V);
    if SameText(Value('DCC_Hints'), 'false') then L.Add('-H-');
    if SameText(Value('DCC_Warnings'), 'false') then L.Add('-W-');
    Result := L.Text;
  finally
    L.Free;
  end;
end;
{$ENDIF}

{ main thread: the scratch folder, the copies, the command line }
procedure TCompileTool.Prepare;
var
  P: IOTAProject;
  E: IOTASourceEditor;
  Open, Units, SysMap, Gone: TStringList;
  I: Integer;
  F, Ext, Copy_, ProjText, SysDir, Front, Dcu, Platform, Config, CfgText, LibPath: string;
begin
  FMap.Clear;
  FBack.Clear;
  FFound.Clear;
  FNotIncluded.Clear;
  FIncluded := 0;
  P := FindProject(ArgIde(FInput, 'project'));
  if P <> nil then FProjFile := KitProjectFile(P)
  else
  begin
    { a project file that is not open: compiled from disk }
    FProjFile := ArgPath(FInput, 'project');
    if FProjFile = '' then
    begin
      FProblem := 'No project is open: give the path of a project file (project), or open it with open_project.';
      Exit;
    end;
    if not FileExists(FProjFile) then
    begin
      FProblem := 'No such project is open, and there is no project file ' + IdeToUtf8(FProjFile) + '.';
      Exit;
    end;
  end;
  FOther := IsOtherProject(FProjFile);
  FAndroid := (P <> nil) and AndroidProjectFile(FProjFile, Front);
  if FAndroid then Exit;
  Ext := LowerCase(ExtractFileExt(FProjFile));
  if (Ext <> '.dpr') and (Ext <> '.dpk') then
  begin
    FProblem := 'Only Delphi projects (.dpr) and packages (.dpk) can be compiled: ' + IdeToUtf8(FProjFile);
    Exit;
  end;
  Platform := ProjectPlatform(P);
  Config := ProjectConfig(P);
  FDcc := CompilerExe(Platform);
  if FDcc = '' then
  begin
    FProblem := 'compile_project compiles for Windows 32-bit and 64-bit only; the project''s platform is ' +
      IdeToUtf8(Platform) + '.';
    Exit;
  end;
  if not FileExists(FDcc) then
  begin
    FProblem := 'Delphi''s compiler was not found (' + IdeToUtf8(FDcc) + ').';
    Exit;
  end;
  FDir := ExtractFilePath(FProjFile);
  FScratch := ScratchFolder(FProjFile);
  {$IFDEF UNICODE}
  { a platform's units of their own: RAD Studio's Win64 build's .dcu are not Win32's }
  FScratch := FScratch + Platform + '\';
  {$ENDIF}
  ForceDirectories(FScratch + 'src');
  ForceDirectories(FScratch + 'out');
  ForceDirectories(FScratch + 'dcu');
  DeleteTree(FScratch + 'src');
  { the project file's text as the compiler's }
  E := FindSourceEditor(FProjFile);
  if E <> nil then ProjText := IdeToCompiler(EditorText(E)) else ProjText := CompilerSourceText(FProjFile);
  SysDir := CompilerText(NoSlash(FDir));
  Open := TStringList.Create;
  Units := TStringList.Create;
  SysMap := TStringList.Create;
  Gone := TStringList.Create;
  try
    { the units the project file names, as dcc32 will look for them }
    RewriteUnitPaths(ProjText, SysDir, '', Units, CompilerForm);
    for I := 0 to Units.Count - 1 do Units[I] := LongPath(CompilerToIde(Units[I]));
    { the open units with unsaved changes (text or form) }
    OpenFiles(Open);
    for I := 0 to Open.Count - 1 do
    begin
      F := Open[I];
      if (Open.Objects[I] = nil) or SameText(F, FProjFile) then Continue;
      Ext := LowerCase(ExtractFileExt(F));
      if (Ext <> '.pas') and (Ext <> '.inc') then Continue;
      E := FindSourceEditor(F);
      if E <> nil then Mirror(F, IdeToCompiler(EditorText(E)), FormEditorOf(FindModuleOf(F)));
    end;
    { the project's units Delphi 6's dcc32 cannot read as they are (RAD Studio's reads them) }
    {$IFNDEF UNICODE}
    for I := 0 to Units.Count - 1 do
    begin
      F := Units[I];
      if (FMap.IndexOfName(F) < 0) and FileExists(F) and HasBom(F) then Mirror(F, CompilerSourceText(F), nil);
    end;
    {$ENDIF}
    { the project file again, its units' paths absolute and the copies named; the copies' folders
      first on the include and resource paths ($I and $R look next to the unit first) }
    Front := SysDir;
    for I := 0 to FMap.Count - 1 do
    begin
      F := FMap.Names[I];
      Copy_ := Copy(FMap[I], Length(F) + 2, MaxInt);
      SysMap.Add(CompilerText(F) + '=' + CompilerText(Copy_));
      FBack.Add(CompilerPath(Copy_) + '=' + F);
      if Pos(';' + CompilerText(NoSlash(ExtractFilePath(F))) + ';', ';' + Front + ';') = 0 then
        Front := Front + ';' + CompilerText(NoSlash(ExtractFilePath(F)));
    end;
    FCompileFile := FScratch + 'src\' + ExtractFileName(FProjFile);
    WriteFileBytes(FCompileFile, CompilerFileBytes(RewriteUnitPaths(ProjText, SysDir, SysMap.Text, FFound, CompilerForm)));
    for I := 0 to FMap.Count - 1 do
      if FFound.IndexOf(SysMap.Names[I]) >= 0 then Inc(FIncluded)
      else FNotIncluded.Add(FMap.Names[I]);
    for I := 0 to FFound.Count - 1 do FFound[I] := LongPath(CompilerToIde(FFound[I]));
    { no .dcu of a unit copied the last time or now: it may hold changes undone since }
    if FileExists(FScratch + MirroredList) then Gone.Text := ReadFileBytes(FScratch + MirroredList);
    for I := 0 to FMap.Count - 1 do Gone.Add(ChangeFileExt(ExtractFileName(FMap.Names[I]), ''));
    for I := 0 to Gone.Count - 1 do
    begin
      Dcu := FScratch + 'dcu\' + Trim(Gone[I]) + '.dcu';
      if (Trim(Gone[I]) <> '') and FileExists(Dcu) then DeleteFile(Dcu);
    end;
    Gone.Clear;
    for I := 0 to FMap.Count - 1 do Gone.Add(ChangeFileExt(ExtractFileName(FMap.Names[I]), ''));
    WriteFileBytes(FScratch + MirroredList, Gone.Text);
  finally
    Gone.Free;
    SysMap.Free;
    Units.Free;
    Open.Free;
  end;
  { the project's options: Delphi 6's .cfg, which the IDE writes as it saves the project; RAD Studio's active
    configuration and platform (it writes no .cfg). Its library path ends with the compiler's own library }
  CfgText := '';
  LibPath := IdeLibraryPathFor(Platform);
  {$IFDEF UNICODE}
  if P <> nil then CfgText := RadCfgText(P, Platform, Config);
  LibPath := LibPath + ';' + CompilerLibFolder(Platform);
  {$ELSE}
  if FileExists(ChangeFileExt(FProjFile, '.cfg')) then CfgText := ReadFileBytes(ChangeFileExt(FProjFile, '.cfg'));
  {$ENDIF}
  { the run-time packages' .dcp files: copies first on the paths }
  if CopyPackages(CfgPackages(CfgText), IdeLibraryPathFor(Platform) + ';' + CompilerLibFolder(Platform),
    FScratch + 'dcp\') then
    Front := CompilerText(NoSlash(FScratch + 'dcp')) + ';' + Front;
  WriteFileBytes(ChangeFileExt(FCompileFile, '.cfg'),
    CompilerFileBytes(ScratchCfg(CfgText, Front, CompilerList(LibPath), CompilerText(FScratch))));
  if FileExists(ChangeFileExt(FProjFile, '.res')) then
    CopyFile(PChar(ChangeFileExt(FProjFile, '.res')), PChar(ChangeFileExt(FCompileFile, '.res')), False);
  { RAD Studio's own dcc32.cfg / dcc64.cfg left out: the scratch .cfg names its library }
  FCmd := Format('"%s" -Q -M "%s"', [CompilerPath(FDcc), CompilerPath(FCompileFile)]);
  {$IFDEF UNICODE}
  FCmd := Format('"%s" --no-config -Q -M "%s"', [CompilerPath(FDcc), CompilerPath(FCompileFile)]);
  {$ENDIF}
  FRunDir := CompilerPath(FDir);
end;

{ the original file of a name the compiler printed (a name it printed without a folder stays
  so when it is not one of the project's units: the search path found it) }
function TCompileTool.OriginalOf(const FileName: string): string;
var
  I: Integer;
  F: string;
begin
  F := FileName;
  Result := F;
  if F = '' then Exit;
  if SameText(F, CompilerPath(FCompileFile)) or SameText(LongPath(F), FCompileFile) or
    SameText(F, ExtractFileName(FCompileFile)) then
  begin
    Result := FProjFile;
    Exit;
  end;
  I := FBack.IndexOfName(F);
  if I >= 0 then
  begin
    Result := Copy(FBack[I], Length(FBack.Names[I]) + 2, MaxInt);
    Exit;
  end;
  if AiIsAbsolutePath(F) then
  begin
    Result := LongPath(F);
    Exit;
  end;
  for I := 0 to FFound.Count - 1 do
    if SameText(ExtractFileName(FFound[I]), F) then
    begin
      Result := FFound[I];
      Exit;
    end;
  if FileExists(FDir + F) then Result := FDir + F;
end;

{ main thread: the messages read, shown in the IDE, and the result written }
procedure TCompileTool.CompileAndroid;
var
  S: IKitStudioAndroid;
begin
  FAndroidLines.Clear;
  FAndroidSummary := '';
  FEnded := reExited;
  if StudioAndroid(S) and S.CheckAndroid(FProjFile, FAndroidLines, FAndroidSummary) then FExitCode := 0
  else FExitCode := 1;
end;

{ the compile's messages: D6 Studio's Android compiler's lines ('kind'#9'file'#9'line'#9'column'#9'text'), else
  dcc32's output, their files the originals of the scratch copies }
procedure TCompileTool.ReadMessages(Msgs: TAiCompilerMessages);
var
  I: Integer;
  F: TStringList;
begin
  if not FAndroid then
  begin
    ParseCompilerOutput(SystemToIde(FOutput), Msgs);
    for I := 0 to Msgs.Count - 1 do Msgs[I].FileName := OriginalOf(Msgs[I].FileName);
    Exit;
  end;
  F := TStringList.Create;
  try
    for I := 0 to FAndroidLines.Count - 1 do
    begin
      AiSplitFields(FAndroidLines[I], #9, F);
      while F.Count < 5 do F.Add('');
      F[0] := UpperCase(Copy(F[0], 1, 1)) + Copy(F[0], 2, MaxInt);
      Msgs.Add(F[1], StrToIntDef(F[2], 0), F[0], F[4]);
    end;
  finally
    F.Free;
  end;
end;

procedure TCompileTool.Report;
var
  Msgs: TAiCompilerMessages;
  Services: IOTAMessageServices;
  B: TStringList;
  I, Errors, Warnings, Hints: Integer;
  M: TAiCompilerMessage;
  Ref: Pointer;
  Tail, ResFile: string;
begin
  Msgs := TAiCompilerMessages.Create;
  B := TStringList.Create;
  try
    ReadMessages(Msgs);
    Errors := Msgs.CountOf('Error') + Msgs.CountOf('Fatal');
    Warnings := Msgs.CountOf('Warning');
    Hints := Msgs.CountOf('Hint');
    if FInput.Bool('show_in_ide', True) then
    begin
      { Delphi 6's three Tools API has no message groups: its tool messages are cleared and
        written as they come (Delphi 6's GetGroup/AddMessageGroup/ClearMessageGroup are not
        here) }
      Services := BorlandIDEServices as IOTAMessageServices;
      Services.ClearToolMessages;
      if (FExitCode = 0) and (Msgs.Count = 0) then
        Services.AddTitleMessage('AI Harness: ' + ExtractFileName(FProjFile) + ' compiled without messages.')
      else
        for I := 0 to Msgs.Count - 1 do
        begin
          M := Msgs[I];
          Services.AddToolMessage(M.FileName, M.Kind + ': ' + M.Text, 'AI', M.Line, 1);
        end;
    end;
    if FExitCode = 0 then
      B.Add(Format('Compiled %s successfully: %d errors, %d warnings, %d hints.', [FProjFile, Errors, Warnings, Hints]))
    else
      B.Add(Format('The compile of %s failed: %d errors, %d warnings, %d hints.', [FProjFile, Errors, Warnings, Hints]));
    if FAndroid then
      B.Add('An Android program, compiled by D6 Studio''s Android compiler from the files as the IDE holds them - ' +
        'unsaved changes included - into a scratch package: ' + FAndroidSummary + '.')
    else if FIncluded > 0 then B.Add(Format('The unsaved changes of %d file(s) were compiled.', [FIncluded]));
    for I := 0 to FNotIncluded.Count - 1 do
      B.Add('Unsaved changes in ' + FNotIncluded[I] + ' were not compiled (the project file does not name it): ' +
        'save it first (save_files) to include them.');
    for I := 0 to Msgs.Count - 1 do
    begin
      if I >= MaxListed then
      begin
        B.Add(Format('... and %d more messages.', [Msgs.Count - MaxListed]));
        Break;
      end;
      M := Msgs[I];
      if M.FileName <> '' then B.Add(Format('%s(%d): %s: %s', [DisplayPath(M.FileName), M.Line, M.Kind, M.Text]))
      else B.Add(M.Kind + ': ' + M.Text);
    end;
    ResFile := ChangeFileExt(FProjFile, '.res');
    if (FExitCode <> 0) and not FileExists(ResFile) and
      (Pos(LowerCase(ExtractFileName(ResFile)), LowerCase(SystemToIde(FOutput))) > 0) then
      B.Add(ExtractFileName(ResFile) + ' is missing: the IDE writes it when it builds the project (build_project).');
    if (FExitCode <> 0) and (Msgs.Count = 0) then
    begin
      Tail := Trim(SystemToIde(FOutput));
      if Length(Tail) > 3000 then Tail := '...' + Copy(Tail, Length(Tail) - 3000, MaxInt);
      if FEnded = reTimedOut then
        B.Add(Format('dcc32 did not end within %d minutes and was stopped. Its output:', [CompileTimeout div 60]))
      else
        B.Add(Format('dcc32 ended with exit code %d. Its output:', [FExitCode]));
      B.Add(Tail);
    end;
    FResultText := IdeToUtf8(B.Text);
    if FExitCode = 0 then FSummary := Format('compiled: %d warnings, %d hints', [Warnings, Hints])
    else FSummary := Format('%d errors', [Errors]);
  finally
    B.Free;
    Msgs.Free;
  end;
end;

{ ---------------------------------------------------------------- build_project }

function TBuildTool.ApprovalKind(Input: TJson): TAiApprovalKind;
begin
  Result := akRun;
end;

function TBuildTool.Name: string;
begin
  Result := 'build_project';
end;

function TBuildTool.Description: string;
begin
  Result := 'Builds a project open in the IDE (the active one by default) with the IDE''s own compiler, as Project | ' +
    'Compile (mode make) and Project | Build (mode build) do: unsaved changes included, into the project''s own ' +
    'output folder - its program (.exe), library (.dll) or package (.bpl). Returns whether it succeeded and the ' +
    'file it wrote; when it fails, the errors with file and line. Use it when the developer wants the program ' +
    'itself; run_program builds before it runs. To check a change, compile_project is enough. The user is asked ' +
    'to approve it.';
end;

procedure TBuildTool.DefineInput(Schema: TJson);
begin
  SchemaProp(Schema, 'project', 'string', 'The project''s file or name, for a project of the group that is not the ' +
    'active one.', False);
  SchemaEnum(Schema, 'mode', 'make|build', 'make (default): the units changed since the last build; build: every ' +
    'unit.', False);
end;

function TBuildTool.IsChange: Boolean;
begin
  Result := True;
end;

function TBuildTool.Preview(Input: TJson; Change: TAiChangePreview; Res: TAiToolResult): Boolean;
var
  P: IOTAProject;
begin
  Result := ProjectArgOrFail(Input, Res, P);
  if not Result then Exit;
  Change.IsAction := True;
  Change.FileName := KitProjectFile(P);
  if Input.Str('mode') = 'build' then Change.Title := 'Build ' + DisplayPath(KitProjectFile(P)) + ' (every unit)'
  else Change.Title := 'Compile ' + DisplayPath(KitProjectFile(P));
  Change.After := 'Writes ' + ProjectOutputFile(P);
end;

{ main thread: the IDE's build }
function BuildableProject(Input: TJson; const Debugging: string; out P: IOTAProject; out Problem: string): Boolean;
begin
  Result := ProjectArg(Input, 'project', P, Problem);
  if not Result then Problem := IdeToUtf8(Problem)
  else if DebugProcess <> nil then
  begin
    Problem := Debugging;
    Result := False;
  end;
end;

procedure TBuildTool.Build;
var
  P: IOTAProject;
begin
  FBuilt := False;
  if not BuildableProject(FInput, 'The program runs under the debugger: end it first (debug_control with action ' +
    'reset).', P, FProblem) then Exit;
  FProjFile := KitProjectFile(P);
  FOther := IsOtherProject(FProjFile);
  FBuilt := BuildInIde(P, FInput.Str('mode') = 'build', FOutputFile, FOutputNote);
end;

procedure TBuildTool.Execute(Context: TAiToolContext; Input: TJson; Res: TAiToolResult);
var
  Head: string;
begin
  FInput := Input;
  FProblem := '';
  Context.Status('Building the project ...');
  Context.RunInMainThread(Build);
  Res.OtherProject := FOther;
  if FProblem <> '' then
  begin
    Res.Fail(FProblem);
    Exit;
  end;
  if FBuilt then
  begin
    Res.Ok(IdeToUtf8(Format('Built %s. Its output: %s (%s).', [FProjFile, FOutputFile, FOutputNote])), 'built');
    Exit;
  end;
  { the IDE's builder hands an expert no messages: the same sources compiled in the scratch folder give them }
  inherited Execute(Context, Input, Res);
  if not Res.IsError and (FExitCode = 0) then
    Head := 'The IDE''s build failed, but the same sources compile in a scratch folder: the output file may be in ' +
      'use (is the program running?) or its folder cannot be written. The IDE''s Messages view shows why.'#10
  else
    Head := 'The IDE''s build failed.'#10;
  Res.Fail(Head + Res.Text);
  Res.Summary := 'build failed';
end;

end.