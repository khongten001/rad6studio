{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdAntiFreezeBase;

{ D6 Studio - Indy 9's anti-freeze for Android programs: kept for the forms that hold one; the screen goes on anyway
  while a call waits on the network (AndroidNet) }

interface

uses
  Classes, IdBaseComponent;

type
  TIdAntiFreezeBase = class(TIdBaseComponent)
  private
    FActive, FApplicationHasPriority, FOnlyWhenIdle: Boolean;
    FIdleTimeOut: Integer;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Process; virtual;
    property Active: Boolean read FActive write FActive;
    property ApplicationHasPriority: Boolean read FApplicationHasPriority write FApplicationHasPriority;
    property IdleTimeOut: Integer read FIdleTimeOut write FIdleTimeOut;
    property OnlyWhenIdle: Boolean read FOnlyWhenIdle write FOnlyWhenIdle;
  end;

implementation

constructor TIdAntiFreezeBase.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FActive := True;
  FApplicationHasPriority := True;
  FIdleTimeOut := 250;
  FOnlyWhenIdle := True;
end;

procedure TIdAntiFreezeBase.Process;
begin
end;

end.
