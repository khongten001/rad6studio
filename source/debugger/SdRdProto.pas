{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdRdProto;

{ RAD Studio remote debugger - the protocol between the IDE (TDbgRemoteTarget) and the agent
  (D6RemoteDebugger.exe): TCP, one client at a time.

  A frame is its length (4 bytes) and its bytes. The connection begins with a hello each way:
    client -> agent  'D7RD', version (2)
    agent -> client  'D7RD', version (2), status (1: 0 ready, 1 busy)
  As Delphi 6's Remote Debug Server, the agent asks for no key and the frames are not encrypted:
  whoever reaches its port debugs on that machine with the agent's rights - a trusted network's tool.
  A request: its operation (1), its id (4), its arguments. An answer: the same id, whether it
  succeeded (1), Windows' last error after it (4), whether the agent has a process (1), its results.
  The values are little-endian; a string is its length (4) and its bytes. }

interface

uses
  Windows, SysUtils, Classes, WinSock2, Utf8Mode, SdDbgTarget;

const
  RdDefaultPort = 64711;
  { 2: addresses of 64 bits, the registers and events of either machine (TDbgContext, TDbgDebugEvent) }
  RdVersion = 2;
  RdMaxFrame = 64 * 1024 * 1024;

  { the operations: TDbgTarget's methods, with the agent's Hello }
  rdHello          = 1;
  rdStart          = 2;
  rdAttach         = 3;
  rdWaitEvent      = 4;
  rdContinue       = 5;
  rdProcessEnded   = 6;
  rdDetach         = 7;
  rdEndDebugging   = 8;
  rdRelease        = 9;
  rdReadMem        = 10;
  rdWriteMem       = 11;
  rdWriteCode      = 12;
  rdAllocCode      = 13;
  rdGetContext     = 14;
  rdSetContext     = 15;
  rdSuspend        = 16;
  rdResume         = 17;
  rdBreakIn        = 18;
  rdTerminate      = 19;
  rdHandleFile     = 20;
  rdProcessImage   = 21;
  rdListProcesses  = 22;
  rdKeepOnDetach   = 23;
  { the files a remote Run sends: one's size and hash (SdHash.TextHash) there, one written there }
  rdFileInfo       = 24;
  rdPutFile        = 25;
  rdKeepCall       = 26;
  { the profiler: a program started and sampled by the agent (its 64-bit build: SdRdSampler), the batches of what it
    gathered, the program's memory (the export names), the sampling ended - the program runs on }
  rdProfStart      = 27;
  rdProfTake       = 28;
  rdProfRead       = 29;
  rdProfStop       = 30;

  { the search for agents (Attach to Process | Find): a UDP question to this port, sent as a broadcast through each
    of the machine's addresses; every agent that listens answers it }
  RdFindPort = 64711;

type
  { the protocol's bytes - a frame, a message, a value of Str: byte strings for both compilers }
  TRdBytes = TDbgBytes;

  ERdProto = class(Exception);

  { an agent that answered the search }
  TRdFound = record
    Host: string;          // where it takes connections: the address it listens on, else the one it answered from
    Port: Word;
    Name: string;          // its computer's name
    Windows: string;       // its Windows (SdDiag.WindowsDescription)
    Busy: Boolean;         // a client has it
  end;
  TRdFoundList = array of TRdFound;

  { the profiler's batch (rdProfTake): what the agent's sampler gathered since the batch before }
  TDbgProfileModule = record
    Base: TDbgAddr;
    Size: Cardinal;
    Path: WideString;
  end;
  TDbgProfileStack = record
    Tid: Cardinal;
    Addrs: array of TDbgAddr;          // innermost first, a caller's at its call
  end;
  TDbgProfileBatch = record
    Ended: Boolean;                    // the program ended (the sampling with it)
    Rounds: Cardinal;                  // the rounds so far
    Reads: Cardinal;                   // the readings of the program's modules so far
    Seconds: Double;                   // since the sampling began
    Modules: array of TDbgProfileModule;   // the modules that came
    Gone: array of TDbgAddr;           // the bases of those that went
    Threads: array of Cardinal;        // the threads that came
    Stacks: array of TDbgProfileStack;
    StackCount: Integer;               // the agent's: the stacks in Stacks (it grows by more)
  end;

  { a message as it is written: each value after the ones before, the writer again (RdWriter.Card(A).Str(S).Text) }
  IRdWriter = interface
    function Byte_(B: Byte): IRdWriter;
    function Card(C: Cardinal): IRdWriter;
    function Int64_(V: Int64): IRdWriter;
    function Bool(B: Boolean): IRdWriter;
    function Str(const S: TRdBytes): IRdWriter;
    function WStr(const W: WideString): IRdWriter;
    { a text of this program's code page, as UTF-16: the IDE (UTF-8) and the agent (the system's) read it each in
      its own }
    function Txt(const S: string): IRdWriter;
    { Size bytes as they are; Bytes: their count first, as Str }
    function Raw(const Buf; Size: Integer): IRdWriter;
    function Bytes(const Buf; Size: Integer): IRdWriter;
    function Text: TRdBytes;
  end;

  { a message as it is read: ERdProto when it is shorter than what is read of it }
  IRdReader = interface
    function Byte_: Byte;
    function Card: Cardinal;
    function Int64_: Int64;
    function Bool: Boolean;
    function Str: TRdBytes;
    function WStr: WideString;
    function Txt: string;
    procedure Raw(var Buf; Size: Integer);
    function AtEnd: Boolean;
  end;
  { a connection: the hellos, then the messages both ways }
  TRdChannel = class
  private
    FSocket: TSocket;
    FPeer: string;
  public
    { Size bytes sent or received whole; False when the connection failed }
    function SendAll(const Buf; Size: Integer): Boolean;
    function RecvAll(var Buf; Size: Integer): Boolean;
    constructor Create(ASocket: TSocket);
    destructor Destroy; override;
    procedure Close;
    function SendFrame(const Data: TRdBytes): Boolean;
    function RecvFrame(out Data: TRdBytes): Boolean;
    { the hellos (above): False with Error when the other side is no RAD Studio remote debugger of this
      version, is busy or went away }
    function HandshakeClient(out Error: string): Boolean;
    function HandshakeAgent(Busy: Boolean; out Error: string): Boolean;
    { a message; False when the connection failed }
    function Send(const Msg: TRdBytes): Boolean;
    function Receive(out Msg: TRdBytes): Boolean;
    { the timeout of a receive, ms (0: none) }
    procedure SetReceiveTimeout(Ms: Cardinal);
    property Peer: string read FPeer;
    property Socket: TSocket read FSocket;
  end;

{ 'host', 'host:port' or '[v6 address]:port' split; the port Default when none is given }
procedure RdSplitHost(const Text: string; Default: Word; out Host: string; out Port: Word);
{ a connected socket to Host:Port (IPv4 or IPv6), or Error }
function RdConnect(const Host: string; Port: Word; out S: TSocket; out Error: string): Boolean;
{ a socket that listens on Addr ('' all of this machine's IPv4 addresses) and Port, or Error }
function RdListen(const Addr: string; Port: Word; out S: TSocket; out Error: string): Boolean;
{ a port of Addr no socket uses now, Windows' choice of a free one; 0 when none can be had }
function RdFreePort(const Addr: string): Word;
{ a connection whose other side went away without a word (its machine off the network, asleep) found within
  about 20 s: TCP's keepalive after 10 s of silence, every 2 s }
procedure RdKeepAlive(S: TSocket);
{ Windows' text of a Winsock error }
function RdSocketError(Code: Integer): string;
{ this machine's IPv4 addresses (127.0.0.1 last) }
procedure RdLocalAddresses(List: TStrings);
{ the agents that answer within Wait ms, one per computer and port }
function RdFind(Wait: Cardinal): TRdFoundList;
{ the agent's side of the search: a UDP socket on RdFindPort of Addr ('' every IPv4 address of the machine, else
  the one the agent listens on: an agent of 127.0.0.1 answers this machine alone), shared with the other agents
  of the machine; INVALID_SOCKET when it cannot be had }
function RdFindSocket(const Addr: string): TSocket;
{ a datagram read from S and, when it is the search's question, answered: the agent's address ('' every one),
  port, whether a client has it, its computer's name and Windows }
procedure RdAnswerFind(S: TSocket; const Addr: string; Port: Word; Busy: Boolean; const Name, Windows: string);
{ a new message; a message read }
function RdWriter: IRdWriter;
function RdReader(const Data: TRdBytes): IRdReader;
{ the values both sides send of TDbgTarget's: the machine's processes, a debug event }
procedure RdWriteProcesses(const W: IRdWriter; const List: TDbgProcessList);
function RdReadProcesses(const R: IRdReader): TDbgProcessList;
procedure RdWriteEvent(const W: IRdWriter; const E: TDbgEvent);
procedure RdReadEvent(const R: IRdReader; out E: TDbgEvent);
{ a thread's registers: its parts (ContextFlags), its machine and its native CONTEXT record (ContextToNative,
  ContextFromNative at the other end) }
procedure RdWriteContext(const W: IRdWriter; const Ctx: TDbgContext);
procedure RdReadContext(const R: IRdReader; out Ctx: TDbgContext);
{ a call into the program (TDbgTarget.KeepCallOnDetach) }
procedure RdWriteCall(const W: IRdWriter; const C: TDbgCall);
procedure RdReadCall(const R: IRdReader; out C: TDbgCall);
{ the profiler's batch (StackCount of its stacks written; the one read has as many as it holds) }
procedure RdWriteBatch(const W: IRdWriter; const B: TDbgProfileBatch);
procedure RdReadBatch(const R: IRdReader; out B: TDbgProfileBatch);

{$IFDEF UNICODE}
{ The agent's file calls in a Win64 build (RAD Studio's RTL takes Unicode file names itself), under the names of
  SdFileNames, which the 32-bit build uses: a path as given, whether a file is there, its folders made, its bytes read
  and written }
function UsablePath(const W: WideString): string;
function FileExistsU(const FileName: string): Boolean;
function ForceDirectoriesU(const Dir: string): Boolean;
function ReadFileU(const FileName: string): TRdBytes;
procedure WriteFileU(const FileName: string; const Data: TRdBytes);
{ the user's local application data folder, with its backslash; '' when Windows does not give it }
function LocalAppDataDir: string;
{$ENDIF}

implementation

{$IFDEF UNICODE}
uses
  ShlObj;
{$ENDIF}

const
  Magic = 'D7RD';
  ConnectTimeout = 5000;         // ms an agent has to answer a connection
  FindAsk = 'D7RD?';             // the search's question ...
  FindAnswer = 'D7RD!';          // ... and an agent's answer

var
  SocketsReady: Boolean;
  SocketsLock: TRTLCriticalSection;

procedure InitSockets;
var
  Data: TWSAData;
begin
  if SocketsReady then Exit;
  EnterCriticalSection(SocketsLock);
  try
    if not SocketsReady then SocketsReady := WSAStartup($0202, Data) = 0;
  finally
    LeaveCriticalSection(SocketsLock);
  end;
end;

function RdSocketError(Code: Integer): string;
begin
  Result := SysErrorMessage(Code);
  if Result = '' then Result := Format('socket error %d', [Code]);
end;

procedure RdSplitHost(const Text: string; Default: Word; out Host: string; out Port: Word);
var
  S: string;
  P: Integer;
begin
  S := Trim(Text);
  Port := Default;
  if (S <> '') and (S[1] = '[') then
  begin
    P := Pos(']', S);
    if P = 0 then
    begin
      Host := S;
      Exit;
    end;
    Host := Copy(S, 2, P - 2);
    Delete(S, 1, P);
    if (S <> '') and (S[1] = ':') then Port := StrToIntDef(Copy(S, 2, MaxInt), Default);
    Exit;
  end;
  P := LastDelimiter(':', S);
  { one colon: host:port; more: an IPv6 address without a port }
  if (P > 0) and (Pos(':', S) = P) then
  begin
    Host := Copy(S, 1, P - 1);
    Port := StrToIntDef(Copy(S, P + 1, MaxInt), Default);
  end
  else
    Host := S;
end;

function RdFreePort(const Addr: string): Word;
var
  S: TSocket;
  Error: string;
  SA: TSockAddrIn;
  Len: Integer;
begin
  Result := 0;
  if not RdListen(Addr, 0, S, Error) then Exit;
  Len := SizeOf(SA);
  if getsockname(S, PSockAddr(@SA), Len) = 0 then Result := ntohs(SA.sin_port);
  closesocket(S);
end;

procedure RdKeepAlive(S: TSocket);
var
  KA: TTCPKeepAlive;
  N: DWORD;
begin
  KA.onoff := 1;
  KA.keepalivetime := 10000;
  KA.keepaliveinterval := 2000;
  WSAIoctl(S, SIO_KEEPALIVE_VALS, @KA, SizeOf(KA), nil, 0, N, nil, nil);
end;

{ connected within Timeout ms - a blocking connect waits about 21 s for a machine that does not answer; False:
  WSAGetLastError says why }
function ConnectWithin(S: TSocket; Addr: PSockAddr; Len, Timeout: Integer): Boolean;
var
  On: u_long;
  FDs, Errs: TFDSet;
  TV: TTimeVal;
  Err, ErrLen: Integer;
begin
  On := 1;
  ioctlsocket(S, FIONBIO, On);
  Result := connect(S, Addr, Len) = 0;
  Err := 0;
  if not Result then Err := WSAGetLastError;
  if Err = WSAEWOULDBLOCK then
  begin
    FD_ZERO(FDs);
    FD_SET(S, FDs);
    FD_ZERO(Errs);
    FD_SET(S, Errs);
    TV.tv_sec := Timeout div 1000;
    TV.tv_usec := (Timeout mod 1000) * 1000;
    if select(0, nil, @FDs, @Errs, @TV) > 0 then
    begin
      Err := 0;
      ErrLen := SizeOf(Err);
      if getsockopt(S, SOL_SOCKET, SO_ERROR, PAnsiChar(@Err), ErrLen) <> 0 then Err := WSAGetLastError;
      Result := Err = 0;
    end
    else
      Err := WSAETIMEDOUT;
  end;
  { the call that makes the socket blocking again clears the error }
  On := 0;
  ioctlsocket(S, FIONBIO, On);
  if not Result then WSASetLastError(Err);
end;

procedure NoDelay(S: TSocket);
var
  On: Integer;
begin
  On := 1;
  setsockopt(S, IPPROTO_TCP, TCP_NODELAY, PAnsiChar(@On), SizeOf(On));
end;

function RdConnect(const Host: string; Port: Word; out S: TSocket; out Error: string): Boolean;
var
  Hints: TAddrInfoA;
  Res, A: PAddrInfoA;
  R, Err: Integer;
begin
  Result := False;
  S := INVALID_SOCKET;
  Error := '';
  InitSockets;
  FillChar(Hints, SizeOf(Hints), 0);
  Hints.ai_family := AF_UNSPEC;
  Hints.ai_socktype := SOCK_STREAM;
  Hints.ai_protocol := IPPROTO_TCP;
  Res := nil;
  R := getaddrinfo(PAnsiChar(AnsiString(Host)), PAnsiChar(AnsiString(IntToStr(Port))), @Hints, Res);
  if R <> 0 then
  begin
    Error := Format('%s: %s', [Host, RdSocketError(R)]);
    Exit;
  end;
  try
    Err := 0;
    A := Res;
    while A <> nil do
    begin
      S := socket(A^.ai_family, A^.ai_socktype, A^.ai_protocol);
      if S <> INVALID_SOCKET then
      begin
        if ConnectWithin(S, A^.ai_addr, A^.ai_addrlen, ConnectTimeout) then
        begin
          NoDelay(S);
          RdKeepAlive(S);
          Result := True;
          Exit;
        end;
        Err := WSAGetLastError;
        closesocket(S);
        S := INVALID_SOCKET;
      end
      else
        Err := WSAGetLastError;
      A := A^.ai_next;
    end;
    { the two usual reasons in words of their own: Windows' texts of them are long and say nothing of the agent }
    case Err of
      WSAETIMEDOUT: Error := Format('%s:%d: no answer within %d s', [Host, Port, ConnectTimeout div 1000]);
      WSAECONNREFUSED: Error := Format('%s:%d: no RAD Studio Remote Debugger listens there', [Host, Port]);
    else
      Error := Format('%s:%d: %s', [Host, Port, RdSocketError(Err)]);
    end;
  finally
    freeaddrinfo(Res);
  end;
end;

procedure RdLocalAddresses(List: TStrings);
var
  Name: array[0..255] of AnsiChar;
  Hints: TAddrInfoA;
  Res, A: PAddrInfoA;
  S: string;
begin
  List.Clear;
  InitSockets;
  if gethostname(Name, SizeOf(Name)) = 0 then
  begin
    FillChar(Hints, SizeOf(Hints), 0);
    Hints.ai_family := AF_INET;
    Res := nil;
    if getaddrinfo(Name, nil, @Hints, Res) = 0 then
    try
      A := Res;
      while A <> nil do
      begin
        S := string(AnsiString(inet_ntoa(PSockAddrIn(A^.ai_addr)^.sin_addr)));
        if (S <> '127.0.0.1') and (List.IndexOf(S) < 0) then List.Add(S);
        A := A^.ai_next;
      end;
    finally
      freeaddrinfo(Res);
    end;
  end;
  List.Add('127.0.0.1');
end;

{ Addr and Port as a socket's address: '' every IPv4 address of the machine; False when Addr is no IPv4 address
  (inet_addr, not inet_pton: Windows XP has no inet_pton) }
function IPv4Address(const Addr: string; Port: Word; out SA: TSockAddrIn): Boolean;
begin
  FillChar(SA, SizeOf(SA), 0);
  SA.sin_family := AF_INET;
  SA.sin_port := htons(Port);
  if Addr = '' then SA.sin_addr.S_addr := INADDR_ANY
  else SA.sin_addr.S_addr := inet_addr(PAnsiChar(AnsiString(Addr)));
  Result := (Addr = '') or ((SA.sin_addr.S_addr <> INADDR_NONE) and (Pos('.', Addr) > 0));
end;

function RdListen(const Addr: string; Port: Word; out S: TSocket; out Error: string): Boolean;
var
  SA: TSockAddrIn;
  On: Integer;
begin
  Result := False;
  Error := '';
  InitSockets;
  S := socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  if S = INVALID_SOCKET then
  begin
    Error := RdSocketError(WSAGetLastError);
    Exit;
  end;
  { no other program may take the port while the agent has it }
  On := 1;
  setsockopt(S, SOL_SOCKET, SO_EXCLUSIVEADDRUSE, PAnsiChar(@On), SizeOf(On));
  if not IPv4Address(Addr, Port, SA) then
  begin
    Error := Format('%s is not an IPv4 address', [Addr]);
    closesocket(S);
    S := INVALID_SOCKET;
    Exit;
  end;
  if (bind(S, @SA, SizeOf(SA)) <> 0) or (listen(S, 4) <> 0) then
  begin
    Error := Format('port %d: %s', [Port, RdSocketError(WSAGetLastError)]);
    closesocket(S);
    S := INVALID_SOCKET;
    Exit;
  end;
  Result := True;
end;

type
  TRdWriter = class(TInterfacedObject, IRdWriter)
  private
    FData: TRdBytes;
    FLen: Integer;
    function Put(const Buf; Size: Integer): IRdWriter;
  public
    function Byte_(B: Byte): IRdWriter;
    function Card(C: Cardinal): IRdWriter;
    function Int64_(V: Int64): IRdWriter;
    function Bool(B: Boolean): IRdWriter;
    function Str(const S: TRdBytes): IRdWriter;
    function WStr(const W: WideString): IRdWriter;
    function Txt(const S: string): IRdWriter;
    function Raw(const Buf; Size: Integer): IRdWriter;
    function Bytes(const Buf; Size: Integer): IRdWriter;
    function Text: TRdBytes;
  end;

  TRdReader = class(TInterfacedObject, IRdReader)
  private
    FData: TRdBytes;
    FPos: Integer;
    procedure Get(var Buf; Size: Integer);
    { the count of a string's units of Size bytes, checked against what is left }
    function Count(Size: Integer): Cardinal;
  public
    constructor Create(const Data: TRdBytes);
    function Byte_: Byte;
    function Card: Cardinal;
    function Int64_: Int64;
    function Bool: Boolean;
    function Str: TRdBytes;
    function WStr: WideString;
    function Txt: string;
    procedure Raw(var Buf; Size: Integer);
    function AtEnd: Boolean;
  end;

function RdWriter: IRdWriter;
begin
  Result := TRdWriter.Create;
end;

function RdReader(const Data: TRdBytes): IRdReader;
begin
  Result := TRdReader.Create(Data);
end;

procedure RdWriteProcesses(const W: IRdWriter; const List: TDbgProcessList);
var
  I: Integer;
begin
  W.Card(Length(List));
  for I := 0 to High(List) do
    with List[I] do W.Card(Pid).Txt(Name).WStr(Path).WStr(Title).Bool(Is32Bit).Bool(IsOwn).Bool(IsSystem);
end;

function RdReadProcesses(const R: IRdReader): TDbgProcessList;
var
  I: Integer;
begin
  SetLength(Result, R.Card);
  for I := 0 to High(Result) do
    with Result[I] do
    begin
      Pid := R.Card;
      Name := R.Txt;
      Path := R.WStr;
      Title := R.WStr;
      Is32Bit := R.Bool;
      IsOwn := R.Bool;
      IsSystem := R.Bool;
    end;
end;

function RdFindSocket(const Addr: string): TSocket;
var
  SA: TSockAddrIn;
  On: Integer;
  Off: BOOL;
  N: DWORD;
begin
  InitSockets;
  Result := socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
  if Result = INVALID_SOCKET then Exit;
  On := 1;
  setsockopt(Result, SOL_SOCKET, SO_REUSEADDR, PAnsiChar(@On), SizeOf(On));
  if not IPv4Address(Addr, RdFindPort, SA) or (bind(Result, @SA, SizeOf(SA)) <> 0) then
  begin
    closesocket(Result);
    Result := INVALID_SOCKET;
    Exit;
  end;
  { an answer to a search that has gone (its sockets closed) comes back as "port unreachable", which Windows would
    give the next receive as an error }
  Off := False;
  WSAIoctl(Result, SIO_UDP_CONNRESET, @Off, SizeOf(Off), nil, 0, N, nil, nil);
end;

procedure RdAnswerFind(S: TSocket; const Addr: string; Port: Word; Busy: Boolean; const Name, Windows: string);
var
  Buf: array[0..511] of AnsiChar;
  From: TSockAddrIn;
  FromLen, N: Integer;
  Msg, Reply: TRdBytes;
  R: IRdReader;
begin
  FromLen := SizeOf(From);
  N := recvfrom(S, Buf, SizeOf(Buf), 0, @From, @FromLen);
  if N <= 0 then Exit;
  SetString(Msg, Buf, N);
  try
    R := RdReader(Msg);
    if (R.Str <> FindAsk) or (R.Card <> RdVersion) then Exit;
  except
    on ERdProto do Exit;
  end;
  Reply := RdWriter.Str(FindAnswer).Card(RdVersion).Txt(Addr).Card(Port).Bool(Busy).Txt(Name).Txt(Windows).Text;
  sendto(S, PAnsiChar(Reply)^, Length(Reply), 0, @From, FromLen);
end;

{ the question goes out through each of the machine's addresses - a broadcast on its network, the loopback address
  for this machine's own agents -, and the answers are read from those sockets until Wait ms have gone }
function RdFind(Wait: Cardinal): TRdFoundList;
var
  Addrs: TStringList;
  Socks: array of TSocket;
  S: TSocket;
  SA, From: TSockAddrIn;
  On, I, J, N, FromLen: Integer;
  Ask, Msg: TRdBytes;
  Addr: string;
  FDs: TFDSet;
  TV: TTimeVal;
  Start, Gone: Cardinal;
  Buf: array[0..1023] of AnsiChar;
  R: IRdReader;
  F: TRdFound;
  Known: Boolean;
begin
  Result := nil;
  InitSockets;
  Ask := RdWriter.Str(FindAsk).Card(RdVersion).Text;
  Addrs := TStringList.Create;
  try
    RdLocalAddresses(Addrs);
    for I := 0 to Addrs.Count - 1 do
    begin
      S := socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
      if S = INVALID_SOCKET then Continue;
      On := 1;
      setsockopt(S, SOL_SOCKET, SO_BROADCAST, PAnsiChar(@On), SizeOf(On));
      if not IPv4Address(Addrs[I], 0, SA) or (bind(S, @SA, SizeOf(SA)) <> 0) then
      begin
        closesocket(S);
        Continue;
      end;
      { this machine's own agents through the loopback address, the network's through a broadcast }
      if Addrs[I] <> '127.0.0.1' then SA.sin_addr.S_addr := INADDR_BROADCAST;
      SA.sin_port := htons(RdFindPort);
      sendto(S, PAnsiChar(Ask)^, Length(Ask), 0, @SA, SizeOf(SA));
      N := Length(Socks);
      SetLength(Socks, N + 1);
      Socks[N] := S;
    end;
  finally
    Addrs.Free;
  end;
  try
    Start := GetTickCount;
    while Length(Socks) > 0 do
    begin
      Gone := GetTickCount - Start;
      if Gone >= Wait then Break;
      FD_ZERO(FDs);
      for I := 0 to High(Socks) do FD_SET(Socks[I], FDs);
      TV.tv_sec := (Wait - Gone) div 1000;
      TV.tv_usec := ((Wait - Gone) mod 1000) * 1000;
      if select(0, @FDs, nil, nil, @TV) <= 0 then Continue;
      for I := 0 to High(Socks) do
      begin
        if not FD_ISSET(Socks[I], FDs) then Continue;
        FromLen := SizeOf(From);
        N := recvfrom(Socks[I], Buf, SizeOf(Buf), 0, @From, @FromLen);
        if N <= 0 then Continue;
        SetString(Msg, Buf, N);
        try
          R := RdReader(Msg);
          if (R.Str <> FindAnswer) or (R.Card <> RdVersion) then Continue;
          Addr := R.Txt;
          F.Port := R.Card;
          F.Busy := R.Bool;
          F.Name := R.Txt;
          F.Windows := R.Txt;
        except
          on ERdProto do Continue;
        end;
        if Addr <> '' then F.Host := Addr else F.Host := string(AnsiString(inet_ntoa(From.sin_addr)));
        { an agent that answers through several networks of this machine counts once }
        Known := False;
        for J := 0 to High(Result) do
          if SameText(Result[J].Name, F.Name) and (Result[J].Port = F.Port) then Known := True;
        if Known then Continue;
        J := Length(Result);
        SetLength(Result, J + 1);
        Result[J] := F;
      end;
    end;
  finally
    for I := 0 to High(Socks) do closesocket(Socks[I]);
  end;
end;

{ every field of the event, whichever its kind: the same layout for both compilers }
procedure RdWriteEvent(const W: IRdWriter; const E: TDbgEvent);
var
  I: Integer;
begin
  with E.DE do
  begin
    W.Card(dwDebugEventCode).Card(dwProcessId).Card(dwThreadId);
    with Exception.ExceptionRecord do
    begin
      W.Card(ExceptionCode).Card(ExceptionFlags).Int64_(ExceptionAddress).Card(NumberParameters);
      for I := 0 to High(ExceptionInformation) do W.Int64_(ExceptionInformation[I]);
    end;
    W.Card(Exception.dwFirstChance);
    W.Int64_(CreateThread.lpThreadLocalBase).Int64_(CreateThread.lpStartAddress);
    W.Int64_(CreateProcessInfo.lpBaseOfImage).Int64_(CreateProcessInfo.lpThreadLocalBase).
      Int64_(CreateProcessInfo.lpStartAddress);
    W.Card(ExitThread.dwExitCode).Card(ExitProcess.dwExitCode);
    W.Int64_(LoadDll.lpBaseOfDll).Int64_(LoadDll.lpImageName).Card(LoadDll.fUnicode).Int64_(UnloadDll.lpBaseOfDll);
    W.Int64_(DebugString.lpDebugStringData).Card(DebugString.fUnicode).Card(DebugString.nDebugStringLength);
    W.Card(RipInfo.dwError).Card(RipInfo.dwType);
  end;
  W.WStr(E.FilePath).Str(E.Text);
end;

procedure RdReadEvent(const R: IRdReader; out E: TDbgEvent);
var
  I: Integer;
begin
  FillChar(E.DE, SizeOf(E.DE), 0);
  with E.DE do
  begin
    dwDebugEventCode := R.Card;
    dwProcessId := R.Card;
    dwThreadId := R.Card;
    with Exception.ExceptionRecord do
    begin
      ExceptionCode := R.Card;
      ExceptionFlags := R.Card;
      ExceptionAddress := R.Int64_;
      NumberParameters := R.Card;
      for I := 0 to High(ExceptionInformation) do ExceptionInformation[I] := R.Int64_;
    end;
    Exception.dwFirstChance := R.Card;
    CreateThread.lpThreadLocalBase := R.Int64_;
    CreateThread.lpStartAddress := R.Int64_;
    CreateProcessInfo.lpBaseOfImage := R.Int64_;
    CreateProcessInfo.lpThreadLocalBase := R.Int64_;
    CreateProcessInfo.lpStartAddress := R.Int64_;
    ExitThread.dwExitCode := R.Card;
    ExitProcess.dwExitCode := R.Card;
    LoadDll.lpBaseOfDll := R.Int64_;
    LoadDll.lpImageName := R.Int64_;
    LoadDll.fUnicode := R.Card;
    UnloadDll.lpBaseOfDll := R.Int64_;
    DebugString.lpDebugStringData := R.Int64_;
    DebugString.fUnicode := R.Card;
    DebugString.nDebugStringLength := R.Card;
    RipInfo.dwError := R.Card;
    RipInfo.dwType := R.Card;
  end;
  E.FilePath := R.WStr;
  E.Text := R.Str;
end;

procedure RdWriteContext(const W: IRdWriter; const Ctx: TDbgContext);
var
  C: TDbgContext;
begin
  C := Ctx;
  ContextToNative(C);
  W.Card(C.ContextFlags).Bool(C.Is64).Bytes(C.Native, NativeContextSize(C));
end;

procedure RdReadContext(const R: IRdReader; out Ctx: TDbgContext);
var
  Flags: Cardinal;
  S: TRdBytes;
  N: Integer;
begin
  FillChar(Ctx, SizeOf(Ctx), 0);
  Flags := R.Card;
  Ctx.Is64 := R.Bool;
  S := R.Str;
  N := Length(S);
  if N > NativeContextSize(Ctx) then N := NativeContextSize(Ctx);
  if N > 0 then Move(S[1], Ctx.Native[0], N);
  ContextFromNative(Ctx);
  Ctx.ContextFlags := Flags;
end;

procedure RdWriteCall(const W: IRdWriter; const C: TDbgCall);
begin
  W.Card(C.Tid).Int64_(C.Ret).Int64_(C.Handler).Int64_(C.TLB).Int64_(C.SEH);
  RdWriteContext(W, C.Ctx);
end;

procedure RdReadCall(const R: IRdReader; out C: TDbgCall);
begin
  C.Tid := R.Card;
  C.Ret := R.Int64_;
  C.Handler := R.Int64_;
  C.TLB := R.Int64_;
  C.SEH := R.Int64_;
  RdReadContext(R, C.Ctx);
end;

procedure RdWriteBatch(const W: IRdWriter; const B: TDbgProfileBatch);
var
  I, K: Integer;
begin
  W.Bool(B.Ended).Card(B.Rounds).Card(B.Reads).Int64_(Round(B.Seconds * 1000000));
  W.Card(Length(B.Modules));
  for I := 0 to High(B.Modules) do W.Int64_(B.Modules[I].Base).Card(B.Modules[I].Size).WStr(B.Modules[I].Path);
  W.Card(Length(B.Gone));
  for I := 0 to High(B.Gone) do W.Int64_(B.Gone[I]);
  W.Card(Length(B.Threads));
  for I := 0 to High(B.Threads) do W.Card(B.Threads[I]);
  W.Card(B.StackCount);
  for I := 0 to B.StackCount - 1 do
  begin
    W.Card(B.Stacks[I].Tid).Card(Length(B.Stacks[I].Addrs));
    for K := 0 to High(B.Stacks[I].Addrs) do W.Int64_(B.Stacks[I].Addrs[K]);
  end;
end;

procedure RdReadBatch(const R: IRdReader; out B: TDbgProfileBatch);
var
  I, K: Integer;
begin
  B.Ended := R.Bool;
  B.Rounds := R.Card;
  B.Reads := R.Card;
  B.Seconds := R.Int64_ / 1000000;
  SetLength(B.Modules, R.Card);
  for I := 0 to High(B.Modules) do
  begin
    B.Modules[I].Base := R.Int64_;
    B.Modules[I].Size := R.Card;
    B.Modules[I].Path := R.WStr;
  end;
  SetLength(B.Gone, R.Card);
  for I := 0 to High(B.Gone) do B.Gone[I] := R.Int64_;
  SetLength(B.Threads, R.Card);
  for I := 0 to High(B.Threads) do B.Threads[I] := R.Card;
  B.StackCount := R.Card;
  SetLength(B.Stacks, B.StackCount);
  for I := 0 to B.StackCount - 1 do
  begin
    B.Stacks[I].Tid := R.Card;
    SetLength(B.Stacks[I].Addrs, R.Card);
    for K := 0 to High(B.Stacks[I].Addrs) do B.Stacks[I].Addrs[K] := R.Int64_;
  end;
end;

{ ---------------------------------------------------------------- TRdWriter }

function TRdWriter.Put(const Buf; Size: Integer): IRdWriter;
begin
  if Size > 0 then
  begin
    if FLen + Size > Length(FData) then SetLength(FData, (FLen + Size) * 2 + 64);
    Move(Buf, FData[FLen + 1], Size);
    Inc(FLen, Size);
  end;
  Result := Self;
end;

function TRdWriter.Byte_(B: Byte): IRdWriter;
begin
  Result := Put(B, 1);
end;

function TRdWriter.Card(C: Cardinal): IRdWriter;
begin
  Result := Put(C, 4);
end;

function TRdWriter.Int64_(V: Int64): IRdWriter;
begin
  Result := Put(V, 8);
end;

function TRdWriter.Bool(B: Boolean): IRdWriter;
begin
  Result := Byte_(Ord(B));
end;

function TRdWriter.Bytes(const Buf; Size: Integer): IRdWriter;
begin
  if Size < 0 then Size := 0;
  Card(Size);
  Result := Put(Buf, Size);
end;

function TRdWriter.Str(const S: TRdBytes): IRdWriter;
begin
  Result := Bytes(PAnsiChar(S)^, Length(S));
end;

function TRdWriter.WStr(const W: WideString): IRdWriter;
begin
  Card(Length(W));
  Result := Put(PWideChar(W)^, Length(W) * SizeOf(WideChar));
end;

function TRdWriter.Txt(const S: string): IRdWriter;
begin
  Result := WStr({$IFDEF UNICODE}S{$ELSE}CodePageToWide(S, CP_ACP){$ENDIF});
end;

function TRdWriter.Raw(const Buf; Size: Integer): IRdWriter;
begin
  Result := Put(Buf, Size);
end;

function TRdWriter.Text: TRdBytes;
begin
  Result := Copy(FData, 1, FLen);
end;

{ ---------------------------------------------------------------- TRdReader }

constructor TRdReader.Create(const Data: TRdBytes);
begin
  inherited Create;
  FData := Data;
  FPos := 1;
end;

procedure TRdReader.Get(var Buf; Size: Integer);
begin
  if Size <= 0 then Exit;
  if FPos + Size - 1 > Length(FData) then raise ERdProto.Create('a message ended too early');
  Move(FData[FPos], Buf, Size);
  Inc(FPos, Size);
end;

function TRdReader.Count(Size: Integer): Cardinal;
begin
  Result := Card;
  if Result > Cardinal(Length(FData) - FPos + 1) div Cardinal(Size) then
    raise ERdProto.Create('a message ended too early');
end;

function TRdReader.Byte_: Byte;
begin
  Get(Result, 1);
end;

function TRdReader.Card: Cardinal;
begin
  Get(Result, 4);
end;

function TRdReader.Int64_: Int64;
begin
  Get(Result, 8);
end;

function TRdReader.Bool: Boolean;
begin
  Result := Byte_ <> 0;
end;

function TRdReader.Str: TRdBytes;
begin
  SetLength(Result, Count(1));
  if Result <> '' then Get(Result[1], Length(Result));
end;

function TRdReader.WStr: WideString;
begin
  SetLength(Result, Count(SizeOf(WideChar)));
  if Result <> '' then Get(Result[1], Length(Result) * SizeOf(WideChar));
end;

function TRdReader.Txt: string;
begin
  Result := {$IFDEF UNICODE}WStr{$ELSE}WideToCodePage(WStr, CP_ACP){$ENDIF};
end;

procedure TRdReader.Raw(var Buf; Size: Integer);
begin
  Get(Buf, Size);
end;

function TRdReader.AtEnd: Boolean;
begin
  Result := FPos > Length(FData);
end;
{ ---------------------------------------------------------------- TRdChannel }

constructor TRdChannel.Create(ASocket: TSocket);
var
  SA: array[0..127] of Byte;
  Len: Integer;
  Host: array[0..NI_MAXHOST] of AnsiChar;
begin
  inherited Create;
  FSocket := ASocket;
  Len := SizeOf(SA);
  if getpeername(FSocket, PSockAddr(@SA), Len) = 0 then
  begin
    FillChar(Host, SizeOf(Host), 0);
    if getnameinfo(PSockAddr(@SA), Len, Host, SizeOf(Host), nil, 0, NI_NUMERICHOST) = 0 then FPeer := string(AnsiString(PAnsiChar(@Host[0])));
  end;
end;

destructor TRdChannel.Destroy;
begin
  Close;
  inherited Destroy;
end;

{ once, whichever thread comes first (the agent's session and its Stop): the socket taken from the field in one
  step, so that a handle another accept got meanwhile is never closed }
procedure TRdChannel.Close;
var
  S: TSocket;
begin
{$IFDEF CPUX64}
  S := TSocket(InterlockedExchangePointer(Pointer(FSocket), Pointer(INVALID_SOCKET)));
{$ELSE}
  S := TSocket(InterlockedExchange(Integer(FSocket), Integer(INVALID_SOCKET)));
{$ENDIF}
  if S <> INVALID_SOCKET then
  begin
    shutdown(S, SD_BOTH);
    closesocket(S);
  end;
end;

procedure TRdChannel.SetReceiveTimeout(Ms: Cardinal);
begin
  setsockopt(FSocket, SOL_SOCKET, SO_RCVTIMEO, PAnsiChar(@Ms), SizeOf(Ms));
end;

function TRdChannel.SendAll(const Buf; Size: Integer): Boolean;
var
  P: PAnsiChar;
  N: Integer;
begin
  Result := False;
  P := @Buf;
  while Size > 0 do
  begin
    N := WinSock2.send(FSocket, P^, Size, 0);
    if N <= 0 then Exit;
    Inc(P, N);
    Dec(Size, N);
  end;
  Result := True;
end;

function TRdChannel.RecvAll(var Buf; Size: Integer): Boolean;
var
  P: PAnsiChar;
  N: Integer;
begin
  Result := False;
  P := @Buf;
  while Size > 0 do
  begin
    N := recv(FSocket, P^, Size, 0);
    if N <= 0 then Exit;
    Inc(P, N);
    Dec(Size, N);
  end;
  Result := True;
end;

function TRdChannel.SendFrame(const Data: TRdBytes): Boolean;
var
  Buf: TRdBytes;
  Len: Cardinal;
begin
  Result := False;
  if FSocket = INVALID_SOCKET then Exit;
  Len := Length(Data);
  SetLength(Buf, 4 + Len);
  Move(Len, Buf[1], 4);
  if Len > 0 then Move(Data[1], Buf[5], Len);
  Result := SendAll(Buf[1], Length(Buf));
end;

function TRdChannel.RecvFrame(out Data: TRdBytes): Boolean;
var
  Len: Cardinal;
begin
  Result := False;
  Data := '';
  if (FSocket = INVALID_SOCKET) or not RecvAll(Len, 4) or (Len > RdMaxFrame) then Exit;
  SetLength(Data, Len);
  Result := (Len = 0) or RecvAll(Data[1], Len);
end;

function Hello(Status: Integer): TRdBytes;
var
  V: Word;
  W: IRdWriter;
begin
  V := RdVersion;
  W := RdWriter.Raw(PAnsiChar(Magic)^, 4).Raw(V, 2);
  if Status >= 0 then W.Byte_(Status);
  Result := W.Text;
end;

function TRdChannel.HandshakeClient(out Error: string): Boolean;
var
  F: TRdBytes;
  V: Word;
begin
  Result := False;
  Error := '';
  if not SendFrame(Hello(-1)) or not RecvFrame(F) then
  begin
    Error := 'the agent did not answer';
    Exit;
  end;
  if (Length(F) <> 4 + 2 + 1) or (Copy(F, 1, 4) <> Magic) then
  begin
    Error := 'the other side is not a RAD Studio remote debugger of this version';
    Exit;
  end;
  Move(F[5], V, 2);
  if V <> RdVersion then
  begin
    Error := Format('the agent speaks version %d of the protocol, RAD Studio version %d', [V, RdVersion]);
    Exit;
  end;
  if F[7] <> #0 then
  begin
    Error := 'the agent is debugging for another client';
    Exit;
  end;
  Result := True;
end;

function TRdChannel.HandshakeAgent(Busy: Boolean; out Error: string): Boolean;
var
  F: TRdBytes;
  V: Word;
begin
  Result := False;
  Error := '';
  if not RecvFrame(F) or (Length(F) <> 4 + 2) or (Copy(F, 1, 4) <> Magic) then
  begin
    Error := 'not a RAD Studio client of this version';
    Exit;
  end;
  Move(F[5], V, 2);
  if not SendFrame(Hello(Ord(Busy))) then
  begin
    Error := 'the client went away';
    Exit;
  end;
  if Busy then
  begin
    Error := 'busy with another client';
    Exit;
  end;
  if V <> RdVersion then
  begin
    Error := Format('the client speaks version %d of the protocol', [V]);
    Exit;
  end;
  Result := True;
end;

function TRdChannel.Send(const Msg: TRdBytes): Boolean;
begin
  Result := SendFrame(Msg);
end;

function TRdChannel.Receive(out Msg: TRdBytes): Boolean;
begin
  Result := RecvFrame(Msg);
end;
{$IFDEF UNICODE}
function UsablePath(const W: WideString): string;
begin
  Result := W;
end;

function FileExistsU(const FileName: string): Boolean;
begin
  Result := FileExists(FileName);
end;

function ForceDirectoriesU(const Dir: string): Boolean;
begin
  Result := ForceDirectories(Dir);
end;

function ReadFileU(const FileName: string): TRdBytes;
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, F.Size);
    if Result <> '' then F.ReadBuffer(Result[1], Length(Result));
  finally
    F.Free;
  end;
end;

procedure WriteFileU(const FileName: string; const Data: TRdBytes);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    if Data <> '' then F.WriteBuffer(Data[1], Length(Data));
  finally
    F.Free;
  end;
end;

function LocalAppDataDir: string;
var
  Buf: array[0..MAX_PATH] of Char;
begin
  if SHGetFolderPath(0, CSIDL_LOCAL_APPDATA, 0, 0, Buf) = S_OK then
    Result := IncludeTrailingPathDelimiter(Buf)
  else
    Result := '';
end;
{$ENDIF}

initialization
  InitializeCriticalSection(SocketsLock);
finalization
  if SocketsReady then WSACleanup;
  DeleteCriticalSection(SocketsLock);
end.
