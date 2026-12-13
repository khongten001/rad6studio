{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiIde;

{ The AI harness's access to the IDE: the Open Tools API helpers shared with the other experts
  (..\kit\KitIde.inc: projects, open modules, editor buffers, the state of the code editor), and
  the paths of the model's tools - relative paths against the active project's folder - and of
  the compiler. Call it in the IDE's main thread. }

interface

uses
  Windows, SysUtils, Classes, Controls, Forms, ExtCtrls, Menus, ActnList, ToolsAPI, AiText, AiJson, AiCore;

{$DEFINE KIT_INTERFACE}
{$I ..\kit\KitIde.inc}
{$UNDEF KIT_INTERFACE}

{ the IDE's name (its title) }
function IdeName: string;
{ the files the IDE keeps a project's options in, as the model is told: '.dof, .cfg' in Delphi 6's IDE and D6 Studio,
  '.dproj' in RAD Studio }
function ProjectOptionsFiles: string;
{ the project file first, then the files of its modules }
procedure ProjectFiles(P: IOTAProject; L: TStrings);
{ a creator's source Text as the IDE takes it (IOTAFile) }
function AiSourceFile(const Text: string): IOTAFile;
{ the files open in the IDE; Objects[i] <> nil when the file's module has unsaved changes (its
  text or its form) }
procedure OpenFiles(L: TStrings);
{ the files open in the IDE whose module has unsaved changes }
procedure ModifiedFiles(L: TStrings);
{ a file's text as UTF-8: from its editor when the file is open (Modified: it has unsaved
  changes), else from disk }
function ReadFileUtf8(const FileName: string; out FromEditor, Modified: Boolean): string;
{ the offset of the cursor of View }
function CursorOffset(View: IOTAEditView): Integer;
{ the code editor's selection as a range that can be replaced: a visible stream block (the
  usual selection, inclusive or not), its offsets and text; False for no selection and for line
  and column blocks }
function SelectionOf(View: IOTAEditView; out StartPos, EndPos: Integer; out Text: string): Boolean;
{ the text of the code editor's visible selection, whatever its kind; '' when there is none }
function SelectedText(View: IOTAEditView): string;
{ the project called NameOrFile (its file, its file name or its name without extension); the
  active project when NameOrFile is empty; nil when there is none }
function FindProject(const NameOrFile: string): IOTAProject;
{ FileName is not the active project's (no project is active, too): a compile or build of it says nothing of the
  active project's code (TAiToolResult.OtherProject) }
function IsOtherProject(const FileName: string): Boolean;

{ the open project a tool's input member Name names (FindProject; none: the active one); False with
  Problem (an IDE string) when there is none }
function ProjectArg(Input: TJson; const Name: string; out P: IOTAProject; out Problem: string): Boolean;
{ ProjectArg of the input member 'project'; False with Res failed, the problem given, when there is none }
function ProjectArgOrFail(Input: TJson; Res: TAiToolResult; out P: IOTAProject): Boolean;

{ a path the model gave (IDE string): relative paths against the active project's folder }
function ResolvePath(const Path: string): string;
{ a tool's input member Name as an IDE string, and as a path resolved }
function ArgIde(Input: TJson; const Name: string): string;
function ArgPath(Input: TJson; const Name: string): string;
{ FileName relative to the active project's folder when it lies inside it }
function DisplayPath(const FileName: string): string;
{ a file's text is no text: it holds a NUL, or it is a binary form }
function IsBinary(const Text: string): Boolean;
{ the unit of a form file (X.dfm: X.pas), any other file itself }
function UnitFileOf(const FileName: string): string;
{ project P lists FileName among its modules' files (its own file not counted) }
function ProjectHasFile(P: IOTAProject; const FileName: string): Boolean;

{ the lines around the lines First..Last of Text, numbered }
function Snippet(const Text: string; First, Last: Integer): string;

{ Delphi's folder, $(DELPHI) in paths }
function DelphiRootFolder: string;
{ Delphi's Bin folder (dcc32) }
function DelphiBinFolder: string;
{ S with $(DELPHI) - Delphi's folder - and any other $(NAME) - an environment variable - expanded }
function ExpandIdeMacros(const S: string): string;
{ the IDE's library path (Environment Options), $(DELPHI) and $(variables) expanded; RAD Studio's of the active
  project's platform (Win32 without one) }
function IdeLibraryPath: string;
{ the platform a project builds for (RAD Studio's active one: Win32, Win64 ...; Win32 in Delphi 6) and its build
  configuration (RAD Studio's active one: Debug, Release ...; '' in Delphi 6) }
function ProjectPlatform(P: IOTAProject): string;
function ProjectConfig(P: IOTAProject): string;
{ S with $(Platform) and $(Config) - a build's - and the IDE's macros expanded (ExpandIdeMacros) }
function ExpandBuildMacros(const S, Platform, Config: string): string;
{$IFDEF UNICODE}
{ RAD Studio: the value of P's option Name in its configuration Config for Platform, its macros expanded; '' when it
  has none }
function RadOptionValue(P: IOTAProject; const Platform, Config, Name: string): string;
{$ENDIF}
{ the IDE's library path for Platform, expanded (Delphi 6's one library path for Win32) }
function IdeLibraryPathFor(const Platform: string): string;
{ the IDE's browsing path (Environment Options), expanded; RAD Studio's of the active project's platform }
function IdeBrowsingPath: string;
{ P's own unit search path (Project | Options | Directories / Conditionals), expanded, a folder relative to P's folder
  made absolute; '' for none (P nil too) }
function ProjectSearchPath(P: IOTAProject): string;
{ the folders a unit is looked for in, each once and existing, into L: P's folder and its search path (none for P
  nil), the library path, then the browsing path - the compiler's order, then the sources the IDE browses -; with
  WithDelphi also those inside Delphi's own folder, else they are left out. An Android program's (D6 Studio's) are its
  folder, its search path and D6 Studio's Android runtime, which its compiler builds it with instead of the library }
procedure UnitFolders(P: IOTAProject; WithDelphi: Boolean; L: TStrings);
{ the command-line compiler of Platform: Delphi 6's dcc32; RAD Studio's dcc32 (Win32) or dcc64 (Win64); '' for another
  platform }
function CompilerExe(const Platform: string): string;
{ the folder of the compiled units of the compiler's own library for Platform: Delphi 6's Lib, RAD Studio's
  lib\<platform>\release }
function CompilerLibFolder(const Platform: string): string;

{ the options of the IDE and of a project; nil when the IDE gives none }
function EnvironmentOptions: IOTAEnvironmentOptions;
function ProjectOptionsOf(P: IOTAProject): IOTAProjectOptions;
{ the option Name of Options as text; '' when there is none }
function OptionText(const Options: IOTAOptions; const Name: string): string;

{ the file a build of P writes: its program (.exe) or library (.dll) in its output folder, its
  package (.bpl) in its package output folder (the IDE's when it names none), an Android program's package (.apk, D7
  Studio's); '' for no project }
function ProjectOutputFile(P: IOTAProject): string;

{ the process the IDE's debugger runs (its current one); nil when it runs none }
function DebugProcess: IOTAProcess;

{ the files of L (IDE strings) saved, their unsaved changes written to disk: Saved and Failed get their names (UTF-8) }
procedure SaveFiles(L, Saved, Failed: TStrings);
{ the files open in the IDE with unsaved changes that lie in the folder Dir (with its trailing backslash) or under it,
  into L }
procedure ModifiedFilesIn(const Dir: string; L: TStrings);
{ the open files that lie in Dir or under it and hold no unsaved changes read again from disk (after git changed them) }
procedure ReloadFilesIn(const Dir: string);
{ the file's text (an IDE string's name) set to Utf8: in its editor buffer when it is open - an edit Edit | Undo takes
  back -, else on disk in the encoding it has, NewEncoding for a new file (its folder made) }
procedure SetFileText(const FileName, Utf8: string; NewEncoding: TKitFileEncoding);

implementation

uses
  Variants, Messages, StdCtrls, ComCtrls, CommCtrl, ImgList, AiCompileCore, AiUI, AiStudioTools;

{$I ..\kit\KitIde.inc}

function IdeName: string;
begin
  Result := Application.Title;
  if Result = '' then Result := 'the Delphi IDE';
end;

function ProjectOptionsFiles: string;
begin
  {$IFDEF UNICODE}
  Result := '.dproj';
  {$ELSE}
  Result := '.dof, .cfg';
  {$ENDIF}
end;

procedure ProjectFiles(P: IOTAProject; L: TStrings);
var
  I: Integer;
  F: string;
begin
  if P = nil then Exit;
  L.Add(KitProjectFile(P));
  for I := 0 to P.GetModuleCount - 1 do
  begin
    F := P.GetModule(I).FileName;
    if (F <> '') and (L.IndexOf(F) < 0) then L.Add(F);
  end;
end;

function AiSourceFile(const Text: string): IOTAFile;
begin
  Result := TKitFile.Create(Text, -1);
end;

procedure OpenFiles(L: TStrings);
var
  S: IOTAModuleServices;
  I, J: Integer;
  M: IOTAModule;
  SE: IOTASourceEditor;
  Changed: Boolean;
begin
  S := ModuleServices;
  for I := 0 to S.ModuleCount - 1 do
  begin
    M := S.Modules[I];
    if Supports(M, IOTAProjectGroup) then Continue;
    Changed := ModuleModified(M);
    for J := 0 to M.GetModuleFileCount - 1 do
      if Supports(M.GetModuleFileEditor(J), IOTASourceEditor, SE) and (L.IndexOf(SE.FileName) < 0) then
      begin
        if Changed then L.AddObject(SE.FileName, TObject(1)) else L.Add(SE.FileName);
      end;
  end;
end;

procedure ModifiedFiles(L: TStrings);
var
  All: TStringList;
  I: Integer;
begin
  All := TStringList.Create;
  try
    OpenFiles(All);
    for I := 0 to All.Count - 1 do
      if All.Objects[I] <> nil then L.Add(All[I]);
  finally
    All.Free;
  end;
end;

{$IFDEF UNICODE}
{ the position in the text (UTF-16 code units) of the buffer position BufPos (UTF-8 bytes) }
function AiTextPos(E: IOTASourceEditor; BufPos: Integer): Integer;
begin
  if BufPos <= 0 then Result := 0
  else Result := Length(Utf8ToWide(BufferBytes(E, BufPos)));
end;
{$ENDIF}

function ReadFileUtf8(const FileName: string; out FromEditor, Modified: Boolean): string;
var
  E: IOTASourceEditor;
  Enc: TKitFileEncoding;
begin
  E := FindSourceEditor(FileName);
  FromEditor := E <> nil;
  if FromEditor then
  begin
    Modified := E.Modified;
    Result := IdeToUtf8(EditorText(E));
  end
  else
  begin
    Modified := False;
    if not FileExists(FileName) then raise Exception.CreateFmt('There is no file %s.', [FileName]);
    Result := ReadTextFile(FileName, Enc);
  end;
end;

function CursorOffset(View: IOTAEditView): Integer;
var
  EP: TOTAEditPos;
  CP: TOTACharPos;
begin
  EP := View.CursorPos;
  CP.Line := 0;
  CP.CharIndex := 0;
  View.ConvertPos(True, EP, CP);
  Result := View.CharPosToPos(CP);
  {$IFDEF UNICODE}
  Result := AiTextPos(View.Buffer as IOTASourceEditor, Result);
  {$ENDIF}
end;

function SelectedText(View: IOTAEditView): string;
var
  B: IOTAEditBlock;
begin
  Result := '';
  if View = nil then Exit;
  B := View.Block;
  if (B <> nil) and B.IsValid and B.Visible and (B.Size > 0) then Result := B.Text;
end;

function SelectionOf(View: IOTAEditView; out StartPos, EndPos: Integer; out Text: string): Boolean;
var
  B: IOTAEditBlock;
  E: IOTASourceEditor;
begin
  Result := False;
  StartPos := 0;
  EndPos := 0;
  Text := '';
  if View = nil then Exit;
  B := View.Block;
  if (B = nil) or not B.IsValid or not B.Visible or (B.Size = 0) then Exit;
  if not (B.Style in [btNonInclusive, btInclusive]) then Exit;
  if not Supports(View.Buffer, IOTASourceEditor, E) then Exit;
  StartPos := View.CharPosToPos(E.BlockStart);
  EndPos := View.CharPosToPos(E.BlockAfter);
  {$IFDEF UNICODE}
  StartPos := AiTextPos(E, StartPos);
  EndPos := AiTextPos(E, EndPos);
  {$ENDIF}
  if B.Style = btInclusive then Inc(EndPos);
  Text := B.Text;
  Result := EndPos > StartPos;
end;

procedure SaveFiles(L, Saved, Failed: TStrings);
var
  I: Integer;
  M: IOTAModule;
begin
  for I := 0 to L.Count - 1 do
  begin
    M := FindModuleOf(L[I]);
    if (M <> nil) and M.Save(False, True) and not ModuleModified(M) then Saved.Add(IdeToUtf8(L[I]))
    else Failed.Add(IdeToUtf8(L[I]));
  end;
end;

function InFolder(const FileName, Dir: string): Boolean;
begin
  Result := (Dir <> '') and SameText(Copy(FileName, 1, Length(Dir)), Dir);
end;

procedure ModifiedFilesIn(const Dir: string; L: TStrings);
var
  All: TStringList;
  I: Integer;
begin
  All := TStringList.Create;
  try
    ModifiedFiles(All);
    for I := 0 to All.Count - 1 do
      if InFolder(All[I], Dir) then L.Add(All[I]);
  finally
    All.Free;
  end;
end;

procedure ReloadFilesIn(const Dir: string);
var
  All: TStringList;
  I: Integer;
begin
  All := TStringList.Create;
  try
    OpenFiles(All);
    for I := 0 to All.Count - 1 do
      if (All.Objects[I] = nil) and InFolder(All[I], Dir) and FileExists(All[I]) then
        KitReloadModule(FindModuleOf(All[I]));
  finally
    All.Free;
  end;
end;

procedure SetFileText(const FileName, Utf8: string; NewEncoding: TKitFileEncoding);
var
  E: IOTASourceEditor;
  Enc: TKitFileEncoding;
begin
  E := FindSourceEditor(FileName);
  if E <> nil then
  begin
    ReplaceText(E, 0, Length(EditorText(E)), Utf8ToIde(Utf8));
    Exit;
  end;
  if FileExists(FileName) then ReadTextFile(FileName, Enc)
  else
  begin
    Enc := NewEncoding;
    if ExtractFilePath(FileName) <> '' then ForceDirectories(ExtractFilePath(FileName));
  end;
  WriteFileBytes(FileName, EncodeText(Utf8, Enc));
end;

function IsOtherProject(const FileName: string): Boolean;
var
  P: IOTAProject;
begin
  P := ActiveProject;
  Result := (P = nil) or not SameText(KitProjectFile(P), FileName);
end;

function FindProject(const NameOrFile: string): IOTAProject;
var
  G: IOTAProjectGroup;
  I: Integer;
  P: IOTAProject;
  N: string;
begin
  Result := nil;
  N := Trim(NameOrFile);
  if N = '' then
  begin
    Result := ActiveProject;
    Exit;
  end;
  G := ProjectGroup;
  if G <> nil then
    for I := 0 to G.ProjectCount - 1 do
    begin
      P := G.Projects[I];
      if SameText(KitProjectFile(P), N) or SameText(ExtractFileName(KitProjectFile(P)), N) or
        SameText(ChangeFileExt(ExtractFileName(KitProjectFile(P)), ''), N) or SameText(KitProjectFile(P), ResolvePath(N)) then
      begin
        Result := P;
        Exit;
      end;
    end;
  P := ActiveProject;
  if (P <> nil) and (SameText(ChangeFileExt(ExtractFileName(KitProjectFile(P)), ''), ChangeFileExt(ExtractFileName(N), '')) or
    SameText(KitProjectFile(P), ResolvePath(N))) then Result := P;
end;

function ProjectArg(Input: TJson; const Name: string; out P: IOTAProject; out Problem: string): Boolean;
begin
  P := FindProject(ArgIde(Input, Name));
  Result := P <> nil;
  if Result then Problem := ''
  else if Input.Str(Name) = '' then Problem := 'No project is open: open one with open_project, or make one with new_project.'
  else Problem := 'No such project is open: ' + ArgIde(Input, Name) + '. Open it with open_project.';
end;

function ProjectArgOrFail(Input: TJson; Res: TAiToolResult; out P: IOTAProject): Boolean;
var
  Problem: string;
begin
  Result := ProjectArg(Input, 'project', P, Problem);
  if not Result then Res.Fail(IdeToUtf8(Problem));
end;

function ResolvePath(const Path: string): string;
var
  P, Base: string;
begin
  P := Trim(StringReplace(Path, '/', '\', [rfReplaceAll]));
  if (Length(P) >= 2) and (P[1] = '"') and (P[Length(P)] = '"') then P := Copy(P, 2, Length(P) - 2);
  if P = '' then
  begin
    Result := '';
    Exit;
  end;
  Base := ProjectFolder(ActiveProject);
  if Base = '' then Base := GetCurrentDir;
  Result := AiPathAgainst(Base, P);
end;

function ArgIde(Input: TJson; const Name: string): string;
begin
  Result := Utf8ToIde(Input.Str(Name));
end;

function ArgPath(Input: TJson; const Name: string): string;
begin
  Result := ResolvePath(ArgIde(Input, Name));
end;

function DisplayPath(const FileName: string): string;
var
  Base: string;
begin
  Base := ProjectFolder(ActiveProject);
  if (Base <> '') and SameText(Copy(FileName, 1, Length(Base)), Base) then
    Result := Copy(FileName, Length(Base) + 1, MaxInt)
  else
    Result := FileName;
end;

function IsBinary(const Text: string): Boolean;
begin
  Result := (Pos(#0, Text) > 0) or (Copy(Text, 1, 4) = 'TPF0');
end;

function UnitFileOf(const FileName: string): string;
begin
  if SameText(ExtractFileExt(FileName), '.dfm') then Result := ChangeFileExt(FileName, '.pas')
  else Result := FileName;
end;

function ProjectHasFile(P: IOTAProject; const FileName: string): Boolean;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.CaseSensitive := False;
    ProjectFiles(P, L);
    Result := L.IndexOf(FileName) > 0;
  finally
    L.Free;
  end;
end;

function Snippet(const Text: string; First, Last: Integer): string;
var
  Shown, Total, From: Integer;
begin
  From := First - 3;
  if From < 1 then From := 1;
  Result := NumberedLines(Text, From, Last - From + 4, Shown, Total);
end;

function ExpandIdeMacros(const S: string): string;
var
  Name, Value, Root: string;
  P, Q: Integer;
begin
  Result := S;
  P := Pos('$(', Result);
  if P = 0 then Exit;
  Root := ExcludeTrailingPathDelimiter(DelphiRootFolder);
  while P > 0 do
  begin
    Q := P + 2;
    while (Q <= Length(Result)) and (Result[Q] <> ')') do Inc(Q);
    if Q > Length(Result) then Break;
    Name := Copy(Result, P + 2, Q - P - 2);
    if SameText(Name, 'DELPHI') then Value := Root
    {$IFDEF UNICODE}
    { RAD Studio's own: its process's environment has them too, as the IDE gives them to the tools it runs }
    else if SameText(Name, 'BDS') then Value := Root
    else if SameText(Name, 'BDSLIB') and (GetEnvironmentVariable(Name) = '') then Value := Root + '\lib'
    else if SameText(Name, 'BDSINCLUDE') and (GetEnvironmentVariable(Name) = '') then Value := Root + '\include'
    else if SameText(Name, 'BDSBIN') and (GetEnvironmentVariable(Name) = '') then Value := Root + '\bin'
    else if SameText(Name, 'BDSCOMMONDIR') and (GetEnvironmentVariable(Name) = '') then
      Value := GetEnvironmentVariable('PUBLIC') + '\Documents\Embarcadero\Studio\' + ExtractFileName(Root)
    else if SameText(Name, 'BDSUSERDIR') and (GetEnvironmentVariable(Name) = '') then
      Value := GetEnvironmentVariable('USERPROFILE') + '\Documents\Embarcadero\Studio\' + ExtractFileName(Root)
    {$ENDIF}
    else Value := GetEnvironmentVariable(Name);
    Result := Copy(Result, 1, P - 1) + Value + Copy(Result, Q + 1, MaxInt);
    P := PosFrom('$(', Result, P + Length(Value));
  end;
end;

function IdeLibraryPath: string;
begin
  {$IFDEF UNICODE}
  Result := IdeLibraryPathFor(ProjectPlatform(ActiveProject));
  {$ELSE}
  Result := ExpandIdeMacros(OptionText(EnvironmentOptions, 'LibraryPath'));
  {$ENDIF}
end;

function ProjectPlatform(P: IOTAProject): string;
begin
  Result := '';
  {$IFDEF UNICODE}
  if P <> nil then
    try
      Result := P.CurrentPlatform;
    except
      Result := '';
    end;
  {$ENDIF}
  if Result = '' then Result := 'Win32';
end;

function ProjectConfig(P: IOTAProject): string;
{$IFDEF UNICODE}
var
  C: IOTAProjectOptionsConfigurations;
{$ENDIF}
begin
  Result := '';
  {$IFDEF UNICODE}
  if (P <> nil) and Supports(P.ProjectOptions, IOTAProjectOptionsConfigurations, C) and (C.ActiveConfiguration <> nil) then
    Result := C.ActiveConfiguration.Name;
  {$ENDIF}
end;

function ExpandBuildMacros(const S, Platform, Config: string): string;
begin
  Result := StringReplace(S, '$(Platform)', Platform, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '$(Config)', Config, [rfReplaceAll, rfIgnoreCase]);
  Result := ExpandIdeMacros(Result);
end;

{$IFDEF UNICODE}
function RadOptionValue(P: IOTAProject; const Platform, Config, Name: string): string;
var
  Configs: IOTAProjectOptionsConfigurations;
  C, PC: IOTABuildConfiguration;
begin
  Result := '';
  if (P = nil) or not Supports(P.ProjectOptions, IOTAProjectOptionsConfigurations, Configs) then Exit;
  C := Configs.ActiveConfiguration;
  if C = nil then Exit;
  PC := C.PlatformConfiguration[Platform];
  if PC <> nil then C := PC;
  try
    Result := ExpandBuildMacros(C.GetValue(Name, True), Platform, Config);
  except
    Result := '';
  end;
end;
{$ENDIF}

function IdeLibraryPathFor(const Platform: string): string;
begin
  {$IFDEF UNICODE}
  { RAD Studio keeps a library path per platform under its key: Library\<platform>, Search Path }
  Result := ExpandBuildMacros(KitReadRegString(KitIdeRegKey('Library\' + Platform, ''), 'Search Path', ''), Platform, '');
  {$ELSE}
  Result := ExpandIdeMacros(OptionText(EnvironmentOptions, 'LibraryPath'));
  {$ENDIF}
end;

function IdeBrowsingPath: string;
begin
  {$IFDEF UNICODE}
  Result := ExpandBuildMacros(KitReadRegString(KitIdeRegKey('Library\' + ProjectPlatform(ActiveProject), ''),
    'Browsing Path', ''), ProjectPlatform(ActiveProject), '');
  {$ELSE}
  Result := ExpandIdeMacros(OptionText(EnvironmentOptions, 'BrowsingPath'));
  {$ENDIF}
end;

function ProjectSearchPath(P: IOTAProject): string;
var
  Parts: TStringList;
  Dir, S: string;
  I: Integer;
begin
  Result := '';
  if P = nil then Exit;
  {$IFDEF UNICODE}
  S := RadOptionValue(P, ProjectPlatform(P), ProjectConfig(P), 'DCC_UnitSearchPath');
  {$ELSE}
  S := ExpandIdeMacros(OptionText(ProjectOptionsOf(P), 'UnitDir'));
  {$ENDIF}
  Dir := ExtractFilePath(P.FileName);
  Parts := TStringList.Create;
  try
    AiSplitList(S, Parts);
    for I := 0 to Parts.Count - 1 do
    begin
      S := Trim(Parts[I]);
      { an option's macro the build would resolve and this cannot }
      if (S = '') or (Pos('$(', S) > 0) then Continue;
      if Result <> '' then Result := Result + ';';
      Result := Result + AiPathAgainst(Dir, S);
    end;
  finally
    Parts.Free;
  end;
end;

procedure UnitFolders(P: IOTAProject; WithDelphi: Boolean; L: TStrings);
var
  Parts: TStringList;
  Root, S, Package: string;
  I: Integer;

  procedure AddFolder(const Folder: string);
  var
    K: Integer;
  begin
    if (Folder = '') or (Pos('$(', Folder) > 0) or not DirectoryExists(Folder) then Exit;
    if not WithDelphi and (Root <> '') and SameText(Copy(IncludeTrailingPathDelimiter(Folder), 1, Length(Root)), Root) then
      Exit;
    for K := 0 to L.Count - 1 do
      if SameText(ExcludeTrailingPathDelimiter(L[K]), ExcludeTrailingPathDelimiter(Folder)) then Exit;
    L.Add(ExcludeTrailingPathDelimiter(Folder));
  end;

begin
  Root := DelphiRootFolder;
  Parts := TStringList.Create;
  try
    if P <> nil then
    begin
      AddFolder(ExtractFilePath(P.FileName));
      AiSplitList(ProjectSearchPath(P), Parts);
      for I := 0 to Parts.Count - 1 do AddFolder(Trim(Parts[I]));
      if AndroidProjectFile(KitProjectFile(P), Package) then
      begin
        { D6 Studio's own units, wherever they lie }
        Root := '';
        AddFolder(AndroidRuntimeFolder);
        Exit;
      end;
    end;
    Parts.Clear;
    AiSplitList(IdeLibraryPath + ';' + IdeBrowsingPath, Parts);
    for I := 0 to Parts.Count - 1 do
    begin
      S := Trim(Parts[I]);
      if S <> '' then AddFolder(ExpandFileName(S));
    end;
  finally
    Parts.Free;
  end;
end;

function CompilerExe(const Platform: string): string;
begin
  {$IFDEF UNICODE}
  Result := IncludeTrailingPathDelimiter((BorlandIDEServices as IOTAServices).GetRootDirectory) + 'bin\';
  if SameText(Platform, 'Win32') then Result := Result + 'dcc32.exe'
  else if SameText(Platform, 'Win64') then Result := Result + 'dcc64.exe'
  else Result := '';
  {$ELSE}
  Result := DelphiBinFolder + 'dcc32.exe';
  {$ENDIF}
end;

function CompilerLibFolder(const Platform: string): string;
begin
  {$IFDEF UNICODE}
  Result := IncludeTrailingPathDelimiter((BorlandIDEServices as IOTAServices).GetRootDirectory) + 'lib\' +
    LowerCase(Platform) + '\release';
  {$ELSE}
  Result := ExtractFilePath(ExcludeTrailingPathDelimiter(DelphiBinFolder)) + 'Lib';
  {$ENDIF}
end;
function EnvironmentOptions: IOTAEnvironmentOptions;
begin
  try
    Result := (BorlandIDEServices as IOTAServices).GetEnvironmentOptions;
  except
    Result := nil;
  end;
end;

function ProjectOptionsOf(P: IOTAProject): IOTAProjectOptions;
begin
  Result := nil;
  if P = nil then Exit;
  try
    Result := P.ProjectOptions;
  except
    Result := nil;
  end;
end;

function OptionText(const Options: IOTAOptions; const Name: string): string;
var
  V: Variant;
begin
  Result := '';
  if Options = nil then Exit;
  try
    V := Options.Values[Name];
    if not VarIsEmpty(V) and not VarIsNull(V) then Result := V;
  except
    Result := '';
  end;
end;

{ the first word of a project's text: program, library or package }
function ProjectWord(const Text: string): string;
var
  I, Start: Integer;
  T: TAiPasToken;
begin
  I := 1;
  repeat
    Start := I;
    T := NextPasToken(Text, I);
  until T in [ptWord, ptEnd];
  if T = ptWord then Result := LowerCase(Copy(Text, Start, I - Start)) else Result := '';
end;

function ProjectOutputFile(P: IOTAProject): string;
var
  Dir, Ext, Text: string;
  FromEditor, Modified: Boolean;
begin
  Result := '';
  if (P = nil) or AndroidProjectFile(KitProjectFile(P), Result) then Exit;
  if SameText(ExtractFileExt(KitProjectFile(P)), '.dpk') then
  begin
    Ext := '.bpl';
    {$IFDEF UNICODE}
    Dir := RadOptionValue(P, ProjectPlatform(P), ProjectConfig(P), 'DCC_BplOutput');
    if Dir = '' then
    {$ENDIF}
    Dir := OptionText(ProjectOptionsOf(P), 'PkgDllDir');
    if Dir = '' then Dir := OptionText(EnvironmentOptions, 'PackageDPLOutput');
  end
  else
  begin
    Text := '';
    try
      Text := ReadFileUtf8(KitProjectFile(P), FromEditor, Modified);
    except
      on Exception do ;
    end;
    if ProjectWord(Text) = 'library' then Ext := '.dll' else Ext := '.exe';
    { RAD Studio: the active configuration's output folder (.\$(Platform)\$(Config) for a new project) }
    {$IFDEF UNICODE}
    Dir := RadOptionValue(P, ProjectPlatform(P), ProjectConfig(P), 'DCC_ExeOutput');
    if Dir = '' then
    {$ENDIF}
    Dir := OptionText(ProjectOptionsOf(P), 'OutputDir');
  end;
  Dir := ExpandIdeMacros(Dir);
  if Dir = '' then Dir := ProjectFolder(P) else Dir := AiPathAgainst(ProjectFolder(P), Dir);
  Result := ExpandFileName(IncludeTrailingPathDelimiter(Dir) + ChangeFileExt(ExtractFileName(KitProjectFile(P)), Ext));
end;

function DebugProcess: IOTAProcess;
var
  D: IOTADebuggerServices;
begin
  Result := nil;
  if not Supports(BorlandIDEServices, IOTADebuggerServices, D) or (D.ProcessCount = 0) then Exit;
  Result := D.CurrentProcess;
  if Result = nil then Result := D.Processes[0];
end;

function DelphiRootFolder: string;
var
  M: array[0..MAX_PATH] of Char;
  Dir: string;
begin
  { Delphi 6's IOTAServices had GetRootDirectory; Delphi 6's has not, so the registry's
    RootDir (the IDE's own key), else the IDE's EXE in <Delphi>\Bin }
  Result := ExcludeTrailingPathDelimiter(DelphiRootFromRegistry);
  if Result <> '' then Exit;
  if GetModuleFileName(0, M, SizeOf(M)) > 0 then
  begin
    Dir := ExcludeTrailingPathDelimiter(ExtractFilePath(M));
    if SameText(ExtractFileName(Dir), 'Bin') then Result := ExtractFileDir(Dir);
  end;
end;

function DelphiBinFolder: string;
begin
  Result := DelphiRootFolder;
  if Result <> '' then Result := IncludeTrailingPathDelimiter(Result) + 'Bin';
  if (Result = '') or not FileExists(IncludeTrailingPathDelimiter(Result) + 'dcc32.exe') then
  begin
    Result := DelphiRootFromRegistry;
    if Result <> '' then Result := Result + 'Bin';
  end;
  if Result <> '' then Result := IncludeTrailingPathDelimiter(Result);
end;

end.
