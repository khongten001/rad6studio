program TestCppExpr;
{$APPTYPE CONSOLE}
// F7e (device-free): the C++ expression evaluator SdDroidCppExpr, over a fake environment - literals, names, members
// (both . and ->), elements, arithmetic/bitwise/relational/logical operators, casts, strings, and lvalue detection.
// Prints "CPP EXPR OK <n>" on success.
uses
  SysUtils, Classes, SdDbgJdwp, SdDroidCppExpr;

type
  TFakeEnv = class(TSdCppEvalEnv)
  public
    StrTexts: TStringList;   // string value id (as text) -> the text
    constructor Create;
    destructor Destroy; override;
    function Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean; override;
    function Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; override;
    function MakeString(const S: string): TJdwpValue; override;
    function StringEquals(const A, B: TJdwpValue): Boolean; override;
  end;

function IVal(X: Int64): TJdwpValue;
begin FillChar(Result, SizeOf(Result), 0); Result.Tag := 'I'; Result.Int := X; end;
function DVal(X: Double): TJdwpValue;
begin FillChar(Result, SizeOf(Result), 0); Result.Tag := 'D'; Result.Float := X; end;
function OVal(Obj: TJdwpId; Tag: Char): TJdwpValue;
begin FillChar(Result, SizeOf(Result), 0); Result.Tag := Tag; Result.Obj := Obj; end;

constructor TFakeEnv.Create;
begin inherited; StrTexts := TStringList.Create; end;
destructor TFakeEnv.Destroy;
begin StrTexts.Free; inherited; end;

{ a = 10 (slot 1), b = 3 (slot 2), x = 2.5 (slot 3), s = "hi" (slot 4), o = object 200 (slot 5),
  arr = int array 300 = [5,6,7] (slot 6) }
function TFakeEnv.Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean;
begin
  Result := True;
  FillChar(Place, SizeOf(Place), 0); Place.Kind := cpSlot;
  if N = 'a' then begin V := IVal(10); Sig := 'I'; Place.Slot := 1; end
  else if N = 'b' then begin V := IVal(3); Sig := 'I'; Place.Slot := 2; end
  else if N = 'x' then begin V := DVal(2.5); Sig := 'D'; Place.Slot := 3; end
  else if N = 's' then begin V := MakeString('hi'); Sig := 'Ljava/lang/String;'; Place.Slot := 4; end
  else if N = 'o' then begin V := OVal(200, 'L'); Sig := 'LObj;'; Place.Slot := 5; end
  else if N = 'arr' then begin V := OVal(300, '['); Sig := '[I'; Place.Slot := 6; end
  else Result := False;
  if not Result then Place.Kind := cpNone;
end;

function TFakeEnv.Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace): Boolean;
begin
  Result := False;
  FillChar(Place, SizeOf(Place), 0); Place.Kind := cpNone;
  if Recv.Obj = 200 then
  begin
    Place.Kind := cpField; Place.Obj := 200; Place.Field := 1;
    if N = 'n' then begin V := IVal(7); Sig := 'I'; Result := True; end
    else if N = 'd' then begin V := DVal(1.5); Sig := 'D'; Place.Field := 2; Result := True; end;
  end;
end;

function TFakeEnv.Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace): Boolean;
begin
  Result := False;
  FillChar(Place, SizeOf(Place), 0); Place.Kind := cpNone;
  if (Arr.Obj = 300) and (Idx >= 0) and (Idx <= 2) then
  begin
    V := IVal(5 + Idx); Sig := 'I';
    Place.Kind := cpElement; Place.Obj := 300; Place.Index := Idx;
    Result := True;
  end;
end;

function TFakeEnv.MakeString(const S: string): TJdwpValue;
begin
  StrTexts.Add(S);
  Result := OVal(1000 + StrTexts.Count - 1, 's');
end;

