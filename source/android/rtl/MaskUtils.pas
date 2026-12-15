{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit MaskUtils;

{ Delphi 7's edit masks on Android: a mask 'mask;save literals;blank' read into its places - 0 9 # digits, L l letters,
  A a letters or digits, C c any character (the capitals required), \ a literal, > < <> the case, : and / the locale's
  separators, the rest literals -, and FormatMaskText, which TMaskEdit's text shares. }

interface

uses
  SysUtils;

type
  TMaskedText = type string;
  TEditMask = type string;

  { a mask's places }
  TMaskPlaces = class
  public
    Mask: string;                  // a place's mask character, or its literal
    Literal: array of Boolean;
    CaseOf: array of Char;         // '>' upper, '<' lower, ' ' as typed
    SaveLiterals: Boolean;
    Blank: Char;
    procedure Parse(const EditMask: string);
    function Count: Integer;
    function IsMasked: Boolean;
    { C allowed at place I, its case changed as the place asks }
    function Fits(I: Integer; var C: Char): Boolean;
    function Required(I: Integer): Boolean;
    { the first place to type into at or after I (Count: none) }
    function NextPlace(I: Integer): Integer;
    { a text with the literals in their places (a space or the blank: an empty place) as the edit text }
    function EditTextOf(const Value: string): string;
    { the edit text as the text the save field keeps: with the literals, blanks as spaces; else the places only }
    function TextOf(const EditText: string): string;
    { a text of the save field's kind laid into the places }
    function FromText(const Value: string): string;
  end;

{ Value - with the literals, or the places' characters alone when the mask does not save them - with the literals in
  their places, empty places as spaces }
function FormatMaskText(const EditMask: string; const Value: string): string;

implementation

function IsPlace(C: Char): Boolean;
begin
  case C of
    '0', '9', '#', 'L', 'l', 'A', 'a', 'C', 'c': Result := True;
  else
    Result := False;
  end;
end;

procedure TMaskPlaces.Parse(const EditMask: string);
var
  I, N, Field: Integer;
  M: string;
  CaseNow: Char;
begin
  Mask := '';
  SetLength(Literal, 0);
  SetLength(CaseOf, 0);
  SaveLiterals := True;
  Blank := '_';
  M := EditMask;
  { the save field and the blank: the last two ';' not after a '\' }
  Field := 0;
  I := Length(M);
  while I > 0 do
  begin
    if (M[I] = ';') and ((I = 1) or (M[I - 1] <> '\')) then
    begin
      Inc(Field);
      if Field = 1 then
      begin
        if I < Length(M) then Blank := M[I + 1];
        N := I;
      end
      else
      begin
        if I < Length(M) then SaveLiterals := M[I + 1] <> '0';
        M := Copy(M, 1, I - 1);
        Break;
      end;
    end;
    Dec(I);
  end;
  if Field = 1 then
  begin
    { one field after the mask: the save field's }
    SaveLiterals := (N = Length(M)) or (M[N + 1] <> '0');
    Blank := '_';
    M := Copy(M, 1, N - 1);
  end;
  CaseNow := ' ';
  I := 1;
  N := 0;
  while I <= Length(M) do
  begin
    if (M[I] = '<') and (I < Length(M)) and (M[I + 1] = '>') then
    begin
      CaseNow := ' ';
      Inc(I, 2);
      Continue;
    end;
    if (M[I] = '>') or (M[I] = '<') then
    begin
      CaseNow := M[I];
      Inc(I);
      Continue;
    end;
    if M[I] = '!' then
    begin
      Inc(I);
      Continue;
    end;
    Inc(N);
    SetLength(Literal, N);
    SetLength(CaseOf, N);
    CaseOf[N - 1] := CaseNow;
    Literal[N - 1] := True;
    if (M[I] = '\') and (I < Length(M)) then
    begin
      Inc(I);
      Mask := Mask + M[I];
    end
    else if M[I] = ':' then Mask := Mask + TimeSeparator
    else if M[I] = '/' then Mask := Mask + DateSeparator
    else
    begin
      Mask := Mask + M[I];
      Literal[N - 1] := not IsPlace(M[I]);
    end;
    Inc(I);
  end;
end;

function TMaskPlaces.Count: Integer;
begin
  Result := Length(Mask);
end;

function TMaskPlaces.IsMasked: Boolean;
begin
  Result := Mask <> '';
end;

function TMaskPlaces.Fits(I: Integer; var C: Char): Boolean;
begin
  case Mask[I + 1] of
    '0', '9': Result := (C >= '0') and (C <= '9');
    '#': Result := ((C >= '0') and (C <= '9')) or (C = '+') or (C = '-');
    'L', 'l': Result := AnsiUpperCase(C) <> AnsiLowerCase(C);
    'A', 'a': Result := (AnsiUpperCase(C) <> AnsiLowerCase(C)) or ((C >= '0') and (C <= '9'));
  else
    Result := True;
  end;
  if Result and (CaseOf[I] = '>') then C := AnsiUpperCase(C)[1];
  if Result and (CaseOf[I] = '<') then C := AnsiLowerCase(C)[1];
end;

function TMaskPlaces.Required(I: Integer): Boolean;
begin
  case Mask[I + 1] of
    '0', 'L', 'A', 'C': Result := not Literal[I];
  else
    Result := False;
  end;
end;

function TMaskPlaces.NextPlace(I: Integer): Integer;
begin
  Result := I;
  while (Result < Count) and Literal[Result] do Inc(Result);
end;

function TMaskPlaces.EditTextOf(const Value: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Count - 1 do
    if Literal[I] then Result := Result + Mask[I + 1]
    else if (I < Length(Value)) and (Value[I + 1] <> ' ') and (Value[I + 1] <> Blank) then Result := Result + Value[I + 1]
    else Result := Result + Blank;
end;

function TMaskPlaces.TextOf(const EditText: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Count - 1 do
    if Literal[I] then
    begin
      if SaveLiterals then Result := Result + EditText[I + 1];
    end
    else if EditText[I + 1] = Blank then Result := Result + ' '
    else Result := Result + EditText[I + 1];
end;

function TMaskPlaces.FromText(const Value: string): string;
var
  I, J: Integer;
begin
  if SaveLiterals then
  begin
    Result := EditTextOf(Value);
    Exit;
  end;
  Result := '';
  J := 1;
  for I := 0 to Count - 1 do
    if Literal[I] then Result := Result + Mask[I + 1]
    else
    begin
      if J <= Length(Value) then Result := Result + Value[J] else Result := Result + ' ';
      Inc(J);
    end;
  Result := EditTextOf(Result);
end;

function FormatMaskText(const EditMask: string; const Value: string): string;
var
  P: TMaskPlaces;
  I: Integer;
begin
  P := TMaskPlaces.Create;
  try
    P.Parse(EditMask);
    Result := P.FromText(Value);
    for I := 1 to Length(Result) do
      if (Result[I] = P.Blank) and not P.Literal[I - 1] then Result[I] := ' ';
  finally
    P.Free;
  end;
end;

end.
