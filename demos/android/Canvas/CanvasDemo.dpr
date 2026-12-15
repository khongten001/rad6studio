{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program CanvasDemo;

{ An Android program made with RAD Studio: drawing on a canvas, touches as the mouse's events and keys as the keyboard's
  (README.md). Its target platform, Android, is in CanvasDemo.dof. }

uses
  Forms,
  CanvasMain in 'CanvasMain.pas' {CanvasForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Canvas Demo';
  Application.CreateForm(TCanvasForm, CanvasForm);
  Application.Run;
end.
