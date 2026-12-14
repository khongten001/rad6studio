{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Types;

{ D6 Studio's Types for Android programs: Delphi 7's points, rectangles and dynamic arrays of numbers, and the routines
  that make them. A TIntegerDynArray is Java's int[], a TSingleDynArray float[], which Android's methods take and
  fill. }

interface

type
  TIntegerDynArray = array of Integer;
  TSingleDynArray = array of Single;
  TStringDynArray = array of string;

  TPoint = record
    X, Y: Integer;
  end;

  TRect = record
    Left, Top, Right, Bottom: Integer;
  end;

  TSize = record
    cx, cy: Integer;
  end;

function Point(AX, AY: Integer): TPoint;
function Rect(ALeft, ATop, ARight, ABottom: Integer): TRect;
function Bounds(ALeft, ATop, AWidth, AHeight: Integer): TRect;

implementation

function Point(AX, AY: Integer): TPoint;
begin
  Result.X := AX;
  Result.Y := AY;
end;

function Rect(ALeft, ATop, ARight, ABottom: Integer): TRect;
begin
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Right := ARight;
  Result.Bottom := ABottom;
end;

function Bounds(ALeft, ATop, AWidth, AHeight: Integer): TRect;
begin
  Result := Rect(ALeft, ATop, ALeft + AWidth, ATop + AHeight);
end;

end.
