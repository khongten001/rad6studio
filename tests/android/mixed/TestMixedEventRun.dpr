program TestMixedEventRun;
{$APPTYPE CONSOLE}
{ F6.2g (device): C++ event handlers. A C++ form TForm1 : public TForm has a TButton whose OnClick is a C++ member
  function TForm1::OnTap(TObject *Sender) - lowered to a TMethod (Data=this, Cls=TForm1, Name=OnTap, Count=1) passed to
  the RTL's SetOnClick. Tapping the button on the device runs the handler, which sets a label's caption. Verified by
  tapping at the button's coordinates (adb input tap) and reading the label before and after.

  Usage: TestMixedEventRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED EVENT APK OK <path>" }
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
    '  TLabel *Label1;'#10 +
    '  TButton *Button1;'#10 +
    '  TForm1(TComponent *Owner) { }'#10 +
    '  void OnTap(TObject *Sender) {'#10 +
    '    Label1->Caption = "tapped!";'#10 +
    '  }'#10 +
    '  void _DfmLoad() {'#10 +
    '    Label1 = new TLabel((TComponent *)this);'#10 +
    '    Label1->Parent = this;'#10 +
    '    Label1->Left = 24;'#10 +
    '    Label1->Top = 48;'#10 +
    '    Label1->Width = 240;'#10 +
    '    Label1->Height = 40;'#10 +
    '    Label1->Caption = "before";'#10 +
    '    Button1 = new TButton((TComponent *)this);'#10 +
    '    Button1->Parent = this;'#10 +
    '    Button1->Left = 24;'#10 +
    '    Button1->Top = 120;'#10 +
    '    Button1->Width = 240;'#10 +
    '    Button1->Height = 80;'#10 +
    '    Button1->Caption = "Tap me";'#10 +
    '    Button1->OnClick = OnTap;'#10 +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  TForm1 *f = new TForm1((TComponent *)0);'#10 +
    '  f->Caption = "EventDemo";'#10 +
    '  f->ClientWidth = 360;'#10 +
    '  f->ClientHeight = 640;'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;
  Act = 'Landroid/app/Activity;';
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
begin
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3);
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedEventRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  Pkg := 'org.rad6studio.mixevent';
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedevent';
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
    if not Compiler.CompileProgram(PasFile, PDex) then begin Writeln('FAILED: ', Compiler.ErrorText); Halt(1); end;
    Writeln('ok  classes=', Compiler.DexFile.ClassCount);
    PDesc := Compiler.ProgramClassDesc;

    Compiler.DumpModel(Model);
    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);
    CppDesc := Prog.Sem.UnitClassDesc;

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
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
    Code.I10x(OP_RETURN_VOID);

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := Pkg; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'EventDemo';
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
    Writeln('MIXED EVENT APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
