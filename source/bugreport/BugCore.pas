{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit BugCore;

{ bugreport.exe's work: D6 Studio's crash log (error.log, SdCrashLog) read back and written as a
  report for an issue.

  An entry of the log is a line "yyyy-mm-dd hh:nn:ss  [<version>]  <context>  <class>: <message>"
  (the version of D6 Studio that logged it - older entries have none -; the message may go on over
  more lines), then its call stack, a line per frame "  <module> <offset>  <symbol>"
  (the offset from the module's base, hex; the symbol a procedure of the program's map with
  "(<file>:<line>)", or an export "<name> + <hex>", or none), then an empty line.

  The report:
  - the system: D6 Studio's version, Windows, the code pages, the monitors and their DPI, Delphi
    6's folder, whether the modernized RTL/VCL is applied, the run-time packages D6 Studio loads;
  - the design packages and DLL experts Delphi 6 has installed (D6 Studio shares its lists);
  - the modules of the call stacks: where they are, their versions, their maps;
  - the errors grouped - the same class, message (addresses aside) and top of the stack -, newest
    first, each with its count, the versions that logged it and the call stack of its newest
    entry: a frame the log left without a symbol is resolved from the module's map when the map is
    of the module's build and the module was not built after the error - for D6 Studio itself,
    when the error's version is the installed one; a frame with a source line shows the lines
    around it when the source is found;
  - the log's entries themselves.
  The report is UTF-8 (with a BOM): the log is D6 Studio's text, UTF-8. }

interface

uses SdTarget,
  SdCompat,
  Classes;

type
  TBugReportOptions = record
    LogFile: string;        // D6 Studio's error.log
    OutFile: string;        // the report
    SourceDirs: TStrings;   // more folders to find sources in, with their subfolders; nil: none
    Last: Integer;          // only the newest Last entries of the log; 0: all
    Context: Integer;       // source lines shown before and after a frame's line
  end;

{ writes the report (raises EInOutError when it cannot); Summary: a line for the
  console - how many errors, how many different }
procedure WriteBugReport(const Options: TBugReportOptions; out Summary: string);

implementation

uses
  Windows, SysUtils, SdDbgTD32, SdCrashLog, SdCrashReports, SdFileNames, SdEncoding,
  SdSettings, SdDelphiDir, SdSysInfo, SdDiag;

const
  MapSlack = 10 / (24 * 60); // a map and its module from one build: written within 10 minutes
  LOCALE_SNAME = $5C;
  RuntimeModules: array[0..5] of string = ('rtl60.bpl', 'vcl60.bpl', 'vclx60.bpl', 'designide60.bpl',
    'coreide60.bpl', 'borlndmm.dll');
  { the IDE the report is of, and the IDE installation RAD Studio's - or D6 Studio's - patch modernizes }
{$IFDEF RAD6}
  ProductTitle = 'RAD Studio';
  ProductExe = 'RAD6Studio.exe';
  ProductDir = 'RAD6Studio';
  HostTitle = 'C++Builder 6';
  HostExe = 'bcb.exe';
{$ELSE}
  ProductTitle = 'D6 Studio';
  ProductExe = 'D6Studio.exe';
  ProductDir = 'D6Studio';
  HostTitle = 'Delphi 6';
  HostExe = 'delphi32.exe';
{$ENDIF}

type
  { a frame of an entry's stack (SdCrashReports): as logged, or resolved by this report from the map }
  TBugFrame = TCrashFrame;

  TBugEntry = class
  public
    Time: TDateTime;
    TimeText: string;
    Version: string;         // D6 Studio's version that logged it; '' not logged
    Context, ExClass, Msg: string;
    Frames: TCrashFrames;
    Raw: TStringList;        // the entry's lines in the log
    constructor Create;
    destructor Destroy; override;
  end;

  TBugGroup = class
  public
    Entries: TList;          // TBugEntry, oldest first
    constructor Create;
    destructor Destroy; override;
    function Newest: TBugEntry;
  end;

  TBugModule = class
  public
    Name: string;            // as the log names it
    FileName: string;        // where it is; '' not found
    FileTime: TDateTime;     // its last write; 0 unknown
    MapName: string;         // its map; '' none
    Info: TTD32Info;         // the map read; nil: not usable (Note says why)
    Note: string;
    destructor Destroy; override;
  end;

  TBugReport = class
  private
    FOptions: TBugReportOptions;
    FLogDir, FStudioExe: string;
    FStudioVersion: string;  // the version of FStudioExe; '' unknown
    FOut: TStringList;
    FEntries: TList;         // TBugEntry, as the log has them (oldest first)
    FLogged: Integer;        // entries in the log, before Last
    FGroups: TList;          // TBugGroup, newest first
    FModules: TStringList;   // lower-case name -> TBugModule
    FModuleDirs: TStringList;
    FSrcNames: TStringList;  // lower-case file name -> index into FSrcPaths, sorted
    FSrcPaths: TStringList;
    FSrcIndexed: Boolean;
    FSrcCache: TStringList;  // full path -> TStringList of its lines
    procedure Add(const S: string);
    procedure AddFmt(const Fmt: string; const Args: array of const);
    procedure Heading(const S: string);
    procedure Field(const Name, Value: string);
    procedure ReadLog;
    procedure GroupEntries;
    function Module(const Name: string): TBugModule;
    procedure Resolve;
    procedure IndexSources;
    procedure IndexDir(const Dir: string; Depth: Integer);
    function FindSource(const SrcFile: string): string;
    function SourceLines(const FileName: string): TStringList;
    procedure WriteSystem;
    procedure WriteSettings;
    procedure WriteModules;
    procedure WriteErrors;
    function IsStudio(M: TBugModule): Boolean;
    procedure WriteFrame(E: TBugEntry; const F: TBugFrame);
    procedure WriteLog;
  public
    constructor Create(const Options: TBugReportOptions);
    destructor Destroy; override;
    procedure Run(out Summary: string);
  end;

{ ---------------------------------------------------------------- text }

{ a text file's lines as UTF-8 (the program runs in UTF-8 mode): its encoding found from its bytes -
  a byte order mark, UTF-8, else the system code page }
procedure LoadText(const FileName: string; Lines: TStrings);
begin
  Lines.Text := SystemFileToIde(ReadFileU(FileName));
end;

{ the last write of a file, local time; 0 when it is not there }
function FileTime(const FileName: string): TDateTime;
var
  Age: Integer;
begin
  Result := 0;
  if FileName = '' then Exit;
  Age := FileAge(FileName);
  if Age <> -1 then Result := FileDateToDateTime(Age);
end;

function TimeText(T: TDateTime): string;
begin
  if T = 0 then Result := '?' else Result := FormatDateTime('yyyy-mm-dd hh:nn', T);
end;

{ "<file>, <version>, <time>": what a file is; "(not found)" for '' }
function FileFacts(const FileName: string): string;
var
  V: string;
begin
  if FileName = '' then
  begin
    Result := '(not found)';
    Exit;
  end;
  Result := FileName;
  V := FileVersionOf(FileName);
  if V <> '' then Result := Result + ', ' + V;
  Result := Result + ', ' + TimeText(FileTime(FileName));
end;

{ a file Windows' search would load for a module that names it without a folder: the folder of
  the program first (Dir), then the PATH; '' none }
function FindOnPath(const Dir, Name: string): string;
var
  Buf: array[0..MAX_PATH] of Char;
  Part: PChar;
begin
  if (Dir <> '') and FileExists(Dir + Name) then
  begin
    Result := Dir + Name;
    Exit;
  end;
  if SearchPath(nil, PChar(Name), nil, MAX_PATH, Buf, Part) > 0 then
    Result := Buf
  else
    Result := '';
end;

{ ---------------------------------------------------------------- the log's lines }

{ "[1.0.0.0]  " at the start of Rest: the version in E, Rest without it; else nothing changes }
procedure TakeVersion(var Rest: string; E: TBugEntry);
var
  P, I: Integer;
begin
  if Copy(Rest, 1, 1) <> '[' then Exit;
  P := Pos(']  ', Rest);
  if P < 3 then Exit;
  for I := 2 to P - 1 do
    if not (Rest[I] in ['0'..'9', '.']) then Exit;
  E.Version := Copy(Rest, 2, P - 2);
  Delete(Rest, 1, P + 2);
end;

{ "yyyy-mm-dd hh:nn:ss  [<version>]  <context>  <class>: <message>", the version optional: the
  context ends at the first two blanks that a class name and ": " follow (LogException; an empty
  context gives four blanks) }
function ParseHead(const S: string; E: TBugEntry): Boolean;
var
  Y, Mo, D, H, Mi, Se, P, J: Integer;
  DT, TM: TDateTime;
  Rest: string;
begin
  Result := False;
  if (Length(S) < 21) or (S[5] <> '-') or (S[8] <> '-') or (S[11] <> ' ') or (S[14] <> ':') or
    (S[17] <> ':') or (Copy(S, 20, 2) <> '  ') then Exit;
  Y := StrToIntDef(Copy(S, 1, 4), -1);
  Mo := StrToIntDef(Copy(S, 6, 2), -1);
  D := StrToIntDef(Copy(S, 9, 2), -1);
  H := StrToIntDef(Copy(S, 12, 2), -1);
  Mi := StrToIntDef(Copy(S, 15, 2), -1);
  Se := StrToIntDef(Copy(S, 18, 2), -1);
  if not TryEncodeDate(Y, Mo, D, DT) or not TryEncodeTime(H, Mi, Se, 0, TM) then Exit;
  E.Time := DT + TM;
  E.TimeText := Copy(S, 1, 19);
  Rest := Copy(S, 22, MaxInt);
  E.Version := '';
  TakeVersion(Rest, E);
  E.Context := Rest;
  E.ExClass := '';
  E.Msg := '';
  for P := 1 to Length(Rest) - 1 do
    if (Rest[P] = ' ') and (Rest[P + 1] = ' ') then
    begin
      J := P + 2;
      while (J <= Length(Rest)) and (Rest[J] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '.']) do Inc(J);
      if (J > P + 2) and (Copy(Rest, J, 2) = ': ') then
      begin
        E.Context := Copy(Rest, 1, P - 1);
        E.ExClass := Copy(Rest, P + 2, J - P - 2);
        E.Msg := Copy(Rest, J + 2, MaxInt);
        Break;
      end;
    end;
  Result := True;
end;

{ ---------------------------------------------------------------- the parts }

constructor TBugEntry.Create;
begin
  inherited Create;
  Raw := TStringList.Create;
end;

destructor TBugEntry.Destroy;
begin
  Raw.Free;
  inherited Destroy;
end;

constructor TBugGroup.Create;
begin
  inherited Create;
  Entries := TList.Create;
end;

destructor TBugGroup.Destroy;
begin
  Entries.Free;
  inherited Destroy;
end;

function TBugGroup.Newest: TBugEntry;
begin
  Result := TBugEntry(Entries[Entries.Count - 1]);
end;

destructor TBugModule.Destroy;
begin
  Info.Free;
  inherited Destroy;
end;

{ ---------------------------------------------------------------- the report }

constructor TBugReport.Create(const Options: TBugReportOptions);
var
  Names: TStringList;
  I: Integer;
  F: string;

  procedure AddDir(const Dir: string);
  var
    D: string;
  begin
    if Dir = '' then Exit;
    D := IncludeTrailingPathDelimiter(Dir);
    if FModuleDirs.IndexOf(D) < 0 then FModuleDirs.Add(D);
  end;

begin
  inherited Create;
  FOptions := Options;
  FLogDir := ExtractFilePath(ExpandFileName(Options.LogFile));
  FStudioExe := FLogDir + ProductExe;
  if not FileExists(FStudioExe) then FStudioExe := ExtractFilePath(ParamStr(0)) + ProductExe;
  if not FileExists(FStudioExe) then FStudioExe := '';
  if FStudioExe <> '' then FStudioVersion := FileVersionOf(FStudioExe);
  FOut := TStringList.Create;
  FEntries := TList.Create;
  FGroups := TList.Create;
  FModules := TStringList.Create;
  FModules.Sorted := True;
  FModuleDirs := TStringList.Create;
  FSrcNames := TStringList.Create;
  FSrcNames.Sorted := True;
  FSrcNames.Duplicates := dupIgnore;
  FSrcPaths := TStringList.Create;
  FSrcCache := TStringList.Create;
  FSrcCache.Sorted := True;
  { where the modules of the stacks are looked for: D6 Studio's folder, Delphi 6's Bin and its
    packages' folder, the folders of Delphi 6's packages and experts }
  AddDir(FLogDir);
  if FStudioExe <> '' then AddDir(ExtractFilePath(FStudioExe));
  AddDir(DelphiBin);
  AddDir(DelphiRoot + 'Projects\Bpl');
  Names := TStringList.Create;
  try
    SettingsPackages(Names);
    for I := 0 to Names.Count - 1 do
    begin
      F := Names.Names[I];
      if Copy(F, 1, 1) = '-' then Delete(F, 1, 1);
      AddDir(ExtractFilePath(F));
    end;
    ExpertFiles(Names);
    for I := 0 to Names.Count - 1 do AddDir(ExtractFilePath(Names[I]));
  finally
    Names.Free;
  end;
end;

destructor TBugReport.Destroy;
var
  I: Integer;
begin
  for I := 0 to FEntries.Count - 1 do TObject(FEntries[I]).Free;
  for I := 0 to FGroups.Count - 1 do TObject(FGroups[I]).Free;
  for I := 0 to FModules.Count - 1 do FModules.Objects[I].Free;
  for I := 0 to FSrcCache.Count - 1 do FSrcCache.Objects[I].Free;
  FEntries.Free;
  FGroups.Free;
  FModules.Free;
  FModuleDirs.Free;
  FSrcNames.Free;
  FSrcPaths.Free;
  FSrcCache.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TBugReport.Add(const S: string);
begin
  FOut.Add(S);
end;

procedure TBugReport.AddFmt(const Fmt: string; const Args: array of const);
begin
  FOut.Add(Format(Fmt, Args));
end;

procedure TBugReport.Heading(const S: string);
begin
  Add('');
  Add(S);
  Add(StringOfChar('-', Length(S)));
end;

procedure TBugReport.Field(const Name, Value: string);
begin
  AddFmt('  %-18s %s', [Name, Value]);
end;

{ the log's entries, oldest first; the oldest dropped beyond Last }
procedure TBugReport.ReadLog;
var
  Lines: TStringList;
  I: Integer;
  E, Head: TBugEntry;
  F: TBugFrame;
  S: string;
begin
  if not FileExists(FOptions.LogFile) then Exit;
  Lines := TStringList.Create;
  try
    LoadText(FOptions.LogFile, Lines);
    E := nil;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Lines[I];
      if (Length(S) >= 21) and (S[1] in ['0'..'9']) then
      begin
        Head := TBugEntry.Create;
        if ParseHead(S, Head) then
        begin
          E := Head;
          FEntries.Add(E);
          E.Raw.Add(S);
          Continue;
        end;
        Head.Free;                                // a line of a message that begins with a digit
      end;
      if E = nil then Continue;                   // before the first entry
      E.Raw.Add(S);
      if Trim(S) = '' then Continue;
      if ParseFrame(S, F) then
      begin
        SetLength(E.Frames, Length(E.Frames) + 1);
        E.Frames[High(E.Frames)] := F;
      end
      else if Length(E.Frames) = 0 then
        E.Msg := E.Msg + #13#10 + S;               // a message of more lines
    end;
  finally
    Lines.Free;
  end;
  for I := 0 to FEntries.Count - 1 do
  begin
    E := TBugEntry(FEntries[I]);
    while (E.Raw.Count > 0) and (Trim(E.Raw[E.Raw.Count - 1]) = '') do E.Raw.Delete(E.Raw.Count - 1);
  end;
  FLogged := FEntries.Count;
  if FOptions.Last > 0 then
    while FEntries.Count > FOptions.Last do
    begin
      TObject(FEntries[0]).Free;
      FEntries.Delete(0);
    end;
end;

{ what two entries of one error share: the class, the message without addresses, the top of the
  stack - a frame of D6 Studio's program (StudioName) with the entry's version, as the same offset
  in two builds is other code }
function GroupKey(E: TBugEntry; const StudioName: string): string;
begin
  Result := StackKey(E.ExClass, E.Msg, E.Frames, StudioName, E.Version);
end;

function CompareNewest(A, B: Pointer): Integer;
var
  TA, TB: TDateTime;
begin
  TA := TBugGroup(A).Newest.Time;
  TB := TBugGroup(B).Newest.Time;
  if TA > TB then Result := -1 else if TA < TB then Result := 1 else Result := 0;
end;

procedure TBugReport.GroupEntries;
var
  Keys: TStringList;
  I, K: Integer;
  G: TBugGroup;
  Key, StudioName: string;
begin
  if FStudioExe <> '' then StudioName := ExtractFileName(FStudioExe) else StudioName := ProductExe;
  Keys := TStringList.Create;
  try
    Keys.Sorted := True;
    for I := 0 to FEntries.Count - 1 do
    begin
      Key := GroupKey(TBugEntry(FEntries[I]), StudioName);
      if Keys.Find(Key, K) then
        G := TBugGroup(Keys.Objects[K])
      else
      begin
        G := TBugGroup.Create;
        FGroups.Add(G);
        Keys.AddObject(Key, G);
      end;
      G.Entries.Add(FEntries[I]);
    end;
  finally
    Keys.Free;
  end;
  FGroups.Sort(CompareNewest);
end;

{ a module of the stacks, found and its map read the first time it is asked for }
function TBugReport.Module(const Name: string): TBugModule;
var
  I: Integer;
  MapTime: TDateTime;
begin
  if FModules.Find(LowerCase(Name), I) then
  begin
    Result := TBugModule(FModules.Objects[I]);
    Exit;
  end;
  Result := TBugModule.Create;
  Result.Name := Name;
  FModules.AddObject(LowerCase(Name), Result);
  if (Name = '') or (Name = '?') then
  begin
    Result.Note := 'not a module the log could name';
    Exit;
  end;
  for I := 0 to FModuleDirs.Count - 1 do
    if FileExists(FModuleDirs[I] + Name) then
    begin
      Result.FileName := FModuleDirs[I] + Name;
      Break;
    end;
  if Result.FileName = '' then Result.FileName := FindOnPath('', Name);
  if Result.FileName = '' then
  begin
    Result.Note := 'not found';
    Exit;
  end;
  Result.FileTime := FileTime(Result.FileName);
  Result.MapName := ChangeFileExt(Result.FileName, '.map');
  if not FileExists(Result.MapName) then
  begin
    Result.MapName := '';
    Result.Note := 'no map: names from its exports, as logged';
    Exit;
  end;
  MapTime := FileTime(Result.MapName);
  if Abs(MapTime - Result.FileTime) > MapSlack then
  begin
    Result.Note := Format('map %s (%s) is not of this build: not used', [ExtractFileName(Result.MapName),
      TimeText(MapTime)]);
    Exit;
  end;
  Result.Info := TTD32Info.Create;
  if Result.Info.LoadFromMap(Result.MapName, Result.FileName) then
    Result.Note := 'map ' + ExtractFileName(Result.MapName) + ' read'
  else
  begin
    FreeAndNil(Result.Info);
    Result.Note := 'map ' + ExtractFileName(Result.MapName) + ' could not be read';
  end;
end;

{ the module is D6 Studio's program beside the log, whose version the entries name }
function TBugReport.IsStudio(M: TBugModule): Boolean;
begin
  Result := (FStudioExe <> '') and SameText(M.FileName, FStudioExe);
end;

{ every frame the log left without a symbol or a line: from its module's map - unless the module
  was built after the error, or the error was logged by another version of D6 Studio than the one
  beside the log, when the offsets belong to another build }
procedure TBugReport.Resolve;
var
  I, K, Line: Integer;
  E: TBugEntry;
  M: TBugModule;
  Name, SrcFile: string;
begin
  for I := 0 to FEntries.Count - 1 do
  begin
    E := TBugEntry(FEntries[I]);
    for K := 0 to Length(E.Frames) - 1 do
    begin
      M := Module(E.Frames[K].Module);
      if (M.Info = nil) or ((E.Frames[K].Symbol <> '') and (E.Frames[K].Line > 0)) then Continue;
      if IsStudio(M) and (E.Version <> '') and (FStudioVersion <> '') and (E.Version <> FStudioVersion) then
      begin
        E.Frames[K].Stale := Format('logged by %s, this is %s: not resolved', [E.Version, FStudioVersion]);
        Continue;
      end;
      if M.FileTime > E.Time + 1 / (24 * 60) then
      begin
        E.Frames[K].Stale := 'built after this error: not resolved';
        Continue;
      end;
      MapAddress(M.Info, E.Frames[K].Offset, Name, SrcFile, Line);
      if (E.Frames[K].Symbol = '') and (Name <> '') then
      begin
        E.Frames[K].Symbol := Name;
        E.Frames[K].FromMap := True;
      end;
      if (E.Frames[K].Line = 0) and (Line > 0) then
      begin
        E.Frames[K].SrcFile := SrcFile;
        E.Frames[K].Line := Line;
        E.Frames[K].FromMap := True;
      end;
    end;
  end;
end;

{ ---------------------------------------------------------------- sources }

procedure TBugReport.IndexDir(const Dir: string; Depth: Integer);
var
  SR: TSearchRec;
  Ext: string;
begin
  if (Depth > 8) or not DirectoryExists(Dir) then Exit;
  if FindFirst(Dir + '*', faAnyFile, SR) <> 0 then Exit;
  try
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then Continue;
      if SR.Attr and faDirectory <> 0 then
        IndexDir(Dir + SR.Name + '\', Depth + 1)
      else
      begin
        Ext := LowerCase(ExtractFileExt(SR.Name));
        if (Ext = '.pas') or (Ext = '.inc') or (Ext = '.dpr') or (Ext = '.dpk') then
          FSrcNames.AddObject(LowerCase(SR.Name), TObject(FSrcPaths.Add(Dir + SR.Name)));
      end;
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

{ the folders of sources, the first holding a file name winning: the ones given, D6 Studio's
  sources beside the folder of the log or of bugreport.exe (bin\..\source), Delphi 6's Source }
procedure TBugReport.IndexSources;
var
  I: Integer;
begin
  FSrcIndexed := True;
  if FOptions.SourceDirs <> nil then
    for I := 0 to FOptions.SourceDirs.Count - 1 do
      IndexDir(IncludeTrailingPathDelimiter(ExpandFileName(FOptions.SourceDirs[I])), 0);
  IndexDir(ExpandFileName(FLogDir + '..\source\'), 0);
  IndexDir(ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\source\'), 0);
  IndexDir(DelphiRoot + 'Source\', 0);
end;

function TBugReport.FindSource(const SrcFile: string): string;
var
  I: Integer;
begin
  Result := '';
  if SrcFile = '' then Exit;
  if (ExtractFileDrive(SrcFile) <> '') and FileExists(SrcFile) then
  begin
    Result := SrcFile;
    Exit;
  end;
  if not FSrcIndexed then IndexSources;
  if FSrcNames.Find(LowerCase(ExtractFileName(SrcFile)), I) then
    Result := FSrcPaths[Integer(FSrcNames.Objects[I])];
end;

function TBugReport.SourceLines(const FileName: string): TStringList;
var
  I: Integer;
begin
  if FSrcCache.Find(FileName, I) then
  begin
    Result := TStringList(FSrcCache.Objects[I]);
    Exit;
  end;
  Result := TStringList.Create;
  try
    LoadText(FileName, Result);
  except
    Result.Clear;
  end;
  FSrcCache.AddObject(FileName, Result);
end;

{ ---------------------------------------------------------------- writing }

function UserLocaleName: string;
var
  Buf: array[0..84] of WideChar;
begin
  if GetLocaleInfoW(GetUserDefaultLCID, LOCALE_SNAME, Buf, Length(Buf)) > 0 then
    Result := WideToIde(WideString(Buf))
  else
    Result := IntToHex(GetUserDefaultLCID, 4);
end;

procedure TBugReport.WriteSystem;
var
  L: TStringList;
  I, N: Integer;
  Dir, F, S, Rel, Unins: string;
  CP: Cardinal;
begin
  Heading('System');
  if FStudioExe <> '' then Field(ProductTitle, FileFacts(FStudioExe))
  else Field(ProductTitle, '(' + ProductExe + ' not found beside the log)');
  Field('Windows', WindowsDescription);
  CP := SystemEncoding.CodePage;
  S := Format('%d for programs', [CP]);
  if CP = CP_UTF8 then S := S + ' (UTF-8 for every program: Windows'' beta option is on)';
  Field('Code page', S + ', user locale ' + UserLocaleName);
  S := DepPolicyText;
  if S <> '' then Field('DEP', S);
  L := TStringList.Create;
  try
    L.Text := MonitorsDescription;
    for I := 0 to L.Count - 1 do Field(Format('Monitor %d', [I + 1]), L[I]);
  finally
    L.Free;
  end;
  Field(HostTitle, DelphiRoot);
  Field(HostExe, FileFacts(FindOnPath(DelphiBin, HostExe)));
  { the modernized RTL/VCL: Setup and the patch list the files they patched - D6 Studio's patch.txt, RAD Studio's
    applier's installed-manifest.txt of its backup }
{$IFDEF RAD6}
  Rel := ProductDir + '\backup\installed-manifest.txt';
  Unins := DelphiRoot + 'unins000.exe';
{$ELSE}
  Rel := ProductDir + '\patch.txt';
  Unins := DelphiRoot + ProductDir + '\unins000.exe';
{$ENDIF}
  F := DelphiRoot + Rel;
  if FileExists(F) then
  begin
    L := TStringList.Create;
    try
      LoadText(F, L);
      N := 0;
      for I := 0 to L.Count - 1 do
        if Trim(L[I]) <> '' then Inc(N);
    finally
      L.Free;
    end;
    S := Format('applied: %d files (%s, %s)', [N, Rel, TimeText(FileTime(F))]);
    if FileExists(Unins) then S := S + ', installed by Setup';
  end
  else
    S := 'not applied (no ' + Rel + ')';
{$IFDEF RAD6}
  if not FileExists(DelphiRoot + 'Lib\Obj\Utf8Mode.dcu') then S := S + ', Lib\Obj without Utf8Mode.dcu';
{$ELSE}
  if not FileExists(DelphiRoot + 'Lib\Utf8Mode.dcu') then S := S + ', Lib without Utf8Mode.dcu';
{$ENDIF}

  Field('RTL/VCL patch', S);
  { the run-time packages and the memory manager D6Studio.exe loads: beside it first, then the PATH }
  if FStudioExe <> '' then Dir := ExtractFilePath(FStudioExe) else Dir := '';
  for I := Low(RuntimeModules) to High(RuntimeModules) do
  begin
    F := FindOnPath(Dir, RuntimeModules[I]);
    S := FileFacts(F);
    if (F <> '') and (Dir <> '') and SameText(ExtractFilePath(F), Dir) and
      not SameText(Dir, DelphiBin) then
      S := S + ' - beside ' + ProductExe + ': loaded before ' + HostTitle + '''s';
    Field(RuntimeModules[I], S);
  end;
end;

procedure TBugReport.WriteSettings;
var
  L: TStringList;
  I: Integer;
  F, Desc, S: string;
  Enabled: Boolean;
begin
  Heading('Design packages and experts');
  L := TStringList.Create;
  try
    if not SettingsPackages(L) then
      Add('  Design packages: Borland''s standard ones (' + HostTitle + ' lists none)')
    else
    begin
      Add('  Design packages:');
      for I := 0 to L.Count - 1 do
      begin
        F := L.Names[I];
        Desc := ValueFromIndex(L, I);
        Enabled := Copy(F, 1, 1) <> '-';
        if not Enabled then Delete(F, 1, 1);
        if FileExists(F) then S := FileFacts(F) else S := F + ' (missing)';
        if Enabled then S := 'on   ' + S else S := 'off  ' + S;
        if Desc <> '' then S := S + ' - ' + Desc;
        Add('    ' + S);
      end;
    end;
    ExpertFiles(L);
    if L.Count = 0 then
      Add('  DLL experts: none')
    else
    begin
      Add('  DLL experts:');
      for I := 0 to L.Count - 1 do
        if FileExists(L[I]) then Add('    ' + FileFacts(L[I]))
        else Add('    ' + L[I] + ' (missing)');
    end;
  finally
    L.Free;
  end;
end;

procedure TBugReport.WriteModules;
var
  I: Integer;
  M: TBugModule;
  S: string;
begin
  if FModules.Count = 0 then Exit;
  Heading('Modules in the call stacks');
  for I := 0 to FModules.Count - 1 do
  begin
    M := TBugModule(FModules.Objects[I]);
    if M.FileName = '' then S := M.Note
    else S := FileFacts(M.FileName) + '; ' + M.Note;
    Field(M.Name, S);
  end;
end;

{ a frame of E's call stack, with the source lines around its line }
procedure TBugReport.WriteFrame(E: TBugEntry; const F: TBugFrame);
var
  S, Src: string;
  Lines: TStringList;
  I, First, LastLine: Integer;
  M: TBugModule;
begin
  S := '    ' + FrameText(F.Module, F.Offset, FrameSymbolText(F.Symbol, F.SrcFile, F.Line));
  if F.Stale <> '' then S := S + '  [' + F.Stale + ']'
  else if F.FromMap then S := S + '  [map]';
  Add(S);
  if (F.Line <= 0) or (FOptions.Context < 0) then Exit;
  Src := FindSource(F.SrcFile);
  if Src = '' then Exit;
  Lines := SourceLines(Src);
  if F.Line > Lines.Count then Exit;
  M := Module(F.Module);
  if IsStudio(M) and (E.Version <> '') and (FStudioVersion <> '') and (E.Version <> FStudioVersion) then
    Add(Format('        (logged by %s, %s is of %s: the lines may have moved)', [E.Version, Src, FStudioVersion]))
  else if (M.FileTime <> 0) and (FileTime(Src) > M.FileTime + MapSlack) then
    Add('        (' + Src + ' changed after ' + M.Name + ' was built: the lines may have moved)');
  First := F.Line - FOptions.Context;
  if First < 1 then First := 1;
  LastLine := F.Line + FOptions.Context;
  if LastLine > Lines.Count then LastLine := Lines.Count;
  for I := First to LastLine do
    if I = F.Line then AddFmt('      > %5d  %s', [I, Lines[I - 1]])
    else AddFmt('        %5d  %s', [I, Lines[I - 1]]);
end;

{ the group's different contexts (Versions False) or versions of D6 Studio (True), oldest first,
  "a; b"; an empty one as Empty }
function DistinctText(G: TBugGroup; Versions: Boolean; const Empty: string): string;
var
  Seen: TStringList;
  K: Integer;
  V: string;
begin
  Result := '';
  Seen := TStringList.Create;
  try
    for K := 0 to G.Entries.Count - 1 do
    begin
      if Versions then V := TBugEntry(G.Entries[K]).Version else V := TBugEntry(G.Entries[K]).Context;
      if Seen.IndexOf(V) >= 0 then Continue;
      Seen.Add(V);
      if Result <> '' then Result := Result + '; ';
      if V = '' then Result := Result + Empty else Result := Result + V;
    end;
  finally
    Seen.Free;
  end;
end;

procedure TBugReport.WriteErrors;
var
  I, K: Integer;
  G: TBugGroup;
  E: TBugEntry;
  S: string;
begin
  if FEntries.Count = 0 then
  begin
    Heading('Errors');
    if FileExists(FOptions.LogFile) then Add('  The log holds no error.')
    else Add('  There is no log: ' + ProductTitle + ' has logged no error.');
    Exit;
  end;
  Heading(Format('Errors: %d, %d different (the newest first)', [FEntries.Count, FGroups.Count]));
  for I := 0 to FGroups.Count - 1 do
  begin
    G := TBugGroup(FGroups[I]);
    E := G.Newest;
    Add('');
    if G.Entries.Count = 1 then
      S := 'once, ' + E.TimeText
    else
      S := Format('%d times, %s to %s', [G.Entries.Count, TBugEntry(G.Entries[0]).TimeText, E.TimeText]);
    AddFmt('[%d] %s (%s)', [I + 1, E.ExClass, S]);
    Field('Where', DistinctText(G, False, '(none)'));
    Field('Version', DistinctText(G, True, '(not logged)'));
    if E.Msg = '' then E.Msg := '(none)';
    Field('Message', StringReplace(E.Msg, #13#10, #13#10 + StringOfChar(' ', 21), [rfReplaceAll]));
    if Length(E.Frames) = 0 then
      Add('  (no call stack logged)')
    else
    begin
      Add('  Call stack:');
      for K := 0 to Length(E.Frames) - 1 do WriteFrame(E, E.Frames[K]);
    end;
  end;
end;

procedure TBugReport.WriteLog;
var
  I, K: Integer;
  E: TBugEntry;
begin
  if FEntries.Count = 0 then Exit;
  if FLogged > FEntries.Count then
    Heading(Format('The log (its newest %d entries of %d)', [FEntries.Count, FLogged]))
  else
    Heading('The log');
  for I := 0 to FEntries.Count - 1 do
  begin
    E := TBugEntry(FEntries[I]);
    for K := 0 to E.Raw.Count - 1 do Add(E.Raw[K]);
    Add('');
  end;
end;

procedure TBugReport.Run(out Summary: string);
var
  I, K: Integer;
  E: TBugEntry;
begin
  ReadLog;
  GroupEntries;
  for I := 0 to FEntries.Count - 1 do
  begin
    E := TBugEntry(FEntries[I]);
    for K := 0 to Length(E.Frames) - 1 do Module(E.Frames[K].Module);
  end;
  Resolve;
  Add(ProductTitle + ' - bug report');
  Add(StringOfChar('=', Length(ProductTitle + ' - bug report')));
  Add('');
  Field('Made', FormatDateTime(CrashTimeFormat, Now));
  Field('Log', ExpandFileName(FOptions.LogFile));
  Field('Report it at', RepositoryUrl + '/issues - with this file, and what you did when it happened');
  WriteSystem;
  WriteSettings;
  WriteModules;
  WriteErrors;
  WriteLog;
  WriteFileU(FOptions.OutFile, #$EF#$BB#$BF + FOut.Text);
  if FEntries.Count = 0 then Summary := 'no errors logged'
  else Summary := Format('%d errors, %d different', [FEntries.Count, FGroups.Count]);
  if FLogged > FEntries.Count then Summary := Summary + Format(' (the newest of %d)', [FLogged]);
end;

procedure WriteBugReport(const Options: TBugReportOptions; out Summary: string);
var
  R: TBugReport;
begin
  R := TBugReport.Create(Options);
  try
    R.Run(Summary);
  finally
    R.Free;
  end;
end;

end.