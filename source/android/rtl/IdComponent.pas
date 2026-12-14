{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdComponent;

{ D6 Studio - Indy 9's component with its work and status events, for Android programs }

interface

uses
  Classes, IdBaseComponent;

type
  TIdStatus = (hsResolving, hsConnecting, hsConnected, hsDisconnecting, hsDisconnected, hsStatusText,
    ftpTransfer, ftpReady, ftpAborted);
  TWorkMode = (wmRead, wmWrite);

  TIdStatusEvent = procedure(ASender: TObject; const AStatus: TIdStatus; const AStatusText: string) of object;
  TWorkEvent = procedure(Sender: TObject; AWorkMode: TWorkMode; const AWorkCount: Integer) of object;
  TWorkBeginEvent = procedure(Sender: TObject; AWorkMode: TWorkMode; const AWorkCountMax: Integer) of object;
  TWorkEndEvent = procedure(Sender: TObject; AWorkMode: TWorkMode) of object;

  TIdComponent = class(TIdBaseComponent)
  private
    FOnStatus: TIdStatusEvent;
    FOnWork: TWorkEvent;
    FOnWorkBegin: TWorkBeginEvent;
    FOnWorkEnd: TWorkEndEvent;
    FWorkCount: Integer;
  protected
    procedure DoStatus(AStatus: TIdStatus);
    procedure BeginWork(AWorkMode: TWorkMode; const ASize: Integer = 0);
    procedure DoWork(AWorkMode: TWorkMode; const ACount: Integer);
    procedure EndWork(AWorkMode: TWorkMode);
  public
    property OnStatus: TIdStatusEvent read FOnStatus write FOnStatus;
    property OnWork: TWorkEvent read FOnWork write FOnWork;
    property OnWorkBegin: TWorkBeginEvent read FOnWorkBegin write FOnWorkBegin;
    property OnWorkEnd: TWorkEndEvent read FOnWorkEnd write FOnWorkEnd;
  end;

implementation

const
  StatusTexts: array[TIdStatus] of string = ('Resolving hostname.', 'Connecting.', 'Connected.', 'Disconnecting.',
    'Not connected.', '', 'Transferring.', 'Ready.', 'Aborted.');

procedure TIdComponent.DoStatus(AStatus: TIdStatus);
begin
  if Assigned(FOnStatus) then FOnStatus(Self, AStatus, StatusTexts[AStatus]);
end;

procedure TIdComponent.BeginWork(AWorkMode: TWorkMode; const ASize: Integer);
begin
  FWorkCount := 0;
  if Assigned(FOnWorkBegin) then FOnWorkBegin(Self, AWorkMode, ASize);
end;

procedure TIdComponent.DoWork(AWorkMode: TWorkMode; const ACount: Integer);
begin
  Inc(FWorkCount, ACount);
  if Assigned(FOnWork) then FOnWork(Self, AWorkMode, FWorkCount);
end;

procedure TIdComponent.EndWork(AWorkMode: TWorkMode);
begin
  if Assigned(FOnWorkEnd) then FOnWorkEnd(Self, AWorkMode);
end;

end.
