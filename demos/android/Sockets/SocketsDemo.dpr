{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program SocketsDemo;

uses
  Forms,
  SocketsMain in 'SocketsMain.pas' {SocketsForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TSocketsForm, SocketsForm);
  Application.Run;
end.