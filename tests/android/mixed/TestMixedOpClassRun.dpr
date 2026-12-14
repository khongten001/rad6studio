program TestMixedOpClassRun;
{$APPTYPE CONSOLE}
{ F4-5 (device): a member operator that returns a struct/union by value, String operators, TDateTime (a Double)
  arithmetic and compare, and a class returned 'by value' (a reference, as the runtime's classes are).

  Expected: a.x*100 + b.x*10 + c.x   where a.x = 1, b.x = 2, c = a + b (x = 3), then c.x + 10 = 13
            + (the String test: "ab" + "c" == "abc" ? 1 : 0) * 1
            + (TDateTime 1.5 > 1.0 ? 1 : 0) * 2
            + (a class returned by a function: r.x = 7 ? 1 : 0) * 4
          = 133 + 1 + 2 + 4 = 140.

  Usage: TestMixedOpClassRun <RtlDir> <OutApk> <DebugKey>  -> "MIXED OPCLASS APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program RtlUses;'#13#10 +
    'uses Classes;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'struct V { int x; V operator+(V b) { V r; r.x = x + b.x; return r; } };'#10 +
    'class Box { public: int x; };'#10 +
    'Box MakeBox() { Box b; b.x = 7; return b; }'#10 +
    'int main() {'#10 +
    '  V a; V b; a.x = 1; b.x = 2;'#10 +
    '  V c = a + b;'#10 +
    '  c.x = c.x + 10;'#10 +
    '  int n = a.x * 100 + b.x * 10 + c.x;'#10 +
    '  String s; s = "ab";'#10 +
    '  if (s + "c" == "abc") n = n + 1;'#10 +
    '  TDateTime d; d = 1.5;'#10 +
    '  if (d > 1.0) n = n + 2;'#10 +
    '  Box bx = MakeBox();'#10 +
    '  if (bx.x == 7) n = n + 4;'#10 +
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
  if (RtlDir = '') or (OutApk = '') then begin Writeln('usage: TestMixedOpClassRun <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedopclass';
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
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixopclass');
    if GenErrs.Count > 0 then begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    M.Package := 'org.rad6studio.mixopclass'; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := 'OpClassDemo';
    M.MinSdk := 24; M.TargetSdk := 35; M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixopclass.Main'; M.Permissions := ''; M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root)); finally Root.Free; end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try Apk := ApkBuild(Entries, Signer); finally Signer.Free; end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED OPCLASS APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
