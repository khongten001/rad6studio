{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

program ComCtrlsDemo;

{ An Android program made with D6 Studio: the common controls of ComCtrls (README.md). Its target platform, Android, is
  in ComCtrlsDemo.dof. }

uses
  Forms,
  ComCtrlsMain in 'ComCtrlsMain.pas' {ComCtrlsForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'ComCtrls Demo';
  Application.CreateForm(TComCtrlsForm, ComCtrlsForm);
  Application.Run;
end.
