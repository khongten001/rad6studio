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
  resource table, the package signed (SdApk), and when asked the App Bundle for Google Play (SdAab). One routine for
  the IDE and the command line. }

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
    Bundle: Boolean;               // an App Bundle too, beside OutApk (.aab), signed by the same key
    Theme: Integer;                // the program's theme: 0 the device's light or dark one, 1 light, 2 dark
    Sources: TDroidSourceFunc;     // the sources' texts a program holds (nil: the files)
    Progress: TDroidProgressFunc;  // the compile's position, and whether it goes on (nil: none)
  end;

  TDroidBuildResult = record
    Ok: Boolean;
    ErrorText, ErrorFile: string;
    ErrorLine, ErrorCol: Integer;
    DexSize, ApkSize, BundleSize: Integer;
  end;

procedure DroidDefaults(var O: TDroidBuildOptions);
function DroidBuild(const O: TDroidBuildOptions): TDroidBuildResult;
{ the App Bundle a build writes beside its APK }
function DroidBundleFile(const OutApk: string): string;

{ a C++ Android form program built: RtlDir's units (seeded by compiling a program that uses SeedUses, e.g.
  'Forms, StdCtrls') compiled into one DEX, the C++ source (CppSource, named CppFileName) lowered against its class
  model and emitted into the same DEX, an Activity <package>.Main that runs the Pascal $init (so the runtime is ready)
  then the C++ main, and the package signed. The C++ main news the form and Shows it. }
function CppMixedBuild(const O: TDroidBuildOptions; const CppSource, CppFileName, SeedUses: string;
  out DexSize, ApkSize: Integer): TDroidBuildResult;
{ a C++ Android form project built from its .dfm in one call: the form's C++ source from SdCppFormProjectSource, then
  CppMixedBuild (Package, OutApk, RtlDir, DebugKey and the default Android options). ErrorText says why when False. }
