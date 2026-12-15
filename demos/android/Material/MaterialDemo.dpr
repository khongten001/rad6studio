{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}
program MaterialDemo;

{ An Android program made with RAD Studio: the Material controls of the palette page Material Controls - a task list
  (README.md). Its target platform, Android, is in MaterialDemo.dof. }

uses
  Forms,
  MaterialMain in 'MaterialMain.pas' {MaterialForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Material Demo';
  Application.CreateForm(TMaterialForm, MaterialForm);
  Application.Run;
end.