{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdDroidDevices;

{ D6 Studio - the Android devices adb reaches, and the one a Run goes to: the IDE's and d6build's (which only
  builds, has no need of them). }

interface

uses
  SysUtils, Classes;

{ the devices adb reaches, ready to take a program: a line 'serial=description' each - the model adb names, an
  emulator's 'Emulator' and its AVD's name -, in adb's order }
procedure AdbDevices(const Adb: string; Into: TStrings);
{ the device a Run goes to: Chosen when it is attached - none chosen: the one the environment variable ANDROID_SERIAL
  names, as adb takes it -, else the one device attached; '' with Error when none is, or several are and none was chosen }
function AdbTarget(const Adb, Chosen: string; out Error: string): string;
{ the program of Package runs on the device Serial }
function AdbProgramRunning(const Adb, Serial, Package: string): Boolean;

implementation

uses
  SdProject;

procedure AdbDevices(const Adb: string; Into: TStrings);
var
  Output, Line, Serial, Desc, Avd: string;
  Lines: TStringList;
  Code: Cardinal;
  I, P: Integer;
begin
  Into.Clear;
  if (Adb = '') or not RunConsoleTool('"' + Adb + '" devices -l', ExtractFilePath(Adb), Output, Code) then Exit;
  Lines := TStringList.Create;
  try
    Lines.Text := Output;
    { "emulator-5554   device product:sdk_gphone64 model:Pixel_10 device:emu64x transport_id:1" }
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      P := Pos(' ', Line);
      if (P = 0) or (Pos(' device ', Line + ' ') = 0) then Continue;
      Serial := Copy(Line, 1, P - 1);
      Desc := '';
      P := Pos('model:', Line);
      if P > 0 then
      begin
        Desc := Copy(Line, P + 6, MaxInt);
        if Pos(' ', Desc) > 0 then Desc := Copy(Desc, 1, Pos(' ', Desc) - 1);
        Desc := StringReplace(Desc, '_', ' ', [rfReplaceAll]);
      end;
      if Copy(Serial, 1, 9) = 'emulator-' then
      begin
        Avd := '';
        if RunConsoleTool('"' + Adb + '" -s ' + Serial + ' emu avd name', ExtractFilePath(Adb), Output, Code) then
        begin
          Avd := Trim(Output);
          if Pos(#13, Avd) > 0 then Avd := Copy(Avd, 1, Pos(#13, Avd) - 1);
          if Pos(#10, Avd) > 0 then Avd := Copy(Avd, 1, Pos(#10, Avd) - 1);
        end;
        if Avd <> '' then Desc := 'Emulator ' + Avd else Desc := 'Emulator ' + Desc;
      end;
      Into.Add(Serial + '=' + Trim(Desc));
    end;
  finally
    Lines.Free;
  end;
end;

function AdbTarget(const Adb, Chosen: string; out Error: string): string;
var
  Devices: TStringList;
  Want: string;
begin
  Result := '';
  Error := '';
  { none chosen: the device the environment variable ANDROID_SERIAL names, as Android's own tools take it }
  Want := Chosen;
  if Want = '' then Want := Trim(GetEnvironmentVariable('ANDROID_SERIAL'));
  Devices := TStringList.Create;
  try
    AdbDevices(Adb, Devices);
    if (Want <> '') and (Devices.IndexOfName(Want) >= 0) then Result := Want
    else if Devices.Count = 0 then
      Error := 'No Android device is attached: connect a phone with USB debugging on, or start an emulator'
    else if (Want <> '') then
      Error := Format('The Android device %s is not attached', [Want])
    else if Devices.Count > 1 then
      Error := 'Several Android devices are attached: choose one in Run | Android Device'
    else
      Result := Devices.Names[0];
  finally
    Devices.Free;
  end;
end;


function AdbProgramRunning(const Adb, Serial, Package: string): Boolean;
var
  Output: string;
  Code: Cardinal;
begin
  Result := RunConsoleTool(Format('"%s" -s %s shell pidof %s', [Adb, Serial, Package]), ExtractFilePath(Adb), Output,
    Code) and (Code = 0) and (Trim(Output) <> '');
end;

end.
