{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdHTTPHeaderInfo;

{ D6 Studio - Indy 9's HTTP headers for Android programs: a request's and a response's headers as properties
  (SetHeaders writes them into RawHeaders, ProcessHeaders reads them from there), and a proxy's settings }

interface

uses
  SysUtils, Classes, IdHeaderList, IdGlobal;

type
  TIdEntityHeaderInfo = class(TPersistent)
  protected
    FCacheControl: string;
    FRawHeaders: TIdHeaderList;
    FConnection: string;
    FContentEncoding: string;
    FContentLanguage: string;
    FContentLength: Integer;
    FContentRangeEnd: Cardinal;
    FContentRangeStart: Cardinal;
    FContentType: string;
    FContentVersion: string;
    FCustomHeaders: TIdHeaderList;
    FDate: TDateTime;
    FExpires: TDateTime;
    FLastModified: TDateTime;
    FPragma: string;
    FHasContentLength: Boolean;
    procedure SetContentLength(const AValue: Integer);
    procedure SetCustomHeaders(const AValue: TIdHeaderList);
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    procedure Clear; virtual;
    { the properties from RawHeaders }
    procedure ProcessHeaders; virtual;
    { RawHeaders from the properties and CustomHeaders }
    procedure SetHeaders; virtual;
    property HasContentLength: Boolean read FHasContentLength;
    property RawHeaders: TIdHeaderList read FRawHeaders;
    property CacheControl: string read FCacheControl write FCacheControl;
    property Connection: string read FConnection write FConnection;
    property ContentEncoding: string read FContentEncoding write FContentEncoding;
    property ContentLanguage: string read FContentLanguage write FContentLanguage;
    property ContentLength: Integer read FContentLength write SetContentLength;
    property ContentRangeEnd: Cardinal read FContentRangeEnd write FContentRangeEnd;
    property ContentRangeStart: Cardinal read FContentRangeStart write FContentRangeStart;
    property ContentType: string read FContentType write FContentType;
    property ContentVersion: string read FContentVersion write FContentVersion;
    property CustomHeaders: TIdHeaderList read FCustomHeaders write SetCustomHeaders;
    property Date: TDateTime read FDate write FDate;
    property Expires: TDateTime read FExpires write FExpires;
    property LastModified: TDateTime read FLastModified write FLastModified;
    property Pragma: string read FPragma write FPragma;
  end;

  TIdProxyConnectionInfo = class(TPersistent)
  protected
    FPassword: string;
    FPort: Integer;
    FServer: string;
    FUsername: string;
    FBasicByDefault: Boolean;
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
    procedure Clear;
    { Proxy-Authorization for its user, when BasicAuthentication }
    procedure SetHeaders(Headers: TIdHeaderList);
    property BasicAuthentication: Boolean read FBasicByDefault write FBasicByDefault;
    property ProxyPassword: string read FPassword write FPassword;
    property ProxyPort: Integer read FPort write FPort;
    property ProxyServer: string read FServer write FServer;
    property ProxyUsername: string read FUsername write FUsername;
  end;

  TIdRequestHeaderInfo = class(TIdEntityHeaderInfo)
  protected
    FAccept: string;
    FAcceptCharSet: string;
    FAcceptEncoding: string;
    FAcceptLanguage: string;
    FFrom: string;
    FPassword: string;
    FReferer: string;
    FUserAgent: string;
    FUserName: string;
    FHost: string;
    FBasicByDefault: Boolean;
    FProxyConnection: string;
  public
    procedure Assign(Source: TPersistent); override;
    procedure Clear; override;
    procedure ProcessHeaders; override;
    procedure SetHeaders; override;
    property Accept: string read FAccept write FAccept;
    property AcceptCharSet: string read FAcceptCharSet write FAcceptCharSet;
    property AcceptEncoding: string read FAcceptEncoding write FAcceptEncoding;
    property AcceptLanguage: string read FAcceptLanguage write FAcceptLanguage;
    property BasicAuthentication: Boolean read FBasicByDefault write FBasicByDefault;
    property Host: string read FHost write FHost;
    property From: string read FFrom write FFrom;
    property Password: string read FPassword write FPassword;
    property Referer: string read FReferer write FReferer;
    property UserAgent: string read FUserAgent write FUserAgent;
    property Username: string read FUserName write FUserName;
    property ProxyConnection: string read FProxyConnection write FProxyConnection;
  end;

  TIdResponseHeaderInfo = class(TIdEntityHeaderInfo)
  protected
    FLocation: string;
    FServer: string;
    FProxyConnection: string;
    FProxyAuthenticate: TIdHeaderList;
    FWWWAuthenticate: TIdHeaderList;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Clear; override;
    procedure ProcessHeaders; override;
    property Location: string read FLocation write FLocation;
    property ProxyConnection: string read FProxyConnection write FProxyConnection;
    property ProxyAuthenticate: TIdHeaderList read FProxyAuthenticate;
    property Server: string read FServer write FServer;
    property WWWAuthenticate: TIdHeaderList read FWWWAuthenticate;
  end;

{ 'Basic ' and the user's name and password in Base64, their text in UTF-8 }
function IdBasicAuthorization(const AUser, APassword: string): string;

implementation

uses
  AndroidApi;

function IdBasicAuthorization(const AUser, APassword: string): string;
begin
  Result := 'Basic ' + JBase64.encodeToString(StrToUtf8(AUser + ':' + APassword), 2);
end;

{ ---- TIdEntityHeaderInfo ---- }

constructor TIdEntityHeaderInfo.Create;
begin
  inherited Create;
  FRawHeaders := TIdHeaderList.Create;
  FCustomHeaders := TIdHeaderList.Create;
  Clear;
end;

destructor TIdEntityHeaderInfo.Destroy;
begin
  FRawHeaders.Free;
  FCustomHeaders.Free;
  inherited Destroy;
end;

procedure TIdEntityHeaderInfo.Assign(Source: TPersistent);
var
  S: TIdEntityHeaderInfo;
begin
  if not (Source is TIdEntityHeaderInfo) then
  begin
    inherited Assign(Source);
    Exit;
  end;
  S := TIdEntityHeaderInfo(Source);
  FRawHeaders.Assign(S.FRawHeaders);
  FCustomHeaders.Assign(S.FCustomHeaders);
  FCacheControl := S.FCacheControl;
  FConnection := S.FConnection;
  FContentEncoding := S.FContentEncoding;
  FContentLanguage := S.FContentLanguage;
  FContentLength := S.FContentLength;
  FHasContentLength := S.FHasContentLength;
  FContentRangeEnd := S.FContentRangeEnd;
  FContentRangeStart := S.FContentRangeStart;
  FContentType := S.FContentType;
  FContentVersion := S.FContentVersion;
  FDate := S.FDate;
  FExpires := S.FExpires;
  FLastModified := S.FLastModified;
  FPragma := S.FPragma;
end;

procedure TIdEntityHeaderInfo.Clear;
begin
  FConnection := '';
  FContentVersion := '';
  FContentEncoding := '';
  FContentLanguage := '';
  FContentType := 'text/html';
  FContentLength := -1;
  FHasContentLength := False;
  FContentRangeStart := 0;
  FContentRangeEnd := 0;
  FDate := 0;
  FLastModified := 0;
  FExpires := 0;
  FCacheControl := '';
  FPragma := '';
  FRawHeaders.Clear;
end;

procedure TIdEntityHeaderInfo.SetContentLength(const AValue: Integer);
begin
  FContentLength := AValue;
  FHasContentLength := AValue >= 0;
end;

procedure TIdEntityHeaderInfo.SetCustomHeaders(const AValue: TIdHeaderList);
begin
  FCustomHeaders.Assign(AValue);
end;

procedure TIdEntityHeaderInfo.ProcessHeaders;
var
  S: string;
begin
  FCacheControl := FRawHeaders.Values['Cache-control'];
  FConnection := FRawHeaders.Values['Connection'];
  FContentVersion := FRawHeaders.Values['Content-Version'];
  FContentEncoding := FRawHeaders.Values['Content-Encoding'];
  FContentLanguage := FRawHeaders.Values['Content-Language'];
  FContentType := FRawHeaders.Values['Content-Type'];
  S := FRawHeaders.Values['Content-Length'];
  if S <> '' then ContentLength := StrToIntDef(S, -1) else ContentLength := -1;
  S := FRawHeaders.Values['Content-Range'];
  FContentRangeStart := 0;
  FContentRangeEnd := 0;
  if S <> '' then
  begin
    Fetch(S, ' ');
    FContentRangeStart := StrToIntDef(Fetch(S, '-'), 0);
    FContentRangeEnd := StrToIntDef(Fetch(S, '/'), 0);
  end;
  FDate := GMTToLocalDateTime(FRawHeaders.Values['Date']);
  FLastModified := GMTToLocalDateTime(FRawHeaders.Values['Last-Modified']);
  FExpires := GMTToLocalDateTime(FRawHeaders.Values['Expires']);
  FPragma := FRawHeaders.Values['Pragma'];
end;

procedure TIdEntityHeaderInfo.SetHeaders;
begin
  FRawHeaders.Clear;
  if FConnection <> '' then FRawHeaders.Values['Connection'] := FConnection;
  if FContentVersion <> '' then FRawHeaders.Values['Content-Version'] := FContentVersion;
  if FContentEncoding <> '' then FRawHeaders.Values['Content-Encoding'] := FContentEncoding;
  if FContentLanguage <> '' then FRawHeaders.Values['Content-Language'] := FContentLanguage;
  if FContentType <> '' then FRawHeaders.Values['Content-Type'] := FContentType;
  if (FContentRangeStart > 0) or (FContentRangeEnd > 0) then
    if FContentRangeEnd > 0 then
      FRawHeaders.Values['Content-Range'] := Format('bytes %d-%d/*', [Integer(FContentRangeStart),
        Integer(FContentRangeEnd)])
    else
      FRawHeaders.Values['Content-Range'] := Format('bytes %d-/*', [Integer(FContentRangeStart)]);
  if FCacheControl <> '' then FRawHeaders.Values['Cache-control'] := FCacheControl;
  if FDate > 0 then FRawHeaders.Values['Date'] := DateTimeToInternetStr(FDate);
  if FExpires > 0 then FRawHeaders.Values['Expires'] := DateTimeToInternetStr(FExpires);
  if FPragma <> '' then FRawHeaders.Values['Pragma'] := FPragma;
end;

{ ---- TIdProxyConnectionInfo ---- }

constructor TIdProxyConnectionInfo.Create;
begin
  inherited Create;
  Clear;
end;

procedure TIdProxyConnectionInfo.Assign(Source: TPersistent);
var
  S: TIdProxyConnectionInfo;
begin
  if not (Source is TIdProxyConnectionInfo) then
  begin
    inherited Assign(Source);
    Exit;
  end;
  S := TIdProxyConnectionInfo(Source);
  FPassword := S.FPassword;
  FPort := S.FPort;
  FServer := S.FServer;
  FUsername := S.FUsername;
  FBasicByDefault := S.FBasicByDefault;
end;

procedure TIdProxyConnectionInfo.Clear;
begin
  FServer := '';
  FUsername := '';
  FPassword := '';
  FPort := 0;
end;

procedure TIdProxyConnectionInfo.SetHeaders(Headers: TIdHeaderList);
begin
  if FBasicByDefault and (FUsername <> '') then
    Headers.Values['Proxy-Authorization'] := IdBasicAuthorization(FUsername, FPassword);
end;

{ ---- TIdRequestHeaderInfo ---- }

procedure TIdRequestHeaderInfo.Assign(Source: TPersistent);
var
  S: TIdRequestHeaderInfo;
begin
  inherited Assign(Source);
  if not (Source is TIdRequestHeaderInfo) then Exit;
  S := TIdRequestHeaderInfo(Source);
  FAccept := S.FAccept;
  FAcceptCharSet := S.FAcceptCharSet;
  FAcceptEncoding := S.FAcceptEncoding;
  FAcceptLanguage := S.FAcceptLanguage;
  FFrom := S.FFrom;
  FPassword := S.FPassword;
  FReferer := S.FReferer;
  FUserAgent := S.FUserAgent;
  FUserName := S.FUserName;
  FHost := S.FHost;
  FBasicByDefault := S.FBasicByDefault;
  FProxyConnection := S.FProxyConnection;
end;

procedure TIdRequestHeaderInfo.Clear;
begin
  inherited Clear;
  FAccept := 'text/html, */*';
  FAcceptCharSet := '';
  FAcceptEncoding := '';
  FAcceptLanguage := '';
  FFrom := '';
  FPassword := '';
  FReferer := '';
  FUserAgent := 'Mozilla/3.0 (compatible; Indy Library)';
  FUserName := '';
  FHost := '';
  FProxyConnection := '';
end;

procedure TIdRequestHeaderInfo.ProcessHeaders;
begin
  inherited ProcessHeaders;
  FAccept := FRawHeaders.Values['Accept'];
  FAcceptCharSet := FRawHeaders.Values['Accept-Charset'];
  FAcceptEncoding := FRawHeaders.Values['Accept-Encoding'];
  FAcceptLanguage := FRawHeaders.Values['Accept-Language'];
  FHost := FRawHeaders.Values['Host'];
  FFrom := FRawHeaders.Values['From'];
  FReferer := FRawHeaders.Values['Referer'];
  FUserAgent := FRawHeaders.Values['User-Agent'];
  FProxyConnection := FRawHeaders.Values['Proxy-Connection'];
end;

procedure TIdRequestHeaderInfo.SetHeaders;
var
  I: Integer;
begin
  inherited SetHeaders;
  if FProxyConnection <> '' then FRawHeaders.Values['Proxy-Connection'] := FProxyConnection;
  if FHost <> '' then FRawHeaders.Values['Host'] := FHost;
  if FAccept <> '' then FRawHeaders.Values['Accept'] := FAccept;
  if FAcceptCharSet <> '' then FRawHeaders.Values['Accept-Charset'] := FAcceptCharSet;
  { Android's client asks for compressed bodies and unpacks them itself }
  if FAcceptEncoding <> '' then FRawHeaders.Values['Accept-Encoding'] := FAcceptEncoding;
  if FAcceptLanguage <> '' then FRawHeaders.Values['Accept-Language'] := FAcceptLanguage;
  if FFrom <> '' then FRawHeaders.Values['From'] := FFrom;
  if FReferer <> '' then FRawHeaders.Values['Referer'] := FReferer;
  if FUserAgent <> '' then FRawHeaders.Values['User-Agent'] := FUserAgent;
  if FBasicByDefault and ((FUserName <> '') or (FPassword <> '')) then
    FRawHeaders.Values['Authorization'] := IdBasicAuthorization(FUserName, FPassword);
  for I := 0 to FCustomHeaders.Count - 1 do FRawHeaders.Add(FCustomHeaders[I]);
end;

{ ---- TIdResponseHeaderInfo ---- }

constructor TIdResponseHeaderInfo.Create;
begin
  inherited Create;
  FProxyAuthenticate := TIdHeaderList.Create;
  FWWWAuthenticate := TIdHeaderList.Create;
end;

destructor TIdResponseHeaderInfo.Destroy;
begin
  FProxyAuthenticate.Free;
  FWWWAuthenticate.Free;
  inherited Destroy;
end;

procedure TIdResponseHeaderInfo.Clear;
begin
  inherited Clear;
  FContentType := '';
  FLocation := '';
  FServer := '';
  FProxyConnection := '';
  if FProxyAuthenticate <> nil then FProxyAuthenticate.Clear;
  if FWWWAuthenticate <> nil then FWWWAuthenticate.Clear;
end;

procedure TIdResponseHeaderInfo.ProcessHeaders;
begin
  inherited ProcessHeaders;
  FLocation := FRawHeaders.Values['Location'];
  FServer := FRawHeaders.Values['Server'];
  FProxyConnection := FRawHeaders.Values['Proxy-Connection'];
  FProxyAuthenticate.Clear;
  FRawHeaders.Extract('Proxy-Authenticate', FProxyAuthenticate);
  FWWWAuthenticate.Clear;
  FRawHeaders.Extract('WWW-Authenticate', FWWWAuthenticate);
end;

end.
