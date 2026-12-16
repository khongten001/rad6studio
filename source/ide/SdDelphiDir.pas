{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdDelphiDir;

{ D6 Studio - where Delphi 6's files are: one lookup for every part of the IDE that reads them
  (the compiler, the packages, the library and its sources, the repository, the images of
  Delphi's commands, the default project icon ...).

  D6 Studio runs with an installed Delphi 6 (its Lib and Bin may hold the modernized RTL/VCL):
  Delphi's files are that installation's - its folder is RootDir of Delphi's registry key, its
  Bin a folder of its own. Where D6Studio.exe lies does not matter (bin\, or copied into
  Delphi's Bin). }

interface

uses SdTarget,
  SdCompat,
  Classes;

{ the folder of Delphi's files with a trailing backslash: the installed Delphi 6's folder,
  RootDir of Software\Borland\Delphi\7.0 - the user's key first, then the machine's -, else its
  default folder; the environment variable D6S_DELPHI names another one. $(DELPHI) of Delphi's
  paths is this folder. Looked up once. }
function DelphiRoot: string;

{ the folder of the files Delphi 6 keeps in its Bin, with a trailing backslash: DelphiRoot + 'Bin\' }
function DelphiBin: string;

{ the folder of Delphi 6's CLX sources (QForms, QControls, Qt ...), with a trailing backslash: DelphiRoot +
  'Source\Clx\' }
function DelphiClxDir: string;

{ the folder of a Delphi 6 installed beside this build - the Delphi IDE's own registry key, which a
  C++Builder build (RAD6) does not look at for DelphiRoot - with a trailing backslash; '' when
  there is none. Its Bin holds Delphi's sample components, for the Delphi projects opened here. }
function InstalledDelphi6: string;

{ S with $(DELPHI) and $(BDS) (any case) replaced by DelphiRoot without its trailing backslash }
function ExpandDelphiMacros(const S: string): string;

{ a file or folder under DelphiRoot as $(DELPHI)\..., any other as it is: the lists D6 Studio
  writes (the installed packages, its repository) stay right when its folder is moved }
function CollapseDelphiMacros(const FileName: string): string;

{ a folder list (Path: folders separated by ';') names Dir, with or without its trailing backslash,
  in any case }
function PathHasDir(const Path, Dir: string): Boolean;
{ Dir at the end of D6 Studio's PATH unless it is there already ('' nothing): the programs and packages it loads and
  starts find their DLLs there }
procedure AddToPath(const Dir: string);

{ Delphi 6's registry key under HKEY_CURRENT_USER, without a leading backslash: the settings D6
  Studio shares with Delphi 6's IDE live there - the design packages, the DLL experts, the library,
  the environment variables, the palette, the experts' own settings. Software\Borland\Delphi\7.0;
  the environment variable D6S_DELPHIKEY names another key in its layout (the test instance's copy,
  as Delphi 6's own -r switch would) }
function DelphiRegKey: string;

{ the folder of the files D6 Studio shares with Delphi 6's IDE (delphi32.dci, delphi32.dro,
  delphi.dct, delphi32.dmt), with a trailing backslash: DelphiBin; the environment variable
  D6S_DELPHIFILES names another one (the test instance's copies) }
function DelphiSharedDir: string;

{ DelphiRegKey\SubKey ('' the key itself) is there }
function DelphiKeyExists(const SubKey: string): Boolean;

{ the names of the subkeys of DelphiRegKey\SubKey (none: an empty list) }
procedure DelphiSubKeys(const SubKey: string; List: TStrings);

{ the values of DelphiRegKey\SubKey ('' the key itself) as name=value lines, in the key's order - a
  string as it is, a number in decimal; False when the key is not there (List then empty) }
function ReadDelphiValues(const SubKey: string; List: TStrings): Boolean;

{ the values of DelphiRegKey\SubKey made List's name=value lines, in its order: the key is made when
  it is not there, its other values are deleted; False when it cannot be written }
function WriteDelphiValues(const SubKey: string; List: TStrings): Boolean;

{ one value of DelphiRegKey\SubKey as text (a string as it is, a number in decimal); False when it or
  its key is not there, or it is binary }
function FindDelphiValue(const SubKey, Name: string; var Value: string): Boolean;

{ ... Default when it is not there }
function ReadDelphiValue(const SubKey, Name, Default: string): string;

{ one value of DelphiRegKey\SubKey written (the key made when it is not there); False when it cannot be }
function WriteDelphiValue(const SubKey, Name, Value: string): Boolean;

implementation

uses
  Windows, Registry, SysUtils;

var
  Root: string;

{ the key Key of the root RootKey opened: for reading only, or for writing (made when it is not
  there); nil when it cannot be - the caller frees it }
function OpenRegKey(RootKey: HKEY; const Key: string; Write: Boolean): TRegistry;
var
  Ok: Boolean;
begin
  if Write then Result := TRegistry.Create(KEY_READ or KEY_WRITE) else Result := TRegistry.Create(KEY_READ);
  try
    Result.RootKey := RootKey;
    if Write then Ok := Result.OpenKey(Key, True) else Ok := Result.OpenKeyReadOnly(Key);
  except
    Ok := False;
  end;
  if not Ok then FreeAndNil(Result);
end;

{ the value Name of an open key as text: a string as it is, a number in decimal; False when it is not
  there or binary }
function RegValueText(Reg: TRegistry; const Name: string; var Value: string): Boolean;
begin
  Result := False;
  try
    case Reg.GetDataType(Name) of
      rdString, rdExpandString: Value := Reg.ReadString(Name);
      rdInteger: Value := IntToStr(Reg.ReadInteger(Name));
    else
      Exit;
    end;
    Result := True;
  except
    Result := False;
  end;
end;

{ the value Name of the key Key of RootKey as text (RegValueText); False when it or the key is not there }
function KeyValue(RootKey: HKEY; const Key, Name: string; var Value: string): Boolean;
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := OpenRegKey(RootKey, Key, False);
  if Reg = nil then Exit;
  try
    Result := Reg.ValueExists(Name) and RegValueText(Reg, Name, Value);
  finally
    Reg.Free;
  end;
end;

{ RootDir of Delphi 6's registry key - DelphiRegKey's, then the machine's -, '' when there is none }
function InstalledDelphi: string;
begin
  Result := ReadDelphiValue('', 'RootDir', '');
  if (Result = '') and not KeyValue(HKEY_LOCAL_MACHINE, DelphiKeyPath, 'RootDir', Result) then Result := '';
end;

function DelphiRoot: string;
begin
  if Root = '' then
  begin
    Root := GetEnvironmentVariable('D6S_DELPHI');
    if Root <> '' then Root := ExpandFileName(Root)
    else
    begin
      Root := InstalledDelphi;
      if Root = '' then Root := DefaultDelphiRoot;
    end;
    Root := IncludeTrailingPathDelimiter(Root);
  end;
  Result := Root;
end;

function DelphiBin: string;
begin
  Result := DelphiRoot + 'Bin\';
end;

function DelphiClxDir: string;
begin
  Result := DelphiRoot + 'Source\Clx\';
end;

function InstalledDelphi6: string;
var
  S: string;
begin
  S := '';
  if not KeyValue(HKEY_CURRENT_USER, 'Software\Borland\Delphi\6.0', 'RootDir', S) then
    if not KeyValue(HKEY_LOCAL_MACHINE, 'Software\Borland\Delphi\6.0', 'RootDir', S) then S := '';
  if S = '' then Result := '' else Result := IncludeTrailingPathDelimiter(S);
end;

function ExpandDelphiMacros(const S: string): string;
var
  R: string;
begin
  R := ExcludeTrailingPathDelimiter(DelphiRoot);
  Result := StringReplace(S, '$(DELPHI)', R, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '$(BDS)', R, [rfReplaceAll, rfIgnoreCase]);
{$IFDEF RAD6}
  { C++Builder 6 writes its own paths as $(BCB)\... (its Known Packages, its
    library path): the same folder }
  Result := StringReplace(Result, '$(BCB)', R, [rfReplaceAll, rfIgnoreCase]);
{$ENDIF}
end;

function CollapseDelphiMacros(const FileName: string): string;
var
  R: string;
begin
  R := DelphiRoot;
  if SameText(FileName, ExcludeTrailingPathDelimiter(R)) then
    Result := '$(DELPHI)'
  else if SameText(Copy(FileName, 1, Length(R)), R) then
    Result := '$(DELPHI)\' + Copy(FileName, Length(R) + 1, MaxInt)
  else
    Result := FileName;
end;

function PathHasDir(const Path, Dir: string): Boolean;
var
  P, D: string;
begin
  P := ';' + AnsiLowerCase(Path) + ';';
  D := ';' + AnsiLowerCase(ExcludeTrailingPathDelimiter(Dir));
  Result := (Pos(D + ';', P) > 0) or (Pos(D + '\;', P) > 0);
end;

procedure AddToPath(const Dir: string);
var
  Path: string;
begin
  if Dir = '' then Exit;
  Path := GetEnvironmentVariable('PATH');
  if not PathHasDir(Path, Dir) then
    SetEnvironmentVariable('PATH', PChar(Path + ';' + ExcludeTrailingPathDelimiter(Dir)));
end;

function DelphiRegKey: string;
begin
  Result := GetEnvironmentVariable('D6S_DELPHIKEY');
  if Result = '' then Result := DelphiKeyPath;
  while (Result <> '') and (Result[1] = '\') do Delete(Result, 1, 1);
end;

function DelphiSharedDir: string;
begin
  Result := GetEnvironmentVariable('D6S_DELPHIFILES');
  if Result = '' then Result := DelphiBin
  else Result := IncludeTrailingPathDelimiter(ExpandFileName(Result));
end;

{ the full name of DelphiRegKey's subkey ('' the key) }
function DelphiSubKey(const SubKey: string): string;
begin
  Result := DelphiRegKey;
  if SubKey <> '' then Result := Result + '\' + SubKey;
end;

function DelphiKeyExists(const SubKey: string): Boolean;
var
  Reg: TRegistry;
begin
  Reg := OpenRegKey(HKEY_CURRENT_USER, DelphiSubKey(SubKey), False);
  Result := Reg <> nil;
  Reg.Free;
end;

procedure DelphiSubKeys(const SubKey: string; List: TStrings);
var
  Reg: TRegistry;
begin
  List.Clear;
  Reg := OpenRegKey(HKEY_CURRENT_USER, DelphiSubKey(SubKey), False);
  if Reg = nil then Exit;
  try
    try
      Reg.GetKeyNames(List);
    except
    end;
  finally
    Reg.Free;
  end;
end;

function ReadDelphiValues(const SubKey: string; List: TStrings): Boolean;
var
  Reg: TRegistry;
  Names: TStringList;
  I: Integer;
  V: string;
begin
  List.Clear;
  Reg := OpenRegKey(HKEY_CURRENT_USER, DelphiSubKey(SubKey), False);
  Result := Reg <> nil;
  if not Result then Exit;
  Names := TStringList.Create;
  try
    try
      Reg.GetValueNames(Names);
      for I := 0 to Names.Count - 1 do
        if (Names[I] <> '') and RegValueText(Reg, Names[I], V) then List.Add(Names[I] + '=' + V);
    except
    end;
  finally
    Names.Free;
    Reg.Free;
  end;
end;

function WriteDelphiValues(const SubKey: string; List: TStrings): Boolean;
var
  Reg: TRegistry;
  Old: TStringList;
  I: Integer;
begin
  Reg := OpenRegKey(HKEY_CURRENT_USER, DelphiSubKey(SubKey), True);
  Result := Reg <> nil;
  if not Result then Exit;
  Old := TStringList.Create;
  try
    try
      { deleted and written again: the key's order is the order the values were made in, and
        Delphi 6 reads some lists (the palette's pages) in that order }
      Reg.GetValueNames(Old);
      for I := 0 to Old.Count - 1 do Reg.DeleteValue(Old[I]);
      for I := 0 to List.Count - 1 do
        if List.Names[I] <> '' then Reg.WriteString(List.Names[I], ValueFromIndex(List, I));
    except
      Result := False;
    end;
  finally
    Old.Free;
    Reg.Free;
  end;
end;

function FindDelphiValue(const SubKey, Name: string; var Value: string): Boolean;
begin
  Result := KeyValue(HKEY_CURRENT_USER, DelphiSubKey(SubKey), Name, Value);
end;

function ReadDelphiValue(const SubKey, Name, Default: string): string;
begin
  if not FindDelphiValue(SubKey, Name, Result) then Result := Default;
end;

function WriteDelphiValue(const SubKey, Name, Value: string): Boolean;
var
  Reg: TRegistry;
begin
  Reg := OpenRegKey(HKEY_CURRENT_USER, DelphiSubKey(SubKey), True);
  Result := Reg <> nil;
  if not Result then Exit;
  try
    try
      Reg.WriteString(Name, Value);
    except
      Result := False;
    end;
  finally
    Reg.Free;
  end;
end;

initialization
  { Borland's packages and some of their registry values name files as %DELPHI%\Bin\... (the
    Translation Environment's translators, DFM60.bpl and RC60.bpl, are loaded that way) and
    expand them from the process's environment: Delphi's own IDE runs with DELPHI set, so this
    one does too - before any package loads }
  SetEnvironmentVariable('DELPHI', PChar(ExcludeTrailingPathDelimiter(DelphiRoot)));

end.