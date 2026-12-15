; RAD Studio's Setup for C++Builder 6.
;
; Installs RAD Studio (the IDE rebuilt with C++Builder 6's dcc32 against the
; modernised RTL/VCL) into an installed C++Builder 6 with Update 4, and patches
; that C++Builder 6 in place: patch\Update4 - applied by
; tools\pkg\Apply-PatchBCB6.ps1 - replaces rtl60/vcl60/dbrtl60/vcldb60/vclx60
; (in the 32-bit system folder), the units, static libraries, C++ headers and
; the VCL sources under Lib, Include and Source.
;
; Build it with tools\release\Make-InstallerBCB6.ps1, which assembles
; payload-bcb6\ and payload-files-bcb6.iss and then runs Inno Setup 6's
; ISCC.exe on this file.
;
; C++Builder 6's own folder is DefaultDirName: Setup finds it through RootDir of
; HKEY_CURRENT_USER or HKEY_LOCAL_MACHINE\Software\Borland\C++Builder\6.0. For a
; test of Setup on a copy of C++Builder 6, /BcbRoot=<folder> chooses it and
; /SystemFolder=<folder> the 32-bit system folder (SysWOW64) whose run-time
; packages the patch replaces.

[Setup]
AppName=RAD Studio
AppVerName=RAD Studio 2.2.2.0
AppId={{3DD5CDA0-651E-436C-8E93-9EFD39F13E7E}
AppVersion=2.2.2.0
AppPublisher=rad6studio
SetupIconFile=..\source\RAD_Logo.ico
AppPublisherURL=https://github.com/tony2u/rad6studio
AppSupportURL=https://github.com/tony2u/rad6studio/issues
AppUpdatesURL=https://github.com/tony2u/rad6studio/releases
DefaultDirName={code:BcbDir}
DefaultGroupName=RAD Studio
OutputBaseFilename=RADStudio-2.2.2.0-setup
OutputDir=..\dist
UninstallDisplayIcon={app}\Bin\RAD6Studio.exe
UninstallDisplayName=RAD Studio
Compression=lzma2/max
SolidCompression=yes
DisableDirPage=yes
DisableProgramGroupPage=yes
UsePreviousAppDir=no
PrivilegesRequired=admin
UsedUserAreasWarning=no
MinVersion=10.0.18362
CloseApplications=yes
RestartApplications=no

[Files]
; the JetBrains Mono font, the code editor's default: Windows' Fonts folder, kept when RAD Studio goes
Source: "fonts\JetBrainsMono-Regular.ttf"; DestDir: "{commonfonts}"; FontInstall: "JetBrains Mono"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\JetBrainsMono-Bold.ttf"; DestDir: "{commonfonts}"; FontInstall: "JetBrains Mono"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\JetBrainsMono-Italic.ttf"; DestDir: "{commonfonts}"; FontInstall: "JetBrains Mono"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\JetBrainsMono-BoldItalic.ttf"; DestDir: "{commonfonts}"; FontInstall: "JetBrains Mono"; Flags: onlyifdoesntexist uninsneveruninstall
; Roboto, Android's typeface: a Material control whose font is a raster font draws its text in it on Windows
Source: "fonts\Roboto-Regular.ttf"; DestDir: "{commonfonts}"; FontInstall: "Roboto"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\Roboto-Medium.ttf"; DestDir: "{commonfonts}"; FontInstall: "Roboto"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\Roboto-Bold.ttf"; DestDir: "{commonfonts}"; FontInstall: "Roboto"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\Roboto-Italic.ttf"; DestDir: "{commonfonts}"; FontInstall: "Roboto"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "fonts\Roboto-BoldItalic.ttf"; DestDir: "{commonfonts}"; FontInstall: "Roboto"; Flags: onlyifdoesntexist uninsneveruninstall
; the IDE: Bin, and the documents Setup installs beside it
#include "payload-files-bcb6.iss"
; the AI assistant and Git, the same experts D6 Studio's Setup installs into
; Delphi 6: C++Builder 6's IDE loads them as its design packages
Source: "payload-bcb6\Projects\Bpl\AiHarness.bpl"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: aiharness
Source: "payload-bcb6\Projects\Bpl\GitExpert.bpl"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: gitexpert
; the Material controls of Android forms: the run-time and design-time packages, their palette page
Source: "payload-bcb6\Projects\Bpl\MaterialControls60.bpl"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: material
Source: "payload-bcb6\Projects\Bpl\MaterialControls.dcp"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: material
Source: "payload-bcb6\Projects\Bpl\dclMaterialControls60.bpl"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: material
Source: "payload-bcb6\Projects\Bpl\dclMaterialControls.dcp"; DestDir: "{app}\Projects\Bpl"; Flags: ignoreversion; Tasks: material
; the patch and its applier stay under {app}\RAD6Studio: Setup applies them at
; the end of the installation and they put C++Builder 6's own files back at
; uninstall
Source: "payload-bcb6\patch\*"; DestDir: "{app}\RAD6Studio\Patch"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "payload-bcb6\Apply-PatchBCB6.ps1"; DestDir: "{app}\RAD6Studio"; Flags: ignoreversion

[Tasks]
Name: "aiharness"; Description: "&AI assistant, an expert of the IDE (View > AI Assistant)"; GroupDescription: "Components:"
Name: "gitexpert"; Description: "&Git, an expert of the IDE (View > Git, View > Git History)"; GroupDescription: "Components:"
Name: "material"; Description: "&Material controls of Android forms: the palette page Material Controls, their units on the library path, their text in Roboto"; GroupDescription: "Components:"

[Registry]
; as Delphi 6's installed packages: both C++Builder 6's IDE and RAD Studio load
; the design packages of this list (Components | Install Packages)
Root: HKCU; Subkey: "Software\Borland\C++Builder\6.0\Known Packages"; ValueType: string; ValueName: "{app}\Projects\Bpl\AiHarness.bpl"; ValueData: "AI Harness"; Tasks: aiharness; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Borland\C++Builder\6.0\Known Packages"; ValueType: string; ValueName: "{app}\Projects\Bpl\GitExpert.bpl"; ValueData: "Git"; Tasks: gitexpert; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Borland\C++Builder\6.0\Known Packages"; ValueType: string; ValueName: "{app}\Projects\Bpl\MaterialControls60.bpl"; ValueData: "Material Controls"; Tasks: material; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Borland\C++Builder\6.0\Known Packages"; ValueType: string; ValueName: "{app}\Projects\Bpl\dclMaterialControls60.bpl"; ValueData: "Material Controls (design)"; Tasks: material; Flags: uninsdeletevalue

[InstallDelete]
; the desktop shortcut of RAD6 Studio (the name before the rename), so an
; update does not leave it beside RAD Studio's
Type: files; Name: "{autodesktop}\RAD6 Studio.lnk"
; an earlier version put the demos straight in Demos: 2.2.2.0 has them under Demos\RAD6Studio, a folder each
Type: filesandordirs; Name: "{app}\Demos\AndroidDemos"
Type: filesandordirs; Name: "{app}\Demos\AndroidDemoCpp"
Type: filesandordirs; Name: "{app}\Demos\ModernDemo"
Type: filesandordirs; Name: "{app}\Demos\OtaDemo"

[Run]
Filename: "{app}\Bin\RAD6Studio.exe"; Description: "{cm:LaunchProgram,RAD Studio}"; Flags: postinstall skipifsilent nowait

[Icons]
; a shortcut on the desktop, as asked for at the end of the installation
Name: "{autodesktop}\RAD Studio"; Filename: "{app}\Bin\RAD6Studio.exe"; WorkingDir: "{app}\Bin"; Comment: "RAD Studio for Delphi 6 and C++Builder 6"; IconFilename: "{app}\Bin\RAD6Studio.exe"
; the command-line build's document, in the Start menu
Name: "{group}\RAD Studio Command-Line Build"; Filename: "{app}\Bin\CB6BUILD.md"
; the Android programs guide, in the Start menu
Name: "{group}\Android Programs with RAD Studio"; Filename: "{app}\Bin\ANDROID.md"

[UninstallDelete]
; the files RAD Studio writes beside itself: its settings, a crash log and its report
Type: files; Name: "{app}\Bin\D6Studio.ini"
Type: files; Name: "{app}\Bin\error.log"
Type: files; Name: "{app}\Bin\import.log"
Type: files; Name: "{app}\Bin\D6Studio.dof"
; the patch, its applier and the backups of C++Builder 6's own files
Type: filesandordirs; Name: "{app}\RAD6Studio"

[Code]
const
  BcbKey = 'Software\Borland\C++Builder\6.0';
  BcbKeyWow = 'SOFTWARE\WOW6432Node\Borland\C++Builder\6.0';
  PatchDone = 'Apply-PatchBCB6.ps1: done';
  CRLF = #13#10;

var
  BcbPath: String;
  SystemOverride: String;

{ the C++Builder 6 folder: /BcbRoot=<folder> for a test, else RootDir of its key }
function BcbDir(Param: String): String;
var
  RootDir: String;
begin
  BcbPath := ExpandConstant('{param:BcbRoot|}');
  if BcbPath = '' then
  begin
    if RegQueryStringValue(HKEY_CURRENT_USER, BcbKey, 'RootDir', RootDir) or
      RegQueryStringValue(HKEY_LOCAL_MACHINE, BcbKey, 'RootDir', RootDir) or
      RegQueryStringValue(HKEY_LOCAL_MACHINE, BcbKeyWow, 'RootDir', RootDir) then
      BcbPath := RootDir;
  end;
  BcbPath := RemoveBackslashUnlessRoot(BcbPath);
  Result := BcbPath;
end;

function StudioPath: String;
begin
  Result := ExpandConstant('{app}') + '\RAD6Studio';
end;

function PatchRoot: String;
begin
  Result := ExpandConstant('{tmp}') + '\{app}\RAD6Studio\Patch';
end;

function ReadTextFile(const FileName: String): String;
var
  A: AnsiString;
begin
  Result := '';
  if LoadStringFromFile(FileName, A) then
    Result := A;
end;

{ runs cmd /c powershell ... with the output in Log; True when it ran }
function RunPowerShell(const ScriptFile, Params, Log: String; var Code: Integer): Boolean;
var
  CmdLine: String;
begin
  CmdLine := '/c set "PSModulePath=' + ExpandConstant('{sys}\WindowsPowerShell\v1.0\Modules') +
    '" & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + ScriptFile + '" ' +
    Params + ' > "' + Log + '" 2>&1';
  Result := Exec(ExpandConstant('{sys}\cmd.exe'), CmdLine, '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

{ Apply-PatchBCB6.ps1: the patch, or -Restore }
function RunPatch(Restore: Boolean; const LogFile: String): Boolean;
var
  Script, Params, Text, What: String;
  Code: Integer;
begin
  Result := False;
  if Restore then What := 'restore' else What := 'apply';
  Script := StudioPath + '\Apply-PatchBCB6.ps1';
  if not FileExists(Script) then Exit;
  Params := '-BcbRoot "' + BcbPath + '" -PayloadDir "' + StudioPath + '\Patch"';
  if SystemOverride <> '' then Params := Params + ' -SystemDir "' + SystemOverride + '"';
  if Restore then Params := Params + ' -Restore';
  if not RunPowerShell(Script, Params, LogFile, Code) then Exit;
  if FileExists(LogFile) then Text := ReadTextFile(LogFile) else Text := '';
  Result := (Code = 0) and (Pos(PatchDone, Text) > 0);
  if not Result then
  begin
    Log('RAD Studio: the patch did not ' + What + ': ' + Text);
    if not WizardSilent then
      MsgBox('The patch did not ' + What + '. Its log:' + CRLF + CRLF + Text, mbError, MB_OK);
  end;
end;

{ the Material controls: their packages, their palette page and their units }
procedure RemoveMaterial;
begin
  DeleteFile(ExpandConstant('{app}') + '\Projects\Bpl\MaterialControls60.bpl');
  DeleteFile(ExpandConstant('{app}') + '\Projects\Bpl\MaterialControls.dcp');
  DeleteFile(ExpandConstant('{app}') + '\Projects\Bpl\dclMaterialControls60.bpl');
  DeleteFile(ExpandConstant('{app}') + '\Projects\Bpl\dclMaterialControls.dcp');
  RegDeleteValue(HKEY_CURRENT_USER, BcbKey + '\Known Packages',
    ExpandConstant('{app}') + '\Projects\Bpl\MaterialControls60.bpl');
  RegDeleteValue(HKEY_CURRENT_USER, BcbKey + '\Known Packages',
    ExpandConstant('{app}') + '\Projects\Bpl\dclMaterialControls60.bpl');
  DelTree(ExpandConstant('{app}') + '\Components\Android', True, True, True);
end;

{ ---- the library path: C++Builder 6's Library\Search Path gets Components\Android ---- }

procedure AddOnePath(const Entry: String);
var
  S: String;
begin
  if not RegQueryStringValue(HKCU, BcbKey + '\Library', 'Search Path', S) then
    S := '';
  if Pos(';' + Entry + ';', ';' + S + ';') = 0 then
  begin
    if (S <> '') and (S[Length(S)] <> ';') then S := S + ';';
    RegWriteStringValue(HKCU, BcbKey + '\Library', 'Search Path', S + Entry);
  end;
end;

procedure AddLibraryPath;
begin
  if WizardIsTaskSelected('material') then
    AddOnePath(ExpandConstant('{app}') + '\Components\Android');
end;

function RemovePathEntry(const List, Entry: String): String;
var
  S, Item: String;
  P: Integer;
begin
  Result := '';
  S := List;
  repeat
    P := Pos(';', S);
    if P = 0 then
      Item := S
    else
      Item := Copy(S, 1, P - 1);
    if (Item <> '') and (CompareText(Item, Entry) <> 0) then
    begin
      if Result <> '' then
        Result := Result + ';';
      Result := Result + Item;
    end;
    if P = 0 then Break;
    S := Copy(S, P + 1, MaxInt);
  until False;
end;

procedure RemoveLibraryPath;
var
  S: String;
begin
  if RegQueryStringValue(HKCU, BcbKey + '\Library', 'Search Path', S) then
  begin
    S := RemovePathEntry(S, ExpandConstant('{app}') + '\Components\Android');
    RegWriteStringValue(HKCU, BcbKey + '\Library', 'Search Path', S);
  end;
end;

function SetupTextPath: String;
begin
  Result := StudioPath + '\setup.txt';
end;

{ the system folder an earlier installation stored, so an upgrade restores the
  same one it patched }
function StoredSystemFolder: String;
var
  Text: String;
  P: Integer;
begin
  Result := '';
  if not FileExists(SetupTextPath) then Exit;
  Text := ReadTextFile(SetupTextPath);
  P := Pos('SystemFolder=', Text);
  if P = 0 then Exit;
  Text := Copy(Text, P + Length('SystemFolder='), MaxInt);
  P := Pos(#13, Text);
  if P = 0 then P := Pos(#10, Text);
  if P > 0 then Delete(Text, P, MaxInt);
  Result := Trim(Text);
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Text: String;
begin
  if CurStep = ssPostInstall then
  begin
    ForceDirectories(StudioPath);
    { an upgrade: put C++Builder 6's own files back first, then apply the new
      patch to them. The old backup is dropped so the new patch takes its own. }
    if FileExists(StudioPath + '\backup\state.txt') then
    begin
      if SystemOverride = '' then SystemOverride := StoredSystemFolder;
      if not RunPatch(True, ExpandConstant('{tmp}\patch-restore.log')) then
        RaiseException('RAD Studio: restoring the previous C++Builder 6 patch failed.');
      DelTree(StudioPath + '\backup', True, True, True);
    end;
    { the system folder this installation patched, for the restore at uninstall }
    Text := 'SystemFolder=' + SystemOverride + CRLF;
    SaveStringToFile(SetupTextPath, Text, False);
    if not RunPatch(False, ExpandConstant('{tmp}\patch.log')) then
      RaiseException('RAD Studio: applying the C++Builder 6 patch failed.');
    { the Material controls: their units on the library path; a task left out drops them from an earlier
      installation }
    if WizardIsTaskSelected('material') then
      AddLibraryPath
    else
      RemoveMaterial;
  end;
end;

function InitializeUninstall: Boolean;
var
  Text: String;
  P: Integer;
begin
  Result := True;
  BcbPath := RemoveBackslashUnlessRoot(ExpandConstant('{app}'));
  SystemOverride := '';
  if FileExists(SetupTextPath) then
  begin
    Text := ReadTextFile(SetupTextPath);
    P := Pos('SystemFolder=', Text);
    if P > 0 then
    begin
      Text := Copy(Text, P + Length('SystemFolder='), MaxInt);
      P := Pos(#13, Text);
      if P = 0 then P := Pos(#10, Text);
      if P > 0 then Delete(Text, P, MaxInt);
      SystemOverride := Trim(Text);
    end;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
  begin
    RemoveMaterial;
    RemoveLibraryPath;
    RunPatch(True, ExpandConstant('{tmp}\patch-restore.log'));
  end;
end;

function InitializeSetup: Boolean;
begin
  { the folder Setup installs into sets BcbPath (BcbDir); the system folder to
    patch is /SystemFolder=, else the script's own (the 32-bit system folder) }
  SystemOverride := ExpandConstant('{param:SystemFolder|}');
  Result := True;
end;

