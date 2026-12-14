{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit FormsSecond;

{ A second form, shown with Show: it fills the screen over the main form; Close or Back closes it and the main form
  shows again. Its OnShow and OnClose go into the main form's list. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls;

type
  TSecondForm = class(TForm)
    LabelTitle: TLabel;
    LabelInfo: TLabel;
    LabelShown: TLabel;
    ButtonClose: TButton;
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure ButtonCloseClick(Sender: TObject);
  private
    FShown: Integer;
  end;

var
  SecondForm: TSecondForm;

implementation

uses
  FormsMain;

{$R *.dfm}

procedure TSecondForm.FormShow(Sender: TObject);
begin
  Inc(FShown);
  if FShown = 1 then LabelShown.Caption := 'Shown once' else LabelShown.Caption := Format('Shown %d times', [FShown]);
  FormsMainForm.Log('Second form: OnShow');
end;

procedure TSecondForm.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FormsMainForm.Log('Second form: OnClose');
end;

procedure TSecondForm.ButtonCloseClick(Sender: TObject);
begin
  Close;
end;

end.
