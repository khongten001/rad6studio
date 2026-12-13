program TestMixedDfmRun;
{$APPTYPE CONSOLE}
{ F6.2h (device): a C++ Android form project from a template. WriteCppAndroidFormProject turns a .dfm into a project
  (<Proj>.cpp + <Proj>.dfm) using SdCppFormProjectSource (a class TForm1 : public TForm with a field per component,
  a constructor, _DfmLoad and main). Then the .cpp is compiled as a mixed program: a Pascal program that uses Forms and
  StdCtrls seeds the RTL into one DEX, the C++ project source is lowered against the class model, emitted into that
  DEX, and an Activity runs the Pascal $init then the C++ main. The form shows on the device.

  Usage: TestMixedDfmRun <RtlDir> <OutApk> <DebugKey> <DfmFile> [<ProjDir>]  -> "MIXED DFM APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk, SdDroidForms;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Forms, StdCtrls;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  Act = 'Landroid/app/Activity;';
  Ctx = 'Landroid/content/Context;';
  View = 'Landroid/view/View;';
  TV = 'Landroid/widget/TextView;';
  Str = 'Ljava/lang/String;';
  Bundle = 'Landroid/os/Bundle;';

var
  RtlDir, OutApk, DebugKey, DfmFile, ProjDir, TmpDir, PasFile, Pkg: string;
  CppSrc, FormClass, SrcErr, PDesc, CppDesc, MainDesc: string;
  SL, Model: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  Errs, GenErrs: TStrings;
  PDex, MergedDex: string;
  I: Integer;
  M: TApkManifest;
  Root: TAxmlNode;
  Entries: TApkEntries;
  Signer: TApkSigner;
  Apk: string;
  FS: TFileStream;
  Cls: TDexClass;
  Code: TDexCode;
  Done: TDexLabel;
begin
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3); DfmFile := ParamStr(4); ProjDir := ParamStr(5);
  if (RtlDir = '') or (OutApk = '') or (DfmFile = '') then
  begin Writeln('usage: TestMixedDfmRun <RtlDir> <OutApk> <DebugKey> <DfmFile> [<ProjDir>]'); Halt(2); end;
  Pkg := 'org.rad6studio.mixdfm';

  if ProjDir = '' then ProjDir := GetEnvironmentVariable('TEMP') + '\cppproj';
  ForceDirectories(ProjDir);
  { the project template: write <Proj>.cpp and <Proj>.dfm from the .dfm, then compile that .cpp from disk }
  Write('write project ... ');
  if not WriteCppAndroidFormProject(ProjDir, 'CppAndroidForm', DfmFile, SrcErr) then
  begin Writeln('FAILED: ', SrcErr); Halt(1); end;
  Writeln('ok  ', ProjDir, '\CppAndroidForm.cpp');
  SL := TStringList.Create;
  try
    SL.LoadFromFile(ProjDir + '\CppAndroidForm.cpp');
    CppSrc := SL.Text;
    SL.LoadFromFile(DfmFile);
    if not SdCppFormProjectSource(SL.Text, CppSrc, FormClass, SrcErr) then
    begin Writeln('FAILED: ', SrcErr); Halt(1); end;
    SL.LoadFromFile(ProjDir + '\CppAndroidForm.cpp');   { compile the file written to disk }
    CppSrc := SL.Text;
  finally SL.Free; end;
  CppDesc := '';

  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixeddfm';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\RtlUses.pas';
  SL := TStringList.Create;
  try SL.Text := PascalSrc; SL.SaveToFile(PasFile); finally SL.Free; end;

  Compiler := TDroidCompiler.Create;
  Model := TStringList.Create;
  Prog := nil; Errs := nil;
  try
    Compiler.AppPackage := 'org.internal.rtl';
    Compiler.SearchPath.Add(RtlDir);
    Write('pascal compile ... ');
    if not Compiler.CompileProgram(PasFile, PDex) then
    begin Writeln('FAILED: ', Compiler.ErrorText, ' @', Compiler.ErrorLine); Halt(1); end;
    Writeln('ok  classes=', Compiler.DexFile.ClassCount);
    PDesc := Compiler.ProgramClassDesc;

    Compiler.DumpModel(Model);
    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppAndroidForm.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);
    CppDesc := Prog.Sem.UnitClassDesc;

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MainDesc := 'L' + StringReplace(Pkg, '.', '/', [rfReplaceAll]) + '/Main;';
    Cls := Compiler.DexFile.AddClass(MainDesc, Act, ACC_PUBLIC);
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

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := Pkg; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'DfmForm';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := Pkg + '.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED DFM APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
