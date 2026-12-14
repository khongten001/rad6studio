{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdUDPBase;

{ D6 Studio - Indy 9's UDP base for Android programs, on AndroidNet: sends, and receives waiting up to a time limit (on
  the main thread with the screen going on); text in UTF-8 }

interface

uses
  SysUtils, Classes, IdComponent, IdException, IdGlobal, IdStack, IdSocketHandle, AndroidNet;

const
  ID_UDP_BUFFERSIZE = 8192;

type
  TIdUDPBase = class(TIdComponent)
  protected
    FBindingList: TIdSocketHandles;
    FBinding: TIdSocketHandle;
    FBufferSize: Integer;
    FDsgnActive: Boolean;
    FHost: string;
    FPort: Integer;
    FReceiveTimeout: Integer;
    FBroadcastEnabled: Boolean;
    procedure BroadcastEnabledChanged; virtual;
    procedure CloseBinding; virtual;
    function GetActive: Boolean; virtual;
    procedure SetActive(const Value: Boolean);
    procedure SetBroadcastFlag(const Enabled: Boolean; ABinding: TIdSocketHandle = nil);
    procedure SetBroadcastEnabled(const Value: Boolean);
    { the binding, opened on any port when it was not }
    function GetBinding: TIdSocketHandle; virtual;
    { the time limit of a receive: AMSec, the component's ReceiveTimeout, or none }
    function WaitOf(AMSec: Integer): Integer;
    { the next datagram's bytes, its sender; -1 none in time }
    function ReceiveBytes(var Data: TBytes; var VPeerIP: string; var VPeerPort: Integer; AMSec: Integer): Integer;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Loaded; override;
    procedure Broadcast(const AData: string; const APort: Integer);
    function ReceiveBuffer(var ABuffer; const ABufferSize: Integer; const AMSec: Integer = IdTimeoutDefault): Integer;
    function ReceiveString(const AMSec: Integer = IdTimeoutDefault): string; overload;
    function ReceiveString(var VPeerIP: string; var VPeerPort: Integer;
      const AMSec: Integer = IdTimeoutDefault): string; overload;
    procedure Send(AHost: string; const APort: Integer; const AData: string);
    procedure SendBuffer(AHost: string; const APort: Integer; var ABuffer; const AByteCount: Integer);
    property Binding: TIdSocketHandle read GetBinding;
    property ReceiveTimeout: Integer read FReceiveTimeout write FReceiveTimeout;
    property Active: Boolean read GetActive write SetActive;
    property BufferSize: Integer read FBufferSize write FBufferSize;
    property BroadcastEnabled: Boolean read FBroadcastEnabled write SetBroadcastEnabled;
  end;

  EIdUDPException = class(EIdException);
  EIdUDPReceiveErrorZeroBytes = class(EIdUDPException);

implementation

constructor TIdUDPBase.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBufferSize := ID_UDP_BUFFERSIZE;
  FReceiveTimeout := IdTimeoutInfinite;
end;

destructor TIdUDPBase.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

procedure TIdUDPBase.Loaded;
begin
  inherited Loaded;
  if FDsgnActive then
  begin
    FDsgnActive := False;
    Active := True;
  end;
end;

procedure TIdUDPBase.BroadcastEnabledChanged;
begin
  if FBinding <> nil then SetBroadcastFlag(FBroadcastEnabled, FBinding);
end;

procedure TIdUDPBase.CloseBinding;
begin
  if FBinding = nil then Exit;
  if FBinding.Datagram <> nil then FBinding.Datagram.Close;
  FBinding := nil;
  FBindingList.Free;
  FBindingList := nil;
end;

function TIdUDPBase.GetActive: Boolean;
begin
  Result := (FBinding <> nil) and (FBinding.Datagram <> nil) and FBinding.Datagram.Active;
end;

procedure TIdUDPBase.SetActive(const Value: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FDsgnActive := Value;
    Exit;
  end;
  if Value = GetActive then Exit;
  if Value then GetBinding else CloseBinding;
end;

procedure TIdUDPBase.SetBroadcastFlag(const Enabled: Boolean; ABinding: TIdSocketHandle);
begin
  if ABinding = nil then ABinding := Binding;
  if ABinding.Datagram <> nil then ABinding.Datagram.SetBroadcast(Enabled);
end;

procedure TIdUDPBase.SetBroadcastEnabled(const Value: Boolean);
begin
  if Value = FBroadcastEnabled then Exit;
  FBroadcastEnabled := Value;
  BroadcastEnabledChanged;
end;

function TIdUDPBase.GetBinding: TIdSocketHandle;
var
  Code: Integer;
begin
  if FBinding = nil then
  begin
    FBindingList := TIdSocketHandles.Create(Self);
    FBinding := FBindingList.Add;
    FBinding.Datagram := TNetDatagram.Create;
    Code := FBinding.Datagram.Open('', 0, FBroadcastEnabled);
    if Code <> 0 then
    begin
      CloseBinding;
      GStack.RaiseSocketError(Code);
    end;
    FBinding.Port := FBinding.Datagram.LocalPort;
  end;
  Result := FBinding;
end;

function TIdUDPBase.WaitOf(AMSec: Integer): Integer;
begin
  if AMSec = IdTimeoutDefault then AMSec := FReceiveTimeout;
  if AMSec < 0 then Result := NetForever else Result := AMSec;
end;

function TIdUDPBase.ReceiveBytes(var Data: TBytes; var VPeerIP: string; var VPeerPort: Integer;
  AMSec: Integer): Integer;
var
  D: TNetDatagram;
begin
  D := Binding.Datagram;
  Result := D.ReceiveFrom(WaitOf(AMSec), FBufferSize, Data, VPeerIP, VPeerPort);
  if (Result < 0) and (D.Error <> WSAETIMEDOUT) then GStack.RaiseSocketError(D.Error);
  if Result >= 0 then
  begin
    Binding.PeerIP := VPeerIP;
    Binding.PeerPort := VPeerPort;
  end;
end;

function TIdUDPBase.ReceiveBuffer(var ABuffer; const ABufferSize: Integer; const AMSec: Integer): Integer;
var
  Data: TBytes;
  IP: string;
  Port: Integer;
begin
  Result := ReceiveBytes(Data, IP, Port, AMSec);
  if Result <= 0 then
  begin
    Result := 0;
    Exit;
  end;
  if Result > ABufferSize then Result := ABufferSize;
  _UFromBytes(TPtr(@ABuffer), Data, 0, Result);
end;

function TIdUDPBase.ReceiveString(const AMSec: Integer): string;
var
  IP: string;
  Port: Integer;
begin
  Result := ReceiveString(IP, Port, AMSec);
end;

function TIdUDPBase.ReceiveString(var VPeerIP: string; var VPeerPort: Integer; const AMSec: Integer): string;
var
  Data: TBytes;
  N: Integer;
begin
  N := ReceiveBytes(Data, VPeerIP, VPeerPort, AMSec);
  if N <= 0 then Result := '' else Result := Utf8ToStr(Data, 0, N);
end;

procedure TIdUDPBase.Send(AHost: string; const APort: Integer; const AData: string);
var
  B: TBytes;
begin
  B := StrToUtf8(AData);
  if Binding.Datagram.SendTo(AHost, APort, B, 0, Length(B)) < 0 then GStack.RaiseSocketError(Binding.Datagram.Error);
end;

procedure TIdUDPBase.SendBuffer(AHost: string; const APort: Integer; var ABuffer; const AByteCount: Integer);
begin
  if Binding.Datagram.SendTo(AHost, APort, _UToBytes(TPtr(@ABuffer), AByteCount), 0, AByteCount) < 0 then
    GStack.RaiseSocketError(Binding.Datagram.Error);
end;

procedure TIdUDPBase.Broadcast(const AData: string; const APort: Integer);
begin
  SetBroadcastFlag(True);
  Send('255.255.255.255', APort, AData);
  BroadcastEnabledChanged;
end;

end.