function TFakeEnv.StringEquals(const A, B: TJdwpValue): Boolean;
var IA, IB: Int64;
begin
  IA := A.Obj - 1000; IB := B.Obj - 1000;
  Result := (IA >= 0) and (IB >= 0) and (IA < StrTexts.Count) and (IB < StrTexts.Count) and
    (StrTexts[IA] = StrTexts[IB]);
end;

var
  Env: TFakeEnv;
  N, Fail: Integer;

  function AsFloat(const V: TJdwpValue): Double;
  begin
    if (V.Tag = 'F') or (V.Tag = 'D') then Result := V.Float else Result := V.Int;
  end;

  procedure ChkInt(const Expr: string; Want: Int64);
  var V: TJdwpValue; Sig: string; Place: TSdCppPlace; Asg: Boolean; Err: string;
  begin
    Inc(N);
    if not SdCppEval(Env, Expr, V, Sig, Place, Asg, Err) then
    begin Writeln('FAIL ', Expr, ' : error ', Err); Inc(Fail); Exit; end;
    if Trunc(AsFloat(V)) <> Want then
    begin Writeln('FAIL ', Expr, ' : got ', AsFloat(V):0:4, ' want ', Want); Inc(Fail); end;
  end;

  procedure ChkFloat(const Expr: string; Want: Double);
  var V: TJdwpValue; Sig: string; Place: TSdCppPlace; Asg: Boolean; Err: string;
  begin
    Inc(N);
    if not SdCppEval(Env, Expr, V, Sig, Place, Asg, Err) then
    begin Writeln('FAIL ', Expr, ' : error ', Err); Inc(Fail); Exit; end;
    if Abs(AsFloat(V) - Want) > 1e-9 then
    begin Writeln('FAIL ', Expr, ' : got ', AsFloat(V):0:6, ' want ', Want:0:6); Inc(Fail); end;
  end;

  procedure ChkAssign(const Expr: string; Want: Boolean);
  var V: TJdwpValue; Sig: string; Place: TSdCppPlace; Asg: Boolean; Err: string;
  begin
    Inc(N);
    if not SdCppEval(Env, Expr, V, Sig, Place, Asg, Err) then
    begin Writeln('FAIL ', Expr, ' : error ', Err); Inc(Fail); Exit; end;
    if Asg <> Want then
    begin Writeln('FAIL ', Expr, ' : assignable=', Asg, ' want ', Want); Inc(Fail); end;
  end;

begin
  Env := TFakeEnv.Create;
  N := 0; Fail := 0;
  try
    ChkInt('a', 10);
    ChkInt('a + b * 2', 16);
    ChkInt('(a + b) * 2', 26);
    ChkInt('a - b', 7);
    ChkInt('a > b', 1);
    ChkInt('a == 10', 1);
    ChkInt('a != b', 1);
    ChkInt('a / b', 3);            { integer division }
    ChkInt('0x10 + 1', 17);
    ChkInt('~0', -1);
    ChkInt('!a', 0);
    ChkInt('a < 5 || b > 1', 1);
    ChkInt('true && false', 0);
    ChkInt('''A''', 65);
    ChkInt('(int)x', 2);
    ChkInt('arr[0] + arr[2]', 12);
    ChkInt('s == "hi"', 1);
    ChkInt('s != "no"', 1);
    ChkFloat('x * 2', 5.0);
    ChkFloat('x / 2', 1.25);
    ChkFloat('(double)a / 4', 2.5);
    ChkFloat('o.n + o.d', 8.5);
    ChkFloat('o->d', 1.5);
    ChkAssign('a', True);
    ChkAssign('arr[1]', True);
    ChkAssign('o.n', True);
    ChkAssign('a + b', False);
    ChkAssign('arr[0] + 1', False);
    if Fail = 0 then Writeln('CPP EXPR OK ', N) else begin Writeln('CPP EXPR FAIL ', Fail, '/', N); Halt(1); end;
  finally
    Env.Free;
  end;
end.
