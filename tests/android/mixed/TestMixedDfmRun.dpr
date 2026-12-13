program TestMixedDfmRun;
{$APPTYPE CONSOLE}
{ F6.2f (device): a real .dfm becomes a C++ form running on the device. Read the .dfm, turn it into a C++ _DfmLoad
  with DfmLoaderTextCpp, wrap it in a C++ class TForm1 : public TForm (declaring a field per component the .dfm news),
  compile a Pascal program that uses Forms and StdCtrls (so the control RTL is in one TDexFile), lower the C++ form
  against the class model, emit into that DEX, add an Activity that sets the System activity, runs the Pascal $init and
  the C++ main (new TForm1; Show) and packs an APK.

  Usage: TestMixedDfmRun <RtlDir> <OutApk> <DebugKey> <DfmFile>  -> "MIXED DFM APK OK <path>" }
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
  RtlDir, OutApk, DebugKey, DfmFile, TmpDir, PasFile, Pkg: string;
  DfmText, Body, FormClass, Err, Stmts, CppSrc, PDesc, CppDesc, MainDesc: string;
  SL, Model, Fields: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  Errs, GenErrs: TStrings;
  PDex, MergedDex: string;
  I, P, Q: Integer;
  Line, LName, LClass: string;
  M: TApkManifest;
  Root: TAxmlNode;
  Entries: TApkEntries;
  Signer: TApkSigner;
  Apk: string;
  FS: TFileStream;
  Cls: TDexClass;
  Code: TDexCode;
  Done: TDexLabel;

  function InnerBody(const B: string): string;
  var Open, Close, K: Integer;
  begin
    Open := Pos('{', B);
    Close := 0;
    for K := Length(B) downto 1 do
      if B[K] = '}' then begin Close := K; Break; end;
    if (Open = 0) or (Close = 0) or (Close <= Open) then Result := ''
    else Result := Copy(B, Open + 1, Close - Open - 1);
  end;

begin
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3); DfmFile := ParamStr(4);
  if (RtlDir = '') or (OutApk = '') or (DfmFile = '') then
  begin Writeln('usage: TestMixedDfmRun <RtlDir> <OutApk> <DebugKey> <DfmFile>'); Halt(2); end;
  Pkg := 'org.rad6studio.mixdfm';

  SL := TStringList.Create;
  try SL.LoadFromFile(DfmFile); DfmText := SL.Text; finally SL.Free; end;

  Body := DfmLoaderTextCpp(DfmText, nil, FormClass, Err);
  if Err <> '' then begin Writeln('DFM error: ', Err); Halt(1); end;
  Writeln('form class = ', FormClass);
  Stmts := InnerBody(Body);

  { one field per component the .dfm news: '  Name = new TClass(this);' -> '  TClass *Name;' }
  Fields := TStringList.Create;
  SL := TStringList.Create;
  try
    SL.Text := Stmts;
    for I := 0 to SL.Count - 1 do
    begin
      Line := Trim(SL[I]);
      P := Pos(' = new ', Line);
      if P = 0 then Continue;
      LName := Trim(Copy(Line, 1, P - 1));
      LClass := Copy(Line, P + 7, MaxInt);
      Q := Pos('(', LClass);
      if Q > 0 then LClass := Copy(LClass, 1, Q - 1);
      if (LName <> '') and (LClass <> '') then
        Fields.Add('  ' + LClass + ' *' + LName + ';');
    end;
  finally
    SL.Free;
  end;

  CppSrc :=
    'class ' + FormClass + ' : public TForm {'#10 +
    'public:'#10 +
    Fields.Text +
    '  ' + FormClass + '(TComponent *Owner) { }'#10 +
    '  void _DfmLoad() {'#10 +
    Stmts +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  ' + FormClass + ' *f = new ' + FormClass + '((TComponent *)0);'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;
  Writeln('--- generated C++ ---');
  Writeln(CppSrc);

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
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);
    CppDesc := Prog.Sem.UnitClassDesc;

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, '');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    { the Activity: System activity, Pascal $init, C++ main, fallback TextView only if nothing showed }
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
    Model.Free; Fields.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
