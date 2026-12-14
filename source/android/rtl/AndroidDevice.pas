{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AndroidDevice;

{ D6 Studio - what an Android program asks of its device: Android's permission prompt, the program waiting for the
  user's answer (RequestPermissions); another app's activity started and its answer waited for (StartActivityAndWait:
  the camera, the photo picker ...); an address opened by the app that takes it (OpenURL), a text offered to the apps
  that take text (ShareText), the device vibrated (Vibrate). A wait runs the screen's messages meanwhile, as a modal
  form's does (Forms' ModalLoop). }

{$PERMISSION 'android.permission.VIBRATE'}

interface

uses
  SysUtils, Classes, Forms, AndroidApi;

const
  { an activity's answer (StartActivityAndWait) }
  RESULT_OK = -1;
  RESULT_CANCELED = 0;

{ Android's API level on the device: 24 Android 7.0, 29 Android 10, 33 Android 13, 35 Android 15 ... }
function ApiLevel: Integer;
{ Permission (android.permission.X) granted to the program }
function PermissionGranted(const Permission: string): Boolean;
{ those of Permissions the program lacks asked of the user in Android's prompt, the answer waited for: True when all
  are granted. The program must name each (Project | Options | Android | Permissions, or a unit's PERMISSION
  directive): Android refuses one it does not name without asking }
function RequestPermissions(const Permissions: array of string): Boolean;
function RequestPermission(const Permission: string): Boolean;
{ Intent's activity started and its answer waited for: RESULT_OK, RESULT_CANCELED ...; Data the intent it answered
  with (nil: none). RESULT_CANCELED, Data nil, when no app takes the intent }
function StartActivityAndWait(Intent: JIntent; out Data: JIntent): Integer;
{ URL opened by the app that takes it - a web page by the browser, mailto: by the mail app, tel: by the dialer, geo: by
  the maps -; False: no app takes it }
function OpenURL(const URL: string): Boolean;
{ Text offered to the apps that take text, in Android's share sheet (Title its heading, '' Android's own) }
procedure ShareText(const Text: string; const Title: string = '');
{ the device vibrated for Milliseconds (nothing where it cannot) }
procedure Vibrate(Milliseconds: Integer = 200);

implementation

type
  {$JAVA 'android/os/VibrationEffect'}
  JVibrationEffect = class(JObject)
  public
    class function createOneShot(Millis: Int64; Amplitude: Integer): JVibrationEffect;
  end;

  {$JAVA 'android/os/Vibrator'}
  JVibrator = class(JObject)
  public
    function hasVibrator: Boolean;
    procedure vibrate(Effect: JVibrationEffect);
  end;

  {$JAVA 'java/lang/reflect/Field'}
  JField = class(JObject)
  public
    function getInt(Obj: JObject): Integer;
  end;

  {$JAVA 'java/lang/Class'}
  JReflectClass = class(JObject)
  public
    class function forName(Name: string): JReflectClass;
    function getField(Name: string): JField;
  end;

  TIntegers = array of Integer;

  { a request whose answer the program waits for: its code, the modal loop's state, the answer }
  TDeviceWait = class
  public
    Code: Integer;
    State: TModalState;
    ResultCode: Integer;
    Data: JObject;
    Granted: Boolean;
  end;

const
  { VibrationEffect.DEFAULT_AMPLITUDE }
  DefaultAmplitude = -1;

var
  Waits: TList;
  LastCode: Integer;
  Level: Integer;

{ Build.VERSION.SDK_INT, read once }
function ApiLevel: Integer;
begin
  if Level = 0 then Level := JReflectClass.forName('android.os.Build$VERSION').getField('SDK_INT').getInt(nil);
  Result := Level;
end;

function NewWait: TDeviceWait;
begin
  Result := TDeviceWait.Create;
  { a request code of startActivityForResult has 16 bits }
  LastCode := (LastCode + 1) and $7FFF;
  Result.Code := LastCode + 1;
  Result.State := TModalState.Create;
  Waits.Add(Result);
end;

function FindWait(Code: Integer): TDeviceWait;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Waits.Count - 1 do
    if TDeviceWait(Waits[I]).Code = Code then
    begin
      Result := TDeviceWait(Waits[I]);
      Exit;
    end;
end;

{ the answer waited for, the screen's messages running meanwhile }
procedure WaitFor(W: TDeviceWait);
begin
  try
    ModalLoop(W.State);
  finally
    Waits.Remove(W);
  end;
end;

procedure ActivityResult(RequestCode, ResultCode: Integer; Data: JObject);
var
  W: TDeviceWait;
begin
  W := FindWait(RequestCode);
  if W = nil then Exit;
  W.ResultCode := ResultCode;
  W.Data := Data;
  EndModal(W.State, 1);
end;

procedure PermissionsResult(RequestCode: Integer; Grants: JObject);
var
  W: TDeviceWait;
  G: TIntegers;
  I: Integer;
begin
  W := FindWait(RequestCode);
  if W = nil then Exit;
  G := TIntegers(Grants);
  W.Granted := Length(G) > 0;
  for I := 0 to High(G) do
    if G[I] <> 0 then W.Granted := False;
  EndModal(W.State, 1);
end;

function PermissionGranted(const Permission: string): Boolean;
begin
  Result := AndroidActivity.checkSelfPermission(Permission) = 0;
end;

function RequestPermissions(const Permissions: array of string): Boolean;
var
  Missing: TJStringArray;
  I, N: Integer;
  W: TDeviceWait;
begin
  SetLength(Missing, Length(Permissions));
  N := 0;
  for I := 0 to High(Permissions) do
    if not PermissionGranted(Permissions[I]) then
    begin
      Missing[N] := Permissions[I];
      Inc(N);
    end;
  Result := N = 0;
  if Result then Exit;
  SetLength(Missing, N);
  W := NewWait;
  AndroidActivity.requestPermissions(Missing, W.Code);
  WaitFor(W);
  Result := W.Granted;
end;

function RequestPermission(const Permission: string): Boolean;
begin
  Result := RequestPermissions([Permission]);
end;

function StartActivityAndWait(Intent: JIntent; out Data: JIntent): Integer;
var
  W: TDeviceWait;
begin
  Data := nil;
  Result := RESULT_CANCELED;
  W := NewWait;
  try
    AndroidActivity.startActivityForResult(Intent, W.Code);
  except
    { no app takes the intent }
    on E: JThrowable do
    begin
      Waits.Remove(W);
      Exit;
    end;
  end;
  WaitFor(W);
  Result := W.ResultCode;
  if W.Data <> nil then Data := JIntent(W.Data);
end;

function OpenURL(const URL: string): Boolean;
begin
  Result := True;
  try
    AndroidActivity.startActivity(JIntent.Create('android.intent.action.VIEW', JUri.parse(URL)));
  except
    on E: JThrowable do Result := False;
  end;
end;

procedure ShareText(const Text: string; const Title: string);
var
  I: JIntent;
begin
  I := JIntent.Create('android.intent.action.SEND');
  I.setType('text/plain');
  I.putExtra('android.intent.extra.TEXT', Text);
  if Title = '' then AndroidActivity.startActivity(JIntent.createChooser(I, nil))
  else AndroidActivity.startActivity(JIntent.createChooser(I, Title));
end;

procedure Vibrate(Milliseconds: Integer);
var
  V: JVibrator;
begin
  V := JVibrator(AndroidActivity.getSystemService('vibrator'));
  if (V <> nil) and V.hasVibrator then V.vibrate(JVibrationEffect.createOneShot(Milliseconds, DefaultAmplitude));
end;

initialization
  Waits := TList.Create;
  ActivityResultHook := ActivityResult;
  PermissionsResultHook := PermissionsResult;
end.
