{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit AndroidLocation;

{ D6 Studio - the device's location for Android programs: TLocationSensor, as RAD Studio names it. Active asks the
  user's leave first (the location permissions) and waits for the answer; the location comes from the GPS and the
  network as they find it, OnLocationChanged on the main thread. }

{$PERMISSION 'android.permission.ACCESS_FINE_LOCATION'}
{$PERMISSION 'android.permission.ACCESS_COARSE_LOCATION'}

interface

uses
  SysUtils, Classes, AndroidApi;

type
  TLocationCoord2D = record
    Latitude: Double;
    Longitude: Double;
  end;

  TLocationChangedEvent = procedure(Sender: TObject; const OldLocation, NewLocation: TLocationCoord2D) of object;

  TLocationListener = class;

  {$JAVA 'android/location/Location'}
  JLocation = class(JObject)
  public
    function getLatitude: Double;
    function getLongitude: Double;
    function getAltitude: Double;
    function getAccuracy: Single;
    function getSpeed: Single;
    function getBearing: Single;
  end;

  TLocationSensor = class(TComponent)
  private
    FActive, FHasLocation: Boolean;
    FListener: TLocationListener;
    FCoord: TLocationCoord2D;
    FAltitude, FAccuracy, FSpeed, FBearing, FDistance: Double;
    FOnLocationChanged: TLocationChangedEvent;
    procedure SetActive(Value: Boolean);
  protected
    { a location from Android: the sensor's, OnLocationChanged }
    procedure Located(L: JLocation);
  public
    destructor Destroy; override;
    { True: the user's leave asked for (waited for), the location followed; it stays False without leave or a source }
    property Active: Boolean read FActive write SetActive;
    { the metres the device moves between two locations (0: every one Android gives) }
    property Distance: Double read FDistance write FDistance;
    property HasLocation: Boolean read FHasLocation;
    function Latitude: Double;
    function Longitude: Double;
    { metres above the sea; the location's accuracy in metres; metres per second; degrees from north }
    property Altitude: Double read FAltitude;
    property Accuracy: Double read FAccuracy;
    property Speed: Double read FSpeed;
    property Bearing: Double read FBearing;
    property OnLocationChanged: TLocationChangedEvent read FOnLocationChanged write FOnLocationChanged;
  end;

  {$JAVA 'android/os/Bundle'}
  JBundle = class(JObject)
  end;

  {$JAVA 'android/location/LocationListener'}
  JLocationListener = interface
    procedure onLocationChanged(L: JLocation);
    procedure onStatusChanged(Provider: string; Status: Integer; Extras: JBundle);
    procedure onProviderEnabled(Provider: string);
    procedure onProviderDisabled(Provider: string);
  end;

  { the sensor's listener of Android's locations }
  TLocationListener = class(TObject, JLocationListener)
  public
    Sensor: TLocationSensor;
    procedure onLocationChanged(L: JLocation);
    procedure onStatusChanged(Provider: string; Status: Integer; Extras: JBundle);
    procedure onProviderEnabled(Provider: string);
    procedure onProviderDisabled(Provider: string);
  end;

implementation

uses
  AndroidDevice;

type
  {$JAVA 'android/location/LocationManager'}
  JLocationManager = class(JObject)
  public
    function isProviderEnabled(Provider: string): Boolean;
    function getLastKnownLocation(Provider: string): JLocation;
    procedure requestLocationUpdates(Provider: string; MinTime: Int64; MinDistance: Single; L: JLocationListener);
    procedure removeUpdates(L: JLocationListener);
  end;

const
  Providers: array[0..1] of string = ('gps', 'network');

function Manager: JLocationManager;
begin
  Result := JLocationManager(AndroidActivity.getSystemService('location'));
end;

procedure TLocationListener.onLocationChanged(L: JLocation);
begin
  { Android calls this from its own code: an exception of the event goes to the application }
  try
    Sensor.Located(L);
  except
    on X: Exception do RaiseLater(X);
    on X: JThrowable do RaiseLater(X);
  end;
end;

procedure TLocationListener.onStatusChanged(Provider: string; Status: Integer; Extras: JBundle);
begin
end;

procedure TLocationListener.onProviderEnabled(Provider: string);
begin
end;

procedure TLocationListener.onProviderDisabled(Provider: string);
begin
end;

destructor TLocationSensor.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

function TLocationSensor.Latitude: Double;
begin
  Result := FCoord.Latitude;
end;

function TLocationSensor.Longitude: Double;
begin
  Result := FCoord.Longitude;
end;

procedure TLocationSensor.Located(L: JLocation);
var
  Old: TLocationCoord2D;
  Loc: JLocation;
begin
  if L = nil then Exit;
  Loc := L;
  Old := FCoord;
  FCoord.Latitude := Loc.getLatitude;
  FCoord.Longitude := Loc.getLongitude;
  FAltitude := Loc.getAltitude;
  FAccuracy := Loc.getAccuracy;
  FSpeed := Loc.getSpeed;
  FBearing := Loc.getBearing;
  FHasLocation := True;
  if Assigned(FOnLocationChanged) then FOnLocationChanged(Self, Old, FCoord);
end;

procedure TLocationSensor.SetActive(Value: Boolean);
var
  I: Integer;
  M: JLocationManager;
  Last: JLocation;
begin
  if Value = FActive then Exit;
  M := Manager;
  if not Value then
  begin
    if FListener <> nil then M.removeUpdates(FListener);
    FListener := nil;
    FActive := False;
    Exit;
  end;
  if not RequestPermissions(['android.permission.ACCESS_FINE_LOCATION', 'android.permission.ACCESS_COARSE_LOCATION'])
    and not PermissionGranted('android.permission.ACCESS_COARSE_LOCATION') then Exit;
  FListener := TLocationListener.Create;
  FListener.Sensor := Self;
  for I := 0 to High(Providers) do
    if M.isProviderEnabled(Providers[I]) then
    try
      M.requestLocationUpdates(Providers[I], 1000, FDistance, FListener);
      FActive := True;
    except
      { a provider Android refuses: the others }
      on E: JThrowable do Continue;
    end;
  if not FActive then
  begin
    FListener := nil;
    Exit;
  end;
  for I := 0 to High(Providers) do
  begin
    Last := M.getLastKnownLocation(Providers[I]);
    if Last <> nil then
    begin
      Located(Last);
      Break;
    end;
  end;
end;

end.
