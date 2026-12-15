{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit DBGrids;

{ D6 Studio's DBGrids for Android programs: Delphi 7's TDBGrid on the runtime's grid, so it looks as a TStringGrid
  does - the titles and the indicator column as its fixed cells, the current record's row in Material's colours of a
  selection. Its rows are every record of the dataset; a tap on a row moves the dataset there, a tap on the current
  record's cell edits its field in an input box (dgEditing), the record posted when the dataset moves on. Columns as
  Delphi 7's: the visible fields by default, or the Columns of the form. }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, Grids, Forms, DB, MaterialRoles;

type
  TDBGridOption = (dgEditing, dgAlwaysShowEditor, dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines,
    dgTabs, dgRowSelect, dgAlwaysShowSelection, dgConfirmDelete, dgCancelOnExit, dgMultiSelect);
  TDBGridOptions = set of TDBGridOption;
  TColumnButtonStyle = (cbsAuto, cbsEllipsis, cbsNone);
  TColumnValue = (cvColor, cvWidth, cvFont, cvAlignment, cvReadOnly, cvTitleColor, cvTitleCaption, cvTitleAlignment,
    cvTitleFont, cvImeMode, cvImeName);
  TColumnValues = set of TColumnValue;

  TColumn = class;
  TCustomDBGrid = class;

  TColumnTitle = class(TPersistent)
  private
    FColumn: TColumn;
    FCaption: string;
    FAlignment: TAlignment;
    FColor: TColor;
    FFont: TFont;
    FCaptionSet: Boolean;
    function GetCaption: string;
    procedure SetCaption(const Value: string);
  public
    constructor Create(Column: TColumn);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    property Caption: string read GetCaption write SetCaption;
    property Alignment: TAlignment read FAlignment write FAlignment;
    property Color: TColor read FColor write FColor;
    property Font: TFont read FFont;
  end;

  TColumn = class(TCollectionItem)
  private
    FFieldName: string;
    FField: TField;
    FTitle: TColumnTitle;
    FWidth: Integer;
    FVisible, FReadOnly, FExpanded: Boolean;
    FAlignment: TAlignment;
    FAlignmentSet: Boolean;
    FColor: TColor;
    FFont: TFont;
    FPickList: TStrings;
    FButtonStyle: TColumnButtonStyle;
    FDropDownRows: Integer;
    FAssignedValues: TColumnValues;
    function GetField: TField;
    procedure SetFieldName(const Value: string);
    function GetWidth: Integer;
    procedure SetWidth(Value: Integer);
    function GetAlignment: TAlignment;
    procedure SetAlignment(Value: TAlignment);
    procedure SetVisible(Value: Boolean);
    procedure SetTitle(Value: TColumnTitle);
    procedure SetPickList(Value: TStrings);
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    function Grid: TCustomDBGrid;
    function DefaultWidth: Integer;
    property Field: TField read GetField;
    property FieldName: string read FFieldName write SetFieldName;
    property Title: TColumnTitle read FTitle write SetTitle;
    property Width: Integer read GetWidth write SetWidth;
    property Visible: Boolean read FVisible write SetVisible;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property Expanded: Boolean read FExpanded write FExpanded;
    property Alignment: TAlignment read GetAlignment write SetAlignment;
    property Color: TColor read FColor write FColor;
    property Font: TFont read FFont;
    property PickList: TStrings read FPickList write SetPickList;
    property ButtonStyle: TColumnButtonStyle read FButtonStyle write FButtonStyle;
    property DropDownRows: Integer read FDropDownRows write FDropDownRows;
    property AssignedValues: TColumnValues read FAssignedValues;
  end;

  TDBGridColumnsState = (csDefault, csCustomized);

  TDBGridColumns = class(TCollection)
  private
    FGrid: TCustomDBGrid;
    function GetColumn(Index: Integer): TColumn;
    function GetState: TDBGridColumnsState;
    procedure SetState(Value: TDBGridColumnsState);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(Grid: TCustomDBGrid);
    function Add: TColumn;
    procedure RebuildColumns;
    procedure RestoreDefaults;
    property Grid: TCustomDBGrid read FGrid;
    property Items[Index: Integer]: TColumn read GetColumn; default;
    property State: TDBGridColumnsState read GetState write SetState;
  end;

  TDrawColumnCellEvent = procedure(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn;
    State: TGridDrawState) of object;
  TDrawDataCellEvent = procedure(Sender: TObject; const Rect: TRect; Field: TField; State: TGridDrawState) of object;
  TDBGridClickEvent = procedure(Column: TColumn) of object;

  TCustomDBGrid = class(TCustomGrid)
  private
    FDataLink: TDataLink;
    FColumns: TDBGridColumns;
    FCustomized: Boolean;          // the form's Columns, not the fields'
    FOptions: TDBGridOptions;
    FReadOnly: Boolean;
    FTitleFont: TFont;
    FSelectedIndex: Integer;
    FUpdating: Boolean;
    FOnDrawColumnCell: TDrawColumnCellEvent;
    FOnDrawDataCell: TDrawDataCellEvent;
    FOnCellClick, FOnTitleClick: TDBGridClickEvent;
    FOnColEnter, FOnColExit, FOnEditButtonClick: TNotifyEvent;
    FOnDblClick: TNotifyEvent;
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    procedure SetOptions(Value: TDBGridOptions);
    procedure SetColumns(Value: TDBGridColumns);
    procedure SetTitleFont(Value: TFont);
    function GetSelectedField: TField;
    procedure SetSelectedField(Value: TField);
    procedure SetSelectedIndex(Value: Integer);
    procedure SelectIndex(Value: Integer);
    function GetFieldCount: Integer;
    function GetFields(Index: Integer): TField;
    function TitleOffset: Integer;
    function IndicatorOffset: Integer;
    { the visible columns: the grid's column ACol's (-1 the indicator) }
    function ColumnAt(ACol: Integer): TColumn;
    function VisibleColumn(I: Integer): TColumn;
    function VisibleCount: Integer;
  protected
    { the grid's shape and current cell from the dataset: its records, the visible columns, the record's row }
    procedure LayoutChanged; virtual;
    procedure DataChanged;
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
    function SelectCell(ACol, ARow: Longint): Boolean; override;
    function GetEditText(ACol, ARow: Longint): string; override;
    procedure SetEditText(ACol, ARow: Longint; const Value: string); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure ColEnter; virtual;
    procedure ColExit; virtual;
    procedure CellClick(Column: TColumn); virtual;
    procedure TitleClick(Column: TColumn); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Loaded; override;
    { the default drawing of a cell: its field's text, aligned, 2 px inside }
    procedure DefaultDrawColumnCell(const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure DefaultDrawDataCell(const Rect: TRect; Field: TField; State: TGridDrawState);
    property Columns: TDBGridColumns read FColumns write SetColumns;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property FieldCount: Integer read GetFieldCount;
    property Fields[Index: Integer]: TField read GetFields;
    property Options: TDBGridOptions read FOptions write SetOptions;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property SelectedField: TField read GetSelectedField write SetSelectedField;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property TitleFont: TFont read FTitleFont write SetTitleFont;
    property OnDrawColumnCell: TDrawColumnCellEvent read FOnDrawColumnCell write FOnDrawColumnCell;
    property OnDrawDataCell: TDrawDataCellEvent read FOnDrawDataCell write FOnDrawDataCell;
    property OnCellClick: TDBGridClickEvent read FOnCellClick write FOnCellClick;
    property OnTitleClick: TDBGridClickEvent read FOnTitleClick write FOnTitleClick;
    property OnColEnter: TNotifyEvent read FOnColEnter write FOnColEnter;
    property OnColExit: TNotifyEvent read FOnColExit write FOnColExit;
    property OnEditButtonClick: TNotifyEvent read FOnEditButtonClick write FOnEditButtonClick;
    property OnDblClick: TNotifyEvent read FOnDblClick write FOnDblClick;
  end;

  TDBGrid = class(TCustomDBGrid)
  end;

const
  { the VCL's: the indicator column's width }
  IndicatorWidth = 11;

implementation

uses
  AndroidApi;

{ ---- TColumnTitle ---- }

constructor TColumnTitle.Create(Column: TColumn);
begin
  inherited Create;
  FColumn := Column;
  FFont := TFont.Create;
  FColor := clBtnFace;
end;

destructor TColumnTitle.Destroy;
begin
  FFont.Free;
  inherited Destroy;
end;

procedure TColumnTitle.Assign(Source: TPersistent);
begin
  if Source is TColumnTitle then
  begin
    FCaption := TColumnTitle(Source).FCaption;
    FCaptionSet := TColumnTitle(Source).FCaptionSet;
    FAlignment := TColumnTitle(Source).FAlignment;
    FColor := TColumnTitle(Source).FColor;
  end
  else
    inherited Assign(Source);
end;

function TColumnTitle.GetCaption: string;
begin
  if FCaptionSet then Result := FCaption
  else if FColumn.Field <> nil then Result := FColumn.Field.DisplayLabel
  else Result := FColumn.FieldName;
end;

procedure TColumnTitle.SetCaption(const Value: string);
begin
  FCaption := Value;
  FCaptionSet := True;
  if FColumn.Grid <> nil then FColumn.Grid.Invalidate;
end;

{ ---- TColumn ---- }

constructor TColumn.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FTitle := TColumnTitle.Create(Self);
  FFont := TFont.Create;
  FPickList := TStringList.Create;
  FVisible := True;
  FColor := clWindow;
  FDropDownRows := 7;
  FWidth := -1;
end;

destructor TColumn.Destroy;
begin
  FTitle.Free;
  FFont.Free;
  FPickList.Free;
  inherited Destroy;
end;

function TColumn.Grid: TCustomDBGrid;
begin
  if Collection is TDBGridColumns then Result := TDBGridColumns(Collection).FGrid else Result := nil;
end;

function TColumn.GetField: TField;
var
  D: TDataSet;
begin
  if (FField = nil) and (Grid <> nil) and (Grid.FDataLink.DataSet <> nil) then
  begin
    D := Grid.FDataLink.DataSet;
    if D.Active then FField := D.FindField(FFieldName);
  end;
  Result := FField;
end;

procedure TColumn.SetFieldName(const Value: string);
begin
  FFieldName := Value;
  FField := nil;
  Changed(False);
end;

function TColumn.DefaultWidth: Integer;
var
  G: TCustomDBGrid;
  W, TW: Integer;
begin
  { as the VCL's: the field's DisplayWidth in the width of a 0, the title's text if wider, 4 px of space }
  G := Grid;
  Result := 64;
  if (G = nil) or (Field = nil) then Exit;
  G.Canvas.Font := G.Font;
  W := Field.DisplayWidth * G.Canvas.TextWidth('0');
  G.Canvas.Font := G.TitleFont;
  TW := G.Canvas.TextWidth(Title.Caption);
  if TW > W then W := TW;
  Result := W + 4;
end;

function TColumn.GetWidth: Integer;
begin
  if FWidth >= 0 then Result := FWidth else Result := DefaultWidth;
end;

procedure TColumn.SetWidth(Value: Integer);
begin
  FWidth := Value;
  Include(FAssignedValues, cvWidth);
  Changed(False);
end;

function TColumn.GetAlignment: TAlignment;
begin
  if FAlignmentSet or (Field = nil) then Result := FAlignment else Result := Field.Alignment;
end;

procedure TColumn.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  FAlignmentSet := True;
  Changed(False);
end;

procedure TColumn.SetVisible(Value: Boolean);
begin
  FVisible := Value;
  Changed(True);
end;

procedure TColumn.SetTitle(Value: TColumnTitle);
begin
  FTitle.Assign(Value);
end;

procedure TColumn.SetPickList(Value: TStrings);
begin
  FPickList.Assign(Value);
end;

{ ---- TDBGridColumns ---- }

constructor TDBGridColumns.Create(Grid: TCustomDBGrid);
begin
  inherited Create(TColumn);
  FGrid := Grid;
end;

function TDBGridColumns.GetColumn(Index: Integer): TColumn;
begin
  Result := TColumn(TCollection(Self).Items[Index]);
end;

function TDBGridColumns.Add: TColumn;
begin
  { the form's columns from the first: no rebuild from the fields while it is added }
  FGrid.FCustomized := True;
  Result := TColumn(TCollection(Self).Add);
end;

function TDBGridColumns.GetState: TDBGridColumnsState;
begin
  if FGrid.FCustomized then Result := csCustomized else Result := csDefault;
end;

procedure TDBGridColumns.SetState(Value: TDBGridColumnsState);
begin
  if Value = csDefault then RestoreDefaults else FGrid.FCustomized := True;
end;

procedure TDBGridColumns.Update(Item: TCollectionItem);
begin
  if (FGrid <> nil) and not FGrid.FUpdating then FGrid.LayoutChanged;
end;

procedure TDBGridColumns.RebuildColumns;
var
  D: TDataSet;
  I: Integer;
  C: TColumn;
begin
  D := FGrid.FDataLink.DataSet;
  FGrid.FUpdating := True;
  try
    Clear;
    if (D <> nil) and D.Active then
      for I := 0 to D.FieldCount - 1 do
        if D.Fields[I].Visible then
        begin
          C := TColumn(TCollection(Self).Add);
          C.FFieldName := D.Fields[I].FieldName;
          C.FField := D.Fields[I];
        end;
  finally
    FGrid.FUpdating := False;
  end;
end;

procedure TDBGridColumns.RestoreDefaults;
begin
  FGrid.FCustomized := False;
  RebuildColumns;
  FGrid.LayoutChanged;
end;

{ ---- the grid's link ---- }

type
  TGridDataLink = class(TDataLink)
  public
    Grid: TCustomDBGrid;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure LayoutChanged; override;
    procedure RecordChanged(Field: TField); override;
    procedure EditingChanged; override;
  end;

procedure TGridDataLink.ActiveChanged;
begin
  Grid.LayoutChanged;
end;

procedure TGridDataLink.DataSetChanged;
begin
  Grid.DataChanged;
end;

procedure TGridDataLink.LayoutChanged;
begin
  Grid.LayoutChanged;
end;

procedure TGridDataLink.RecordChanged(Field: TField);
begin
  Grid.Invalidate;
end;

procedure TGridDataLink.EditingChanged;
begin
  Grid.Invalidate;
end;

{ ---- TCustomDBGrid ---- }

constructor TCustomDBGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataLink := TGridDataLink.Create;
  TGridDataLink(FDataLink).Grid := Self;
  FColumns := TDBGridColumns.Create(Self);
  FTitleFont := TFont.Create;
  FOptions := [dgEditing, dgTitles, dgIndicator, dgColumnResize, dgColLines, dgRowLines, dgTabs, dgConfirmDelete,
    dgCancelOnExit];
  Width := 320;
  Height := 120;
  LayoutChanged;
end;

destructor TCustomDBGrid.Destroy;
begin
  FDataLink.Free;
  FColumns.Free;
  FTitleFont.Free;
  inherited Destroy;
end;

procedure TCustomDBGrid.Loaded;
begin
  inherited Loaded;
  LayoutChanged;
end;

function TCustomDBGrid.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TCustomDBGrid.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
  LayoutChanged;
end;

procedure TCustomDBGrid.SetOptions(Value: TDBGridOptions);
begin
  FOptions := Value;
  LayoutChanged;
end;

procedure TCustomDBGrid.SetColumns(Value: TDBGridColumns);
var
  I: Integer;
begin
  FColumns.Clear;
  for I := 0 to Value.Count - 1 do FColumns.Add.FieldName := Value[I].FieldName;
end;

procedure TCustomDBGrid.SetTitleFont(Value: TFont);
begin
  FTitleFont.Assign(Value);
  Invalidate;
end;

function TCustomDBGrid.TitleOffset: Integer;
begin
  if dgTitles in FOptions then Result := 1 else Result := 0;
end;

function TCustomDBGrid.IndicatorOffset: Integer;
begin
  if dgIndicator in FOptions then Result := 1 else Result := 0;
end;

function TCustomDBGrid.VisibleCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FColumns.Count - 1 do
    if FColumns[I].Visible then Inc(Result);
end;

function TCustomDBGrid.VisibleColumn(I: Integer): TColumn;
var
  K: Integer;
begin
  for K := 0 to FColumns.Count - 1 do
    if FColumns[K].Visible then
    begin
      if I = 0 then
      begin
        Result := FColumns[K];
        Exit;
      end;
      Dec(I);
    end;
  Result := nil;
end;

function TCustomDBGrid.ColumnAt(ACol: Integer): TColumn;
begin
  Result := VisibleColumn(ACol - IndicatorOffset);
end;

function TCustomDBGrid.GetFieldCount: Integer;
begin
  Result := VisibleCount;
end;

function TCustomDBGrid.GetFields(Index: Integer): TField;
var
  C: TColumn;
begin
  C := VisibleColumn(Index);
  if C = nil then Result := nil else Result := C.Field;
end;

function TCustomDBGrid.GetSelectedField: TField;
begin
  Result := GetFields(FSelectedIndex);
end;

procedure TCustomDBGrid.SetSelectedField(Value: TField);
var
  I: Integer;
begin
  for I := 0 to VisibleCount - 1 do
    if GetFields(I) = Value then SetSelectedIndex(I);
end;

{ the column chosen: OnColExit and OnColEnter when it is another }
procedure TCustomDBGrid.SelectIndex(Value: Integer);
begin
  if (Value < 0) or (Value >= VisibleCount) or (Value = FSelectedIndex) then Exit;
  ColExit;
  FSelectedIndex := Value;
  ColEnter;
end;

procedure TCustomDBGrid.SetSelectedIndex(Value: Integer);
begin
  if (Value < 0) or (Value >= VisibleCount) then Exit;
  SelectIndex(Value);
  Col := Value + IndicatorOffset;
end;

procedure TCustomDBGrid.LayoutChanged;
var
  D: TDataSet;
  I, N, H: Integer;
  GO: TGridOptions;
begin
  if FUpdating then Exit;
  FUpdating := True;
  try
    D := FDataLink.DataSet;
    if not FCustomized then FColumns.RebuildColumns
    else
      for I := 0 to FColumns.Count - 1 do FColumns[I].FField := nil;
    GO := [];
    if dgColLines in FOptions then GO := GO + [goFixedVertLine, goVertLine];
    if dgRowLines in FOptions then GO := GO + [goFixedHorzLine, goHorzLine];
    if (dgEditing in FOptions) and not FReadOnly then Include(GO, goEditing);
    if dgRowSelect in FOptions then Include(GO, goRowSelect);
    TCustomGrid(Self).Options := GO;
    N := VisibleCount;
    if N = 0 then N := 1;
    ColCount := N + IndicatorOffset;
    FixedCols := IndicatorOffset;
    if (D <> nil) and FDataLink.Active and (D.RecordCount > 0) then H := D.RecordCount else H := 1;
    RowCount := H + TitleOffset;
    FixedRows := TitleOffset;
    { the VCL's row: the font's line and 3 px, the line under it }
    Canvas.Font := Font;
    DefaultRowHeight := Canvas.TextHeight('Wg') + 3;
    if dgIndicator in FOptions then ColWidths[0] := IndicatorWidth;
    for I := 0 to VisibleCount - 1 do ColWidths[I + IndicatorOffset] := VisibleColumn(I).Width;
  finally
    FUpdating := False;
  end;
  DataChanged;
end;

procedure TCustomDBGrid.DataChanged;
var
  D: TDataSet;
  R: Integer;
begin
  D := FDataLink.DataSet;
  if (D <> nil) and FDataLink.Active then
  begin
    if D.RecordCount + TitleOffset <> RowCount then
    begin
      if D.RecordCount > 0 then RowCount := D.RecordCount + TitleOffset else RowCount := 1 + TitleOffset;
    end;
    R := D.RecNo;
    if R < 1 then R := 1;
    FUpdating := True;
    try
      Row := R - 1 + TitleOffset;
      if FSelectedIndex < VisibleCount then Col := FSelectedIndex + IndicatorOffset;
    finally
      FUpdating := False;
    end;
    { the current record in view }
    if Row < TopRow then TopRow := Row
    else if (VisibleRowCount > 0) and (Row >= TopRow + VisibleRowCount) then TopRow := Row - VisibleRowCount + 1;
  end;
  Invalidate;
end;

procedure TCustomDBGrid.DefaultDrawDataCell(const Rect: TRect; Field: TField; State: TGridDrawState);
var
  S: string;
  X: Integer;
  A: TAlignment;
begin
  if Field = nil then Exit;
  S := Field.DisplayText;
  A := Field.Alignment;
  if A = taRightJustify then X := Rect.Right - Canvas.TextWidth(S) - 2
  else if A = taCenter then X := (Rect.Left + Rect.Right - Canvas.TextWidth(S)) div 2
  else X := Rect.Left + 2;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(Rect, X, Rect.Top + 2, S);
end;

procedure TCustomDBGrid.DefaultDrawColumnCell(const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
var
  S: string;
  X: Integer;
  A: TAlignment;
begin
  if (Column = nil) or (Column.Field = nil) then Exit;
  S := Column.Field.DisplayText;
  A := Column.Alignment;
  if A = taRightJustify then X := Rect.Right - Canvas.TextWidth(S) - 2
  else if A = taCenter then X := (Rect.Left + Rect.Right - Canvas.TextWidth(S)) div 2
  else X := Rect.Left + 2;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(Rect, X, Rect.Top + 2, S);
end;

procedure TCustomDBGrid.DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState);
var
  D: TDataSet;
  C: TColumn;
  S: string;
  Rec, X, Y, H: Integer;
  Old: Integer;
  P: array[0..2] of TPoint;
begin
  D := FDataLink.DataSet;
  C := ColumnAt(ACol);
  { no data: no current record, the cell as an empty one }
  if ((D = nil) or not FDataLink.Active) and (gdSelected in AState) then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Color;
    Canvas.FillRect(Rect(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom));
  end;
  Canvas.Brush.Style := bsClear;
  { the titles: each column's caption, aligned as its title }
  if ARow < TitleOffset then
  begin
    if C = nil then Exit;
    Canvas.Font := FTitleFont;
    S := C.Title.Caption;
    if C.Title.Alignment = taRightJustify then X := ARect.Right - Canvas.TextWidth(S) - 2
    else if C.Title.Alignment = taCenter then X := (ARect.Left + ARect.Right - Canvas.TextWidth(S)) div 2
    else X := ARect.Left + 2;
    Canvas.TextRect(ARect, X, ARect.Top + 2, S);
    Exit;
  end;
  if (D = nil) or not FDataLink.Active then Exit;
  Rec := ARow - TitleOffset;
  { the indicator: an arrow at the current record, a star while it is inserted, an I-beam while it is edited }
  if ACol < IndicatorOffset then
  begin
    if Rec <> D.RecNo - 1 then
      if not ((D.State = dsInsert) and (Rec = Row - TitleOffset)) then Exit;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Font.Color;
    Canvas.Pen.Color := Font.Color;
    H := ARect.Bottom - ARect.Top;
    X := ARect.Left + 3;
    Y := ARect.Top + H div 2;
    case D.State of
      dsEdit:
        begin
          Canvas.MoveTo(X + 2, Y - 4);
          Canvas.LineTo(X + 2, Y + 5);
          Canvas.MoveTo(X, Y - 4);
          Canvas.LineTo(X + 5, Y - 4);
          Canvas.MoveTo(X, Y + 4);
          Canvas.LineTo(X + 5, Y + 4);
        end;
      dsInsert:
        begin
          Canvas.Brush.Style := bsClear;
          Canvas.TextOut(X, ARect.Top + 2, '*');
        end;
    else
      P[0] := Point(X, Y - 4);
      P[1] := Point(X + 4, Y);
      P[2] := Point(X, Y + 4);
      Canvas.Polygon(P);
    end;
    Exit;
  end;
  if (C = nil) or (Rec >= D.RecordCount) then Exit;
  Old := FDataLink.ActiveRecord;
  FDataLink.ActiveRecord := Rec;
  try
    Canvas.Font := Font;
    if gdSelected in AState then Canvas.Font.Color := ArgbToColor(ThemeColor(trOnSecondaryContainer));
    if Assigned(FOnDrawColumnCell) or Assigned(FOnDrawDataCell) then
    begin
      if Assigned(FOnDrawDataCell) then FOnDrawDataCell(Self, ARect, C.Field, AState);
      if Assigned(FOnDrawColumnCell) then FOnDrawColumnCell(Self, ARect, ACol - IndicatorOffset, C, AState);
    end
    else if DefaultDrawing then
      DefaultDrawColumnCell(ARect, ACol - IndicatorOffset, C, AState);
  finally
    FDataLink.ActiveRecord := Old;
  end;
end;

function TCustomDBGrid.SelectCell(ACol, ARow: Longint): Boolean;
var
  D: TDataSet;
begin
  Result := True;
  if FUpdating then Exit;
  D := FDataLink.DataSet;
  if ARow < TitleOffset then
  begin
    Result := False;
    Exit;
  end;
  if (D <> nil) and FDataLink.Active and (ARow - TitleOffset < D.RecordCount) then
    D.RecNo := ARow - TitleOffset + 1;
  { the column the grid is moving to: chosen, not moved to again (the grid's Col calls this) }
  if ACol >= IndicatorOffset then SelectIndex(ACol - IndicatorOffset);
  Result := inherited SelectCell(ACol, ARow);
end;

function TCustomDBGrid.GetEditText(ACol, ARow: Longint): string;
var
  C: TColumn;
begin
  C := ColumnAt(ACol);
  if (C = nil) or (C.Field = nil) then Result := '' else Result := C.Field.Text;
end;

procedure TCustomDBGrid.SetEditText(ACol, ARow: Longint; const Value: string);
var
  C: TColumn;
  D: TDataSet;
begin
  C := ColumnAt(ACol);
  D := FDataLink.DataSet;
  if (C = nil) or (C.Field = nil) or C.ReadOnly or FReadOnly or (D = nil) then Exit;
  if not C.Field.CanModify then Exit;
  if not FDataLink.Edit then Exit;
  C.Field.Text := Value;
  inherited SetEditText(ACol, ARow, Value);
end;

procedure TCustomDBGrid.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Longint;
begin
  MouseToCell(X, Y, ACol, ARow);
  if (ARow >= 0) and (ARow < TitleOffset) and (ColumnAt(ACol) <> nil) then TitleClick(ColumnAt(ACol));
  inherited MouseUp(Button, Shift, X, Y);
  if (ARow >= TitleOffset) and (ColumnAt(ACol) <> nil) then CellClick(ColumnAt(ACol));
end;

procedure TCustomDBGrid.ColEnter;
begin
  if Assigned(FOnColEnter) then FOnColEnter(Self);
end;

procedure TCustomDBGrid.ColExit;
begin
  if Assigned(FOnColExit) then FOnColExit(Self);
end;

procedure TCustomDBGrid.CellClick(Column: TColumn);
begin
  if Assigned(FOnCellClick) then FOnCellClick(Column);
end;

procedure TCustomDBGrid.TitleClick(Column: TColumn);
begin
  if Assigned(FOnTitleClick) then FOnTitleClick(Column);
end;

end.
