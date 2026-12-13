{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdDroidCppExpr;

{ D6 Studio - a small evaluator of C++ expressions for the Android debugger's Evaluate and Modify. It parses the
  expression subset a debugger needs - literals, names, members (a.b, a->b), elements (a[i]), the arithmetic, bitwise,
  relational and logical operators, parentheses and casts - and computes a value. Names, members and elements are read
  through an environment (TSdCppEvalEnv) that the debug session supplies, so the same evaluator works over JDWP values.
  When the whole expression is a single assignable name/member/element, its place is returned, which is what Modify
  writes to. }

interface

uses
  SysUtils, SdDbgJdwp;

type
  { where an assignable value lives (what Modify changes) }
  TSdCppPlaceKind = (cpNone, cpSlot, cpField, cpStatic, cpElement);
  TSdCppPlace = record
    Kind: TSdCppPlaceKind;
    Slot, Index: Integer;
    Obj, Cls, Field: TJdwpId;
  end;

  { what the evaluator reads through: a name, a member of a value, an element of an array, string helpers. The debug
    session implements these over the JDWP values of the frame and its objects. }
  TSdCppEvalEnv = class
  public
    { a name in scope (a local, the frame's result, a member of this, a global): its value, signature and place }
    function Name(const N: string; out V: TJdwpValue; out Sig: string; out Place: TSdCppPlace): Boolean; virtual; abstract;
    { the member N of the value Recv (of signature RecvSig): its value, signature and place (a field) }
    function Field(const Recv: TJdwpValue; const RecvSig, N: string; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; virtual; abstract;
    { the element Idx of the array value Arr (of signature ArrSig): its value, signature and place }
    function Element(const Arr: TJdwpValue; const ArrSig: string; Idx: Integer; out V: TJdwpValue; out Sig: string;
      out Place: TSdCppPlace): Boolean; virtual; abstract;
    { a new string value for a string literal }
    function MakeString(const S: string): TJdwpValue; virtual; abstract;
    { 'a' == 'b' for two string values }
    function StringEquals(const A, B: TJdwpValue): Boolean; virtual; abstract;
  end;

  { Evaluate Expr. False with Err on an error. When the whole expression is a single assignable name/member/element,
    Place is its place (for Modify) and Assignable is True; otherwise Assignable is False and Place is cpNone. }
  function SdCppEval(Env: TSdCppEvalEnv; const Expr: string; out V: TJdwpValue; out Sig: string;
    out Place: TSdCppPlace; out Assignable: Boolean; out Err: string): Boolean;

{ the JVM signature a computed value carries: I, J, D, Z, C, or a class/array signature }
function SdCppValueSig(const V: TJdwpValue; const GivenSig: string): string;

implementation

type
  { a value the evaluator computes: its JDWP value, signature and (when it is an lvalue) its place }
  TSdCppVal = record
    V: TJdwpValue;
    Sig: string;
    Place: TSdCppPlace;
  end;

  TSdCppEval = class
  private
    FEnv: TSdCppEvalEnv;
    FS: string;
    FP: Integer;
    FErr: string;
    function Eof: Boolean;
    procedure SkipSp;
    function PeekChar: Char;
    function AcceptOp(const Op: string): Boolean;
    function PeekOp(const Op: string): Boolean;
    function ParseBinary(MinPrec: Integer): TSdCppVal;
    function ParseUnary: TSdCppVal;
    function ParsePrimary: TSdCppVal;
    function ParseIdentPath: TSdCppVal;
    function ParseNumber: TSdCppVal;
    function OpPrec(const Op: string): Integer;
    function NextOp: string;               // the binary operator at the cursor (longest match), '' if none
    function ApplyOp(const Op: string; const L, R: TSdCppVal): TSdCppVal;
    function ApplyCast(const TypeName: string; const X: TSdCppVal): TSdCppVal;
    function IsTypeName(const S: string): Boolean;
  public
    constructor Create(Env: TSdCppEvalEnv; const S: string);
    property Err: string read FErr;
  end;

{ ---- value helpers ---- }

function IsFloatTag(T: Char): Boolean;
begin
  Result := (T = 'F') or (T = 'D');
end;

function IsIntTag(T: Char): Boolean;
begin
  Result := (T = 'B') or (T = 'C') or (T = 'S') or (T = 'I') or (T = 'J') or (T = 'Z');
end;

function AsInt(const V: TJdwpValue): Int64;
begin
  if IsFloatTag(V.Tag) then Result := Trunc(V.Float) else Result := V.Int;
end;

function AsFloat(const V: TJdwpValue): Double;
begin
  if IsFloatTag(V.Tag) then Result := V.Float else Result := V.Int;
end;

function BoolVal(B: Boolean): TJdwpValue;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Tag := 'Z';
  if B then Result.Int := 1 else Result.Int := 0;
end;

function IntVal(X: Int64): TJdwpValue;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Tag := 'J';
  Result.Int := X;
end;

function DblVal(X: Double): TJdwpValue;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Tag := 'D';
  Result.Float := X;
end;

function ValSig(const V: TJdwpValue): string;
begin
  case V.Tag of
    'Z': Result := 'Z';
    'C': Result := 'C';
    'B': Result := 'B';
    'S': Result := 'S';
    'I': Result := 'I';
    'J': Result := 'J';
    'F': Result := 'F';
    'D': Result := 'D';
    's': Result := 'Ljava/lang/String;';
  else
    Result := 'I';
  end;
end;

function SdCppValueSig(const V: TJdwpValue; const GivenSig: string): string;
begin
  if (V.Tag = 's') then Result := 'Ljava/lang/String;'
  else if (V.Tag = 'L') or (V.Tag = '[') then Result := GivenSig
  else Result := ValSig(V);
end;

{ ---- TSdCppEval ---- }

constructor TSdCppEval.Create(Env: TSdCppEvalEnv; const S: string);
begin
  inherited Create;
  FEnv := Env;
  FS := S;
  FP := 1;
  FErr := '';
end;

function TSdCppEval.Eof: Boolean;
begin
  Result := FP > Length(FS);
end;

procedure TSdCppEval.SkipSp;
begin
  while (FP <= Length(FS)) and (FS[FP] in [' ', #9, #13, #10]) do Inc(FP);
end;

function TSdCppEval.PeekChar: Char;
begin
  if FP <= Length(FS) then Result := FS[FP] else Result := #0;
end;

function TSdCppEval.PeekOp(const Op: string): Boolean;
begin
  Result := (Op <> '') and (FP + Length(Op) - 1 <= Length(FS)) and (Copy(FS, FP, Length(Op)) = Op);
end;

function TSdCppEval.AcceptOp(const Op: string): Boolean;
begin
  if PeekOp(Op) then begin Inc(FP, Length(Op)); Result := True; end
  else Result := False;
end;

function TSdCppEval.IsTypeName(const S: string): Boolean;
var T: string;
begin
  T := LowerCase(Trim(S));
  Result := (T = 'int') or (T = 'char') or (T = 'short') or (T = 'long') or (T = 'unsigned') or
    (T = 'signed') or (T = 'bool') or (T = 'float') or (T = 'double') or (T = '__int64') or
    (T = 'long long') or (T = 'wchar_t') or (T = 'string') or (T = 'ansistring') or (T = 'void') or
    (T = 'unsigned int') or (T = 'unsigned char') or (T = 'unsigned long') or (T = 'unsigned short');
end;

function TSdCppEval.OpPrec(const Op: string): Integer;
begin
  if (Op = '||') then Result := 4
  else if (Op = '&&') then Result := 5
  else if (Op = '|') then Result := 6
  else if (Op = '^') then Result := 7
  else if (Op = '&') then Result := 8
  else if (Op = '==') or (Op = '!=') then Result := 9
  else if (Op = '<') or (Op = '>') or (Op = '<=') or (Op = '>=') then Result := 10
  else if (Op = '<<') or (Op = '>>') then Result := 11
  else if (Op = '+') or (Op = '-') then Result := 12
  else if (Op = '*') or (Op = '/') or (Op = '%') then Result := 13
  else Result := 0;
end;

function TSdCppEval.NextOp: string;
begin
  { longest match first }
  if PeekOp('<<') then Result := '<<'
  else if PeekOp('>>') then Result := '>>'
  else if PeekOp('<=') then Result := '<='
  else if PeekOp('>=') then Result := '>='
  else if PeekOp('==') then Result := '=='
  else if PeekOp('!=') then Result := '!='
  else if PeekOp('&&') then Result := '&&'
  else if PeekOp('||') then Result := '||'
  else if PeekOp('+') or PeekOp('-') then Result := Copy(FS, FP, 1)
  else if PeekOp('*') or PeekOp('/') or PeekOp('%') then Result := Copy(FS, FP, 1)
  else if PeekOp('<') or PeekOp('>') then Result := Copy(FS, FP, 1)
  else if PeekOp('&') then Result := '&'
  else if PeekOp('|') then Result := '|'
  else if PeekOp('^') then Result := '^'
  else Result := '';
end;

function TSdCppEval.ApplyOp(const Op: string; const L, R: TSdCppVal): TSdCppVal;
var
  LF, RF: Boolean;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Place.Kind := cpNone;
  LF := IsFloatTag(L.V.Tag);
  RF := IsFloatTag(R.V.Tag);
  if (Op = '+') or (Op = '-') or (Op = '*') or (Op = '/') then
  begin
    if LF or RF then
    begin
      Result.V := DblVal(0); Result.Sig := 'D';
      if Op = '+' then Result.V.Float := AsFloat(L.V) + AsFloat(R.V)
      else if Op = '-' then Result.V.Float := AsFloat(L.V) - AsFloat(R.V)
      else if Op = '*' then Result.V.Float := AsFloat(L.V) * AsFloat(R.V)
      else if AsFloat(R.V) = 0 then begin FErr := 'division by zero'; Result.V.Float := 0; end
      else Result.V.Float := AsFloat(L.V) / AsFloat(R.V);
    end
    else
    begin
      Result.V := IntVal(0); Result.Sig := 'J';
      if Op = '+' then Result.V.Int := AsInt(L.V) + AsInt(R.V)
      else if Op = '-' then Result.V.Int := AsInt(L.V) - AsInt(R.V)
      else if Op = '*' then Result.V.Int := AsInt(L.V) * AsInt(R.V)
      else if AsInt(R.V) = 0 then begin FErr := 'division by zero'; Result.V.Int := 0; end
      else Result.V.Int := AsInt(L.V) div AsInt(R.V);
    end;
  end
  else if Op = '%' then
  begin
    if AsInt(R.V) = 0 then begin FErr := 'division by zero'; Result.V := IntVal(0); end
    else Result.V := IntVal(AsInt(L.V) mod AsInt(R.V));
    Result.Sig := 'J';
  end
  else if (Op = '&') or (Op = '|') or (Op = '^') or (Op = '<<') or (Op = '>>') then
  begin
    if Op = '&' then Result.V := IntVal(AsInt(L.V) and AsInt(R.V))
    else if Op = '|' then Result.V := IntVal(AsInt(L.V) or AsInt(R.V))
    else if Op = '^' then Result.V := IntVal(AsInt(L.V) xor AsInt(R.V))
    else if Op = '<<' then Result.V := IntVal(AsInt(L.V) shl (AsInt(R.V) and 63))
    else Result.V := IntVal(AsInt(L.V) shr (AsInt(R.V) and 63));
    Result.Sig := 'J';
  end
  else if (Op = '==') or (Op = '!=') then
  begin
    if (L.V.Tag = 's') and (R.V.Tag = 's') then
    begin
      if Op = '==' then Result.V := BoolVal(FEnv.StringEquals(L.V, R.V))
      else Result.V := BoolVal(not FEnv.StringEquals(L.V, R.V));
    end
    else if LF or RF then
    begin
      if Op = '==' then Result.V := BoolVal(AsFloat(L.V) = AsFloat(R.V))
      else Result.V := BoolVal(AsFloat(L.V) <> AsFloat(R.V));
    end
    else
    begin
      if Op = '==' then Result.V := BoolVal(AsInt(L.V) = AsInt(R.V))
      else Result.V := BoolVal(AsInt(L.V) <> AsInt(R.V));
    end;
    Result.Sig := 'Z';
  end
  else if (Op = '<') or (Op = '>') or (Op = '<=') or (Op = '>=') then
  begin
    if LF or RF then
    begin
      if Op = '<' then Result.V := BoolVal(AsFloat(L.V) < AsFloat(R.V))
      else if Op = '>' then Result.V := BoolVal(AsFloat(L.V) > AsFloat(R.V))
      else if Op = '<=' then Result.V := BoolVal(AsFloat(L.V) <= AsFloat(R.V))
      else Result.V := BoolVal(AsFloat(L.V) >= AsFloat(R.V));
    end
    else
    begin
      if Op = '<' then Result.V := BoolVal(AsInt(L.V) < AsInt(R.V))
      else if Op = '>' then Result.V := BoolVal(AsInt(L.V) > AsInt(R.V))
      else if Op = '<=' then Result.V := BoolVal(AsInt(L.V) <= AsInt(R.V))
      else Result.V := BoolVal(AsInt(L.V) >= AsInt(R.V));
    end;
    Result.Sig := 'Z';
  end
  else if Op = '&&' then Result.V := BoolVal((AsInt(L.V) <> 0) and (AsInt(R.V) <> 0))
  else if Op = '||' then Result.V := BoolVal((AsInt(L.V) <> 0) or (AsInt(R.V) <> 0));
  if (Op = '&&') or (Op = '||') then Result.Sig := 'Z';
end;

function TSdCppEval.ApplyCast(const TypeName: string; const X: TSdCppVal): TSdCppVal;
var T: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Place.Kind := cpNone;
  T := LowerCase(Trim(TypeName));
  if (T = 'double') or (T = 'float') or (T = 'long double') then
  begin
    Result.V := DblVal(AsFloat(X.V));
    if T = 'float' then Result.Sig := 'F' else Result.Sig := 'D';
  end
  else if T = 'bool' then
  begin
    Result.V := BoolVal(AsInt(X.V) <> 0); Result.Sig := 'Z';
  end
  else if T = 'char' then
  begin
    Result.V := IntVal(AsInt(X.V)); Result.V.Tag := 'C'; Result.Sig := 'C';
  end
  else if T = 'wchar_t' then
  begin
    Result.V := IntVal(AsInt(X.V)); Result.V.Tag := 'C'; Result.Sig := 'C';
  end
  else
  begin
    { int, long, short, __int64, ... }
    Result.V := IntVal(AsInt(X.V)); Result.V.Tag := 'J'; Result.Sig := 'J';
  end;
end;

function TSdCppEval.ParseNumber: TSdCppVal;
var
  Start: Integer;
  IsHex: Boolean;
  I: Int64;
  D: Double;
  HasDot, HasExp: Boolean;
  Txt: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Place.Kind := cpNone;
  Start := FP;
  IsHex := PeekOp('0x') or PeekOp('0X');
  if IsHex then Inc(FP, 2);
  HasDot := False; HasExp := False;
  while (FP <= Length(FS)) and (FS[FP] in ['0'..'9', 'a'..'f', 'A'..'F', '.', 'e', 'E', '+', '-']) do
  begin
    if FS[FP] = '.' then HasDot := True;
    if (FS[FP] = 'e') or (FS[FP] = 'E') then
    begin
      if IsHex and (FP + 1 <= Length(FS)) and not (FS[FP + 1] in ['+', '-']) then
      begin { an 'e' hex digit, not an exponent } Inc(FP); Continue; end;
      HasExp := True;
    end;
    if ((FS[FP] = '+') or (FS[FP] = '-')) and not ((FS[FP - 1] = 'e') or (FS[FP - 1] = 'E')) then Break;
    Inc(FP);
  end;
  Txt := Copy(FS, Start, FP - Start);
  if IsHex then
  begin
    I := StrToInt64('$' + Copy(Txt, 3, MaxInt));
    Result.V := IntVal(I); Result.Sig := 'J';
  end
  else if HasDot or HasExp then
  begin
    if not TryStrToFloat(Txt, D) then begin FErr := 'bad number: ' + Txt; D := 0; end;
    Result.V := DblVal(D); Result.Sig := 'D';
  end
  else
  begin
    I := StrToInt64Def(Txt, 0);
    Result.V := IntVal(I); Result.Sig := 'J';
  end;
end;

function TSdCppEval.ParseIdentPath: TSdCppVal;
var
  Start: Integer;
  N: string;
  IdxVal: TSdCppVal;
  OutV: TJdwpValue;
  OutSig: string;
  OutPlace: TSdCppPlace;
  First: Boolean;
begin
  FillChar(Result, SizeOf(Result), 0);
  Start := FP;
  while (FP <= Length(FS)) and (FS[FP] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) do Inc(FP);
  N := Copy(FS, Start, FP - Start);
  First := True;
  Result.Place.Kind := cpNone;
  while True do
  begin
    SkipSp;
    if First then
    begin
      if not FEnv.Name(N, Result.V, Result.Sig, Result.Place) then
      begin FErr := 'unknown identifier: ' + N; Exit; end;
      First := False;
    end
    else if PeekChar = '.' then
    begin
      Inc(FP);
      Start := FP;
      while (FP <= Length(FS)) and (FS[FP] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) do Inc(FP);
      N := Copy(FS, Start, FP - Start);
      if not FEnv.Field(Result.V, Result.Sig, N, OutV, OutSig, OutPlace) then
      begin FErr := 'no member ' + N; Exit; end;
      Result.V := OutV; Result.Sig := OutSig; Result.Place := OutPlace;
    end
    else if PeekChar = '-' then
    begin
      { a->b : the same as a.b in this subset (a class pointer is its object reference) }
      if PeekOp('->') then
      begin
        Inc(FP, 2);
        Start := FP;
        while (FP <= Length(FS)) and (FS[FP] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) do Inc(FP);
        N := Copy(FS, Start, FP - Start);
        if not FEnv.Field(Result.V, Result.Sig, N, OutV, OutSig, OutPlace) then
        begin FErr := 'no member ' + N; Exit; end;
        Result.V := OutV; Result.Sig := OutSig; Result.Place := OutPlace;
      end
      else Break;
    end
    else if PeekChar = '[' then
    begin
      Inc(FP);
      IdxVal := ParseBinary(0);
      if FErr <> '' then Exit;
      SkipSp;
      if not AcceptOp(']') then begin FErr := 'expected ]'; Exit; end;
      if not FEnv.Element(Result.V, Result.Sig, Integer(AsInt(IdxVal.V)), OutV, OutSig, OutPlace) then
      begin FErr := 'no element ' + IntToStr(Integer(AsInt(IdxVal.V))); Exit; end;
      Result.V := OutV; Result.Sig := OutSig; Result.Place := OutPlace;
    end
    else
      Break;
  end;
end;

function TSdCppEval.ParsePrimary: TSdCppVal;
var
  TypeName: string;
  Start: Integer;
  Ch: Char;
  SVal: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Place.Kind := cpNone;
  SkipSp;
  if Eof then begin FErr := 'unexpected end of expression'; Exit; end;
  Ch := PeekChar;
  { parentheses: a cast '(type)X' or a group '(expr)' }
  if Ch = '(' then
  begin
    Inc(FP);
    SkipSp;
    Start := FP;
    while (FP <= Length(FS)) and (FS[FP] in ['A'..'Z', 'a'..'z', '_', ' ', '*']) do Inc(FP);
    TypeName := Trim(Copy(FS, Start, FP - Start));
    SkipSp;
    if (TypeName <> '') and (PeekChar = ')') and IsTypeName(TypeName) then
    begin
      Inc(FP);   { the ')' }
      Result := ParseUnary;
      Result := ApplyCast(TypeName, Result);
      Exit;
    end;
    { a group: put the cursor back inside the parentheses }
    FP := Start;
    Result := ParseBinary(0);
    if FErr <> '' then Exit;
    SkipSp;
    if not AcceptOp(')') then begin FErr := 'expected )'; Exit; end;
    Exit;
  end;
  if Ch = '''' then
  begin
    if FP + 2 <= Length(FS) then
    begin
      Result.V := IntVal(Ord(FS[FP + 1]));
      Result.V.Tag := 'C'; Result.Sig := 'C';
      Inc(FP, 3);
      Exit;
    end;
    FErr := 'bad character literal'; Exit;
  end;
  if Ch = '"' then
  begin
    Inc(FP);
    SVal := '';
    while (FP <= Length(FS)) and (FS[FP] <> '"') do
    begin
      if (FS[FP] = '\') and (FP + 1 <= Length(FS)) then
      begin
        Inc(FP);
        case FS[FP] of
          'n': SVal := SVal + #10;
          't': SVal := SVal + #9;
          'r': SVal := SVal + #13;
        else SVal := SVal + FS[FP];
        end;
      end
      else SVal := SVal + FS[FP];
      Inc(FP);
    end;
    if not AcceptOp('"') then begin FErr := 'unterminated string'; Exit; end;
    Result.V := FEnv.MakeString(SVal);
    Result.Sig := 'Ljava/lang/String;';
    Exit;
  end;
  if (Ch in ['0'..'9']) or (Ch = '.') then
  begin
    Result := ParseNumber;
    Exit;
  end;
  if Ch in ['A'..'Z', 'a'..'z', '_'] then
  begin
    { true / false }
    if (Copy(FS, FP, 4) = 'true') and not ((FP + 4 <= Length(FS)) and (FS[FP + 4] in ['A'..'Z', 'a'..'z', '0'..'9', '_'])) then
    begin Inc(FP, 4); Result.V := BoolVal(True); Result.Sig := 'Z'; Exit; end;
    if (Copy(FS, FP, 5) = 'false') and not ((FP + 5 <= Length(FS)) and (FS[FP + 5] in ['A'..'Z', 'a'..'z', '0'..'9', '_'])) then
    begin Inc(FP, 5); Result.V := BoolVal(False); Result.Sig := 'Z'; Exit; end;
    Result := ParseIdentPath;
    Exit;
  end;
  FErr := 'unexpected character: ' + Ch;
end;

function TSdCppEval.ParseUnary: TSdCppVal;
begin
  SkipSp;
  if AcceptOp('-') then
  begin
    Result := ParseUnary;
    if IsFloatTag(Result.V.Tag) then
    begin Result.V := DblVal(-AsFloat(Result.V)); Result.Sig := 'D'; end
    else
    begin Result.V := IntVal(-AsInt(Result.V)); Result.Sig := 'J'; end;
    Result.Place.Kind := cpNone;
    Exit;
  end;
  if AcceptOp('+') then
  begin Result := ParseUnary; Result.Place.Kind := cpNone; Exit; end;
  if AcceptOp('!') then
  begin
    Result := ParseUnary;
    Result.V := BoolVal(AsInt(Result.V) = 0); Result.Sig := 'Z'; Result.Place.Kind := cpNone;
    Exit;
  end;
  if AcceptOp('~') then
  begin
    Result := ParseUnary;
    Result.V := IntVal(not AsInt(Result.V)); Result.Sig := 'J'; Result.Place.Kind := cpNone;
    Exit;
  end;
  Result := ParsePrimary;
end;

function TSdCppEval.ParseBinary(MinPrec: Integer): TSdCppVal;
var
  R: TSdCppVal;
  Op: string;
  Prec: Integer;
begin
  Result := ParseUnary;
  if FErr <> '' then Exit;
  while True do
  begin
    SkipSp;
    Op := NextOp;
    Prec := OpPrec(Op);
    if (Op = '') or (Prec < MinPrec) then Break;
    Inc(FP, Length(Op));
    R := ParseBinary(Prec + 1);   { left associative }
    if FErr <> '' then Exit;
    Result := ApplyOp(Op, Result, R);
    if FErr <> '' then Exit;
  end;
end;

function SdCppEval(Env: TSdCppEvalEnv; const Expr: string; out V: TJdwpValue; out Sig: string;
  out Place: TSdCppPlace; out Assignable: Boolean; out Err: string): Boolean;
var
  E: TSdCppEval;
  Root: TSdCppVal;
begin
  Result := False;
  FillChar(V, SizeOf(V), 0);
  Sig := '';
  Place.Kind := cpNone;
  Assignable := False;
  Err := '';
  E := TSdCppEval.Create(Env, Trim(Expr));
  try
    Root := E.ParseBinary(0);
    if E.FErr = '' then
    begin
      E.SkipSp;
      if not E.Eof then E.FErr := 'unexpected text after the expression';
    end;
    if E.FErr <> '' then begin Err := E.FErr; Exit; end;
    V := Root.V;
    Sig := Root.Sig;
    if Root.Place.Kind <> cpNone then begin Place := Root.Place; Assignable := True; end;
    Result := True;
  finally
    E.Free;
  end;
end;

end.
