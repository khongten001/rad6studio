{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdSocketHandle;

{ D6 Studio - Indy 9's bindings for Android programs: an address and port a server listens on (Bindings), a
  connection's ends, a UDP socket's datagram's sender, to whom SendTo answers }

interface

uses
  Classes, IdException, IdStack, AndroidNet;

type
  TIdSocketHandle = class(TCollectionItem)
  private
    FIP, FPeerIP: string;
    FPort, FPeerPort: Integer;
    FDatagram: TNetDatagram;
  public
    { ABufferSize bytes of ABuffer to AIP's APort from this UDP binding }
    procedure SendTo(const AIP: string; const APort: Integer; var ABuffer; const ABufferSize: Integer);
    { its UDP socket (nil: none) }
    property Datagram: TNetDatagram read FDatagram write FDatagram;
    property IP: string read FIP write FIP;
    property Port: Integer read FPort write FPort;
    property PeerIP: string read FPeerIP write FPeerIP;
    property PeerPort: Integer read FPeerPort write FPeerPort;
  end;

  TIdSocketHandles = class(TCollection)
  private
    FDefaultPort: Integer;
    function GetItem(Index: Integer): TIdSocketHandle;
  public
    constructor Create(AOwner: TComponent);
    { a binding on every address, at DefaultPort }
    function Add: TIdSocketHandle;
    property Items[Index: Integer]: TIdSocketHandle read GetItem; default;
    property DefaultPort: Integer read FDefaultPort write FDefaultPort;
  end;

implementation

procedure TIdSocketHandle.SendTo(const AIP: string; const APort: Integer; var ABuffer; const ABufferSize: Integer);
begin
  if FDatagram = nil then FDatagram := TNetDatagram.Create;
  if FDatagram.SendTo(AIP, APort, _UToBytes(TPtr(@ABuffer), ABufferSize), 0, ABufferSize) < 0 then
    GStack.RaiseSocketError(FDatagram.Error);
end;

constructor TIdSocketHandles.Create(AOwner: TComponent);
begin
  inherited Create(TIdSocketHandle);
end;

function TIdSocketHandles.Add: TIdSocketHandle;
begin
  Result := TIdSocketHandle(inherited Add);
  Result.Port := FDefaultPort;
end;

function TIdSocketHandles.GetItem(Index: Integer): TIdSocketHandle;
begin
  Result := TIdSocketHandle(inherited Items[Index]);
end;

end.
