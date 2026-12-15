{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit FormsFrame;

{ A frame: a title, a count and two buttons - its own .dfm's controls and its own handlers, the same in every place the
  frame is put. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls;

type
  TCounterFrame = class(TFrame)
    LabelTitle: TLabel;
    LabelCount: TLabel;
    ButtonAdd: TButton;
    ButtonReset: TButton;
    procedure ButtonAddClick(Sender: TObject);
    procedure ButtonResetClick(Sender: TObject);
  private
    FCount: Integer;
    procedure ShowCount;
  end;

implementation

{$R *.dfm}

procedure TCounterFrame.ShowCount;
begin
  LabelCount.Caption := Format('Taps: %d', [FCount]);
end;

procedure TCounterFrame.ButtonAddClick(Sender: TObject);
begin
  Inc(FCount);
  ShowCount;
end;

procedure TCounterFrame.ButtonResetClick(Sender: TObject);
begin
  FCount := 0;
  ShowCount;
end;

end.