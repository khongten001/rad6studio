program TestCppRules;
{$APPTYPE CONSOLE}
// F8a (device-free): the C++ Android rule scanner SdDroidCppRules. Each refused construct is reported with its line and
// message; comments are ignored; clean code gives nothing. Prints "CPP RULES OK <n>" on success.
uses
  SysUtils, SdDroidCppRules;

var
  N, Fail: Integer;

  function Has(const F: TAndroidCppFindings; Line: Integer; Kind: TSdCppRuleKind): Boolean;
  var I: Integer;
  begin
    Result := False;
    for I := 0 to High(F) do
      if (F[I].Line = Line) and (F[I].Kind = Kind) then begin Result := True; Exit; end;
  end;

  procedure Chk(const Name, Src: string; ExpectCount: Integer;
    L1: Integer; K1: TSdCppRuleKind; HasK1: Boolean);
  var F: TAndroidCppFindings; C: Integer;
  begin
    Inc(N);
    C := ScanAndroidSource(Src, F);
    if C <> ExpectCount then
    begin
      Writeln('FAIL ', Name, ': count=', C, ' want ', ExpectCount, #13#10, FindingsText(F)); Inc(Fail); Exit;
    end;
    if HasK1 and not Has(F, L1, K1) then
    begin Writeln('FAIL ', Name, ': missing ', Ord(K1), ' at line ', L1, #13#10, FindingsText(F)); Inc(Fail); Exit; end;
    if (not HasK1) and (ExpectCount > 0) and Has(F, L1, K1) then
    begin Writeln('FAIL ', Name, ': unexpected ', Ord(K1), ' at line ', L1); Inc(Fail); Exit; end;
  end;

begin
  N := 0; Fail := 0;
  try
    Chk('asm', 'int main() {'#13#10'  __asm { nop }'#13#10'  return 0;'#13#10'}', 1, 2, crAsm, True);
    Chk('dllexport', '__declspec(dllexport) void f();', 1, 1, crExports, True);
    Chk('windows include', '#include <windows.h>'#13#10'int main() { return 0; }', 1, 1, crWindows, True);
    Chk('Winapi', 'int x = Winapi.GetTickCount();', 1, 1, crWindows, True);
    Chk('WinMain', 'int WINAPI WinMain(int a) { return 0; }', 1, 1, crWindows, True);
    Chk('message map', 'BEGIN_MESSAGE_MAP(TForm1, TForm)'#13#10'END_MESSAGE_MAP(TForm1, TForm)', 2, 1, crMessageMap, True);
    Chk('template', 'template <class T> T maxx(T a, T b) { return a; }', 1, 1, crTemplates, True);
    Chk('reinterpret int', 'void *p = 0;'#13#10'int n = reinterpret_cast<int>(p);', 1, 2, crPointerInt, True);
    Chk('intptr cast', 'long n = (intptr_t)p;', 1, 1, crPointerInt, True);
    Chk('legit reinterpret', 'TForm1 *f = reinterpret_cast<TForm1 *>(p);', 0, 0, crPointerInt, False);
    { comments are ignored }
    Chk('asm in // comment', 'int main() { // __asm and BEGIN_MESSAGE_MAP are fine here'#13#10'  return 0; }', 0, 0, crAsm, False);
    Chk('asm in /* */ comment',
      '/*'#13#10'  __asm nop'#13#10'  #include <windows.h>'#13#10'*/'#13#10'int main() { return 0; }', 0, 0, crAsm, False);
    { clean code }
    Chk('clean', 'class TForm1 : public TForm {'#13#10'  void OnTap() { Label1->Caption = "hi"; }'#13#10'};',
      0, 0, crAsm, False);
    if Fail = 0 then Writeln('CPP RULES OK ', N) else begin Writeln('CPP RULES FAIL ', Fail, '/', N); Halt(1); end;
  except
    on E: Exception do begin Writeln('EXCEPTION: ', E.Message); Halt(2); end;
  end;
end.
