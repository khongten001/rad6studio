{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program DeviceDemo;

uses
  Forms,
  DeviceMain in 'DeviceMain.pas' {DeviceForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TDeviceForm, DeviceForm);
  Application.Run;
end.