{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdIOHandlerSocket;

{ D6 Studio - Indy 9's socket I/O handler for Android programs: what a connection's Socket gives, its Binding - the
  two ends' addresses and ports }

interface

uses
  Classes, IdComponent, IdSocketHandle;

type
  TIdIOHandlerSocket = class(TIdComponent)
  private
    FBinding: TIdSocketHandles;
    function GetBinding: TIdSocketHandle;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Binding: TIdSocketHandle read GetBinding;
  end;

implementation

constructor TIdIOHandlerSocket.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBinding := TIdSocketHandles.Create(Self);
  FBinding.Add;
end;

destructor TIdIOHandlerSocket.Destroy;
begin
  FBinding.Free;
  inherited Destroy;
end;

function TIdIOHandlerSocket.GetBinding: TIdSocketHandle;
begin
  Result := FBinding[0];
end;

end.
