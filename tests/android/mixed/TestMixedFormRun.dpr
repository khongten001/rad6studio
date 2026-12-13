program TestMixedFormRun;
{$APPTYPE CONSOLE}
{ F6.2e (device): run a C++ form on the device. Compile a Pascal program that uses Forms/StdCtrls (System, Application,
  Forms and every control class in one TDexFile, plus the program class with its $init), lower a C++ TForm1 : public
  TForm whose _DfmLoad news a TButton(this) and sets its properties, emit it into that DEX, and add an Activity that
  sets the System activity, runs the Pascal $init (so Application/Forms are ready) and then the C++ main (new TForm1;
  Show) - the C++ form replaces the empty TextView fallback and shows on screen.

  Usage: TestMixedFormRun <RtlDir> <OutApk> <DebugKey>  -> prints "MIXED FORM APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Forms, StdCtrls;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'class TForm1 : public TForm {'#10 +
    'public:'#10 +
    '  TForm1(TComponent *Owner) { }'#10 +
    '  void _DfmLoad() {'#10 +
    '    TButton *b = new TButton((TComponent *)this);'#10 +
    '    b->Parent = this;'#10 +
    '    b->Caption = "Hello from C++";'#10 +
    '    b->Left = 24;'#10 +
    '    b->Top = 64;'#10 +
    '    b->Width = 220;'#10 +
    '    b->Height = 80;'#10 +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  TForm1 *f = new TForm1((TComponent *)0);'#10 +
    '  f->Caption = "CppForm";'#10 +
    '  f->ClientWidth = 360;'#10 +
    '  f->ClientHeight = 640;'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;

  Act = 'Landroid/app/Activity;';
  Ctx = 'Landroid/content/Context;';
  View = 'Landroid/view/View;';
  TV = 'Landroid/widget/TextView;';
  Str = 'Ljava/lang/String;';
  Bundle = 'Landroid/os/Bundle;';

var
  RtlDir, OutApk, DebugKey, TmpDir, PasFile, Pkg: string;
  SL, Model: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  Errs, GenErrs: TStrings;
  PDex, MergedDex, PDesc, CppDesc, MainDesc: string;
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
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3);
  if (RtlDir = '') or (OutApk = '') then
  begin Writeln('usage: TestMixedFormRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  Pkg := 'org.rad6studio.mixform';

  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedformrun';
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
    Writeln('program class = ', PDesc);

    Compiler.DumpModel(Model);
    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);
    CppDesc := Prog.Sem.UnitClassDesc;
    Writeln('cpp program class = ', CppDesc);

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    { the Activity: set the System activity, run the Pascal $init (Application/Forms ready), run the C++ main (the form
      shows itself), then fall back to a TextView of the output only if the form did not set content. }
    MainDesc := 'L' + StringReplace(Pkg, '.', '/', [rfReplaceAll]) + '/Main;';
    Cls := Compiler.DexFile.AddClass(MainDesc, Act, ACC_PUBLIC);
    Code := Cls.AddMethod('<init>', '()V', ACC_PUBLIC or ACC_CONSTRUCTOR).Code;
    Code.Registers := 1;
    Code.Invoke(OP_INVOKE_DIRECT, Act + '-><init>()V', [0]);
    Code.I10x(OP_RETURN_VOID);
    Code := Cls.AddMethod('onCreate', '(' + Bundle + ')V', ACC_PUBLIC).Code;
    Code.Registers := 8;                           { this v6, bundle v7; v0..v5 scratch }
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

    M.Package := Pkg; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'CppForm';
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
    Writeln('MIXED FORM APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
