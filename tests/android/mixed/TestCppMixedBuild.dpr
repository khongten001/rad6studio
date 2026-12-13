program TestCppMixedBuild;
{$APPTYPE CONSOLE}
{ F6.2i: the C++ Android form build in one engine call. SdCppFormProjectSource makes the C++ form source from a .dfm;
  SdDroidBuild.CppMixedBuild compiles the RTL (seeded by a program that uses Forms/StdCtrls) into one DEX, lowers the
  C++ form against its class model, emits it into that DEX, adds the activity (Pascal $init then C++ main) and signs the
  APK - the same one call the IDE's build uses for a C++ Android form project.

  Usage: TestCppMixedBuild <RtlDir> <OutApk> <DebugKey> <DfmFile>  -> "CPP MIXED BUILD OK  dex=<n> apk=<n>" }
uses
  SysUtils, Classes, SdDroidBuild, SdDroidForms;

var
  RtlDir, OutApk, DebugKey, DfmFile: string;
  SL: TStringList;
  DfmText, CppSrc, FormClass, Err: string;
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  DexSize, ApkSize: Integer;
begin
  RtlDir := ParamStr(1); OutApk := ParamStr(2); DebugKey := ParamStr(3); DfmFile := ParamStr(4);
  if (RtlDir = '') or (OutApk = '') or (DfmFile = '') then
  begin Writeln('usage: TestCppMixedBuild <RtlDir> <OutApk> <DebugKey> <DfmFile>'); Halt(2); end;
  SL := TStringList.Create;
  try SL.LoadFromFile(DfmFile); DfmText := SL.Text; finally SL.Free; end;
  if not SdCppFormProjectSource(DfmText, CppSrc, FormClass, Err) then
  begin Writeln('form source FAILED: ', Err); Halt(1); end;
  Writeln('form class = ', FormClass);

  DroidDefaults(O);
  O.Package := 'org.rad6studio.cppmixed';
  O.OutApk := OutApk;
  O.RtlDir := RtlDir;
  O.AppLabel := 'CppMixed';
  O.Debuggable := True;
  O.DebugKey := DebugKey;
  R := CppMixedBuild(O, CppSrc, 'CppAndroidForm.cpp', 'Forms, StdCtrls', DexSize, ApkSize);
  if not R.Ok then
  begin Writeln('FAILED: ', R.ErrorText, ' @', R.ErrorFile, ':', R.ErrorLine); Halt(1); end;
  Writeln('CPP MIXED BUILD OK  dex=', DexSize, ' apk=', ApkSize);
end.
