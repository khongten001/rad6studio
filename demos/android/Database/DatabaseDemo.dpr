{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program DatabaseDemo;

uses
  Forms,
  DatabaseMain in 'DatabaseMain.pas' {DatabaseForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TDatabaseForm, DatabaseForm);
  Application.Run;
end.