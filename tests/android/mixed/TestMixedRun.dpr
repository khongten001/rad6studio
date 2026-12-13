program TestMixedRun;
{$APPTYPE CONSOLE}
{ F6.2b: a mixed-language program. A Pascal program defines AddTwo (a routine the C++ side calls); the C++ main
  returns AddTwo(41). Both go into one DEX (the Pascal RTL + BaseU + the C++ program) and are packed into an APK,
  which on the device shows the returned value.

  Usage: TestMixedRun <RtlDir> <OutApk> <DebugKey>  -> prints "MIXED APK OK <path>" }
uses
  SysUtils, Classes, SdDex, SdDroidComp, SdDroidIr, SdDroidGen, SdDroidCpp, SdApk;

const
  PascalSrc =
    'program BaseU;'#13#10 +
    'function AddTwo(x: Integer): Integer;'#13#10 +
    'begin'#13#10 +
    '  Result := x + 1;'#13#10 +
    'end;'#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  CppSrc =
    'int main() { return AddTwo(41); }'#10;

var
  RtlDir, OutApk, DebugKey, TmpDir, PasFile: string;
  SL: TStringList;
  Compiler: TDroidCompiler;
  Prog: TSdIrProgram;
  ExtFuncs, Errs, GenErrs: TStrings;
  PDex, MergedDex: string;
  I, J: Integer;
  C: TDexClass;
  Owner, Proto, Ret: string;
  Found: Boolean;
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
    Writeln('usage: TestMixedRun <RtlDir> <OutApk> <DebugKey>');
    Halt(2);
  end;

  TmpDir := GetEnvironmentVariable('TEMP') + '\cppmixedrun';
  ForceDirectories(TmpDir);
  PasFile := TmpDir + '\BaseU.pas';
  SL := TStringList.Create;
  try SL.Text := PascalSrc; SL.SaveToFile(PasFile); finally SL.Free; end;

  Compiler := TDroidCompiler.Create;
  ExtFuncs := nil;
  Prog := nil;
  Errs := nil;
  try
    Compiler.AppPackage := 'org.rad6studio.mixp';
    Compiler.SearchPath.Add(RtlDir);
    Write('pascal compile ... ');
    if not Compiler.CompileProgram(PasFile, PDex) then
    begin Writeln('FAILED: ', Compiler.ErrorText); Halt(1); end;
    Writeln('ok  classes=', Compiler.DexFile.ClassCount, ' dex=', Length(PDex));

    { find the Pascal routine AddTwo in the DEX to learn its owner/proto and import it }
    Owner := ''; Proto := '';
    for I := 0 to Compiler.DexFile.ClassCount - 1 do
    begin
      C := Compiler.DexFile.ClassAt(I);
      for J := 0 to C.MethodCount - 1 do
        if SameText(C.Method(J).Name, 'AddTwo') then
        begin Owner := C.Desc; Proto := C.Method(J).Proto; end;
    end;
    if Owner = '' then begin Writeln('AddTwo not found in the pascal DEX'); Halt(1); end;
    Ret := DexReturn(Proto);
    Writeln('import AddTwo: owner=', Owner, ' proto=', Proto, ' ret=', Ret);

    ExtFuncs := TStringList.Create;
    ExtFuncs.Add('AddTwo=' + Owner + '|AddTwo|' + Proto + '|' + Ret);

    Write('cpp lower ... ');
    if not SdCppLowerToIrExt(CppSrc, 'CppUnit.cpp', 'CppUnit', nil, ExtFuncs, nil, Prog, Errs) then
    begin
      Writeln('FAILED'); for I := 0 to Errs.Count - 1 do Writeln('  ', Errs[I]); Halt(1);
    end;
    Writeln('ok  methods=', Prog.Methods.Count);

    Write('emit into the pascal dex ... ');
    GenErrs := nil;
    SdDroidEmitInto(Compiler.DexFile, Prog, GenErrs, 'org.rad6studio.mixcpp');
    if GenErrs.Count > 0 then
    begin Writeln('FAILED'); for I := 0 to GenErrs.Count - 1 do Writeln('  ', GenErrs[I]); Halt(1); end;
    Writeln('ok');

    MergedDex := Compiler.DexFile.Build;
    Writeln('merged dex=', Length(MergedDex), ' bytes, classes=', Compiler.DexFile.ClassCount);
    if Copy(MergedDex, 1, 4) <> 'dex'#10 then begin Writeln('not a dex'); Halt(1); end;

    { pack it into an APK whose Activity is org.rad6studio.mixcpp.Main (added above) }
    M.Package := 'org.rad6studio.mixcpp';
    M.VersionCode := 1;
    M.VersionName := '1.0';
    M.AppLabel := 'MixedRun';
    M.MinSdk := 24;
    M.TargetSdk := 35;
    M.Debuggable := True;
    M.Activity := 'org.rad6studio.mixcpp.Main';
    M.Permissions := '';
    M.Icon := False;
    Entries := nil;
    Root := ApkManifest(M);
    try
      AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root));
    finally
      Root.Free;
    end;
    AddApkEntry(Entries, 'classes.dex', MergedDex);
    Signer := ApkDebugSigner(DebugKey);
    try
      Apk := ApkBuild(Entries, Signer);
    finally
      Signer.Free;
    end;
    ForceDirectories(ExtractFileDir(ExpandFileName(OutApk)));
    FS := TFileStream.Create(OutApk, fmCreate);
    try if Length(Apk) > 0 then FS.WriteBuffer(Apk[1], Length(Apk)); finally FS.Free; end;
    Writeln('MIXED APK OK ', OutApk, '  bytes=', Length(Apk));
  finally
    ExtFuncs.Free;
    Prog.Free;
    Errs.Free;
    Compiler.Free;
  end;
end.
