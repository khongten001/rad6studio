{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}
unit DeviceMain;

{ The device's features from Delphi 6 Pascal: the clipboard (Clipbrd), a web page opened (ShellAPI's ShellExecute), a
  text shared, a vibration, a notification (AndroidDevice, AndroidNotify), the motion, orientation and light sensors
  and the location (AndroidSensors, AndroidLocation), a photo taken or picked (AndroidCamera). Android asks the user
  for the permissions the first time they are needed; the program waits for the answer. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls, Clipbrd,
  ShellAPI, AndroidDevice, AndroidNotify, AndroidLocation, AndroidSensors, AndroidCamera;

type
  TDeviceForm = class(TForm)
    LabelTitle: TLabel;
    PageDevice: TPageControl;
    SheetDevice: TTabSheet;
    SheetSensors: TTabSheet;
    SheetPhoto: TTabSheet;
    EditText: TEdit;
    ButtonCopy: TButton;
    ButtonPaste: TButton;
    ButtonOpen: TButton;
    ButtonShare: TButton;
    ButtonVibrate: TButton;
    ButtonNotify: TButton;
    LabelDevice: TLabel;
    ButtonSensors: TButton;
    LabelMotion: TLabel;
    LabelCompass: TLabel;
    LabelLight: TLabel;
    ButtonLocation: TButton;
    LabelLocation: TLabel;
    ButtonTake: TButton;
    ButtonPick: TButton;
    ImagePhoto: TImage;
    LabelPhoto: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure ButtonCopyClick(Sender: TObject);
    procedure ButtonPasteClick(Sender: TObject);
    procedure ButtonOpenClick(Sender: TObject);
    procedure ButtonShareClick(Sender: TObject);
    procedure ButtonVibrateClick(Sender: TObject);
    procedure ButtonNotifyClick(Sender: TObject);
    procedure ButtonSensorsClick(Sender: TObject);
    procedure ButtonLocationClick(Sender: TObject);
    procedure ButtonTakeClick(Sender: TObject);
    procedure ButtonPickClick(Sender: TObject);
  private
    FMotion: TMotionSensor;
    FCompass: TOrientationSensor;
    FLight: TLightSensor;
    FLocation: TLocationSensor;
    FNotes: Integer;
    procedure SensorData(Sender: TObject);
    procedure LocationChanged(Sender: TObject; const OldLocation, NewLocation: TLocationCoord2D);
    procedure ShowPhoto(B: TBitmap);
  end;

var
  DeviceForm: TDeviceForm;

implementation

{$R *.dfm}

procedure TDeviceForm.FormCreate(Sender: TObject);
begin
  LabelDevice.Caption := 'Android API level ' + IntToStr(ApiLevel);
  FMotion := TMotionSensor.Create(Self);
  FMotion.OnDataChanged := SensorData;
  FCompass := TOrientationSensor.Create(Self);
  FCompass.OnDataChanged := SensorData;
  FLight := TLightSensor.Create(Self);
  FLight.OnDataChanged := SensorData;
  FLocation := TLocationSensor.Create(Self);
  FLocation.OnLocationChanged := LocationChanged;
end;

{ ---- the device ---- }

procedure TDeviceForm.ButtonCopyClick(Sender: TObject);
begin
  Clipboard.AsText := EditText.Text;
end;

procedure TDeviceForm.ButtonPasteClick(Sender: TObject);
begin
  if Clipboard.HasFormat(CF_TEXT) then EditText.Text := Clipboard.AsText
  else ShowMessage('The clipboard holds no text.');
end;

procedure TDeviceForm.ButtonOpenClick(Sender: TObject);
begin
  if ShellExecute(Handle, 'open', 'https://github.com/iznoguuud/d6studio', nil, nil, SW_SHOWNORMAL) <= 32 then
    ShowMessage('No app opens web pages.');
end;

procedure TDeviceForm.ButtonShareClick(Sender: TObject);
begin
  ShareText(EditText.Text, 'Share the text');
end;

procedure TDeviceForm.ButtonVibrateClick(Sender: TObject);
begin
  Vibrate(300);
end;

procedure TDeviceForm.ButtonNotifyClick(Sender: TObject);
begin
  Inc(FNotes);
  if not ShowNotification(FNotes, 'Device Demo', 'Notification ' + IntToStr(FNotes) + ': ' + EditText.Text) then
    ShowMessage('Notifications are not allowed.');
end;

{ ---- the sensors ---- }

procedure TDeviceForm.ButtonSensorsClick(Sender: TObject);
var
  On: Boolean;
begin
  On := not FMotion.Active;
  FMotion.Active := On;
  FCompass.Active := On;
  FLight.Active := On;
  if On then ButtonSensors.Caption := 'Stop the sensors' else ButtonSensors.Caption := 'Start the sensors';
  if On and not FMotion.Available then LabelMotion.Caption := 'No motion sensor';
  if On and not FCompass.Available then LabelCompass.Caption := 'No orientation sensor';
  if On and not FLight.Available then LabelLight.Caption := 'No light sensor';
end;

procedure TDeviceForm.SensorData(Sender: TObject);
begin
  if Sender = FMotion then
    LabelMotion.Caption := Format('Motion: %.2f  %.2f  %.2f g', [FMotion.AccelerationX, FMotion.AccelerationY,
      FMotion.AccelerationZ])
  else if Sender = FCompass then
    LabelCompass.Caption := Format('Compass: %.0f'#176', pitch %.0f'#176', roll %.0f'#176, [FCompass.Azimuth, FCompass.Pitch,
      FCompass.Roll])
  else if Sender = FLight then
    LabelLight.Caption := Format('Light: %.0f lux', [FLight.Lux]);
end;

procedure TDeviceForm.ButtonLocationClick(Sender: TObject);
begin
  if FLocation.Active then
  begin
    FLocation.Active := False;
    ButtonLocation.Caption := 'Where am I?';
    Exit;
  end;
  FLocation.Active := True;
  if FLocation.Active then
  begin
    ButtonLocation.Caption := 'Stop the location';
    if not FLocation.HasLocation then LabelLocation.Caption := 'Waiting for a location...';
  end
  else
    LabelLocation.Caption := 'No location: not allowed, or the location is off.';
end;

procedure TDeviceForm.LocationChanged(Sender: TObject; const OldLocation, NewLocation: TLocationCoord2D);
begin
  LabelLocation.Caption := Format('%.5f, %.5f (within %.0f m)', [NewLocation.Latitude, NewLocation.Longitude,
    FLocation.Accuracy]);
end;

{ ---- the photo ---- }

procedure TDeviceForm.ShowPhoto(B: TBitmap);
begin
  ImagePhoto.Picture.Bitmap := B;
  LabelPhoto.Caption := Format('%d x %d pixels', [B.Width, B.Height]);
end;

procedure TDeviceForm.ButtonTakeClick(Sender: TObject);
var
  B: TBitmap;
begin
  B := TBitmap.Create;
  try
    if TakePhoto(B) then ShowPhoto(B) else LabelPhoto.Caption := 'No photo taken.';
  finally
    B.Free;
  end;
end;

procedure TDeviceForm.ButtonPickClick(Sender: TObject);
var
  B: TBitmap;
begin
  B := TBitmap.Create;
  try
    if PickPhoto(B) then ShowPhoto(B) else LabelPhoto.Caption := 'No photo picked.';
  finally
    B.Free;
  end;
end;

end.