function BuildCppFormFromDfm(const DfmFile, OutApk, RtlDir, DebugKey, Package: string; out ErrorText: string): Boolean;
{ a C++Builder VCL project built: its main .cpp (WinMain with Application->Initialize/CreateForm/Run), the form unit
  its USEFORM names (Unit1.h class, Unit1.cpp implementation, Unit1.dfm), the form's _DfmLoad generated from the .dfm,
  all one translation unit, and the entry the Activity calls (main -> WinMain). The unit's .h declares the components
  and _DfmLoad (the designer's), so the files are compiled as written. }
function BuildCppVclProject(const ProjCpp, OutApk, RtlDir, DebugKey, Package: string; out ErrorText: string): Boolean;
{ Android's adb.exe: on the PATH, else in the Android SDK's platform-tools of the user's local data ('' none) }
function AdbExe: string;
{ the commands that install Apk on the device adb reaches, replacing the package, and start its activity - the running
  one stopped first; WaitDebugger: the program waits for a debugger before it runs (am start -D). Titles: what each does,
  a line each (nil: not wanted) }
procedure AdbRunCommands(const Adb, Apk, Package: string; WaitDebugger: Boolean; Commands: TStrings;
  Titles: TStrings = nil);

implementation

uses
  SdApk, SdAab, SdDroidForms, SdFileNames, SdDex, SdDroidIr, SdDroidGen, SdDroidCpp;

function DroidBundleFile(const OutApk: string): string;
begin
  Result := ChangeFileExt(OutApk, '.aab');
end;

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

{ the project's permissions, then those the program's units ask for that it does not name, one a line }
function ProgramPermissions(C: TDroidCompiler; const Own: string): string;
var
  Perms, Units: TStringList;
  I: Integer;
begin
  Perms := TStringList.Create;
  Units := TStringList.Create;
  try
    Perms.Text := Own;
    for I := Perms.Count - 1 downto 0 do
    begin
      Perms[I] := Trim(Perms[I]);
      if Perms[I] = '' then Perms.Delete(I);
    end;
    C.UnitPermissions(Units);
    for I := 0 to Units.Count - 1 do
      if Perms.IndexOf(Units[I]) < 0 then Perms.Add(Units[I]);
    Result := Perms.Text;
  finally
    Units.Free;
    Perms.Free;
  end;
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
  Files, Entries: TApkEntries;
  Signer: TApkSigner;
  Apk, Aab, Icon: string;
  Paths: TStringList;
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  C := TDroidCompiler.Create;
  Paths := TStringList.Create;
  try
    C.AppPackage := O.Package;
    C.ThemeMode := O.Theme;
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
      M.Permissions := ProgramPermissions(C, O.Permissions);
      M.Icon := (O.IconFile <> '') or (O.IconData <> '');
      { the program's files, the same in the APK and the bundle }
      AddApkEntry(Files, 'classes.dex', Dex);
      for I := 0 to C.Assets.Count - 1 do
        AddApkEntry(Files, 'assets/' + C.Assets[I], TDroidAsset(C.Assets.Objects[I]).Data);
      if M.Icon then
      begin
        if O.IconData <> '' then Icon := O.IconData else Icon := ReadFileU(O.IconFile);
        AddApkEntry(Files, ApkIconPath, ApkIconPng(Icon, 192));
      end;
      Aab := '';
      Root := ApkManifest(M);
      try
        AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root));
        for I := 0 to High(Files) do AddApkEntry(Entries, Files[I].Name, Files[I].Data);
        if M.Icon then AddApkEntry(Entries, 'resources.arsc', ApkResourceTable(O.Package));
        if O.Keystore <> '' then Signer := ApkKeystoreSigner(O.Keystore, O.KeystorePassword)
        else Signer := ApkDebugSigner(O.DebugKey);
        try
          Apk := ApkBuild(Entries, Signer);
          if O.Bundle then Aab := AabBuild(Root, O.Package, Files, M.Icon, Signer);
        finally
          Signer.Free;
        end;
      finally
        Root.Free;
      end;
      ForceDirectories(ExtractFileDir(ExpandFileName(O.OutApk)));
      WriteFileU(O.OutApk, Apk);
      Result.ApkSize := Length(Apk);
      if O.Bundle then
      begin
        WriteFileU(DroidBundleFile(O.OutApk), Aab);
        Result.BundleSize := Length(Aab);
      end;
      Result.Ok := True;
    except
      on E: Exception do Result.ErrorText := E.Message;
    end;
  finally
    Paths.Free;
    C.Free;
  end;
end;

function CppMixedBuild(const O: TDroidBuildOptions; const CppSource, CppFileName, SeedUses: string;
  out DexSize, ApkSize: Integer): TDroidBuildResult;
const
  Act = 'Landroid/app/Activity;';
  Ctx = 'Landroid/content/Context;';
  View = 'Landroid/view/View;';
  TV = 'Landroid/widget/TextView;';
  Str = 'Ljava/lang/String;';
  Bundle = 'Landroid/os/Bundle;';
var
  C: TDroidCompiler;
  Model: TStringList;
  ExtFuncs: TStringList;
  Dbg: TStringList;
  Prog: TSdIrProgram;
  Errs, GenErrs: TStrings;
  PDex, MergedDex, PDesc, CppDesc, MainDesc, PasFile, TmpDir, SeedSrc: string;
  M: TApkManifest;
  Root: TAxmlNode;
  Entries: TApkEntries;
  Signer: TApkSigner;
  Apk, Icon: string;
  Cls: TDexClass;
  Code: TDexCode;
  Done: TDexLabel;
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  DexSize := 0; ApkSize := 0;
  Result.ErrorText := '';
  Prog := nil; Errs := nil;
  C := TDroidCompiler.Create;
  Model := TStringList.Create;
  ExtFuncs := TStringList.Create;
  try
    { a synthetic Pascal program that uses the form's control units: compiling it puts the RTL in the DEX }
    TmpDir := IncludeTrailingPathDelimiter(GetEnvironmentVariable('TEMP')) + 'cppmixedbuild';
    ForceDirectories(TmpDir);
    PasFile := TmpDir + '\RtlUses.pas';
    SeedSrc := 'program RtlUses;'#13#10 + 'uses ' + SeedUses + ';'#13#10 + 'begin'#13#10 + 'end.'#13#10;
    WriteFileU(PasFile, SeedSrc);

    { the seed program's own (unused) Activity must not collide with the real one we add below }
    C.AppPackage := 'org.internal.cppseed';
    C.SearchPath.Add(ExtractFileDir(ExpandFileName(CppFileName)));
    C.SearchPath.Add(O.RtlDir);
    if not C.CompileProgram(PasFile, PDex) then
    begin
      Result.ErrorText := C.ErrorText; Result.ErrorFile := C.ErrorFile;
      Result.ErrorLine := C.ErrorLine; Result.ErrorCol := C.ErrorCol;
      Exit;
    end;
    PDesc := C.ProgramClassDesc;

    C.DumpModel(Model);
    C.DumpRoutines(ExtFuncs);
    if not SdCppLowerToIrExt(CppSource, CppFileName, 'CppUnit', nil, ExtFuncs, Model, Prog, Errs) then
    begin
      if Errs.Count > 0 then Result.ErrorText := Errs[0] else Result.ErrorText := 'C++ front end failed';
      Result.ErrorFile := CppFileName;
      Exit;
    end;
    GenErrs := nil;
    SdDroidEmitInto(C.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then
    begin
      Result.ErrorText := GenErrs[0]; Result.ErrorFile := CppFileName;
      GenErrs.Free;
      Exit;
    end;
    GenErrs.Free;
    CppDesc := Prog.Sem.UnitClassDesc;

    { D6S_CPP_DUMP names a file: the lowered methods, their descriptors and whether each has a body (a nil body
      emits an empty method) - for diagnosing the C++ front end }
    if GetEnvironmentVariable('D6S_CPP_DUMP') <> '' then
    begin
      Dbg := TStringList.Create;
      try
        Dbg.Add('unit class: ' + CppDesc);
        Dbg.Add('program class: ' + PDesc);
        Dbg.Add('--- model ---');
        Dbg.AddStrings(Model);
        Dbg.Add('--- routines ---');
        Dbg.AddStrings(ExtFuncs);
        Dbg.Add('--- ir ---');
        for I := 0 to Prog.Methods.Count - 1 do
          Dbg.Add(Format('owner=%s  name=%s  proto=%s  static=%s  body=%s',
            [TSdIrMethod(Prog.Methods[I]).Sym.Owner, TSdIrMethod(Prog.Methods[I]).Sym.JvmName,
             TSdIrMethod(Prog.Methods[I]).Sym.Proto, BoolToStr(TSdIrMethod(Prog.Methods[I]).Sym.IsStatic, True),
             BoolToStr(TSdIrMethod(Prog.Methods[I]).Body <> nil, True)]));
        Dbg.SaveToFile(GetEnvironmentVariable('D6S_CPP_DUMP'));
      finally
        Dbg.Free;
      end;
    end;

    { the Activity: set the System activity, run the Pascal $init, run the C++ main, fall back to a TextView only if the
      form showed nothing }
    MainDesc := 'L' + StringReplace(O.Package, '.', '/', [rfReplaceAll]) + '/Main;';
    Cls := C.DexFile.AddClass(MainDesc, Act, ACC_PUBLIC);
    Code := Cls.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR).Code;
    Code.Registers := 1;
    Code.Invoke(OP_INVOKE_DIRECT, Act + '-><init>()V', [0]);
    Code.I10x(OP_RETURN_VOID);
    Code := Cls.AddMethod('onCreate', '(' + Bundle + ')V', ACC_PUBLIC).Code;
    Code.Registers := 8;
    Code.Invoke(OP_INVOKE_SUPER, Act + '->onCreate(' + Bundle + ')V', [6, 7]);
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_SetActivity(Ljava/lang/Object;)V', [6]);
    Code.Invoke(OP_INVOKE_STATIC, PDesc + '->$init()V', []);
    Code.Invoke(OP_INVOKE_STATIC, CppDesc + '->main()I', []);
    Done := Code.NewLabel;
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_HasContent()Z', []);
    Code.I11x(OP_MOVE_RESULT, 3);
    Code.I21t(OP_IF_NEZ, 3, Done);
    Code.I21c(OP_NEW_INSTANCE, 1, drType, TV);
    Code.Invoke(OP_INVOKE_DIRECT, TV + '-><init>(' + Ctx + ')V', [1, 6]);
    Code.Invoke(OP_INVOKE_STATIC, 'Lsystem/System;->_Output()' + Str, []);
    Code.I11x(OP_MOVE_RESULT_OBJECT, 2);
    Code.Invoke(OP_INVOKE_VIRTUAL, TV + '->setText(Ljava/lang/CharSequence;)V', [1, 2]);
    Code.Invoke(OP_INVOKE_VIRTUAL, Act + '->setContentView(' + View + ')V', [6, 1]);
    Code.Mark(Done);
    Code.I10x(OP_RETURN_VOID);

    MergedDex := C.DexFile.Build;
    DexSize := Length(MergedDex);
    Result.DexSize := DexSize;
    try
      M.Package := O.Package;
      M.VersionCode := O.VersionCode;
      M.VersionName := O.VersionName;
      M.AppLabel := O.AppLabel;
      if M.AppLabel = '' then M.AppLabel := ChangeFileExt(ExtractFileName(CppFileName), '');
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
      AddApkEntry(Entries, 'classes.dex', MergedDex);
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
      ApkSize := Length(Apk);
      Result.ApkSize := ApkSize;
      Result.Ok := True;
    except
      on E: Exception do Result.ErrorText := E.Message;
    end;
  finally
    Model.Free;
    ExtFuncs.Free;
    Prog.Free;
    Errs.Free;
    C.Free;
  end;
end;

function BuildCppFormFromDfm(const DfmFile, OutApk, RtlDir, DebugKey, Package: string; out ErrorText: string): Boolean;
var
  SL: TStringList;
  DfmText, CppSrc, FormClass, CppFile, Existing: string;
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  DexSize, ApkSize: Integer;
  HasCpp: Boolean;
begin
  Result := False;
  ErrorText := '';
  if not FileExists(DfmFile) then begin ErrorText := 'No such form: ' + DfmFile; Exit; end;
  SL := TStringList.Create;
  try SL.LoadFromFile(DfmFile); DfmText := SL.Text; finally SL.Free; end;
  { the project's .cpp beside the .dfm: when it is there, the form code is made anew from the .dfm but the methods the
    user wrote (after main()) are kept - so a Button1Click with ShowMessage survives editing the form and building }
  CppFile := IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(DfmFile))) +
    ChangeFileExt(ExtractFileName(DfmFile), '.cpp');
  HasCpp := FileExists(CppFile);
  if HasCpp then
  begin
    SL := TStringList.Create;
    try SL.LoadFromFile(CppFile); Existing := SL.Text; finally SL.Free; end;
    if not SdCppFormProjectSourceMerged(DfmText, Existing, CppSrc, FormClass, ErrorText) then Exit;
    { the regenerated form (fields, _DfmLoad with its events wired, and the user's methods) back to the .cpp }
    WriteFileU(CppFile, CppSrc);
  end
  else if not SdCppFormProjectSource(DfmText, CppSrc, FormClass, ErrorText) then Exit;
  DroidDefaults(O);
  O.Package := Package;
  O.OutApk := OutApk;
  O.RtlDir := RtlDir;
  O.DebugKey := DebugKey;
  O.AppLabel := FormClass;
  O.Debuggable := True;
  { the whole runtime, so the code a form holds finds its units (ShowMessage is in Dialogs, TLabel in StdCtrls, ...) }
  R := CppMixedBuild(O, CppSrc, ChangeFileExt(ExtractFileName(DfmFile), '.cpp'),
    'System, SysUtils, Types, Classes, Contnrs, Math, StrUtils, DateUtils, IniFiles, Graphics, Controls, StdCtrls, ' +
    'ExtCtrls, Menus, Forms, Dialogs', DexSize, ApkSize);
  Result := R.Ok;
  if not R.Ok then ErrorText := R.ErrorText;
end;

{ a C++Builder VCL project built as one translation unit from its files }
function BuildCppVclProject(const ProjCpp, OutApk, RtlDir, DebugKey, Package: string; out ErrorText: string): Boolean;
var
  Dir, ProjSrc, UnitBase, UnitH, UnitCpp, UnitDfm, Ldr, FormClass, Source, Err: string;
  Dbg: TStringList;
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  DexSize, ApkSize: Integer;

  function ReadText(const Path: string): string;
  begin
    if FileExistsU(Path) then Result := ReadFileU(Path) else Result := '';
  end;
  { the form unit's .cpp name USEFORM("Unit1.cpp", Form1) gives (without .cpp) }
  function FindUseForm(const S: string; out Base: string): Boolean;
  var
    Q, E: Integer;
    Nm: string;
  begin
    Result := False;
    Base := '';
    Q := Pos('USEFORM("', S);
    if Q = 0 then Exit;
    Inc(Q, Length('USEFORM("'));
    E := Q;
    while (E <= Length(S)) and (S[E] <> '"') do Inc(E);
    Nm := Copy(S, Q, E - Q);
    if (Length(Nm) > 4) and SameText(Copy(Nm, Length(Nm) - 3, 4), '.cpp') then
      Nm := Copy(Nm, 1, Length(Nm) - 4);
    Base := Nm;
    Result := Nm <> '';
  end;

begin
  Result := False;
  ErrorText := '';
  Dir := IncludeTrailingPathDelimiter(ExtractFilePath(ExpandFileName(ProjCpp)));
  ProjSrc := ReadText(ProjCpp);
  if ProjSrc = '' then begin ErrorText := 'No project source: ' + ProjCpp; Exit; end;
  if not FindUseForm(ProjSrc, UnitBase) then UnitBase := 'Unit1';
  UnitH := ReadText(Dir + UnitBase + '.h');
  UnitCpp := ReadText(Dir + UnitBase + '.cpp');
  UnitDfm := ReadText(Dir + UnitBase + '.dfm');
  if (UnitH = '') or (UnitCpp = '') or (UnitDfm = '') then
  begin
    ErrorText := 'A VCL C++ Android project needs ' + UnitBase + '.h, ' + UnitBase + '.cpp and ' + UnitBase +
      '.dfm beside ' + ExtractFileName(ProjCpp);
    Exit;
  end;
  { the form's components made, from the .dfm, as the unit class's _DfmLoad (the compiler writes it for a .pas form) }
  Ldr := DfmLoaderTextCpp(UnitDfm, nil, FormClass, Err);
  if Err <> '' then begin ErrorText := Err; Exit; end;
  { one translation unit: the class (Unit1.h), its implementation (Unit1.cpp), the generated _DfmLoad, the project
    source (its entry main(), or C++Builder's WinMain), and the entry the Activity calls. The unit's own
    #include "Unit1.h" resolves (the file is beside the project) and the include guard skips it - the class is already
    at the top. Passed a full path so #include resolves. }
  Source := UnitH + #13#10 + UnitCpp + #13#10 + Ldr + #13#10 + ProjSrc + #13#10;
  if GetEnvironmentVariable('D6S_CPP_DUMP') <> '' then
  begin
    Dbg := TStringList.Create;
    try
      Dbg.Text := Source;
      Dbg.SaveToFile(GetEnvironmentVariable('D6S_CPP_DUMP') + '.src');
    finally
      Dbg.Free;
    end;
  end;

  { the Activity calls main()I: a project source written with C++Builder's WINAPI WinMain is bridged; a project source
    that already has main() (Application->Initialize/CreateForm/Run in it) needs none }
  if (Pos('WinMain', ProjSrc) > 0) and (Pos('int main', ProjSrc) = 0) then
    Source := Source + 'int main() { return WinMain(0, 0, 0, 0); }'#13#10;
  DroidDefaults(O);
  O.Package := Package;
  O.OutApk := OutApk;
  O.RtlDir := RtlDir;
  O.DebugKey := DebugKey;
  O.AppLabel := FormClass;
  O.Debuggable := True;
  R := CppMixedBuild(O, Source, ExpandFileName(ProjCpp),
    'System, SysUtils, Types, Classes, Contnrs, Math, StrUtils, DateUtils, IniFiles, Variants, SyncObjs, ' +
    'Graphics, Controls, StdCtrls, ExtCtrls, ComCtrls, Grids, Buttons, CheckLst, ImgList, AppEvnts, Menus, ' +
    'Forms, Dialogs, Clipbrd, ShellAPI, ScktComp, ' +
    'IdTCPClient, IdTCPServer, IdUDPClient, IdUDPServer, IdAntiFreeze, ' +
    'AndroidApi, AndroidDevice, AndroidNotify, AndroidLocation, AndroidSensors, AndroidCamera, AndroidNet',
    DexSize, ApkSize);
  Result := R.Ok;
  if not R.Ok then ErrorText := R.ErrorText;
end;

end.
