{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program MoreControlsDemo;

uses
  Forms,
  MoreMain in 'MoreMain.pas' {MoreMainForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TMoreMainForm, MoreMainForm);
  Application.Run;
end.