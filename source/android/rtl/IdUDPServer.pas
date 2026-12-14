{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdUDPServer;

{ D6 Studio - Indy 9's UDP server for Android programs: a thread for each binding receives, OnUDPRead gets each
  datagram on the main thread (synchronized) or, with ThreadedEvent, on that thread; ABinding.SendTo answers }

interface

uses
  SysUtils, Classes, IdComponent, IdException, IdGlobal, IdStack, IdSocketHandle, IdThread, IdUDPBase, AndroidNet;

type
  TUDPReadEvent = procedure(Sender: TObject; AData: TStream; ABinding: TIdSocketHandle) of object;
  TIdUDPServer = class;

  TIdUDPListenerThread = class(TIdThread)
  protected
    FBinding: TIdSocketHandle;
    FBuffer: TMemoryStream;
    FBufferSize: Integer;
  public
    FServer: TIdUDPServer;
    constructor CreateListener(const ABufferSize: Integer; Owner: TIdUDPServer; ABinding: TIdSocketHandle);
    destructor Destroy; override;
    procedure Run; override;
    procedure UDPRead;
  end;

  TIdUDPServer = class(TIdUDPBase)
  protected
    FBindings: TIdSocketHandles;
    FListeners: TList;
    FListening: Boolean;
    FOnUDPRead: TUDPReadEvent;
    FThreadedEvent: Boolean;
    function GetDefaultPort: Integer;
    procedure SetDefaultPort(const AValue: Integer);
    procedure DoUDPRead(AData: TStream; ABinding: TIdSocketHandle); virtual;
    function GetBinding: TIdSocketHandle; override;
    procedure CloseBinding; override;
    procedure BroadcastEnabledChanged; override;
    function GetActive: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Bindings: TIdSocketHandles read FBindings;
    property DefaultPort: Integer read GetDefaultPort write SetDefaultPort;
    property OnUDPRead: TUDPReadEvent read FOnUDPRead write FOnUDPRead;
    property ThreadedEvent: Boolean read FThreadedEvent write FThreadedEvent;
  end;

  EIdUDPServerException = class(EIdUDPException);

implementation

{ ---- TIdUDPListenerThread ---- }

constructor TIdUDPListenerThread.CreateListener(const ABufferSize: Integer; Owner: TIdUDPServer;
  ABinding: TIdSocketHandle);
begin
  Create(True);
  FBufferSize := ABufferSize;
  FServer := Owner;
  FBinding := ABinding;
  FBuffer := TMemoryStream.Create;
  FreeOnTerminate := True;
end;

destructor TIdUDPListenerThread.Destroy;
begin
  FBuffer.Free;
  inherited Destroy;
end;

procedure TIdUDPListenerThread.Run;
var
  Data: TBytes;
  IP: string;
  Port, N: Integer;
begin
  N := FBinding.Datagram.ReceiveFrom(NetForever, FBufferSize, Data, IP, Port);
  if (N < 0) or Terminated then
  begin
    Stop;
    Exit;
  end;
  FBinding.PeerIP := IP;
  FBinding.PeerPort := Port;
  FBuffer.Clear;
  if N > 0 then FBuffer.WriteBuffer(Data[0], N);
  FBuffer.Position := 0;
  if FServer.ThreadedEvent then UDPRead else Synchronize(UDPRead);
end;

procedure TIdUDPListenerThread.UDPRead;
begin
  FServer.DoUDPRead(FBuffer, FBinding);
end;

{ ---- TIdUDPServer ---- }

constructor TIdUDPServer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBindings := TIdSocketHandles.Create(Self);
  FListeners := TList.Create;
end;

destructor TIdUDPServer.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

function TIdUDPServer.GetDefaultPort: Integer;
begin
  Result := FBindings.DefaultPort;
end;

procedure TIdUDPServer.SetDefaultPort(const AValue: Integer);
begin
  FBindings.DefaultPort := AValue;
end;

procedure TIdUDPServer.DoUDPRead(AData: TStream; ABinding: TIdSocketHandle);
begin
  if Assigned(FOnUDPRead) then FOnUDPRead(Self, AData, ABinding);
end;

function TIdUDPServer.GetActive: Boolean;
begin
  Result := FListening;
end;

{ every binding opened, a thread receiving on each; the first is the server's Binding }
function TIdUDPServer.GetBinding: TIdSocketHandle;
var
  I, Code: Integer;
  B: TIdSocketHandle;
  T: TIdUDPListenerThread;
begin
  if not FListening then
  begin
    if FBindings.Count = 0 then FBindings.Add;
    for I := 0 to FBindings.Count - 1 do
    begin
      B := FBindings[I];
      B.Datagram := TNetDatagram.Create;
      Code := B.Datagram.Open(B.IP, B.Port, FBroadcastEnabled);
      if Code <> 0 then
      begin
        CloseBinding;
        GStack.RaiseSocketError(Code);
      end;
      if B.Port = 0 then B.Port := B.Datagram.LocalPort;
    end;
    FListening := True;
    for I := 0 to FBindings.Count - 1 do
    begin
      T := TIdUDPListenerThread.CreateListener(FBufferSize, Self, FBindings[I]);
      FListeners.Add(T);
      T.Start;
    end;
    FBinding := FBindings[0];
  end;
  Result := FBinding;
end;

procedure TIdUDPServer.CloseBinding;
var
  I: Integer;
begin
  FListening := False;
  for I := 0 to FListeners.Count - 1 do TIdUDPListenerThread(FListeners[I]).Stop;
  FListeners.Clear;
  for I := 0 to FBindings.Count - 1 do
    if FBindings[I].Datagram <> nil then
    begin
      FBindings[I].Datagram.Close;
      FBindings[I].Datagram := nil;
    end;
  FBinding := nil;
end;

procedure TIdUDPServer.BroadcastEnabledChanged;
var
  I: Integer;
begin
  for I := 0 to FBindings.Count - 1 do
    if FBindings[I].Datagram <> nil then FBindings[I].Datagram.SetBroadcast(FBroadcastEnabled);
end;

end.
