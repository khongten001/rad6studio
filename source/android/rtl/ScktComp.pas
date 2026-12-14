{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit ScktComp;

{ D6 Studio - Delphi 7's socket components for Android programs, on AndroidNet: TClientSocket and TServerSocket with
  their properties and events, TWinSocketStream, TServerClientThread. A non-blocking socket's events come on the main
  thread, as Windows' messages bring them: a thread of the socket's own connects and reads, and posts each event -
  OnLookup, OnConnecting, OnConnect, OnWrite, OnRead when bytes came, OnDisconnect, OnError -; a blocking socket waits
  in the call, on the main thread with the screen going on. A thread-blocking server runs a TServerClientThread for
  each connection; its events (OnClientConnect, OnClientRead, OnClientDisconnect) are synchronized with the main
  thread. Text goes over the network in UTF-8. Windows' socket handles, messages and lookups are not there, nor the
  thread cache (ThreadCacheSize is kept, no thread is). }

interface

uses
  SysUtils, Classes, SyncObjs, AndroidNet;

type
  { a socket's number (Windows' handle in Delphi 7) }
  TSocket = Integer;

  ESocketError = class(Exception);

  TCustomWinSocket = class;
  TCustomSocket = class;
  TServerWinSocket = class;
  TServerClientWinSocket = class;
  TServerClientThread = class;

  TServerType = (stNonBlocking, stThreadBlocking);
  TClientType = (ctNonBlocking, ctBlocking);
  TAsyncStyle = (asRead, asWrite, asOOB, asAccept, asConnect, asClose);
  TAsyncStyles = set of TAsyncStyle;
  TSocketEvent = (seLookup, seConnecting, seConnect, seDisconnect, seListen, seAccept, seWrite, seRead);
  TLookupState = (lsIdle, lsLookupAddress, lsLookupService);
  TErrorEvent = (eeGeneral, eeSend, eeReceive, eeConnect, eeDisconnect, eeAccept, eeLookup);

  TSocketEventEvent = procedure(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent) of object;
  TSocketErrorEvent = procedure(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
    var ErrorCode: Integer) of object;
  TGetSocketEvent = procedure(Sender: TObject; Socket: TSocket; var ClientSocket: TServerClientWinSocket) of object;
  TGetThreadEvent = procedure(Sender: TObject; ClientSocket: TServerClientWinSocket;
    var SocketThread: TServerClientThread) of object;
  TSocketNotifyEvent = procedure(Sender: TObject; Socket: TCustomWinSocket) of object;
  TThreadNotifyEvent = procedure(Sender: TObject; Thread: TServerClientThread) of object;

  TCustomWinSocket = class
  private
    FNet: TNetSocket;
    FSocket: TSocket;
    FConnected, FBlocking, FClosing, FReadPosted, FDestroyed: Boolean;
    FLock: TCriticalSection;
    FTarget: string;               // the host or address Open connects to
    FPort: Integer;
    FData: Pointer;
    FOnSocketEvent: TSocketEventEvent;
    FOnErrorEvent: TSocketErrorEvent;
    function GetLocalHost: string;
    function GetLocalAddress: string;
    function GetLocalPort: Integer;
    function GetRemoteHost: string;
    function GetRemoteAddress: string;
    function GetRemotePort: Integer;
    { the events a socket's thread posts, run on the main thread - not those of a connection closed since }
    procedure PostEvent(Net: TNetSocket; SocketEvent: TSocketEvent);
    procedure PostError(Net: TNetSocket; ErrorEvent: TErrorEvent; Code: Integer);
    procedure PostRead(Net: TNetSocket);
    procedure Posted(Net: TNetSocket; IsError: Boolean; SocketEvent: TSocketEvent; ErrorEvent: TErrorEvent;
      Code: Integer);
    { Error's event, the socket closed, ESocketError raised unless the handler cleared the code }
    procedure Failed(ErrorEvent: TErrorEvent; Code: Integer; const Api: string; Async: Boolean);
  protected
    procedure Event(Socket: TCustomWinSocket; SocketEvent: TSocketEvent); virtual;
    procedure Error(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer); virtual;
    { a thread of the socket's own reads what comes - connecting first (Connecting) - and posts the events }
    procedure StartReading(Connecting: Boolean);
  public
    constructor Create(ASocket: TSocket);
    destructor Destroy; override;
    procedure Close;
    procedure Lock;
    procedure Unlock;
    { Name's (else Address's) Port (else Service's); Block: waits for the connection, else its thread connects }
    procedure Open(const Name, Address, Service: string; Port: Word; Block: Boolean = True);
    function ReceiveLength: Integer;
    { up to Count bytes into Buf - a blocking socket waits for them -; Count -1: ReceiveLength }
    function ReceiveBuf(var Buf; Count: Integer): Integer;
    function ReceiveText: string;
    function SendBuf(var Buf; Count: Integer): Integer;
    { the stream sent from its position to its end, then freed }
    function SendStream(AStream: TStream): Boolean;
    function SendStreamThenDrop(AStream: TStream): Boolean;
    function SendText(const S: string): Integer;
    property LocalHost: string read GetLocalHost;
    property LocalAddress: string read GetLocalAddress;
    property LocalPort: Integer read GetLocalPort;
    property RemoteHost: string read GetRemoteHost;
    property RemoteAddress: string read GetRemoteAddress;
    property RemotePort: Integer read GetRemotePort;
    property Connected: Boolean read FConnected;
    property SocketHandle: TSocket read FSocket;
    property OnSocketEvent: TSocketEventEvent read FOnSocketEvent write FOnSocketEvent;
    property OnErrorEvent: TSocketErrorEvent read FOnErrorEvent write FOnErrorEvent;
    property Data: Pointer read FData write FData;
  end;

  TClientWinSocket = class(TCustomWinSocket)
  private
    FClientType: TClientType;
  protected
    procedure SetClientType(Value: TClientType);
  public
    property ClientType: TClientType read FClientType write SetClientType;
  end;

  TServerClientWinSocket = class(TCustomWinSocket)
  private
    FServerWinSocket: TServerWinSocket;
  public
    { a connection the server accepted }
    constructor CreateAccepted(Net: TNetSocket; ServerWinSocket: TServerWinSocket);
    destructor Destroy; override;
    property ServerWinSocket: TServerWinSocket read FServerWinSocket;
  end;

  TServerWinSocket = class(TCustomWinSocket)
  private
    FServerType: TServerType;
    FThreadCacheSize: Integer;
    FConnections: TList;
    FActiveThreads: TList;
    FListLock: TCriticalSection;
    FListener: TNetListener;
    FAcceptThread: TThread;
    FOnGetSocket: TGetSocketEvent;
    FOnGetThread: TGetThreadEvent;
    FOnThreadStart: TThreadNotifyEvent;
    FOnThreadEnd: TThreadNotifyEvent;
    FOnClientConnect: TSocketNotifyEvent;
    FOnClientDisconnect: TSocketNotifyEvent;
    FOnClientRead: TSocketNotifyEvent;
    FOnClientWrite: TSocketNotifyEvent;
    FOnClientError: TSocketErrorEvent;
    procedure AddClient(AClient: TServerClientWinSocket);
    procedure RemoveClient(AClient: TServerClientWinSocket);
    procedure AddThread(AThread: TServerClientThread);
    procedure RemoveThread(AThread: TServerClientThread);
    procedure ClientEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
    procedure ClientError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer);
    function GetActiveConnections: Integer;
    function GetActiveThreads: Integer;
    function GetConnections(Index: Integer): TCustomWinSocket;
    function GetIdleThreads: Integer;
    { a connection the listening thread accepted: on the main thread (non-blocking), or on that thread with its own
      thread to serve it (thread-blocking) }
    procedure Accepted(Net: TNetSocket);
    procedure AcceptedBlocking(Net: TNetSocket);
  protected
    function DoCreateThread(ClientSocket: TServerClientWinSocket): TServerClientThread; virtual;
    procedure Listen(var Name, Address, Service: string; Port: Word; QueueSize: Integer);
    procedure SetServerType(Value: TServerType);
    procedure SetThreadCacheSize(Value: Integer);
    procedure ThreadEnd(AThread: TServerClientThread); virtual;
    procedure ThreadStart(AThread: TServerClientThread); virtual;
    function GetServerThread(ClientSocket: TServerClientWinSocket): TServerClientThread; virtual;
    procedure ClientRead(Socket: TCustomWinSocket); virtual;
    procedure ClientWrite(Socket: TCustomWinSocket); virtual;
    procedure ClientConnect(Socket: TCustomWinSocket); virtual;
    procedure ClientDisconnect(Socket: TCustomWinSocket); virtual;
    procedure ClientErrorEvent(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer); virtual;
  public
    constructor Create(ASocket: TSocket);
    destructor Destroy; override;
    { the listening ended: every connection closed, every thread told to end }
    procedure Close;
    function GetClientThread(ClientSocket: TServerClientWinSocket): TServerClientThread;
    property ActiveConnections: Integer read GetActiveConnections;
    property ActiveThreads: Integer read GetActiveThreads;
    property Connections[Index: Integer]: TCustomWinSocket read GetConnections;
    property IdleThreads: Integer read GetIdleThreads;
    property ServerType: TServerType read FServerType write SetServerType;
    property ThreadCacheSize: Integer read FThreadCacheSize write SetThreadCacheSize;
    property OnGetSocket: TGetSocketEvent read FOnGetSocket write FOnGetSocket;
    property OnGetThread: TGetThreadEvent read FOnGetThread write FOnGetThread;
    property OnThreadStart: TThreadNotifyEvent read FOnThreadStart write FOnThreadStart;
    property OnThreadEnd: TThreadNotifyEvent read FOnThreadEnd write FOnThreadEnd;
    property OnClientConnect: TSocketNotifyEvent read FOnClientConnect write FOnClientConnect;
    property OnClientDisconnect: TSocketNotifyEvent read FOnClientDisconnect write FOnClientDisconnect;
    property OnClientRead: TSocketNotifyEvent read FOnClientRead write FOnClientRead;
    property OnClientWrite: TSocketNotifyEvent read FOnClientWrite write FOnClientWrite;
    property OnClientError: TSocketErrorEvent read FOnClientError write FOnClientError;
  end;

  { a thread-blocking server's thread of a connection: ClientExecute serves it - by default OnClientRead whenever
    bytes come, until the connection ends; a program's own class reads and writes through a TWinSocketStream }
  TServerClientThread = class(TThread)
  private
    FClientSocket: TServerClientWinSocket;
    FServerSocket: TServerWinSocket;
    FException: Exception;
    FKeepInCache: Boolean;
    FData: Pointer;
    { the event or error to synchronize }
    FEvent: TSocketEvent;
    FErrorEvent: TErrorEvent;
    FErrorCode: Integer;
    procedure HandleEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
    procedure HandleError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer);
    procedure DoEvent;
    procedure DoError;
    procedure DoRead;
  protected
    procedure Execute; override;
    procedure ClientExecute; virtual;
    procedure Event(SocketEvent: TSocketEvent); virtual;
    procedure Error(ErrorEvent: TErrorEvent; var ErrorCode: Integer); virtual;
    procedure HandleException; virtual;
    procedure ReActivate(ASocket: TServerClientWinSocket);
  public
    constructor Create(CreateSuspended: Boolean; ASocket: TServerClientWinSocket);
    property ClientSocket: TServerClientWinSocket read FClientSocket;
    property ServerSocket: TServerWinSocket read FServerSocket;
    property KeepInCache: Boolean read FKeepInCache write FKeepInCache;
    property Data: Pointer read FData write FData;
  end;

  TAbstractSocket = class(TComponent)
  private
    FActive: Boolean;
    FPort: Integer;
    FAddress: string;
    FHost: string;
    FService: string;
    procedure DoEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
    procedure DoError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer);
  protected
    procedure Event(Socket: TCustomWinSocket; SocketEvent: TSocketEvent); virtual; abstract;
    procedure Error(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer); virtual; abstract;
    procedure DoActivate(Value: Boolean); virtual; abstract;
    procedure InitSocket(Socket: TCustomWinSocket);
    { ESocketError while it is active - not while its form's text is read }
    procedure CheckInactive;
    procedure SetActive(Value: Boolean);
    procedure SetAddress(Value: string);
    procedure SetHost(Value: string);
    procedure SetPort(Value: Integer);
    procedure SetService(Value: string);
    property Active: Boolean read FActive write SetActive;
    property Address: string read FAddress write SetAddress;
    property Host: string read FHost write SetHost;
    property Port: Integer read FPort write SetPort;
    property Service: string read FService write SetService;
  public
    { Active set by the form's text takes effect here, once Host and Port are set too }
    procedure Loaded; override;
    procedure Open;
    procedure Close;
  end;

  TCustomSocket = class(TAbstractSocket)
  private
    FOnLookup: TSocketNotifyEvent;
    FOnConnect: TSocketNotifyEvent;
    FOnConnecting: TSocketNotifyEvent;
    FOnDisconnect: TSocketNotifyEvent;
    FOnListen: TSocketNotifyEvent;
    FOnAccept: TSocketNotifyEvent;
    FOnRead: TSocketNotifyEvent;
    FOnWrite: TSocketNotifyEvent;
    FOnError: TSocketErrorEvent;
  protected
    procedure Event(Socket: TCustomWinSocket; SocketEvent: TSocketEvent); override;
    procedure Error(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer); override;
    property OnLookup: TSocketNotifyEvent read FOnLookup write FOnLookup;
    property OnConnecting: TSocketNotifyEvent read FOnConnecting write FOnConnecting;
    property OnConnect: TSocketNotifyEvent read FOnConnect write FOnConnect;
    property OnDisconnect: TSocketNotifyEvent read FOnDisconnect write FOnDisconnect;
    property OnListen: TSocketNotifyEvent read FOnListen write FOnListen;
    property OnAccept: TSocketNotifyEvent read FOnAccept write FOnAccept;
    property OnRead: TSocketNotifyEvent read FOnRead write FOnRead;
    property OnWrite: TSocketNotifyEvent read FOnWrite write FOnWrite;
    property OnError: TSocketErrorEvent read FOnError write FOnError;
  end;

  { a blocking socket as a stream: Read waits up to TimeOut milliseconds for bytes (0: none came, or the connection
    ended) }
  TWinSocketStream = class(TStream)
  private
    FSocket: TCustomWinSocket;
    FTimeout: Integer;
  public
    constructor Create(ASocket: TCustomWinSocket; TimeOut: Integer);
    function WaitForData(Timeout: Integer): Boolean;
    function Read(var Buffer; Count: Integer): Integer; override;
    function Write(const Buffer; Count: Integer): Integer; override;
    function Seek(Offset: Integer; Origin: Word): Integer; override;
    property TimeOut: Integer read FTimeout write FTimeout;
  end;

  TClientSocket = class(TCustomSocket)
  private
    FClientSocket: TClientWinSocket;
  protected
    procedure DoActivate(Value: Boolean); override;
    function GetClientType: TClientType;
    procedure SetClientType(Value: TClientType);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Socket: TClientWinSocket read FClientSocket;
    property Active;
    property Address;
    property ClientType: TClientType read GetClientType write SetClientType;
    property Host;
    property Port;
    property Service;
    property OnLookup;
    property OnConnecting;
    property OnConnect;
    property OnDisconnect;
    property OnRead;
    property OnWrite;
    property OnError;
  end;

  TCustomServerSocket = class(TCustomSocket)
  protected
    FServerSocket: TServerWinSocket;
    procedure DoActivate(Value: Boolean); override;
    function GetServerType: TServerType;
    function GetGetThreadEvent: TGetThreadEvent;
    function GetGetSocketEvent: TGetSocketEvent;
    function GetThreadCacheSize: Integer;
    function GetOnThreadStart: TThreadNotifyEvent;
    function GetOnThreadEnd: TThreadNotifyEvent;
    function GetOnClientEvent(Index: Integer): TSocketNotifyEvent;
    function GetOnClientError: TSocketErrorEvent;
    procedure SetServerType(Value: TServerType);
    procedure SetGetThreadEvent(Value: TGetThreadEvent);
    procedure SetGetSocketEvent(Value: TGetSocketEvent);
    procedure SetThreadCacheSize(Value: Integer);
    procedure SetOnThreadStart(Value: TThreadNotifyEvent);
    procedure SetOnThreadEnd(Value: TThreadNotifyEvent);
    procedure SetOnClientEvent(Index: Integer; Value: TSocketNotifyEvent);
    procedure SetOnClientError(Value: TSocketErrorEvent);
    property ServerType: TServerType read GetServerType write SetServerType;
    property ThreadCacheSize: Integer read GetThreadCacheSize write SetThreadCacheSize;
    property OnGetThread: TGetThreadEvent read GetGetThreadEvent write SetGetThreadEvent;
    property OnGetSocket: TGetSocketEvent read GetGetSocketEvent write SetGetSocketEvent;
    property OnThreadStart: TThreadNotifyEvent read GetOnThreadStart write SetOnThreadStart;
    property OnThreadEnd: TThreadNotifyEvent read GetOnThreadEnd write SetOnThreadEnd;
    property OnClientConnect: TSocketNotifyEvent index 2 read GetOnClientEvent write SetOnClientEvent;
    property OnClientDisconnect: TSocketNotifyEvent index 3 read GetOnClientEvent write SetOnClientEvent;
    property OnClientRead: TSocketNotifyEvent index 0 read GetOnClientEvent write SetOnClientEvent;
    property OnClientWrite: TSocketNotifyEvent index 1 read GetOnClientEvent write SetOnClientEvent;
    property OnClientError: TSocketErrorEvent read GetOnClientError write SetOnClientError;
  public
    destructor Destroy; override;
  end;

  TServerSocket = class(TCustomServerSocket)
  public
    constructor Create(AOwner: TComponent); override;
    property Socket: TServerWinSocket read FServerSocket;
    property Active;
    property Port;
    property Service;
    property ServerType;
    property ThreadCacheSize;
    property OnListen;
    property OnAccept;
    property OnGetThread;
    property OnGetSocket;
    property OnThreadStart;
    property OnThreadEnd;
    property OnClientConnect;
    property OnClientDisconnect;
    property OnClientRead;
    property OnClientWrite;
    property OnClientError;
  end;

implementation

const
  sWindowsSocketError = 'Windows socket error: %s (%d), on API ''%s''';
  sAsyncSocketError = 'Asynchronous socket error %d';
  sNoAddress = 'No address specified';
  sCannotListenOnOpen = 'Can''t listen on an open socket';
  sSocketAlreadyOpen = 'Socket already open';
  sCantChangeWhileActive = 'Can''t change value while socket is active';
  sSocketMustBeBlocking = 'Socket must be in blocking mode';

type
  { an event a socket's thread posts to the main thread }
  TSocketPost = class(TObject, JRunnable)
  public
    Socket: TCustomWinSocket;
    Net: TNetSocket;
    IsError: Boolean;
    SocketEvent: TSocketEvent;
    ErrorEvent: TErrorEvent;
    Code: Integer;
    procedure run;
  end;


  { a connection a non-blocking server accepted, to the main thread }
  TAcceptPost = class(TObject, JRunnable)
  public
    Server: TServerWinSocket;
    Net: TNetSocket;
    procedure run;
  end;

  { a non-blocking socket's thread: connects (Connecting), then reads until the connection ends }
  TSocketReader = class(TThread)
  private
    FSocket: TCustomWinSocket;
    FNet: TNetSocket;
    FConnecting: Boolean;
  protected
    procedure Execute; override;
  end;

  { a server's listening thread }
  TServerAcceptThread = class(TThread)
  private
    FServerSocket: TServerWinSocket;
    FListener: TNetListener;
  protected
    procedure Execute; override;
  end;

var
  { the last socket's number }
  LastSocket: Integer;

function NewSocketNumber: TSocket;
begin
  Inc(LastSocket);
  Result := LastSocket;
end;

procedure TSocketPost.run;
begin
  Socket.Posted(Net, IsError, SocketEvent, ErrorEvent, Code);
end;

procedure TAcceptPost.run;
begin
  Server.Accepted(Net);
end;


procedure TSocketReader.Execute;
var
  N, Code: Integer;
begin
  if FConnecting then
  begin
    FSocket.PostEvent(FNet, seConnecting);
    Code := FNet.Connect(FSocket.FTarget, FSocket.FPort, 0, '', 0);
    if Code <> 0 then
    begin
      FSocket.PostError(FNet, eeConnect, Code);
      Exit;
    end;
    FSocket.PostEvent(FNet, seConnect);
    FSocket.PostEvent(FNet, seWrite);
  end;
  repeat
    N := FNet.Fill(NetForever);
    if N > 0 then FSocket.PostRead(FNet);
  until N < 0;
  if FNet.Error = 0 then FSocket.PostEvent(FNet, seDisconnect)
  else FSocket.PostError(FNet, eeDisconnect, FNet.Error);
end;

{ ---- TCustomWinSocket ---- }

constructor TCustomWinSocket.Create(ASocket: TSocket);
begin
  inherited Create;
  if ASocket = 0 then FSocket := NewSocketNumber else FSocket := ASocket;
  FLock := TCriticalSection.Create;
  FNet := TNetSocket.Create;
end;

destructor TCustomWinSocket.Destroy;
begin
  Close;
  FDestroyed := True;
  inherited Destroy;
end;

procedure TCustomWinSocket.Lock;
begin
  FLock.Enter;
end;

procedure TCustomWinSocket.Unlock;
begin
  FLock.Leave;
end;

procedure TCustomWinSocket.Event(Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
begin
  if Assigned(FOnSocketEvent) then FOnSocketEvent(Self, Socket, SocketEvent);
end;

procedure TCustomWinSocket.Error(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer);
begin
  if Assigned(FOnErrorEvent) then FOnErrorEvent(Self, Socket, ErrorEvent, ErrorCode);
end;

procedure TCustomWinSocket.PostEvent(Net: TNetSocket; SocketEvent: TSocketEvent);
var
  P: TSocketPost;
begin
  P := TSocketPost.Create;
  P.Socket := Self;
  P.Net := Net;
  P.SocketEvent := SocketEvent;
  PostRunnable(P, 0);
end;

procedure TCustomWinSocket.PostError(Net: TNetSocket; ErrorEvent: TErrorEvent; Code: Integer);
var
  P: TSocketPost;
begin
  P := TSocketPost.Create;
  P.Socket := Self;
  P.Net := Net;
  P.IsError := True;
  P.ErrorEvent := ErrorEvent;
  P.Code := Code;
  PostRunnable(P, 0);
end;

{ one OnRead waiting at a time: the bytes that come before it runs are read by it }
procedure TCustomWinSocket.PostRead(Net: TNetSocket);
begin
  Lock;
  try
    if FReadPosted then Exit;
    FReadPosted := True;
  finally
    Unlock;
  end;
  PostEvent(Net, seRead);
end;

procedure TCustomWinSocket.Posted(Net: TNetSocket; IsError: Boolean; SocketEvent: TSocketEvent;
  ErrorEvent: TErrorEvent; Code: Integer);
begin
  if FDestroyed or FClosing or (Net <> FNet) then Exit;
  if IsError then
  begin
    Failed(ErrorEvent, Code, '', True);
    Exit;
  end;
  case SocketEvent of
    seConnect: FConnected := True;
    seRead:
      begin
        Lock;
        try
          FReadPosted := False;
        finally
          Unlock;
        end;
      end;
    seDisconnect:
      begin
        Close;
        Exit;
      end;
  end;
  Event(Self, SocketEvent);
end;

procedure TCustomWinSocket.Failed(ErrorEvent: TErrorEvent; Code: Integer; const Api: string; Async: Boolean);
begin
  Error(Self, ErrorEvent, Code);
  Close;
  if Code = 0 then Exit;
  if Async then raise ESocketError.CreateFmt(sAsyncSocketError, [Code])
  else raise ESocketError.CreateFmt(sWindowsSocketError, [NetErrorText(Code), Code, Api]);
end;

procedure TCustomWinSocket.StartReading(Connecting: Boolean);
var
  R: TSocketReader;
begin
  R := TSocketReader.Create(True);
  R.FSocket := Self;
  R.FNet := FNet;
  R.FConnecting := Connecting;
  R.FreeOnTerminate := True;
  R.Resume;
end;

procedure TCustomWinSocket.Close;
begin
  if FClosing then Exit;
  FClosing := True;
  try
    if FConnected then Event(Self, seDisconnect);
  finally
    FConnected := False;
    FNet.Close;
  end;
end;

procedure TCustomWinSocket.Open(const Name, Address, Service: string; Port: Word; Block: Boolean);
var
  Code: Integer;
begin
  if FConnected then raise ESocketError.Create(sSocketAlreadyOpen);
  if Name <> '' then FTarget := Name else FTarget := Address;
  if FTarget = '' then raise ESocketError.Create(sNoAddress);
  FPort := Port;
  if (FPort = 0) and (Service <> '') then FPort := NetServicePort(Service);
  FNet := TNetSocket.Create;
  FClosing := False;
  FReadPosted := False;
  FBlocking := Block;
  Event(Self, seLookup);
  if not Block then
  begin
    StartReading(True);
    Exit;
  end;
  Event(Self, seConnecting);
  Code := FNet.Connect(FTarget, FPort, 0, '', 0);
  if Code <> 0 then
  begin
    FClosing := True;
    raise ESocketError.CreateFmt(sWindowsSocketError, [NetErrorText(Code), Code, 'connect']);
  end;
  FConnected := True;
  Event(Self, seConnect);
end;

function TCustomWinSocket.ReceiveLength: Integer;
begin
  Result := FNet.Poll;
end;

function TCustomWinSocket.ReceiveBuf(var Buf; Count: Integer): Integer;
var
  B: TBytes;
begin
  if Count = -1 then
  begin
    Result := ReceiveLength;
    Exit;
  end;
  if FBlocking and (FNet.Poll = 0) then FNet.Fill(NetForever);
  B := FNet.Take(Count);
  Result := Length(B);
  if Result > 0 then _UFromBytes(TPtr(@Buf), B, 0, Result)
  else if FNet.Ended then FConnected := False;
end;

function TCustomWinSocket.ReceiveText: string;
begin
  if FBlocking and (FNet.Poll = 0) then FNet.Fill(NetForever);
  FNet.Poll;
  Result := FNet.TakeText;
end;

function TCustomWinSocket.SendBuf(var Buf; Count: Integer): Integer;
begin
  Result := FNet.Send(_UToBytes(TPtr(@Buf), Count), 0, Count);
  if Result < 0 then Failed(eeSend, FNet.Error, 'send', False);
end;

function TCustomWinSocket.SendText(const S: string): Integer;
begin
  Result := FNet.SendText(S);
  if Result < 0 then Failed(eeSend, FNet.Error, 'send', False);
end;

function TCustomWinSocket.SendStream(AStream: TStream): Boolean;
var
  B: TBytes;
  N: Integer;
begin
  Result := False;
  if AStream = nil then Exit;
  try
    N := AStream.Size - AStream.Position;
    if N > 0 then
    begin
      SetLength(B, N);
      AStream.ReadBuffer(B[0], N);
      if FNet.Send(B, 0, N) < 0 then Failed(eeSend, FNet.Error, 'send', False);
    end;
    Result := True;
  finally
    AStream.Free;
  end;
end;

function TCustomWinSocket.SendStreamThenDrop(AStream: TStream): Boolean;
begin
  Result := SendStream(AStream);
  Close;
end;

function TCustomWinSocket.GetLocalHost: string;
begin
  Result := FNet.LocalAddress;
  if Result = '' then Result := NetLocalAddress;
end;

function TCustomWinSocket.GetLocalAddress: string;
begin
  Result := FNet.LocalAddress;
  if Result = '' then Result := NetLocalAddress;
end;

function TCustomWinSocket.GetLocalPort: Integer;
begin
  Result := FNet.LocalPort;
end;

function TCustomWinSocket.GetRemoteHost: string;
begin
  Result := FNet.RemoteHost;
end;

function TCustomWinSocket.GetRemoteAddress: string;
begin
  Result := FNet.RemoteAddress;
end;

function TCustomWinSocket.GetRemotePort: Integer;
begin
  Result := FNet.RemotePort;
end;

{ ---- TClientWinSocket ---- }

procedure TClientWinSocket.SetClientType(Value: TClientType);
begin
  if Value = FClientType then Exit;
  if FConnected then raise ESocketError.Create(sCantChangeWhileActive);
  FClientType := Value;
end;

{ ---- TServerClientWinSocket ---- }

constructor TServerClientWinSocket.CreateAccepted(Net: TNetSocket; ServerWinSocket: TServerWinSocket);
begin
  Create(0);
  FNet := Net;
  FServerWinSocket := ServerWinSocket;
  FBlocking := ServerWinSocket.ServerType = stThreadBlocking;
  FConnected := True;
  ServerWinSocket.AddClient(Self);
  if not FBlocking then
  begin
    OnSocketEvent := ServerWinSocket.ClientEvent;
    OnErrorEvent := ServerWinSocket.ClientError;
    Event(Self, seConnect);
  end;
end;

destructor TServerClientWinSocket.Destroy;
begin
  inherited Destroy;
  if FServerWinSocket <> nil then FServerWinSocket.RemoveClient(Self);
end;

{ ---- TServerWinSocket ---- }

constructor TServerWinSocket.Create(ASocket: TSocket);
begin
  inherited Create(ASocket);
  FConnections := TList.Create;
  FActiveThreads := TList.Create;
  FListLock := TCriticalSection.Create;
  FThreadCacheSize := 10;
end;

destructor TServerWinSocket.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TServerWinSocket.AddClient(AClient: TServerClientWinSocket);
begin
  FListLock.Enter;
  try
    if FConnections.IndexOf(AClient) < 0 then FConnections.Add(AClient);
  finally
    FListLock.Leave;
  end;
end;

procedure TServerWinSocket.RemoveClient(AClient: TServerClientWinSocket);
begin
  FListLock.Enter;
  try
    FConnections.Remove(AClient);
  finally
    FListLock.Leave;
  end;
end;

procedure TServerWinSocket.AddThread(AThread: TServerClientThread);
begin
  FListLock.Enter;
  try
    if FActiveThreads.IndexOf(AThread) < 0 then FActiveThreads.Add(AThread);
  finally
    FListLock.Leave;
  end;
end;

procedure TServerWinSocket.RemoveThread(AThread: TServerClientThread);
begin
  FListLock.Enter;
  try
    FActiveThreads.Remove(AThread);
  finally
    FListLock.Leave;
  end;
end;

procedure TServerWinSocket.ClientEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
begin
  case SocketEvent of
    seConnect: ClientConnect(Socket);
    seDisconnect: ClientDisconnect(Socket);
    seRead: ClientRead(Socket);
    seWrite: ClientWrite(Socket);
  end;
end;

procedure TServerWinSocket.ClientError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
  var ErrorCode: Integer);
begin
  ClientErrorEvent(Socket, ErrorEvent, ErrorCode);
end;

procedure TServerWinSocket.ClientRead(Socket: TCustomWinSocket);
begin
  if Assigned(FOnClientRead) then FOnClientRead(Self, Socket);
end;

procedure TServerWinSocket.ClientWrite(Socket: TCustomWinSocket);
begin
  if Assigned(FOnClientWrite) then FOnClientWrite(Self, Socket);
end;

procedure TServerWinSocket.ClientConnect(Socket: TCustomWinSocket);
begin
  if Assigned(FOnClientConnect) then FOnClientConnect(Self, Socket);
end;

{ a non-blocking server's connection is freed once it ended }
procedure TServerWinSocket.ClientDisconnect(Socket: TCustomWinSocket);
begin
  if Assigned(FOnClientDisconnect) then FOnClientDisconnect(Self, Socket);
  if FServerType = stNonBlocking then RemoveClient(TServerClientWinSocket(Socket));
end;

procedure TServerWinSocket.ClientErrorEvent(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
  var ErrorCode: Integer);
begin
  if Assigned(FOnClientError) then FOnClientError(Self, Socket, ErrorEvent, ErrorCode);
end;

function TServerWinSocket.GetActiveConnections: Integer;
begin
  Result := FConnections.Count;
end;

function TServerWinSocket.GetActiveThreads: Integer;
begin
  Result := FActiveThreads.Count;
end;

function TServerWinSocket.GetConnections(Index: Integer): TCustomWinSocket;
begin
  Result := TCustomWinSocket(FConnections[Index]);
end;

function TServerWinSocket.GetIdleThreads: Integer;
begin
  Result := 0;
end;

procedure TServerWinSocket.SetServerType(Value: TServerType);
begin
  if Value = FServerType then Exit;
  if FConnected then raise ESocketError.Create(sCantChangeWhileActive);
  FServerType := Value;
end;

procedure TServerWinSocket.SetThreadCacheSize(Value: Integer);
begin
  FThreadCacheSize := Value;
end;

procedure TServerWinSocket.ThreadStart(AThread: TServerClientThread);
begin
  if Assigned(FOnThreadStart) then FOnThreadStart(Self, AThread);
end;

procedure TServerWinSocket.ThreadEnd(AThread: TServerClientThread);
begin
  if Assigned(FOnThreadEnd) then FOnThreadEnd(Self, AThread);
end;

function TServerWinSocket.DoCreateThread(ClientSocket: TServerClientWinSocket): TServerClientThread;
begin
  Result := TServerClientThread.Create(False, ClientSocket);
end;

function TServerWinSocket.GetServerThread(ClientSocket: TServerClientWinSocket): TServerClientThread;
begin
  Result := nil;
  if Assigned(FOnGetThread) then FOnGetThread(Self, ClientSocket, Result);
  if Result = nil then Result := DoCreateThread(ClientSocket);
end;

function TServerWinSocket.GetClientThread(ClientSocket: TServerClientWinSocket): TServerClientThread;
var
  I: Integer;
begin
  Result := nil;
  FListLock.Enter;
  try
    for I := 0 to FActiveThreads.Count - 1 do
      if TServerClientThread(FActiveThreads[I]).ClientSocket = ClientSocket then
      begin
        Result := TServerClientThread(FActiveThreads[I]);
        Break;
      end;
  finally
    FListLock.Leave;
  end;
end;

procedure TServerWinSocket.Listen(var Name, Address, Service: string; Port: Word; QueueSize: Integer);
var
  P, Code: Integer;
  T: TServerAcceptThread;
begin
  if FConnected then raise ESocketError.Create(sCannotListenOnOpen);
  P := Port;
  if (P = 0) and (Service <> '') then P := NetServicePort(Service);
  Event(Self, seLookup);
  FListener := TNetListener.Create;
  Code := FListener.Listen(Address, P, QueueSize);
  if Code <> 0 then raise ESocketError.CreateFmt(sWindowsSocketError, [NetErrorText(Code), Code, 'bind']);
  FClosing := False;
  FConnected := True;
  Event(Self, seListen);
  T := TServerAcceptThread.Create(True);
  T.FServerSocket := Self;
  T.FListener := FListener;
  T.FreeOnTerminate := True;
  FAcceptThread := T;
  T.Resume;
end;

procedure TServerWinSocket.Accepted(Net: TNetSocket);
var
  C: TServerClientWinSocket;
begin
  if not FConnected then
  begin
    Net.Close;
    Exit;
  end;
  C := TServerClientWinSocket.CreateAccepted(Net, Self);
  Event(C, seAccept);
  C.Event(C, seWrite);
  C.StartReading(False);
end;

procedure TServerWinSocket.AcceptedBlocking(Net: TNetSocket);
var
  C: TServerClientWinSocket;
begin
  C := TServerClientWinSocket.CreateAccepted(Net, Self);
  GetServerThread(C);
end;

procedure TServerWinSocket.Close;
var
  L: TList;
  I: Integer;
  T: TServerClientThread;
begin
  if FListener <> nil then FListener.Close;
  FListener := nil;
  if FAcceptThread <> nil then FAcceptThread.Terminate;
  FAcceptThread := nil;
  L := TList.Create;
  try
    FListLock.Enter;
    try
      L.Assign(FActiveThreads);
    finally
      FListLock.Leave;
    end;
    for I := 0 to L.Count - 1 do
    begin
      T := TServerClientThread(L[I]);
      T.Terminate;
      if T.ClientSocket <> nil then T.ClientSocket.FNet.Close;
    end;
    FListLock.Enter;
    try
      L.Assign(FConnections);
    finally
      FListLock.Leave;
    end;
    for I := 0 to L.Count - 1 do
      if FServerType = stNonBlocking then TServerClientWinSocket(L[I]).Free;
  finally
    L.Free;
  end;
  inherited Close;
end;

procedure TServerAcceptThread.Execute;
var
  Net: TNetSocket;
  P: TAcceptPost;
begin
  while not Terminated do
  begin
    Net := FListener.Accept;
    if Net = nil then Break;
    if Terminated then
    begin
      Net.Close;
      Break;
    end;
    if FServerSocket.ServerType = stThreadBlocking then FServerSocket.AcceptedBlocking(Net)
    else
    begin
      P := TAcceptPost.Create;
      P.Server := FServerSocket;
      P.Net := Net;
      PostRunnable(P, 0);
    end;
  end;
end;

{ ---- TServerClientThread ---- }

constructor TServerClientThread.Create(CreateSuspended: Boolean; ASocket: TServerClientWinSocket);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  ReActivate(ASocket);
  if not CreateSuspended then Resume;
end;

procedure TServerClientThread.ReActivate(ASocket: TServerClientWinSocket);
begin
  FClientSocket := ASocket;
  if FClientSocket = nil then Exit;
  FServerSocket := FClientSocket.ServerWinSocket;
  FServerSocket.AddThread(Self);
  FClientSocket.OnSocketEvent := HandleEvent;
  FClientSocket.OnErrorEvent := HandleError;
end;

procedure TServerClientThread.HandleEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
begin
  Event(SocketEvent);
end;

procedure TServerClientThread.HandleError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
  var ErrorCode: Integer);
begin
  Error(ErrorEvent, ErrorCode);
end;

procedure TServerClientThread.Event(SocketEvent: TSocketEvent);
begin
  FEvent := SocketEvent;
  Synchronize(DoEvent);
end;

procedure TServerClientThread.DoEvent;
begin
  FServerSocket.ClientEvent(FServerSocket, FClientSocket, FEvent);
end;

procedure TServerClientThread.Error(ErrorEvent: TErrorEvent; var ErrorCode: Integer);
begin
  FErrorEvent := ErrorEvent;
  FErrorCode := ErrorCode;
  Synchronize(DoError);
  ErrorCode := FErrorCode;
end;

procedure TServerClientThread.DoError;
begin
  FServerSocket.ClientErrorEvent(FClientSocket, FErrorEvent, FErrorCode);
end;

procedure TServerClientThread.DoRead;
begin
  FServerSocket.ClientRead(FClientSocket);
end;

procedure TServerClientThread.HandleException;
begin
  if (FException <> nil) and not (FException is EAbort) then RaiseLater(FException);
end;

procedure TServerClientThread.ClientExecute;
var
  N: Integer;
begin
  while not Terminated and ClientSocket.Connected do
  begin
    N := ClientSocket.FNet.Fill(500);
    if N > 0 then Synchronize(DoRead)
    else if N < 0 then Break;
  end;
end;

procedure TServerClientThread.Execute;
begin
  FServerSocket.ThreadStart(Self);
  try
    try
      Event(seConnect);
      ClientExecute;
    except
      on E: Exception do
      begin
        FException := E;
        HandleException;
        FException := nil;
      end;
    end;
  finally
    FClientSocket.Close;
    FClientSocket.Free;
    FServerSocket.RemoveThread(Self);
    FServerSocket.ThreadEnd(Self);
  end;
end;

{ ---- TWinSocketStream ---- }

constructor TWinSocketStream.Create(ASocket: TCustomWinSocket; TimeOut: Integer);
begin
  if not ASocket.FBlocking then raise ESocketError.Create(sSocketMustBeBlocking);
  inherited Create;
  FSocket := ASocket;
  FTimeout := TimeOut;
end;

function TWinSocketStream.WaitForData(Timeout: Integer): Boolean;
begin
  Result := (FSocket.FNet.Poll > 0) or (FSocket.FNet.Fill(Timeout) > 0);
end;

function TWinSocketStream.Read(var Buffer; Count: Integer): Integer;
var
  B: TBytes;
begin
  if FSocket.FNet.Poll = 0 then FSocket.FNet.Fill(FTimeout);
  B := FSocket.FNet.Take(Count);
  Result := Length(B);
  if Result > 0 then _UFromBytes(TPtr(@Buffer), B, 0, Result)
  else if FSocket.FNet.Ended then FSocket.FConnected := False;
end;

function TWinSocketStream.Write(const Buffer; Count: Integer): Integer;
begin
  Result := FSocket.FNet.Send(_UToBytes(TPtr(@Buffer), Count), 0, Count);
  if Result < 0 then raise ESocketError.CreateFmt(sWindowsSocketError, [NetErrorText(FSocket.FNet.Error),
    FSocket.FNet.Error, 'send']);
end;

function TWinSocketStream.Seek(Offset: Integer; Origin: Word): Integer;
begin
  Result := 0;
end;

{ ---- TAbstractSocket ---- }

procedure TAbstractSocket.DoEvent(Sender: TObject; Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
begin
  if not (csDestroying in ComponentState) then Event(Socket, SocketEvent);
end;

procedure TAbstractSocket.DoError(Sender: TObject; Socket: TCustomWinSocket; ErrorEvent: TErrorEvent;
  var ErrorCode: Integer);
begin
  if not (csDestroying in ComponentState) then Error(Socket, ErrorEvent, ErrorCode);
end;

procedure TAbstractSocket.InitSocket(Socket: TCustomWinSocket);
begin
  Socket.OnSocketEvent := DoEvent;
  Socket.OnErrorEvent := DoError;
end;

procedure TAbstractSocket.Loaded;
begin
  inherited Loaded;
  if FActive then
  begin
    FActive := False;
    DoActivate(True);
  end;
end;

procedure TAbstractSocket.SetActive(Value: Boolean);
begin
  if Value = FActive then Exit;
  if csLoading in ComponentState then
  begin
    FActive := Value;
    Exit;
  end;
  DoActivate(Value);
end;

procedure TAbstractSocket.CheckInactive;
begin
  if FActive and not (csLoading in ComponentState) then raise ESocketError.Create(sCantChangeWhileActive);
end;

procedure TAbstractSocket.SetAddress(Value: string);
begin
  CheckInactive;
  FAddress := Value;
end;

procedure TAbstractSocket.SetHost(Value: string);
begin
  CheckInactive;
  FHost := Value;
end;

procedure TAbstractSocket.SetPort(Value: Integer);
begin
  CheckInactive;
  FPort := Value;
end;

procedure TAbstractSocket.SetService(Value: string);
begin
  CheckInactive;
  FService := Value;
end;

procedure TAbstractSocket.Open;
begin
  Active := True;
end;

procedure TAbstractSocket.Close;
begin
  Active := False;
end;

{ ---- TCustomSocket ---- }

procedure TCustomSocket.Event(Socket: TCustomWinSocket; SocketEvent: TSocketEvent);
begin
  case SocketEvent of
    seLookup: if Assigned(FOnLookup) then FOnLookup(Self, Socket);
    seConnecting: if Assigned(FOnConnecting) then FOnConnecting(Self, Socket);
    seConnect:
      begin
        FActive := True;
        if Assigned(FOnConnect) then FOnConnect(Self, Socket);
      end;
    seListen:
      begin
        FActive := True;
        if Assigned(FOnListen) then FOnListen(Self, Socket);
      end;
    seDisconnect:
      begin
        FActive := False;
        if Assigned(FOnDisconnect) then FOnDisconnect(Self, Socket);
      end;
    seAccept: if Assigned(FOnAccept) then FOnAccept(Self, Socket);
    seRead: if Assigned(FOnRead) then FOnRead(Self, Socket);
    seWrite: if Assigned(FOnWrite) then FOnWrite(Self, Socket);
  end;
end;

procedure TCustomSocket.Error(Socket: TCustomWinSocket; ErrorEvent: TErrorEvent; var ErrorCode: Integer);
begin
  if Assigned(FOnError) then FOnError(Self, Socket, ErrorEvent, ErrorCode);
end;

{ ---- TClientSocket ---- }

constructor TClientSocket.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FClientSocket := TClientWinSocket.Create(0);
  InitSocket(FClientSocket);
end;

destructor TClientSocket.Destroy;
begin
  FClientSocket.Free;
  inherited Destroy;
end;

procedure TClientSocket.DoActivate(Value: Boolean);
begin
  if Value = FClientSocket.Connected then Exit;
  if FClientSocket.Connected then FClientSocket.Close
  else FClientSocket.Open(FHost, FAddress, FService, FPort, ClientType = ctBlocking);
end;

function TClientSocket.GetClientType: TClientType;
begin
  Result := FClientSocket.ClientType;
end;

procedure TClientSocket.SetClientType(Value: TClientType);
begin
  FClientSocket.ClientType := Value;
end;

{ ---- TCustomServerSocket ---- }

destructor TCustomServerSocket.Destroy;
begin
  FServerSocket.Free;
  inherited Destroy;
end;

procedure TCustomServerSocket.DoActivate(Value: Boolean);
begin
  if Value = FServerSocket.Connected then Exit;
  if FServerSocket.Connected then FServerSocket.Close
  else FServerSocket.Listen(FHost, FAddress, FService, FPort, 50);
end;

function TCustomServerSocket.GetServerType: TServerType;
begin
  Result := FServerSocket.ServerType;
end;

function TCustomServerSocket.GetGetThreadEvent: TGetThreadEvent;
begin
  Result := FServerSocket.OnGetThread;
end;

function TCustomServerSocket.GetGetSocketEvent: TGetSocketEvent;
begin
  Result := FServerSocket.OnGetSocket;
end;

function TCustomServerSocket.GetThreadCacheSize: Integer;
begin
  Result := FServerSocket.ThreadCacheSize;
end;

function TCustomServerSocket.GetOnThreadStart: TThreadNotifyEvent;
begin
  Result := FServerSocket.OnThreadStart;
end;

function TCustomServerSocket.GetOnThreadEnd: TThreadNotifyEvent;
begin
  Result := FServerSocket.OnThreadEnd;
end;

function TCustomServerSocket.GetOnClientEvent(Index: Integer): TSocketNotifyEvent;
begin
  case Index of
    0: Result := FServerSocket.OnClientRead;
    1: Result := FServerSocket.OnClientWrite;
    2: Result := FServerSocket.OnClientConnect;
  else
    Result := FServerSocket.OnClientDisconnect;
  end;
end;

function TCustomServerSocket.GetOnClientError: TSocketErrorEvent;
begin
  Result := FServerSocket.OnClientError;
end;

procedure TCustomServerSocket.SetServerType(Value: TServerType);
begin
  FServerSocket.ServerType := Value;
end;

procedure TCustomServerSocket.SetGetThreadEvent(Value: TGetThreadEvent);
begin
  FServerSocket.OnGetThread := Value;
end;

procedure TCustomServerSocket.SetGetSocketEvent(Value: TGetSocketEvent);
begin
  FServerSocket.OnGetSocket := Value;
end;

procedure TCustomServerSocket.SetThreadCacheSize(Value: Integer);
begin
  FServerSocket.ThreadCacheSize := Value;
end;

procedure TCustomServerSocket.SetOnThreadStart(Value: TThreadNotifyEvent);
begin
  FServerSocket.OnThreadStart := Value;
end;

procedure TCustomServerSocket.SetOnThreadEnd(Value: TThreadNotifyEvent);
begin
  FServerSocket.OnThreadEnd := Value;
end;

procedure TCustomServerSocket.SetOnClientEvent(Index: Integer; Value: TSocketNotifyEvent);
begin
  case Index of
    0: FServerSocket.OnClientRead := Value;
    1: FServerSocket.OnClientWrite := Value;
    2: FServerSocket.OnClientConnect := Value;
  else
    FServerSocket.OnClientDisconnect := Value;
  end;
end;

procedure TCustomServerSocket.SetOnClientError(Value: TSocketErrorEvent);
begin
  FServerSocket.OnClientError := Value;
end;

{ ---- TServerSocket ---- }

constructor TServerSocket.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FServerSocket := TServerWinSocket.Create(0);
  InitSocket(FServerSocket);
  FServerSocket.ThreadCacheSize := 10;
end;

end.
