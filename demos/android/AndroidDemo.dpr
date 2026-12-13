{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

program AndroidDemo;

{ An Android program made with RAD Studio: a showcase of its Android runtime's controls (README.md). Its target platform,
  Android, is in AndroidDemo.dof. }

uses
  Forms,
  DemoMain in 'DemoMain.pas' {DemoForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Android Demo';
  Application.CreateForm(TDemoForm, DemoForm);
  Application.Run;
end.
