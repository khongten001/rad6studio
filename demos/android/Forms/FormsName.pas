{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit FormsName;

{ A dialog form (BorderStyle bsDialog): it floats over the main form in a window of its own. Its buttons' ModalResult
  ends ShowModal; OnCloseQuery keeps it open while OK has no name to give. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls;

type
  TNameForm = class(TForm)
    LabelName: TLabel;
    EditName: TEdit;
    ButtonOK: TButton;
    ButtonCancel: TButton;
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  end;

var
  NameForm: TNameForm;

implementation

{$R *.dfm}

procedure TNameForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if (ModalResult = mrOk) and (Trim(EditName.Text) = '') then
  begin
    CanClose := False;
    ShowMessage('Type a name first.');
  end;
end;

end.
