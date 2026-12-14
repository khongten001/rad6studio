program TestCppByValue;
{$APPTYPE CONSOLE}
// F8e/F4 (device-free): a CLASS passed by value as a parameter is refused - it would be a reference, not a copy; a
// class by POINTER or REFERENCE parameter is fine, a stack object (a local 'Foo f;') stays supported, and a class
// RETURNED by value is its reference (taken). A STRUCT/UNION by value is a copy, so it is taken as a parameter and a
// return. Prints "CPP BYVALUE OK".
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
  { a class returned 'by value' is its reference (the runtime's classes are references), so it is taken now }
  Expect('return by value (ok, a reference)',
    Cls + 'Foo make() { Foo x; return x; }'#10, False);
  Expect('struct param by value (ok, a copy)',
    'struct Q { int a; };'#10 + 'int use(Q q) { return q.a; }'#10, False);
  Expect('struct return by value (ok, a copy)',
    'struct Q { int a; };'#10 + 'Q make() { Q q; q.a = 1; return q; }'#10, False);
  Expect('stack object local (ok)',
    Cls + 'int use() { Foo x; x.a = 3; return x.a; }'#10, False);
  Expect('int param (ok)',
    'int add(int a, int b) { return a + b; }'#10, False);
  Expect('operator by-value operand (ok)',
    'class N { public: int f; N() { f = 0; } int operator+(N o) { return f + o.f; } };'#10, False);
  if Fail = 0 then Writeln('CPP BYVALUE OK') else begin Writeln('CPP BYVALUE FAIL ', Fail); Halt(1); end;
end.
