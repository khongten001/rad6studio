{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdSettings;

{ D6 Studio - persistent settings (D6Studio.ini in the folder of D6Studio.exe). }

interface

uses
  SdCompat,
  Types, SysUtils, Classes, Graphics, IniFiles, SdEncoding;

type
  { The values of one kind of options, under Delphi 6's value names (Tools | Import Delphi 6 Settings
    copies Delphi 6's into the settings): a section of the settings, else the default
    the caller gives. Delphi writes every value as a string ("True", "80", "clGray"). }
  TDelphiValues = class
  private
    FIni: TCustomIniFile;
    FSection: string;
  public
    constructor Create(Ini: TCustomIniFile; const Section: string);
    function ReadString(const Name, Default: string): string;
    function ReadBool(const Name: string; Default: Boolean): Boolean;    // True, Yes, 1
    function ReadInteger(const Name: string; Default: Integer): Integer;
    function ReadColor(const Name: string; Default: TColor): TColor;
  end;

  { how a value of an options record is kept: okBool as True / False (Delphi's values), okFlag as
    1 / 0 (TCustomIniFile.WriteBool), okInt a number, okStr text, okColor a colour's name or number }
  TSdOptionKind = (okBool, okFlag, okInt, okStr, okColor);

  { a value of an options record under its key - one table for reading and for writing, so each
    key is written once (OptBool ...: Value is the record's field). Source: which TDelphiValues
    of ReadOptions reads it; another number (-1) or none given: the ini file alone }
  TSdOption = record
    Key: string;
    Kind: TSdOptionKind;
    Value: Pointer;
    Source: Integer;
  end;
  TSdOptions = array of TSdOption;

var
  Settings: TMemIniFile;

function OptBool(const Key: string; var Value: Boolean; Source: Integer = 0): TSdOption;
function OptFlag(const Key: string; var Value: Boolean; Source: Integer = 0): TSdOption;
function OptInt(const Key: string; var Value: Integer; Source: Integer = 0): TSdOption;
function OptStr(const Key: string; var Value: string; Source: Integer = 0): TSdOption;
function OptColor(const Key: string; var Value: TColor; Source: Integer = 0): TSdOption;
procedure AddOptions(var Table: TSdOptions; const Items: array of TSdOption);
{ each value of Table read: by its Source (a TDelphiValues: True, Yes or 1 for a flag), or from
  Section of Ini alone; a value that is not there keeps the one the field has - its default }
procedure ReadOptions(const Table: TSdOptions; Ini: TCustomIniFile; const Section: string;
  const Sources: array of TDelphiValues);
{ ... written into Section of Ini, in the table's order }
procedure WriteOptions(const Table: TSdOptions; Ini: TCustomIniFile; const Section: string);
{ the keys of SrcSection of Src as DstSection of Dst, which loses what it had before (read first: the same section
  of the same file, another case of its name, is copied onto itself) }
procedure CopyIniSection(Src: TCustomIniFile; const SrcSection: string; Dst: TCustomIniFile; const DstSection: string);

procedure LoadSettings;
{ The settings read again from their file, as at the start: what was in memory goes, and SaveSettings
  counts as changed only what is written from now on. For a file written by other code of this
  process (Tools | Import Delphi 6 Settings): without it, the next save would write the values in
  memory over the keys that code added. Save first what must be kept. }
procedure ReloadSettings;
{ Writes what this instance changed into the settings file (see the implementation). Quiet: a
  failure is logged in error.log and gives False - SettingsSaveError says why; the settings stay
  in memory, and the next save tries again. A command of the user that saves reports False. }
function SaveSettings: Boolean;
function SettingsSaveError: string;
{ an ini file in memory written to its file whole and safely (SdFileNames.WriteFileU: the old file
  stays as it was when the write fails); raises EInOutError with the file's name and the reason }
procedure WriteIniFile(Ini: TMemIniFile);
{ an ini file that Delphi 6 reads too (a project's .dof, the default project options, Delphi's
  .dro): read as SdEncoding.SystemFileToIde, written as IdeToSystemFile - safely, as WriteIniFile }
function OpenSystemIniFile(const FileName: string): TMemIniFile;
procedure WriteSystemIniFile(Ini: TMemIniFile);
{ the folder of D6 Studio's settings and its other files of the user (D6Studio.ini, error.log,
  D6Studio.dof, the repository and templates ...), with a trailing backslash: the folder of
  D6Studio.exe - each copy has its own (also one copied into Delphi's Bin: its two files whose
  names Delphi's Bin has as well are D6Studio.dof and D6Studio.msginfo.ini, SdProject /
  SdMsgInfo - Delphi's own are never written); D6S_HOME names another one (the tests) }
function SettingsDir: string;
{ the crash log, error.log in SettingsDir: SdCrashLog's entries, which bugreport.exe reads }
function ErrorLogFile: string;
{ the debug key D6 Studio signs the Android packages it builds with (SdDroidBuild's DebugKey): one for
  the user (android-debug.key in %LOCALAPPDATA%\D6Studio), as Android's debug.keystore is one for the
  user - a device refuses a package another key signed over the app installed on it
  (INSTALL_FAILED_UPDATE_INCOMPATIBLE), so every copy of D6 Studio must sign with the same one. A copy's
  own android-debug.key of before, in SettingsDir, is copied there while it is not made yet. }
function AndroidDebugKeyFile: string;
{ D6 Studio's own registry key of before (HKEY_CURRENT_USER, no leading backslash): Software\D6Studio,
  for the test instance (D6S_HOME) Software\D6Studio\Test - the experts' and Borland's design-time
  windows' settings were kept there; they are Delphi 6's key's now (SdDelphiDir.DelphiRegKey), and
  ShareExpertSettings copies them there once }
function SettingsRegKey: string;
{ the settings experts and Borland's design windows kept under SettingsRegKey copied into Delphi 6's
  key, which they share now: each subkey Delphi 6's lacks - nothing overwritten -, not the lists of
  before (Experts, Wizards, Version Control) nor the test instance's key; then D6Studio.ini's copies
  of what D6 Studio shares now are deleted (the lists, the library, the palette, the variables, the
  Tools menu's migrate.exe of earlier versions); once (D6Studio.ini [Shared] ExpertSettings). Before the packages and
  experts load. }
procedure ShareExpertSettings;
{ the main window's place when it is not maximized ([Layout] Left, Top, Width, Height): where
  it opens, and the monitor of the start-up screen }
function MainWindowRect: TRect;
{ a list of recent entries (File | Reopen's files and projects, IDE Insight's picks): [Section] File0.. newest
  first, at most MaxCount; AddRecent puts FileName first, once (case does not count); RemoveRecent takes it out;
  SetRecent writes List as the whole of it (an empty List clears it) }
procedure AddRecent(const Section, FileName: string; MaxCount: Integer = 10);
procedure RemoveRecent(const Section, FileName: string; MaxCount: Integer = 10);
procedure GetRecent(const Section: string; List: TStrings; MaxCount: Integer = 10);
procedure SetRecent(const Section: string; List: TStrings);
{ a list as Delphi keeps its history lists: Section with Count and Item0 ... (Ini nil: none); written,
  the section holds the list alone }
procedure LoadIniList(Ini: TCustomIniFile; const Section: string; Items: TStrings);
procedure SaveIniList(Ini: TCustomIniFile; const Section: string; Items: TStrings);
{ Delphi's history lists of the option combo boxes: section "HistoryLists\<Name>" with Count and
  Item0.. (newest first) - in the project's .dof or in D6 Studio's settings }
procedure LoadHistory(Ini: TCustomIniFile; const Name: string; Items: TStrings);
procedure AddHistory(Ini: TCustomIniFile; const Name, Value: string);

const
  { the computers of D6 Studio Remote Debugger reached before (Run on a remote machine, Attach to Process), the
    last first }
  RemoteMachinesHistory = 'hlRemoteMachines';
{ ... a whole list written (newest first) }
procedure SaveHistory(Ini: TCustomIniFile; const Name: string; Items: TStrings);
{ Value as the newest entry of a list of recent values: once (case does not count), at most
  MaxCount entries; an empty Value changes nothing }
procedure PushHistory(Items: TStrings; const Value: string; MaxCount: Integer = 20);
{ a colour written as text (clWindow, $00FF0000, a number); Default when the text is none - a
  damaged value of the settings must not stop the start }
function ColorFromText(const S: string; Default: TColor): TColor;
{ The encoding of a file that is not open: the one remembered for it in [Encodings] - the user's
  choice (Reopen with Encoding, Convert to Encoding) -, else the one its bytes tell
  (DetectEncoding). Text below is editor text. }
function FileEncoding(const FileName, Bytes: string): TSdEncoding;
function RememberedEncoding(const FileName: string; var E: TSdEncoding): Boolean;
procedure RememberFileEncoding(const FileName: string; const E: TSdEncoding);
{ a package that only extends Borland's IDE itself and cannot work in another host (its file
  name decides) }
function IsSkippedPackage(const FileName: string): Boolean;
{ the design packages Delphi 6 has installed - D6 Studio shares its list -, in its order, without
  Borland's IDE's own (IsSkippedPackage): "file=description" (DelphiRegKey's Known Packages), the
  file's $(DELPHI) expanded, a leading '-' when it is disabled (Disabled Packages); False when
  Delphi 6 has no such list (D6 Studio then starts with Borland's standard packages) }
function SettingsPackages(Names: TStrings): Boolean;
{ D6 Studio's packages written into Delphi 6's list: Entries as SettingsPackages gives them (each
  package with its state and description), Removed the files taken out of the list. Every other
  package of Delphi 6's list - Borland's IDE's own, one installed in Delphi 6 meanwhile - stays as
  it is, and so do its places and the names Delphi 6 wrote; a new package is added at the end }
procedure WritePackages(Entries, Removed: TStrings);
{ what a design package is called: Stored (the description a package list keeps) unless it is empty
  or Delphi's "(Untitled)", else the package's own DESCRIPTION, else its file name without the
  extension }
function PackageDescription(const FileName, Stored: string): string;
{ the experts' DLLs Delphi 6 loads - D6 Studio shares its list: Wizards, then Experts of
  DelphiRegKey (any value name, the file as its value; each DLL may have either entry point);
  $(DELPHI) expanded, each file once; not Disabled Experts }
procedure ExpertFiles(Files: TStrings);

const
  { the flags of an entry of ReadExpertList (its Objects) }
  ExpertEnabled = 1;      // loaded at the start (Wizards or Experts), else kept in Disabled Experts
  ExpertWizard = 2;       // ... of Wizards

{ the DLL experts of DelphiRegKey as its keys list them - Wizards, then Experts (the order they load
  in), then Disabled Experts (D6 Studio's, beside Delphi 6's Disabled Packages: the ones that do not
  load) -, as "name=file" lines, the file as written there, the flags above as Objects }
procedure ReadExpertList(List: TStrings);
{ ... written back: each key made exactly the list's entries of it, in the list's order - an enabled
  one into Wizards when it came from there (ExpertWizard), else into Experts; one not enabled into
  Disabled Experts, unchanged. A key that is not there is made only for entries }
procedure WriteExpertList(List: TStrings);

implementation

uses
  Windows, WindowsEx, Registry, SdTarget, SdFileNames, SdCrashLog, SdDelphiDir, SdDiag;

const
  EncodingSection = 'Encodings';   // <file name, lower case>=<encoding> chosen by the user (EncodingKey)

{ ---------------------------------------------------------------- TDelphiValues }

constructor TDelphiValues.Create(Ini: TCustomIniFile; const Section: string);
begin
  inherited Create;
  FIni := Ini;
  FSection := Section;
end;

{ a key that is there answers its value, also an empty one }
function TDelphiValues.ReadString(const Name, Default: string): string;
begin
  if FIni <> nil then Result := FIni.ReadString(FSection, Name, Default) else Result := Default;
end;

function TDelphiValues.ReadBool(const Name: string; Default: Boolean): Boolean;
var
  T: string;
begin
  T := ReadString(Name, '');
  if T = '' then Result := Default
  else Result := SameText(T, 'True') or SameText(T, 'Yes') or (T = '1');
end;

function TDelphiValues.ReadInteger(const Name: string; Default: Integer): Integer;
begin
  Result := StrToIntDef(ReadString(Name, ''), Default);
end;

function TDelphiValues.ReadColor(const Name: string; Default: TColor): TColor;
var
  T: string;
begin
  T := ReadString(Name, '');
  Result := ColorFromText(T, Default);
end;

{ ---------------------------------------------------------------- option tables }

function NewOption(const Key: string; Kind: TSdOptionKind; Value: Pointer; Source: Integer): TSdOption;
begin
  Result.Key := Key;
  Result.Kind := Kind;
  Result.Value := Value;
  Result.Source := Source;
end;

function OptBool(const Key: string; var Value: Boolean; Source: Integer): TSdOption;
begin
  Result := NewOption(Key, okBool, @Value, Source);
end;

function OptFlag(const Key: string; var Value: Boolean; Source: Integer): TSdOption;
begin
  Result := NewOption(Key, okFlag, @Value, Source);
end;

function OptInt(const Key: string; var Value: Integer; Source: Integer): TSdOption;
begin
  Result := NewOption(Key, okInt, @Value, Source);
end;

function OptStr(const Key: string; var Value: string; Source: Integer): TSdOption;
begin
  Result := NewOption(Key, okStr, @Value, Source);
end;

function OptColor(const Key: string; var Value: TColor; Source: Integer): TSdOption;
begin
  Result := NewOption(Key, okColor, @Value, Source);
end;

procedure AddOptions(var Table: TSdOptions; const Items: array of TSdOption);
var
  I, N: Integer;
begin
  N := Length(Table);
  SetLength(Table, N + Length(Items));
  for I := 0 to High(Items) do Table[N + I] := Items[I];
end;

procedure ReadOptions(const Table: TSdOptions; Ini: TCustomIniFile; const Section: string;
  const Sources: array of TDelphiValues);
var
  I: Integer;
  S: TDelphiValues;
  T: string;
begin
  for I := 0 to High(Table) do
    with Table[I] do
    begin
      if (Source >= 0) and (Source <= High(Sources)) then S := Sources[Source] else S := nil;
      if S <> nil then
        case Kind of
          okBool, okFlag: PBoolean(Value)^ := S.ReadBool(Key, PBoolean(Value)^);
          okInt: PInteger(Value)^ := S.ReadInteger(Key, PInteger(Value)^);
          okStr: PString(Value)^ := S.ReadString(Key, PString(Value)^);
          okColor: PColor(Value)^ := S.ReadColor(Key, PColor(Value)^);
        end
      else
        case Kind of
          okBool:
            begin
              T := Ini.ReadString(Section, Key, '');
              if T <> '' then PBoolean(Value)^ := SameText(T, 'True') or SameText(T, 'Yes') or (T = '1');
            end;
          okFlag: PBoolean(Value)^ := Ini.ReadBool(Section, Key, PBoolean(Value)^);
          okInt: PInteger(Value)^ := Ini.ReadInteger(Section, Key, PInteger(Value)^);
          okStr: PString(Value)^ := Ini.ReadString(Section, Key, PString(Value)^);
          okColor: PColor(Value)^ := ColorFromText(Ini.ReadString(Section, Key, ''), PColor(Value)^);
        end;
    end;
end;

procedure WriteOptions(const Table: TSdOptions; Ini: TCustomIniFile; const Section: string);
const
  BoolTexts: array[Boolean] of string = ('False', 'True');
var
  I: Integer;
begin
  for I := 0 to High(Table) do
    with Table[I] do
      case Kind of
        okBool: Ini.WriteString(Section, Key, BoolTexts[PBoolean(Value)^]);
        okFlag: Ini.WriteBool(Section, Key, PBoolean(Value)^);
        okInt: Ini.WriteInteger(Section, Key, PInteger(Value)^);
        okStr: Ini.WriteString(Section, Key, PString(Value)^);
        okColor: Ini.WriteString(Section, Key, ColorToString(PColor(Value)^));
      end;
end;

procedure CopyIniSection(Src: TCustomIniFile; const SrcSection: string; Dst: TCustomIniFile; const DstSection: string);
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    Src.ReadSectionValues(SrcSection, L);
    Dst.EraseSection(DstSection);
    for I := 0 to L.Count - 1 do Dst.WriteString(DstSection, L.Names[I], ValueFromIndex(L, I));
  finally
    L.Free;
  end;
end;

procedure WriteIniFile(Ini: TMemIniFile);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    Ini.GetStrings(L);
    WriteFileU(Ini.FileName, L.Text);
  finally
    L.Free;
  end;
end;

function OpenSystemIniFile(const FileName: string): TMemIniFile;
var
  L: TStringList;
begin
  Result := TMemIniFile.Create('');
  Result.Rename(FileName, False);
  if not FileExistsU(FileName) then Exit;
  L := TStringList.Create;
  try
    L.Text := SystemFileToIde(ReadFileU(FileName));
    Result.SetStrings(L);
  finally
    L.Free;
  end;
end;

procedure WriteSystemIniFile(Ini: TMemIniFile);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    Ini.GetStrings(L);
    WriteFileU(Ini.FileName, IdeToSystemFile(L.Text));
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- the settings }

function ColorFromText(const S: string; Default: TColor): TColor;
begin
  Result := Default;
  if Trim(S) <> '' then
    try
      Result := StringToColor(Trim(S));
    except
      Result := Default;
    end;
end;

procedure PushHistory(Items: TStrings; const Value: string; MaxCount: Integer = 20);
var
  I: Integer;
begin
  if Trim(Value) = '' then Exit;
  for I := Items.Count - 1 downto 0 do
    if SameText(Items[I], Value) then Items.Delete(I);
  Items.Insert(0, Value);
  while Items.Count > MaxCount do Items.Delete(Items.Count - 1);
end;

procedure LoadIniList(Ini: TCustomIniFile; const Section: string; Items: TStrings);
var
  I, N: Integer;
begin
  Items.Clear;
  if Ini = nil then Exit;
  N := Ini.ReadInteger(Section, 'Count', 0);
  for I := 0 to N - 1 do Items.Add(Ini.ReadString(Section, 'Item' + IntToStr(I), ''));
end;

procedure SaveIniList(Ini: TCustomIniFile; const Section: string; Items: TStrings);
var
  I: Integer;
begin
  if Ini = nil then Exit;
  Ini.EraseSection(Section);
  Ini.WriteInteger(Section, 'Count', Items.Count);
  for I := 0 to Items.Count - 1 do Ini.WriteString(Section, 'Item' + IntToStr(I), Items[I]);
end;

procedure LoadHistory(Ini: TCustomIniFile; const Name: string; Items: TStrings);
begin
  LoadIniList(Ini, 'HistoryLists\' + Name, Items);
end;

procedure SaveHistory(Ini: TCustomIniFile; const Name: string; Items: TStrings);
begin
  SaveIniList(Ini, 'HistoryLists\' + Name, Items);
end;

procedure AddHistory(Ini: TCustomIniFile; const Name, Value: string);
var
  L: TStringList;
begin
  if (Ini = nil) or (Trim(Value) = '') then Exit;
  L := TStringList.Create;
  try
    LoadHistory(Ini, Name, L);
    PushHistory(L, Value);
    SaveHistory(Ini, Name, L);
  finally
    L.Free;
  end;
end;

function SettingsDir: string;
begin
  { D6S_HOME redirects the settings (used by the automated UI tests) }
  Result := GetEnvironmentVariable('D6S_HOME');
  if Result <> '' then
  begin
    Result := IncludeTrailingPathDelimiter(Result);
    Exit;
  end;
  { the folder of the EXE, not %APPDATA%\D6Studio: there every copy of D6 Studio used that one
    file, and a copy whose $(DELPHI) is another folder found none of the packages of this one's
    list }
  Result := ExtractFilePath(ParamStr(0));
end;

function ErrorLogFile: string;
begin
  Result := SettingsDir + 'error.log';
end;

{ one key for the user: a copy of D6 Studio installed in another folder (or before, in ANOTHER one)
  signs its packages with the same key, so they install over the app the other one built and keep its
  data - the device refuses another key's package (INSTALL_FAILED_UPDATE_INCOMPATIBLE).
  Since 2.1 it is %LOCALAPPDATA%\D6Studio\Android\debug.key, where SdBuildRun's AndroidDebugKey keeps it
  (shared with d6build and with D6 Studio); the keys of earlier versions - this repository's own in
  %LOCALAPPDATA%\D6Studio\android-debug.key, and the settings folder's - move there. }
function AndroidDebugKeyFile: string;
var
  D, Old: string;
  Olds: array[0..1] of string;
  I: Integer;
begin
  D := GetEnvironmentVariable('LOCALAPPDATA');
  if D = '' then
  begin
    { no %LOCALAPPDATA%: as it was, a key per copy of D6 Studio }
    Result := SettingsDir + 'android-debug.key';
    Exit;
  end;
  Result := IncludeTrailingPathDelimiter(D) + 'D6Studio\Android\debug.key';
  Olds[0] := IncludeTrailingPathDelimiter(D) + 'D6Studio\android-debug.key';
  Olds[1] := SettingsDir + 'android-debug.key';
  { the key of before (if that one is the first made): kept, its packages install over the ones it
    built; the copy there is what D6 Studio made - a debug key, no secret }
  if FileExists(Result) then Exit;
  for I := Low(Olds) to High(Olds) do
    if FileExists(Olds[I]) then
    begin
      ForceDirectories(ExtractFilePath(Result));
      WriteFileU(Result, ReadFileU(Olds[I]));
      Exit;
    end;
end;

{ SdDiag.ReportCaughtError's entries of error.log: an exception with the stack where it was raised, a text
  with the stack where it was reported }
procedure LogReportedError(const Context, Text: string; E: TObject);
begin
  if E is Exception then
    LogException(Exception(E), Context, ErrorLogFile)
  else
    try
      if E <> nil then raise Exception.Create(E.ClassName) else raise Exception.Create(Text);
    except
      on X: Exception do LogException(X, Context, ErrorLogFile);
    end;
end;
function SettingsRegKey: string;
begin
  Result := 'Software\D6Studio';
  if GetEnvironmentVariable('D6S_HOME') <> '' then Result := Result + '\Test';
end;

{ what D6Studio.ini kept of the settings D6 Studio shares with Delphi 6 now, deleted: the package
  list (the Add dialog's folder stays), the DLL experts, the version control manager, the palette,
  the environment variables, the library's folders, and the Tools menu's entry of migrate.exe
  (Tools | Import Delphi 6 Settings took its place) - the entries after it renumbered }
procedure DropOldLists;
const
  OldSections: array[0..4] of string = ('Experts', 'Wizards', 'Version Control', 'Palette', 'Environment Variables');
  OldLibraryKeys: array[0..3] of string = ('LibraryPath', 'BplOutputDir', 'DcpOutputDir', 'BrowsingPath');
  Transfer = 'Transfer';
var
  I, N, K, Count: Integer;
  Keys, Kept: TStringList;
  Name, Index: string;
begin
  for I := Low(OldSections) to High(OldSections) do Settings.EraseSection(OldSections[I]);
  for I := Low(OldLibraryKeys) to High(OldLibraryKeys) do Settings.DeleteKey('Environment', OldLibraryKeys[I]);
  Keys := TStringList.Create;
  Kept := TStringList.Create;
  try
    Settings.ReadSection('Design Packages', Keys);
    for I := 0 to Keys.Count - 1 do
      if not SameText(Keys[I], 'LastDir') then Settings.DeleteKey('Design Packages', Keys[I]);
    { the Tools menu: <Name><index> keys; an entry whose program is migrate.exe left out }
    Count := Settings.ReadInteger(Transfer, 'Count', 0);
    Settings.ReadSectionValues(Transfer, Keys);
    N := 0;
    for I := 0 to Count - 1 do
    begin
      if SameText(ExtractFileName(Settings.ReadString(Transfer, 'Path' + IntToStr(I), '')), 'migrate.exe') then
        Continue;
      Index := IntToStr(I);
      for K := 0 to Keys.Count - 1 do
      begin
        Name := Keys.Names[K];
        if (Length(Name) > Length(Index)) and (Copy(Name, Length(Name) - Length(Index) + 1, MaxInt) = Index) and
          not (Name[Length(Name) - Length(Index)] in ['0'..'9']) then
          Kept.Add(Copy(Name, 1, Length(Name) - Length(Index)) + IntToStr(N) + '=' + ValueFromIndex(Keys, K));
      end;
      Inc(N);
    end;
    if N < Count then
    begin
      Settings.EraseSection(Transfer);
      Settings.WriteInteger(Transfer, 'Count', N);
      for I := 0 to Kept.Count - 1 do Settings.WriteString(Transfer, Kept.Names[I], ValueFromIndex(Kept, I));
    end;
  finally
    Kept.Free;
    Keys.Free;
  end;
end;

procedure ShareExpertSettings;
const
  SharedSection = 'Shared';
  { the subkeys not copied: the lists of before (Delphi 6's are used), the test instance's key }
  NotCopied = '|experts|wizards|version control|test|';
var
  Src, Dst: TRegistry;
  Subs: TStringList;
  I: Integer;
  Ok: Boolean;
begin
  if (Settings = nil) or Settings.ReadBool(SharedSection, 'ExpertSettings', False) then Exit;
  Ok := True;
  Src := TRegistry.Create(KEY_READ);
  Dst := TRegistry.Create;
  Subs := TStringList.Create;
  try
    try
      Src.RootKey := HKEY_CURRENT_USER;
      Dst.RootKey := HKEY_CURRENT_USER;
      if Src.OpenKeyReadOnly(SettingsRegKey) then
      begin
        Src.GetKeyNames(Subs);
        Src.CloseKey;
      end;
      for I := 0 to Subs.Count - 1 do
      begin
        if (Pos('|' + LowerCase(Subs[I]) + '|', NotCopied) > 0) or
          Dst.KeyExists('\' + DelphiRegKey + '\' + Subs[I]) then Continue;
        { the subkey with its values and its own subkeys (RegCopyTree: Windows Vista and later) }
        if Src.OpenKeyReadOnly('\' + SettingsRegKey + '\' + Subs[I]) and
          Dst.OpenKey('\' + DelphiRegKey + '\' + Subs[I], True) then
        begin
          if RegCopyTree(Src.CurrentKey, nil, Dst.CurrentKey) <> ERROR_SUCCESS then Ok := False;
        end
        else Ok := False;
        Src.CloseKey;
        Dst.CloseKey;
      end;
    except
      on E: Exception do
      begin
        LogException(E, 'the experts'' settings copied into Delphi 6''s key', ErrorLogFile);
        Ok := False;
      end;
    end;
  finally
    Subs.Free;
    Dst.Free;
    Src.Free;
  end;
  if not Ok then
  begin
    LogMessage('the experts'' settings copied into Delphi 6''s key', 'a key could not be copied: tried again at the next start',
      ErrorLogFile);
    Exit;
  end;
  DropOldLists;
  Settings.WriteBool(SharedSection, 'ExpertSettings', True);
  SaveSettings;
end;

function MainWindowRect: TRect;
begin
  Result.Left := Settings.ReadInteger('Layout', 'Left', 20);
  Result.Top := Settings.ReadInteger('Layout', 'Top', 20);
  Result.Right := Result.Left + Settings.ReadInteger('Layout', 'Width', 1280);
  Result.Bottom := Result.Top + Settings.ReadInteger('Layout', 'Height', 700);
end;

var
  Loaded: TMemIniFile;     // the settings as they were read (or last saved)
  SaveError: string;       // why the last save failed ('' after one that worked)

procedure CopySettings(From, Into: TMemIniFile);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    From.GetStrings(L);
    Into.SetStrings(L);
  finally
    L.Free;
  end;
end;

function SettingsSaveError: string;
begin
  Result := SaveError;
end;

procedure LoadSettings;
begin
  if Settings <> nil then Exit;
  ForceDirectories(SettingsDir);
  Settings := TMemIniFile.Create(SettingsDir + 'D6Studio.ini');
  Loaded := TMemIniFile.Create('');
  CopySettings(Settings, Loaded);
end;

procedure ReloadSettings;
begin
  if Settings = nil then Exit;
  Settings.Rename(Settings.FileName, True);
  CopySettings(Settings, Loaded);
end;

{ Several D6 Studios may run at once, and each writes its settings when it closes: the last one
  put back what it had read at its start over what the others had changed meanwhile (a font
  chosen in one was lost when a D6 Studio started earlier closed after it). The file is therefore read again and gets only what this
  instance changed: the keys it wrote with another value, the keys and sections that went. A
  failure (a read-only file, a full disk) is not swallowed: it goes to error.log and the caller
  gets False. }
function SaveSettings: Boolean;
var
  Disk: TMemIniFile;
  Secs, Keys: TStringList;
  I, J: Integer;
  V: string;
begin
  Result := True;
  if Settings = nil then Exit;
  try
    Disk := TMemIniFile.Create(Settings.FileName);
    Secs := TStringList.Create;
    Keys := TStringList.Create;
    try
      { a key that is there answers its value, one that is not the default #1 (no value holds it):
        ValueExists would read the names of the whole section for each key }
      Loaded.ReadSections(Secs);
      for I := 0 to Secs.Count - 1 do
        if not Settings.SectionExists(Secs[I]) then
          Disk.EraseSection(Secs[I])
        else
        begin
          Loaded.ReadSection(Secs[I], Keys);
          for J := 0 to Keys.Count - 1 do
            if Settings.ReadString(Secs[I], Keys[J], #1) = #1 then Disk.DeleteKey(Secs[I], Keys[J]);
        end;
      Settings.ReadSections(Secs);
      for I := 0 to Secs.Count - 1 do
      begin
        Settings.ReadSection(Secs[I], Keys);
        for J := 0 to Keys.Count - 1 do
        begin
          V := Settings.ReadString(Secs[I], Keys[J], '');
          if Loaded.ReadString(Secs[I], Keys[J], #1) <> V then Disk.WriteString(Secs[I], Keys[J], V);
        end;
      end;
      WriteIniFile(Disk);
      CopySettings(Settings, Loaded);
      SaveError := '';
    finally
      Keys.Free;
      Secs.Free;
      Disk.Free;
    end;
  except
    on E: Exception do
    begin
      Result := False;
      SaveError := E.Message;
      LogException(E, 'saving the settings', ErrorLogFile);
    end;
  end;
end;

procedure GetRecent(const Section: string; List: TStrings; MaxCount: Integer = 10);
var
  I: Integer;
  S: string;
begin
  List.Clear;
  if Settings = nil then Exit;
  for I := 0 to MaxCount - 1 do
  begin
    S := Settings.ReadString(Section, 'File' + IntToStr(I), '');
    if S <> '' then List.Add(S);
  end;
end;

procedure SetRecent(const Section: string; List: TStrings);
var
  I: Integer;
begin
  if Settings = nil then Exit;
  Settings.EraseSection(Section);
  for I := 0 to List.Count - 1 do
    Settings.WriteString(Section, 'File' + IntToStr(I), List[I]);
end;

procedure AddRecent(const Section, FileName: string; MaxCount: Integer = 10);
var
  L: TStringList;
begin
  if Settings = nil then Exit;
  L := TStringList.Create;
  try
    GetRecent(Section, L, MaxCount);
    PushHistory(L, FileName, MaxCount);
    SetRecent(Section, L);
  finally
    L.Free;
  end;
end;

procedure RemoveRecent(const Section, FileName: string; MaxCount: Integer = 10);
var
  L: TStringList;
  I: Integer;
  Found: Boolean;
begin
  if Settings = nil then Exit;
  L := TStringList.Create;
  try
    GetRecent(Section, L, MaxCount);
    Found := False;
    for I := L.Count - 1 downto 0 do
      if SameText(L[I], FileName) then
      begin
        L.Delete(I);
        Found := True;
      end;
    if Found then SetRecent(Section, L);
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- encodings of files }

{ the key of a file in [Encodings]: an INI key ends at its first '=' - one in the path is written
  as '|', which no Windows file name has (the key would never be found again otherwise, and every
  choice would add a line) }
function EncodingKey(const FileName: string): string;
begin
  Result := StringReplace(LowerCase(ExpandPathU(FileName)), '=', '|', [rfReplaceAll]);
end;

function RememberedEncoding(const FileName: string; var E: TSdEncoding): Boolean;
begin
  Result := (Settings <> nil) and
    EncodingFromSetting(Settings.ReadString(EncodingSection, EncodingKey(FileName), ''), E);
end;

procedure RememberFileEncoding(const FileName: string; const E: TSdEncoding);
begin
  if Settings <> nil then Settings.WriteString(EncodingSection, EncodingKey(FileName), EncodingToSetting(E));
end;

function FileEncoding(const FileName, Bytes: string): TSdEncoding;
begin
  if not RememberedEncoding(FileName, Result) then Result := DetectEncoding(Bytes);
end;

const
  { the keys of Delphi 6's package list (name: the file, value: the description) }
  KnownPackagesKey = 'Known Packages';
  DisabledPackagesKey = 'Disabled Packages';
  { packages that only extend Borland's IDE itself: its editor's script and Emacs bindings, the
    diagram view, the SQL Explorer, the Translation Environment (its translators call the IDE
    core, which a host does not have), and the copies of others Borland's IDE keeps for itself }
  SkipPackages: array[0..6] of string = (
    'dclsmpedit' + DelphiLibSuffix, 'dclemacsedit' + DelphiLibSuffix,
    'designdgm' + DelphiLibSuffix, 'dbx' + DelphiLibSuffix, 'dclite' + DelphiLibSuffix,
    'dcldbx' + DelphiLibSuffix + 'x', 'dclocx' + DelphiLibSuffix + 'x');

function IsSkippedPackage(const FileName: string): Boolean;
var
  Base: string;
  J: Integer;
begin
  Base := LowerCase(ChangeFileExt(ExtractFileName(FileName), ''));
  for J := Low(SkipPackages) to High(SkipPackages) do
    if Base = SkipPackages[J] then
    begin
      Result := True;
      Exit;
    end;
  Result := False;
end;

{ the index in List of the line of the file FileName (expanded, any case): lines "file=..." or
  a file alone, a file in Delphi 6's form ($(DELPHI)\...); -1 none }
function IndexOfPackage(List: TStrings; const FileName: string): Integer;
var
  F: string;
begin
  for Result := 0 to List.Count - 1 do
  begin
    F := List.Names[Result];
    if F = '' then F := List[Result];
    if SameText(ExpandDelphiMacros(F), FileName) then Exit;
  end;
  Result := -1;
end;

function SettingsPackages(Names: TStrings): Boolean;
var
  Known, Disabled: TStringList;
  I: Integer;
  F: string;
begin
  Names.Clear;
  Known := TStringList.Create;
  Disabled := TStringList.Create;
  try
    Result := ReadDelphiValues(KnownPackagesKey, Known);
    if not Result then Exit;
    ReadDelphiValues(DisabledPackagesKey, Disabled);
    for I := 0 to Known.Count - 1 do
    begin
      F := ExpandDelphiMacros(Known.Names[I]);
      if (F = '') or IsSkippedPackage(F) then Continue;
      F := F + '=' + PackageDescription(F, ValueFromIndex(Known, I));
      if IndexOfPackage(Disabled, ExpandDelphiMacros(Known.Names[I])) >= 0 then F := '-' + F;
      Names.Add(F);
    end;
  finally
    Disabled.Free;
    Known.Free;
  end;
end;

procedure WritePackages(Entries, Removed: TStrings);
var
  Known, Disabled, NewKnown, NewDisabled, Files, Used: TStringList;
  I, K: Integer;
  F: string;
begin
  Known := TStringList.Create;
  Disabled := TStringList.Create;
  NewKnown := TStringList.Create;
  NewDisabled := TStringList.Create;
  Files := TStringList.Create;      // the entries' files, "file=description", in Entries' order
  Used := TStringList.Create;       // the name each entry is written under (Delphi 6's, else the file)
  try
    for I := 0 to Entries.Count - 1 do
    begin
      F := Entries[I];
      if Copy(F, 1, 1) = '-' then Delete(F, 1, 1);
      Files.Add(F);
      Used.Add('');
    end;
    ReadDelphiValues(KnownPackagesKey, Known);
    ReadDelphiValues(DisabledPackagesKey, Disabled);
    { Delphi 6's list in its order: the entries' descriptions taken, the removed ones left out }
    for I := 0 to Known.Count - 1 do
    begin
      F := ExpandDelphiMacros(Known.Names[I]);
      if IndexOfPackage(Removed, F) >= 0 then Continue;
      K := IndexOfPackage(Files, F);
      if K < 0 then NewKnown.Add(Known[I])
      else if Used[K] = '' then
      begin
        Used[K] := Known.Names[I];
        NewKnown.Add(Known.Names[I] + '=' + ValueFromIndex(Files, K));
      end;
    end;
    { the new ones at the end }
    for K := 0 to Files.Count - 1 do
      if Used[K] = '' then
      begin
        Used[K] := Files.Names[K];
        NewKnown.Add(Files[K]);
      end;
    { disabled: the entries' state; the others of Delphi 6's list as they were }
    for I := 0 to Disabled.Count - 1 do
    begin
      F := ExpandDelphiMacros(Disabled.Names[I]);
      if (IndexOfPackage(Removed, F) < 0) and (IndexOfPackage(Files, F) < 0) then NewDisabled.Add(Disabled[I]);
    end;
    for K := 0 to Entries.Count - 1 do
      if Copy(Entries[K], 1, 1) = '-' then NewDisabled.Add(Used[K] + '=' + ValueFromIndex(Files, K));
    WriteDelphiValues(KnownPackagesKey, NewKnown);
    WriteDelphiValues(DisabledPackagesKey, NewDisabled);
  finally
    Used.Free;
    Files.Free;
    NewDisabled.Free;
    NewKnown.Free;
    Disabled.Free;
    Known.Free;
  end;
end;

function PackageDescription(const FileName, Stored: string): string;
begin
  Result := Trim(Stored);
  if (Result <> '') and not SameText(Result, '(Untitled)') then Exit;
  Result := '';
  if FileExists(FileName) then
    try
      Result := Trim(GetPackageDescription(PChar(FileName)));
    except
      Result := '';
    end;
  if Result = '' then Result := ChangeFileExt(ExtractFileName(FileName), '');
end;

const
  { Delphi 6's keys of the DLL experts, in the order they load; D6 Studio's of the disabled ones }
  ExpertKeys: array[0..2] of string = ('Wizards', 'Experts', 'Disabled Experts');
  ExpertKeyFlags: array[0..2] of Integer = (ExpertEnabled or ExpertWizard, ExpertEnabled, 0);

procedure ExpertFiles(Files: TStrings);
var
  L: TStringList;
  I: Integer;
  F: string;
begin
  Files.Clear;
  L := TStringList.Create;
  try
    ReadExpertList(L);
    for I := 0 to L.Count - 1 do
    begin
      F := ExpandDelphiMacros(ValueFromIndex(L, I));
      if (Integer(L.Objects[I]) and ExpertEnabled <> 0) and (F <> '') and (Files.IndexOf(F) < 0) then Files.Add(F);
    end;
  finally
    L.Free;
  end;
end;

procedure ReadExpertList(List: TStrings);
var
  Values: TStringList;
  I, K: Integer;
begin
  List.Clear;
  Values := TStringList.Create;
  try
    for K := Low(ExpertKeys) to High(ExpertKeys) do
    begin
      ReadDelphiValues(ExpertKeys[K], Values);
      for I := 0 to Values.Count - 1 do List.AddObject(Values[I], TObject(ExpertKeyFlags[K]));
    end;
  finally
    Values.Free;
  end;
end;

procedure WriteExpertList(List: TStrings);
var
  Lists: array[0..2] of TStringList;
  I, K, F: Integer;
begin
  for K := Low(Lists) to High(Lists) do Lists[K] := TStringList.Create;
  try
    for I := 0 to List.Count - 1 do
    begin
      F := Integer(List.Objects[I]);
      if F and ExpertEnabled = 0 then K := 2
      else if F and ExpertWizard <> 0 then K := 0
      else K := 1;
      Lists[K].Add(List[I]);
    end;
    for K := Low(Lists) to High(Lists) do
      if (Lists[K].Count > 0) or DelphiKeyExists(ExpertKeys[K]) then WriteDelphiValues(ExpertKeys[K], Lists[K]);
  finally
    for K := Low(Lists) to High(Lists) do Lists[K].Free;
  end;
end;

initialization
  ErrorReportProc := LogReportedError;

finalization
  FreeAndNil(Settings);
  FreeAndNil(Loaded);

end.