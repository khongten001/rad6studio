{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}
unit StrUtils;

{ D6 Studio's StrUtils for Android programs: Delphi 7's string routines of the unit. }

interface

uses
  SysUtils;

function LeftStr(const S: string; Count: Integer): string;
function RightStr(const S: string; Count: Integer): string;
function MidStr(const S: string; Start, Count: Integer): string;
function PosEx(const SubStr, S: string; Offset: Integer = 1): Integer;
function AnsiStartsStr(const SubText, Text: string): Boolean;
function AnsiEndsStr(const SubText, Text: string): Boolean;
function AnsiContainsStr(const Text, SubText: string): Boolean;
function AnsiStartsText(const SubText, Text: string): Boolean;
function AnsiEndsText(const SubText, Text: string): Boolean;
function AnsiContainsText(const Text, SubText: string): Boolean;
function AnsiReplaceStr(const Text, FromText, ToText: string): string;
function AnsiReplaceText(const Text, FromText, ToText: string): string;
function AnsiIndexStr(const Text: string; const Values: array of string): Integer;
function AnsiIndexText(const Text: string; const Values: array of string): Integer;
function AnsiMatchStr(const Text: string; const Values: array of string): Boolean;
function AnsiMatchText(const Text: string; const Values: array of string): Boolean;
function ReverseString(const S: string): string;
function DupeString(const S: string; Count: Integer): string;
function StuffString(const Text: string; Start, Length: Integer; const SubText: string): string;
function IfThen(Value: Boolean; const ATrue: string; const AFalse: string = ''): string;

implementation

function LeftStr(const S: string; Count: Integer): string;
begin
  Result := Copy(S, 1, Count);
end;

function RightStr(const S: string; Count: Integer): string;
begin
  if Count >= Length(S) then Result := S else Result := Copy(S, Length(S) - Count + 1, Count);
end;

function MidStr(const S: string; Start, Count: Integer): string;
begin
  Result := Copy(S, Start, Count);
end;

function PosEx(const SubStr, S: string; Offset: Integer): Integer;
begin
  if (Offset < 1) or (Length(S) = 0) then Result := 0
  else Result := JString(S).indexOf(SubStr, Offset - 1) + 1;
end;

function AnsiStartsStr(const SubText, Text: string): Boolean;
begin
  Result := Copy(Text, 1, Length(SubText)) = SubText;
end;

function AnsiEndsStr(const SubText, Text: string): Boolean;
begin
  Result := RightStr(Text, Length(SubText)) = SubText;
end;

function AnsiContainsStr(const Text, SubText: string): Boolean;
begin
  Result := Pos(SubText, Text) > 0;
end;

function AnsiStartsText(const SubText, Text: string): Boolean;
begin
  Result := AnsiSameText(Copy(Text, 1, Length(SubText)), SubText);
end;

function AnsiEndsText(const SubText, Text: string): Boolean;
begin
  Result := AnsiSameText(RightStr(Text, Length(SubText)), SubText);
end;

function AnsiContainsText(const Text, SubText: string): Boolean;
begin
  Result := AnsiPos(AnsiUpperCase(SubText), AnsiUpperCase(Text)) > 0;
end;

function AnsiReplaceStr(const Text, FromText, ToText: string): string;
begin
  Result := StringReplace(Text, FromText, ToText, [rfReplaceAll]);
end;

function AnsiReplaceText(const Text, FromText, ToText: string): string;
begin
  Result := StringReplace(Text, FromText, ToText, [rfReplaceAll, rfIgnoreCase]);
end;

function AnsiIndexStr(const Text: string; const Values: array of string): Integer;
begin
  for Result := 0 to High(Values) do
    if Values[Result] = Text then Exit;
  Result := -1;
end;

function AnsiIndexText(const Text: string; const Values: array of string): Integer;
begin
  for Result := 0 to High(Values) do
    if AnsiSameText(Values[Result], Text) then Exit;
  Result := -1;
end;

function AnsiMatchStr(const Text: string; const Values: array of string): Boolean;
begin
  Result := AnsiIndexStr(Text, Values) >= 0;
end;

function AnsiMatchText(const Text: string; const Values: array of string): Boolean;
begin
  Result := AnsiIndexText(Text, Values) >= 0;
end;

function ReverseString(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Length(S) downto 1 do Result := Result + S[I];
end;

function DupeString(const S: string; Count: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Count do Result := Result + S;
end;

function StuffString(const Text: string; Start, Length: Integer; const SubText: string): string;
begin
  Result := Copy(Text, 1, Start - 1) + SubText + Copy(Text, Start + Length, MaxInt);
end;

function IfThen(Value: Boolean; const ATrue: string; const AFalse: string): string;
begin
  if Value then Result := ATrue else Result := AFalse;
end;

end.