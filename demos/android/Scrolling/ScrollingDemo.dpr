{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program ScrollingDemo;

{ An Android program made with RAD Studio: a form taller than the screen that scrolls between its tool bar and its status
  bar (README.md). Its target platform, Android, is in ScrollingDemo.dof. }

uses
  Forms,
  ScrollingMain in 'ScrollingMain.pas' {ScrollingForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Scrolling Demo';
  Application.CreateForm(TScrollingForm, ScrollingForm);
  Application.Run;
end.
