program TestMixedConstRun;
{$APPTYPE CONSOLE}
// F4d (device): const member functions. A class may declare both `int value()` (non-const) and `int value() const`
// without the two JVM methods colliding: the const one is mangled to `value$c`; a const-only method (`extra() const`)
// keeps its plain name and stays callable.
//   class CFoo { int value() { return 3; } int value() const { return 4; } int extra() const { return 5; } };
//   int main() { CFoo *o = new CFoo(); return o->value() + o->extra(); }   // non-const value=3, extra=5 -> 8
//
// Usage: TestMixedConstRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED CONST APK OK <path>"
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'class CFoo {'#10 +
    'public:'#10 +
    '  int value() { return 3; }'#10 +
    '  int value() const { return 4; }'#10 +
    '  int extra() const { return 5; }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  CFoo *o = new CFoo();'#10 +
    '  return o->value() + o->extra();'#10 +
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
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3);
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedConstRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedconst';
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
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    Writeln('ok  methods=', Prog.Methods.Count);

    Write('emit ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixconst');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mixconst'; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'ConstDemo';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixconst.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED CONST APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
