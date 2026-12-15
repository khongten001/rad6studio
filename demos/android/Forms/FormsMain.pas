{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit FormsMain;

{ The main form: Show a form puts the second form over it, Ask a name shows the name dialog with ShowModal and reads
  its ModalResult; ShowMessage, MessageDlg and InputQuery wait for their answer; Raise an error raises an exception
  that Application shows while the program goes on. What happened - the forms' events too - is listed newest first,
  with the application's (ApplicationEvents1): the program leaving the front and coming back (another app, the recent
  apps), going to the background (Home) and coming back, and the device's theme switched between light and dark - the
  form's colours follow it. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, AppEvnts, FormsFrame;

type
  TFormsMainForm = class(TForm)
    LabelTitle: TLabel;
    LabelHello: TLabel;
    GroupBoxForms: TGroupBox;
    ButtonSecond: TButton;
    ButtonName: TButton;
    GroupBoxDialogs: TGroupBox;
    ButtonMessage: TButton;
    ButtonConfirm: TButton;
    ButtonInput: TButton;
    ButtonError: TButton;
    LabelLog: TLabel;
    FrameApples: TCounterFrame;
    FramePears: TCounterFrame;
    ListLog: TListBox;
    ApplicationEvents1: TApplicationEvents;
    procedure FormActivate(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure ButtonSecondClick(Sender: TObject);
    procedure ButtonNameClick(Sender: TObject);
    procedure ButtonMessageClick(Sender: TObject);
    procedure ButtonConfirmClick(Sender: TObject);
    procedure ButtonInputClick(Sender: TObject);
    procedure ButtonErrorClick(Sender: TObject);
    procedure ApplicationEvents1Activate(Sender: TObject);
    procedure ApplicationEvents1Deactivate(Sender: TObject);
    procedure ApplicationEvents1Minimize(Sender: TObject);
    procedure ApplicationEvents1Restore(Sender: TObject);
    procedure ApplicationEvents1SettingChange(Sender: TObject; Flag: Integer; const Section: string;
      var Result: Integer);
  public
    procedure Log(const Text: string);
  end;

var
  FormsMainForm: TFormsMainForm;

implementation

uses
  FormsSecond, FormsName;

{$R *.dfm}

procedure TFormsMainForm.Log(const Text: string);
begin
  ListLog.Items.Insert(0, Text);
end;

procedure TFormsMainForm.FormActivate(Sender: TObject);
begin
  Log('Main form: OnActivate');
end;

procedure TFormsMainForm.FormDeactivate(Sender: TObject);
begin
  Log('Main form: OnDeactivate');
end;

procedure TFormsMainForm.ApplicationEvents1Activate(Sender: TObject);
begin
  Log('Application: OnActivate');
end;

procedure TFormsMainForm.ApplicationEvents1Deactivate(Sender: TObject);
begin
  Log('Application: OnDeactivate');
end;

procedure TFormsMainForm.ApplicationEvents1Minimize(Sender: TObject);
begin
  Log('Application: OnMinimize');
end;

procedure TFormsMainForm.ApplicationEvents1Restore(Sender: TObject);
begin
  Log('Application: OnRestore');
end;

{ Windows tells a switch between light and dark this way, Section 'ImmersiveColorSet'; so does Android's runtime }
procedure TFormsMainForm.ApplicationEvents1SettingChange(Sender: TObject; Flag: Integer; const Section: string;
  var Result: Integer);
begin
  if Section = 'ImmersiveColorSet' then Log('Application: the theme switched');
end;

procedure TFormsMainForm.ButtonSecondClick(Sender: TObject);
begin
  SecondForm.Show;
end;

{ ShowModal returns when the dialog sets ModalResult - OK or Cancel, Back for Cancel - and lets itself close }
procedure TFormsMainForm.ButtonNameClick(Sender: TObject);
begin
  if NameForm.ShowModal = mrOk then
  begin
    LabelHello.Caption := 'Hello, ' + NameForm.EditName.Text;
    Log('Name dialog: OK, ' + NameForm.EditName.Text);
  end
  else
    Log('Name dialog: cancelled');
end;

procedure TFormsMainForm.ButtonMessageClick(Sender: TObject);
begin
  ShowMessage('ShowMessage waits until you close it.');
  Log('ShowMessage closed');
end;

procedure TFormsMainForm.ButtonConfirmClick(Sender: TObject);
begin
  case MessageDlg('Save the changes?', mtConfirmation, mbYesNoCancel, 0) of
    mrYes: Log('MessageDlg: Yes');
    mrNo: Log('MessageDlg: No');
  else
    Log('MessageDlg: Cancel');
  end;
end;

procedure TFormsMainForm.ButtonInputClick(Sender: TObject);
var
  S: string;
begin
  S := 'Delphi';
  if InputQuery('InputQuery', 'Your favourite language', S) then Log('InputQuery: ' + S)
  else Log('InputQuery: cancelled');
end;

{ not caught here: Application shows the exception's message and the program goes on, as on Windows }
procedure TFormsMainForm.ButtonErrorClick(Sender: TObject);
begin
  Log('Raising an error');
  raise Exception.Create('Something went wrong - and the program goes on.');
end;

end.
