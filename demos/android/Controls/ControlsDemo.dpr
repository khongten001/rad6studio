{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

program ControlsDemo;

{ An Android program made with D6 Studio: the standard controls, the menus and a timer (README.md). Its target
  platform, Android, is in ControlsDemo.dof. }

uses
  Forms,
  ControlsMain in 'ControlsMain.pas' {ControlsForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Controls Demo';
  Application.CreateForm(TControlsForm, ControlsForm);
  Application.Run;
end.
