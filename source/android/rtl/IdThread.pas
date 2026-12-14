{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdThread;

{ D6 Studio - Indy 9's threads for Android programs: TIdThread runs BeforeRun, Run until Stop, AfterRun and Cleanup;
  Synchronize is public. A stopped thread ends - no thread is kept to be started again. }

interface

uses
  SysUtils, Classes, IdException;

type
  EIdThreadException = class(EIdException);
  TIdThreadStopMode = (smTerminate, smSuspend);
  TIdThread = class;
  TIdExceptionThreadEvent = procedure(AThread: TIdThread; AException: Exception) of object;
  TIdNotifyThreadEvent = procedure(AThread: TIdThread) of object;

  TIdBaseThread = class(TThread)
  public
    procedure Synchronize(Method: TThreadMethod); overload;
    property ReturnValue;
    property Terminated;
  end;

  TIdThread = class(TIdBaseThread)
  protected
    FData: TObject;
    FStopMode: TIdThreadStopMode;
    FStopped: Boolean;
    FTerminatingException: string;
    FOnException: TIdExceptionThreadEvent;
    FOnStopped: TIdNotifyThreadEvent;
    procedure AfterRun; virtual;
    procedure AfterExecute; virtual;
    procedure BeforeExecute; virtual;
    procedure BeforeRun; virtual;
    procedure Cleanup; virtual;
    procedure DoException(AException: Exception); virtual;
    procedure DoStopped; virtual;
    procedure Execute; override;
    function GetStopped: Boolean;
    procedure Run; virtual; abstract;
  public
    constructor Create(ACreateSuspended: Boolean = True); virtual;
    procedure Start; virtual;
    procedure Stop; virtual;
    procedure Terminate; virtual;
    procedure TerminateAndWaitFor; virtual;
    property Data: TObject read FData write FData;
    property StopMode: TIdThreadStopMode read FStopMode write FStopMode;
    property Stopped: Boolean read GetStopped;
    property TerminatingException: string read FTerminatingException;
    property OnException: TIdExceptionThreadEvent read FOnException write FOnException;
    property OnStopped: TIdNotifyThreadEvent read FOnStopped write FOnStopped;
  end;

  TIdThreadClass = class of TIdThread;

implementation

procedure TIdBaseThread.Synchronize(Method: TThreadMethod);
begin
  inherited Synchronize(Method);
end;

constructor TIdThread.Create(ACreateSuspended: Boolean);
begin
  inherited Create(ACreateSuspended);
  FStopMode := smTerminate;
  FStopped := ACreateSuspended;
end;

procedure TIdThread.AfterRun;
begin
end;

procedure TIdThread.AfterExecute;
begin
end;

procedure TIdThread.BeforeExecute;
begin
end;

procedure TIdThread.BeforeRun;
begin
end;

procedure TIdThread.Cleanup;
begin
end;

procedure TIdThread.DoException(AException: Exception);
begin
  if Assigned(FOnException) then FOnException(Self, AException);
end;

procedure TIdThread.DoStopped;
begin
  if Assigned(FOnStopped) then FOnStopped(Self);
end;

procedure TIdThread.Execute;
begin
  try
    try
      BeforeExecute;
      while not Terminated and not Stopped do
      try
        BeforeRun;
        try
          while not Stopped do Run;
        finally
          AfterRun;
        end;
      finally
        Cleanup;
      end;
      DoStopped;
    finally
      AfterExecute;
    end;
  except
    on E: Exception do
    begin
      FTerminatingException := E.Message;
      DoException(E);
      Terminate;
    end;
  end;
end;

function TIdThread.GetStopped: Boolean;
begin
  Result := FStopped or Terminated;
end;

procedure TIdThread.Start;
begin
  FStopped := False;
  if Suspended then Resume;
end;

procedure TIdThread.Stop;
begin
  FStopped := True;
  inherited Terminate;
end;

procedure TIdThread.Terminate;
begin
  FStopped := True;
  inherited Terminate;
end;

procedure TIdThread.TerminateAndWaitFor;
begin
  FreeOnTerminate := False;
  Terminate;
  WaitFor;
end;

end.
