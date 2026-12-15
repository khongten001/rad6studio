{**********************************************************}
{                                                          }
{     RAD Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                }
{                                                          }
{**********************************************************}

unit MoreMain;

{ More of Delphi 6's controls on Android: speed buttons of groups style a sample text, a check list box is a to-do
  list, a tree view of folders shows images an image list holds (drawn when the form is made), date and time pickers
  open Android's dialogs, an up-down control steps a quantity, a string grid is edited and totals itself, a splitter
  sizes two panels, a scroll box holds shapes that scroll sideways, and bitmap buttons reset the form and tell about
  it. The status line under them says what happened last. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  CheckLst, Grids, ImgList;

type
  TMoreMainForm = class(TForm)
    LabelTitle: TLabel;
    SpeedBold: TSpeedButton;
    SpeedItalic: TSpeedButton;
    SpeedLeft: TSpeedButton;
    SpeedCenter: TSpeedButton;
    SpeedRight: TSpeedButton;
    LabelSample: TLabel;
    CheckListToDo: TCheckListBox;
    TreeFolders: TTreeView;
    PickerDate: TDateTimePicker;
    PickerTime: TDateTimePicker;
    LabelQuantity: TLabel;
    EditQuantity: TEdit;
    UpDownQuantity: TUpDown;
    GridOrder: TStringGrid;
    PanelSides: TPanel;
    PanelLeft: TPanel;
    SplitterSides: TSplitter;
    PanelRight: TPanel;
    ScrollShapes: TScrollBox;
    Shape1: TShape;
    Shape2: TShape;
    Shape3: TShape;
    Shape4: TShape;
    Shape5: TShape;
    Shape6: TShape;
    BitBtnReset: TBitBtn;
    BitBtnHelp: TBitBtn;
    LabelStatus: TLabel;
    ImageFolders: TImageList;
    procedure FormCreate(Sender: TObject);
    procedure SpeedStyleClick(Sender: TObject);
    procedure SpeedAlignClick(Sender: TObject);
    procedure CheckListToDoClickCheck(Sender: TObject);
    procedure TreeFoldersChange(Sender: TObject; Node: TTreeNode);
    procedure PickerChange(Sender: TObject);
    procedure UpDownQuantityClick(Sender: TObject; Button: TUDBtnType);
    procedure GridOrderSetEditText(Sender: TObject; ACol, ARow: Integer; const Value: string);
    procedure SplitterSidesMoved(Sender: TObject);
    procedure BitBtnResetClick(Sender: TObject);
    procedure BitBtnHelpClick(Sender: TObject);
  private
    procedure FillTree;
    procedure FillGrid;
    procedure Total;
  end;

var
  MoreMainForm: TMoreMainForm;

implementation

{$R *.dfm}

{ a folder's and a file's image, drawn on bitmaps and added to the image list, white as their transparent colour }
procedure TMoreMainForm.FormCreate(Sender: TObject);
var
  B: TBitmap;
begin
  { this form is no modal one: its Reset button's kind leaves it no result to set }
  BitBtnReset.ModalResult := mrNone;
  B := TBitmap.Create;
  try
    B.Width := 16;
    B.Height := 16;
    B.Canvas.Brush.Color := clWhite;
    B.Canvas.FillRect(Rect(0, 0, 16, 16));
    B.Canvas.Pen.Color := $00007CB4;
    B.Canvas.Brush.Color := $0047C8F5;
    B.Canvas.RoundRect(1, 3, 15, 14, 3, 3);
    ImageFolders.AddMasked(B, clWhite);
    B.Canvas.Brush.Color := clWhite;
    B.Canvas.FillRect(Rect(0, 0, 16, 16));
    B.Canvas.Pen.Color := clGray;
    B.Canvas.Brush.Color := $00F5F0EA;
    B.Canvas.Rectangle(3, 1, 13, 15);
    ImageFolders.AddMasked(B, clWhite);
  finally
    B.Free;
  end;
  TreeFolders.Images := ImageFolders;
  FillTree;
  FillGrid;
end;

procedure TMoreMainForm.FillTree;

  function Add(Parent: TTreeNode; const Text: string; Folder: Boolean): TTreeNode;
  begin
    Result := TreeFolders.Items.AddChild(Parent, Text);
    if Folder then Result.ImageIndex := 0 else Result.ImageIndex := 1;
  end;

var
  Docs, Pics: TTreeNode;
begin
  TreeFolders.Items.Clear;
  Docs := Add(nil, 'Documents', True);
  Add(Docs, 'Letter.txt', False);
  Add(Docs, 'Budget.csv', False);
  Pics := Add(nil, 'Pictures', True);
  Add(Pics, 'Holiday.jpg', False);
  Add(nil, 'Notes.txt', False);
  Docs.Expand(False);
end;

procedure TMoreMainForm.FillGrid;
const
  Items: array[1..3] of string = ('Pencils', 'Paper', 'Ink');
  Qty: array[1..3] of string = ('10', '2', '1');
  Price: array[1..3] of string = ('0.50', '4.00', '7.25');
var
  R: Integer;
begin
  GridOrder.Cells[0, 0] := 'Item';
  GridOrder.Cells[1, 0] := 'Qty';
  GridOrder.Cells[2, 0] := 'Price';
  for R := 1 to 3 do
  begin
    GridOrder.Cells[0, R] := Items[R];
    GridOrder.Cells[1, R] := Qty[R];
    GridOrder.Cells[2, R] := Price[R];
  end;
  Total;
end;

{ the order's total under its rows }
procedure TMoreMainForm.Total;
var
  R: Integer;
  Sum: Double;
begin
  Sum := 0;
  for R := 1 to 3 do
    Sum := Sum + StrToIntDef(GridOrder.Cells[1, R], 0) * StrToFloatDef(GridOrder.Cells[2, R], 0);
  GridOrder.Cells[0, 4] := 'Total';
  GridOrder.Cells[2, 4] := FormatFloat('0.00', Sum);
end;

procedure TMoreMainForm.SpeedStyleClick(Sender: TObject);
var
  S: TFontStyles;
begin
  S := [];
  if SpeedBold.Down then Include(S, fsBold);
  if SpeedItalic.Down then Include(S, fsItalic);
  LabelSample.Font.Style := S;
  LabelStatus.Caption := 'Style changed';
end;

procedure TMoreMainForm.SpeedAlignClick(Sender: TObject);
begin
  if SpeedLeft.Down then LabelSample.Left := 8
  else if SpeedCenter.Down then LabelSample.Left := (ClientWidth - LabelSample.Width) div 2
  else LabelSample.Left := ClientWidth - LabelSample.Width - 8;
  LabelStatus.Caption := 'Aligned';
end;

procedure TMoreMainForm.CheckListToDoClickCheck(Sender: TObject);
var
  I, Done: Integer;
begin
  Done := 0;
  for I := 0 to CheckListToDo.Items.Count - 1 do
    if CheckListToDo.Checked[I] then Inc(Done);
  LabelStatus.Caption := Format('%d of %d done', [Done, CheckListToDo.Items.Count]);
end;

procedure TMoreMainForm.TreeFoldersChange(Sender: TObject; Node: TTreeNode);
begin
  if Node <> nil then LabelStatus.Caption := 'Chose ' + Node.Text;
end;

procedure TMoreMainForm.PickerChange(Sender: TObject);
begin
  LabelStatus.Caption := 'Meeting on ' + DateToStr(PickerDate.Date) + ' at ' + FormatDateTime('hh:nn', PickerTime.Time);
end;

procedure TMoreMainForm.UpDownQuantityClick(Sender: TObject; Button: TUDBtnType);
begin
  LabelStatus.Caption := 'Quantity ' + IntToStr(UpDownQuantity.Position);
end;

{ a cell typed into: the total again }
procedure TMoreMainForm.GridOrderSetEditText(Sender: TObject; ACol, ARow: Integer; const Value: string);
begin
  Total;
  LabelStatus.Caption := 'Order changed';
end;

procedure TMoreMainForm.SplitterSidesMoved(Sender: TObject);
begin
  LabelStatus.Caption := 'Left side ' + IntToStr(PanelLeft.Width) + ' wide';
end;

procedure TMoreMainForm.BitBtnResetClick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to CheckListToDo.Items.Count - 1 do CheckListToDo.Checked[I] := False;
  UpDownQuantity.Position := 1;
  FillTree;
  FillGrid;
  LabelStatus.Caption := 'Reset';
end;

procedure TMoreMainForm.BitBtnHelpClick(Sender: TObject);
begin
  ShowMessage('Tap the controls: tick the to-do list, open the folders, choose a date and a time, step the ' +
    'quantity, tap a grid cell twice to edit it, drag the line between the panels, scroll the shapes sideways.');
end;

end.