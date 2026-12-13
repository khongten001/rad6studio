{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidBuild;

{ D6 Studio - an Android program built: its Pascal compiled into classes.dex (SdDroidComp), the manifest, the icon's
  resource table, the package signed (SdApk). One routine for the IDE and the command line. }

interface

uses
  SysUtils, Classes, SdDroidComp;

type
  TDroidBuildOptions = record
    ProgramFile: string;           // the .dpr
    OutApk: string;
    RtlDir: string;                // the runtime's units (System, SysUtils ...)
    SearchPath: string;            // more folders of units, ';' between them
    Package: string;               // org.example.app
    AppLabel: string;
    VersionCode: Integer;
    VersionName: string;
    MinSdk, TargetSdk: Integer;
    Debuggable: Boolean;
    Permissions: string;           // one per line
    IconFile: string;              // '' none
    IconData: string;              // the icon's bytes (an .ico, .png ...) in place of IconFile
    DebugKey: string;              // the debug key's file (made when missing) when no keystore is given
    Keystore: string;              // a PKCS #12 release keystore
    KeystorePassword: WideString;
    Sources: TDroidSourceFunc;     // the sources' texts a program holds (nil: the files)
    Progress: TDroidProgressFunc;  // the compile's position, and whether it goes on (nil: none)
  end;

  TDroidBuildResult = record
    Ok: Boolean;
    ErrorText, ErrorFile: string;
    ErrorLine, ErrorCol: Integer;
    DexSize, ApkSize: Integer;
  end;

procedure DroidDefaults(var O: TDroidBuildOptions);
function DroidBuild(const O: TDroidBuildOptions): TDroidBuildResult;
{ Android's adb.exe: on the PATH, else in the Android SDK's platform-tools of the user's local data ('' none) }
function AdbExe: string;
{ the commands that install Apk on the device adb reaches, replacing the package, and start its activity - the running
  one stopped first; WaitDebugger: the program waits for a debugger before it runs (am start -D). Titles: what each does,
  a line each (nil: not wanted) }
procedure AdbRunCommands(const Adb, Apk, Package: string; WaitDebugger: Boolean; Commands: TStrings;
  Titles: TStrings = nil);

implementation

uses
  SdApk, SdDroidForms, SdFileNames;

function AdbExe: string;
begin
  Result := FileSearch('adb.exe', GetEnvironmentVariable('PATH'));
  if Result = '' then
  begin
    Result := GetEnvironmentVariable('LOCALAPPDATA') + '\Android\Sdk\platform-tools\adb.exe';
    if not FileExists(Result) then Result := '';
  end;
end;

procedure AdbRunCommands(const Adb, Apk, Package: string; WaitDebugger: Boolean; Commands: TStrings;
  Titles: TStrings);
const
  Wait: array[Boolean] of string = ('', ' -D');
begin
  Commands.Clear;
  Commands.Add(Format('"%s" install -r "%s"', [Adb, Apk]));
  Commands.Add(Format('"%s" shell am start -S%s -n %s/.Main', [Adb, Wait[WaitDebugger], Package]));
  if Titles = nil then Exit;
  Titles.Clear;
  Titles.Add('Installing ' + ExtractFileName(Apk));
  Titles.Add('Starting ' + Package);
end;

procedure DroidDefaults(var O: TDroidBuildOptions);
begin
  O.Package := 'org.d6studio.app';
  O.VersionCode := 1;
  O.VersionName := '1.0';
  O.MinSdk := 24;
  O.TargetSdk := 35;
  O.Debuggable := True;
end;

function DroidBuild(const O: TDroidBuildOptions): TDroidBuildResult;
var
  C: TDroidCompiler;
  Dex: string;
  M: TApkManifest;
  Root: TAxmlNode;
  Entries: TApkEntries;
  Signer: TApkSigner;
  Apk, Icon: string;
  Paths: TStringList;
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  C := TDroidCompiler.Create;
  Paths := TStringList.Create;
  try
    C.AppPackage := O.Package;
    C.SourceFunc := O.Sources;
    C.ProgressFunc := O.Progress;
    C.SearchPath.Add(ExtractFileDir(ExpandFileName(O.ProgramFile)));
    Paths.Text := StringReplace(O.SearchPath, ';', #13#10, [rfReplaceAll]);
    for I := 0 to Paths.Count - 1 do
      if Trim(Paths[I]) <> '' then C.SearchPath.Add(Trim(Paths[I]));
    C.SearchPath.Add(O.RtlDir);
    if not C.CompileProgram(O.ProgramFile, Dex) then
    begin
      Result.ErrorText := C.ErrorText;
      Result.ErrorFile := C.ErrorFile;
      Result.ErrorLine := C.ErrorLine;
      Result.ErrorCol := C.ErrorCol;
      Exit;
    end;
    Result.DexSize := Length(Dex);
    try
      M.Package := O.Package;
      M.VersionCode := O.VersionCode;
      M.VersionName := O.VersionName;
      M.AppLabel := O.AppLabel;
      if M.AppLabel = '' then M.AppLabel := ChangeFileExt(ExtractFileName(O.ProgramFile), '');
      M.MinSdk := O.MinSdk;
      M.TargetSdk := O.TargetSdk;
      M.Debuggable := O.Debuggable;
      M.Activity := O.Package + '.Main';
      M.Permissions := O.Permissions;
      M.Icon := (O.IconFile <> '') or (O.IconData <> '');
      Root := ApkManifest(M);
      try
        AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root));
      finally
        Root.Free;
      end;
      AddApkEntry(Entries, 'classes.dex', Dex);
      for I := 0 to C.Assets.Count - 1 do
        AddApkEntry(Entries, 'assets/' + C.Assets[I], TDroidAsset(C.Assets.Objects[I]).Data);
      if M.Icon then
      begin
        AddApkEntry(Entries, 'resources.arsc', ApkResourceTable(O.Package));
        if O.IconData <> '' then Icon := O.IconData else Icon := ReadFileU(O.IconFile);
        AddApkEntry(Entries, 'res/mipmap/ic_launcher.png', ApkIconPng(Icon, 192));
      end;
      if O.Keystore <> '' then Signer := ApkKeystoreSigner(O.Keystore, O.KeystorePassword)
      else Signer := ApkDebugSigner(O.DebugKey);
      try
        Apk := ApkBuild(Entries, Signer);
      finally
        Signer.Free;
      end;
      ForceDirectories(ExtractFileDir(ExpandFileName(O.OutApk)));
      WriteFileU(O.OutApk, Apk);
      Result.ApkSize := Length(Apk);
      Result.Ok := True;
    except
      on E: Exception do Result.ErrorText := E.Message;
    end;
  finally
    Paths.Free;
    C.Free;
  end;
end;

end.
