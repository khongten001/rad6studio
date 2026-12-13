program TestMixedRaiiRun;
{$APPTYPE CONSOLE}
// F4 cleanup (device): stack objects / RAII. A by-value class object is constructed ('new' + ctor) and its destructor
// runs at scope exit and on return - evaluating the return value BEFORE the destructors, as C++ does.
//   class Sink { public: int v; Sink(){ v=0; } };
//   class Guard { public: Sink *s; Guard(Sink *t){ s=t; } ~Guard(){ s->v = s->v + 42; } };
//   int scoped()    { Sink *s = new Sink(); { Guard g(s); } return s->v; }   // block exit dtor -> 42
//   int sameScope() { Sink *s = new Sink(); Guard g(s); return s->v; }       // return value (0) then dtor -> 0
//   int main() { return scoped() * 100 + sameScope(); }                     // 42*100 + 0 = 4200
//
// Usage: TestMixedRaiiRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED RAII APK OK <path>"
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'class Sink {'#10 +
    'public:'#10 +
    '  int v;'#10 +
    '  Sink() { v = 0; }'#10 +
    '};'#10 +
    'class Guard {'#10 +
    'public:'#10 +
    '  Sink *s;'#10 +
    '  Guard(Sink *t) { s = t; }'#10 +
    '  ~Guard() { s->v = s->v + 42; }'#10 +
    '};'#10 +
    'int scoped() {'#10 +
    '  Sink *s = new Sink();'#10 +
    '  {'#10 +
    '    Guard g(s);'#10 +
    '  }'#10 +
    '  return s->v;'#10 +
    '}'#10 +
    'int sameScope() {'#10 +
    '  Sink *s = new Sink();'#10 +
    '  Guard g(s);'#10 +
    '  return s->v;'#10 +
    '}'#10 +
    'int main() {'#10 +
    '  return scoped() * 100 + sameScope();'#10 +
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
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedRaiiRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedraii';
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
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixraii');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mixraii'; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'RaiiDemo';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixraii.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED RAII APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
