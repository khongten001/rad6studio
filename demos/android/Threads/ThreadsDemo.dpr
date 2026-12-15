{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

program ThreadsDemo;

{ An Android program made with RAD Studio: TThread with Synchronize, a critical section and an event (README.md). Its
  target platform, Android, is in ThreadsDemo.dof. }

uses
  Forms,
  ThreadsMain in 'ThreadsMain.pas' {ThreadsForm};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Threads Demo';
  Application.CreateForm(TThreadsForm, ThreadsForm);
  Application.Run;
end.
