{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdHTTP;

{ D6 Studio - Indy 9's HTTP client for Android programs, on Android's own HTTP client (AndroidNet's TNetHttp): http://
  and https:// - TLS and the certificates Android's, no SSL handler needed -, Get, Post, Put, Head, Options and Trace
  with Indy's events (OnWork while a body goes or comes, OnRedirect, OnStatus), its headers (Request, Response),
  redirects as Indy follows them (HandleRedirects, RedirectMaximum), Basic authentication, a proxy, cookies kept for
  the program's run (AllowCookies). A call waits with the screen going on, as with a TIdAntiFreeze on Windows. A body
  read as text is decoded by the response's charset, UTF-8 without one. }

interface

uses
  SysUtils, Classes, IdGlobal, IdException, IdComponent, IdTCPClient, IdHeaderList, IdHTTPHeaderInfo, IdURI,
  AndroidNet;

const
  Id_TIdHTTP_ProtocolVersion = 1;
  Id_TIdHTTP_RedirectMax = 15;
  Id_TIdHTTP_HandleRedirects = False;

type
  TIdHTTPMethod = (hmHead, hmGet, hmPost, hmOptions, hmTrace, hmPut, hmDelete, hmConnect);
  TIdHTTPWhatsNext = (wnGoToURL, wnJustExit, wnDontKnow, wnReadAndGo, wnAuthRequest);
  TIdHTTPConnectionType = (ctNormal, ctSSL, ctProxy, ctSSLProxy);
  TIdHTTPOption = (hoInProcessAuth, hoKeepOrigProtocol, hoForceEncodeParams);
  TIdHTTPOptions = set of TIdHTTPOption;
  TIdHTTPProtocolVersion = (pv1_0, pv1_1);

  TIdHTTPOnRedirectEvent = procedure(Sender: TObject; var dest: string; var NumRedirect: Integer;
    var Handled: Boolean; var VMethod: TIdHTTPMethod) of object;

  EIdUnknownProtocol = class(EIdException);
  EIdHTTPProtocolException = class(EIdProtocolReplyError)
  protected
    FErrorMessage: string;
  public
    { AnErrCode the response's code, AsReplyMessage its status line, AsErrorMessage its body }
    constructor CreateError(const AnErrCode: Integer; const AsReplyMessage: string; const AsErrorMessage: string);
    property ErrorMessage: string read FErrorMessage;
    property ErrorCode: Integer read FReplyErrorCode;
  end;

  TIdCustomHTTP = class;

  TIdHTTPResponse = class(TIdResponseHeaderInfo)
  protected
    FHTTP: TIdCustomHTTP;
    FResponseCode: Integer;
    FResponseText: string;
    FKeepAlive: Boolean;
    FContentStream: TStream;
    FResponseVersion: TIdHTTPProtocolVersion;
  public
    constructor Create(AParent: TIdCustomHTTP);
    property KeepAlive: Boolean read FKeepAlive write FKeepAlive;
    { the status line: HTTP/1.1 200 OK }
    property ResponseText: string read FResponseText write FResponseText;
    property ResponseCode: Integer read FResponseCode write FResponseCode;
    property ResponseVersion: TIdHTTPProtocolVersion read FResponseVersion write FResponseVersion;
    property ContentStream: TStream read FContentStream write FContentStream;
  end;

  TIdHTTPRequest = class(TIdRequestHeaderInfo)
  protected
    FHTTP: TIdCustomHTTP;
    FURL: string;
    FMethod: TIdHTTPMethod;
    FSourceStream: TStream;
  public
    constructor Create(AHTTP: TIdCustomHTTP);
    property URL: string read FURL write FURL;
    property Method: TIdHTTPMethod read FMethod write FMethod;
    property Source: TStream read FSourceStream write FSourceStream;
  end;

  TIdCustomHTTP = class(TIdTCPClient)
  protected
    FAllowCookies: Boolean;
    FHandleRedirects: Boolean;
    FProtocolVersion: TIdHTTPProtocolVersion;
    FHTTPProto: Boolean;
    FRedirectCount: Integer;
    FRedirectMax: Integer;
    FProxyParams: TIdProxyConnectionInfo;
    FRequest: TIdHTTPRequest;
    FResponse: TIdHTTPResponse;
    FURI: TIdURI;
    FHTTPOptions: TIdHTTPOptions;
    FOnRedirect: TIdHTTPOnRedirectEvent;
    procedure SetRequest(Value: TIdHTTPRequest);
    procedure SetProxyParams(Value: TIdProxyConnectionInfo);
    function GetResponseCode: Integer;
    function GetResponseText: string;
    { the form's fields as a body: Name=Value lines joined by &, escaped with hoForceEncodeParams }
    function SetRequestParams(AStrings: TStrings): string;
    { Dest, relative or whole, against the address of the request before it }
    function Absolute(const Dest, Base: string): string;
    { the response's body into AStream (nil: read and dropped); its text when AsText }
    function ReadBody(Net: TNetHttp; AStream: TStream; AsText: Boolean): string;
    function DoOnRedirect(var Location: string; var VMethod: TIdHTTPMethod; RedirectCount: Integer): Boolean; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { AMethod to AURL with ASource's bytes as the body; the response's body into AResponseContent (nil: dropped) }
    procedure DoRequest(const AMethod: TIdHTTPMethod; AURL: string; const ASource, AResponseContent: TStream);
      virtual;
    procedure Options(AURL: string);
    procedure Get(AURL: string; const AResponseContent: TStream); overload;
    function Get(AURL: string): string; overload;
    procedure Trace(AURL: string; const AResponseContent: TStream); overload;
    function Trace(AURL: string): string; overload;
    procedure Head(AURL: string);
    function Post(AURL: string; const ASource: TStrings): string; overload;
    function Post(AURL: string; const ASource: TStream): string; overload;
    procedure Post(AURL: string; const ASource: TStrings; const AResponseContent: TStream); overload;
    procedure Post(AURL: string; const ASource, AResponseContent: TStream); overload;
    function Put(AURL: string; const ASource: TStream): string; overload;
    procedure Put(AURL: string; const ASource, AResponseContent: TStream); overload;
    property ResponseCode: Integer read GetResponseCode;
    property ResponseText: string read GetResponseText;
    property Response: TIdHTTPResponse read FResponse;
    property URL: TIdURI read FURI;
    property RedirectCount: Integer read FRedirectCount;
    property AllowCookies: Boolean read FAllowCookies write FAllowCookies;
    property HandleRedirects: Boolean read FHandleRedirects write FHandleRedirects;
    property ProtocolVersion: TIdHTTPProtocolVersion read FProtocolVersion write FProtocolVersion;
    property RedirectMaximum: Integer read FRedirectMax write FRedirectMax;
    property ProxyParams: TIdProxyConnectionInfo read FProxyParams write SetProxyParams;
    property Request: TIdHTTPRequest read FRequest write SetRequest;
    property HTTPOptions: TIdHTTPOptions read FHTTPOptions write FHTTPOptions;
    property OnRedirect: TIdHTTPOnRedirectEvent read FOnRedirect write FOnRedirect;
  end;

  TIdHTTP = class(TIdCustomHTTP)
  end;

implementation

uses
  AndroidApi, IdStack, IdMultipartFormData, IdSSLOpenSSL;

const
  MethodNames: array[TIdHTTPMethod] of string = ('HEAD', 'GET', 'POST', 'OPTIONS', 'TRACE', 'PUT', 'DELETE',
    'CONNECT');

{ ---- EIdHTTPProtocolException ---- }

constructor EIdHTTPProtocolException.CreateError(const AnErrCode: Integer; const AsReplyMessage: string;
  const AsErrorMessage: string);
begin
  inherited CreateError(AnErrCode, AsReplyMessage);
  FErrorMessage := AsErrorMessage;
end;

{ ---- TIdHTTPResponse, TIdHTTPRequest ---- }

constructor TIdHTTPResponse.Create(AParent: TIdCustomHTTP);
begin
  inherited Create;
  FHTTP := AParent;
end;

constructor TIdHTTPRequest.Create(AHTTP: TIdCustomHTTP);
begin
  inherited Create;
  FHTTP := AHTTP;
end;

{ ---- TIdCustomHTTP ---- }

constructor TIdCustomHTTP.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FURI := TIdURI.Create('');
  FAllowCookies := True;
  FProtocolVersion := pv1_1;
  FRedirectMax := Id_TIdHTTP_RedirectMax;
  FHandleRedirects := Id_TIdHTTP_HandleRedirects;
  FHTTPOptions := [hoForceEncodeParams];
  FProxyParams := TIdProxyConnectionInfo.Create;
  FRequest := TIdHTTPRequest.Create(Self);
  FResponse := TIdHTTPResponse.Create(Self);
  Port := 80;
end;

destructor TIdCustomHTTP.Destroy;
begin
  FURI.Free;
  FProxyParams.Free;
  FRequest.Free;
  FResponse.Free;
  inherited Destroy;
end;

procedure TIdCustomHTTP.SetRequest(Value: TIdHTTPRequest);
begin
  FRequest.Assign(Value);
end;

procedure TIdCustomHTTP.SetProxyParams(Value: TIdProxyConnectionInfo);
begin
  FProxyParams.Assign(Value);
end;

function TIdCustomHTTP.GetResponseCode: Integer;
begin
  Result := FResponse.ResponseCode;
end;

function TIdCustomHTTP.GetResponseText: string;
begin
  Result := FResponse.ResponseText;
end;

function TIdCustomHTTP.SetRequestParams(AStrings: TStrings): string;
var
  I, P: Integer;
  S: string;
begin
  Result := '';
  for I := 0 to AStrings.Count - 1 do
  begin
    S := AStrings[I];
    if hoForceEncodeParams in FHTTPOptions then
    begin
      P := Pos('=', S);
      if P > 0 then S := IdEscape(Copy(S, 1, P - 1), '-_.*', True) + '=' + IdEscape(Copy(S, P + 1, MaxInt), '-_.*', True)
      else S := IdEscape(S, '-_.*', True);
    end;
    if I > 0 then Result := Result + '&';
    Result := Result + S;
  end;
end;

function TIdCustomHTTP.Absolute(const Dest, Base: string): string;
var
  U: TIdURI;
  Path: string;
begin
  if Pos('://', Dest) > 0 then
  begin
    Result := Dest;
    Exit;
  end;
  U := TIdURI.Create(Base);
  try
    if Copy(Dest, 1, 2) = '//' then
      Result := U.Protocol + ':' + Dest
    else
    begin
      if Copy(Dest, 1, 1) = '/' then Path := Dest else Path := U.Path + Dest;
      U.NormalizePath(Path);
      Result := U.Protocol + '://' + U.Host;
      if U.Port <> '' then Result := Result + ':' + U.Port;
      Result := Result + Path;
    end;
  finally
    U.Free;
  end;
end;

function TIdCustomHTTP.DoOnRedirect(var Location: string; var VMethod: TIdHTTPMethod;
  RedirectCount: Integer): Boolean;
begin
  Result := FHandleRedirects;
  if Assigned(FOnRedirect) then FOnRedirect(Self, Location, RedirectCount, Result, VMethod);
end;

{ the charset a Content-Type names; '' none }
function CharsetOf(const ContentType: string): string;
var
  P: Integer;
begin
  Result := '';
  P := Pos('CHARSET=', UpperCase(ContentType));
  if P = 0 then Exit;
  Result := Copy(ContentType, P + 8, MaxInt);
  P := Pos(';', Result);
  if P > 0 then Result := Copy(Result, 1, P - 1);
  Result := Trim(StringReplace(Result, '"', '', [rfReplaceAll]));
end;

{ Count bytes of B as text in Charset ('' UTF-8), UTF-8 when Android does not know it }
function BytesText(const B: TBytes; Count: Integer; const Charset: string): string;
begin
  Result := '';
  if Count <= 0 then Exit;
  if (Charset = '') or SameText(Charset, 'utf-8') then
  begin
    Result := Utf8Text(B, Count);
    Exit;
  end;
  try
    Result := JString.Create(B, 0, Count, Charset).toString;
  except
    on E: JThrowable do Result := Utf8Text(B, Count);
  end;
end;

function TIdCustomHTTP.ReadBody(Net: TNetHttp; AStream: TStream; AsText: Boolean): string;
var
  Data, All: TBytes;
  N, Total, I: Integer;
begin
  Result := '';
  Total := 0;
  SetLength(All, 0);
  BeginWork(wmRead, FResponse.ContentLength);
  try
    repeat
      N := Net.Read(Data);
      if N < 0 then GStack.RaiseSocketError(Net.Error);
      if N = 0 then Break;
      if AStream <> nil then AStream.Write(Data[0], N);
      if AsText then
      begin
        if Total + N > Length(All) then
          if Length(All) * 2 > Total + N then SetLength(All, Length(All) * 2) else SetLength(All, Total + N);
        for I := 0 to N - 1 do All[Total + I] := Data[I];
      end;
      Inc(Total, N);
      DoWork(wmRead, N);
    until False;
  finally
    EndWork(wmRead);
  end;
  if AsText then Result := BytesText(All, Total, CharsetOf(FResponse.ContentType));
end;

procedure TIdCustomHTTP.DoRequest(const AMethod: TIdHTTPMethod; AURL: string; const ASource,
  AResponseContent: TStream);
var
  Net: TNetHttp;
  Method: TIdHTTPMethod;
  Body: TBytes;
  HasBody, Redirected: Boolean;
  Code, N: Integer;
  ErrorBody: string;
begin
  Method := AMethod;
  FRedirectCount := 0;
  if FAllowCookies and (JCookieHandler.getDefault = nil) then JCookieHandler.setDefault(JCookieManager.Create);
  repeat
    Redirected := False;
    FURI.URI := AURL;
    if not SameText(FURI.Protocol, 'http') and not SameText(FURI.Protocol, 'https') then
      raise EIdUnknownProtocol.Create('Protocol is unknown');
    FHost := FURI.Host;
    if FURI.Port <> '' then Port := StrToIntDef(FURI.Port, 80)
    else if SameText(FURI.Protocol, 'https') then Port := 443
    else Port := 80;
    FRequest.URL := AURL;
    FRequest.Method := Method;
    FRequest.Source := ASource;
    { the address's own user, as Indy takes it }
    if (FURI.Username <> '') and (FRequest.Username = '') then
    begin
      FRequest.Username := TIdURI.URLDecode(FURI.Username);
      FRequest.Password := TIdURI.URLDecode(FURI.Password);
      FRequest.BasicAuthentication := True;
    end;
    HasBody := (ASource <> nil) and (Method in [hmPost, hmPut]);
    SetLength(Body, 0);
    if HasBody then
    begin
      SetLength(Body, ASource.Size);
      ASource.Position := 0;
      if Length(Body) > 0 then N := ASource.Read(Body[0], Length(Body)) else N := 0;
      SetLength(Body, N);
      FRequest.ContentLength := N;
    end
    else
      FRequest.ContentLength := -1;
    FRequest.SetHeaders;
    if FProtocolVersion = pv1_0 then FRequest.RawHeaders.Values['Connection'] := 'close';
    if not HasBody then FRequest.RawHeaders.Values['Content-Type'] := '';
    FProxyParams.SetHeaders(FRequest.RawHeaders);
    FResponse.Clear;
    FResponse.ResponseCode := 0;
    FResponse.ResponseText := '';
    Net := TNetHttp.Create;
    try
      Net.ReadTimeout := ReadTimeout;
      Net.ProxyHost := FProxyParams.ProxyServer;
      Net.ProxyPort := FProxyParams.ProxyPort;
      DoStatus(hsConnecting);
      if HasBody then BeginWork(wmWrite, Length(Body));
      try
        Code := Net.Execute(MethodNames[Method], AURL, FRequest.RawHeaders, Body, HasBody);
        if HasBody and (Code = 0) then DoWork(wmWrite, Length(Body));
      finally
        if HasBody then EndWork(wmWrite);
      end;
      if Code <> 0 then
        if Pos('SSL', Net.ErrorText) = 1 then raise EIdOSSLConnectError.Create(Net.ErrorText)
        else GStack.RaiseSocketError(Code);
      DoStatus(hsConnected);
      FResponse.RawHeaders.Assign(Net.ResponseHeaders);
      FResponse.ProcessHeaders;
      FResponse.ResponseCode := Net.Code;
      FResponse.ResponseText := Net.Status;
      if Pos('HTTP/1.0', Net.Status) = 1 then FResponse.ResponseVersion := pv1_0
      else FResponse.ResponseVersion := pv1_1;
      FResponse.KeepAlive := not SameText(FResponse.Connection, 'close');
      Code := Net.Code;
      if (Code >= 300) and (Code < 400) and (Code <> 304) and (FResponse.Location <> '') then
      begin
        AURL := Absolute(FResponse.Location, AURL);
        Inc(FRedirectCount);
        if Code = 303 then Method := hmGet;
        if DoOnRedirect(AURL, Method, FRedirectCount) and (FRedirectCount <= FRedirectMax) then
        begin
          ReadBody(Net, nil, False);
          Redirected := True;
        end;
      end;
      if not Redirected then
        if (Code >= 300) and (Code <> 304) then
        begin
          ErrorBody := ReadBody(Net, nil, True);
          raise EIdHTTPProtocolException.CreateError(Code, Net.Status, ErrorBody);
        end
        else if Method <> hmHead then
          ReadBody(Net, AResponseContent, False);
    finally
      Net.Free;
      DoStatus(hsDisconnected);
    end;
  until not Redirected;
end;

procedure TIdCustomHTTP.Options(AURL: string);
begin
  DoRequest(hmOptions, AURL, nil, nil);
end;

procedure TIdCustomHTTP.Get(AURL: string; const AResponseContent: TStream);
begin
  DoRequest(hmGet, AURL, nil, AResponseContent);
end;

{ the response's body as text, by its charset }
function StreamText(Http: TIdCustomHTTP; S: TMemoryStream): string;
begin
  Result := BytesText(S.Memory, S.Size, CharsetOf(Http.Response.ContentType));
end;

function TIdCustomHTTP.Get(AURL: string): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    Get(AURL, S);
    Result := StreamText(Self, S);
  finally
    S.Free;
  end;
end;

procedure TIdCustomHTTP.Trace(AURL: string; const AResponseContent: TStream);
begin
  DoRequest(hmTrace, AURL, nil, AResponseContent);
end;

function TIdCustomHTTP.Trace(AURL: string): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    Trace(AURL, S);
    Result := StreamText(Self, S);
  finally
    S.Free;
  end;
end;

procedure TIdCustomHTTP.Head(AURL: string);
begin
  DoRequest(hmHead, AURL, nil, nil);
end;

procedure TIdCustomHTTP.Post(AURL: string; const ASource, AResponseContent: TStream);
begin
  if ASource is TIdMultiPartFormDataStream then
    FRequest.ContentType := TIdMultiPartFormDataStream(ASource).RequestContentType;
  DoRequest(hmPost, AURL, ASource, AResponseContent);
end;

procedure TIdCustomHTTP.Post(AURL: string; const ASource: TStrings; const AResponseContent: TStream);
var
  S: TStringStream;
begin
  S := TStringStream.Create('');
  try
    S.WriteString(SetRequestParams(ASource));
    if (FRequest.ContentType = '') or SameText(FRequest.ContentType, 'text/html') then
      FRequest.ContentType := 'application/x-www-form-urlencoded';
    Post(AURL, S, AResponseContent);
  finally
    S.Free;
  end;
end;

function TIdCustomHTTP.Post(AURL: string; const ASource: TStrings): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    Post(AURL, ASource, S);
    Result := StreamText(Self, S);
  finally
    S.Free;
  end;
end;

function TIdCustomHTTP.Post(AURL: string; const ASource: TStream): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    Post(AURL, ASource, S);
    Result := StreamText(Self, S);
  finally
    S.Free;
  end;
end;

procedure TIdCustomHTTP.Put(AURL: string; const ASource, AResponseContent: TStream);
begin
  DoRequest(hmPut, AURL, ASource, AResponseContent);
end;

function TIdCustomHTTP.Put(AURL: string; const ASource: TStream): string;
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    Put(AURL, ASource, S);
    Result := StreamText(Self, S);
  finally
    S.Free;
  end;
end;

end.
