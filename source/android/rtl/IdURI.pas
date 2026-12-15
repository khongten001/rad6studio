{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdURI;

{ D6 Studio - Indy 9's TIdURI for Android programs: an address taken apart (protocol, user, host, port, path,
  document, parameters, bookmark) and put together; the escapes of its parts, characters beyond ASCII as their UTF-8
  bytes }

interface

uses
  SysUtils, Classes;

type
  TIdURIOptionalFields = (ofAuthInfo, ofBookmark);
  TIdURIOptionalFieldsSet = set of TIdURIOptionalFields;

  EIdURIException = class(Exception);

  TIdURI = class
  protected
    FDocument: string;
    FProtocol: string;
    FURI: string;
    FPort: string;
    FPath: string;
    FHost: string;
    FBookmark: string;
    FUserName: string;
    FPassword: string;
    FParams: string;
    procedure SetURI(const Value: string);
    function GetURI: string;
  public
    constructor Create(const AURI: string = ''); virtual;
    { the address with the user and the bookmark when AOptionalFields has them }
    function GetFullURI(const AOptionalFields: TIdURIOptionalFieldsSet = [ofAuthInfo, ofBookmark]): string;
    { a path's backslashes as slashes, its '.' and '..' steps taken out }
    procedure NormalizePath(var APath: string);
    { %xx escapes (and + in parameters) as their characters }
    class function URLDecode(ASrc: string): string;
    { a whole address escaped: its path and its parameters }
    class function URLEncode(const ASrc: string): string;
    class function ParamsEncode(const ASrc: string): string;
    class function PathEncode(const ASrc: string): string;
    property Bookmark: string read FBookmark write FBookmark;
    property Document: string read FDocument write FDocument;
    property Host: string read FHost write FHost;
    property Password: string read FPassword write FPassword;
    property Path: string read FPath write FPath;
    property Params: string read FParams write FParams;
    property Port: string read FPort write FPort;
    property Protocol: string read FProtocol write FProtocol;
    property URI: string read GetURI write SetURI;
    property Username: string read FUserName write FUserName;
  end;

{ S with every character not in Keep, nor a letter or digit of ASCII, as %xx of its UTF-8 bytes; a space as + when
  SpaceAsPlus }
function IdEscape(const S, Keep: string; SpaceAsPlus: Boolean): string;

implementation

function IdEscape(const S, Keep: string; SpaceAsPlus: Boolean): string;
const
  Hex = '0123456789ABCDEF';
var
  I, J: Integer;
  C: Char;
  B: TBytes;
  R: JStringBuilder;
begin
  R := JStringBuilder.Create;
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9')) or
      (Pos(C, Keep) > 0) then
      R.append(C)
    else if (C = ' ') and SpaceAsPlus then
      R.append('+')
    else
    begin
      B := StrToUtf8(C);
      { a surrogate pair's two halves make one character's four bytes }
      if (Ord(C) >= $D800) and (Ord(C) <= $DBFF) and (I < Length(S)) then Continue;
      if (Ord(C) >= $DC00) and (Ord(C) <= $DFFF) and (I > 1) then B := StrToUtf8(Copy(S, I - 1, 2));
      for J := 0 to High(B) do
      begin
        R.append('%');
        R.append(Hex[B[J] shr 4 + 1]);
        R.append(Hex[B[J] and 15 + 1]);
      end;
    end;
  end;
  Result := R.toString;
end;

constructor TIdURI.Create(const AURI: string);
begin
  inherited Create;
  if AURI <> '' then URI := AURI;
end;

procedure TIdURI.NormalizePath(var APath: string);
var
  Parts: TStringList;
  I: Integer;
  S, Lead, Trail: string;
begin
  S := StringReplace(APath, '\', '/', [rfReplaceAll]);
  Lead := '';
  Trail := '';
  if Copy(S, 1, 1) = '/' then Lead := '/';
  if (Length(S) > 1) and (S[Length(S)] = '/') then Trail := '/';
  Parts := TStringList.Create;
  try
    while S <> '' do
    begin
      I := Pos('/', S);
      if I = 0 then I := Length(S) + 1;
      if (Copy(S, 1, I - 1) = '..') then
      begin
        if Parts.Count > 0 then Parts.Delete(Parts.Count - 1);
      end
      else if (Copy(S, 1, I - 1) <> '.') and (I > 1) then
        Parts.Add(Copy(S, 1, I - 1));
      Delete(S, 1, I);
    end;
    S := '';
    for I := 0 to Parts.Count - 1 do
    begin
      if I > 0 then S := S + '/';
      S := S + Parts[I];
    end;
  finally
    Parts.Free;
  end;
  if S = '' then APath := Lead else APath := Lead + S + Trail;
end;

procedure TIdURI.SetURI(const Value: string);
var
  S, Auth: string;
  P: Integer;
begin
  FURI := Value;
  FProtocol := '';
  FHost := '';
  FPort := '';
  FPath := '';
  FDocument := '';
  FParams := '';
  FBookmark := '';
  FUserName := '';
  FPassword := '';
  S := Value;
  P := Pos('#', S);
  if P > 0 then
  begin
    FBookmark := Copy(S, P + 1, MaxInt);
    S := Copy(S, 1, P - 1);
  end;
  P := Pos('?', S);
  if P > 0 then
  begin
    FParams := Copy(S, P + 1, MaxInt);
    S := Copy(S, 1, P - 1);
  end;
  P := Pos('://', S);
  if P > 0 then
  begin
    FProtocol := Copy(S, 1, P - 1);
    S := Copy(S, P + 3, MaxInt);
    P := Pos('/', S);
    if P = 0 then P := Length(S) + 1;
    Auth := Copy(S, 1, P - 1);
    S := Copy(S, P, MaxInt);
    P := Pos('@', Auth);
    if P > 0 then
    begin
      FUserName := Copy(Auth, 1, P - 1);
      Auth := Copy(Auth, P + 1, MaxInt);
      P := Pos(':', FUserName);
      if P > 0 then
      begin
        FPassword := Copy(FUserName, P + 1, MaxInt);
        FUserName := Copy(FUserName, 1, P - 1);
      end;
    end;
    { an IPv6 address in brackets keeps its colons }
    P := LastDelimiter(':]', Auth);
    if (P > 0) and (Auth[P] = ':') then
    begin
      FPort := Copy(Auth, P + 1, MaxInt);
      Auth := Copy(Auth, 1, P - 1);
    end;
    FHost := Auth;
  end;
  P := LastDelimiter('/', S);
  FPath := Copy(S, 1, P);
  FDocument := Copy(S, P + 1, MaxInt);
  if (FPath = '') and (FProtocol <> '') then FPath := '/';
end;

function TIdURI.GetFullURI(const AOptionalFields: TIdURIOptionalFieldsSet): string;
begin
  Result := '';
  if FProtocol <> '' then Result := FProtocol + '://';
  if (ofAuthInfo in AOptionalFields) and (FUserName <> '') then
  begin
    Result := Result + FUserName;
    if FPassword <> '' then Result := Result + ':' + FPassword;
    Result := Result + '@';
  end;
  Result := Result + FHost;
  if FPort <> '' then Result := Result + ':' + FPort;
  Result := Result + FPath + FDocument;
  if FParams <> '' then Result := Result + '?' + FParams;
  if (ofBookmark in AOptionalFields) and (FBookmark <> '') then Result := Result + '#' + FBookmark;
end;

function TIdURI.GetURI: string;
begin
  FURI := GetFullURI;
  Result := FURI;
end;

class function TIdURI.URLDecode(ASrc: string): string;
var
  B: TBytes;
  I, N: Integer;
  R: JStringBuilder;
begin
  { a run of escapes is one text's UTF-8 bytes; the characters between them stay as they are }
  R := JStringBuilder.Create;
  SetLength(B, Length(ASrc));
  I := 1;
  while I <= Length(ASrc) do
  begin
    N := 0;
    while (I + 2 <= Length(ASrc)) and (ASrc[I] = '%') and (StrToIntDef('$' + Copy(ASrc, I + 1, 2), -1) >= 0) do
    begin
      B[N] := StrToInt('$' + Copy(ASrc, I + 1, 2));
      Inc(N);
      Inc(I, 3);
    end;
    if N > 0 then R.append(Utf8ToStr(B, 0, N))
    else
    begin
      if ASrc[I] = '+' then R.append(' ') else R.append(ASrc[I]);
      Inc(I);
    end;
  end;
  Result := R.toString;
end;

class function TIdURI.PathEncode(const ASrc: string): string;
begin
  Result := IdEscape(ASrc, '/-_.~!$&''()*+,;=:@%', False);
end;

class function TIdURI.ParamsEncode(const ASrc: string): string;
begin
  Result := IdEscape(ASrc, '-_.~!$&''()*+,;=:@/?%', False);
end;

class function TIdURI.URLEncode(const ASrc: string): string;
var
  U: TIdURI;
begin
  U := TIdURI.Create(ASrc);
  try
    U.Path := PathEncode(U.Path);
    U.Document := PathEncode(U.Document);
    U.Params := ParamsEncode(U.Params);
    Result := U.URI;
  finally
    U.Free;
  end;
end;

end.
