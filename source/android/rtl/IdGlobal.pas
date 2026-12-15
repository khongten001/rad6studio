{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdGlobal;

{ D6 Studio - what Indy 9's IdGlobal gives a program: the line ends, the time limits' values, Fetch }

interface

const
  CR = #13;
  LF = #10;
  EOL = CR + LF;
  TAB = #9;
  CHAR0 = #0;
  { a read's time limit: the connection's ReadTimeout, or none }
  IdTimeoutDefault = -1;
  IdTimeoutInfinite = -2;

type
  TIdMaxLineAction = (maException, maSplit);

{ the text of AInput before ADelim - all of it when ADelim is not there -, taken off AInput with ADelim (ADelete) }
function Fetch(var AInput: string; const ADelim: string = ' '; const ADelete: Boolean = True): string;
{ an Internet date (RFC 822 / 1123, RFC 850, asctime: 'Sun, 06 Nov 1994 08:49:37 GMT') as the time in UTC; 0 when it
  is none }
function StrInternetToDateTime(Value: string): TDateTime;
{ the same in the device's time zone }
function GMTToLocalDateTime(S: string): TDateTime;
{ Value - the device's time, or UTC with AIsGMT - as an Internet date: 'Sun, 06 Nov 1994 08:49:37 GMT' }
function DateTimeToInternetStr(const Value: TDateTime; const AIsGMT: Boolean = False): string;

implementation

uses
  SysUtils, Classes;

const
  MonthNames: array[1..12] of string = ('jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov',
    'dec');
  DayNames: array[1..7] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');

{ the device's offset from UTC at the time Value (UTC with IsUtc), in days }
function ZoneOffset(Value: TDateTime; IsUtc: Boolean): TDateTime;
var
  Ms: Int64;
begin
  Ms := Round((Value - 25569) * 86400000.0);
  Result := JTimeZone.getDefault.getOffset(Ms) / 86400000.0;
  if not IsUtc then Result := JTimeZone.getDefault.getOffset(Ms - Round(Result * 86400000.0)) / 86400000.0;
end;

function StrInternetToDateTime(Value: string): TDateTime;
var
  Parts: TStringList;
  I, Day, Month, Year, H, M, S, N, Zone: Integer;
  T: string;
begin
  Result := 0;
  Day := 0;
  Month := 0;
  Year := -1;
  H := 0;
  M := 0;
  S := 0;
  Zone := 0;
  for I := 1 to Length(Value) do
    if (Value[I] = ',') or (Value[I] = '-') and (I > 1) and (Value[I - 1] <> ' ') then Value[I] := ' ';
  Parts := TStringList.Create;
  try
    while Trim(Value) <> '' do
    begin
      Value := TrimLeft(Value);
      Parts.Add(Fetch(Value, ' '));
    end;
    for I := 0 to Parts.Count - 1 do
    begin
      T := Parts[I];
      if Pos(':', T) > 0 then
      begin
        H := StrToIntDef(Fetch(T, ':'), 0);
        M := StrToIntDef(Fetch(T, ':'), 0);
        S := StrToIntDef(T, 0);
      end
      else if ((T[1] = '+') or (T[1] = '-')) and (Length(T) = 5) then
      begin
        Zone := StrToIntDef(Copy(T, 2, 2), 0) * 60 + StrToIntDef(Copy(T, 4, 2), 0);
        if T[1] = '-' then Zone := -Zone;
      end
      else if StrToIntDef(T, -1) >= 0 then
      begin
        N := StrToInt(T);
        if (Day = 0) and (Length(T) <= 2) and (N >= 1) and (N <= 31) then Day := N
        else if Year < 0 then
        begin
          Year := N;
          if Length(T) <= 2 then
            if Year < 50 then Inc(Year, 2000) else Inc(Year, 1900);
        end;
      end
      else
        for N := 1 to 12 do
          if SameText(Copy(T, 1, 3), MonthNames[N]) then Month := N;
    end;
  finally
    Parts.Free;
  end;
  if (Day = 0) or (Month = 0) or (Year < 0) then Exit;
  Result := EncodeDate(Year, Month, Day) + EncodeTime(H mod 24, M mod 60, S mod 60, 0) - Zone / 1440;
end;

function GMTToLocalDateTime(S: string): TDateTime;
begin
  Result := StrInternetToDateTime(S);
  if Result <> 0 then Result := Result + ZoneOffset(Result, True);
end;

function DateTimeToInternetStr(const Value: TDateTime; const AIsGMT: Boolean): string;
var
  V: TDateTime;
  Y, Mo, D: Word;
begin
  V := Value;
  if not AIsGMT then V := V - ZoneOffset(V, False);
  DecodeDate(V, Y, Mo, D);
  Result := Format('%s, %.2d %s %d %s GMT', [DayNames[DayOfWeek(V)], D, MonthNames[Mo], Y, FormatDateTime('hh":"nn":"ss', V)]);
  Result[9] := UpCase(Result[9]);
end;

function Fetch(var AInput: string; const ADelim: string; const ADelete: Boolean): string;
var
  P: Integer;
begin
  P := Pos(ADelim, AInput);
  if P = 0 then
  begin
    Result := AInput;
    if ADelete then AInput := '';
  end
  else
  begin
    Result := Copy(AInput, 1, P - 1);
    if ADelete then AInput := Copy(AInput, P + Length(ADelim), MaxInt);
  end;
end;

end.
