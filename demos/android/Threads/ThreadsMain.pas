{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit ThreadsMain;

{ Two worker threads count the prime numbers below 1 000 000, half each, while the form stays free - a timer counts the
  main thread's ticks meanwhile. A worker shows its progress through Synchronize, adds what it found to one total
  under a critical section, and waits at an event while Pause holds it; Stop terminates both; OnTerminate tells the
  form on the main thread when each ends. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  SyncObjs;

type
  TPrimeWorker = class(TThread)
  private
    FIndex: Integer;
    FFrom, FTo: Integer;
    FDone: Integer;
    FThreadId: Cardinal;
    procedure ShowProgress;
  protected
    procedure Execute; override;
  public
    constructor Create(Index, AFrom, ATo: Integer);
  end;

  TThreadsForm = class(TForm)
    LabelTitle: TLabel;
    LabelInfo: TLabel;
    GroupBoxWorkers: TGroupBox;
    LabelWorker1: TLabel;
    ProgressWorker1: TProgressBar;
    LabelWorker2: TLabel;
    ProgressWorker2: TProgressBar;
    LabelTotal: TLabel;
    ButtonStart: TButton;
    ButtonPause: TButton;
    ButtonStop: TButton;
    LabelMain: TLabel;
    ListLog: TListBox;
    Timer1: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure ButtonStartClick(Sender: TObject);
    procedure ButtonPauseClick(Sender: TObject);
    procedure ButtonStopClick(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    FWorkers: array[1..2] of TPrimeWorker;
    FRunning: Integer;
    FStarted: Cardinal;
    FTicks: Integer;
    FPaused: Boolean;
    procedure WorkerEnded(Sender: TObject);
    procedure Log(const Text: string);
  public
    procedure ShowWorker(Index, Done, Count: Integer; ThreadId: Cardinal);
  end;

var
  ThreadsForm: TThreadsForm;

implementation

{$R *.dfm}

const
  Limit = 1000000;

var
  { the workers' total, under Lock; Gate set while they may run }
  Total: Integer;
  Lock: TCriticalSection;
  Gate: TEvent;

function IsPrime(N: Integer): Boolean;
var
  D: Integer;
begin
  Result := N >= 2;
  D := 2;
  while Result and (D * D <= N) do
  begin
    if N mod D = 0 then Result := False;
    Inc(D);
  end;
end;

constructor TPrimeWorker.Create(Index, AFrom, ATo: Integer);
begin
  inherited Create(True);
  FIndex := Index;
  FFrom := AFrom;
  FTo := ATo;
  FreeOnTerminate := True;
end;

{ in batches of 1000 numbers: through the gate, the primes counted, added to the total, the progress shown }
procedure TPrimeWorker.Execute;
var
  N, Found: Integer;
begin
  FThreadId := GetCurrentThreadId;
  N := FFrom;
  while (N <= FTo) and not Terminated do
  begin
    Gate.WaitFor(INFINITE);
    Found := 0;
    while (N <= FTo) and (N - FFrom < FDone + 1000) do
    begin
      if IsPrime(N) then Inc(Found);
      Inc(N);
    end;
    Lock.Enter;
    try
      Inc(Total, Found);
    finally
      Lock.Leave;
    end;
    FDone := N - FFrom;
    Synchronize(ShowProgress);
  end;
end;

procedure TPrimeWorker.ShowProgress;
begin
  ThreadsForm.ShowWorker(FIndex, FDone, FTo - FFrom + 1, FThreadId);
end;

procedure TThreadsForm.FormCreate(Sender: TObject);
begin
  Lock := TCriticalSection.Create;
  Gate := TEvent.Create(nil, True, True, '');
  Log(Format('The main thread is thread %d', [MainThreadID]));
end;

procedure TThreadsForm.FormDestroy(Sender: TObject);
begin
  Gate.Free;
  Lock.Free;
end;

procedure TThreadsForm.Log(const Text: string);
begin
  ListLog.Items.Insert(0, Text);
end;

{ on the main thread (Synchronize): a worker's bar and label, and the total so far }
procedure TThreadsForm.ShowWorker(Index, Done, Count: Integer; ThreadId: Cardinal);
var
  Sum: Integer;
begin
  if Index = 1 then
  begin
    ProgressWorker1.Position := Done * 100 div Count;
    LabelWorker1.Caption := Format('Worker 1 on thread %d: %d of %d', [ThreadId, Done, Count]);
  end
  else
  begin
    ProgressWorker2.Position := Done * 100 div Count;
    LabelWorker2.Caption := Format('Worker 2 on thread %d: %d of %d', [ThreadId, Done, Count]);
  end;
  Lock.Enter;
  try
    Sum := Total;
  finally
    Lock.Leave;
  end;
  LabelTotal.Caption := Format('Primes found so far: %d', [Sum]);
end;

procedure TThreadsForm.ButtonStartClick(Sender: TObject);
begin
  Total := 0;
  FRunning := 2;
  FPaused := False;
  Gate.SetEvent;
  FStarted := GetTickCount;
  FWorkers[1] := TPrimeWorker.Create(1, 2, Limit div 2);
  FWorkers[2] := TPrimeWorker.Create(2, Limit div 2 + 1, Limit);
  FWorkers[1].OnTerminate := WorkerEnded;
  FWorkers[2].OnTerminate := WorkerEnded;
  ButtonStart.Enabled := False;
  ButtonPause.Enabled := True;
  ButtonPause.Caption := 'Pause';
  ButtonStop.Enabled := True;
  Log('Two workers started');
  FWorkers[1].Resume;
  FWorkers[2].Resume;
end;

{ the gate closed: the workers wait at it after their batch; opened again: they go on }
procedure TThreadsForm.ButtonPauseClick(Sender: TObject);
begin
  FPaused := not FPaused;
  if FPaused then
  begin
    Gate.ResetEvent;
    ButtonPause.Caption := 'Go on';
    Log('Paused');
  end
  else
  begin
    Gate.SetEvent;
    ButtonPause.Caption := 'Pause';
    Log('Going on');
  end;
end;

procedure TThreadsForm.ButtonStopClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 1 to 2 do
    if FWorkers[I] <> nil then FWorkers[I].Terminate;
  Gate.SetEvent;
  Log('Stop asked');
end;

{ OnTerminate, on the main thread: the worker ends (FreeOnTerminate frees it after this) }
procedure TThreadsForm.WorkerEnded(Sender: TObject);
var
  I: Integer;
begin
  for I := 1 to 2 do
    if FWorkers[I] = Sender then
    begin
      FWorkers[I] := nil;
      Log(Format('Worker %d ended', [I]));
    end;
  Dec(FRunning);
  if FRunning > 0 then Exit;
  ButtonStart.Enabled := True;
  ButtonPause.Enabled := False;
  ButtonStop.Enabled := False;
  Log(Format('%d primes in %d ms', [Total, GetTickCount - FStarted]));
end;

procedure TThreadsForm.Timer1Timer(Sender: TObject);
begin
  Inc(FTicks);
  LabelMain.Caption := Format('The main thread stays free: %d ticks', [FTicks]);
end;

end.
