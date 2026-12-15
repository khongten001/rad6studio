{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdSSLOpenSSL;

{ D6 Studio - Indy 9's SSL I/O handler for Android programs, on Android's own TLS instead of OpenSSL's DLLs: a TCP
  client whose IOHandler it is talks TLS once PassThrough is off - at Connect, or when the program turns it off on a
  connection (STARTTLS) -, the server's certificate checked by Android against its certificates and the host's name.
  TIdHTTP needs none for https:// addresses. SSLOptions are kept for the form's sake: Android chooses the protocol
  and checks the certificates itself. A server's TLS is not there. }

interface

uses
  SysUtils, Classes, IdComponent, IdException, IdStack, IdIOHandlerSocket, AndroidNet;

type
  TIdSSLVersion = (sslvSSLv2, sslvSSLv23, sslvSSLv3, sslvTLSv1);
  TIdSSLMode = (sslmUnassigned, sslmClient, sslmServer, sslmBoth);
  TIdSSLVerifyMode = (sslvrfPeer, sslvrfFailIfNoPeerCert, sslvrfClientOnce);
  TIdSSLVerifyModeSet = set of TIdSSLVerifyMode;

  EIdOpenSSLError = class(EIdException);
  EIdOSSLConnectError = class(EIdOpenSSLError);

  TIdSSLOptions = class(TPersistent)
  protected
    FMethod: TIdSSLVersion;
    FMode: TIdSSLMode;
    FVerifyDepth: Integer;
    FVerifyMode: TIdSSLVerifyModeSet;
    FRootCertFile, FCertFile, FKeyFile, FVerifyDirs, FCipherList: string;
  public
    procedure Assign(Source: TPersistent); override;
    property RootCertFile: string read FRootCertFile write FRootCertFile;
    property CertFile: string read FCertFile write FCertFile;
    property KeyFile: string read FKeyFile write FKeyFile;
    property Method: TIdSSLVersion read FMethod write FMethod;
    property Mode: TIdSSLMode read FMode write FMode;
    property VerifyMode: TIdSSLVerifyModeSet read FVerifyMode write FVerifyMode;
    property VerifyDepth: Integer read FVerifyDepth write FVerifyDepth;
    property VerifyDirs: string read FVerifyDirs write FVerifyDirs;
    property CipherList: string read FCipherList write FCipherList;
  end;

  TCallbackEvent = procedure(Msg: string) of object;
  TPasswordEvent = procedure(var Password: string) of object;

  TIdSSLIOHandlerSocket = class(TIdIOHandlerSocket)
  private
    FSSLOptions: TIdSSLOptions;
    FPassThrough: Boolean;
    FHost: string;
    FOnStatusInfo: TCallbackEvent;
    FOnGetPassword: TPasswordEvent;
    procedure SetPassThrough(const Value: Boolean);
    procedure StartTls;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Opened(ANet: TNetSocket; const AHost: string); override;
    { off: TLS from now on (at Connect when off before it) }
    property PassThrough: Boolean read FPassThrough write SetPassThrough;
    property SSLOptions: TIdSSLOptions read FSSLOptions;
    property OnStatusInfo: TCallbackEvent read FOnStatusInfo write FOnStatusInfo;
    property OnGetPassword: TPasswordEvent read FOnGetPassword write FOnGetPassword;
  end;

implementation

procedure TIdSSLOptions.Assign(Source: TPersistent);
var
  S: TIdSSLOptions;
begin
  if not (Source is TIdSSLOptions) then
  begin
    inherited Assign(Source);
    Exit;
  end;
  S := TIdSSLOptions(Source);
  FMethod := S.FMethod;
  FMode := S.FMode;
  FVerifyDepth := S.FVerifyDepth;
  FVerifyMode := S.FVerifyMode;
  FRootCertFile := S.FRootCertFile;
  FCertFile := S.FCertFile;
  FKeyFile := S.FKeyFile;
  FVerifyDirs := S.FVerifyDirs;
  FCipherList := S.FCipherList;
end;

constructor TIdSSLIOHandlerSocket.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSSLOptions := TIdSSLOptions.Create;
  FSSLOptions.Method := sslvSSLv2;
  FPassThrough := True;
end;

destructor TIdSSLIOHandlerSocket.Destroy;
begin
  FSSLOptions.Free;
  inherited Destroy;
end;

procedure TIdSSLIOHandlerSocket.StartTls;
var
  Code: Integer;
begin
  if FHost = '' then raise EIdOSSLConnectError.Create('SSL negotiation failed: a server''s TLS is not available.');
  Code := FNet.StartTls(FHost);
  if Code <> 0 then raise EIdOSSLConnectError.Create(FNet.ErrorText);
  if Assigned(FOnStatusInfo) then FOnStatusInfo('SSL negotiation finished successfully');
end;

procedure TIdSSLIOHandlerSocket.Opened(ANet: TNetSocket; const AHost: string);
begin
  inherited Opened(ANet, AHost);
  FHost := AHost;
  if not FPassThrough then StartTls;
end;

procedure TIdSSLIOHandlerSocket.SetPassThrough(const Value: Boolean);
begin
  if FPassThrough = Value then Exit;
  FPassThrough := Value;
  if not Value and (FNet <> nil) and FNet.Connected then StartTls;
end;

end.
