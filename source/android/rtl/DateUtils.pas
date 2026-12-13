{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit DateUtils;

{ D6 Studio's DateUtils for Android programs: a TDateTime's parts, the starts and ends of its day, month and year, dates
  moved by a number of units, the spans between two dates, comparisons and Unix time. }

interface

uses
  SysUtils, Math;

function YearOf(const AValue: TDateTime): Word;
function MonthOf(const AValue: TDateTime): Word;
function DayOf(const AValue: TDateTime): Word;
function HourOf(const AValue: TDateTime): Word;
function MinuteOf(const AValue: TDateTime): Word;
function SecondOf(const AValue: TDateTime): Word;
function MilliSecondOf(const AValue: TDateTime): Word;
function DateOf(const AValue: TDateTime): TDateTime;
function TimeOf(const AValue: TDateTime): TDateTime;
function Today: TDateTime;
function Yesterday: TDateTime;
function Tomorrow: TDateTime;
function IsToday(const AValue: TDateTime): Boolean;
function IsSameDay(const AValue, ABasis: TDateTime): Boolean;
function IsInLeapYear(const AValue: TDateTime): Boolean;
function DaysInAMonth(const AYear, AMonth: Word): Word;
function DaysInMonth(const AValue: TDateTime): Word;
function DaysInAYear(const AYear: Word): Word;
function DaysInYear(const AValue: TDateTime): Word;
{ ISO 8601: Monday 1 ... Sunday 7 }
function DayOfTheWeek(const AValue: TDateTime): Word;
function DayOfTheYear(const AValue: TDateTime): Word;
function StartOfTheDay(const AValue: TDateTime): TDateTime;
function EndOfTheDay(const AValue: TDateTime): TDateTime;
function StartOfTheMonth(const AValue: TDateTime): TDateTime;
function EndOfTheMonth(const AValue: TDateTime): TDateTime;
function StartOfTheYear(const AValue: TDateTime): TDateTime;
function EndOfTheYear(const AValue: TDateTime): TDateTime;
function IncYear(const AValue: TDateTime; ANumberOfYears: Integer = 1): TDateTime;
function IncWeek(const AValue: TDateTime; ANumberOfWeeks: Integer = 1): TDateTime;
function IncDay(const AValue: TDateTime; ANumberOfDays: Integer = 1): TDateTime;
function IncHour(const AValue: TDateTime; ANumberOfHours: Int64 = 1): TDateTime;
function IncMinute(const AValue: TDateTime; ANumberOfMinutes: Int64 = 1): TDateTime;
function IncSecond(const AValue: TDateTime; ANumberOfSeconds: Int64 = 1): TDateTime;
function IncMilliSecond(const AValue: TDateTime; ANumberOfMilliSeconds: Int64 = 1): TDateTime;
{ whole units between two dates, either way round }
function YearsBetween(const ANow, AThen: TDateTime): Integer;
function MonthsBetween(const ANow, AThen: TDateTime): Integer;
function WeeksBetween(const ANow, AThen: TDateTime): Integer;
function DaysBetween(const ANow, AThen: TDateTime): Integer;
function HoursBetween(const ANow, AThen: TDateTime): Int64;
function MinutesBetween(const ANow, AThen: TDateTime): Int64;
function SecondsBetween(const ANow, AThen: TDateTime): Int64;
function MilliSecondsBetween(const ANow, AThen: TDateTime): Int64;
function EncodeDateTime(const AYear, AMonth, ADay, AHour, AMinute, ASecond, AMilliSecond: Word): TDateTime;
procedure DecodeDateTime(const AValue: TDateTime; out AYear, AMonth, ADay, AHour, AMinute, ASecond,
  AMilliSecond: Word);
{ -1, 0 or 1 }
function CompareDateTime(const A, B: TDateTime): Integer;
function CompareDate(const A, B: TDateTime): Integer;
function CompareTime(const A, B: TDateTime): Integer;
function SameDateTime(const A, B: TDateTime): Boolean;
function SameDate(const A, B: TDateTime): Boolean;
function SameTime(const A, B: TDateTime): Boolean;
function DateTimeToUnix(const AValue: TDateTime): Int64;
function UnixToDateTime(const AValue: Int64): TDateTime;

implementation

function YearOf(const AValue: TDateTime): Word;
var
  M, D: Word;
begin
  DecodeDate(AValue, Result, M, D);
end;

function MonthOf(const AValue: TDateTime): Word;
var
  Y, D: Word;
begin
  DecodeDate(AValue, Y, Result, D);
end;

function DayOf(const AValue: TDateTime): Word;
var
  Y, M: Word;
begin
  DecodeDate(AValue, Y, M, Result);
end;

function HourOf(const AValue: TDateTime): Word;
var
  N, S, Ms: Word;
begin
  DecodeTime(AValue, Result, N, S, Ms);
end;

function MinuteOf(const AValue: TDateTime): Word;
var
  H, S, Ms: Word;
begin
  DecodeTime(AValue, H, Result, S, Ms);
end;

function SecondOf(const AValue: TDateTime): Word;
var
  H, N, Ms: Word;
begin
  DecodeTime(AValue, H, N, Result, Ms);
end;

function MilliSecondOf(const AValue: TDateTime): Word;
var
  H, N, S: Word;
begin
  DecodeTime(AValue, H, N, S, Result);
end;

function DateOf(const AValue: TDateTime): TDateTime;
begin
  Result := Trunc(AValue);
end;

function TimeOf(const AValue: TDateTime): TDateTime;
begin
  Result := AValue - Trunc(AValue);
end;

function Today: TDateTime;
begin
  Result := Date;
end;

function Yesterday: TDateTime;
begin
  Result := Date - 1;
end;

function Tomorrow: TDateTime;
begin
  Result := Date + 1;
end;

function IsToday(const AValue: TDateTime): Boolean;
begin
  Result := SameDate(AValue, Date);
end;

function IsSameDay(const AValue, ABasis: TDateTime): Boolean;
begin
  Result := SameDate(AValue, ABasis);
end;

function IsInLeapYear(const AValue: TDateTime): Boolean;
begin
  Result := IsLeapYear(YearOf(AValue));
end;

function DaysInAMonth(const AYear, AMonth: Word): Word;
begin
  Result := MonthDays[IsLeapYear(AYear)][AMonth];
end;

function DaysInMonth(const AValue: TDateTime): Word;
begin
  Result := DaysInAMonth(YearOf(AValue), MonthOf(AValue));
end;

function DaysInAYear(const AYear: Word): Word;
begin
  if IsLeapYear(AYear) then Result := 366 else Result := 365;
end;

function DaysInYear(const AValue: TDateTime): Word;
begin
  Result := DaysInAYear(YearOf(AValue));
end;

function DayOfTheWeek(const AValue: TDateTime): Word;
begin
  Result := (DayOfWeek(AValue) + 5) mod 7 + 1;
end;

function DayOfTheYear(const AValue: TDateTime): Word;
begin
  Result := Trunc(AValue) - Trunc(StartOfTheYear(AValue)) + 1;
end;

function StartOfTheDay(const AValue: TDateTime): TDateTime;
begin
  Result := Trunc(AValue);
end;

function EndOfTheDay(const AValue: TDateTime): TDateTime;
begin
  Result := Trunc(AValue) + EncodeTime(23, 59, 59, 999);
end;

function StartOfTheMonth(const AValue: TDateTime): TDateTime;
begin
  Result := EncodeDate(YearOf(AValue), MonthOf(AValue), 1);
end;

function EndOfTheMonth(const AValue: TDateTime): TDateTime;
begin
  Result := EndOfTheDay(IncMonth(StartOfTheMonth(AValue), 1) - 1);
end;

function StartOfTheYear(const AValue: TDateTime): TDateTime;
begin
  Result := EncodeDate(YearOf(AValue), 1, 1);
end;

function EndOfTheYear(const AValue: TDateTime): TDateTime;
begin
  Result := EndOfTheDay(EncodeDate(YearOf(AValue), 12, 31));
end;

function IncYear(const AValue: TDateTime; ANumberOfYears: Integer): TDateTime;
begin
  Result := IncMonth(AValue, ANumberOfYears * 12);
end;

function IncWeek(const AValue: TDateTime; ANumberOfWeeks: Integer): TDateTime;
begin
  Result := AValue + ANumberOfWeeks * 7;
end;

function IncDay(const AValue: TDateTime; ANumberOfDays: Integer): TDateTime;
begin
  Result := AValue + ANumberOfDays;
end;

function IncMilliSecond(const AValue: TDateTime; ANumberOfMilliSeconds: Int64): TDateTime;
begin
  Result := AValue + ANumberOfMilliSeconds / MSecsPerDay;
end;

function IncHour(const AValue: TDateTime; ANumberOfHours: Int64): TDateTime;
begin
  Result := IncMilliSecond(AValue, ANumberOfHours * 3600000);
end;

function IncMinute(const AValue: TDateTime; ANumberOfMinutes: Int64): TDateTime;
begin
  Result := IncMilliSecond(AValue, ANumberOfMinutes * 60000);
end;

function IncSecond(const AValue: TDateTime; ANumberOfSeconds: Int64): TDateTime;
begin
  Result := IncMilliSecond(AValue, ANumberOfSeconds * 1000);
end;

function MilliSecondsBetween(const ANow, AThen: TDateTime): Int64;
var
  Span: Double;
begin
  Span := ANow - AThen;
  if Span < 0 then Span := -Span;
  Result := Trunc(Span * MSecsPerDay + 0.5);
end;

function SecondsBetween(const ANow, AThen: TDateTime): Int64;
begin
  Result := MilliSecondsBetween(ANow, AThen) div 1000;
end;

function MinutesBetween(const ANow, AThen: TDateTime): Int64;
begin
  Result := MilliSecondsBetween(ANow, AThen) div 60000;
end;

function HoursBetween(const ANow, AThen: TDateTime): Int64;
begin
  Result := MilliSecondsBetween(ANow, AThen) div 3600000;
end;

function DaysBetween(const ANow, AThen: TDateTime): Integer;
begin
  Result := MilliSecondsBetween(ANow, AThen) div MSecsPerDay;
end;

function WeeksBetween(const ANow, AThen: TDateTime): Integer;
begin
  Result := DaysBetween(ANow, AThen) div 7;
end;

{ whole months: the later date's month count back to the earlier's, one less when its day and time come before }
function MonthsBetween(const ANow, AThen: TDateTime): Integer;
var
  A, B: TDateTime;
begin
  if ANow >= AThen then
  begin
    A := AThen;
    B := ANow;
  end
  else
  begin
    A := ANow;
    B := AThen;
  end;
  Result := (YearOf(B) - YearOf(A)) * 12 + MonthOf(B) - MonthOf(A);
  if (Result > 0) and (IncMonth(A, Result) > B) then Dec(Result);
end;

function YearsBetween(const ANow, AThen: TDateTime): Integer;
begin
  Result := MonthsBetween(ANow, AThen) div 12;
end;

function EncodeDateTime(const AYear, AMonth, ADay, AHour, AMinute, ASecond, AMilliSecond: Word): TDateTime;
begin
  Result := EncodeDate(AYear, AMonth, ADay) + EncodeTime(AHour, AMinute, ASecond, AMilliSecond);
end;

procedure DecodeDateTime(const AValue: TDateTime; out AYear, AMonth, ADay, AHour, AMinute, ASecond,
  AMilliSecond: Word);
begin
  DecodeDate(AValue, AYear, AMonth, ADay);
  DecodeTime(AValue, AHour, AMinute, ASecond, AMilliSecond);
end;


function CompareDateTime(const A, B: TDateTime): Integer;
begin
  if SameDateTime(A, B) then Result := 0
  else if A < B then Result := -1
  else Result := 1;
end;

function CompareDate(const A, B: TDateTime): Integer;
begin
  Result := CompareValue(Trunc(A), Trunc(B));
end;

function CompareTime(const A, B: TDateTime): Integer;
begin
  Result := CompareValue(Trunc(TimeOf(A) * MSecsPerDay + 0.5), Trunc(TimeOf(B) * MSecsPerDay + 0.5));
end;

function SameDateTime(const A, B: TDateTime): Boolean;
begin
  Result := MilliSecondsBetween(A, B) = 0;
end;

function SameDate(const A, B: TDateTime): Boolean;
begin
  Result := Trunc(A) = Trunc(B);
end;

function SameTime(const A, B: TDateTime): Boolean;
begin
  Result := CompareTime(A, B) = 0;
end;

function DateTimeToUnix(const AValue: TDateTime): Int64;
begin
  Result := Trunc((AValue - UnixDateDelta) * SecsPerDay + 0.5);
  if AValue < UnixDateDelta then Result := -Trunc((UnixDateDelta - AValue) * SecsPerDay + 0.5);
end;

function UnixToDateTime(const AValue: Int64): TDateTime;
begin
  Result := UnixDateDelta + AValue / SecsPerDay;
end;

end.
