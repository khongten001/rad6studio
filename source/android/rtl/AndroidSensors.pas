{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit AndroidSensors;

{ D6 Studio - the device's sensors for Android programs, as RAD Studio names them: TMotionSensor (the acceleration, in
  g), TOrientationSensor (where the device points: azimuth, pitch and roll in degrees), TLightSensor (lux). Active
  follows the sensor; OnDataChanged comes on the main thread with each reading. }

interface

uses
  SysUtils, Classes, AndroidApi;

type
  { Java's float[]: a sensor's readings }
  TSingleArray = array of Single;

  TSensorListener = class;

  { a sensor of Android's, its type SensorType: its readings in Values }
  TCustomSensor = class(TComponent)
  private
    FActive: Boolean;
    FListener: TSensorListener;
    FValues: array of Single;
    FOnDataChanged: TNotifyEvent;
    procedure SetActive(Value: Boolean);
    function GetAvailable: Boolean;
  protected
    function SensorType: Integer; virtual; abstract;
    { a reading: its values kept (Readings), OnDataChanged }
    procedure Changed(const Readings: array of Single); virtual;
    function Value(Index: Integer): Double;
  public
    destructor Destroy; override;
    { True: the device has the sensor }
    property Available: Boolean read GetAvailable;
    property Active: Boolean read FActive write SetActive;
    property OnDataChanged: TNotifyEvent read FOnDataChanged write FOnDataChanged;
  end;

  TMotionSensor = class(TCustomSensor)
  protected
    function SensorType: Integer; override;
  public
    { the acceleration along the screen's width, height and depth, in g (1: the earth's) }
    function AccelerationX: Double;
    function AccelerationY: Double;
    function AccelerationZ: Double;
  end;

  TOrientationSensor = class(TCustomSensor)
  private
    FAngles: array[0..2] of Double;
  protected
    function SensorType: Integer; override;
    procedure Changed(const Readings: array of Single); override;
  public
    { degrees: the direction the top of the device points to from north (0 - 360), its tilt forwards and sideways }
    function Azimuth: Double;
    function Pitch: Double;
    function Roll: Double;
  end;

  TLightSensor = class(TCustomSensor)
  protected
    function SensorType: Integer; override;
  public
    function Lux: Double;
  end;

  {$JAVA 'android/hardware/Sensor'}
  JSensor = class(JObject)
  end;

  {$JAVA 'android/hardware/SensorEvent'}
  JSensorEvent = class(JObject)
  public
    values: TSingleArray;
  end;

  {$JAVA 'android/hardware/SensorEventListener'}
  JSensorEventListener = interface
    procedure onSensorChanged(E: JSensorEvent);
    procedure onAccuracyChanged(S: JSensor; Accuracy: Integer);
  end;

  { a sensor's listener of Android's readings }
  TSensorListener = class(TObject, JSensorEventListener)
  public
    Sensor: TCustomSensor;
    procedure onSensorChanged(E: JSensorEvent);
    procedure onAccuracyChanged(S: JSensor; Accuracy: Integer);
  end;

implementation

uses
  Math;

type
  {$JAVA 'android/hardware/SensorManager'}
  JSensorManager = class(JObject)
  public
    function getDefaultSensor(SensorType: Integer): JSensor;
    function registerListener(L: JSensorEventListener; S: JSensor; Rate: Integer): Boolean;
    procedure unregisterListener(L: JSensorEventListener);
    class procedure getRotationMatrixFromVector(R, RotationVector: TSingleArray);
    class function getOrientation(R, Values: TSingleArray): TSingleArray;
  end;

const
  { Sensor's TYPE_ACCELEROMETER, TYPE_LIGHT, TYPE_ROTATION_VECTOR; SensorManager's SENSOR_DELAY_UI and GRAVITY_EARTH }
  TypeAccelerometer = 1;
  TypeLight = 5;
  TypeRotationVector = 11;
  DelayUI = 2;
  Gravity = 9.80665;

function Manager: JSensorManager;
begin
  Result := JSensorManager(AndroidActivity.getSystemService('sensor'));
end;

procedure TSensorListener.onSensorChanged(E: JSensorEvent);
var
  V: TSingleArray;
  R: array of Single;
  I: Integer;
begin
  V := E.values;
  SetLength(R, Length(V));
  for I := 0 to High(V) do R[I] := V[I];
  { Android calls this from its own code: an exception of the event goes to the application }
  try
    Sensor.Changed(R);
  except
    on X: Exception do RaiseLater(X);
    on X: JThrowable do RaiseLater(X);
  end;
end;

procedure TSensorListener.onAccuracyChanged(S: JSensor; Accuracy: Integer);
begin
end;

{ ---- TCustomSensor ---- }

destructor TCustomSensor.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

function TCustomSensor.GetAvailable: Boolean;
begin
  Result := Manager.getDefaultSensor(SensorType) <> nil;
end;

procedure TCustomSensor.SetActive(Value: Boolean);
var
  S: JSensor;
begin
  if Value = FActive then Exit;
  if not Value then
  begin
    if FListener <> nil then Manager.unregisterListener(FListener);
    FListener := nil;
    FActive := False;
    Exit;
  end;
  S := Manager.getDefaultSensor(SensorType);
  if S = nil then Exit;
  FListener := TSensorListener.Create;
  FListener.Sensor := Self;
  FActive := Manager.registerListener(FListener, S, DelayUI);
  if not FActive then FListener := nil;
end;

procedure TCustomSensor.Changed(const Readings: array of Single);
var
  I: Integer;
begin
  SetLength(FValues, Length(Readings));
  for I := 0 to High(Readings) do FValues[I] := Readings[I];
  if Assigned(FOnDataChanged) then FOnDataChanged(Self);
end;

function TCustomSensor.Value(Index: Integer): Double;
begin
  if Index < Length(FValues) then Result := FValues[Index] else Result := 0;
end;

{ ---- the sensors ---- }

function TMotionSensor.SensorType: Integer;
begin
  Result := TypeAccelerometer;
end;

function TMotionSensor.AccelerationX: Double;
begin
  Result := Value(0) / Gravity;
end;

function TMotionSensor.AccelerationY: Double;
begin
  Result := Value(1) / Gravity;
end;

function TMotionSensor.AccelerationZ: Double;
begin
  Result := Value(2) / Gravity;
end;

function TOrientationSensor.SensorType: Integer;
begin
  Result := TypeRotationVector;
end;

{ the rotation vector as Android's azimuth, pitch and roll }
procedure TOrientationSensor.Changed(const Readings: array of Single);
var
  R, V, A: TSingleArray;
  I: Integer;
begin
  SetLength(V, Length(Readings));
  for I := 0 to High(Readings) do V[I] := Readings[I];
  SetLength(R, 9);
  SetLength(A, 3);
  JSensorManager.getRotationMatrixFromVector(R, V);
  JSensorManager.getOrientation(R, A);
  FAngles[0] := RadToDeg(A[0]);
  if FAngles[0] < 0 then FAngles[0] := FAngles[0] + 360;
  FAngles[1] := RadToDeg(A[1]);
  FAngles[2] := RadToDeg(A[2]);
  inherited Changed(Readings);
end;

function TOrientationSensor.Azimuth: Double;
begin
  Result := FAngles[0];
end;

function TOrientationSensor.Pitch: Double;
begin
  Result := FAngles[1];
end;

function TOrientationSensor.Roll: Double;
begin
  Result := FAngles[2];
end;

function TLightSensor.SensorType: Integer;
begin
  Result := TypeLight;
end;

function TLightSensor.Lux: Double;
begin
  Result := Value(0);
end;

end.
