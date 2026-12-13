{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}
unit Math;

{ D6 Studio's Math for Android programs: Delphi 7's routines of the unit on java.lang.Math. }

interface

uses
  SysUtils;

function Min(A, B: Integer): Integer; overload;
function Min(A, B: Int64): Int64; overload;
function Min(A, B: Double): Double; overload;
function Max(A, B: Integer): Integer; overload;
function Max(A, B: Int64): Int64; overload;
function Max(A, B: Double): Double; overload;
function Power(Base, Exponent: Double): Double;
function IntPower(Base: Double; Exponent: Integer): Double;
function Floor(X: Double): Integer;
function Ceil(X: Double): Integer;
function Log10(X: Double): Double;
function Log2(X: Double): Double;
function LogN(Base, X: Double): Double;
function Tan(X: Double): Double;
function ArcSin(X: Double): Double;
function ArcCos(X: Double): Double;
function ArcTan2(Y, X: Double): Double;
function Hypot(X, Y: Double): Double;
function DegToRad(Degrees: Double): Double;
function RadToDeg(Radians: Double): Double;
function Sign(X: Double): Integer; overload;
function Sign(X: Integer): Integer; overload;
{ -1, 0 or 1 as A is less than, equal to or greater than B }
function CompareValue(A, B: Int64): Integer; overload;
function CompareValue(A, B: Double): Integer; overload;
function InRange(Value, AMin, AMax: Integer): Boolean; overload;
function InRange(Value, AMin, AMax: Double): Boolean; overload;
function EnsureRange(Value, AMin, AMax: Integer): Integer; overload;
function EnsureRange(Value, AMin, AMax: Double): Double; overload;
function SameValue(A, B: Double; Epsilon: Double = 0): Boolean;
function IsZero(X: Double; Epsilon: Double = 0): Boolean;
function RandomRange(AFrom, ATo: Integer): Integer;
function Sum(const Data: array of Double): Double;
function Mean(const Data: array of Double): Double;
function MaxIntValue(const Data: array of Integer): Integer;
function MinIntValue(const Data: array of Integer): Integer;

implementation

function Min(A, B: Integer): Integer;
begin
  if A < B then Result := A else Result := B;
end;

function Min(A, B: Int64): Int64;
begin
  if A < B then Result := A else Result := B;
end;

function Min(A, B: Double): Double;
begin
  if A < B then Result := A else Result := B;
end;

function Max(A, B: Integer): Integer;
begin
  if A > B then Result := A else Result := B;
end;

function Max(A, B: Int64): Int64;
begin
  if A > B then Result := A else Result := B;
end;

function Max(A, B: Double): Double;
begin
  if A > B then Result := A else Result := B;
end;

function Power(Base, Exponent: Double): Double;
begin
  Result := JMath.pow(Base, Exponent);
end;

function IntPower(Base: Double; Exponent: Integer): Double;
begin
  Result := JMath.pow(Base, Exponent);
end;

function Floor(X: Double): Integer;
begin
  Result := Trunc(JMath.floor(X));
end;

function Ceil(X: Double): Integer;
begin
  Result := Trunc(JMath.ceil(X));
end;

function Log10(X: Double): Double;
begin
  Result := JMath.log10(X);
end;

function Log2(X: Double): Double;
begin
  Result := JMath.log(X) / JMath.log(2);
end;

function LogN(Base, X: Double): Double;
begin
  Result := JMath.log(X) / JMath.log(Base);
end;

function Tan(X: Double): Double;
begin
  Result := JMath.tan(X);
end;

function ArcSin(X: Double): Double;
begin
  Result := JMath.asin(X);
end;

function ArcCos(X: Double): Double;
begin
  Result := JMath.acos(X);
end;

function ArcTan2(Y, X: Double): Double;
begin
  Result := JMath.atan2(Y, X);
end;

function Hypot(X, Y: Double): Double;
begin
  Result := JMath.sqrt(X * X + Y * Y);
end;

function DegToRad(Degrees: Double): Double;
begin
  Result := Degrees * Pi / 180;
end;

function RadToDeg(Radians: Double): Double;
begin
  Result := Radians * 180 / Pi;
end;

function Sign(X: Double): Integer;
begin
  if X > 0 then Result := 1 else if X < 0 then Result := -1 else Result := 0;
end;

function CompareValue(A, B: Int64): Integer;
begin
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function CompareValue(A, B: Double): Integer;
begin
  if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function Sign(X: Integer): Integer;
begin
  if X > 0 then Result := 1 else if X < 0 then Result := -1 else Result := 0;
end;

function InRange(Value, AMin, AMax: Integer): Boolean;
begin
  Result := (Value >= AMin) and (Value <= AMax);
end;

function InRange(Value, AMin, AMax: Double): Boolean;
begin
  Result := (Value >= AMin) and (Value <= AMax);
end;

function EnsureRange(Value, AMin, AMax: Integer): Integer;
begin
  Result := Value;
  if Result < AMin then Result := AMin;
  if Result > AMax then Result := AMax;
end;

function EnsureRange(Value, AMin, AMax: Double): Double;
begin
  Result := Value;
  if Result < AMin then Result := AMin;
  if Result > AMax then Result := AMax;
end;

function SameValue(A, B: Double; Epsilon: Double): Boolean;
begin
  if Epsilon = 0 then Epsilon := Max(Abs(A), Abs(B)) * 1E-12;
  if Epsilon = 0 then Epsilon := 1E-12;
  Result := Abs(A - B) <= Epsilon;
end;

function IsZero(X: Double; Epsilon: Double): Boolean;
begin
  if Epsilon = 0 then Epsilon := 1E-12;
  Result := Abs(X) <= Epsilon;
end;

function RandomRange(AFrom, ATo: Integer): Integer;
begin
  if AFrom > ATo then Result := Random(AFrom - ATo) + ATo else Result := Random(ATo - AFrom) + AFrom;
end;

function Sum(const Data: array of Double): Double;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Data) do Result := Result + Data[I];
end;

function Mean(const Data: array of Double): Double;
begin
  if Length(Data) = 0 then Result := 0 else Result := Sum(Data) / Length(Data);
end;

function MaxIntValue(const Data: array of Integer): Integer;
var
  I: Integer;
begin
  Result := Data[0];
  for I := 1 to High(Data) do
    if Data[I] > Result then Result := Data[I];
end;

function MinIntValue(const Data: array of Integer): Integer;
var
  I: Integer;
begin
  Result := Data[0];
  for I := 1 to High(Data) do
    if Data[I] < Result then Result := Data[I];
end;

end.