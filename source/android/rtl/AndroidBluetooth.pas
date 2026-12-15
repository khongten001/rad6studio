{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidBluetooth;

{ D6 Studio - classic Bluetooth of an Android program: the adapter (BluetoothAvailable, BluetoothEnabled, EnableBluetooth
  - Android's own question to the user), the devices paired with the phone (PairedDevices), and a serial connection to
  one of them (TBluetoothClient: RFCOMM, the Serial Port Profile by default - the modules of microcontrollers, printers,
  scanners). Connect waits off the main thread while the screen goes on, as a socket's Connect does; Read and Write are
  the connection's bytes, SendText and ReceiveText its text in UTF-8. On Android 12 and later the first call that needs
  the devices asks the user's leave (BLUETOOTH_CONNECT); an error raises EBluetoothError. }

{$PERMISSION 'android.permission.BLUETOOTH'}
{$PERMISSION 'android.permission.BLUETOOTH_ADMIN'}
{$PERMISSION 'android.permission.BLUETOOTH_CONNECT'}

interface

uses
  SysUtils, Classes, AndroidApi;

const
  { the Serial Port Profile's service }
  SerialPortUUID = '00001101-0000-1000-8000-00805F9B34FB';

type
  EBluetoothError = class(Exception);

  TBluetoothClient = class(TObject)
  private
    FSocket: JObject;
    FInput: JInputStream;
    FOutput: JOutputStream;
    FAddress, FService: string;
    procedure DoConnect;
  public
    destructor Destroy; override;
    { the device of Address ('00:11:22:AA:BB:CC', PairedDevices') connected on its Service }
    procedure Connect(const Address: string; const Service: string = SerialPortUUID);
    procedure Disconnect;
    function Connected: Boolean;
    { up to Count bytes into Buffer, waiting for the first; the number read, 0 at the connection's end }
    function Read(var Buffer: TBytes; Count: Integer): Integer;
    procedure Write(const Buffer: TBytes; Count: Integer);
    procedure SendText(const S: string);
    { the text that came, waiting for some ('' at the connection's end) }
    function ReceiveText: string;
    { the bytes waiting to be read without a wait }
    function Available: Integer;
  end;

{ the phone has Bluetooth; it is switched on }
function BluetoothAvailable: Boolean;
function BluetoothEnabled: Boolean;
{ Android asks the user to switch Bluetooth on; True when it is on }
function EnableBluetooth: Boolean;
{ the devices paired with the phone into Devices, as Name=Address lines (cleared first); their count. Asks the user's
  leave first on Android 12 and later: none without it }
function PairedDevices(Devices: TStrings): Integer;

implementation

uses
  Forms, AndroidDevice;

type
  {$JAVA 'java/util/UUID'}
  JUUID = class(JObject)
  public
    class function fromString(Name: string): JUUID;
  end;

  {$JAVA 'java/util/Set'}
  JSet = interface
    function toArray: TJObjectArray;
  end;

  {$JAVA 'android/bluetooth/BluetoothSocket'}
  JBluetoothSocket = class(JObject)
  public
    procedure connect;
    procedure close;
    function isConnected: Boolean;
    function getInputStream: JInputStream;
    function getOutputStream: JOutputStream;
  end;

  {$JAVA 'android/bluetooth/BluetoothDevice'}
  JBluetoothDevice = class(JObject)
  public
    function getName: string;
    function getAddress: string;
    function createRfcommSocketToServiceRecord(Uuid: JUUID): JBluetoothSocket;
  end;

  {$JAVA 'android/bluetooth/BluetoothAdapter'}
  JBluetoothAdapter = class(JObject)
  public
    function isEnabled: Boolean;
    function getBondedDevices: JSet;
    function getRemoteDevice(Address: string): JBluetoothDevice;
  end;

  {$JAVA 'android/bluetooth/BluetoothManager'}
  JBluetoothManager = class(JObject)
  public
    function getAdapter: JBluetoothAdapter;
  end;

const
  ConnectPermission = 'android.permission.BLUETOOTH_CONNECT';

function Adapter: JBluetoothAdapter;
var
  M: JBluetoothManager;
begin
  M := JBluetoothManager(AndroidActivity.getSystemService('bluetooth'));
  if M = nil then Result := nil else Result := M.getAdapter;
end;

{ the user's leave to reach the devices (Android 12 and later) }
function MayConnect: Boolean;
begin
  Result := (ApiLevel < 31) or RequestPermission(ConnectPermission);
end;

function BluetoothAvailable: Boolean;
begin
  Result := Adapter <> nil;
end;

function BluetoothEnabled: Boolean;
begin
  Result := (Adapter <> nil) and Adapter.isEnabled;
end;

function EnableBluetooth: Boolean;
var
  Data: JIntent;
begin
  Result := BluetoothEnabled;
  if Result or not BluetoothAvailable or not MayConnect then Exit;
  StartActivityAndWait(JIntent.Create('android.bluetooth.adapter.action.REQUEST_ENABLE'), Data);
  Result := BluetoothEnabled;
end;

function PairedDevices(Devices: TStrings): Integer;
var
  All: TJObjectArray;
  D: JBluetoothDevice;
  I: Integer;
begin
  Devices.Clear;
  if BluetoothEnabled and MayConnect then
  begin
    All := Adapter.getBondedDevices.toArray;
    for I := 0 to Length(All) - 1 do
    begin
      D := JBluetoothDevice(All[I]);
      Devices.Add(D.getName + '=' + D.getAddress);
    end;
  end;
  Result := Devices.Count;
end;

{ ---- TBluetoothClient ---- }

destructor TBluetoothClient.Destroy;
begin
  Disconnect;
  inherited Destroy;
end;

procedure TBluetoothClient.DoConnect;
var
  S: JBluetoothSocket;
begin
  S := Adapter.getRemoteDevice(FAddress).createRfcommSocketToServiceRecord(JUUID.fromString(FService));
  S.connect;
  FSocket := S;
  FInput := S.getInputStream;
  FOutput := S.getOutputStream;
end;

procedure TBluetoothClient.Connect(const Address: string; const Service: string);
begin
  Disconnect;
  if not BluetoothEnabled then raise EBluetoothError.Create('Bluetooth is off');
  if not MayConnect then raise EBluetoothError.Create('Bluetooth is not allowed');
  FAddress := UpperCase(Address);
  FService := Service;
  try
    RunAside(DoConnect);
  except
    on E: Exception do raise EBluetoothError.Create('Cannot connect to ' + FAddress + ': ' + E.Message);
  end;
end;

procedure TBluetoothClient.Disconnect;
begin
  if FSocket = nil then Exit;
  try
    JBluetoothSocket(FSocket).close;
  except
    on E: JThrowable do FSocket := nil;
  end;
  FSocket := nil;
  FInput := nil;
  FOutput := nil;
end;

function TBluetoothClient.Connected: Boolean;
begin
  Result := (FSocket <> nil) and JBluetoothSocket(FSocket).isConnected;
end;

function TBluetoothClient.Read(var Buffer: TBytes; Count: Integer): Integer;
begin
  if FInput = nil then raise EBluetoothError.Create('Not connected');
  if Length(Buffer) < Count then SetLength(Buffer, Count);
  Result := FInput.read(Buffer, 0, Count);
  if Result < 0 then Result := 0;
end;

procedure TBluetoothClient.Write(const Buffer: TBytes; Count: Integer);
begin
  if FOutput = nil then raise EBluetoothError.Create('Not connected');
  FOutput.write(Buffer, 0, Count);
  FOutput.flush;
end;

procedure TBluetoothClient.SendText(const S: string);
var
  B: TBytes;
begin
  B := StrToUtf8(S);
  Write(B, Length(B));
end;

function TBluetoothClient.ReceiveText: string;
var
  B: TBytes;
  N: Integer;
begin
  N := Read(B, 4096);
  Result := Utf8ToStr(B, 0, N);
end;

function TBluetoothClient.Available: Integer;
begin
  if FInput = nil then Result := 0 else Result := FInput.available;
end;

end.
