{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SyncObjs;

{ D6 Studio's SyncObjs for Android programs: Delphi 7's TCriticalSection on a Java lock its thread may enter again, and
  TEvent and TSimpleEvent on a lock's condition - reset by hand or by the wait that ends, a wait's time in milliseconds
  (INFINITE: no limit). A named event is the program's own (Android shares none between programs); THandleObject's
  Handle is 0. }

interface

uses
  Windows, SysUtils, Classes;

type
  PSecurityAttributes = Pointer;

  TSynchroObject = class(TObject)
  public
    procedure Acquire; virtual;
    procedure Release; virtual;
  end;

  THandleObject = class(TSynchroObject)
  private
    FHandle: LongWord;
    FLastError: Integer;
  public
    property LastError: Integer read FLastError;
    property Handle: LongWord read FHandle;
  end;

  TWaitResult = (wrSignaled, wrTimeout, wrAbandoned, wrError);

  TEvent = class(THandleObject)
  private
    FLock: JReentrantLock;
    FChanged: JCondition;
    FManualReset, FSignaled: Boolean;
  public
    constructor Create(EventAttributes: PSecurityAttributes; ManualReset, InitialState: Boolean; const Name: string);
    { until the event is set or Timeout milliseconds pass; an event that resets itself is reset by the wait it ends }
    function WaitFor(Timeout: LongWord): TWaitResult;
    procedure SetEvent;
    procedure ResetEvent;
  end;

  { an event reset by hand, not set at first }
  TSimpleEvent = class(TEvent)
  public
    constructor Create;
  end;

  TCriticalSection = class(TSynchroObject)
  protected
    FSection: JReentrantLock;
  public
    constructor Create;
    procedure Acquire; override;
    procedure Release; override;
    procedure Enter;
    procedure Leave;
  end;

implementation

procedure TSynchroObject.Acquire;
begin
end;

procedure TSynchroObject.Release;
begin
end;

constructor TEvent.Create(EventAttributes: PSecurityAttributes; ManualReset, InitialState: Boolean;
  const Name: string);
begin
  inherited Create;
  FLock := JReentrantLock.Create;
  FChanged := FLock.newCondition;
  FManualReset := ManualReset;
  FSignaled := InitialState;
end;

function TEvent.WaitFor(Timeout: LongWord): TWaitResult;
var
  Left: Int64;
begin
  FLock.lock;
  try
    if Timeout = INFINITE then
      while not FSignaled do FChanged.await
    else
    begin
      Left := (Int64(Timeout) and $FFFFFFFF) * 1000000;
      while not FSignaled and (Left > 0) do Left := FChanged.awaitNanos(Left);
    end;
    if FSignaled then
    begin
      Result := wrSignaled;
      if not FManualReset then FSignaled := False;
    end
    else
      Result := wrTimeout;
  finally
    FLock.unlock;
  end;
end;

{ every waiting thread goes on (reset by hand), or one (an event that resets itself) }
procedure TEvent.SetEvent;
begin
  FLock.lock;
  try
    FSignaled := True;
    if FManualReset then FChanged.signalAll else FChanged.signal;
  finally
    FLock.unlock;
  end;
end;

procedure TEvent.ResetEvent;
begin
  FLock.lock;
  try
    FSignaled := False;
  finally
    FLock.unlock;
  end;
end;

constructor TSimpleEvent.Create;
begin
  inherited Create(nil, True, False, '');
end;

constructor TCriticalSection.Create;
begin
  inherited Create;
  FSection := JReentrantLock.Create;
end;

procedure TCriticalSection.Acquire;
begin
  FSection.lock;
end;

procedure TCriticalSection.Release;
begin
  FSection.unlock;
end;

procedure TCriticalSection.Enter;
begin
  Acquire;
end;

procedure TCriticalSection.Leave;
begin
  Release;
end;

end.
