program TestCppDiagAndroid;
{$APPTYPE CONSOLE}
// F8g (device-free): the C++ Error-Insight Android branch. ScanCppAndroidErrors (SdCppDiag) turns the Android refusals
// (SdDroidCppRules) of a source into Error-Insight entries (line, kind, message) at the right lines, so the C++ editor
// warns of them for an Android project instead of showing bcc32's (irrelevant) diagnostics.
// Prints "CPP DIAG ANDROID OK".
uses
  SysUtils, SdCodeInsight, SdCppDiag;

const
  Src =
    '#include <windows.h>'#13#10 +   // 1: Windows API
    'int main() {'#13#10 +           // 2
    '  __asm { nop }'#13#10 +        // 3: asm
    '  // __asm here is a comment, ignored'#13#10 +   // 4
    '  return 0;'#13#10 +            // 5
    '}'#13#10;                        // 6

var
  E: TCIErrors;
  C, I, Fail: Integer;
  HasWindows, HasAsm, HasComment: Boolean;
begin
  Fail := 0;
  ScanCppAndroidErrors('T.cpp', Src, E, C);
  Writeln('findings=', C);
  for I := 0 to C - 1 do
    Writeln('  line ', E[I].Line, ' [', Ord(E[I].Kind), '] ', E[I].Msg);
  HasWindows := False; HasAsm := False; HasComment := False;
  for I := 0 to C - 1 do
  begin
    if (E[I].Line = 1) and (Pos('Windows API', E[I].Msg) > 0) then HasWindows := True;
    if (E[I].Line = 3) and (Pos('asm', LowerCase(E[I].Msg)) > 0) then HasAsm := True;
    if E[I].Line = 4 then HasComment := True;
  end;
  if C <> 2 then begin Writeln('FAIL count=', C, ' want 2'); Inc(Fail); end;
  if not HasWindows then begin Writeln('FAIL no Windows API finding at line 1'); Inc(Fail); end;
  if not HasAsm then begin Writeln('FAIL no asm finding at line 3'); Inc(Fail); end;
  if HasComment then begin Writeln('FAIL a finding on the comment line 4'); Inc(Fail); end;
  if Fail = 0 then Writeln('CPP DIAG ANDROID OK') else begin Writeln('CPP DIAG ANDROID FAIL ', Fail); Halt(1); end;
end.
