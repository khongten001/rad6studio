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

{ D6 Studio - what an Android program asks of its device: Android's API level, an address opened by the app that takes
  it (OpenURL), a text offered to the apps that take text (ShareText), the device vibrated (Vibrate). Android's permission
  prompt and another app's activity waited for are Forms' (RequestPermissions, StartActivityAndWait), which units without
  this one's permission use too. }

{$PERMISSION 'android.permission.VIBRATE'}

interface

uses
  SysUtils, Classes, Forms, AndroidApi;

{ Android's API level on the device: 24 Android 7.0, 29 Android 10, 33 Android 13, 35 Android 15 ... }
function ApiLevel: Integer;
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

const
  { VibrationEffect.DEFAULT_AMPLITUDE }
  DefaultAmplitude = -1;

function ApiLevel: Integer;
begin
  Result := AndroidSdkLevel;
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

end.
