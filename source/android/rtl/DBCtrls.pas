{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit DBCtrls;

{ D6 Studio's DBCtrls for Android programs: Delphi 7's data-aware controls - TDBEdit, TDBText, TDBMemo, TDBCheckBox,
  TDBComboBox, TDBListBox, TDBRadioGroup, TDBImage, TDBLookupComboBox and TDBNavigator - on the runtime's controls, so
  each looks as its plain control does. A control shows its field of the current record (DataSource, DataField); a
  change typed, tapped or chosen puts the dataset into edit (AutoEdit) and goes into the field when the record is
  posted - by the navigator, or by moving to another record. The navigator is Delphi 7's row of buttons, Material's
  outlined buttons with Material's icons. }

interface

uses
  Types, SysUtils, Variants, Classes, Graphics, Controls, StdCtrls, ExtCtrls, Buttons, Forms, Dialogs, DB;

type
  TFieldDataLink = class(TDataLink)
  private
    FField: TField;
    FFieldName: string;
    FControl: TComponent;
    FEditing, FModified: Boolean;
    FOnDataChange, FOnEditingChange, FOnUpdateData, FOnActiveChange: TNotifyEvent;
    procedure SetFieldName(const Value: string);
    procedure SetField(Value: TField);
    procedure UpdateField;
    function GetCanModify: Boolean;
  protected
    procedure ActiveChanged; override;
    procedure EditingChanged; override;
    procedure FocusControl(Field: TField); override;
    procedure LayoutChanged; override;
    procedure RecordChanged(Field: TField); override;
    procedure UpdateData; override;
  public
    function Edit: Boolean;
    { the control's value changed: it goes into the field when the record is posted }
    procedure Modified;
    { the field's value shown again, the control's change dropped }
    procedure Reset;
    property CanModify: Boolean read GetCanModify;
    property Control: TComponent read FControl write FControl;
    property Editing: Boolean read FEditing;
    property Field: TField read FField;
    property FieldName: string read FFieldName write SetFieldName;
    property OnDataChange: TNotifyEvent read FOnDataChange write FOnDataChange;
    property OnEditingChange: TNotifyEvent read FOnEditingChange write FOnEditingChange;
    property OnUpdateData: TNotifyEvent read FOnUpdateData write FOnUpdateData;
    property OnActiveChange: TNotifyEvent read FOnActiveChange write FOnActiveChange;
  end;

  TDBEdit = class(TEdit)
  private
    FDataLink: TFieldDataLink;
    FShowing: Boolean;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure Change; override;
    procedure KeyPress(var Key: Char); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Field: TField read GetField;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  TDBText = class(TLabel)
  private
    FDataLink: TFieldDataLink;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    procedure DataChange(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Field: TField read GetField;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
  end;

  TDBMemo = class(TMemo)
  private
    FDataLink: TFieldDataLink;
    FShowing, FAutoDisplay: Boolean;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure Change; override;
    procedure KeyPress(var Key: Char); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadMemo;
    property Field: TField read GetField;
    property AutoDisplay: Boolean read FAutoDisplay write FAutoDisplay;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  TDBCheckBox = class(TCheckBox)
  private
    FDataLink: TFieldDataLink;
    FValueCheck, FValueUncheck: string;
    FShowing: Boolean;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
    { Value one of Values' texts ('Yes;Y;True') }
    function ValueMatch(const Values, Value: string): Boolean;
  protected
    procedure Toggled; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Field: TField read GetField;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
    property ValueChecked: string read FValueCheck write FValueCheck;
    property ValueUnchecked: string read FValueUncheck write FValueUncheck;
  end;

  TDBComboBox = class(TComboBox)
  private
    FDataLink: TFieldDataLink;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure Chosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Field: TField read GetField;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  TDBListBox = class(TListBox)
  private
    FDataLink: TFieldDataLink;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure Chosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Field: TField read GetField;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  TDBRadioGroup = class(TRadioGroup)
  private
    FDataLink: TFieldDataLink;
    FValues: TStrings;
    FValue: string;
    FShowing: Boolean;
    FOnChange: TNotifyEvent;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure SetValue(const Value: string);
    procedure SetValues(Value: TStrings);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
    { item I's value: Values' when it has one, else the item's caption }
    function ItemValue(I: Integer): string;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    property Field: TField read GetField;
    property Value: string read FValue write SetValue;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
    property Values: TStrings read FValues write SetValues;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TDBImage = class(TImage)
  private
    FDataLink: TFieldDataLink;
    FAutoDisplay, FQuickDraw: Boolean;
    FBorderStyle: TBorderStyle;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadPicture;
    { the picture set: the record edited, the picture its field's at the post }
    procedure PictureChanged;
    property Field: TField read GetField;
    property AutoDisplay: Boolean read FAutoDisplay write FAutoDisplay;
    property BorderStyle: TBorderStyle read FBorderStyle write FBorderStyle;
    property QuickDraw: Boolean read FQuickDraw write FQuickDraw;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  { a combo box of another dataset's values (ListSource's ListField), its key (KeyField) the field's }
  TDBLookupComboBox = class(TComboBox)
  private
    FDataLink: TFieldDataLink;
    FListLink: TDataLink;
    FKeyField, FListField: string;
    FKeys: TStringList;
    FKeyValue: Variant;
    FListing: Boolean;             // the list being read: the dataset's own events while it moves left alone
    FDropDownRows: Integer;
    function GetDataField: string;
    procedure SetDataField(const Value: string);
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    function GetListSource: TDataSource;
    procedure SetListSource(Value: TDataSource);
    function GetField: TField;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure SetKeyValue(const Value: Variant);
    procedure DataChange(Sender: TObject);
    procedure UpdateData(Sender: TObject);
  protected
    procedure Chosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the list's items read again from ListSource's dataset }
    procedure ListChanged;
    property Field: TField read GetField;
    property KeyValue: Variant read FKeyValue write SetKeyValue;
    property DataField: string read GetDataField write SetDataField;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property ListSource: TDataSource read GetListSource write SetListSource;
    property KeyField: string read FKeyField write FKeyField;
    property ListField: string read FListField write FListField;
    property DropDownRows: Integer read FDropDownRows write FDropDownRows;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  TNavigateBtn = (nbFirst, nbPrior, nbNext, nbLast, nbInsert, nbDelete, nbEdit, nbPost, nbCancel, nbRefresh);
  TButtonSet = set of TNavigateBtn;
  TNavButtonStyle = set of (nsAllowTimer, nsFocusRect);
  ENavClick = procedure(Sender: TObject; Button: TNavigateBtn) of object;

  TDBNavigator = class;

  { a navigator's button: a speed button with its icon }
  TNavButton = class(TSpeedButton)
  private
    FIndex: TNavigateBtn;
    FNavigator: TDBNavigator;
  public
    procedure Click; override;
    property Index: TNavigateBtn read FIndex;
  end;

  TDBNavigator = class(TWinControl)
  private
    FDataLink: TDataLink;
    FVisibleButtons: TButtonSet;
    FConfirmDelete, FFlat, FShowHint: Boolean;
    FHints: TStrings;
    FBeforeAction, FOnClick: ENavClick;
    function GetDataSource: TDataSource;
    procedure SetDataSource(Value: TDataSource);
    procedure SetVisibleButtons(Value: TButtonSet);
    procedure SetFlat(Value: Boolean);
    procedure SetHints(Value: TStrings);
    procedure ArrangeButtons;
  protected
    Buttons: array[TNavigateBtn] of TNavButton;
    procedure Refresh; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Loaded; override;
    { as the VCL's: what Button does - the dataset moved, a record inserted, deleted (ConfirmDelete asks first),
      edited, posted, cancelled or read again -; BeforeAction first, OnClick after }
    procedure BtnClick(Index: TNavigateBtn); virtual;
    { the buttons enabled for the dataset's state }
    procedure EnableButtons;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property VisibleButtons: TButtonSet read FVisibleButtons write SetVisibleButtons;
    property ConfirmDelete: Boolean read FConfirmDelete write FConfirmDelete;
    property Flat: Boolean read FFlat write SetFlat;
    property Hints: TStrings read FHints write SetHints;
    property ShowHint: Boolean read FShowHint write FShowHint;
    property BeforeAction: ENavClick read FBeforeAction write FBeforeAction;
    property OnClick: ENavClick read FOnClick write FOnClick;
  end;

implementation

const
  SDeleteRecordQuestion = 'Delete record?';
  { a navigator's icons, as Delphi 7's glyphs show them }
  NavMarks: array[TNavigateBtn] of TMarkKind = (mkFirst, mkArrowLeft, mkArrowRight, mkLast, mkPlus, mkMinus,
    mkArrowUp, mkTick, mkCross, mkRetry);

{ ---- TFieldDataLink ---- }

procedure TFieldDataLink.SetFieldName(const Value: string);
begin
  if FFieldName = Value then Exit;
  FFieldName := Value;
  UpdateField;
end;

procedure TFieldDataLink.SetField(Value: TField);
begin
  if FField = Value then Exit;
  FField := Value;
  EditingChanged;
  RecordChanged(nil);
end;

procedure TFieldDataLink.UpdateField;
begin
  if Active and (FFieldName <> '') then SetField(DataSet.FindField(FFieldName)) else SetField(nil);
end;

function TFieldDataLink.GetCanModify: Boolean;
begin
  Result := not ReadOnly and (FField <> nil) and FField.CanModify;
end;

function TFieldDataLink.Edit: Boolean;
begin
  if CanModify then inherited Edit;
  Result := FEditing;
end;

procedure TFieldDataLink.Modified;
begin
  FModified := True;
end;

procedure TFieldDataLink.Reset;
begin
  RecordChanged(nil);
end;

procedure TFieldDataLink.ActiveChanged;
begin
  UpdateField;
  if Assigned(FOnActiveChange) then FOnActiveChange(Self);
end;

procedure TFieldDataLink.EditingChanged;
var
  E: Boolean;
begin
  E := inherited Editing and CanModify;
  if E = FEditing then Exit;
  FEditing := E;
  FModified := False;
  if Assigned(FOnEditingChange) then FOnEditingChange(Self);
end;

procedure TFieldDataLink.FocusControl(Field: TField);
begin
end;

procedure TFieldDataLink.LayoutChanged;
begin
  UpdateField;
end;

procedure TFieldDataLink.RecordChanged(Field: TField);
begin
  if (Field = nil) or (Field = FField) then
  begin
    if Assigned(FOnDataChange) then FOnDataChange(Self);
    FModified := False;
  end;
end;

procedure TFieldDataLink.UpdateData;
begin
  if FModified then
  begin
    if (FField <> nil) and Assigned(FOnUpdateData) then FOnUpdateData(Self);
    FModified := False;
  end;
end;

{ a data link of Control, its events Control's }
function NewLink(Control: TComponent; DataChange, UpdateData: TNotifyEvent): TFieldDataLink;
begin
  Result := TFieldDataLink.Create;
  Result.Control := Control;
  Result.OnDataChange := DataChange;
  Result.OnUpdateData := UpdateData;
end;

{ ---- TDBEdit ---- }

constructor TDBEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBEdit.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBEdit.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBEdit.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBEdit.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBEdit.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBEdit.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBEdit.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBEdit.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
  inherited ReadOnly := Value;
end;

procedure TDBEdit.DataChange(Sender: TObject);
begin
  FShowing := True;
  try
    if FDataLink.Field = nil then Text := ''
    else if FDataLink.Editing then Text := FDataLink.Field.Text
    else Text := FDataLink.Field.DisplayText;
    inherited ReadOnly := not FDataLink.CanModify;
  finally
    FShowing := False;
  end;
end;

procedure TDBEdit.UpdateData(Sender: TObject);
begin
  FDataLink.Field.Text := Text;
end;

{ as the VCL's: a key that changes the text puts the record into edit before it changes it; a change of the text marks
  the control's value for the post }
procedure TDBEdit.KeyPress(var Key: Char);
begin
  inherited KeyPress(Key);
  if (Key >= #32) or (Key = #8) then
    if (FDataLink.Field <> nil) and not FDataLink.Edit then Key := #0;
end;

procedure TDBEdit.Change;
begin
  if not FShowing and FDataLink.Editing then FDataLink.Modified;
  inherited Change;
end;

{ ---- TDBText ---- }

constructor TDBText.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  AutoSize := False;
  FDataLink := NewLink(Self, DataChange, nil);
end;

destructor TDBText.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBText.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBText.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBText.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBText.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBText.GetField: TField;
begin
  Result := FDataLink.Field;
end;

procedure TDBText.DataChange(Sender: TObject);
begin
  if FDataLink.Field = nil then Caption := '' else Caption := FDataLink.Field.DisplayText;
end;

{ ---- TDBMemo ---- }

constructor TDBMemo.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAutoDisplay := True;
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBMemo.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBMemo.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBMemo.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBMemo.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBMemo.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBMemo.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBMemo.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBMemo.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
  inherited ReadOnly := Value;
end;

procedure TDBMemo.LoadMemo;
begin
  DataChange(Self);
end;

procedure TDBMemo.DataChange(Sender: TObject);
begin
  FShowing := True;
  try
    { the memo's lines one line feed apart, as it holds them }
    if FDataLink.Field = nil then Text := ''
    else if FDataLink.Field is TBlobField then Text := StringReplace(FDataLink.Field.AsString, #13#10, #10, [rfReplaceAll])
    else Text := StringReplace(FDataLink.Field.Text, #13#10, #10, [rfReplaceAll]);
    inherited ReadOnly := not FDataLink.CanModify;
  finally
    FShowing := False;
  end;
end;

procedure TDBMemo.UpdateData(Sender: TObject);
begin
  FDataLink.Field.AsString := StringReplace(Text, #10, #13#10, [rfReplaceAll]);
end;

procedure TDBMemo.KeyPress(var Key: Char);
begin
  inherited KeyPress(Key);
  if (Key >= #32) or (Key = #8) or (Key = #13) then
    if (FDataLink.Field <> nil) and not FDataLink.Edit then Key := #0;
end;

procedure TDBMemo.Change;
begin
  if not FShowing and FDataLink.Editing then FDataLink.Modified;
  inherited Change;
end;

{ ---- TDBCheckBox ---- }

constructor TDBCheckBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FValueCheck := 'True';
  FValueUncheck := 'False';
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBCheckBox.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBCheckBox.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBCheckBox.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBCheckBox.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBCheckBox.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBCheckBox.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBCheckBox.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBCheckBox.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

function TDBCheckBox.ValueMatch(const Values, Value: string): Boolean;
var
  P: Integer;
begin
  Result := False;
  P := 1;
  while P <= Length(Values) do
    if AnsiSameText(ExtractFieldName(Values, P), Value) then
    begin
      Result := True;
      Exit;
    end;
end;

procedure TDBCheckBox.DataChange(Sender: TObject);
var
  F: TField;
begin
  F := FDataLink.Field;
  FShowing := True;
  try
    if (F = nil) or F.IsNull then Checked := False
    else if F.DataType = ftBoolean then Checked := F.AsBoolean
    else Checked := ValueMatch(FValueCheck, F.Text);
  finally
    FShowing := False;
  end;
end;

procedure TDBCheckBox.UpdateData(Sender: TObject);
var
  P: Integer;
  S: string;
begin
  if FDataLink.Field.DataType = ftBoolean then FDataLink.Field.AsBoolean := Checked
  else
  begin
    P := 1;
    if Checked then S := ExtractFieldName(FValueCheck, P) else S := ExtractFieldName(FValueUncheck, P);
    FDataLink.Field.Text := S;
  end;
end;

procedure TDBCheckBox.Toggled;
var
  NewState: Boolean;
begin
  if FShowing or (FDataLink.Field = nil) then Exit;
  { the record put into edit shows the field's value again: the tap's state kept over it }
  NewState := Checked;
  if FDataLink.Edit then
  begin
    FShowing := True;
    try
      Checked := NewState;
    finally
      FShowing := False;
    end;
    FDataLink.Modified;
  end
  else
    { a field that cannot change keeps its mark }
    DataChange(Self);
end;

{ ---- TDBComboBox ---- }

constructor TDBComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBComboBox.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBComboBox.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBComboBox.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBComboBox.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBComboBox.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBComboBox.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBComboBox.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBComboBox.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

procedure TDBComboBox.DataChange(Sender: TObject);
begin
  if FDataLink.Field = nil then Text := '' else Text := FDataLink.Field.Text;
end;

procedure TDBComboBox.UpdateData(Sender: TObject);
begin
  FDataLink.Field.Text := Text;
end;

procedure TDBComboBox.Chosen(Index: Integer);
begin
  if (FDataLink.Field <> nil) and not FDataLink.Edit then
  begin
    DataChange(Self);
    Exit;
  end;
  inherited Chosen(Index);
  FDataLink.Modified;
end;

{ ---- TDBListBox ---- }

constructor TDBListBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBListBox.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBListBox.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBListBox.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBListBox.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBListBox.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBListBox.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBListBox.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBListBox.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

procedure TDBListBox.DataChange(Sender: TObject);
begin
  if FDataLink.Field = nil then ItemIndex := -1 else ItemIndex := Items.IndexOf(FDataLink.Field.Text);
end;

procedure TDBListBox.UpdateData(Sender: TObject);
begin
  if ItemIndex >= 0 then FDataLink.Field.Text := Items[ItemIndex] else FDataLink.Field.Text := '';
end;

procedure TDBListBox.Chosen(Index: Integer);
begin
  if (FDataLink.Field <> nil) and not FDataLink.Edit then
  begin
    DataChange(Self);
    Exit;
  end;
  inherited Chosen(Index);
  FDataLink.Modified;
end;

{ ---- TDBRadioGroup ---- }

constructor TDBRadioGroup.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FValues := TStringList.Create;
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBRadioGroup.Destroy;
begin
  FDataLink.Free;
  FValues.Free;
  inherited Destroy;
end;

function TDBRadioGroup.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBRadioGroup.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBRadioGroup.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBRadioGroup.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBRadioGroup.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBRadioGroup.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBRadioGroup.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

procedure TDBRadioGroup.SetValues(Value: TStrings);
begin
  FValues.Assign(Value);
  DataChange(Self);
end;

function TDBRadioGroup.ItemValue(I: Integer): string;
begin
  if I < FValues.Count then Result := FValues[I] else Result := Items[I];
end;

procedure TDBRadioGroup.SetValue(const Value: string);
var
  I, Found: Integer;
begin
  FValue := Value;
  Found := -1;
  for I := 0 to Items.Count - 1 do
    if AnsiSameText(ItemValue(I), Value) then Found := I;
  FShowing := True;
  try
    ItemIndex := Found;
  finally
    FShowing := False;
  end;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TDBRadioGroup.DataChange(Sender: TObject);
begin
  if FDataLink.Field = nil then SetValue('') else SetValue(FDataLink.Field.Text);
end;

procedure TDBRadioGroup.UpdateData(Sender: TObject);
begin
  FDataLink.Field.Text := FValue;
end;

procedure TDBRadioGroup.Click;
var
  I: Integer;
begin
  I := ItemIndex;
  if not FShowing and (I >= 0) then
    if (FDataLink.Field = nil) or FDataLink.Edit then
    begin
      { the record put into edit shows the field's value again: the tapped item kept over it }
      FShowing := True;
      try
        ItemIndex := I;
      finally
        FShowing := False;
      end;
      FValue := ItemValue(I);
      FDataLink.Modified;
      if Assigned(FOnChange) then FOnChange(Self);
    end
    else
      DataChange(Self);
  inherited Click;
end;

{ ---- TDBImage ---- }

constructor TDBImage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAutoDisplay := True;
  FBorderStyle := bsSingle;
  Color := clWindow;
  Width := 105;
  Height := 105;
  FDataLink := NewLink(Self, DataChange, UpdateData);
end;

destructor TDBImage.Destroy;
begin
  FDataLink.Free;
  inherited Destroy;
end;

function TDBImage.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBImage.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBImage.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBImage.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBImage.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBImage.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBImage.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

{ a field's frame, as an edit's: the VCL's TDBImage is a sunken field }
procedure TDBImage.UpdateView;
begin
  inherited UpdateView;
  if (View <> nil) and (FBorderStyle = bsSingle) then View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
end;

procedure TDBImage.LoadPicture;
var
  S: TMemoryStream;
  F: TField;
begin
  F := FDataLink.Field;
  if (F = nil) or F.IsNull then
  begin
    Picture.Graphic := nil;
    Exit;
  end;
  S := TMemoryStream.Create;
  try
    TBlobField(F).SaveToStream(S);
    S.Position := 0;
    try
      Picture.Bitmap.LoadFromStream(S);
    except
      on E: EInvalidGraphic do Picture.Graphic := nil;
    end;
  finally
    S.Free;
  end;
end;

procedure TDBImage.DataChange(Sender: TObject);
begin
  if FAutoDisplay then LoadPicture;
end;

procedure TDBImage.UpdateData(Sender: TObject);
var
  S: TMemoryStream;
begin
  S := TMemoryStream.Create;
  try
    if not Picture.Bitmap.Empty then Picture.Bitmap.SaveToStream(S);
    S.Position := 0;
    if S.Size = 0 then FDataLink.Field.Clear else TBlobField(FDataLink.Field).LoadFromStream(S);
  finally
    S.Free;
  end;
end;

procedure TDBImage.PictureChanged;
begin
  if (FDataLink.Field <> nil) and FDataLink.Edit then FDataLink.Modified;
end;

{ ---- TDBLookupComboBox ---- }

type
  TLookupListLink = class(TDataLink)
  public
    Combo: TDBLookupComboBox;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
  end;

procedure TLookupListLink.ActiveChanged;
begin
  Combo.ListChanged;
end;

procedure TLookupListLink.DataSetChanged;
begin
  if DataSet.State = dsBrowse then Combo.ListChanged;
end;

constructor TDBLookupComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FKeys := TStringList.Create;
  FKeyValue := Null;
  FDropDownRows := 7;
  FDataLink := NewLink(Self, DataChange, UpdateData);
  FListLink := TLookupListLink.Create;
  TLookupListLink(FListLink).Combo := Self;
end;

destructor TDBLookupComboBox.Destroy;
begin
  FDataLink.Free;
  FListLink.Free;
  FKeys.Free;
  inherited Destroy;
end;

function TDBLookupComboBox.GetDataField: string;
begin
  Result := FDataLink.FieldName;
end;

procedure TDBLookupComboBox.SetDataField(const Value: string);
begin
  FDataLink.FieldName := Value;
end;

function TDBLookupComboBox.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBLookupComboBox.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
end;

function TDBLookupComboBox.GetListSource: TDataSource;
begin
  Result := FListLink.DataSource;
end;

procedure TDBLookupComboBox.SetListSource(Value: TDataSource);
begin
  FListLink.DataSource := Value;
end;

function TDBLookupComboBox.GetField: TField;
begin
  Result := FDataLink.Field;
end;

function TDBLookupComboBox.GetReadOnly: Boolean;
begin
  Result := FDataLink.ReadOnly;
end;

procedure TDBLookupComboBox.SetReadOnly(Value: Boolean);
begin
  FDataLink.ReadOnly := Value;
end;

procedure TDBLookupComboBox.ListChanged;
var
  D: TDataSet;
  KF, LF: TField;
  B: TBookmark;
begin
  if FListing then Exit;
  Items.Clear;
  FKeys.Clear;
  D := FListLink.DataSet;
  if (D = nil) or not D.Active or (FKeyField = '') then Exit;
  KF := D.FindField(FKeyField);
  if FListField <> '' then LF := D.FindField(FListField) else LF := KF;
  if (KF = nil) or (LF = nil) then Exit;
  FListing := True;
  D.DisableControls;
  B := D.GetBookmark;
  try
    D.First;
    while not D.Eof do
    begin
      Items.Add(LF.DisplayText);
      FKeys.Add(KF.AsString);
      D.Next;
    end;
    if B <> nil then D.GotoBookmarkPtr(B);
  finally
    D.EnableControls;
    FListing := False;
  end;
  SetKeyValue(FKeyValue);
end;

procedure TDBLookupComboBox.SetKeyValue(const Value: Variant);
var
  I: Integer;
begin
  FKeyValue := Value;
  I := FKeys.IndexOf(VarToStr(Value));
  if VarIsNull(Value) or VarIsEmpty(Value) then I := -1;
  ItemIndex := I;
  if I >= 0 then Text := Items[I] else Text := '';
end;

procedure TDBLookupComboBox.DataChange(Sender: TObject);
begin
  if FDataLink.Field = nil then SetKeyValue(Null) else SetKeyValue(FDataLink.Field.Value);
end;

procedure TDBLookupComboBox.UpdateData(Sender: TObject);
begin
  FDataLink.Field.Value := FKeyValue;
end;

procedure TDBLookupComboBox.Chosen(Index: Integer);
begin
  if (FDataLink.Field <> nil) and not FDataLink.Edit then
  begin
    DataChange(Self);
    Exit;
  end;
  inherited Chosen(Index);
  if (Index >= 0) and (Index < FKeys.Count) then FKeyValue := FKeys[Index];
  FDataLink.Modified;
end;

{ ---- TDBNavigator ---- }

type
  TNavDataLink = class(TDataLink)
  public
    Navigator: TDBNavigator;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure EditingChanged; override;
  end;

procedure TNavDataLink.ActiveChanged;
begin
  Navigator.EnableButtons;
end;

procedure TNavDataLink.DataSetChanged;
begin
  Navigator.EnableButtons;
end;

procedure TNavDataLink.EditingChanged;
begin
  Navigator.EnableButtons;
end;

procedure TNavButton.Click;
begin
  inherited Click;
  FNavigator.BtnClick(FIndex);
end;

constructor TDBNavigator.Create(AOwner: TComponent);
var
  I: TNavigateBtn;
begin
  inherited Create(AOwner);
  FDataLink := TNavDataLink.Create;
  TNavDataLink(FDataLink).Navigator := Self;
  FHints := TStringList.Create;
  FConfirmDelete := True;
  FVisibleButtons := [nbFirst, nbPrior, nbNext, nbLast, nbInsert, nbDelete, nbEdit, nbPost, nbCancel, nbRefresh];
  for I := Low(TNavigateBtn) to High(TNavigateBtn) do
  begin
    Buttons[I] := TNavButton.Create(Self);
    Buttons[I].FIndex := I;
    Buttons[I].FNavigator := Self;
    Buttons[I].FMark := NavMarks[I];
    Buttons[I].FHasMark := True;
    Buttons[I].Parent := Self;
  end;
  Width := 240;
  Height := 25;
  ArrangeButtons;
  EnableButtons;
end;

destructor TDBNavigator.Destroy;
begin
  FDataLink.Free;
  FHints.Free;
  inherited Destroy;
end;

procedure TDBNavigator.Loaded;
begin
  inherited Loaded;
  ArrangeButtons;
  EnableButtons;
end;

procedure TDBNavigator.Refresh;
begin
  ArrangeButtons;
  inherited Refresh;
end;

{ as the VCL's: the visible buttons Width div their count wide, the remainder one pixel more each from the first }
procedure TDBNavigator.ArrangeButtons;
var
  I: TNavigateBtn;
  Count, W, Space, X, BW: Integer;
begin
  Count := 0;
  for I := Low(TNavigateBtn) to High(TNavigateBtn) do
    if I in FVisibleButtons then Inc(Count);
  if Count = 0 then Count := 1;
  W := Width div Count;
  Space := Width - W * Count;
  X := 0;
  for I := Low(TNavigateBtn) to High(TNavigateBtn) do
  begin
    Buttons[I].Visible := I in FVisibleButtons;
    if not (I in FVisibleButtons) then Continue;
    BW := W;
    if Space > 0 then
    begin
      Inc(BW);
      Dec(Space);
    end;
    Buttons[I].SetBounds(X, 0, BW, Height);
    Inc(X, BW);
  end;
end;

procedure TDBNavigator.SetVisibleButtons(Value: TButtonSet);
begin
  FVisibleButtons := Value;
  ArrangeButtons;
end;

procedure TDBNavigator.SetFlat(Value: Boolean);
var
  I: TNavigateBtn;
begin
  FFlat := Value;
  for I := Low(TNavigateBtn) to High(TNavigateBtn) do Buttons[I].Flat := Value;
end;

procedure TDBNavigator.SetHints(Value: TStrings);
begin
  FHints.Assign(Value);
end;

function TDBNavigator.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TDBNavigator.SetDataSource(Value: TDataSource);
begin
  FDataLink.DataSource := Value;
  EnableButtons;
end;

procedure TDBNavigator.EnableButtons;
var
  D: TDataSet;
  Up, Down, Edit, CanModify: Boolean;
begin
  D := FDataLink.DataSet;
  if (D = nil) or not FDataLink.Active then
  begin
    Buttons[nbFirst].Enabled := False;
    Buttons[nbPrior].Enabled := False;
    Buttons[nbNext].Enabled := False;
    Buttons[nbLast].Enabled := False;
    Buttons[nbInsert].Enabled := False;
    Buttons[nbDelete].Enabled := False;
    Buttons[nbEdit].Enabled := False;
    Buttons[nbPost].Enabled := False;
    Buttons[nbCancel].Enabled := False;
    Buttons[nbRefresh].Enabled := False;
    Exit;
  end;
  Edit := D.State in dsEditModes;
  CanModify := D.CanModify;
  Up := not D.Bof and not Edit;
  Down := not D.Eof and not Edit;
  Buttons[nbFirst].Enabled := Up;
  Buttons[nbPrior].Enabled := Up;
  Buttons[nbNext].Enabled := Down;
  Buttons[nbLast].Enabled := Down;
  Buttons[nbInsert].Enabled := CanModify;
  Buttons[nbDelete].Enabled := CanModify and not D.IsEmpty;
  Buttons[nbEdit].Enabled := CanModify and not Edit;
  Buttons[nbPost].Enabled := CanModify and Edit;
  Buttons[nbCancel].Enabled := CanModify and Edit;
  Buttons[nbRefresh].Enabled := not Edit;
end;

procedure TDBNavigator.BtnClick(Index: TNavigateBtn);
var
  D: TDataSet;
begin
  D := FDataLink.DataSet;
  if (D = nil) or not FDataLink.Active then Exit;
  if Assigned(FBeforeAction) then FBeforeAction(Self, Index);
  case Index of
    nbFirst: D.First;
    nbPrior: D.Prior;
    nbNext: D.Next;
    nbLast: D.Last;
    nbInsert: D.Insert;
    nbDelete:
      if not FConfirmDelete or (MessageDlg(SDeleteRecordQuestion, mtConfirmation, mbOKCancel, 0) <> mrCancel) then
        D.Delete;
    nbEdit: D.Edit;
    nbPost: D.Post;
    nbCancel: D.Cancel;
    nbRefresh: D.Refresh;
  end;
  EnableButtons;
  if Assigned(FOnClick) then FOnClick(Self, Index);
end;

end.
