{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program MediaDemo;

uses
  Forms,
  MediaMain in 'MediaMain.pas' {MediaForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TMediaForm, MediaForm);
  Application.Run;
end.