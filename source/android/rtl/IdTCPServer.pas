{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdTCPServer;

{ D6 Studio - Indy 9's TCP server for Android programs: a listening thread for each binding, a TIdPeerThread for each
  connection, OnConnect, OnExecute (again and again while the connection lasts) and OnDisconnect on that thread, as
  Indy runs them. Not there: command handlers, the thread manager, greetings and RFC replies. }

interface

uses
  SysUtils, Classes, IdComponent, IdException, IdGlobal, IdStack, IdSocketHandle, IdThread, IdTCPConnection,
  AndroidNet;

const
  IdListenQueueDefault = 15;

type
  TIdTCPServer = class;
  TIdPeerThread = class;

  TIdListenerThread = class(TIdThread)
  protected
    FBinding: TIdSocketHandle;
    FServer: TIdTCPServer;
    FListener: TNetListener;
    procedure Run; override;
  public
    constructor CreateListener(AServer: TIdTCPServer; ABinding: TIdSocketHandle; AListener: TNetListener);
    property Binding: TIdSocketHandle read FBinding write FBinding;
    property Server: TIdTCPServer read FServer;
  end;

  TIdTCPServerConnection = class(TIdTCPConnection)
  protected
    FServer: TIdTCPServer;
  public
    constructor CreateAccepted(AServer: TIdTCPServer; ANet: TNetSocket);
    property Server: TIdTCPServer read FServer;
  end;

  TIdPeerThread = class(TIdThread)
  protected
    FConnection: TIdTCPServerConnection;
    procedure AfterRun; override;
    procedure BeforeRun; override;
    procedure Cleanup; override;
    procedure Run; override;
  public
    property Connection: TIdTCPServerConnection read FConnection;
  end;

  TIdListenExceptionEvent = procedure(AThread: TIdListenerThread; AException: Exception) of object;
  TIdServerThreadExceptionEvent = procedure(AThread: TIdPeerThread; AException: Exception) of object;
  TIdServerThreadEvent = procedure(AThread: TIdPeerThread) of object;

  EIdTCPServerError = class(EIdException);
  EIdNoExecuteSpecified = class(EIdTCPServerError);
  EIdTerminateThreadTimeout = class(EIdTCPServerError);

  TIdTCPServer = class(TIdComponent)
  protected
    FActive: Boolean;
    FBindings: TIdSocketHandles;
    FListenerThreads: TList;
    FListenQueue: Integer;
    FMaxConnections: Integer;
    FTerminateWaitTime: Integer;
    FThreadClass: TIdThreadClass;
    FThreads: TThreadList;
    FOnConnect: TIdServerThreadEvent;
    FOnDisconnect: TIdServerThreadEvent;
    FOnException: TIdServerThreadExceptionEvent;
    FOnExecute: TIdServerThreadEvent;
    FOnListenException: TIdListenExceptionEvent;
    procedure DoConnect(AThread: TIdPeerThread); virtual;
    procedure DoDisconnect(AThread: TIdPeerThread); virtual;
    procedure DoException(AThread: TIdPeerThread; AException: Exception);
    function DoExecute(AThread: TIdPeerThread): Boolean; virtual;
    procedure DoListenException(AThread: TIdListenerThread; AException: Exception);
    function GetDefaultPort: Integer;
    procedure SetActive(AValue: Boolean); virtual;
    procedure SetDefaultPort(const AValue: Integer); virtual;
    procedure TerminateAllThreads;
    procedure TerminateListenerThreads;
    { a connection a listening thread accepted: its peer thread started, unless MaxConnections are served }
    procedure Accepted(ANet: TNetSocket);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Loaded; override;
    property ThreadClass: TIdThreadClass read FThreadClass write FThreadClass;
    property Threads: TThreadList read FThreads;
    property Active: Boolean read FActive write SetActive;
    property Bindings: TIdSocketHandles read FBindings;
    property DefaultPort: Integer read GetDefaultPort write SetDefaultPort;
    property ListenQueue: Integer read FListenQueue write FListenQueue;
    property MaxConnections: Integer read FMaxConnections write FMaxConnections;
    property OnConnect: TIdServerThreadEvent read FOnConnect write FOnConnect;
    property OnExecute: TIdServerThreadEvent read FOnExecute write FOnExecute;
    property OnDisconnect: TIdServerThreadEvent read FOnDisconnect write FOnDisconnect;
    property OnException: TIdServerThreadExceptionEvent read FOnException write FOnException;
    property OnListenException: TIdListenExceptionEvent read FOnListenException write FOnListenException;
    property TerminateWaitTime: Integer read FTerminateWaitTime write FTerminateWaitTime;
  end;

implementation

const
  RSNoExecuteSpecified = 'No execute handler found.';
  RSCannotBind = 'Could not bind socket. Address and port are already in use.';
  RSTerminateThreadTimeout = 'Terminate Thread Timeout';

{ ---- TIdListenerThread ---- }

constructor TIdListenerThread.CreateListener(AServer: TIdTCPServer; ABinding: TIdSocketHandle;
  AListener: TNetListener);
begin
  Create(True);
  FServer := AServer;
  FBinding := ABinding;
  FListener := AListener;
  FreeOnTerminate := True;
end;

procedure TIdListenerThread.Run;
var
  Net: TNetSocket;
begin
  try
    Net := FListener.Accept;
    if (Net = nil) or Terminated then
    begin
      if Net <> nil then Net.Close;
      Stop;
      Exit;
    end;
    FServer.Accepted(Net);
  except
    on E: Exception do FServer.DoListenException(Self, E);
  end;
end;

{ ---- TIdTCPServerConnection ---- }

constructor TIdTCPServerConnection.CreateAccepted(AServer: TIdTCPServer; ANet: TNetSocket);
begin
  Create(nil);
  FServer := AServer;
  AttachSocket(ANet);
end;

{ ---- TIdPeerThread ---- }

procedure TIdPeerThread.BeforeRun;
begin
  Connection.Server.DoConnect(Self);
  if not Connection.Connected then Stop;
end;

procedure TIdPeerThread.AfterRun;
begin
  Connection.Server.DoDisconnect(Self);
end;

procedure TIdPeerThread.Cleanup;
begin
  Connection.Server.Threads.Remove(Self);
  Connection.DisconnectSocket;
end;

procedure TIdPeerThread.Run;
begin
  try
    try
      if not Connection.Server.DoExecute(Self) then raise EIdNoExecuteSpecified.Create(RSNoExecuteSpecified);
    except
      on E: EIdSocketError do
      begin
        Connection.Server.DoException(Self, E);
        if (E.LastError = WSAECONNABORTED) or (E.LastError = WSAECONNRESET) then Connection.Disconnect;
      end;
      on E: EIdClosedSocket do Connection.Server.DoException(Self, E);
      on E: EIdConnClosedGracefully do Connection.Server.DoException(Self, E);
    end;
    if not Connection.Connected then Stop;
  except
    on E: Exception do
    begin
      Connection.Server.DoException(Self, E);
      raise;
    end;
  end;
end;

{ ---- TIdTCPServer ---- }

constructor TIdTCPServer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBindings := TIdSocketHandles.Create(Self);
  FListenerThreads := TList.Create;
  FThreads := TThreadList.Create;
  FThreadClass := TIdPeerThread;
  FListenQueue := IdListenQueueDefault;
  FTerminateWaitTime := 5000;
end;

destructor TIdTCPServer.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

procedure TIdTCPServer.Loaded;
begin
  inherited Loaded;
  if FActive then
  begin
    FActive := False;
    Active := True;
  end;
end;

function TIdTCPServer.GetDefaultPort: Integer;
begin
  Result := FBindings.DefaultPort;
end;

procedure TIdTCPServer.SetDefaultPort(const AValue: Integer);
begin
  FBindings.DefaultPort := AValue;
end;

procedure TIdTCPServer.DoConnect(AThread: TIdPeerThread);
begin
  if Assigned(FOnConnect) then FOnConnect(AThread);
end;

procedure TIdTCPServer.DoDisconnect(AThread: TIdPeerThread);
begin
  if Assigned(FOnDisconnect) then FOnDisconnect(AThread);
end;

procedure TIdTCPServer.DoException(AThread: TIdPeerThread; AException: Exception);
begin
  if Assigned(FOnException) then FOnException(AThread, AException);
end;

function TIdTCPServer.DoExecute(AThread: TIdPeerThread): Boolean;
begin
  Result := Assigned(FOnExecute);
  if Result then FOnExecute(AThread);
end;

procedure TIdTCPServer.DoListenException(AThread: TIdListenerThread; AException: Exception);
begin
  if Assigned(FOnListenException) then FOnListenException(AThread, AException);
end;

procedure TIdTCPServer.Accepted(ANet: TNetSocket);
var
  T: TIdPeerThread;
  L: TList;
  Full: Boolean;
begin
  L := FThreads.LockList;
  try
    Full := (FMaxConnections > 0) and (L.Count >= FMaxConnections);
  finally
    FThreads.UnlockList;
  end;
  if Full or not FActive then
  begin
    ANet.Close;
    Exit;
  end;
  T := TIdPeerThread(JClass(FThreadClass).newInstance);
  T.Create(True);
  T.FreeOnTerminate := True;
  T.FConnection := TIdTCPServerConnection.CreateAccepted(Self, ANet);
  FThreads.Add(T);
  T.Start;
end;

procedure TIdTCPServer.SetActive(AValue: Boolean);
var
  I, Code: Integer;
  B: TIdSocketHandle;
  L: TNetListener;
  T: TIdListenerThread;
begin
  if AValue = FActive then Exit;
  if csLoading in ComponentState then
  begin
    FActive := AValue;
    Exit;
  end;
  if AValue then
  begin
    if FBindings.Count = 0 then FBindings.Add;
    for I := 0 to FBindings.Count - 1 do
    begin
      B := FBindings[I];
      L := TNetListener.Create;
      Code := L.Listen(B.IP, B.Port, FListenQueue);
      if Code <> 0 then
      begin
        TerminateListenerThreads;
        if Code = WSAEADDRINUSE then raise EIdCouldNotBindSocket.Create(RSCannotBind);
        GStack.RaiseSocketError(Code);
      end;
      if B.Port = 0 then B.Port := L.LocalPort;
      T := TIdListenerThread.CreateListener(Self, B, L);
      FListenerThreads.Add(T);
    end;
    FActive := True;
    for I := 0 to FListenerThreads.Count - 1 do TIdListenerThread(FListenerThreads[I]).Start;
  end
  else
  begin
    FActive := False;
    TerminateListenerThreads;
    TerminateAllThreads;
  end;
end;

procedure TIdTCPServer.TerminateListenerThreads;
var
  I: Integer;
  T: TIdListenerThread;
begin
  for I := 0 to FListenerThreads.Count - 1 do
  begin
    T := TIdListenerThread(FListenerThreads[I]);
    T.Stop;
    T.FListener.Close;
    if T.Suspended then T.Free;
  end;
  FListenerThreads.Clear;
end;

{ the peer threads told to end, their connections closed; waited for up to TerminateWaitTime - on the main thread
  their Synchronize calls run meanwhile }
procedure TIdTCPServer.TerminateAllThreads;
var
  L: TList;
  I, Waited: Integer;
  Left: Boolean;
begin
  L := FThreads.LockList;
  try
    for I := 0 to L.Count - 1 do
    begin
      TIdPeerThread(L[I]).Terminate;
      TIdPeerThread(L[I]).Connection.DisconnectSocket;
    end;
  finally
    FThreads.UnlockList;
  end;
  Waited := 0;
  repeat
    L := FThreads.LockList;
    try
      Left := L.Count > 0;
    finally
      FThreads.UnlockList;
    end;
    if not Left then Exit;
    if JThread.currentThread.getId = MainThreadID then CheckSynchronize(20) else JThread.sleep(20);
    Inc(Waited, 20);
  until Waited >= FTerminateWaitTime;
  raise EIdTerminateThreadTimeout.Create(RSTerminateThreadTimeout);
end;

end.
