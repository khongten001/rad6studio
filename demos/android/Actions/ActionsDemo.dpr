{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program ActionsDemo;

uses
  Forms,
  ActionsMain in 'ActionsMain.pas' {ActionsForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TActionsForm, ActionsForm);
  Application.Run;
end.
