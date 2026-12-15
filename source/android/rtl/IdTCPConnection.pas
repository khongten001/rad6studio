{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit IdTCPConnection;

{ D6 Studio - Indy 9's TCP connection for Android programs, on AndroidNet: blocking reads and writes as Indy's - a
  read on the main thread waits with the screen going on -, the bytes that came kept in InputBuffer; text in UTF-8,
  integers in the network's byte order; TLS when the IOHandler is a TIdSSLIOHandlerSocket. Not there: intercepts, I/O
  handlers of a program's own, the write buffer, RFC replies and commands (SendCmd, GetResponse). }

interface

uses
  SysUtils, Classes, IdComponent, IdException, IdGlobal, IdStack, IdSocketHandle, IdIOHandler, IdIOHandlerSocket,
  AndroidNet;

const
  GRecvBufferSizeDefault = 32 * 1024;
  GSendBufferSizeDefault = 32 * 1024;
  IdMaxLineLengthDefault = 16 * 1024;

type
  EIdTCPConnectionError = class(EIdException);
  EIdNotConnected = class(EIdTCPConnectionError);
  EIdNoDataToRead = class(EIdTCPConnectionError);
  EIdFileNotFound = class(EIdTCPConnectionError);
  EIdReadLnMaxLineLengthExceeded = class(EIdException);

  TIdTCPConnection = class;

  { the bytes that came and wait to be read }
  TIdManagedBuffer = class
  private
    FConnection: TIdTCPConnection;
    function GetSize: Integer;
  public
    procedure Clear;
    { the first AByteCount bytes as text, taken }
    function Extract(const AByteCount: Integer): string;
    property Size: Integer read GetSize;
  end;

  TIdTCPConnection = class(TIdComponent)
  private
    FNet: TNetSocket;
    FOpen: Boolean;                // connected, until Disconnect or the end is found
    FClosedGracefully, FReadLnSplit, FReadLnTimedOut, FASCIIFilter: Boolean;
    FInputBuffer: TIdManagedBuffer;
    FSocket: TIdIOHandlerSocket;   // the handler when IOHandler is none of the socket's
    FIOHandler: TIdIOHandler;
    FMaxLineAction: TIdMaxLineAction;
    FMaxLineLength, FReadTimeout, FRecvBufferSize, FSendBufferSize: Integer;
    FOnDisconnected: TNotifyEvent;
    function GetSocket: TIdIOHandlerSocket;
    { Count bytes, waited for }
    function TakeBytes(Count: Integer): TBytes;
    procedure SendBytes(const B: TBytes);
    function Buffered: Integer;
  protected
    { the connection's socket from now on: Connect's to AHost, a server's accepted one (AHost '') }
    procedure AttachSocket(ANet: TNetSocket; const AHost: string = '');
    procedure DoOnDisconnected; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { what comes until the connection ends }
    function AllData: string; virtual;
    { the lines up to ADelim's line into ADest; AIsRFCMessage: a line's doubled dot made one }
    procedure Capture(ADest: TStrings; const ADelim: string = '.'; const AIsRFCMessage: Boolean = True);
    procedure CheckForDisconnect(const ARaiseExceptionIfDisconnected: Boolean = True;
      const AIgnoreBuffer: Boolean = False); virtual;
    procedure CheckForGracefulDisconnect(const ARaiseExceptionIfDisconnected: Boolean = True); virtual;
    function Connected: Boolean; virtual;
    function CurrentReadBuffer: string;
    procedure Disconnect; virtual;
    { the socket closed - what waits on it returns -, the connection not told }
    procedure DisconnectSocket; virtual;
    procedure ReadBuffer(var ABuffer; const AByteCount: Integer);
    function ReadCardinal(const AConvert: Boolean = True): Cardinal;
    function ReadChar: Char;
    { waits up to ATimeout milliseconds for bytes and keeps them in InputBuffer: how many, -1 none in time }
    function ReadFromStack(const ARaiseExceptionIfDisconnected: Boolean = True; ATimeout: Integer = IdTimeoutDefault;
      const ARaiseExceptionOnTimeout: Boolean = True): Integer; virtual;
    function ReadInteger(const AConvert: Boolean = True): Integer;
    { a line up to ATerminator (LF: a CR before it dropped too); '' and ReadLnTimedOut when ATimeout ran out }
    function ReadLn(ATerminator: string = LF; const ATimeout: Integer = IdTimeoutDefault;
      AMaxLineLength: Integer = -1): string; virtual;
    function ReadLnWait(AFailCount: Integer = MaxInt): string;
    function ReadSmallInt(const AConvert: Boolean = True): SmallInt;
    { AByteCount bytes into AStream (-1: the count is read first), or all until the connection ends }
    procedure ReadStream(AStream: TStream; AByteCount: Integer = -1; const AReadUntilDisconnect: Boolean = False);
    function ReadString(const ABytes: Integer): string;
    procedure ReadStrings(var AValue: TStrings; AReadLinesCount: Integer = -1);
    function WaitFor(const AString: string): string;
    procedure Write(const AOut: string); virtual;
    procedure WriteBuffer(const ABuffer; AByteCount: Integer; const AWriteNow: Boolean = False);
    procedure WriteCardinal(AValue: Cardinal; const AConvert: Boolean = True);
    procedure WriteHeader(AHeader: TStrings);
    procedure WriteInteger(AValue: Integer; const AConvert: Boolean = True);
    procedure WriteLn(const AOut: string = ''); virtual;
    procedure WriteSmallInt(AValue: SmallInt; const AConvert: Boolean = True);
    procedure WriteStream(AStream: TStream; const AAll: Boolean = True; const AWriteByteCount: Boolean = False;
      const ASize: Integer = 0); virtual;
    procedure WriteStrings(AValue: TStrings; const AWriteLinesCount: Boolean = False);
    function WriteFile(const AFile: string; const AEnableTransferFile: Boolean = False): Cardinal; virtual;
    property ClosedGracefully: Boolean read FClosedGracefully;
    property InputBuffer: TIdManagedBuffer read FInputBuffer;
    property ReadLnSplit: Boolean read FReadLnSplit;
    property ReadLnTimedOut: Boolean read FReadLnTimedOut;
    property Socket: TIdIOHandlerSocket read GetSocket;
    property IOHandler: TIdIOHandler read FIOHandler write FIOHandler;
    property ASCIIFilter: Boolean read FASCIIFilter write FASCIIFilter;
    property MaxLineLength: Integer read FMaxLineLength write FMaxLineLength;
    property MaxLineAction: TIdMaxLineAction read FMaxLineAction write FMaxLineAction;
    property ReadTimeout: Integer read FReadTimeout write FReadTimeout;
    property RecvBufferSize: Integer read FRecvBufferSize write FRecvBufferSize;
    property SendBufferSize: Integer read FSendBufferSize write FSendBufferSize;
    property OnDisconnected: TNotifyEvent read FOnDisconnected write FOnDisconnected;
  end;

const
  RSConnectionClosedGracefully = 'Connection Closed Gracefully.';
  RSNotConnected = 'Not Connected';
  RSReadTimeout = 'Read Timeout';
  RSReadLnMaxLineLengthExceeded = 'Max line length exceeded.';
  RSClosedSocket = 'Disconnected.';

implementation

{ ---- TIdManagedBuffer ---- }

function TIdManagedBuffer.GetSize: Integer;
begin
  Result := FConnection.Buffered;
end;

procedure TIdManagedBuffer.Clear;
begin
  if FConnection.FNet <> nil then FConnection.FNet.Take(FConnection.FNet.Count);
end;

function TIdManagedBuffer.Extract(const AByteCount: Integer): string;
var
  B: TBytes;
begin
  Result := '';
  if FConnection.FNet = nil then Exit;
  B := FConnection.FNet.Take(AByteCount);
  Result := Utf8ToStr(B, 0, Length(B));
end;

{ ---- TIdTCPConnection ---- }

constructor TIdTCPConnection.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FInputBuffer := TIdManagedBuffer.Create;
  FInputBuffer.FConnection := Self;
  FSocket := TIdIOHandlerSocket.Create(nil);
  FMaxLineLength := IdMaxLineLengthDefault;
  FRecvBufferSize := GRecvBufferSizeDefault;
  FSendBufferSize := GSendBufferSizeDefault;
end;

destructor TIdTCPConnection.Destroy;
begin
  if FNet <> nil then FNet.Close;
  FSocket.Free;
  inherited Destroy;
end;

function TIdTCPConnection.Buffered: Integer;
begin
  if FNet = nil then Result := 0 else Result := FNet.Count;
end;

function TIdTCPConnection.GetSocket: TIdIOHandlerSocket;
begin
  if FIOHandler is TIdIOHandlerSocket then Result := TIdIOHandlerSocket(FIOHandler) else Result := FSocket;
end;

procedure TIdTCPConnection.AttachSocket(ANet: TNetSocket; const AHost: string);
begin
  { an SSL handler's TLS starts here: a failed negotiation leaves the connection closed }
  try
    Socket.Opened(ANet, AHost);
  except
    ANet.Close;
    raise;
  end;
  FNet := ANet;
  FOpen := True;
  FClosedGracefully := False;
  Socket.Binding.IP := ANet.LocalAddress;
  Socket.Binding.Port := ANet.LocalPort;
  Socket.Binding.PeerIP := ANet.RemoteAddress;
  Socket.Binding.PeerPort := ANet.RemotePort;
end;

procedure TIdTCPConnection.DoOnDisconnected;
begin
  if Assigned(FOnDisconnected) then FOnDisconnected(Self);
end;

procedure TIdTCPConnection.CheckForDisconnect(const ARaiseExceptionIfDisconnected: Boolean;
  const AIgnoreBuffer: Boolean);
begin
  if FOpen and (FClosedGracefully or FNet.Ended) then
  begin
    FOpen := False;
    FClosedGracefully := True;
    FNet.Close;
    DoStatus(hsDisconnected);
    DoOnDisconnected;
  end;
  if FClosedGracefully and ((Buffered = 0) or AIgnoreBuffer) and ARaiseExceptionIfDisconnected then
    raise EIdConnClosedGracefully.Create(RSConnectionClosedGracefully);
end;

procedure TIdTCPConnection.CheckForGracefulDisconnect(const ARaiseExceptionIfDisconnected: Boolean);
begin
  ReadFromStack(ARaiseExceptionIfDisconnected, 1, False);
end;

function TIdTCPConnection.Connected: Boolean;
begin
  CheckForDisconnect(False);
  Result := FOpen;
end;

function TIdTCPConnection.ReadFromStack(const ARaiseExceptionIfDisconnected: Boolean; ATimeout: Integer;
  const ARaiseExceptionOnTimeout: Boolean): Integer;
var
  Wait: Integer;
begin
  Result := 0;
  if ATimeout = IdTimeoutDefault then
  begin
    if FReadTimeout = 0 then ATimeout := IdTimeoutInfinite else ATimeout := FReadTimeout;
  end;
  CheckForDisconnect(ARaiseExceptionIfDisconnected);
  if not Connected then
  begin
    if ARaiseExceptionIfDisconnected and not FClosedGracefully then raise EIdNotConnected.Create(RSNotConnected);
    Exit;
  end;
  if ATimeout = IdTimeoutInfinite then Wait := NetForever else Wait := ATimeout;
  Result := FNet.Fill(Wait);
  if Result > 0 then Exit;
  if Result = 0 then
  begin
    if ARaiseExceptionOnTimeout then raise EIdReadTimeout.Create(RSReadTimeout);
    Result := -1;
    Exit;
  end;
  Result := 0;
  if not FOpen then
  begin
    if ARaiseExceptionIfDisconnected then raise EIdClosedSocket.Create(RSClosedSocket);
    Exit;
  end;
  if FNet.Error = 0 then
  begin
    FClosedGracefully := True;
    CheckForDisconnect(ARaiseExceptionIfDisconnected);
    Exit;
  end;
  FOpen := False;
  FNet.Close;
  if Buffered = 0 then GStack.RaiseSocketError(FNet.Error);
end;

function TIdTCPConnection.TakeBytes(Count: Integer): TBytes;
begin
  while Buffered < Count do
  begin
    ReadFromStack;
    CheckForDisconnect(True, True);
  end;
  Result := FNet.Take(Count);
end;

procedure TIdTCPConnection.SendBytes(const B: TBytes);
var
  Code: Integer;
begin
  if not Connected then raise EIdNotConnected.Create(RSNotConnected);
  if Length(B) = 0 then Exit;
  if FNet.Send(B, 0, Length(B)) < 0 then
  begin
    Code := FNet.Error;
    FOpen := False;
    FNet.Close;
    GStack.RaiseSocketError(Code);
  end;
end;

procedure TIdTCPConnection.Disconnect;
begin
  DoStatus(hsDisconnecting);
  DisconnectSocket;
  DoOnDisconnected;
  DoStatus(hsDisconnected);
end;

procedure TIdTCPConnection.DisconnectSocket;
begin
  FOpen := False;
  if FNet <> nil then FNet.Close;
end;

function TIdTCPConnection.AllData: string;
begin
  BeginWork(wmRead);
  try
    Result := '';
    while Connected do Result := Result + CurrentReadBuffer;
    Result := Result + CurrentReadBuffer;
  finally
    EndWork(wmRead);
  end;
end;

procedure TIdTCPConnection.Capture(ADest: TStrings; const ADelim: string; const AIsRFCMessage: Boolean);
var
  S: string;
begin
  repeat
    S := ReadLn;
    if S = ADelim then Break;
    if AIsRFCMessage and (Copy(S, 1, 2) = '..') then Delete(S, 1, 1);
    ADest.Add(S);
  until False;
end;

function TIdTCPConnection.CurrentReadBuffer: string;
begin
  Result := '';
  if Connected then ReadFromStack(False);
  if FNet <> nil then
  begin
    FNet.Poll;
    Result := FNet.TakeText;
  end;
end;

procedure TIdTCPConnection.ReadBuffer(var ABuffer; const AByteCount: Integer);
var
  B: TBytes;
begin
  if AByteCount <= 0 then Exit;
  B := TakeBytes(AByteCount);
  _UFromBytes(TPtr(@ABuffer), B, 0, Length(B));
end;

{ a number of Count bytes, the first the highest (AConvert: the network's order) or the lowest }
function BytesValue(const B: TBytes; AConvert: Boolean): Integer;
var
  I: Integer;
begin
  Result := 0;
  if AConvert then
    for I := 0 to High(B) do Result := (Result shl 8) or B[I]
  else
    for I := High(B) downto 0 do Result := (Result shl 8) or B[I];
end;

function ValueBytes(Value, Count: Integer; AConvert: Boolean): TBytes;
var
  I: Integer;
begin
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    if AConvert then Result[Count - 1 - I] := (Value shr (8 * I)) and $FF
    else Result[I] := (Value shr (8 * I)) and $FF;
end;

function TIdTCPConnection.ReadInteger(const AConvert: Boolean): Integer;
begin
  Result := BytesValue(TakeBytes(4), AConvert);
end;

function TIdTCPConnection.ReadCardinal(const AConvert: Boolean): Cardinal;
begin
  Result := Cardinal(ReadInteger(AConvert));
end;

function TIdTCPConnection.ReadSmallInt(const AConvert: Boolean): SmallInt;
begin
  Result := SmallInt(BytesValue(TakeBytes(2), AConvert));
end;

function TIdTCPConnection.ReadChar: Char;
var
  B: TBytes;
begin
  B := TakeBytes(1);
  Result := Chr(B[0]);
end;

function TIdTCPConnection.ReadLn(ATerminator: string; const ATimeout: Integer; AMaxLineLength: Integer): string;
var
  Term, B: TBytes;
  P, From: Integer;
begin
  if AMaxLineLength = -1 then AMaxLineLength := FMaxLineLength;
  if ATerminator = '' then ATerminator := LF;
  Term := StrToUtf8(ATerminator);
  FReadLnSplit := False;
  FReadLnTimedOut := False;
  From := 0;
  repeat
    if FNet = nil then raise EIdNotConnected.Create(RSNotConnected);
    P := FNet.IndexOf(Term, From);
    if P >= 0 then Break;
    if (AMaxLineLength <> 0) and (Buffered > AMaxLineLength) then
    begin
      if FMaxLineAction = maException then raise EIdReadLnMaxLineLengthExceeded.Create(RSReadLnMaxLineLengthExceeded);
      FReadLnSplit := True;
      Result := FInputBuffer.Extract(AMaxLineLength);
      Exit;
    end;
    From := Buffered - Length(Term) + 1;
    if From < 0 then From := 0;
    CheckForDisconnect(True, True);
    if ReadFromStack(True, ATimeout, ATimeout = IdTimeoutDefault) < 0 then
    begin
      FReadLnTimedOut := True;
      Result := '';
      Exit;
    end;
  until False;
  B := FNet.Take(P + Length(Term));
  Result := Utf8ToStr(B, 0, P);
  if (ATerminator = LF) and (Length(Result) > 0) and (Result[Length(Result)] = CR) then
    SetLength(Result, Length(Result) - 1);
end;

function TIdTCPConnection.ReadLnWait(AFailCount: Integer): string;
var
  Attempts: Integer;
begin
  Result := '';
  Attempts := 0;
  while (Length(Result) = 0) and (Attempts < AFailCount) do
  begin
    Inc(Attempts);
    Result := Trim(ReadLn);
  end;
end;

procedure TIdTCPConnection.ReadStream(AStream: TStream; AByteCount: Integer; const AReadUntilDisconnect: Boolean);
var
  B: TBytes;
  N: Integer;
begin
  if (AByteCount = -1) and not AReadUntilDisconnect then AByteCount := ReadInteger;
  if AReadUntilDisconnect then BeginWork(wmRead) else BeginWork(wmRead, AByteCount);
  try
    if AReadUntilDisconnect then
      repeat
        if Buffered > 0 then
        begin
          B := FNet.Take(Buffered);
          AStream.WriteBuffer(B[0], Length(B));
          DoWork(wmRead, Length(B));
        end;
        if not Connected then Break;
        ReadFromStack(False);
      until False
    else
      while AByteCount > 0 do
      begin
        if Buffered = 0 then
        begin
          ReadFromStack;
          CheckForDisconnect(True, True);
        end;
        N := Buffered;
        if N > AByteCount then N := AByteCount;
        B := FNet.Take(N);
        AStream.WriteBuffer(B[0], N);
        DoWork(wmRead, N);
        Dec(AByteCount, N);
      end;
  finally
    EndWork(wmRead);
  end;
end;

function TIdTCPConnection.ReadString(const ABytes: Integer): string;
var
  B: TBytes;
begin
  Result := '';
  if ABytes <= 0 then Exit;
  B := TakeBytes(ABytes);
  Result := Utf8ToStr(B, 0, Length(B));
end;

procedure TIdTCPConnection.ReadStrings(var AValue: TStrings; AReadLinesCount: Integer);
var
  I: Integer;
begin
  if AReadLinesCount <= 0 then AReadLinesCount := ReadInteger;
  for I := 0 to AReadLinesCount - 1 do AValue.Add(ReadLn);
end;

function TIdTCPConnection.WaitFor(const AString: string): string;
begin
  Result := '';
  while Pos(AString, Result) = 0 do
  begin
    Result := Result + CurrentReadBuffer;
    CheckForDisconnect;
  end;
end;

procedure TIdTCPConnection.Write(const AOut: string);
begin
  SendBytes(StrToUtf8(AOut));
end;

procedure TIdTCPConnection.WriteLn(const AOut: string);
begin
  Write(AOut + EOL);
end;

procedure TIdTCPConnection.WriteBuffer(const ABuffer; AByteCount: Integer; const AWriteNow: Boolean);
begin
  if AByteCount > 0 then SendBytes(_UToBytes(TPtr(@ABuffer), AByteCount));
end;

procedure TIdTCPConnection.WriteInteger(AValue: Integer; const AConvert: Boolean);
begin
  SendBytes(ValueBytes(AValue, 4, AConvert));
end;

procedure TIdTCPConnection.WriteCardinal(AValue: Cardinal; const AConvert: Boolean);
begin
  WriteInteger(Integer(AValue), AConvert);
end;

procedure TIdTCPConnection.WriteSmallInt(AValue: SmallInt; const AConvert: Boolean);
begin
  SendBytes(ValueBytes(AValue, 2, AConvert));
end;

procedure TIdTCPConnection.WriteHeader(AHeader: TStrings);
var
  I: Integer;
begin
  for I := 0 to AHeader.Count - 1 do WriteLn(StringReplace(AHeader[I], '=', ': ', []));
  WriteLn('');
end;

procedure TIdTCPConnection.WriteStream(AStream: TStream; const AAll: Boolean; const AWriteByteCount: Boolean;
  const ASize: Integer);
var
  B: TBytes;
  Size, N: Integer;
begin
  if AAll then AStream.Position := 0;
  if ASize = 0 then Size := AStream.Size - AStream.Position else Size := ASize;
  if AWriteByteCount then WriteInteger(Size);
  BeginWork(wmWrite, Size);
  try
    while Size > 0 do
    begin
      N := Size;
      if N > FSendBufferSize then N := FSendBufferSize;
      SetLength(B, N);
      N := AStream.Read(B[0], N);
      if N = 0 then raise EIdNoDataToRead.Create('No data to read.');
      SetLength(B, N);
      SendBytes(B);
      DoWork(wmWrite, N);
      Dec(Size, N);
    end;
  finally
    EndWork(wmWrite);
  end;
end;

procedure TIdTCPConnection.WriteStrings(AValue: TStrings; const AWriteLinesCount: Boolean);
var
  I: Integer;
begin
  if AWriteLinesCount then WriteInteger(AValue.Count);
  for I := 0 to AValue.Count - 1 do WriteLn(AValue[I]);
end;

function TIdTCPConnection.WriteFile(const AFile: string; const AEnableTransferFile: Boolean): Cardinal;
var
  B: TBytes;
begin
  if not FileExists(AFile) then raise EIdFileNotFound.CreateFmt('File "%s" not found.', [AFile]);
  B := ReadFileBytes(AFile);
  SendBytes(B);
  Result := Length(B);
end;

end.
