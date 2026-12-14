program TestMixedContainerRun;
{$APPTYPE CONSOLE}
{ F4 (device): Set<T> and DynamicArray<T>. A set is an int of bits ('<<' inserts, '>>' removes, Contains tests,
  '+' union, '-' difference, '*' intersection); a dynamic array is a Java array (Length, High, Low, [i], and
  Length = n resizing with the old elements kept).

  Expected: 5 + 6*10 + 7*100 + 3*1000 = 3765; after a.Length = 5 the elements stay (a[1]*10000 = 60000) -> 63765;
  the set of Red and Blue has Red (+100000) and not Green; s + {Red} = Red, Blue; (u - s) is empty so Blue is not
  in it; s * {Red} = Red (+2000000) and Blue is not (+4000000); s >> Red leaves Red out (+8000000)
  -> 14163765.

  Usage: TestMixedContainerRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED CONTAINER APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'enum Col { Red, Green, Blue };'#10 +
    'int main() {'#10 +
    '  DynamicArray<int> a;'#10 +
    '  a.Length = 3;'#10 +
    '  a[0] = 5; a[1] = 6; a[2] = 7;'#10 +
    '  int n = a[0] + a[1] * 10 + a[2] * 100 + a.Length * 1000;'#10 +
    '  a.Length = 5;'#10 +
    '  n = n + a[1] * 10000;'#10 +
    '  Set<Col> s; s << Red; s << Blue;'#10 +
    '  if (s.Contains(Red)) n = n + 100000;'#10 +
    '  if (s.Contains(Green)) n = n + 999999;'#10 +
    '  Set<Col> t; t << Red;'#10 +
    '  Set<Col> u = s + t;'#10 +
    '  Set<Col> v = u - s;'#10 +
    '  Set<Col> w = s * t;'#10 +
    '  if (v.Contains(Blue)) n = n + 1000000;'#10 +
    '  if (w.Contains(Red)) n = n + 2000000;'#10 +
    '  if (!w.Contains(Blue)) n = n + 4000000;'#10 +
    '  s >> Red;'#10 +
    '  if (!s.Contains(Red)) n = n + 8000000;'#10 +
    '  return n;'#10 +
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
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedContainerRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedcontainer';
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
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixcontainer');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mixcontainer'; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'ContainerDemo';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixcontainer.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED CONTAINER APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
