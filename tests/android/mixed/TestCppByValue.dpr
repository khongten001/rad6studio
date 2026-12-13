program TestCppByValue;
{$APPTYPE CONSOLE}
// F8e (device-free): a class passed BY VALUE (a parameter, or a return type) is refused - it would be a reference, not a
// copy; a class by POINTER or REFERENCE parameter is fine, and a stack object (a local 'Foo f;') stays supported.
// Prints "CPP BYVALUE OK".
uses
  SysUtils, Classes, SdDroidCpp, SdDroidGen;

function HasByValueErr(const Src: string; out Lowered: Boolean): Boolean;
var
  Prog: TSdIrProgram;
  I: Integer;
  Errs: TStrings;
begin
  Result := False;
  Lowered := False;
  Errs := nil;
  Lowered := SdCppLowerToIrExt(Src, 'T.cpp', 'TUnit', nil, nil, nil, Prog, Errs);
  if Prog <> nil then Prog.Free;
  for I := 0 to Errs.Count - 1 do
    if Pos('passed by value', Errs[I]) > 0 then Result := True;
  Errs.Free;
end;

var
  Fail: Integer;

  procedure Expect(const Name, Src: string; WantErr: Boolean);
  var
    Got, Lowered: Boolean;
  begin
    Got := HasByValueErr(Src, Lowered);
    if Got <> WantErr then
    begin
      Writeln('FAIL ', Name, ': by-value-error=', Got, ' want ', WantErr, ' (lowered=', Lowered, ')');
      Inc(Fail);
    end
    else
      Writeln('ok ', Name, ': by-value-error=', Got, ' (lowered=', Lowered, ')');
  end;

const
  Cls = 'class Foo { public: int a; };'#10;

begin
  Fail := 0;
  Expect('param by value (reject)',
    Cls + 'int use(Foo f) { return f.a; }'#10, True);
  Expect('param by pointer (ok)',
    Cls + 'int use(Foo *f) { return f->a; }'#10, False);
  Expect('param by reference (ok)',
    Cls + 'int use(Foo &f) { return f.a; }'#10, False);
  Expect('return by value (reject)',
    Cls + 'Foo make() { Foo x; return x; }'#10, True);
  Expect('stack object local (ok)',
    Cls + 'int use() { Foo x; x.a = 3; return x.a; }'#10, False);
  Expect('int param (ok)',
    'int add(int a, int b) { return a + b; }'#10, False);
  Expect('operator by-value operand (ok)',
    'class N { public: int f; N() { f = 0; } int operator+(N o) { return f + o.f; } };'#10, False);
  if Fail = 0 then Writeln('CPP BYVALUE OK') else begin Writeln('CPP BYVALUE FAIL ', Fail); Halt(1); end;
end.
