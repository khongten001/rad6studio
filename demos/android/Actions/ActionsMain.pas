{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit ActionsMain;

{ Actions and a few more controls: an action list whose actions are shared by buttons, a check box and the menu - their
  captions, checks and enabled states follow the actions, OnUpdate enabling Clear only while there is a note -; a scroll
  bar and a colour box styling a static text; labeled edits for a note. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ActnList,
  Menus;

type
  TActionsForm = class(TForm)
    LabelTitle: TLabel;
    EditTitle: TLabeledEdit;
    EditNote: TLabeledEdit;
    ButtonAdd: TButton;
    ButtonClear: TButton;
    CheckBold: TCheckBox;
    ListNotes: TListBox;
    LabelSize: TLabel;
    ScrollSize: TScrollBar;
    LabelColor: TLabel;
    ColorText: TColorBox;
    StaticPreview: TStaticText;
    LabelStatus: TLabel;
    ActionList1: TActionList;
    ActionAdd: TAction;
    ActionClear: TAction;
    ActionBold: TAction;
    MainMenu1: TMainMenu;
    MenuNotes: TMenuItem;
    MenuAdd: TMenuItem;
    MenuClear: TMenuItem;
    MenuBold: TMenuItem;
    procedure ActionAddExecute(Sender: TObject);
    procedure ActionAddUpdate(Sender: TObject);
    procedure ActionClearExecute(Sender: TObject);
    procedure ActionClearUpdate(Sender: TObject);
    procedure ActionBoldExecute(Sender: TObject);
    procedure ScrollSizeChange(Sender: TObject);
    procedure ColorTextChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    procedure ShowPreview;
  end;

var
  ActionsForm: TActionsForm;

implementation

{$R *.dfm}

procedure TActionsForm.FormCreate(Sender: TObject);
begin
  ShowPreview;
end;

{ a note added: its title and text, the edits emptied }
procedure TActionsForm.ActionAddExecute(Sender: TObject);
begin
  ListNotes.Items.Add(EditTitle.Text + ': ' + EditNote.Text);
  EditTitle.Text := '';
  EditNote.Text := '';
  LabelStatus.Caption := Format('%d notes', [ListNotes.Items.Count]);
end;

{ Add only with a title: brought up to date while the program is idle }
procedure TActionsForm.ActionAddUpdate(Sender: TObject);
begin
  ActionAdd.Enabled := EditTitle.Text <> '';
end;

procedure TActionsForm.ActionClearExecute(Sender: TObject);
begin
  ListNotes.Items.Clear;
  LabelStatus.Caption := 'No notes';
end;

procedure TActionsForm.ActionClearUpdate(Sender: TObject);
begin
  ActionClear.Enabled := ListNotes.Items.Count > 0;
end;

{ AutoCheck has checked or unchecked the action - its check box and menu item follow it }
procedure TActionsForm.ActionBoldExecute(Sender: TObject);
begin
  ShowPreview;
end;

procedure TActionsForm.ScrollSizeChange(Sender: TObject);
begin
  ShowPreview;
end;

procedure TActionsForm.ColorTextChange(Sender: TObject);
begin
  ShowPreview;
end;

procedure TActionsForm.ShowPreview;
begin
  StaticPreview.Font.Size := ScrollSize.Position;
  StaticPreview.Font.Color := ColorText.Selected;
  if ActionBold.Checked then StaticPreview.Font.Style := [fsBold] else StaticPreview.Font.Style := [];
  LabelSize.Caption := Format('Size %d', [ScrollSize.Position]);
end;

end.