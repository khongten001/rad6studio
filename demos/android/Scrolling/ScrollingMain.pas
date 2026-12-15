{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit ScrollingMain;

{ A form taller than a phone's screen: a list of tasks to tick between a tool bar - a panel aligned to the top - and a
  status bar aligned to the bottom. On the device the form scrolls and the two bars stay at the screen's edges; on
  Windows, AutoScroll gives the window scroll bars when it is shorter than the form. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls;

type
  TScrollingForm = class(TForm)
    PanelTools: TPanel;
    ButtonCheckAll: TButton;
    ButtonClear: TButton;
    LabelChecked: TLabel;
    LabelInfo: TLabel;
    CheckTask1: TCheckBox;
    CheckTask2: TCheckBox;
    CheckTask3: TCheckBox;
    CheckTask4: TCheckBox;
    CheckTask5: TCheckBox;
    CheckTask6: TCheckBox;
    CheckTask7: TCheckBox;
    CheckTask8: TCheckBox;
    CheckTask9: TCheckBox;
    CheckTask10: TCheckBox;
    CheckTask11: TCheckBox;
    CheckTask12: TCheckBox;
    CheckTask13: TCheckBox;
    CheckTask14: TCheckBox;
    CheckTask15: TCheckBox;
    CheckTask16: TCheckBox;
    CheckTask17: TCheckBox;
    CheckTask18: TCheckBox;
    CheckTask19: TCheckBox;
    CheckTask20: TCheckBox;
    CheckTask21: TCheckBox;
    CheckTask22: TCheckBox;
    CheckTask23: TCheckBox;
    CheckTask24: TCheckBox;
    LabelEnd: TLabel;
    StatusBar1: TStatusBar;
    procedure TaskClick(Sender: TObject);
    procedure ButtonCheckAllClick(Sender: TObject);
    procedure ButtonClearClick(Sender: TObject);
  private
    FSetting: Boolean;
    procedure CheckAll(Checked: Boolean);
    procedure ShowCount;
  end;

var
  ScrollingForm: TScrollingForm;

implementation

{$R *.dfm}

{ the tasks ticked, in the tool bar }
procedure TScrollingForm.ShowCount;
var
  I, N: Integer;
begin
  N := 0;
  for I := 0 to ComponentCount - 1 do
    if (Components[I] is TCheckBox) and TCheckBox(Components[I]).Checked then Inc(N);
  LabelChecked.Caption := Format('Done: %d of 24', [N]);
end;

procedure TScrollingForm.TaskClick(Sender: TObject);
begin
  if FSetting then Exit;
  if TCheckBox(Sender).Checked then StatusBar1.SimpleText := 'Done: ' + TCheckBox(Sender).Caption
  else StatusBar1.SimpleText := 'Not done: ' + TCheckBox(Sender).Caption;
  ShowCount;
end;

{ every task ticked or cleared at once; their OnClick, which setting Checked fires, is skipped meanwhile }
procedure TScrollingForm.CheckAll(Checked: Boolean);
var
  I: Integer;
begin
  FSetting := True;
  try
    for I := 0 to ComponentCount - 1 do
      if Components[I] is TCheckBox then TCheckBox(Components[I]).Checked := Checked;
  finally
    FSetting := False;
  end;
  ShowCount;
end;

procedure TScrollingForm.ButtonCheckAllClick(Sender: TObject);
begin
  CheckAll(True);
  StatusBar1.SimpleText := 'Every task done';
end;

procedure TScrollingForm.ButtonClearClick(Sender: TObject);
begin
  CheckAll(False);
  StatusBar1.SimpleText := 'Every task cleared';
end;

end.
