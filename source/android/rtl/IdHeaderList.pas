{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdHeaderList;

{ D6 Studio - Indy 9's TIdHeaderList for Android programs: a message's headers, 'Name: Value' a line, found by their
  names without regard to case }

interface

uses
  SysUtils, Classes;

type
  TIdHeaderList = class(TStringList)
  protected
    FHeaderSeparator: string;
    function GetName(Index: Integer): string;
    function GetValue(const AName: string): string;
    procedure SetValue(const AName, AValue: string);
  public
    constructor Create;
    { ASrc's Name=Value lines added as headers }
    procedure AddStdValues(ASrc: TStrings);
    { the headers into ADest as Name=Value lines }
    procedure ConvertToStdValues(ADest: TStrings);
    { every value of the headers named AName into ADest }
    procedure Extract(const AName: string; ADest: TStrings);
    function IndexOfName(const AName: string): Integer; override;
    property Names[Index: Integer]: string read GetName;
    property Values[const AName: string]: string read GetValue write SetValue;
    property NameValueSeparator: string read FHeaderSeparator write FHeaderSeparator;
  end;

implementation

constructor TIdHeaderList.Create;
begin
  inherited Create;
  FHeaderSeparator := ': ';
end;

function TIdHeaderList.GetName(Index: Integer): string;
var
  P: Integer;
begin
  Result := Strings[Index];
  P := Pos(TrimRight(FHeaderSeparator), Result);
  if P > 0 then Result := Copy(Result, 1, P - 1) else Result := '';
  Result := Trim(Result);
end;

function TIdHeaderList.IndexOfName(const AName: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Count - 1 do
    if SameText(GetName(I), AName) then
    begin
      Result := I;
      Exit;
    end;
end;

function TIdHeaderList.GetValue(const AName: string): string;
var
  I, P: Integer;
begin
  Result := '';
  I := IndexOfName(AName);
  if I < 0 then Exit;
  P := Pos(TrimRight(FHeaderSeparator), Strings[I]);
  Result := Trim(Copy(Strings[I], P + Length(TrimRight(FHeaderSeparator)), MaxInt));
end;

procedure TIdHeaderList.SetValue(const AName, AValue: string);
var
  I: Integer;
begin
  I := IndexOfName(AName);
  if AValue = '' then
  begin
    if I >= 0 then Delete(I);
  end
  else if I >= 0 then Strings[I] := AName + FHeaderSeparator + AValue
  else Add(AName + FHeaderSeparator + AValue);
end;

procedure TIdHeaderList.AddStdValues(ASrc: TStrings);
var
  I, P: Integer;
begin
  for I := 0 to ASrc.Count - 1 do
  begin
    P := Pos('=', ASrc[I]);
    if P > 0 then Add(Copy(ASrc[I], 1, P - 1) + FHeaderSeparator + Copy(ASrc[I], P + 1, MaxInt));
  end;
end;

procedure TIdHeaderList.ConvertToStdValues(ADest: TStrings);
var
  I, P: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    P := Pos(TrimRight(FHeaderSeparator), Strings[I]);
    if P > 0 then
      ADest.Add(GetName(I) + '=' + Trim(Copy(Strings[I], P + Length(TrimRight(FHeaderSeparator)), MaxInt)));
  end;
end;

procedure TIdHeaderList.Extract(const AName: string; ADest: TStrings);
var
  I, P: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(GetName(I), AName) then
    begin
      P := Pos(TrimRight(FHeaderSeparator), Strings[I]);
      ADest.Add(Trim(Copy(Strings[I], P + Length(TrimRight(FHeaderSeparator)), MaxInt)));
    end;
end;

end.
