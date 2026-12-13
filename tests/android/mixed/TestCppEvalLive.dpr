program TestCppEvalLive;
{$APPTYPE CONSOLE}
// F7f (device): build a C++ Android app whose C++ main() calls work(3) and then spins forever inside work(), so that
// once the app runs there is a C++ frame with live locals (x=3, a=x+1=4, b=a*2=8) to suspend on and evaluate against.
// The Activity CppMixedBuild writes runs the C++ main on the UI thread, so work() stays on the stack.
//
// Usage: TestCppEvalLive <RtlDir> <OutApk> <DebugKey>  -> "CPP EVAL APK OK <path>"
uses
  SysUtils, SdDroidBuild;

const
  CppSrc =
    'int work(int x) {'#10 +        // 1
    '  int a = x + 1;'#10 +         // 2
    '  int b = a * 2;'#10 +         // 3
    '  int spin = 0;'#10 +          // 4
    '  while (true) {'#10 +         // 5
    '    spin = spin + 1;'#10 +     // 6
    '  }'#10 +                      // 7
    '  return a + b;'#10 +          // 8
    '}'#10 +                        // 9
    'int main() {'#10 +             // 10
    '  int r = work(3);'#10 +       // 11
    '  return r;'#10 +              // 12
    '}'#10;                         // 13

var
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  D, A: Integer;
begin
  if ParamCount < 3 then
  begin
    Writeln('usage: TestCppEvalLive <RtlDir> <OutApk> <DebugKey>');
    Halt(2);
  end;
  DroidDefaults(O);
  O.Package := 'org.rad6studio.cppevallive';
  O.OutApk := ParamStr(2);
  O.RtlDir := ParamStr(1);
  O.DebugKey := ParamStr(3);
  O.AppLabel := 'CppEvalLive';
  O.Debuggable := True;
  R := CppMixedBuild(O, CppSrc, 'EvalLive.cpp', 'Classes', D, A);
  if not R.Ok then
  begin
    Writeln('BUILD FAILED: ', R.ErrorText);
    Halt(1);
  end;
  Writeln('CPP EVAL APK OK ', O.OutApk, '  dex=', D, ' bytes=', A);
end.
