{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Variants;

{ D6 Studio's Variants for Android programs: Delphi 7's routines on Variants - their type, Null and Unassigned, text,
  conversions, variant arrays. A Variant is System's: a boxed Integer, Int64, Double, Boolean or string,
  Null, Unassigned or a variant array; System's helpers convert and compute. }

interface

function VarType(const V: Variant): TVarType;
function VarIsNull(const V: Variant): Boolean;
function VarIsEmpty(const V: Variant): Boolean;
function VarIsClear(const V: Variant): Boolean;
function VarIsArray(const V: Variant): Boolean;
function VarIsNumeric(const V: Variant): Boolean;
function VarIsOrdinal(const V: Variant): Boolean;
function VarIsFloat(const V: Variant): Boolean;
function VarIsStr(const V: Variant): Boolean;
{ Null and Unassigned as '' }
function VarToStr(const V: Variant): string;
function VarToStrDef(const V: Variant; const ADefault: string): string;
function VarToWideStr(const V: Variant): WideString;
function VarAsType(const V: Variant; AVarType: TVarType): Variant;
procedure VarClear(var V: Variant);
function Null: Variant;
function Unassigned: Variant;
{ a variant array of Variants: Bounds each dimension's low and high index, [0, 9] or [1, 3, 0, 4] }
function VarArrayCreate(const Bounds: array of Integer; AVarType: TVarType): Variant;
function VarArrayOf(const Values: array of Variant): Variant;
function VarArrayDimCount(const A: Variant): Integer;
function VarArrayLowBound(const A: Variant; Dim: Integer): Integer;
function VarArrayHighBound(const A: Variant; Dim: Integer): Integer;

implementation

function VarType(const V: Variant): TVarType;
begin
  Result := _VarType(V);
end;

function VarIsNull(const V: Variant): Boolean;
begin
  Result := _VarType(V) = varNull;
end;

function VarIsEmpty(const V: Variant): Boolean;
begin
  Result := _VarType(V) = varEmpty;
end;

function VarIsClear(const V: Variant): Boolean;
begin
  Result := _VarType(V) = varEmpty;
end;

function VarIsArray(const V: Variant): Boolean;
begin
  Result := (_VarType(V) and varArray) <> 0;
end;

function VarIsOrdinal(const V: Variant): Boolean;
begin
  Result := _VarType(V) in [varInteger, varInt64, varBoolean];
end;

function VarIsFloat(const V: Variant): Boolean;
begin
  Result := _VarType(V) = varDouble;
end;

function VarIsNumeric(const V: Variant): Boolean;
begin
  Result := _VarType(V) in [varInteger, varInt64, varDouble];
end;

function VarIsStr(const V: Variant): Boolean;
begin
  Result := _VarType(V) = varString;
end;

function VarToStr(const V: Variant): string;
begin
  Result := VarToStrDef(V, '');
end;

function VarToStrDef(const V: Variant; const ADefault: string): string;
begin
  if _VarType(V) in [varEmpty, varNull] then Result := ADefault else Result := _VarToStr(V);
end;

{ a WideString is a string on Android }
function VarToWideStr(const V: Variant): WideString;
begin
  Result := VarToStrDef(V, '');
end;

function VarAsType(const V: Variant; AVarType: TVarType): Variant;
begin
  case AVarType and varTypeMask of
    varEmpty: Result := Unassigned;
    varNull: Result := Null;
    varSmallint, varInteger, varShortInt, varByte, varWord: Result := _VarToInt(V);
    varLongWord, varInt64: Result := _VarToInt64(V);
    varSingle, varDouble, varCurrency, varDate: Result := _VarToFloat(V);
    varBoolean: Result := _VarToBool(V);
    varOleStr, varString: Result := _VarToStr(V);
  else
    Result := V;
  end;
end;

procedure VarClear(var V: Variant);
begin
  V := Unassigned;
end;

function Null: Variant;
begin
  Result := Variant(_VarNull);
end;

function Unassigned: Variant;
var
  O: JObject;
begin
  O := nil;
  Result := Variant(O);
end;

{ the variant array of V, else an error }
function ArrayOf(const V: Variant): TVarArray;
begin
  if not VarIsArray(V) then _VarCastError(V, 'Array of Variant');
  Result := TVarArray(JObject(V));
end;

function VarArrayCreate(const Bounds: array of Integer; AVarType: TVarType): Variant;
var
  A: TVarArray;
  D, Dims, Size: Integer;
begin
  Dims := Length(Bounds) div 2;
  if (Dims = 0) or Odd(Length(Bounds)) then raise JRuntimeException.Create('Invalid variant array bounds');
  A := TVarArray.Create;
  SetLength(A.Lows, Dims);
  SetLength(A.Counts, Dims);
  Size := 1;
  for D := 0 to Dims - 1 do
  begin
    A.Lows[D] := Bounds[2 * D];
    A.Counts[D] := Bounds[2 * D + 1] - Bounds[2 * D] + 1;
    Size := Size * A.Counts[D];
  end;
  SetLength(A.Items, Size);
  Result := Variant(JObject(A));
end;

function VarArrayOf(const Values: array of Variant): Variant;
var
  A: TVarArray;
  I: Integer;
begin
  A := TVarArray.Create;
  SetLength(A.Lows, 1);
  SetLength(A.Counts, 1);
  A.Lows[0] := 0;
  A.Counts[0] := Length(Values);
  SetLength(A.Items, Length(Values));
  for I := 0 to Length(Values) - 1 do
    A.Items[I] := _VarCopy(Values[I]);
  Result := Variant(JObject(A));
end;

function VarArrayDimCount(const A: Variant): Integer;
begin
  if VarIsArray(A) then Result := Length(ArrayOf(A).Lows) else Result := 0;
end;

function VarArrayLowBound(const A: Variant; Dim: Integer): Integer;
begin
  Result := ArrayOf(A).Lows[Dim - 1];
end;

function VarArrayHighBound(const A: Variant; Dim: Integer): Integer;
begin
  Result := ArrayOf(A).Lows[Dim - 1] + ArrayOf(A).Counts[Dim - 1] - 1;
end;

end.