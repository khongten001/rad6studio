program TestMixedRun2;
{$APPTYPE CONSOLE}
{ F6.2c: the external-class member model. Compile a Pascal program that uses Classes (so the RTL's TStringList is in
  the DEX), dump the class model, then lower C++ that `new`s an RTL TStringList and calls its Add method three times,
  returning the last Add's result (the index 2). Emit into the same DEX and pack an APK.

  Usage: TestMixedRun2 <RtlDir> <OutApk> <DebugKey>  -> prints "MIXED2 APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'int main() {'#10 +
    '  TStringList *sl = new TStringList();'#10 +
    '  sl->Add("a");'#10 +
    '  sl->Add("b");'#10 +
    '  return sl->Add("c");'#10 +
    '}'#10;

var
  RtlDir, OutApk, DebugKey, TmpDir, PasFile: string;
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
begin
  RtlDir := ParamStr(1);
  OutApk := ParamStr(2);
  DebugKey := ParamStr(3);
  if (RtlDir = '') or (OutApk = '') then
  begin
    Writeln('usage: TestMixedRun2 <RtlDir> <OutApk> <DebugKey>');
    Halt(2);
  end;

  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixed2';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\RtlUses.pas';
  SL := TStringList.Create;
  try SL.Text := PascalSrc; SL.SaveToFile(PasFile); finally SL.Free; end;

  Compiler := TDroidCompiler.Create;
  Model := TStringList.Create;
  Prog := nil;
  Errs := nil;
  try
    Compiler.AppPackage := 'org.internal.rtl';
    Compiler.SearchPath.Add(RtlDir);
    Write('pascal compile ... ');
    if not Compiler.CompileProgram(PasFile, PDex) then
    begin Writeln('FAILED: ', Compiler.ErrorText, ' @', Compiler.ErrorLine); Halt(1); end;
    Writeln('ok  classes=', Compiler.DexFile.ClassCount, ' dex=', Length(PDex));

    Compiler.DumpModel(Model);
    Write('model lines=', Model.Count);
    for I := 0 to Model.Count - 1 do
      if (Pos('|TStringList|', '|' + Model[I]) > 0) then
        if (Copy(Model[I], 1, 1) = 'C') or (Pos('|Add|', Model[I]) > 0) or (Pos('|<init>|', Model[I]) > 0) then
          Writeln('   ', Model[I]);
    Writeln;

    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin
      Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1);
    end;
    Writeln('ok  methods=', Prog.Methods.Count);

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mix2');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mix2';
    M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'MixedNew';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mix2.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED2 APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free;
    Prog.Free;
    Errs.Free;
    Compiler.Free;
  end;
end.
