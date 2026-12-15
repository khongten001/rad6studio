{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit Grids;

{ D6 Studio's Grids for Android programs: Delphi 7's TDrawGrid and TStringGrid with the VCL's properties and events,
  drawn on their canvas at Windows' places - a 2 px border, each cell followed by its grid line, a string grid's text
  2 px into its cell - in Material 3's look: an outlined field, the fixed cells in FixedColor, the lines in the outline
  variant colour, the selected cells in Material's colours of a selection. A drag scrolls the cells past the fixed ones;
  a tap selects a cell (OnSelectCell may refuse it), then OnClick; with goEditing a tap on the selected cell edits its
  text in an input box (OnGetEditText, OnSetEditText). }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, AndroidApi, MaterialRoles;

type
  TGridOption = (goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect, goDrawFocusSelected,
    goRowSizing, goColSizing, goRowMoving, goColMoving, goEditing, goTabs, goRowSelect, goAlwaysShowEditor,
    goThumbTracking);
  TGridOptions = set of TGridOption;
  TGridDrawState = set of (gdSelected, gdFocused, gdFixed);
  TGridCoord = record
    X, Y: Longint;
  end;
  TGridRect = record
    Left, Top, Right, Bottom: Longint;
  end;

  TDrawCellEvent = procedure(Sender: TObject; ACol, ARow: Longint; Rect: TRect; State: TGridDrawState) of object;
  TSelectCellEvent = procedure(Sender: TObject; ACol, ARow: Longint; var CanSelect: Boolean) of object;
  TGetEditEvent = procedure(Sender: TObject; ACol, ARow: Longint; var Value: string) of object;
  TSetEditEvent = procedure(Sender: TObject; ACol, ARow: Longint; const Value: string) of object;

  TCustomGrid = class(TDrawnControl)
  private
    FColCount, FRowCount, FFixedCols, FFixedRows: Integer;
    FDefaultColWidth, FDefaultRowHeight, FGridLineWidth: Integer;
    FColWidths, FRowHeights: array of Integer;
    FOptions: TGridOptions;
    FCol, FRow: Integer;
    FSelection: TGridRect;
    FScrollX, FScrollY: Integer;    // the scrolled cells' offset, in form pixels
    FFixedColor: TColor;
    FDefaultDrawing: Boolean;
    FScrollBars: TScrollStyle;
    FBorderStyle: Integer;          // 0 none, 1 single
    FDownX, FDownY, FLastX, FLastY: Integer;
    FMoved: Boolean;
    FOnDrawCell: TDrawCellEvent;
    FOnSelectCell: TSelectCellEvent;
    FOnTopLeftChanged: TNotifyEvent;
    FOnGetEditText: TGetEditEvent;
    FOnSetEditText: TSetEditEvent;
    procedure SetColCount(Value: Integer);
    procedure SetRowCount(Value: Integer);
    procedure SetFixedCols(Value: Integer);
    procedure SetFixedRows(Value: Integer);
    procedure SetDefaultColWidth(Value: Integer);
    procedure SetDefaultRowHeight(Value: Integer);
    function GetColWidths(Index: Longint): Integer;
    procedure SetColWidths(Index: Longint; Value: Integer);
    function GetRowHeights(Index: Longint): Integer;
    procedure SetRowHeights(Index: Longint; Value: Integer);
    procedure SetOptions(Value: TGridOptions);
    procedure SetCol(Value: Longint);
    procedure SetRow(Value: Longint);
    function GetTopRow: Longint;
    procedure SetTopRow(Value: Longint);
    function GetLeftCol: Longint;
    procedure SetLeftCol(Value: Longint);
    function GetVisibleColCount: Integer;
    function GetVisibleRowCount: Integer;
    procedure SetFixedColor(Value: TColor);
    { the cells' extent from the first to cell Count (exclusive), lines included }
    function ColsWidth(Count: Integer): Integer;
    function RowsHeight(Count: Integer): Integer;
    { the scrolled offset kept within the cells }
    procedure Clamp;
    function Border: Integer;
    { the column or row at X or Y of the control (-1: none) }
    function ColAt(X: Integer): Integer;
    function RowAt(Y: Integer): Integer;
    procedure Edit(ACol, ARow: Longint);
    procedure Select(C, R: Longint);
  protected
    procedure UpdateView; override;
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    { a cell drawn: the default drawing of the class, then OnDrawCell }
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); virtual;
    function SelectCell(ACol, ARow: Longint): Boolean; virtual;
    function GetEditText(ACol, ARow: Longint): string; virtual;
    procedure SetEditText(ACol, ARow: Longint; const Value: string); virtual;
    procedure SizeChanged(OldColCount, OldRowCount: Longint); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    { the cell's place in the control (an empty one when it is not shown) }
    function CellRect(ACol, ARow: Longint): TRect;
    procedure MouseToCell(X, Y: Integer; var ACol, ARow: Longint);
    function MouseCoord(X, Y: Integer): TGridCoord;
    property ColCount: Integer read FColCount write SetColCount;
    property RowCount: Integer read FRowCount write SetRowCount;
    property FixedCols: Integer read FFixedCols write SetFixedCols;
    property FixedRows: Integer read FFixedRows write SetFixedRows;
    property DefaultColWidth: Integer read FDefaultColWidth write SetDefaultColWidth;
    property DefaultRowHeight: Integer read FDefaultRowHeight write SetDefaultRowHeight;
    property ColWidths[Index: Longint]: Integer read GetColWidths write SetColWidths;
    property RowHeights[Index: Longint]: Integer read GetRowHeights write SetRowHeights;
    property GridLineWidth: Integer read FGridLineWidth write FGridLineWidth;
    property Options: TGridOptions read FOptions write SetOptions;
    property Col: Longint read FCol write SetCol;
    property Row: Longint read FRow write SetRow;
    property Selection: TGridRect read FSelection;
    property TopRow: Longint read GetTopRow write SetTopRow;
    property LeftCol: Longint read GetLeftCol write SetLeftCol;
    property VisibleColCount: Integer read GetVisibleColCount;
    property VisibleRowCount: Integer read GetVisibleRowCount;
    property FixedColor: TColor read FFixedColor write SetFixedColor;
    property DefaultDrawing: Boolean read FDefaultDrawing write FDefaultDrawing;
    property ScrollBars: TScrollStyle read FScrollBars write FScrollBars;
    property OnDrawCell: TDrawCellEvent read FOnDrawCell write FOnDrawCell;
    property OnSelectCell: TSelectCellEvent read FOnSelectCell write FOnSelectCell;
    property OnTopLeftChanged: TNotifyEvent read FOnTopLeftChanged write FOnTopLeftChanged;
    property OnGetEditText: TGetEditEvent read FOnGetEditText write FOnGetEditText;
    property OnSetEditText: TSetEditEvent read FOnSetEditText write FOnSetEditText;
  end;

  TDrawGrid = class(TCustomGrid)
  end;

  TStringGrid = class(TDrawGrid)
  private
    FCells: array of array of string;
    FObjects: array of array of TObject;
    procedure Fit;
    function GetCells(ACol, ARow: Integer): string;
    procedure SetCells(ACol, ARow: Integer; const Value: string);
    function GetObjects(ACol, ARow: Integer): TObject;
    procedure SetObjects(ACol, ARow: Integer; Value: TObject);
  protected
    { the VCL's: the text 2 px into the cell }
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
    function GetEditText(ACol, ARow: Longint): string; override;
    procedure SetEditText(ACol, ARow: Longint; const Value: string); override;
    procedure SizeChanged(OldColCount, OldRowCount: Longint); override;
  public
    property Cells[ACol, ARow: Integer]: string read GetCells write SetCells;
    property Objects[ACol, ARow: Integer]: TObject read GetObjects write SetObjects;
  end;

implementation

uses
  Forms;

{ ---- TCustomGrid ---- }

constructor TCustomGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 320;
  Height := 120;
  Color := clWindow;
  FColCount := 5;
  FRowCount := 5;
  FFixedCols := 1;
  FFixedRows := 1;
  FDefaultColWidth := 64;
  FDefaultRowHeight := 24;
  FGridLineWidth := 1;
  FOptions := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect];
  FCol := 1;
  FRow := 1;
  FSelection.Left := 1;
  FSelection.Top := 1;
  FSelection.Right := 1;
  FSelection.Bottom := 1;
  FFixedColor := clBtnFace;
  FDefaultDrawing := True;
  FScrollBars := ssBoth;
  FBorderStyle := 1;
end;

function TCustomGrid.Border: Integer;
begin
  Result := 2 * FBorderStyle;
end;

procedure TCustomGrid.SetColCount(Value: Integer);
var
  Old: Integer;
begin
  if Value < 1 then Value := 1;
  Old := FColCount;
  FColCount := Value;
  if FFixedCols >= Value then FFixedCols := Value - 1;
  if FCol >= Value then FCol := Value - 1;
  SizeChanged(Old, FRowCount);
  Changed;
end;

procedure TCustomGrid.SetRowCount(Value: Integer);
var
  Old: Integer;
begin
  if Value < 1 then Value := 1;
  Old := FRowCount;
  FRowCount := Value;
  if FFixedRows >= Value then FFixedRows := Value - 1;
  if FRow >= Value then FRow := Value - 1;
  SizeChanged(FColCount, Old);
  Changed;
end;

procedure TCustomGrid.SizeChanged(OldColCount, OldRowCount: Longint);
begin
end;

procedure TCustomGrid.SetFixedCols(Value: Integer);
begin
  FFixedCols := Value;
  if FCol < Value then FCol := Value;
  Changed;
end;

procedure TCustomGrid.SetFixedRows(Value: Integer);
begin
  FFixedRows := Value;
  if FRow < Value then FRow := Value;
  Changed;
end;

procedure TCustomGrid.SetDefaultColWidth(Value: Integer);
begin
  FDefaultColWidth := Value;
  FColWidths := nil;
  Changed;
end;

procedure TCustomGrid.SetDefaultRowHeight(Value: Integer);
begin
  FDefaultRowHeight := Value;
  FRowHeights := nil;
  Changed;
end;

function TCustomGrid.GetColWidths(Index: Longint): Integer;
begin
  if Index < Length(FColWidths) then Result := FColWidths[Index] else Result := FDefaultColWidth;
end;

procedure TCustomGrid.SetColWidths(Index: Longint; Value: Integer);
var
  I, Old: Integer;
begin
  Old := Length(FColWidths);
  if Index >= Old then
  begin
    SetLength(FColWidths, Index + 1);
    for I := Old to Index do FColWidths[I] := FDefaultColWidth;
  end;
  FColWidths[Index] := Value;
  Changed;
end;

function TCustomGrid.GetRowHeights(Index: Longint): Integer;
begin
  if Index < Length(FRowHeights) then Result := FRowHeights[Index] else Result := FDefaultRowHeight;
end;

procedure TCustomGrid.SetRowHeights(Index: Longint; Value: Integer);
var
  I, Old: Integer;
begin
  Old := Length(FRowHeights);
  if Index >= Old then
  begin
    SetLength(FRowHeights, Index + 1);
    for I := Old to Index do FRowHeights[I] := FDefaultRowHeight;
  end;
  FRowHeights[Index] := Value;
  Changed;
end;

procedure TCustomGrid.SetOptions(Value: TGridOptions);
begin
  FOptions := Value;
  Select(FCol, FRow);
  Changed;
end;

procedure TCustomGrid.SetFixedColor(Value: TColor);
begin
  FFixedColor := Value;
  Changed;
end;

function TCustomGrid.ColsWidth(Count: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do Inc(Result, ColWidths[I] + FGridLineWidth);
end;

function TCustomGrid.RowsHeight(Count: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do Inc(Result, RowHeights[I] + FGridLineWidth);
end;

procedure TCustomGrid.Clamp;
var
  Most: Integer;
begin
  Most := ColsWidth(FColCount) - (Width - 2 * Border);
  if FScrollX > Most then FScrollX := Most;
  if FScrollX < 0 then FScrollX := 0;
  Most := RowsHeight(FRowCount) - (Height - 2 * Border);
  if FScrollY > Most then FScrollY := Most;
  if FScrollY < 0 then FScrollY := 0;
end;

function TCustomGrid.CellRect(ACol, ARow: Longint): TRect;
var
  X, Y: Integer;
begin
  X := Border + ColsWidth(ACol);
  if ACol >= FFixedCols then Dec(X, FScrollX);
  Y := Border + RowsHeight(ARow);
  if ARow >= FFixedRows then Dec(Y, FScrollY);
  Result := Rect(X, Y, X + ColWidths[ACol], Y + RowHeights[ARow]);
end;

function TCustomGrid.ColAt(X: Integer): Integer;
var
  I: Integer;
  R: TRect;
begin
  Result := -1;
  for I := 0 to FColCount - 1 do
  begin
    R := CellRect(I, 0);
    if (I >= FFixedCols) and (X < Border + ColsWidth(FFixedCols)) then Continue;
    if (X >= R.Left) and (X < R.Right + FGridLineWidth) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

function TCustomGrid.RowAt(Y: Integer): Integer;
var
  I: Integer;
  R: TRect;
begin
  Result := -1;
  for I := 0 to FRowCount - 1 do
  begin
    R := CellRect(0, I);
    if (I >= FFixedRows) and (Y < Border + RowsHeight(FFixedRows)) then Continue;
    if (Y >= R.Top) and (Y < R.Bottom + FGridLineWidth) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

procedure TCustomGrid.MouseToCell(X, Y: Integer; var ACol, ARow: Longint);
begin
  ACol := ColAt(X);
  ARow := RowAt(Y);
end;

function TCustomGrid.MouseCoord(X, Y: Integer): TGridCoord;
begin
  Result.X := ColAt(X);
  Result.Y := RowAt(Y);
end;

function TCustomGrid.GetTopRow: Longint;
begin
  Result := FFixedRows;
  while (Result < FRowCount - 1) and (RowsHeight(Result + 1) - RowsHeight(FFixedRows) <= FScrollY) do Inc(Result);
end;

procedure TCustomGrid.SetTopRow(Value: Longint);
begin
  FScrollY := RowsHeight(Value) - RowsHeight(FFixedRows);
  Clamp;
  Changed;
  if Assigned(FOnTopLeftChanged) then FOnTopLeftChanged(Self);
end;

function TCustomGrid.GetLeftCol: Longint;
begin
  Result := FFixedCols;
  while (Result < FColCount - 1) and (ColsWidth(Result + 1) - ColsWidth(FFixedCols) <= FScrollX) do Inc(Result);
end;

procedure TCustomGrid.SetLeftCol(Value: Longint);
begin
  FScrollX := ColsWidth(Value) - ColsWidth(FFixedCols);
  Clamp;
  Changed;
  if Assigned(FOnTopLeftChanged) then FOnTopLeftChanged(Self);
end;

function TCustomGrid.GetVisibleColCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := LeftCol to FColCount - 1 do
    if CellRect(I, 0).Right <= Width - Border then Inc(Result);
end;

function TCustomGrid.GetVisibleRowCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := TopRow to FRowCount - 1 do
    if CellRect(0, I).Bottom <= Height - Border then Inc(Result);
end;

function TCustomGrid.SelectCell(ACol, ARow: Longint): Boolean;
begin
  Result := True;
  if Assigned(FOnSelectCell) then FOnSelectCell(Self, ACol, ARow, Result);
end;

{ the selection: cell C, R - with goRowSelect its whole row past the fixed columns, as the VCL's }
procedure TCustomGrid.Select(C, R: Longint);
begin
  if goRowSelect in FOptions then
  begin
    FSelection.Left := FFixedCols;
    FSelection.Right := FColCount - 1;
  end
  else
  begin
    FSelection.Left := C;
    FSelection.Right := C;
  end;
  FSelection.Top := R;
  FSelection.Bottom := R;
end;

{ as the VCL's: a move only to another cell, which SelectCell may refuse }
procedure TCustomGrid.SetCol(Value: Longint);
begin
  if Value = FCol then Exit;
  if (Value < FFixedCols) or (Value >= FColCount) or not SelectCell(Value, FRow) then Exit;
  FCol := Value;
  Select(Value, FRow);
  Changed;
end;

procedure TCustomGrid.SetRow(Value: Longint);
begin
  if Value = FRow then Exit;
  if (Value < FFixedRows) or (Value >= FRowCount) or not SelectCell(FCol, Value) then Exit;
  FRow := Value;
  Select(FCol, Value);
  Changed;
end;

function TCustomGrid.GetEditText(ACol, ARow: Longint): string;
begin
  Result := '';
  if Assigned(FOnGetEditText) then FOnGetEditText(Self, ACol, ARow, Result);
end;

procedure TCustomGrid.SetEditText(ACol, ARow: Longint; const Value: string);
begin
  if Assigned(FOnSetEditText) then FOnSetEditText(Self, ACol, ARow, Value);
end;

{ the cell's text in an input box that waits for its answer }
procedure TCustomGrid.Edit(ACol, ARow: Longint);
var
  E: JEditText;
begin
  E := JEditText.Create(AndroidActivity);
  E.setSingleLine(True);
  E.setText(GetEditText(ACol, ARow));
  if AlertBox('', '', ['Cancel', 'OK'], 0, E) = 1 then
  begin
    SetEditText(ACol, ARow, E.getText.toString);
    Changed;
  end;
end;

procedure TCustomGrid.UpdateView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  if FBorderStyle = 1 then View.setBackground(FieldFrame(Self, ColorToArgb(Color)))
  else View.setBackgroundColor(ColorToArgb(Color));
end;

function TCustomGrid.WantsTouches: Boolean;
begin
  Result := True;
end;

procedure TCustomGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDownX := X;
  FDownY := Y;
  FLastX := X;
  FLastY := Y;
  FMoved := False;
end;

{ a drag scrolls the cells past the fixed ones (a few pixels' move is still a tap) }
procedure TCustomGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  OldX, OldY: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not FMoved and (Abs(X - FDownX) < 4) and (Abs(Y - FDownY) < 4) then Exit;
  FMoved := True;
  OldX := FScrollX;
  OldY := FScrollY;
  Inc(FScrollX, FLastX - X);
  Inc(FScrollY, FLastY - Y);
  FLastX := X;
  FLastY := Y;
  Clamp;
  if (FScrollX = OldX) and (FScrollY = OldY) then Exit;
  Changed;
  if Assigned(FOnTopLeftChanged) then FOnTopLeftChanged(Self);
end;

procedure TCustomGrid.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  C, R: Longint;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FMoved or not Enabled then Exit;
  MouseToCell(X, Y, C, R);
  if (C < FFixedCols) or (R < FFixedRows) then Exit;
  if (goEditing in FOptions) and (C = FCol) and (R = FRow) then
  begin
    Edit(C, R);
    Exit;
  end;
  if not SelectCell(C, R) then Exit;
  FCol := C;
  FRow := R;
  Select(C, R);
  Changed;
  Click;
end;

procedure TCustomGrid.DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState);
begin
  if Assigned(FOnDrawCell) then FOnDrawCell(Self, ACol, ARow, ARect, AState);
end;

{ the scrolled cells, then the fixed ones over them; each its ground, its drawing (DrawCell), its lines after it }
procedure TCustomGrid.Paint;
var
  Pass, C, R: Integer;
  Fixed: Boolean;
  Rc: TRect;
  State: TGridDrawState;
  Line: TColor;
begin
  Line := ArgbToColor(ThemeColor(trOutlineVariant));
  { inside the border: a scrolled cell does not cross it }
  Canvas.Handle.clipRect(Border, Border, Width - Border, Height - Border);
  for Pass := 0 to 1 do
    for R := 0 to FRowCount - 1 do
      for C := 0 to FColCount - 1 do
      begin
        Fixed := (C < FFixedCols) or (R < FFixedRows);
        if Fixed <> (Pass = 1) then Continue;
        Rc := CellRect(C, R);
        if (Rc.Right + FGridLineWidth < Border) or (Rc.Bottom + FGridLineWidth < Border) or (Rc.Left > Width - Border) or
          (Rc.Top > Height - Border) then
          Continue;
        { a scrolled cell under the fixed ones is not drawn there }
        if not Fixed and ((Rc.Left < Border + ColsWidth(FFixedCols)) or (Rc.Top < Border + RowsHeight(FFixedRows))) and
          ((Rc.Right <= Border + ColsWidth(FFixedCols)) or (Rc.Bottom <= Border + RowsHeight(FFixedRows))) then
          Continue;
        State := [];
        if Fixed then Include(State, gdFixed);
        if not Fixed and (C >= FSelection.Left) and (C <= FSelection.Right) and (R >= FSelection.Top) and
          (R <= FSelection.Bottom) then
          Include(State, gdSelected);
        if (C = FCol) and (R = FRow) then Include(State, gdFocused);
        Canvas.Font := Font;
        Canvas.Brush.Style := bsSolid;
        if Fixed then Canvas.Brush.Color := FFixedColor
        else if gdSelected in State then
        begin
          Canvas.Brush.Color := ArgbToColor(ThemeColor(trSecondaryContainer));
          Canvas.Font.Color := ArgbToColor(ThemeColor(trOnSecondaryContainer));
        end
        else Canvas.Brush.Color := Color;
        if FDefaultDrawing then Canvas.FillRect(Rect(Rc.Left, Rc.Top, Rc.Right + FGridLineWidth, Rc.Bottom + FGridLineWidth));
        DrawCell(C, R, Rc, State);
        if FGridLineWidth > 0 then
        begin
          Canvas.Brush.Style := bsSolid;
          Canvas.Brush.Color := Line;
          if (Fixed and (goFixedVertLine in FOptions)) or (not Fixed and (goVertLine in FOptions)) then
            Canvas.FillRect(Rect(Rc.Right, Rc.Top, Rc.Right + FGridLineWidth, Rc.Bottom + FGridLineWidth));
          if (Fixed and (goFixedHorzLine in FOptions)) or (not Fixed and (goHorzLine in FOptions)) then
            Canvas.FillRect(Rect(Rc.Left, Rc.Bottom, Rc.Right + FGridLineWidth, Rc.Bottom + FGridLineWidth));
        end;
      end;
end;

{ ---- TStringGrid ---- }

procedure TStringGrid.Fit;
var
  C: Integer;
begin
  if (Length(FCells) = ColCount) and ((ColCount = 0) or (Length(FCells[0]) = RowCount)) then Exit;
  SetLength(FCells, ColCount);
  SetLength(FObjects, ColCount);
  for C := 0 to ColCount - 1 do
  begin
    SetLength(FCells[C], RowCount);
    SetLength(FObjects[C], RowCount);
  end;
end;

procedure TStringGrid.SizeChanged(OldColCount, OldRowCount: Longint);
begin
  Fit;
end;

function TStringGrid.GetCells(ACol, ARow: Integer): string;
begin
  Fit;
  Result := FCells[ACol][ARow];
end;

procedure TStringGrid.SetCells(ACol, ARow: Integer; const Value: string);
begin
  Fit;
  FCells[ACol][ARow] := Value;
  Changed;
end;

function TStringGrid.GetObjects(ACol, ARow: Integer): TObject;
begin
  Fit;
  Result := FObjects[ACol][ARow];
end;

procedure TStringGrid.SetObjects(ACol, ARow: Integer; Value: TObject);
begin
  Fit;
  FObjects[ACol][ARow] := Value;
end;

function TStringGrid.GetEditText(ACol, ARow: Longint): string;
begin
  Result := Cells[ACol, ARow];
  if Assigned(OnGetEditText) then OnGetEditText(Self, ACol, ARow, Result);
end;

procedure TStringGrid.SetEditText(ACol, ARow: Longint; const Value: string);
begin
  Cells[ACol, ARow] := Value;
  inherited SetEditText(ACol, ARow, Value);
end;

procedure TStringGrid.DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState);
begin
  if DefaultDrawing then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.TextRect(ARect, ARect.Left + 2, ARect.Top + 2, Cells[ACol, ARow]);
  end;
  inherited DrawCell(ACol, ARow, ARect, AState);
end;

end.
