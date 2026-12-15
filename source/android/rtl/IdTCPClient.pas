{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdTCPClient;

{ D6 Studio - Indy 9's TCP client for Android programs: Connect waits for the connection, on the main thread with the
  screen going on }

interface

uses
  SysUtils, Classes, IdStack, IdException, IdGlobal, IdComponent, IdTCPConnection, AndroidNet;

const
  BoundPortDefault = 0;

type
  TIdTCPClient = class(TIdTCPConnection)
  protected
    FBoundIP: string;
    FBoundPort: Integer;
    FBoundPortMax: Integer;
    FBoundPortMin: Integer;
    FHost: string;
    FOnConnected: TNotifyEvent;
    FPassword: string;
    FPort: Integer;
    FUsername: string;
    procedure SetHost(const Value: string); virtual;
    procedure SetPort(const Value: Integer); virtual;
    procedure DoOnConnected; virtual;
    property Username: string read FUsername write FUsername;
    property Password: string read FPassword write FPassword;
  public
    { Host's Port, within ATimeout milliseconds (IdTimeoutDefault: the system's limit) }
    procedure Connect(const ATimeout: Integer = IdTimeoutDefault); virtual;
    function ConnectAndGetAll: string; virtual;
    property BoundPortMax: Integer read FBoundPortMax write FBoundPortMax;
    property BoundPortMin: Integer read FBoundPortMin write FBoundPortMin;
    property BoundIP: string read FBoundIP write FBoundIP;
    property BoundPort: Integer read FBoundPort write FBoundPort;
    property Host: string read FHost write SetHost;
    property OnConnected: TNotifyEvent read FOnConnected write FOnConnected;
    property Port: Integer read FPort write SetPort;
  end;

implementation

procedure TIdTCPClient.SetHost(const Value: string);
begin
  FHost := Value;
end;

procedure TIdTCPClient.SetPort(const Value: Integer);
begin
  FPort := Value;
end;

procedure TIdTCPClient.DoOnConnected;
begin
  if Assigned(FOnConnected) then FOnConnected(Self);
end;

procedure TIdTCPClient.Connect(const ATimeout: Integer);
var
  Net: TNetSocket;
  Code, Wait: Integer;
begin
  if Connected then raise EIdAlreadyConnected.Create('Already connected.');
  DoStatus(hsResolving);
  DoStatus(hsConnecting);
  if ATimeout < 0 then Wait := 0 else Wait := ATimeout;
  Net := TNetSocket.Create;
  Code := Net.Connect(FHost, FPort, Wait, FBoundIP, FBoundPort);
  if Code <> 0 then GStack.RaiseSocketError(Code);
  AttachSocket(Net, FHost);
  DoStatus(hsConnected);
  DoOnConnected;
end;

function TIdTCPClient.ConnectAndGetAll: string;
begin
  Connect;
  try
    Result := AllData;
  finally
    Disconnect;
  end;
end;

end.
