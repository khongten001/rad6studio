program TestCppMultiBase;
{$APPTYPE CONSOLE}
// F8c (device-free): a C++ class with more than one base is refused (single inheritance only) instead of silently
// dropping the extra base. Lowers a double-base source and a single-base source and checks the rule fires only on the
// former. Prints "CPP MULTIBASE OK".
uses
  SysUtils, Classes, SdDroidCpp, SdDroidGen;

function Lower(const Src: string; out HasMultiErr: Boolean; out Ok: Boolean): TStrings;
var
  Prog: TSdIrProgram;
  I: Integer;
begin
  HasMultiErr := False;
  Ok := SdCppLowerToIrExt(Src, 'T.cpp', 'TUnit', nil, nil, nil, Prog, Result);
  if Prog <> nil then Prog.Free;
  for I := 0 to Result.Count - 1 do
    if Pos('Only one base class', Result[I]) > 0 then HasMultiErr := True;
end;

var
  Errs: TStrings;
  HasMulti, Ok: Boolean;
  Fail: Integer;

  procedure Expect(const Name, Src: string; WantMulti: Boolean);
  var
    K: Integer;
  begin
    Errs := Lower(Src, HasMulti, Ok);
    try
      if HasMulti <> WantMulti then
      begin
        Writeln('FAIL ', Name, ': multi-error=', HasMulti, ' want ', WantMulti);
        for K := 0 to Errs.Count - 1 do Writeln('   ', Errs[K]);
        Inc(Fail);
      end
      else
        Writeln('ok ', Name, ': multi-error=', HasMulti, ' (lowered=', Ok, ')');
    finally
      Errs.Free;
    end;
  end;

begin
  Fail := 0;
  Expect('double base',
    'class A { public: int a; };'#10 +
    'class B { public: int b; };'#10 +
    'class C : public A, public B { public: int c; };'#10, True);
  Expect('single base',
    'class A { public: int a; };'#10 +
    'class C : public A { public: int c; };'#10, False);
  Expect('no base',
    'class C { public: int c; };'#10, False);
  if Fail = 0 then Writeln('CPP MULTIBASE OK') else begin Writeln('CPP MULTIBASE FAIL ', Fail); Halt(1); end;
end.
