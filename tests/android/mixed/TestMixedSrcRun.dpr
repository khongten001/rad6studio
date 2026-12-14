program TestMixedSrcRun;
{$APPTYPE CONSOLE}
{ a scratch builder: compile a C++ program file into an .apk (Pascal RTL + the C++ in one DEX), for the device.

  Usage: TestMixedSrcRun <RtlDir> <OutApk> <DebugKey> <CppFile> <Package>  -> "MIXED SRC APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

var
  RtlDir, OutApk, DebugKey, CppFile, Pkg, TmpDir, PasFile, CppSrc: string;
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

const
  PascalSrc = 'program RtlUses;'#13#10 + 'uses Classes;'#13#10 + 'begin'#13#10 + 'end.'#13#10;

begin
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3); CppFile := ParamStr(4); Pkg := ParamStr(5);
  if (RtlDir = '') or (OutApk = '') or (CppFile = '') or (Pkg = '') then
  begin
    Writeln('usage: TestMixedSrcRun <RtlDir> <OutApk> <DebugKey> <CppFile> <Package>');
    Halt(2);
  end;
  SL := TStringList.Create;
  try
    SL.LoadFromFile(CppFile);
    CppSrc := SL.Text;
  finally
    SL.Free;
  end;
  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedsrc';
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
    if not Compiler.CompileProgram(PasFile, PDex) then begin Writeln('FAILED: ', Compiler.ErrorText); Halt(1); end;
    Compiler.DumpModel(Model);
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, nil, Model, Prog, Errs) then
    begin Writeln('LOWER FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1); end;
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, Pkg);
    if GenErrs.Count > 0 then begin Writeln('EMIT FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    MergedDex := Compiler.DexFile.Build;
    M.Package := Pkg; M.VersionCode := 1; M.VersionName := '1.0'; M.AppLabel := Pkg;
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
    Writeln('MIXED SRC APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    Model.Free; Prog.Free; Errs.Free; Compiler.Free;
  end;
end.
