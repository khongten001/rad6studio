{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDbgJdwp;

{ D6 Studio - a client of the Java Debug Wire Protocol: the debugger of Android programs talks through it to the
  runtime of the device, over the local TCP port adb forwards to the program's JDWP endpoint. The packets (big
  endian), the commands the debugger uses, the runtime's events. Each command waits for its reply; events that
  arrive meanwhile are kept for PollEvents. }

interface

uses
  SysUtils, Classes, WinSock2, SdRdProto;

const
  { event kinds }
  jeSingleStep = 1;
  jeBreakpoint = 2;
  jeException = 4;
  jeThreadStart = 6;
  jeThreadDeath = 7;
  jeClassPrepare = 8;
  { a field written (a data breakpoint's; 20 is a field read) }
  jeFieldModification = 21;
  jeVmStart = 90;
  jeVmDeath = 99;
  { suspend policies }
  jsNone = 0;
  jsThread = 1;
  jsAll = 2;
  { a step's size and depth }
  jsLine = 1;
  jdInto = 0;
  jdOver = 1;
  jdOut = 2;

type
  TJdwpId = Int64;
  { the kinds of IDs, each with its size (VirtualMachine.IDSizes) }
  TJdwpIdKind = (ikField, ikMethod, ikObject, ikRefType, ikFrame);
  TJdwpLocation = record
    Tag: Byte;                     // 1 class, 2 interface, 3 array; 0 none (an exception nobody catches)
    Cls, Method: TJdwpId;
    Index: Int64;                  // the code unit in the method
  end;
  TJdwpValue = record
    Tag: Char;                     // B C D F I J S Z V, or an object's: L s [ t g l c
    Int: Int64;                    // B C I J S Z
    Float: Double;                 // D F
    Obj: TJdwpId;                  // the object's tags
  end;
  TJdwpValues = array of TJdwpValue;
  TJdwpEvent = record
    Kind: Byte;
    RequestId: Integer;
    Thread: TJdwpId;
    Loc: TJdwpLocation;            // a step's, a breakpoint's, an exception's place
    RefType: TJdwpId;              // a class prepared
    Signature: string;             // ... its signature
    Exception: TJdwpValue;         // an exception thrown
    Caught: Boolean;               // ... and caught somewhere
    Field: TJdwpId;                // a field written: the field
    NewValue: TJdwpValue;          // ... the value it is given
  end;
  TJdwpEvents = array of TJdwpEvent;
  TJdwpMember = record
    Id: TJdwpId;
    Name, Signature: string;
    Modifiers: Integer;
  end;
  TJdwpMembers = array of TJdwpMember;
  TJdwpLine = record
    Index: Int64;
    Line: Integer;
  end;
  TJdwpLines = array of TJdwpLine;
  TJdwpVariable = record
    Index: Int64;                  // where it begins to hold its value
    Name, Signature: string;
    Length, Slot: Integer;
  end;
  TJdwpVariables = array of TJdwpVariable;
  TJdwpFrame = record
    Id: TJdwpId;
    Loc: TJdwpLocation;
  end;
  TJdwpFrames = array of TJdwpFrame;
  TJdwpClass = record
    Tag: Byte;
    Id: TJdwpId;
    Signature: string;
  end;
  TJdwpClasses = array of TJdwpClass;

  EJdwp = class(Exception);

  TJdwpClient = class;

  { a reply's data, read in order }
  TJdwpReader = class
  private
    FClient: TJdwpClient;
    FData: string;
    FPos: Integer;
    function Take(N: Integer): string;
  public
    constructor Create(Client: TJdwpClient; const Data: string);
    function U8: Byte;
    function U16: Word;
    function I32: Integer;
    function I64: Int64;
    function Id(Kind: TJdwpIdKind): TJdwpId;
    function Str: string;
    function Loc: TJdwpLocation;
    function Value: TJdwpValue;                    // a tagged value
    function Untagged(Tag: Char): TJdwpValue;
  end;

  TJdwpClient = class
  private
    FChannel: TRdChannel;
    FNextId: Integer;
    FSizes: array[TJdwpIdKind] of Integer;
    FEvents: TJdwpEvents;          // events that arrived while a reply was awaited
    FClosed: Boolean;
    function Send(SetNo, Cmd: Byte; const Data: string): Integer;
    function ReadPacket(out Id: Integer; out Flags, A, B: Byte; out Data: string): Boolean;
    procedure TakeEvents(const Data: string);
    function Ready: Boolean;
  public
    { connected to 127.0.0.1:Port and shaken hands; raises EJdwp }
    constructor Create(Port: Word);
    destructor Destroy; override;
    { a command sent without waiting for its reply (one that ends the program) }
    procedure Post(SetNo, Cmd: Byte; const Data: string);
    { a command and its reply's data (the caller frees it); raises EJdwp on an error or a lost connection }
    function Request(SetNo, Cmd: Byte; const Data: string): TJdwpReader;
    { a command that may fail for a reason of the program's (no information there): False then, not EJdwp - which
      comes when the connection has ended }
    function TryRequest(SetNo, Cmd: Byte; const Data: string; out R: TJdwpReader): Boolean;
    { a command whose reply is one string, integer or ID }
    function RequestStr(SetNo, Cmd: Byte; const Data: string): string;
    function RequestI32(SetNo, Cmd: Byte; const Data: string): Integer;
    function RequestId(SetNo, Cmd: Byte; const Data: string; Kind: TJdwpIdKind): TJdwpId;
    { the values of FieldIds, of the object or class Head names (ObjectReference or ReferenceType's GetValues) }
    function FieldValues(SetNo, Cmd: Byte; const Head: string; const FieldIds: array of TJdwpId): TJdwpValues;
    { the events that arrived, without waiting; False when the connection has ended }
    function PollEvents(out Events: TJdwpEvents): Boolean;
    { a command's data }
    function Id(Kind: TJdwpIdKind; V: TJdwpId): string;
    function LocBytes(const L: TJdwpLocation): string;
    { VirtualMachine }
    procedure Resume;
    procedure Suspend;
    procedure ExitVm(Code: Integer);              // sent, not waited for: the program ends
    function AllClasses: TJdwpClasses;
    function ClassBySignature(const Signature: string): TJdwpId;   // 0: not loaded
    { ReferenceType, ClassType, Method }
    function Signature(RefType: TJdwpId): string;
    function SourceFile(RefType: TJdwpId): string;              // '' none
    function Methods(RefType: TJdwpId): TJdwpMembers;
    function Fields(RefType: TJdwpId): TJdwpMembers;
    function Superclass(Cls: TJdwpId): TJdwpId;                 // 0: none
    function LineTable(RefType, Method: TJdwpId): TJdwpLines;
    function VariableTable(RefType, Method: TJdwpId): TJdwpVariables;
    { EventRequest; the modifiers made by the Mod* functions }
    function SetEvent(Kind, SuspendPolicy: Byte; const Modifiers: array of string): Integer;
    procedure ClearEvent(Kind: Byte; RequestId: Integer);
    function ModCount(N: Integer): string;
    function ModThread(Thread: TJdwpId): string;
    function ModClassMatch(const Pattern: string): string;
    function ModClassExclude(const Pattern: string): string;
    function ModLocation(const L: TJdwpLocation): string;
    { a field's events only (FieldOnly: the class that declares it), an object's only (InstanceOnly) }
    function ModField(RefType, Field: TJdwpId): string;
    function ModInstance(Obj: TJdwpId): string;
    function ModException(RefType: TJdwpId; Caught, Uncaught: Boolean): string;
    function ModStep(Thread: TJdwpId; Size, Depth: Integer): string;
    { threads and their frames }
    function AllThreads: TJdwpValues;              // their IDs in Obj
    function Frames(Thread: TJdwpId): TJdwpFrames;
    function ThreadName(Thread: TJdwpId): string;
    { ThreadReference.Status: 0 zombie, 1 running, 2 sleeping, 3 waiting for a monitor, 4 waiting }
    function ThreadStatus(Thread: TJdwpId): Integer;
    function FrameValues(Thread, Frame: TJdwpId; const Slots: array of Integer; const Tags: string): TJdwpValues;
    function ThisObject(Thread, Frame: TJdwpId): TJdwpValue;
    { objects, strings, arrays }
    function ObjectType(Obj: TJdwpId): TJdwpId;
    function ObjectSignature(Obj: TJdwpId): string;      // its class's
    function ObjectValues(Obj: TJdwpId; const FieldIds: array of TJdwpId): TJdwpValues;
    function StaticValues(RefType: TJdwpId; const FieldIds: array of TJdwpId): TJdwpValues;
    function StringValue(Obj: TJdwpId): string;
    function ArrayLength(Arr: TJdwpId): Integer;
    function ArrayValues(Arr: TJdwpId; First, Count: Integer): TJdwpValues;
    { values changed: a frame's slot, an object's field, a class's static field, an array's element; a new string }
    procedure SetFrameValue(Thread, Frame: TJdwpId; Slot: Integer; const V: TJdwpValue);
    procedure SetObjectValue(Obj, Field: TJdwpId; const V: TJdwpValue);
    procedure SetStaticValue(RefType, Field: TJdwpId; const V: TJdwpValue);
    procedure SetArrayValue(Arr: TJdwpId; Index: Integer; const V: TJdwpValue);
    function CreateString(const S: string): TJdwpId;
    { a value's bytes in a command, with its tag first or without }
    function ValueBytes(const V: TJdwpValue; Tagged: Boolean): string;
    property Closed: Boolean read FClosed;
  end;

{ a JDWP signature's tag: 'L' for a class, '[' an array, else its first character }
function JdwpTagOf(const Signature: string): Char;
{ an object's tag: one of the tags whose value is an object's ID }
function JdwpIsObject(Tag: Char): Boolean;

implementation

const
  Handshake = 'JDWP-Handshake';

function BE16(V: Word): string;
begin
  Result := Chr(V shr 8) + Chr(V and $FF);
end;

function BE32(V: Cardinal): string;
begin
  Result := Chr(V shr 24) + Chr((V shr 16) and $FF) + Chr((V shr 8) and $FF) + Chr(V and $FF);
end;

function BE64(V: Int64): string;
begin
  Result := BE32(Cardinal(V shr 32)) + BE32(Cardinal(V and $FFFFFFFF));
end;

function BEStr(const S: string): string;
begin
  Result := BE32(Length(S)) + S;
end;

function JdwpTagOf(const Signature: string): Char;
begin
  if Signature = '' then Result := 'V' else Result := Signature[1];
end;

function JdwpIsObject(Tag: Char): Boolean;
begin
  Result := Tag in ['L', 's', '[', 't', 'g', 'l', 'c'];
end;

{ ---------------------------------------------------------------- TJdwpReader }

constructor TJdwpReader.Create(Client: TJdwpClient; const Data: string);
begin
  inherited Create;
  FClient := Client;
  FData := Data;
  FPos := 1;
end;

function TJdwpReader.Take(N: Integer): string;
begin
  if FPos + N - 1 > Length(FData) then raise EJdwp.Create('JDWP: a reply ends too early');
  Result := Copy(FData, FPos, N);
  Inc(FPos, N);
end;

function TJdwpReader.U8: Byte;
begin
  Result := Ord(Take(1)[1]);
end;

function TJdwpReader.U16: Word;
var
  S: string;
begin
  S := Take(2);
  Result := Ord(S[1]) shl 8 or Ord(S[2]);
end;

function TJdwpReader.I32: Integer;
var
  S: string;
begin
  S := Take(4);
  Result := Integer(Cardinal(Ord(S[1])) shl 24 or Cardinal(Ord(S[2])) shl 16 or Cardinal(Ord(S[3])) shl 8 or
    Cardinal(Ord(S[4])));
end;

function TJdwpReader.I64: Int64;
var
  Hi, Lo: Cardinal;
begin
  Hi := Cardinal(I32);
  Lo := Cardinal(I32);
  Result := Int64(Hi) shl 32 or Int64(Lo);
end;

function TJdwpReader.Id(Kind: TJdwpIdKind): TJdwpId;
var
  S: string;
  I: Integer;
begin
  S := Take(FClient.FSizes[Kind]);
  Result := 0;
  for I := 1 to Length(S) do Result := Result shl 8 or Ord(S[I]);
end;

function TJdwpReader.Str: string;
begin
  Result := Take(I32);
end;

function TJdwpReader.Loc: TJdwpLocation;
begin
  Result.Tag := U8;
  Result.Cls := Id(ikRefType);
  Result.Method := Id(ikMethod);
  Result.Index := I64;
end;

function TJdwpReader.Value: TJdwpValue;
begin
  Result := Untagged(Chr(U8));
end;

function TJdwpReader.Untagged(Tag: Char): TJdwpValue;
var
  L: Int64;
  F: Single;
  C: Cardinal;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Tag := Tag;
  case Tag of
    'B': Result.Int := ShortInt(U8);
    'Z': Result.Int := U8;
    'C': Result.Int := U16;
    'S': Result.Int := SmallInt(U16);
    'I': Result.Int := I32;
    'J': Result.Int := I64;
    'F':
      begin
        C := Cardinal(I32);
        Move(C, F, 4);
        Result.Float := F;
      end;
    'D':
      begin
        L := I64;
        Move(L, Result.Float, 8);
      end;
    'V': ;
  else
    if JdwpIsObject(Tag) then Result.Obj := Id(ikObject)
    else raise EJdwp.CreateFmt('JDWP: a value of the unknown tag %d', [Ord(Tag)]);
  end;
end;

{ ---------------------------------------------------------------- TJdwpClient }

constructor TJdwpClient.Create(Port: Word);
var
  S: TSocket;
  Error, Reply: string;
  R: TJdwpReader;
  K: TJdwpIdKind;
begin
  inherited Create;
  FNextId := 1;
  for K := Low(TJdwpIdKind) to High(TJdwpIdKind) do FSizes[K] := 8;
  if not RdConnect('127.0.0.1', Port, S, Error) then raise EJdwp.Create(Error);
  FChannel := TRdChannel.Create(S);
  SetLength(Reply, Length(Handshake));
  if not FChannel.SendAll(Handshake[1], Length(Handshake)) or not FChannel.RecvAll(Reply[1], Length(Reply)) or
    (Reply <> Handshake) then
    raise EJdwp.Create('The program''s runtime did not answer as a JDWP debuggee');
  { a reply that does not come (the program ended while adb keeps its port open) ends the connection }
  FChannel.SetReceiveTimeout(15000);
  { VirtualMachine.IDSizes }
  R := Request(1, 7, '');
  try
    FSizes[ikField] := R.I32;
    FSizes[ikMethod] := R.I32;
    FSizes[ikObject] := R.I32;
    FSizes[ikRefType] := R.I32;
    FSizes[ikFrame] := R.I32;
  finally
    R.Free;
  end;
end;

destructor TJdwpClient.Destroy;
begin
  FChannel.Free;
  inherited Destroy;
end;

function TJdwpClient.Send(SetNo, Cmd: Byte; const Data: string): Integer;
var
  P: string;
begin
  Result := FNextId;
  Inc(FNextId);
  P := BE32(11 + Length(Data)) + BE32(Result) + #0 + Chr(SetNo) + Chr(Cmd) + Data;
  if FClosed or not FChannel.SendAll(P[1], Length(P)) then
  begin
    FClosed := True;
    raise EJdwp.Create('The connection to the program''s runtime ended');
  end;
end;

{ one packet: a reply (Flags $80, A and B its error code) or a command of the runtime (A its set, B the command) }
function TJdwpClient.ReadPacket(out Id: Integer; out Flags, A, B: Byte; out Data: string): Boolean;
var
  H: string;
  Len: Cardinal;
  R: TJdwpReader;
begin
  Result := False;
  SetLength(H, 11);
  if FClosed or not FChannel.RecvAll(H[1], 11) then
  begin
    FClosed := True;
    Exit;
  end;
  R := TJdwpReader.Create(Self, H);
  try
    Len := Cardinal(R.I32);
    Id := R.I32;
    Flags := R.U8;
    A := R.U8;
    B := R.U8;
  finally
    R.Free;
  end;
  SetLength(Data, Len - 11);
  if (Len > 11) and not FChannel.RecvAll(Data[1], Len - 11) then
  begin
    FClosed := True;
    Exit;
  end;
  Result := True;
end;

{ Event.Composite: its events after those kept }
procedure TJdwpClient.TakeEvents(const Data: string);
var
  R: TJdwpReader;
  N, I, K: Integer;
  E: TJdwpEvent;
begin
  R := TJdwpReader.Create(Self, Data);
  try
    R.U8;                                  // the suspend policy
    N := R.I32;
    for I := 1 to N do
    begin
      FillChar(E, SizeOf(E), 0);
      E.Kind := R.U8;
      E.RequestId := R.I32;
      case E.Kind of
        jeVmStart, jeThreadStart, jeThreadDeath:
          E.Thread := R.Id(ikObject);
        jeSingleStep, jeBreakpoint, 40, 41:
          begin
            E.Thread := R.Id(ikObject);
            E.Loc := R.Loc;
          end;
        jeException:
          begin
            E.Thread := R.Id(ikObject);
            E.Loc := R.Loc;
            E.Exception := R.Value;
            E.Caught := R.Loc.Tag <> 0;
          end;
        jeClassPrepare:
          begin
            E.Thread := R.Id(ikObject);
            R.U8;
            E.RefType := R.Id(ikRefType);
            E.Signature := R.Str;
            R.I32;
          end;
        jeFieldModification:
          begin
            E.Thread := R.Id(ikObject);
            E.Loc := R.Loc;
            R.U8;
            E.RefType := R.Id(ikRefType);
            E.Field := R.Id(ikField);
            R.Value;                       // the object (null: a static field)
            E.NewValue := R.Value;
          end;
        9: E.Signature := R.Str;           // a class unloaded
        jeVmDeath: ;
      else
        Exit;                              // a kind not asked for: what follows cannot be read
      end;
      K := Length(FEvents);
      SetLength(FEvents, K + 1);
      FEvents[K] := E;
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.Request(SetNo, Cmd: Byte; const Data: string): TJdwpReader;
var
  Id, Got: Integer;
  Flags, A, B: Byte;
  Reply: string;
begin
  Id := Send(SetNo, Cmd, Data);
  repeat
    if not ReadPacket(Got, Flags, A, B, Reply) then
      raise EJdwp.Create('The connection to the program''s runtime ended');
    if Flags and $80 = 0 then
    begin
      if (A = 64) and (B = 100) then TakeEvents(Reply);
    end
    else if Got = Id then
    begin
      if (A <> 0) or (B <> 0) then
        raise EJdwp.CreateFmt('JDWP error %d (command %d.%d)', [A shl 8 or B, SetNo, Cmd]);
      Result := TJdwpReader.Create(Self, Reply);
      Exit;
    end;
  until False;
end;

{ data waits on the socket }
function TJdwpClient.Ready: Boolean;
var
  FD: TFDSet;
  TV: TTimeVal;
begin
  FD.fd_count := 1;
  FD.fd_array[0] := FChannel.Socket;
  TV.tv_sec := 0;
  TV.tv_usec := 0;
  Result := select(0, @FD, nil, nil, @TV) > 0;
end;

function TJdwpClient.PollEvents(out Events: TJdwpEvents): Boolean;
var
  Got: Integer;
  Flags, A, B: Byte;
  Data: string;
begin
  while not FClosed and Ready do
    if ReadPacket(Got, Flags, A, B, Data) and (Flags and $80 = 0) and (A = 64) and (B = 100) then
      TakeEvents(Data);
  Events := FEvents;
  FEvents := nil;
  Result := not FClosed or (Length(Events) > 0);
end;

function TJdwpClient.Id(Kind: TJdwpIdKind; V: TJdwpId): string;
begin
  Result := Copy(BE64(V), 9 - FSizes[Kind], FSizes[Kind]);
end;

function TJdwpClient.LocBytes(const L: TJdwpLocation): string;
begin
  Result := Chr(L.Tag) + Id(ikRefType, L.Cls) + Id(ikMethod, L.Method) + BE64(L.Index);
end;

procedure TJdwpClient.Resume;
begin
  Request(1, 9, '').Free;
end;

procedure TJdwpClient.Suspend;
begin
  Request(1, 8, '').Free;
end;

procedure TJdwpClient.Post(SetNo, Cmd: Byte; const Data: string);
begin
  Send(SetNo, Cmd, Data);
end;

procedure TJdwpClient.ExitVm(Code: Integer);
begin
  Post(1, 10, BE32(Cardinal(Code)));
end;

function TJdwpClient.AllClasses: TJdwpClasses;
var
  R: TJdwpReader;
  I: Integer;
begin
  R := Request(1, 3, '');
  try
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do
    begin
      Result[I].Tag := R.U8;
      Result[I].Id := R.Id(ikRefType);
      Result[I].Signature := R.Str;
      R.I32;
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.ClassBySignature(const Signature: string): TJdwpId;
var
  R: TJdwpReader;
begin
  Result := 0;
  R := Request(1, 2, BEStr(Signature));
  try
    if R.I32 > 0 then
    begin
      R.U8;
      Result := R.Id(ikRefType);
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.Signature(RefType: TJdwpId): string;
begin
  Result := RequestStr(2, 1, Id(ikRefType, RefType));
end;

function TJdwpClient.SourceFile(RefType: TJdwpId): string;
var
  R: TJdwpReader;
begin
  Result := '';
  if not TryRequest(2, 7, Id(ikRefType, RefType), R) then Exit;     // ABSENT_INFORMATION: a class without a source file
  try
    Result := R.Str;
  finally
    R.Free;
  end;
end;

function ReadMembers(R: TJdwpReader; Kind: TJdwpIdKind): TJdwpMembers;
var
  I: Integer;
begin
  SetLength(Result, R.I32);
  for I := 0 to High(Result) do
  begin
    Result[I].Id := R.Id(Kind);
    Result[I].Name := R.Str;
    Result[I].Signature := R.Str;
    Result[I].Modifiers := R.I32;
  end;
end;

function TJdwpClient.Methods(RefType: TJdwpId): TJdwpMembers;
var
  R: TJdwpReader;
begin
  R := Request(2, 5, Id(ikRefType, RefType));
  try
    Result := ReadMembers(R, ikMethod);
  finally
    R.Free;
  end;
end;

function TJdwpClient.Fields(RefType: TJdwpId): TJdwpMembers;
var
  R: TJdwpReader;
begin
  R := Request(2, 4, Id(ikRefType, RefType));
  try
    Result := ReadMembers(R, ikField);
  finally
    R.Free;
  end;
end;

function TJdwpClient.Superclass(Cls: TJdwpId): TJdwpId;
begin
  Result := RequestId(3, 1, Id(ikRefType, Cls), ikRefType);
end;

function TJdwpClient.LineTable(RefType, Method: TJdwpId): TJdwpLines;
var
  R: TJdwpReader;
  I: Integer;
begin
  Result := nil;
  if not TryRequest(6, 1, Id(ikRefType, RefType) + Id(ikMethod, Method), R) then Exit;     // a native or abstract method
  try
    R.I64;
    R.I64;
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do
    begin
      Result[I].Index := R.I64;
      Result[I].Line := R.I32;
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.VariableTable(RefType, Method: TJdwpId): TJdwpVariables;
var
  R: TJdwpReader;
  I: Integer;
begin
  Result := nil;
  if not TryRequest(6, 2, Id(ikRefType, RefType) + Id(ikMethod, Method), R) then Exit;
  try
    R.I32;
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do
    begin
      Result[I].Index := R.I64;
      Result[I].Name := R.Str;
      Result[I].Signature := R.Str;
      Result[I].Length := R.I32;
      Result[I].Slot := R.I32;
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.SetEvent(Kind, SuspendPolicy: Byte; const Modifiers: array of string): Integer;
var
  D: string;
  I: Integer;
  R: TJdwpReader;
begin
  D := Chr(Kind) + Chr(SuspendPolicy) + BE32(Length(Modifiers));
  for I := 0 to High(Modifiers) do D := D + Modifiers[I];
  R := Request(15, 1, D);
  try
    Result := R.I32;
  finally
    R.Free;
  end;
end;

procedure TJdwpClient.ClearEvent(Kind: Byte; RequestId: Integer);
begin
  Request(15, 2, Chr(Kind) + BE32(Cardinal(RequestId))).Free;
end;

function TJdwpClient.ModCount(N: Integer): string;
begin
  Result := #1 + BE32(Cardinal(N));
end;

function TJdwpClient.ModThread(Thread: TJdwpId): string;
begin
  Result := #3 + Id(ikObject, Thread);
end;

function TJdwpClient.ModClassMatch(const Pattern: string): string;
begin
  Result := #5 + BEStr(Pattern);
end;

function TJdwpClient.ModClassExclude(const Pattern: string): string;
begin
  Result := #6 + BEStr(Pattern);
end;

function TJdwpClient.ModField(RefType, Field: TJdwpId): string;
begin
  Result := #9 + Id(ikRefType, RefType) + Id(ikField, Field);
end;

function TJdwpClient.ModInstance(Obj: TJdwpId): string;
begin
  Result := #11 + Id(ikObject, Obj);
end;

function TJdwpClient.ModLocation(const L: TJdwpLocation): string;
begin
  Result := #7 + LocBytes(L);
end;

function TJdwpClient.ModException(RefType: TJdwpId; Caught, Uncaught: Boolean): string;
begin
  Result := #8 + Id(ikRefType, RefType) + Chr(Ord(Caught)) + Chr(Ord(Uncaught));
end;

function TJdwpClient.ModStep(Thread: TJdwpId; Size, Depth: Integer): string;
begin
  Result := #10 + Id(ikObject, Thread) + BE32(Cardinal(Size)) + BE32(Cardinal(Depth));
end;

function TJdwpClient.Frames(Thread: TJdwpId): TJdwpFrames;
var
  R: TJdwpReader;
  I: Integer;
begin
  R := Request(11, 6, Id(ikObject, Thread) + BE32(0) + BE32($FFFFFFFF));
  try
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do
    begin
      Result[I].Id := R.Id(ikFrame);
      Result[I].Loc := R.Loc;
    end;
  finally
    R.Free;
  end;
end;

function TJdwpClient.AllThreads: TJdwpValues;
var
  R: TJdwpReader;
  I: Integer;
begin
  R := Request(1, 4, '');
  try
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do Result[I] := R.Untagged('t');
  finally
    R.Free;
  end;
end;

function TJdwpClient.ThreadName(Thread: TJdwpId): string;
begin
  Result := RequestStr(11, 1, Id(ikObject, Thread));
end;

function TJdwpClient.ThreadStatus(Thread: TJdwpId): Integer;
var
  R: TJdwpReader;
begin
  R := Request(11, 4, Id(ikObject, Thread));
  try
    Result := R.I32;
  finally
    R.Free;
  end;
end;

function TJdwpClient.FrameValues(Thread, Frame: TJdwpId; const Slots: array of Integer; const Tags: string): TJdwpValues;
var
  D: string;
  I: Integer;
  R: TJdwpReader;
begin
  D := Id(ikObject, Thread) + Id(ikFrame, Frame) + BE32(Length(Slots));
  for I := 0 to High(Slots) do D := D + BE32(Cardinal(Slots[I])) + Tags[I + 1];
  R := Request(16, 1, D);
  try
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do Result[I] := R.Value;
  finally
    R.Free;
  end;
end;

function TJdwpClient.ThisObject(Thread, Frame: TJdwpId): TJdwpValue;
var
  R: TJdwpReader;
begin
  R := Request(16, 3, Id(ikObject, Thread) + Id(ikFrame, Frame));
  try
    Result := R.Value;
  finally
    R.Free;
  end;
end;

function TJdwpClient.ObjectType(Obj: TJdwpId): TJdwpId;
var
  R: TJdwpReader;
begin
  R := Request(9, 1, Id(ikObject, Obj));
  try
    R.U8;
    Result := R.Id(ikRefType);
  finally
    R.Free;
  end;
end;

function TJdwpClient.FieldValues(SetNo, Cmd: Byte; const Head: string; const FieldIds: array of TJdwpId): TJdwpValues;
var
  D: string;
  I: Integer;
  R: TJdwpReader;
begin
  D := Head + BE32(Length(FieldIds));
  for I := 0 to High(FieldIds) do D := D + Id(ikField, FieldIds[I]);
  R := Request(SetNo, Cmd, D);
  try
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do Result[I] := R.Value;
  finally
    R.Free;
  end;
end;

function TJdwpClient.ObjectValues(Obj: TJdwpId; const FieldIds: array of TJdwpId): TJdwpValues;
begin
  Result := FieldValues(9, 2, Id(ikObject, Obj), FieldIds);
end;

function TJdwpClient.StaticValues(RefType: TJdwpId; const FieldIds: array of TJdwpId): TJdwpValues;
begin
  Result := FieldValues(2, 6, Id(ikRefType, RefType), FieldIds);
end;

function TJdwpClient.ObjectSignature(Obj: TJdwpId): string;
begin
  Result := Signature(ObjectType(Obj));
end;

function TJdwpClient.TryRequest(SetNo, Cmd: Byte; const Data: string; out R: TJdwpReader): Boolean;
begin
  R := nil;
  try
    R := Request(SetNo, Cmd, Data);
    Result := True;
  except
    on EJdwp do
      if FClosed then raise else Result := False;
  end;
end;

function TJdwpClient.RequestStr(SetNo, Cmd: Byte; const Data: string): string;
var
  R: TJdwpReader;
begin
  R := Request(SetNo, Cmd, Data);
  try
    Result := R.Str;
  finally
    R.Free;
  end;
end;

function TJdwpClient.RequestI32(SetNo, Cmd: Byte; const Data: string): Integer;
var
  R: TJdwpReader;
begin
  R := Request(SetNo, Cmd, Data);
  try
    Result := R.I32;
  finally
    R.Free;
  end;
end;

function TJdwpClient.RequestId(SetNo, Cmd: Byte; const Data: string; Kind: TJdwpIdKind): TJdwpId;
var
  R: TJdwpReader;
begin
  R := Request(SetNo, Cmd, Data);
  try
    Result := R.Id(Kind);
  finally
    R.Free;
  end;
end;

function TJdwpClient.StringValue(Obj: TJdwpId): string;
begin
  Result := RequestStr(10, 1, Id(ikObject, Obj));
end;

function TJdwpClient.ArrayLength(Arr: TJdwpId): Integer;
begin
  Result := RequestI32(13, 1, Id(ikObject, Arr));
end;

function TJdwpClient.ArrayValues(Arr: TJdwpId; First, Count: Integer): TJdwpValues;
var
  R: TJdwpReader;
  Tag: Char;
  I: Integer;
begin
  R := Request(13, 2, Id(ikObject, Arr) + BE32(Cardinal(First)) + BE32(Cardinal(Count)));
  try
    Tag := Chr(R.U8);
    SetLength(Result, R.I32);
    for I := 0 to High(Result) do
      if JdwpIsObject(Tag) then Result[I] := R.Value else Result[I] := R.Untagged(Tag);
  finally
    R.Free;
  end;
end;

function TJdwpClient.ValueBytes(const V: TJdwpValue; Tagged: Boolean): string;
var
  L: Int64;
  F: Single;
  C: Cardinal;
begin
  if Tagged then Result := V.Tag else Result := '';
  case V.Tag of
    'B', 'Z': Result := Result + Chr(Byte(V.Int));
    'C', 'S': Result := Result + BE16(Word(V.Int));
    'I': Result := Result + BE32(Cardinal(V.Int));
    'J': Result := Result + BE64(V.Int);
    'F':
      begin
        F := V.Float;
        Move(F, C, 4);
        Result := Result + BE32(C);
      end;
    'D':
      begin
        Move(V.Float, L, 8);
        Result := Result + BE64(L);
      end;
  else
    Result := Result + Id(ikObject, V.Obj);
  end;
end;

procedure TJdwpClient.SetFrameValue(Thread, Frame: TJdwpId; Slot: Integer; const V: TJdwpValue);
begin
  Request(16, 2, Id(ikObject, Thread) + Id(ikFrame, Frame) + BE32(1) + BE32(Cardinal(Slot)) + ValueBytes(V, True)).Free;
end;

procedure TJdwpClient.SetObjectValue(Obj, Field: TJdwpId; const V: TJdwpValue);
begin
  Request(9, 3, Id(ikObject, Obj) + BE32(1) + Id(ikField, Field) + ValueBytes(V, False)).Free;
end;

procedure TJdwpClient.SetStaticValue(RefType, Field: TJdwpId; const V: TJdwpValue);
begin
  Request(3, 2, Id(ikRefType, RefType) + BE32(1) + Id(ikField, Field) + ValueBytes(V, False)).Free;
end;

procedure TJdwpClient.SetArrayValue(Arr: TJdwpId; Index: Integer; const V: TJdwpValue);
begin
  Request(13, 3, Id(ikObject, Arr) + BE32(Cardinal(Index)) + BE32(1) + ValueBytes(V, False)).Free;
end;

function TJdwpClient.CreateString(const S: string): TJdwpId;
begin
  Result := RequestId(1, 11, BEStr(S), ikObject);
end;

end.