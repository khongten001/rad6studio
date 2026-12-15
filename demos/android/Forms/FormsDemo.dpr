{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program FormsDemo;

{ An Android program made with RAD Studio: several forms, a dialog form shown modally, the message and input boxes and a
  frame put on the form twice (README.md). Its target platform, Android, is in FormsDemo.dof. }

uses
  Forms,
  FormsMain in 'FormsMain.pas' {FormsMainForm},
  FormsSecond in 'FormsSecond.pas' {SecondForm},
  FormsName in 'FormsName.pas' {NameForm},
  FormsFrame in 'FormsFrame.pas' {CounterFrame: TFrame};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Forms Demo';
  Application.CreateForm(TFormsMainForm, FormsMainForm);
  Application.CreateForm(TSecondForm, SecondForm);
  Application.CreateForm(TNameForm, NameForm);
  Application.Run;
end.
