{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit ControlsMain;

{ The standard controls on one phone-sized form, each doing something you can see: buttons, an edit and a memo, check
  boxes and radio buttons, a list box and combo boxes, a radio group, a panel to tap, a timer's clock, a main menu and
  a popup menu (a long press on the title). What happened last is in the line at the foot of the form. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, Menus;

type
  TControlsForm = class(TForm)
    LabelTitle: TLabel;
    LabelClock: TLabel;
    Bevel1: TBevel;
    GroupBoxButtons: TGroupBox;
    ButtonHello: TButton;
    ButtonCount: TButton;
    ButtonLocked: TButton;
    GroupBoxText: TGroupBox;
    LabelName: TLabel;
    EditName: TEdit;
    MemoNotes: TMemo;
    GroupBoxChoices: TGroupBox;
    CheckUnlock: TCheckBox;
    CheckNotes: TCheckBox;
    CheckAlways: TCheckBox;
    RadioSmall: TRadioButton;
    RadioNormal: TRadioButton;
    RadioLarge: TRadioButton;
    GroupBoxLists: TGroupBox;
    LabelPicked: TLabel;
    ListColours: TListBox;
    ComboFruit: TComboBox;
    ComboOff: TComboBox;
    RadioGroupClock: TRadioGroup;
    PanelTap: TPanel;
    Bevel2: TBevel;
    LabelStatus: TLabel;
    Timer1: TTimer;
    MainMenu1: TMainMenu;
    MenuDemo: TMenuItem;
    MenuAbout: TMenuItem;
    MenuReset: TMenuItem;
    PopupMenu1: TPopupMenu;
    PopupAbout: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure ButtonHelloClick(Sender: TObject);
    procedure ButtonCountClick(Sender: TObject);
    procedure ButtonLockedClick(Sender: TObject);
    procedure EditNameChange(Sender: TObject);
    procedure CheckUnlockClick(Sender: TObject);
    procedure CheckNotesClick(Sender: TObject);
    procedure NotesSizeClick(Sender: TObject);
    procedure ListColoursClick(Sender: TObject);
    procedure ComboFruitChange(Sender: TObject);
    procedure RadioGroupClockClick(Sender: TObject);
    procedure PanelTapClick(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure MenuAboutClick(Sender: TObject);
    procedure MenuResetClick(Sender: TObject);
  private
    FCount: Integer;
    FTaps: Integer;
    procedure Status(const Text: string);
  end;

var
  ControlsForm: TControlsForm;

implementation

{$R *.dfm}

procedure TControlsForm.FormCreate(Sender: TObject);
begin
  Timer1Timer(Self);
  Status('Ready');
end;

procedure TControlsForm.Status(const Text: string);
begin
  LabelStatus.Caption := Text;
end;

procedure TControlsForm.ButtonHelloClick(Sender: TObject);
begin
  ShowMessage('Hello, ' + EditName.Text + '!');
  Status('Said hello to ' + EditName.Text);
end;

procedure TControlsForm.ButtonCountClick(Sender: TObject);
begin
  Inc(FCount);
  ButtonCount.Caption := Format('Count: %d', [FCount]);
  Status(Format('Counted to %d', [FCount]));
end;

procedure TControlsForm.ButtonLockedClick(Sender: TObject);
begin
  Status('The third button works now');
end;

procedure TControlsForm.EditNameChange(Sender: TObject);
begin
  Status('Hello will greet ' + EditName.Text);
end;

procedure TControlsForm.CheckUnlockClick(Sender: TObject);
begin
  ButtonLocked.Enabled := CheckUnlock.Checked;
  if CheckUnlock.Checked then
  begin
    ButtonLocked.Caption := 'Unlocked';
    Status('The third button is unlocked');
  end
  else
  begin
    ButtonLocked.Caption := 'Locked';
    Status('The third button is locked');
  end;
end;

procedure TControlsForm.CheckNotesClick(Sender: TObject);
begin
  MemoNotes.Visible := CheckNotes.Checked;
  if CheckNotes.Checked then Status('The notes are shown') else Status('The notes are hidden');
end;

{ the notes' font: 7, 8 or 10 points }
procedure TControlsForm.NotesSizeClick(Sender: TObject);
begin
  if Sender = RadioSmall then MemoNotes.Font.Size := 7
  else if Sender = RadioLarge then MemoNotes.Font.Size := 10
  else MemoNotes.Font.Size := 8;
  Status(TRadioButton(Sender).Caption);
end;

procedure TControlsForm.ListColoursClick(Sender: TObject);
begin
  if ListColours.ItemIndex < 0 then Exit;
  LabelPicked.Caption := 'Colour: ' + ListColours.Items[ListColours.ItemIndex];
  Status('Picked ' + ListColours.Items[ListColours.ItemIndex]);
end;

procedure TControlsForm.ComboFruitChange(Sender: TObject);
begin
  LabelPicked.Caption := 'Fruit: ' + ComboFruit.Text;
  Status('Picked ' + ComboFruit.Text);
end;

procedure TControlsForm.RadioGroupClockClick(Sender: TObject);
begin
  if RadioGroupClock.ItemIndex = 1 then Timer1.Interval := 5000 else Timer1.Interval := 1000;
  Status('The clock ticks ' + LowerCase(RadioGroupClock.Items[RadioGroupClock.ItemIndex]));
end;

procedure TControlsForm.PanelTapClick(Sender: TObject);
begin
  Inc(FTaps);
  if FTaps = 1 then PanelTap.Caption := 'Tapped once'
  else PanelTap.Caption := Format('Tapped %d times', [FTaps]);
end;

procedure TControlsForm.Timer1Timer(Sender: TObject);
begin
  LabelClock.Caption := 'It is ' + FormatDateTime('hh:nn:ss', Now);
end;

procedure TControlsForm.MenuAboutClick(Sender: TObject);
begin
  ShowMessage('The standard controls of RAD Studio''s Android runtime, designed in RAD Studio''s form designer and ' +
    'compiled by its Android compiler.');
end;

{ the counters back to nothing, once the user says so: MessageDlg waits for the answer }
procedure TControlsForm.MenuResetClick(Sender: TObject);
begin
  if MessageDlg('Reset the counters?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  FCount := 0;
  FTaps := 0;
  ButtonCount.Caption := 'Count';
  PanelTap.Caption := 'Tap me';
  LabelPicked.Caption := 'Pick a colour or a fruit';
  Status('Reset');
end;

end.
