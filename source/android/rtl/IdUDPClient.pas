{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdUDPClient;

{ D6 Studio - Indy 9's UDP client for Android programs: Send and SendBuffer to Host's Port }

interface

uses
  IdUDPBase;

type
  TIdUDPClient = class(TIdUDPBase)
  public
    procedure Send(AData: string); overload;
    procedure SendBuffer(var ABuffer; const AByteCount: Integer); overload;
    property Host: string read FHost write FHost;
    property Port: Integer read FPort write FPort;
  end;

implementation

procedure TIdUDPClient.Send(AData: string);
begin
  inherited Send(FHost, FPort, AData);
end;

procedure TIdUDPClient.SendBuffer(var ABuffer; const AByteCount: Integer);
begin
  inherited SendBuffer(FHost, FPort, ABuffer, AByteCount);
end;

end.
