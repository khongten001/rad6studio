{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit CanvasMain;

{ A sketch pad: a finger draws on a paint box through OnMouseDown, OnMouseMove and OnMouseUp, its strokes kept and
  painted again in OnPaint, in the pen chosen below it; a second paint box draws the canvas' shapes and text; the
  keys of a keyboard come to the form first (KeyPreview) and the characters typed into the edit to its OnKeyPress. }

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls;

type
  { a point of a stroke, in the pen it was drawn with; Start: the stroke begins there }
  TStrokePoint = record
    X, Y: Integer;
    Color: TColor;
    Width: Integer;
    Start: Boolean;
  end;

  TCanvasForm = class(TForm)
    LabelTitle: TLabel;
    PaintPad: TPaintBox;
    GroupBoxPen: TGroupBox;
    RadioBlack: TRadioButton;
    RadioRed: TRadioButton;
    RadioBlue: TRadioButton;
    CheckThick: TCheckBox;
    ButtonClear: TButton;
    LabelTouch: TLabel;
    PaintShapes: TPaintBox;
    GroupBoxKeys: TGroupBox;
    LabelKeys: TLabel;
    EditType: TEdit;
    LabelTyped: TLabel;
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure PaintPadMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PaintPadMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure PaintPadMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PaintPadPaint(Sender: TObject);
    procedure PaintShapesPaint(Sender: TObject);
    procedure ButtonClearClick(Sender: TObject);
    procedure EditTypeKeyPress(Sender: TObject; var Key: Char);
  private
    FPoints: array of TStrokePoint;
    FCount: Integer;
    FDrawing: Boolean;
    procedure AddPoint(X, Y: Integer; Start: Boolean);
  end;

var
  CanvasForm: TCanvasForm;

implementation

{$R *.dfm}

procedure TCanvasForm.AddPoint(X, Y: Integer; Start: Boolean);
begin
  if FCount = Length(FPoints) then SetLength(FPoints, FCount * 2 + 64);
  FPoints[FCount].X := X;
  FPoints[FCount].Y := Y;
  if RadioRed.Checked then FPoints[FCount].Color := clRed
  else if RadioBlue.Checked then FPoints[FCount].Color := clBlue
  else FPoints[FCount].Color := clBlack;
  if CheckThick.Checked then FPoints[FCount].Width := 5 else FPoints[FCount].Width := 2;
  FPoints[FCount].Start := Start;
  Inc(FCount);
  PaintPad.Invalidate;
end;

procedure TCanvasForm.PaintPadMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDrawing := True;
  AddPoint(X, Y, True);
  LabelTouch.Caption := Format('Down at %d, %d', [X, Y]);
end;

procedure TCanvasForm.PaintPadMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if not FDrawing then Exit;
  AddPoint(X, Y, False);
  LabelTouch.Caption := Format('Moving at %d, %d', [X, Y]);
end;

procedure TCanvasForm.PaintPadMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDrawing := False;
  LabelTouch.Caption := Format('Up at %d, %d - %d points', [X, Y, FCount]);
end;

{ the pad's paper and frame, then every stroke in its own pen }
procedure TCanvasForm.PaintPadPaint(Sender: TObject);
var
  C: TCanvas;
  I: Integer;
begin
  C := PaintPad.Canvas;
  C.Pen.Color := clGray;
  C.Pen.Width := 1;
  C.Brush.Color := clWhite;
  C.Rectangle(0, 0, PaintPad.Width, PaintPad.Height);
  if FCount = 0 then
  begin
    C.Font.Color := clGray;
    C.TextOut(12, 12, 'Draw here with your finger');
  end;
  for I := 0 to FCount - 1 do
  begin
    C.Pen.Color := FPoints[I].Color;
    C.Pen.Width := FPoints[I].Width;
    if FPoints[I].Start then
    begin
      C.MoveTo(FPoints[I].X, FPoints[I].Y);
      C.LineTo(FPoints[I].X + 1, FPoints[I].Y);
    end
    else
      C.LineTo(FPoints[I].X, FPoints[I].Y);
  end;
end;

{ the canvas' shapes, filled in the brush and framed in the pen, and text }
procedure TCanvasForm.PaintShapesPaint(Sender: TObject);
var
  C: TCanvas;
begin
  C := PaintShapes.Canvas;
  C.Pen.Width := 2;
  C.Pen.Color := clNavy;
  C.Brush.Color := clYellow;
  C.Ellipse(4, 4, 60, 60);
  C.Brush.Color := clLime;
  C.Rectangle(72, 4, 128, 60);
  C.Brush.Color := clAqua;
  C.RoundRect(140, 4, 196, 60, 16, 16);
  C.Brush.Color := clFuchsia;
  C.Pie(208, 4, 264, 60, 264, 32, 236, 4);
  C.Brush.Style := bsClear;
  C.Font.Color := clMaroon;
  C.TextOut(276, 24, 'Text');
end;

procedure TCanvasForm.ButtonClearClick(Sender: TObject);
begin
  FCount := 0;
  PaintPad.Invalidate;
  LabelTouch.Caption := 'Cleared';
end;

{ every key of a keyboard to the form first (KeyPreview): its virtual key code and the shift keys held }
procedure TCanvasForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  S: string;
begin
  S := Format('Key down: %d', [Key]);
  if Key in [Ord('0')..Ord('9'), Ord('A')..Ord('Z')] then S := S + ' (' + Chr(Key) + ')';
  if ssShift in Shift then S := S + ' + Shift';
  if ssCtrl in Shift then S := S + ' + Ctrl';
  if ssAlt in Shift then S := S + ' + Alt';
  LabelKeys.Caption := S;
end;

{ the character typed, before the edit takes it: a digit is refused }
procedure TCanvasForm.EditTypeKeyPress(Sender: TObject; var Key: Char);
begin
  if Key in ['0'..'9'] then
  begin
    LabelTyped.Caption := 'No digits here';
    Key := #0;
  end
  else if Key >= ' ' then
    LabelTyped.Caption := 'Typed ' + Key;
end;

end.
