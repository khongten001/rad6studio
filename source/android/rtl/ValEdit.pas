{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit ValEdit;

{ Delphi 7's TValueListEditor on Android: a string grid of two columns - the keys and the values of Strings (its
  Name=Value lines), under TitleCaptions' row -; a value edited in its cell (the grid's editing) changes its line,
  Keys, Values and FindRow read them. KeyOptions' keyEdit lets the keys be edited too. A grid of the runtime's Grids. }

interface

uses
  SysUtils, Classes, Controls, Grids;

type
  TDisplayOption = (doColumnTitles, doAutoColResize, doKeyColFixed);
  TDisplayOptions = set of TDisplayOption;
  TKeyOption = (keyEdit, keyAdd, keyDelete, keyUnique);
  TKeyOptions = set of TKeyOption;

  TValueListEditor = class(TStringGrid)
  private
    FStrings: TStrings;
    FTitleCaptions: TStrings;
    FDisplayOptions: TDisplayOptions;
    FKeyOptions: TKeyOptions;
    FOnStringsChange: TNotifyEvent;
    FSyncing: Boolean;
    procedure StringsChanged(Sender: TObject);
    procedure SetStrings(Value: TStrings);
    procedure SetTitleCaptions(Value: TStrings);
    procedure SetDisplayOptions(Value: TDisplayOptions);
    function GetKey(Index: Integer): string;
    procedure SetKey(Index: Integer; const Value: string);
    function GetValue(const Key: string): string;
    procedure SetValue(const Key, Value: string);
    function TitleRows: Integer;
    { the grid's cells from Strings and TitleCaptions }
    procedure Sync;
  protected
    procedure SetEditText(ACol, ARow: Longint; const Value: string); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the row of Key (False: none) }
    function FindRow(const KeyName: string; var Row: Integer): Boolean;
    function InsertRow(const KeyName, Value: string; Append: Boolean): Integer;
    procedure DeleteRow(ARow: Integer);
    property Strings: TStrings read FStrings write SetStrings;
    property TitleCaptions: TStrings read FTitleCaptions write SetTitleCaptions;
    property DisplayOptions: TDisplayOptions read FDisplayOptions write SetDisplayOptions;
    property KeyOptions: TKeyOptions read FKeyOptions write FKeyOptions;
    property Keys[Index: Integer]: string read GetKey write SetKey;
    property Values[const Key: string]: string read GetValue write SetValue;
    property OnStringsChange: TNotifyEvent read FOnStringsChange write FOnStringsChange;
  end;

implementation

constructor TValueListEditor.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FStrings := TStringList.Create;
  FStrings.OnChange := StringsChanged;
  FTitleCaptions := TStringList.Create;
  FTitleCaptions.Add('Key');
  FTitleCaptions.Add('Value');
  FTitleCaptions.OnChange := StringsChanged;
  FDisplayOptions := [doColumnTitles, doAutoColResize, doKeyColFixed];
  ColCount := 2;
  FixedCols := 0;
  DefaultColWidth := 150;
  Options := Options + [goEditing, goColSizing, goThumbTracking];
  Width := 306;
  Height := 300;
  Sync;
end;

destructor TValueListEditor.Destroy;
begin
  FStrings.Free;
  FTitleCaptions.Free;
  inherited Destroy;
end;

function TValueListEditor.TitleRows: Integer;
begin
  if doColumnTitles in FDisplayOptions then Result := 1 else Result := 0;
end;

procedure TValueListEditor.Sync;
var
  I, T: Integer;
begin
  if FSyncing then Exit;
  FSyncing := True;
  try
    T := TitleRows;
    if FStrings.Count + T < T + 1 then RowCount := T + 1 else RowCount := FStrings.Count + T;
    if T > 0 then
    begin
      FixedRows := 1;
      if FTitleCaptions.Count > 0 then Cells[0, 0] := FTitleCaptions[0] else Cells[0, 0] := '';
      if FTitleCaptions.Count > 1 then Cells[1, 0] := FTitleCaptions[1] else Cells[1, 0] := '';
    end
    else
      FixedRows := 0;
    if FStrings.Count = 0 then
    begin
      Cells[0, T] := '';
      Cells[1, T] := '';
    end;
    for I := 0 to FStrings.Count - 1 do
    begin
      Cells[0, I + T] := FStrings.Names[I];
      Cells[1, I + T] := FStrings.ValueFromIndex[I];
    end;
    if doAutoColResize in FDisplayOptions then
    begin
      ColWidths[0] := (Width - 4) div 2;
      ColWidths[1] := Width - 4 - ColWidths[0];
    end;
  finally
    FSyncing := False;
  end;
end;

procedure TValueListEditor.StringsChanged(Sender: TObject);
begin
  Sync;
  if (Sender = FStrings) and Assigned(FOnStringsChange) then FOnStringsChange(Self);
end;

procedure TValueListEditor.SetStrings(Value: TStrings);
begin
  FStrings.Assign(Value);
end;

procedure TValueListEditor.SetTitleCaptions(Value: TStrings);
begin
  FTitleCaptions.Assign(Value);
end;

procedure TValueListEditor.SetDisplayOptions(Value: TDisplayOptions);
begin
  FDisplayOptions := Value;
  Sync;
end;

{ a cell edited: its line's key or value (a key only with keyEdit) }
procedure TValueListEditor.SetEditText(ACol, ARow: Longint; const Value: string);
var
  I: Integer;
begin
  inherited SetEditText(ACol, ARow, Value);
  if FSyncing then Exit;
  I := ARow - TitleRows;
  if (I < 0) or (I >= FStrings.Count) then Exit;
  if ACol = 1 then FStrings.ValueFromIndex[I] := Value
  else if keyEdit in FKeyOptions then FStrings[I] := Value + '=' + FStrings.ValueFromIndex[I];
end;

function TValueListEditor.GetKey(Index: Integer): string;
begin
  Result := Cells[0, Index];
end;

procedure TValueListEditor.SetKey(Index: Integer; const Value: string);
var
  I: Integer;
begin
  I := Index - TitleRows;
  if (I >= 0) and (I < FStrings.Count) then FStrings[I] := Value + '=' + FStrings.ValueFromIndex[I];
end;

function TValueListEditor.GetValue(const Key: string): string;
begin
  Result := FStrings.Values[Key];
end;

procedure TValueListEditor.SetValue(const Key, Value: string);
var
  I: Integer;
begin
  I := FStrings.IndexOfName(Key);
  if I >= 0 then FStrings.ValueFromIndex[I] := Value else FStrings.Add(Key + '=' + Value);
end;

function TValueListEditor.FindRow(const KeyName: string; var Row: Integer): Boolean;
var
  I: Integer;
begin
  I := FStrings.IndexOfName(KeyName);
  Result := I >= 0;
  if Result then Row := I + TitleRows;
end;

function TValueListEditor.InsertRow(const KeyName, Value: string; Append: Boolean): Integer;
var
  I: Integer;
begin
  if Append then
    I := FStrings.Add(KeyName + '=' + Value)
  else
  begin
    I := Row - TitleRows;
    if I < 0 then I := 0;
    FStrings.Insert(I, KeyName + '=' + Value);
  end;
  Result := I + TitleRows;
end;

procedure TValueListEditor.DeleteRow(ARow: Integer);
var
  I: Integer;
begin
  I := ARow - TitleRows;
  if (I >= 0) and (I < FStrings.Count) then FStrings.Delete(I);
end;

end.
