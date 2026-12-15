{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AndroidNet;

{ D6 Studio - the network under ScktComp's and Indy's components, on Java's sockets: a TCP connection (TNetSocket) and
  the bytes it received waiting to be read, a listening socket (TNetListener), a UDP socket (TNetDatagram), the
  device's addresses; Java's errors as WinSock's codes and texts. A call that waits on the network runs aside from the
  main thread (Classes.RunAside), the screen going on meanwhile; a write is made where it is called, as on Windows.
  Text goes over the network in UTF-8, as the program's files hold it. A program that uses the unit asks Android for
  the INTERNET permission. }

{$PERMISSION 'android.permission.INTERNET'}

interface

uses
  SysUtils, Classes, AndroidApi;

const
  { WinSock's codes of the errors the components report }
  WSAEACCES = 10013;
  WSAEINVAL = 10022;
  WSAEADDRINUSE = 10048;
  WSAENETDOWN = 10050;
  WSAENETUNREACH = 10051;
  WSAECONNABORTED = 10053;
  WSAECONNRESET = 10054;
  WSAENOTCONN = 10057;
  WSAETIMEDOUT = 10060;
  WSAECONNREFUSED = 10061;
  WSAEHOSTUNREACH = 10065;
  WSAHOST_NOT_FOUND = 11001;

  { a wait without a time limit }
  NetForever = -1;

{ WinSock's text of an error code }
function NetErrorText(Code: Integer): string;
{ the WinSock code of Java's exception E }
function NetErrorOf(E: JObject): Integer;

type
  { a TCP connection: Java's socket, its streams, the bytes received not taken yet }
  TNetSocket = class
  private
    FSocket: JSocket;
    FIn: JInputStream;
    FOut: JOutputStream;
    FLock: JReentrantLock;
    FBuffer: TBytes;               // the bytes received, not taken: FCount of them from the start
    FCount: Integer;
    FEnded: Boolean;               // the connection is over: closed by either side, or an error (FError)
    FError: Integer;
    { the arguments and the result of the calls run aside }
    FHost, FBoundIP, FErrorText: string;
    FPort, FBoundPort, FTimeout, FResult: Integer;
    procedure Attach(S: JSocket);
    procedure Append(const B: TBytes; Count: Integer);
    procedure DoConnect;
    procedure DoStartTls;
    procedure DoFill;
    procedure Fail(E: JObject);
  public
    constructor Create;
    { a connection a listening socket accepted }
    constructor CreateAccepted(S: JSocket);
    destructor Destroy; override;
    { Host's Port, within Timeout milliseconds (0: the system's limit), from BoundIP's BoundPort ('' and 0: any);
      0 connected, else the error }
    function Connect(const Host: string; Port, Timeout: Integer; const BoundIP: string; BoundPort: Integer): Integer;
    { TLS from now on over the connection to Host, its certificate checked against Host's name: 0, else the error
      (ErrorText Java's words) }
    function StartTls(const Host: string): Integer;
    { waits up to Timeout milliseconds (NetForever: until bytes come) for bytes and keeps them: how many came, 0 none
      in time, -1 the connection is over (Error: 0 the peer closed it, else why) }
    function Fill(Timeout: Integer): Integer;
    { the bytes that came and wait to be read - the stream's too, without waiting }
    function Poll: Integer;
    { Count bytes of B from Off sent: Count, or -1 (Error) }
    function Send(const B: TBytes; Off, Count: Integer): Integer;
    function SendText(const S: string): Integer;
    { the first Count bytes kept, taken (fewer when fewer are kept) }
    function Take(Count: Integer): TBytes;
    { the bytes kept as text, up to the last whole UTF-8 character }
    function TakeText: string;
    { the first byte at or after From where Pattern's bytes begin among those kept; -1 none }
    function IndexOf(const Pattern: TBytes; From: Integer): Integer;
    procedure Close;
    function Connected: Boolean;
    function RemoteAddress: string;
    function RemoteHost: string;
    function RemotePort: Integer;
    function LocalAddress: string;
    function LocalPort: Integer;
    property Count: Integer read FCount;
    property Ended: Boolean read FEnded;
    property Error: Integer read FError;
    property ErrorText: string read FErrorText;
  end;

  { a socket that listens for connections }
  TNetListener = class
  private
    FServer: JServerSocket;
    FAccepted: JSocket;
    FError: Integer;
    procedure DoAccept;
  public
    { IP's Port ('' every address of the device, 0 any port); 0, else the error }
    function Listen(const IP: string; Port, Backlog: Integer): Integer;
    { the next connection, waiting for it; nil when the socket was closed or failed (Error) }
    function Accept: TNetSocket;
    procedure Close;
    function LocalPort: Integer;
    property Error: Integer read FError;
  end;

  { a UDP socket }
  TNetDatagram = class
  private
    FSocket: JDatagramSocket;
    FError: Integer;
    { the arguments and the results of the calls run aside }
    FHost, FPeerIP: string;
    FPort, FTimeout, FResult, FPeerPort: Integer;
    FData: TBytes;
    procedure DoSend;
    procedure DoReceive;
  public
    destructor Destroy; override;
    { bound to IP's Port ('' every address, 0 any port), Broadcast: may send to a broadcast address; 0, else the error }
    function Open(const IP: string; Port: Integer; Broadcast: Boolean): Integer;
    { Count bytes of B from Off to Host's Port: Count, or -1 (Error) }
    function SendTo(const Host: string; Port: Integer; const B: TBytes; Off, Count: Integer): Integer;
    { the next datagram, waiting up to Timeout milliseconds (NetForever: until one comes): its bytes in Data, its
      sender; the bytes' count, -1 none in time or the socket closed (Error) }
    function ReceiveFrom(Timeout, MaxSize: Integer; out Data: TBytes; out PeerIP: string; out PeerPort: Integer): Integer;
    procedure SetBroadcast(Value: Boolean);
    procedure Close;
    function Active: Boolean;
    function LocalPort: Integer;
    property Error: Integer read FError;
  end;

  { an HTTP or HTTPS request on Android's own client - its TLS and certificates, chunked and compressed bodies -: Execute
    sends it and takes the response's status and headers, Read its body part by part; each wait on the network runs
    aside. Redirects are the caller's. }
  TNetHttp = class
  private
    FConn: JHttpURLConnection;
    FIn: JInputStream;
    FMethod, FURL, FStatus, FErrorText: string;
    FHeaders: TStrings;
    FBody, FChunk: TBytes;
    FHasBody: Boolean;
    FCode, FError, FChunkLen: Integer;
    FResponseHeaders: TStringList;
    procedure DoExecute;
    procedure DoRead;
    procedure Fail(E: JThrowable);
  public
    ConnectTimeout: Integer;       // milliseconds, 0: the system's limit
    ReadTimeout: Integer;
    ProxyHost: string;             // '' none
    ProxyPort: Integer;
    constructor Create;
    destructor Destroy; override;
    { Method to URL with Headers ('Name: Value' lines) and, when HasBody, Body: 0 when a response came (Code), else
      WinSock's error (ErrorText Java's words) }
    function Execute(const Method, URL: string; Headers: TStrings; const Body: TBytes; HasBody: Boolean): Integer;
    { the next part of the response's body, waiting for it: its length (0: the body ended), -1 an error (Error) }
    function Read(out Data: TBytes): Integer;
    procedure Close;
    property Code: Integer read FCode;
    { the status line: HTTP/1.1 200 OK }
    property Status: string read FStatus;
    { the response's headers, 'Name: Value' each, in the server's order }
    property ResponseHeaders: TStringList read FResponseHeaders;
    property Error: Integer read FError;
    property ErrorText: string read FErrorText;
  end;

{ the device's IPv4 addresses, those of its interfaces that are up but not the loopback }
procedure NetLocalAddresses(Into: TStrings);
{ the first of them; 127.0.0.1 without any }
function NetLocalAddress: string;
{ Host's address as text, looked up; '' when it has none }
function NetResolve(const Host: string): string;
{ a service's port: a number, or a name of the common ones (echo, ftp, telnet, smtp, http, pop3, https ...); 0 unknown }
function NetServicePort(const Service: string): Integer;

implementation

const
  { what one read takes at most }
  ReadSize = 32768;

function NetErrorText(Code: Integer): string;
begin
  case Code of
    WSAEACCES: Result := 'Access denied.';
    WSAEINVAL: Result := 'Invalid argument.';
    WSAEADDRINUSE: Result := 'Address already in use.';
    WSAENETDOWN: Result := 'Network is down.';
    WSAENETUNREACH: Result := 'Network is unreachable.';
    WSAECONNABORTED: Result := 'Software caused connection abort.';
    WSAECONNRESET: Result := 'Connection reset by peer.';
    WSAENOTCONN: Result := 'Socket is not connected.';
    WSAETIMEDOUT: Result := 'Connection timed out.';
    WSAECONNREFUSED: Result := 'Connection refused.';
    WSAEHOSTUNREACH: Result := 'No route to host.';
    WSAHOST_NOT_FOUND: Result := 'Host not found.';
  else
    Result := 'Socket error.';
  end;
end;

function NetErrorOf(E: JObject): Integer;
var
  S: string;
begin
  { Java's text names the system's error (ECONNREFUSED ...) where its class does not tell it }
  S := UpperCase(E.toString);
  if E is JSocketTimeoutException then Result := WSAETIMEDOUT
  else if E is JUnknownHostException then Result := WSAHOST_NOT_FOUND
  else if Pos('ENETUNREACH', S) > 0 then Result := WSAENETUNREACH
  else if (Pos('EHOSTUNREACH', S) > 0) or (E is JNoRouteToHostException) then Result := WSAEHOSTUNREACH
  else if Pos('ETIMEDOUT', S) > 0 then Result := WSAETIMEDOUT
  else if Pos('EACCES', S) > 0 then Result := WSAEACCES
  else if E is JBindException then Result := WSAEADDRINUSE
  else if E is JConnectException then Result := WSAECONNREFUSED
  else if Pos('RESET', S) > 0 then Result := WSAECONNRESET
  else Result := WSAECONNABORTED;
end;

{ an address of the device's: '' every one }
function LocalEndpoint(const IP: string; Port: Integer): JInetSocketAddress;
begin
  if IP = '' then Result := JInetSocketAddress.Create(Port)
  else Result := JInetSocketAddress.Create(JInetAddress.getByName(IP), Port);
end;

{ ---- TNetSocket ---- }

constructor TNetSocket.Create;
begin
  inherited Create;
  FLock := JReentrantLock.Create;
  SetLength(FBuffer, 4096);
end;

constructor TNetSocket.CreateAccepted(S: JSocket);
begin
  Create;
  Attach(S);
end;

destructor TNetSocket.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TNetSocket.Attach(S: JSocket);
begin
  FSocket := S;
  FSocket.setTcpNoDelay(True);
  FIn := FSocket.getInputStream;
  FOut := FSocket.getOutputStream;
  FEnded := False;
  FError := 0;
end;

procedure TNetSocket.Fail(E: JObject);
begin
  FEnded := True;
  FError := NetErrorOf(E);
end;

{ every address of Host, its IPv4 ones first - a network without IPv6 refuses those, or lets them time out -; Code the
  lookup's error (0: found) }
function HostAddresses(const Host: string; out Code: Integer): TJInetAddressArray;
var
  All: TJInetAddressArray;
  I, N: Integer;
  V4: Boolean;
begin
  Code := 0;
  SetLength(Result, 0);
  try
    All := JInetAddress.getAllByName(Host);
  except
    on E: JThrowable do
    begin
      Code := NetErrorOf(E);
      Exit;
    end;
  end;
  SetLength(Result, Length(All));
  N := 0;
  for V4 := True downto False do
    for I := 0 to High(All) do
      if (All[I] is JInet4Address) = V4 then
      begin
        Result[N] := All[I];
        Inc(N);
      end;
end;

{ Host's addresses tried in turn, as Windows' connect does: the first that answers; the last one's error else }
procedure TNetSocket.DoConnect;
var
  S: JSocket;
  Addrs: TJInetAddressArray;
  I: Integer;
begin
  Addrs := HostAddresses(FHost, FResult);
  if FResult <> 0 then Exit;
  FResult := WSAHOST_NOT_FOUND;
  for I := 0 to High(Addrs) do
  try
    S := JSocket.Create;
    if (FBoundIP <> '') or (FBoundPort <> 0) then S.bind(LocalEndpoint(FBoundIP, FBoundPort));
    S.connect(JInetSocketAddress.Create(Addrs[I], FPort), FTimeout);
    Attach(S);
    FResult := 0;
    Exit;
  except
    on E: JThrowable do FResult := NetErrorOf(E);
  end;
end;

function TNetSocket.Connect(const Host: string; Port, Timeout: Integer; const BoundIP: string;
  BoundPort: Integer): Integer;
begin
  FHost := Host;
  FPort := Port;
  if Timeout < 0 then FTimeout := 0 else FTimeout := Timeout;
  FBoundIP := BoundIP;
  FBoundPort := BoundPort;
  FCount := 0;
  RunAside(DoConnect);
  Result := FResult;
end;

procedure TNetSocket.DoStartTls;
var
  S: JSSLSocket;
  P: JSSLParameters;
begin
  try
    S := JSSLSocket(JSSLSocketFactory(JSSLSocketFactory.getDefault).createSocket(FSocket, FHost, FSocket.getPort, True));
    P := S.getSSLParameters;
    P.setEndpointIdentificationAlgorithm('HTTPS');
    S.setSSLParameters(P);
    S.startHandshake;
    Attach(S);
    FResult := 0;
  except
    on E: JThrowable do
    begin
      FResult := NetErrorOf(E);
      FErrorText := 'SSL negotiation failed: ' + E.getMessage;
    end;
  end;
end;

function TNetSocket.StartTls(const Host: string): Integer;
begin
  FHost := Host;
  FErrorText := '';
  RunAside(DoStartTls);
  Result := FResult;
end;

procedure TNetSocket.Append(const B: TBytes; Count: Integer);
var
  I, Size: Integer;
begin
  FLock.lock;
  try
    if FCount + Count > Length(FBuffer) then
    begin
      Size := Length(FBuffer) * 2;
      if Size < FCount + Count then Size := FCount + Count;
      SetLength(FBuffer, Size);
    end;
    for I := 0 to Count - 1 do FBuffer[FCount + I] := B[I];
    Inc(FCount, Count);
  finally
    FLock.unlock;
  end;
end;

procedure TNetSocket.DoFill;
var
  B: TBytes;
  N: Integer;
begin
  FResult := -1;
  if (FSocket = nil) or FEnded then Exit;
  SetLength(B, ReadSize);
  try
    if FTimeout < 0 then FSocket.setSoTimeout(0)
    else if FTimeout = 0 then FSocket.setSoTimeout(1)
    else FSocket.setSoTimeout(FTimeout);
    N := FIn.read(B, 0, ReadSize);
    if N < 0 then
    begin
      FEnded := True;
      FError := 0;
      Exit;
    end;
    Append(B, N);
    FResult := N;
  except
    on E: JSocketTimeoutException do FResult := 0;
    on E: JThrowable do Fail(E);
  end;
end;

function TNetSocket.Fill(Timeout: Integer): Integer;
begin
  FTimeout := Timeout;
  RunAside(DoFill);
  Result := FResult;
end;

function TNetSocket.Poll: Integer;
var
  B: TBytes;
  N: Integer;
begin
  if (FSocket <> nil) and not FEnded then
  try
    N := FIn.available;
    if N > 0 then
    begin
      SetLength(B, N);
      N := FIn.read(B, 0, N);
      if N > 0 then Append(B, N);
    end;
  except
    on E: JThrowable do Fail(E);
  end;
  Result := FCount;
end;

function TNetSocket.Send(const B: TBytes; Off, Count: Integer): Integer;
begin
  Result := -1;
  if (FSocket = nil) or FEnded then
  begin
    if FError = 0 then FError := WSAENOTCONN;
    Exit;
  end;
  try
    FOut.write(B, Off, Count);
    FOut.flush;
    Result := Count;
  except
    on E: JThrowable do Fail(E);
  end;
end;

function TNetSocket.SendText(const S: string): Integer;
var
  B: TBytes;
begin
  B := StrToUtf8(S);
  Result := Send(B, 0, Length(B));
end;

function TNetSocket.Take(Count: Integer): TBytes;
var
  I: Integer;
begin
  FLock.lock;
  try
    if Count > FCount then Count := FCount;
    if Count < 0 then Count := 0;
    SetLength(Result, Count);
    for I := 0 to Count - 1 do Result[I] := FBuffer[I];
    for I := Count to FCount - 1 do FBuffer[I - Count] := FBuffer[I];
    Dec(FCount, Count);
  finally
    FLock.unlock;
  end;
end;

function TNetSocket.TakeText: string;
var
  N, I, Need: Integer;
  B: TBytes;
begin
  FLock.lock;
  try
    { a character whose bytes did not all come yet stays for the next read }
    N := FCount;
    I := N - 1;
    while (I >= 0) and (N - I < 4) and (FBuffer[I] and $C0 = $80) do Dec(I);
    if (I >= 0) and (FBuffer[I] >= $C0) then
    begin
      if FBuffer[I] >= $F0 then Need := 4
      else if FBuffer[I] >= $E0 then Need := 3
      else Need := 2;
      if I + Need > N then N := I;
    end;
    B := Take(N);
  finally
    FLock.unlock;
  end;
  Result := Utf8ToStr(B, 0, Length(B));
end;

function TNetSocket.IndexOf(const Pattern: TBytes; From: Integer): Integer;
var
  I, J: Integer;
  Found: Boolean;
begin
  Result := -1;
  if Length(Pattern) = 0 then Exit;
  FLock.lock;
  try
    if From < 0 then From := 0;
    for I := From to FCount - Length(Pattern) do
    begin
      Found := True;
      for J := 0 to High(Pattern) do
        if FBuffer[I + J] <> Pattern[J] then
        begin
          Found := False;
          Break;
        end;
      if Found then
      begin
        Result := I;
        Exit;
      end;
    end;
  finally
    FLock.unlock;
  end;
end;

procedure TNetSocket.Close;
begin
  if FSocket = nil then Exit;
  FEnded := True;
  try
    FSocket.close;
  except
    on E: JThrowable do if FError = 0 then FError := NetErrorOf(E);
  end;
end;

function TNetSocket.Connected: Boolean;
begin
  Result := (FSocket <> nil) and not FEnded;
end;

function TNetSocket.RemoteAddress: string;
begin
  if (FSocket = nil) or (FSocket.getInetAddress = nil) then Result := ''
  else Result := FSocket.getInetAddress.getHostAddress;
end;

function TNetSocket.RemoteHost: string;
begin
  if (FSocket = nil) or (FSocket.getInetAddress = nil) then Result := ''
  else Result := FSocket.getInetAddress.getHostName;
end;

function TNetSocket.RemotePort: Integer;
begin
  if FSocket = nil then Result := 0 else Result := FSocket.getPort;
end;

function TNetSocket.LocalAddress: string;
begin
  if (FSocket = nil) or (FSocket.getLocalAddress = nil) then Result := ''
  else Result := FSocket.getLocalAddress.getHostAddress;
end;

function TNetSocket.LocalPort: Integer;
begin
  if FSocket = nil then Result := 0 else Result := FSocket.getLocalPort;
end;

{ ---- TNetListener ---- }

function TNetListener.Listen(const IP: string; Port, Backlog: Integer): Integer;
begin
  Result := 0;
  try
    FServer := JServerSocket.Create;
    FServer.setReuseAddress(True);
    if Backlog <= 0 then Backlog := 50;
    FServer.bind(LocalEndpoint(IP, Port), Backlog);
  except
    on E: JThrowable do
    begin
      Result := NetErrorOf(E);
      Close;
    end;
  end;
  FError := Result;
end;

procedure TNetListener.DoAccept;
begin
  FAccepted := nil;
  try
    FAccepted := FServer.accept;
  except
    on E: JThrowable do FError := NetErrorOf(E);
  end;
end;

function TNetListener.Accept: TNetSocket;
begin
  Result := nil;
  if FServer = nil then Exit;
  RunAside(DoAccept);
  if FAccepted <> nil then Result := TNetSocket.CreateAccepted(FAccepted);
end;

procedure TNetListener.Close;
begin
  if FServer = nil then Exit;
  try
    FServer.close;
  except
    on E: JThrowable do FError := NetErrorOf(E);
  end;
end;

function TNetListener.LocalPort: Integer;
begin
  if FServer = nil then Result := 0 else Result := FServer.getLocalPort;
end;

{ ---- TNetDatagram ---- }

destructor TNetDatagram.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TNetDatagram.Open(const IP: string; Port: Integer; Broadcast: Boolean): Integer;
begin
  Result := 0;
  Close;
  try
    FSocket := JDatagramSocket.Create(nil);
    FSocket.setReuseAddress(True);
    FSocket.setBroadcast(Broadcast);
    FSocket.bind(LocalEndpoint(IP, Port));
  except
    on E: JThrowable do
    begin
      Result := NetErrorOf(E);
      Close;
    end;
  end;
  FError := Result;
end;

procedure TNetDatagram.DoSend;
var
  Addrs: TJInetAddressArray;
begin
  Addrs := HostAddresses(FHost, FError);
  if FError <> 0 then
  begin
    FResult := -1;
    Exit;
  end;
  try
    FSocket.send(JDatagramPacket.Create(FData, 0, Length(FData), Addrs[0], FPort));
    FResult := Length(FData);
  except
    on E: JThrowable do
    begin
      FError := NetErrorOf(E);
      FResult := -1;
    end;
  end;
end;

function TNetDatagram.SendTo(const Host: string; Port: Integer; const B: TBytes; Off, Count: Integer): Integer;
var
  I: Integer;
begin
  if FSocket = nil then Open('', 0, False);
  Result := -1;
  if FSocket = nil then Exit;
  SetLength(FData, Count);
  for I := 0 to Count - 1 do FData[I] := B[Off + I];
  FHost := Host;
  FPort := Port;
  RunAside(DoSend);
  Result := FResult;
end;

procedure TNetDatagram.DoReceive;
var
  P: JDatagramPacket;
begin
  FResult := -1;
  try
    if FTimeout < 0 then FSocket.setSoTimeout(0)
    else if FTimeout = 0 then FSocket.setSoTimeout(1)
    else FSocket.setSoTimeout(FTimeout);
    P := JDatagramPacket.Create(FData, Length(FData));
    FSocket.receive(P);
    FResult := P.getLength;
    FPeerIP := P.getAddress.getHostAddress;
    FPeerPort := P.getPort;
  except
    on E: JSocketTimeoutException do FError := WSAETIMEDOUT;
    on E: JThrowable do FError := NetErrorOf(E);
  end;
end;

function TNetDatagram.ReceiveFrom(Timeout, MaxSize: Integer; out Data: TBytes; out PeerIP: string;
  out PeerPort: Integer): Integer;
begin
  Result := -1;
  PeerIP := '';
  PeerPort := 0;
  SetLength(Data, 0);
  if FSocket = nil then
  begin
    FError := WSAENOTCONN;
    Exit;
  end;
  if MaxSize <= 0 then MaxSize := 65507;
  SetLength(FData, MaxSize);
  FTimeout := Timeout;
  RunAside(DoReceive);
  Result := FResult;
  if Result < 0 then Exit;
  Data := FData;
  SetLength(Data, Result);
  PeerIP := FPeerIP;
  PeerPort := FPeerPort;
end;

procedure TNetDatagram.SetBroadcast(Value: Boolean);
begin
  if FSocket <> nil then FSocket.setBroadcast(Value);
end;

procedure TNetDatagram.Close;
begin
  if FSocket = nil then Exit;
  try
    FSocket.close;
  except
    on E: JThrowable do FError := NetErrorOf(E);
  end;
  FSocket := nil;
end;

function TNetDatagram.Active: Boolean;
begin
  Result := FSocket <> nil;
end;

function TNetDatagram.LocalPort: Integer;
begin
  if FSocket = nil then Result := 0 else Result := FSocket.getLocalPort;
end;

{ ---- the device's addresses ---- }

procedure NetLocalAddresses(Into: TStrings);
var
  Faces, Addrs: JEnumeration;
  Face: JNetworkInterface;
  A: JObject;
begin
  Into.Clear;
  try
    Faces := JNetworkInterface.getNetworkInterfaces;
    while (Faces <> nil) and Faces.hasMoreElements do
    begin
      Face := JNetworkInterface(Faces.nextElement);
      if Face.isLoopback or not Face.isUp then Continue;
      Addrs := Face.getInetAddresses;
      while Addrs.hasMoreElements do
      begin
        A := Addrs.nextElement;
        if A is JInet4Address then Into.Add(JInetAddress(A).getHostAddress);
      end;
    end;
  except
    { an interface that went away meanwhile: the addresses found so far }
    on E: JThrowable do Exit;
  end;
end;

function NetLocalAddress: string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    NetLocalAddresses(L);
    if L.Count = 0 then Result := '127.0.0.1' else Result := L[0];
  finally
    L.Free;
  end;
end;

type
  { a lookup run aside }
  TResolver = class
  public
    Host, Address: string;
    procedure Run;
  end;

procedure TResolver.Run;
begin
  try
    Address := JInetAddress.getByName(Host).getHostAddress;
  except
    on E: JThrowable do Address := '';
  end;
end;

function NetResolve(const Host: string): string;
var
  R: TResolver;
begin
  R := TResolver.Create;
  try
    R.Host := Host;
    RunAside(R.Run);
    Result := R.Address;
  finally
    R.Free;
  end;
end;

function NetServicePort(const Service: string): Integer;
const
  Names: array[0..12] of string = ('echo', 'discard', 'daytime', 'ftp', 'ssh', 'telnet', 'smtp', 'time', 'http', 'pop3',
    'nntp', 'imap', 'https');
  Ports: array[0..12] of Integer = (7, 9, 13, 21, 22, 23, 25, 37, 80, 110, 119, 143, 443);
var
  I: Integer;
begin
  Result := StrToIntDef(Trim(Service), 0);
  if Result <> 0 then Exit;
  for I := 0 to High(Names) do
    if SameText(Trim(Service), Names[I]) then
    begin
      Result := Ports[I];
      Exit;
    end;
end;

{ ---- TNetHttp ---- }

const
  { what one part of a body holds at most }
  HttpPartSize = 65536;

constructor TNetHttp.Create;
begin
  inherited Create;
  FResponseHeaders := TStringList.Create;
end;

destructor TNetHttp.Destroy;
begin
  Close;
  FResponseHeaders.Free;
  inherited Destroy;
end;

procedure TNetHttp.Fail(E: JThrowable);
begin
  FError := NetErrorOf(E);
  FErrorText := E.getMessage;
  if E is JSSLException then FErrorText := 'SSL negotiation failed: ' + FErrorText;
  if FErrorText = '' then FErrorText := NetErrorText(FError);
end;

procedure TNetHttp.DoExecute;
var
  Dest: JOutputStream;
  I, P: Integer;
  K, V, Protocol: string;
begin
  try
    if ProxyHost <> '' then
      FConn := JHttpURLConnection(JURL.Create(FURL).openConnection(JProxy.Create(JProxyType.valueOf('HTTP'),
        JInetSocketAddress.Create(ProxyHost, ProxyPort))))
    else
      FConn := JHttpURLConnection(JURL.Create(FURL).openConnection);
    FConn.setInstanceFollowRedirects(False);
    FConn.setUseCaches(False);
    FConn.setConnectTimeout(ConnectTimeout);
    FConn.setReadTimeout(ReadTimeout);
    FConn.setRequestMethod(FMethod);
    if FHeaders <> nil then
      for I := 0 to FHeaders.Count - 1 do
      begin
        P := Pos(':', FHeaders[I]);
        if P > 1 then
          FConn.setRequestProperty(Trim(Copy(FHeaders[I], 1, P - 1)), Trim(Copy(FHeaders[I], P + 1, MaxInt)));
      end;
    if FHasBody then
    begin
      FConn.setDoOutput(True);
      FConn.setFixedLengthStreamingMode(Length(FBody));
      Dest := FConn.getOutputStream;
      Dest.write(FBody, 0, Length(FBody));
      Dest.close;
    end;
    FCode := FConn.getResponseCode;
    { Android's client numbers the headers from 0, the status line not among them, and adds its own (X-Android-...) }
    Protocol := 'HTTP/1.1';
    I := 0;
    repeat
      K := FConn.getHeaderFieldKey(I);
      V := FConn.getHeaderField(I);
      if (K = '') and (V = '') then Break;
      if SameText(K, 'X-Android-Selected-Protocol') and SameText(V, 'http/1.0') then Protocol := 'HTTP/1.0';
      if (K <> '') and (Pos('X-ANDROID-', UpperCase(K)) <> 1) then FResponseHeaders.Add(K + ': ' + V);
      Inc(I);
    until False;
    FStatus := Format('%s %d %s', [Protocol, FCode, FConn.getResponseMessage]);
    { an error's body comes on the error stream; a response without a body has none }
    if FCode >= 400 then FIn := FConn.getErrorStream
    else
      try
        FIn := FConn.getInputStream;
      except
        on E: JIOException do FIn := nil;
      end;
  except
    on E: JThrowable do Fail(E);
  end;
end;

function TNetHttp.Execute(const Method, URL: string; Headers: TStrings; const Body: TBytes; HasBody: Boolean): Integer;
begin
  Close;
  FMethod := Method;
  FURL := URL;
  FHeaders := Headers;
  FBody := Body;
  FHasBody := HasBody;
  FCode := 0;
  FStatus := '';
  FError := 0;
  FErrorText := '';
  FResponseHeaders.Clear;
  RunAside(DoExecute);
  FHeaders := nil;
  Result := FError;
end;

procedure TNetHttp.DoRead;
begin
  try
    FChunkLen := FIn.read(FChunk, 0, Length(FChunk));
    if FChunkLen < 0 then FChunkLen := 0;
  except
    on E: JThrowable do
    begin
      Fail(E);
      FChunkLen := -1;
    end;
  end;
end;

function TNetHttp.Read(out Data: TBytes): Integer;
var
  I: Integer;
begin
  SetLength(Data, 0);
  Result := 0;
  if FIn = nil then Exit;
  if Length(FChunk) = 0 then SetLength(FChunk, HttpPartSize);
  RunAside(DoRead);
  Result := FChunkLen;
  if Result <= 0 then Exit;
  SetLength(Data, Result);
  for I := 0 to Result - 1 do Data[I] := FChunk[I];
end;

procedure TNetHttp.Close;
begin
  { disconnect closes the connection's socket, and with it the response's stream }
  FIn := nil;
  if FConn <> nil then FConn.disconnect;
  FConn := nil;
end;

initialization
  { a write from the main thread is the program's own, as on Windows: Android's check for the network on the main
    thread would end the program }
  JStrictMode.setThreadPolicy(JThreadPolicyBuilder.Create.permitAll.build);
end.
