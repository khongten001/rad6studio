{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

program FormsDemo;

{ An Android program made with D6 Studio: several forms, a dialog form shown modally and the message and input boxes
  (README.md). Its target platform, Android, is in FormsDemo.dof. }

uses
  Forms,
  FormsMain in 'FormsMain.pas' {FormsMainForm},
  FormsSecond in 'FormsSecond.pas' {SecondForm},
  FormsName in 'FormsName.pas' {NameForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Forms Demo';
  Application.CreateForm(TFormsMainForm, FormsMainForm);
  Application.CreateForm(TSecondForm, SecondForm);
  Application.CreateForm(TNameForm, NameForm);
  Application.Run;
end.
