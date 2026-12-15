{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

library LibraryDemo;

{ An Android library: Delphi 6 Pascal for the apps Android Studio makes. Built, it is LibraryDemo.aar; an app adds it
  (implementation(files("libs/LibraryDemo.aar")) in its build.gradle.kts) and calls the routines its exports clause
  names as the static methods of org.rad6studio.demos.library.LibraryDemo - LibraryDemo.ToRoman(2026) in Kotlin or Java. }

uses
  SysUtils, StrUtils;

{ N in Roman numerals: 1 to 3999, else '' }
function ToRoman(N: Integer): string;
const
  Values: array[0..12] of Integer = (1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1);
  Numerals: array[0..12] of string = ('M', 'CM', 'D', 'CD', 'C', 'XC', 'L', 'XL', 'X', 'IX', 'V', 'IV', 'I');
var
  I: Integer;
begin
  Result := '';
  if (N < 1) or (N > 3999) then Exit;
  for I := 0 to High(Values) do
    while N >= Values[I] do
    begin
      Result := Result + Numerals[I];
      Dec(N, Values[I]);
    end;
end;

{ the words of S: runs of letters and digits }
function WordCount(const S: string): Integer;
var
  I: Integer;
  InWord: Boolean;
begin
  Result := 0;
  InWord := False;
  for I := 1 to Length(S) do
    if (UpCase(S[I]) in ['A'..'Z', '0'..'9']) or (S[I] > #127) then
    begin
      if not InWord then Inc(Result);
      InWord := True;
    end
    else
      InWord := False;
end;

function CelsiusToFahrenheit(C: Double): Double;
begin
  Result := C * 9 / 5 + 32;
end;

{ S with its words' first letters in capitals }
function TitleCase(const S: string): string;
var
  I: Integer;
begin
  Result := LowerCase(S);
  for I := 1 to Length(Result) do
    if (I = 1) or (Result[I - 1] = ' ') then Result[I] := UpCase(Result[I]);
end;

function IsLeapYear(Year: Integer): Boolean;
begin
  Result := SysUtils.IsLeapYear(Year);
end;

exports
  ToRoman, WordCount, CelsiusToFahrenheit, TitleCase, IsLeapYear;

begin
end.