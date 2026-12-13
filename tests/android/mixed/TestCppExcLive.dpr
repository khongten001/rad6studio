program TestCppExcLive;
{$APPTYPE CONSOLE}
// F7h (device): build a C++ Android app whose work() throws a user exception inside a try/catch forever, so a debugger
// attached to the running app can observe the throw (a JDWP exception event at a program class, flagged caught).
//   class MyErr { MyErr() {} };        // its base becomes Throwable (it is thrown)
//   int work() { int n=0; while(true){ try{ MyErr *e=new MyErr(); throw e; } catch(MyErr *x){ n=n+1; } } return n; }
// Usage: TestCppExcLive <RtlDir> <OutApk> <DebugKey>  -> "CPP EXC APK OK <path>"
uses
  SysUtils, SdDroidBuild;

const
  CppSrc =
    'class MyErr {'#10 +
    'public:'#10 +
    '  MyErr() { }'#10 +
    '};'#10 +
    'int work() {'#10 +
    '  int n = 0;'#10 +
    '  while (true) {'#10 +
    '    try {'#10 +
    '      MyErr *e = new MyErr();'#10 +
    '      throw e;'#10 +
    '    } catch (MyErr *x) {'#10 +
    '      n = n + 1;'#10 +
    '    }'#10 +
    '  }'#10 +
    '  return n;'#10 +
    '}'#10 +
    'int main() {'#10 +
    '  int r = work();'#10 +
    '  return r;'#10 +
    '}'#10;

var
  O: TDroidBuildOptions;
  R: TDroidBuildResult;
  D, A: Integer;
begin
  if ParamCount < 3 then begin Writeln('usage: TestCppExcLive <RtlDir> <OutApk> <DebugKey>'); Halt(2); end;
  DroidDefaults(O);
  O.Package := 'org.rad6studio.cppexclive';
  O.OutApk := ParamStr(2);
  O.RtlDir := ParamStr(1);
  O.DebugKey := ParamStr(3);
  O.AppLabel := 'CppExcLive';
  O.Debuggable := True;
  R := CppMixedBuild(O, CppSrc, 'ExcLive.cpp', 'Classes', D, A);
  if not R.Ok then begin Writeln('BUILD FAILED: ', R.ErrorText); Halt(1); end;
  Writeln('CPP EXC APK OK ', O.OutApk, '  dex=', D, ' bytes=', A);
end.
