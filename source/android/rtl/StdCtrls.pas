{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit StdCtrls;

{ D6 Studio's StdCtrls for Android programs: TLabel (a TextView), TButton (a Button), TEdit and TMemo (EditTexts),
  TCheckBox and TRadioButton (a CheckBox, a RadioButton; one radio button checked among its parent's), TListBox (rows
  of text in a ScrollView), TComboBox (its text in a frame, Android's popup menu for the list), TGroupBox (a framed
  area with its caption). Each is drawn where and as large as the form designer draws it - its text, mark and frame in
  the designer's places, at the form's scale - in Material 3's look: a filled rounded button, outlined fields with
  rounded corners, Material's check box, radio button and drop-down arrow, in the colour roles of Controls.ThemeColor;
  the texts in the form's font. }

interface

uses
  Types, Classes, Graphics, Controls, AndroidApi, SysUtils;

type
  TMarkKind = (mkCheck, mkRadio, mkArrow);

  { a check box's or radio button's mark, or a combo box's drop-down arrow, as Material 3 draws it, in its bounds }
  TMarkDrawable = class(JDrawable)
  public
    Kind: TMarkKind;
    Checked: Boolean;
    Accent: Integer;          // a checked mark's colour, the arrow's
    Border: Integer;          // an unchecked mark's frame
    Tick: Integer;            // the check box's tick
    procedure draw(Canvas: JCanvas); override;
    procedure setAlpha(Alpha: Integer); override;
    procedure setColorFilter(Filter: JColorFilter); override;
    function getOpacity: Integer; override;
  end;

  { a control that shows text: its caption or text in its font }
  TTextControl = class(TControl)
  protected
    FGravity: Integer;
    function TextOf: string; virtual;
    procedure UpdateView; override;
  end;

  TLabel = class(TTextControl)
  private
    FAutoSize, FWordWrap: Boolean;
    procedure SetAutoSize(Value: Boolean);
    procedure SetWordWrap(Value: Boolean);
  protected
    function CreateView(Ctx: JContext): JView; override;
    function ViewWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    { as the VCL's: AutoSize, a label of one line as wide as its text in the device's font - which the designer's
      font, measured there, is not -; WordWrap, its lines broken at its width }
    property AutoSize: Boolean read FAutoSize write SetAutoSize;
    property WordWrap: Boolean read FWordWrap write SetWordWrap;
  end;

  TButton = class(TTextControl)
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TCustomEdit = class(TTextControl)
  private
    FText: string;
    function GetText: string;
    procedure SetText(const Value: string);
  protected
    function TextOf: string; override;
    function EditView(Ctx: JContext; SingleLine: Boolean): JView;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Text: string read GetText write SetText;
  end;

  TEdit = class(TCustomEdit)
  protected
    function CreateView(Ctx: JContext): JView; override;
  end;

  TMemo = class(TCustomEdit)
  private
    FLines: TStrings;
    procedure LinesChanged(Sender: TObject);
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Lines: TStrings read FLines;
  end;

  { a check box or a radio button: Material's mark at the designer's place and size, the text beside it }
  TButtonControl = class(TTextControl, JOnCheckedChangeListener)
  private
    FChecked: Boolean;
    FMark: TMarkDrawable;
    function GetChecked: Boolean;
  protected
    procedure SetChecked(Value: Boolean); virtual;
    function MarkView(B: JCompoundButton; Kind: TMarkKind): JView;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    { a tap changed it: its mark drawn again }
    procedure onCheckedChanged(B: JCompoundButton; Checked: Boolean);
    property Checked: Boolean read GetChecked write SetChecked;
  end;

  TCheckBox = class(TButtonControl)
  protected
    function CreateView(Ctx: JContext): JView; override;
  end;

  TRadioButton = class(TButtonControl)
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure SetChecked(Value: Boolean); override;
    function NeedsClicks: Boolean; override;
  public
    procedure Click; override;
  end;

  { the item lists: their Items, the one chosen (Chosen: the user's choice) }
  TCustomListControl = class(TControl)
  private
    FItems: TStrings;
    FItemIndex: Integer;
    FOnChange: TNotifyEvent;       // a combo box's OnChange
    procedure ItemsChanged(Sender: TObject);
    procedure SetItemIndex(Value: Integer);
  protected
    procedure Chosen(Index: Integer); virtual;
    procedure UpdateView; override;
    { the items and the one chosen shown again }
    procedure ShowItems; virtual; abstract;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Clear;
    property Items: TStrings read FItems;
    property ItemIndex: Integer read FItemIndex write SetItemIndex;
  end;

  TListBox = class;

  { a row's tap, to its list }
  TListRow = class(TObject, JOnClickListener)
  public
    List: TListBox;
    Index: Integer;
    procedure onClick(V: JView);
  end;

  TListBox = class(TCustomListControl)
  private
    FItemHeight: Integer;
    FRows: JFrameLayout;
    procedure SetItemHeight(Value: Integer);
  protected
    function CreateView(Ctx: JContext): JView; override;
    function NeedsClicks: Boolean; override;
    procedure ShowItems; override;
  public
    constructor Create(AOwner: TComponent); override;
    property ItemHeight: Integer read FItemHeight write SetItemHeight;
  end;

  TComboBox = class(TCustomListControl, JOnMenuItemClickListener)
  private
    FText: string;
    FShown: JTextView;
    FArrow: JView;
    FArrowMark: TMarkDrawable;
    function GetText: string;
    procedure SetText(const Value: string);
  protected
    function CreateView(Ctx: JContext): JView; override;
    function NeedsClicks: Boolean; override;
    procedure ShowItems; override;
  public
    constructor Create(AOwner: TComponent); override;
    { a tap: the items in Android's popup menu }
    procedure Click; override;
    function onMenuItemClick(Item: JMenuItem): Boolean;
    property Text: string read GetText write SetText;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { a frame through the middle of its caption's line, the caption at its left }
  TGroupBox = class(TWinControl)
  private
    FFrame: JView;
    FTitle: JTextView;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

const
  { the designer's geometry, in form pixels: a check box's or radio button's mark, the gap to its text; the corners of a
    field; a combo box's arrow at its right }
  MarkSize = 13;
  MarkGap = 2;
  FieldRadius = 4;
  ArrowWidth = 18;

{ Android's minimum size and padding off: the view as large as the form says }
procedure CompactView(V: JTextView);
{ a rounded box in Control's scale: Fill (0: none), a frame of Stroke's colour (0: none) StrokeWidth form pixels wide,
  corners of Radius form pixels }
function RoundBox(Control: TControl; Fill, Stroke: Integer; StrokeWidth, Radius: Single): JGradientDrawable;
{ D shown with a ripple of Ripple's colour when pressed }
function Pressable(D: JDrawable; Ripple: Integer): JDrawable;
{ a field's outlined frame in Control's state: Material's outline, 2 px of the primary colour while it has the focus, faded
  while it is disabled; filled with Fill }
function FieldFrame(Control: TControl; Fill: Integer): JDrawable;

implementation

{ ---- TMarkDrawable ---- }

procedure TMarkDrawable.draw(Canvas: JCanvas);
var
  R: JRect;
  P: JPaint;
  Path: JPath;
  X, Y, S, W, H: Single;
begin
  R := getBounds;
  W := R.right - R.left;
  H := R.bottom - R.top;
  if W < H then S := W else S := H;
  X := R.left + (W - S) / 2;
  Y := R.top + (H - S) / 2;
  P := JPaint.Create(PAINT_ANTI_ALIAS);
  case Kind of
    mkCheck:
      if Checked then
      begin
        { a filled box with the tick in it: Material's 18 dp box at the mark's size }
        P.setColor(Accent);
        Canvas.drawRoundRect(X, Y, X + S, Y + S, S * 2 / 18, S * 2 / 18, P);
        P.setColor(Tick);
        P.setStyle(JPaintStyle.valueOf('STROKE'));
        P.setStrokeWidth(S * 2 / 18);
        P.setStrokeCap(JPaintCap.valueOf('ROUND'));
        P.setStrokeJoin(JPaintJoin.valueOf('ROUND'));
        Path := JPath.Create;
        Path.moveTo(X + S * 0.24, Y + S * 0.52);
        Path.lineTo(X + S * 0.42, Y + S * 0.70);
        Path.lineTo(X + S * 0.78, Y + S * 0.32);
        Canvas.drawPath(Path, P);
      end
      else
      begin
        P.setColor(Border);
        P.setStyle(JPaintStyle.valueOf('STROKE'));
        P.setStrokeWidth(S * 2 / 18);
        Canvas.drawRoundRect(X + S / 18, Y + S / 18, X + S - S / 18, Y + S - S / 18, S * 2 / 18, S * 2 / 18, P);
      end;
    mkRadio:
      begin
        { a ring - Material's 20 dp at the mark's size - and its dot when checked }
        P.setStyle(JPaintStyle.valueOf('STROKE'));
        P.setStrokeWidth(S * 2 / 20);
        if Checked then P.setColor(Accent) else P.setColor(Border);
        Canvas.drawCircle(X + S / 2, Y + S / 2, S / 2 - S / 20, P);
        if Checked then
        begin
          P.setStyle(JPaintStyle.valueOf('FILL'));
          Canvas.drawCircle(X + S / 2, Y + S / 2, S * 5 / 20, P);
        end;
      end;
    mkArrow:
      begin
        { Material's drop-down arrow: a triangle 10 x 5 of 24 }
        P.setColor(Accent);
        Path := JPath.Create;
        Path.moveTo(X + S * 7 / 24, Y + S * 10 / 24);
        Path.lineTo(X + S * 17 / 24, Y + S * 10 / 24);
        Path.lineTo(X + S / 2, Y + S * 15 / 24);
        Canvas.drawPath(Path, P);
      end;
  end;
end;

procedure TMarkDrawable.setAlpha(Alpha: Integer);
begin
end;

procedure TMarkDrawable.setColorFilter(Filter: JColorFilter);
begin
end;

function TMarkDrawable.getOpacity: Integer;
begin
  Result := OPACITY_TRANSLUCENT;
end;

{ ---- the frames ---- }

procedure CompactView(V: JTextView);
begin
  V.setMinHeight(0);
  V.setMinimumHeight(0);
  V.setMinWidth(0);
  V.setMinimumWidth(0);
  V.setPadding(0, 0, 0, 0);
end;

function RoundBox(Control: TControl; Fill, Stroke: Integer; StrokeWidth, Radius: Single): JGradientDrawable;
var
  W: Integer;
begin
  Result := JGradientDrawable.Create;
  Result.setColor(Fill);
  if Stroke <> 0 then
  begin
    W := Round(StrokeWidth * Control.Scale);
    if W < 1 then W := 1;
    Result.setStroke(W, Stroke);
  end;
  Result.setCornerRadius(Radius * Control.Scale);
end;

function Pressable(D: JDrawable; Ripple: Integer): JDrawable;
begin
  Result := JRippleDrawable.Create(JColorStateList.valueOf(Ripple), D, nil);
end;

function FieldFrame(Control: TControl; Fill: Integer): JDrawable;
var
  S: JStateListDrawable;
  Focused, Any: TIntegerDynArray;
begin
  if not Control.Enabled then
  begin
    Result := RoundBox(Control, Fill, Faded(ThemeColor(trOnSurface), 12), 1, FieldRadius);
    Exit;
  end;
  S := JStateListDrawable.Create;
  SetLength(Focused, 1);
  Focused[0] := STATE_FOCUSED;
  S.addState(Focused, RoundBox(Control, Fill, ThemeColor(trPrimary), 2, FieldRadius));
  SetLength(Any, 0);
  S.addState(Any, RoundBox(Control, Fill, ThemeColor(trOutline), 1, FieldRadius));
  Result := S;
end;

{ ---- TTextControl ---- }

function TTextControl.TextOf: string;
begin
  Result := Caption;
end;

procedure TTextControl.UpdateView;
var
  TV: JTextView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  TV := JTextView(View);
  TV.setText(TextOf);
  ApplyFont(TV);
  TV.setGravity(FGravity);
  TV.setIncludeFontPadding(False);
end;

{ ---- TLabel, TButton ---- }

constructor TLabel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_TOP_LEFT;
  FAutoSize := True;
  Width := 32;
  Height := 13;
end;

function TLabel.CreateView(Ctx: JContext): JView;
begin
  Result := JTextView.Create(Ctx);
end;

function TLabel.ViewWidth: Integer;
begin
  if FAutoSize and not FWordWrap and (Align = alNone) then Result := WRAP_CONTENT
  else Result := inherited ViewWidth;
end;

procedure TLabel.SetAutoSize(Value: Boolean);
begin
  FAutoSize := Value;
  UpdateBounds;
end;

procedure TLabel.SetWordWrap(Value: Boolean);
begin
  FWordWrap := Value;
  UpdateBounds;
end;

constructor TButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_CENTER;
end;

function TButton.CreateView(Ctx: JContext): JView;
var
  B: JButton;
begin
  B := JButton.Create(Ctx);
  B.setAllCaps(False);
  CompactView(B);
  Result := B;
end;

{ Material's filled button: the primary colour, its corners fully round, the text in the colour on it }
procedure TButton.UpdateView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  if Enabled then
  begin
    View.setBackground(Pressable(RoundBox(Self, ThemeColor(trPrimary), 0, 0, Height / 2),
      Faded(ThemeColor(trOnPrimary), 24)));
    JTextView(View).setTextColor(ThemeColor(trOnPrimary));
  end
  else
  begin
    View.setBackground(RoundBox(Self, Faded(ThemeColor(trOnSurface), 12), 0, 0, Height / 2));
    JTextView(View).setTextColor(Faded(ThemeColor(trOnSurface), 38));
  end;
end;

{ ---- TEdit, TMemo ---- }

constructor TCustomEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_LEFT_CENTER;
  Color := clWindow;
  Width := 121;
  Height := 21;
end;

function TCustomEdit.TextOf: string;
begin
  Result := FText;
end;

function TCustomEdit.GetText: string;
begin
  if View <> nil then FText := JTextView(View).getText.toString;
  Result := FText;
end;

procedure TCustomEdit.SetText(const Value: string);
begin
  FText := Value;
  UpdateView;
end;

{ an EditText, its text as far inside its frame as the designer's: 3 px from the left, a memo's first line 3 px down }
function TCustomEdit.EditView(Ctx: JContext; SingleLine: Boolean): JView;
var
  E: JEditText;
begin
  E := JEditText.Create(Ctx);
  E.setSingleLine(SingleLine);
  CompactView(E);
  if SingleLine then E.setPadding(Px(3), Px(2), Px(3), Px(2)) else E.setPadding(Px(3), Px(3), Px(3), Px(2));
  Result := E;
end;

procedure TCustomEdit.UpdateView;
begin
  inherited UpdateView;
  if View <> nil then View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
end;

function TEdit.CreateView(Ctx: JContext): JView;
begin
  Result := EditView(Ctx, True);
end;

constructor TMemo.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_TOP_LEFT;
  FLines := TStringList.Create;
  FLines.OnChange := LinesChanged;
  Width := 185;
  Height := 89;
end;

procedure TMemo.LinesChanged(Sender: TObject);
var
  S: string;
begin
  { one line feed between the lines, none after the last }
  S := StringReplace(FLines.Text, #13#10, #10, [rfReplaceAll]);
  if (S <> '') and (S[Length(S)] = #10) then Delete(S, Length(S), 1);
  Text := S;
end;

function TMemo.CreateView(Ctx: JContext): JView;
begin
  Result := EditView(Ctx, False);
end;

{ the lines as far apart as Windows sets them }
procedure TMemo.UpdateView;
var
  TV: JTextView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  TV := JTextView(View);
  TV.setLineSpacing(0, 1);
  TV.setLineSpacing(Px(LineHeight) - TV.getLineHeight, 1);
end;

{ ---- TCheckBox, TRadioButton ---- }

constructor TButtonControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_LEFT_CENTER;
  Width := 97;
  Height := 17;
end;

{ B with Android's own mark taken off and Material's put at its left (UpdateView) }
function TButtonControl.MarkView(B: JCompoundButton; Kind: TMarkKind): JView;
begin
  CompactView(B);
  B.setButtonDrawable(nil);
  B.setBackground(nil);
  FMark := TMarkDrawable.Create;
  FMark.Kind := Kind;
  B.setOnCheckedChangeListener(Self);
  Result := B;
end;

{ the mark MarkSize square at the left, centred on the height, the text MarkGap after it, in the state's colours }
procedure TButtonControl.UpdateView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  JCompoundButton(View).setChecked(FChecked);
  if FMark = nil then Exit;
  FMark.Checked := FChecked;
  if Enabled then
  begin
    FMark.Accent := ThemeColor(trPrimary);
    FMark.Border := ThemeColor(trOnSurfaceVariant);
    FMark.Tick := ThemeColor(trOnPrimary);
  end
  else
  begin
    FMark.Accent := Faded(ThemeColor(trOnSurface), 38);
    FMark.Border := Faded(ThemeColor(trOnSurface), 38);
    FMark.Tick := ColorToArgb(clWindow);
  end;
  FMark.setBounds(0, 0, Px(MarkSize), Px(MarkSize));
  JTextView(View).setCompoundDrawables(FMark, nil, nil, nil);
  JTextView(View).setCompoundDrawablePadding(Px(MarkSize + MarkGap) - Px(MarkSize));
  FMark.invalidateSelf;
end;

procedure TButtonControl.onCheckedChanged(B: JCompoundButton; Checked: Boolean);
begin
  FChecked := Checked;
  if FMark = nil then Exit;
  FMark.Checked := Checked;
  FMark.invalidateSelf;
end;

function TButtonControl.GetChecked: Boolean;
begin
  if View <> nil then FChecked := JCompoundButton(View).isChecked;
  Result := FChecked;
end;

procedure TButtonControl.SetChecked(Value: Boolean);
begin
  FChecked := Value;
  UpdateView;
end;

function TCheckBox.CreateView(Ctx: JContext): JView;
begin
  Result := MarkView(JCheckBox.Create(Ctx), mkCheck);
end;

function TRadioButton.CreateView(Ctx: JContext): JView;
begin
  Result := MarkView(JRadioButton.Create(Ctx), mkRadio);
end;

{ checked, the other radio buttons of its parent not }
procedure TRadioButton.SetChecked(Value: Boolean);
var
  I: Integer;
begin
  inherited SetChecked(Value);
  if Value and (Parent <> nil) then
    for I := 0 to Parent.ControlCount - 1 do
      if (Parent.Controls[I] <> Self) and (Parent.Controls[I] is TRadioButton) then
        TRadioButton(Parent.Controls[I]).Checked := False;
end;

{ a tap checks it and clears the others: always listened to }
function TRadioButton.NeedsClicks: Boolean;
begin
  Result := True;
end;

procedure TRadioButton.Click;
begin
  Checked := True;
  inherited Click;
end;

{ ---- the lists ---- }

constructor TCustomListControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TStringList.Create;
  FItems.OnChange := ItemsChanged;
  FItemIndex := -1;
  Color := clWindow;
end;

{ a form's ItemIndex comes before its Items }
procedure TCustomListControl.ItemsChanged(Sender: TObject);
begin
  ShowItems;
end;

procedure TCustomListControl.Clear;
begin
  FItems.Clear;
end;

procedure TCustomListControl.SetItemIndex(Value: Integer);
begin
  FItemIndex := Value;
  ShowItems;
end;

{ the user chose Index: OnChange (a combo box's), then OnClick, as Delphi's lists tell a choice }
procedure TCustomListControl.Chosen(Index: Integer);
begin
  FItemIndex := Index;
  ShowItems;
  if Assigned(FOnChange) then FOnChange(Self);
  if Assigned(OnClick) then OnClick(Self);
end;

{ the font, the state or the scale changed: the items in them }
procedure TCustomListControl.UpdateView;
begin
  inherited UpdateView;
  ShowItems;
end;

procedure TListRow.onClick(V: JView);
begin
  List.Chosen(Index);
end;

constructor TListBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 121;
  Height := 97;
  FItemHeight := 13;
end;

{ an outlined field that scrolls, the rows inside it }
function TListBox.CreateView(Ctx: JContext): JView;
var
  S: JScrollView;
begin
  S := JScrollView.Create(Ctx);
  FRows := JFrameLayout.Create(Ctx);
  S.addView(FRows);
  Result := S;
end;

{ the rows take the taps }
function TListBox.NeedsClicks: Boolean;
begin
  Result := False;
end;

procedure TListBox.SetItemHeight(Value: Integer);
begin
  FItemHeight := Value;
  ShowItems;
end;

{ a row per item, ItemHeight tall, from the designer's first row on; the chosen one in Material's colours of a selection }
procedure TListBox.ShowItems;
var
  I, H: Integer;
  TV: JTextView;
  Row: TListRow;
begin
  if (View = nil) or (FRows = nil) then Exit;
  View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
  FRows.removeAllViews;
  H := Px(FItemHeight);
  View.setPadding(Px(1), Px(2), Px(1), Px(1));
  for I := 0 to Items.Count - 1 do
  begin
    TV := JTextView.Create(AndroidActivity);
    TV.setText(Items[I]);
    ApplyFont(TV);
    TV.setIncludeFontPadding(False);
    TV.setSingleLine(True);
    TV.setGravity(GRAVITY_LEFT_CENTER);
    TV.setPadding(Px(1), 0, Px(1), 0);
    if I = ItemIndex then
    begin
      TV.setBackgroundColor(ThemeColor(trSecondaryContainer));
      TV.setTextColor(ThemeColor(trOnSecondaryContainer));
    end;
    Row := TListRow.Create;
    Row.List := Self;
    Row.Index := I;
    TV.setOnClickListener(Row);
    TV.setLayoutParams(LayoutAt(0, I * H, -1, H));
    FRows.addView(TV);
  end;
  FRows.setLayoutParams(LayoutAt(0, 0, -1, Items.Count * H));
end;


constructor TComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 145;
  Height := 21;
end;

{ an outlined field with the text at its left and Material's drop-down arrow at its right }
function TComboBox.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  FShown := JTextView.Create(Ctx);
  FShown.setSingleLine(True);
  FShown.setIncludeFontPadding(False);
  FShown.setGravity(GRAVITY_LEFT_CENTER);
  F.addView(FShown);
  FArrow := JView.Create(Ctx);
  FArrowMark := TMarkDrawable.Create;
  FArrowMark.Kind := mkArrow;
  FArrow.setBackground(FArrowMark);
  F.addView(FArrow);
  Result := F;
end;

{ a tap opens the list }
function TComboBox.NeedsClicks: Boolean;
begin
  Result := True;
end;

{ the frame in the state's colours, the text as the font and the size say, the arrow at the right }
procedure TComboBox.ShowItems;
var
  W, H, A: Integer;
begin
  if (View = nil) or (FShown = nil) then Exit;
  View.setBackground(Pressable(FieldFrame(Self, ColorToArgb(Color)), Faded(ThemeColor(trOnSurface), 12)));
  W := Px(Width);
  H := Px(Height);
  A := Px(ArrowWidth);
  FShown.setText(Text);
  ApplyFont(FShown);
  FShown.setPadding(Px(3), 0, 0, 0);
  FShown.setLayoutParams(LayoutAt(0, 0, W - A, H));
  if Enabled then FArrowMark.Accent := ThemeColor(trOnSurfaceVariant)
  else FArrowMark.Accent := Faded(ThemeColor(trOnSurface), 38);
  FArrowMark.invalidateSelf;
  FArrow.setLayoutParams(LayoutAt(W - A, 0, A, H));
end;

procedure TComboBox.Click;
var
  P: JPopupMenu;
  I: Integer;
begin
  if (View = nil) or (Items.Count = 0) then Exit;
  P := JPopupMenu.Create(AndroidActivity, View);
  for I := 0 to Items.Count - 1 do P.getMenu.add(0, I + 1, I, Items[I]);
  P.setOnMenuItemClickListener(Self);
  P.show;
end;

function TComboBox.onMenuItemClick(Item: JMenuItem): Boolean;
begin
  Result := True;
  Chosen(Item.getItemId - 1);
end;


function TComboBox.GetText: string;
begin
  if (ItemIndex >= 0) and (ItemIndex < Items.Count) then Result := Items[ItemIndex] else Result := FText;
end;

{ the item of that text chosen; a text of no item is shown while none is chosen (a form's Text comes before its
  Items, its ItemIndex says which) }
procedure TComboBox.SetText(const Value: string);
begin
  if Items.IndexOf(Value) >= 0 then ItemIndex := Items.IndexOf(Value)
  else
  begin
    FText := Value;
    ShowItems;
  end;
end;

{ ---- TGroupBox ---- }

constructor TGroupBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 185;
  Height := 105;
end;

function TGroupBox.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  FFrame := JView.Create(Ctx);
  F.addView(FFrame);
  FTitle := JTextView.Create(Ctx);
  F.addView(FTitle);
  Result := F;
end;

{ the frame from the middle of the caption's line down, the caption 8 px in on the group's colour, which cuts the frame }
procedure TGroupBox.UpdateView;
var
  Half: Integer;
begin
  inherited UpdateView;
  if FTitle = nil then Exit;
  Half := LineHeight div 2;
  FFrame.setBackground(RoundBox(Self, 0, ThemeColor(trOutlineVariant), 1, FieldRadius));
  FFrame.setLayoutParams(LayoutAt(0, Px(Half), Px(Width), Px(Height) - Px(Half)));
  FTitle.setText(Caption);
  ApplyFont(FTitle);
  FTitle.setIncludeFontPadding(False);
  FTitle.setGravity(GRAVITY_LEFT_CENTER);
  FTitle.setPadding(Px(2), 0, Px(2), 0);
  FTitle.setBackgroundColor(ColorToArgb(Color));
  FTitle.setLayoutParams(LayoutAt(Px(6), 0, -2, Px(LineHeight)));
end;

end.
