program TestMixedDebugRun;
{$APPTYPE CONSOLE}
// F7a (device-free inspectable): build a C++ Android app whose code has named locals on several source lines, so the
// emitted DEX's debug info (line table, local-variable table, parameter names, class SourceFile) can be checked by
// tools\..\dexdebug.py without a device.
//   int work(int x) { int a = x + 1; int b = a * 2; return a + b; }
//   int main() { int r = work(3); return r; }   // work(3): a=4, b=8, r=12
//
// Usage: TestMixedDebugRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED DEBUG APK OK <path>"
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'int work(int x) {'#10 +      // 1
    '  int a = x + 1;'#10 +       // 2
    '  int b = a * 2;'#10 +       // 3
    '  return a + b;'#10 +        // 4
    '}'#10 +                      // 5
    'int main() {'#10 +           // 6
    '  int r = work(3);'#10 +     // 7
    '  return r;'#10 +            // 8
    '}'#10;                       // 9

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
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3);
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedDebugRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixeddebug';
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

    Compiler.DumpModel(Model);
    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'DebugDemo.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixdebug');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mixdebug'; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'DebugDemo';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixdebug.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED DEBUG APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
