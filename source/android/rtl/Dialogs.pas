{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Dialogs;

{ D6 Studio's Dialogs for Android programs: ShowMessage as Android's alert dialog. It does not wait: Android does
  not let the program's thread stop for a dialog. }

interface

procedure ShowMessage(const Msg: string);

implementation

uses
  AndroidApi;

procedure ShowMessage(const Msg: string);
begin
  JAlertDialogBuilder.Create(AndroidActivity).setMessage(Msg).setPositiveButton('OK', nil).show;
end;

end.