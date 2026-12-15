{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit ExtCtrls;

{ D6 Studio's ExtCtrls for Android programs: TPanel (a view that holds others, in its colour, its caption in its middle,
  Material's outlined card), TBevel (its frame or line in Material's outline colour), TTimer (OnTimer every Interval
  milliseconds on the program's thread), TImage (an ImageView of its TPicture: a form's picture is an asset of the APK;
  its Canvas a bitmap's), TPaintBox (its OnPaint on its Canvas), TRadioGroup (a group box of radio buttons, one per
  item, in its columns), TShape (drawn in its Pen and Brush as the VCL draws it) and TSplitter (a drag of it sizes the
  control it follows, as the VCL's). }

interface

uses
  Types, Classes, Graphics, Controls, StdCtrls, AndroidApi, MaterialRoles;

type
  TBevelShape = (bsBox, bsFrame, bsTopLine, bsBottomLine, bsLeftLine, bsRightLine, bsSpacer);
  TShapeType = (stRectangle, stSquare, stRoundRect, stRoundSquare, stEllipse, stCircle);
  TResizeStyle = (rsNone, rsLine, rsUpdate, rsPattern);
  TCanResizeEvent = procedure(Sender: TObject; var NewSize: Integer; var Accept: Boolean) of object;

  TShape = class(TDrawnControl)
  private
    FPen: TPen;
    FBrush: TBrush;
    FShape: TShapeType;
    procedure StyleChanged(Sender: TObject);
    procedure SetPen(Value: TPen);
    procedure SetBrush(Value: TBrush);
    procedure SetShape(Value: TShapeType);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Pen: TPen read FPen write SetPen;
    property Brush: TBrush read FBrush write SetBrush;
    property Shape: TShapeType read FShape write SetShape;
  end;

  { invisible, as the VCL's at run time; a drag of it sizes the control aligned before it on its side - the one it
    touches -, the others laid out again at once (rsUpdate's way, whatever ResizeStyle says) }
  TSplitter = class(TDrawnControl)
  private
    FControl: TControl;
    FDown, FSize: Integer;
    FMinSize: Integer;
    FResizeStyle: TResizeStyle;
    FBeveled, FAutoSnap: Boolean;
    FOnCanResize: TCanResizeEvent;
    FOnMoved: TNotifyEvent;
    function FindControl: TControl;
  protected
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    property MinSize: Integer read FMinSize write FMinSize;
    property ResizeStyle: TResizeStyle read FResizeStyle write FResizeStyle;
    property Beveled: Boolean read FBeveled write FBeveled;
    property AutoSnap: Boolean read FAutoSnap write FAutoSnap;
    property OnCanResize: TCanResizeEvent read FOnCanResize write FOnCanResize;
    property OnMoved: TNotifyEvent read FOnMoved write FOnMoved;
  end;

  TBevelCut = (bvNone, bvLowered, bvRaised, bvSpace);
  TBevelWidth = 1..MaxInt;
  TBorderWidth = 0..MaxInt;

  TPanel = class(TWinControl)
  private
    FTitle: JTextView;
    FBevelInner, FBevelOuter: TBevelCut;
    FBevelWidth: TBevelWidth;
    FBorderWidth: TBorderWidth;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
    { the VCL's: inside the border and the bevels }
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    property BevelInner: TBevelCut read FBevelInner write FBevelInner;
    property BevelOuter: TBevelCut read FBevelOuter write FBevelOuter;
    property BevelWidth: TBevelWidth read FBevelWidth write FBevelWidth;
    property BorderWidth: TBorderWidth read FBorderWidth write FBorderWidth;
  end;

  TBevel = class(TControl)
  private
    FShape: TBevelShape;
    FLine: JView;
    procedure SetShape(Value: TBevelShape);
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    property Shape: TBevelShape read FShape write SetShape;
  end;

  TTimer = class(TComponent, JRunnable)
  private
    FHandler: JHandler;
    FInterval: Cardinal;
    FEnabled: Boolean;
    FOnTimer: TNotifyEvent;
    procedure Schedule;
    procedure SetInterval(Value: Cardinal);
    procedure SetEnabled(Value: Boolean);
    procedure SetOnTimer(Value: TNotifyEvent);
  public
    constructor Create(AOwner: TComponent); override;
    procedure run;
    property Interval: Cardinal read FInterval write SetInterval;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property OnTimer: TNotifyEvent read FOnTimer write SetOnTimer;
  end;

  TImage = class(TControl)
  private
    FPicture: TPicture;
    FShown: JBitmap;                // the bitmap the view shows
    FStretch, FCenter, FProportional, FAutoSize, FTransparent: Boolean;
    procedure PictureChanged(Sender: TObject);
    procedure SetStretch(Value: Boolean);
    procedure SetCenter(Value: Boolean);
    procedure SetProportional(Value: Boolean);
    procedure SetAutoSize(Value: Boolean);
    function GetImageCanvas: TCanvas;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Picture: TPicture read FPicture;
    { the picture's bitmap's canvas - a bitmap of the image's size made when it has no picture }
    property Canvas: TCanvas read GetImageCanvas;
    property Stretch: Boolean read FStretch write SetStretch;
    property Center: Boolean read FCenter write SetCenter;
    property Proportional: Boolean read FProportional write SetProportional;
    property AutoSize: Boolean read FAutoSize write SetAutoSize;
    property Transparent: Boolean read FTransparent write FTransparent;
  end;

  TPaintBox = class(TControl)
  private
    FOnPaint: TNotifyEvent;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Canvas: TCanvas read GetCanvas;
    property OnPaint: TNotifyEvent read FOnPaint write FOnPaint;
  end;

  TRadioGroup = class(TGroupBox)
  private
    FItems: TStrings;
    FButtons: array of TRadioButton;
    FItemIndex: Integer;
    FColumns: Integer;
    procedure ItemsChanged(Sender: TObject);
    procedure ButtonClicked(Sender: TObject);
    procedure SetItemIndex(Value: Integer);
    procedure SetColumns(Value: Integer);
    procedure ArrangeButtons;
  protected
    procedure Refresh; override;
    function NeedsClicks: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Items: TStrings read FItems;
    property ItemIndex: Integer read FItemIndex write SetItemIndex;
    property Columns: Integer read FColumns write SetColumns;
  end;

  TLabelPosition = (lpAbove, lpBelow, lpLeft, lpRight);

  TLabeledEdit = class;

  { a labeled edit's label: placed again by its edit when its size changes }
  TBoundLabel = class(TLabel)
  public
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
  end;

  { as the VCL's: an edit with its label (EditLabel) beside it - above it by default, LabelSpacing pixels away -,
    on the edit's parent, shown and enabled with it }
  TLabeledEdit = class(TEdit)
  private
    FEditLabel: TBoundLabel;
    FLabelPosition: TLabelPosition;
    FLabelSpacing: Integer;
    FPlacing: Boolean;
    procedure SetLabelPosition(Value: TLabelPosition);
    procedure SetLabelSpacing(Value: Integer);
  protected
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    { the label at its place beside the edit }
    procedure PlaceLabel;
    property EditLabel: TBoundLabel read FEditLabel;
    property LabelPosition: TLabelPosition read FLabelPosition write SetLabelPosition;
    property LabelSpacing: Integer read FLabelSpacing write SetLabelSpacing;
  end;

  TColorBoxStyles = (cbStandardColors, cbExtendedColors, cbSystemColors, cbIncludeNone, cbIncludeDefault,
    cbCustomColor, cbPrettyNames);
  TColorBoxStyle = set of TColorBoxStyles;

  { as the VCL's: a combo box of colours - Graphics' in Delphi 7's order, the groups Style asks for, their names
    (clRed) or pretty names (Red) -, each with its swatch: in the field at the left of the name, in the list as the
    item's icon (Android 10 and later). Selected is the colour chosen }
  TColorBox = class(TComboBox)
  private
    FStyle: TColorBoxStyle;
    FColors: array of TColor;
    FSelected: TColor;
    FDefaultColorColor, FNoneColorColor: TColor;
    FAdding: TColor;
    procedure AddName(const S: string);
    procedure Populate;
    procedure SetStyle(Value: TColorBoxStyle);
    procedure SetSelected(Value: TColor);
    function GetColor(Index: Integer): TColor;
    function GetColorName(Index: Integer): string;
    { a swatch of colour C, Size form pixels square, its frame the outline's }
    function Swatch(C: TColor; Size: Integer): JGradientDrawable;
    { the colour a swatch shows: clDefault's and clNone's stand-ins }
    function Shown(C: TColor): TColor;
  protected
    procedure ShowItems; override;
    procedure Chosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    property Style: TColorBoxStyle read FStyle write SetStyle;
    property Selected: TColor read FSelected write SetSelected;
    property Colors[Index: Integer]: TColor read GetColor;
    property ColorNames[Index: Integer]: string read GetColorName;
    property DefaultColorColor: TColor read FDefaultColorColor write FDefaultColorColor;
    property NoneColorColor: TColor read FNoneColorColor write FNoneColorColor;
  end;

implementation

uses
  Menus, Dialogs;

constructor TTimer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHandler := JHandler.Create;
  FInterval := 1000;
  FEnabled := True;
end;

{ the next tick, Interval from now; none while it is off or nothing listens }
procedure TTimer.Schedule;
begin
  FHandler.removeCallbacks(Self);
  if FEnabled and (FInterval > 0) and Assigned(FOnTimer) then FHandler.postDelayed(Self, FInterval);
end;

procedure TTimer.run;
begin
  Schedule;
  if Assigned(FOnTimer) then FOnTimer(Self);
end;

procedure TTimer.SetInterval(Value: Cardinal);
begin
  FInterval := Value;
  Schedule;
end;

procedure TTimer.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
  Schedule;
end;

procedure TTimer.SetOnTimer(Value: TNotifyEvent);
begin
  FOnTimer := Value;
  Schedule;
end;

constructor TImage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 105;
  Height := 105;
  FPicture := TPicture.Create;
  FPicture.OnChange := PictureChanged;
end;

function TImage.CreateView(Ctx: JContext): JView;
begin
  Result := JImageView.Create(Ctx);
end;

{ Delphi's placing of the picture: stretched (keeping its proportions or not), centred, or at the top left in the form's
  scale }
procedure TImage.UpdateView;
var
  B: JBitmap;
  M: JMatrix;
  Mode: string;
begin
  inherited UpdateView;
  if View = nil then Exit;
  B := nil;
  if FPicture.Graphic is TBitmap then B := TBitmap(FPicture.Graphic).Handle;
  if B <> FShown then
  begin
    FShown := B;
    JImageView(View).setImageBitmap(B);
  end;
  if B = nil then Exit;
  if FStretch or FProportional then
  begin
    if not FProportional then Mode := 'FIT_XY'
    else if FCenter then Mode := 'FIT_CENTER'
    else Mode := 'FIT_START';
    JImageView(View).setScaleType(JScaleType.valueOf(Mode));
  end
  else
  begin
    { the bitmap itself in the form's scale - what its canvas draws shows at once -, at the top left or centred }
    M := JMatrix.Create;
    M.setScale(Scale, Scale);
    if FCenter then M.postTranslate((Px(Width) - Px(FPicture.Width)) / 2, (Px(Height) - Px(FPicture.Height)) / 2);
    JImageView(View).setScaleType(JScaleType.valueOf('MATRIX'));
    JImageView(View).setImageMatrix(M);
  end;
  View.invalidate;
end;

procedure TImage.PictureChanged(Sender: TObject);
begin
  if FAutoSize and (FPicture.Graphic <> nil) and not FPicture.Graphic.Empty and
    ((Width <> FPicture.Width) or (Height <> FPicture.Height)) then
    SetBounds(Left, Top, FPicture.Width, FPicture.Height);
  UpdateView;
end;

function TImage.GetImageCanvas: TCanvas;
begin
  if (FPicture.Graphic = nil) or FPicture.Graphic.Empty then
  begin
    FPicture.Bitmap.Width := Width;
    FPicture.Bitmap.Height := Height;
  end;
  Result := FPicture.Bitmap.Canvas;
end;

constructor TPaintBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 105;
  Height := 105;
end;

function TPaintBox.CreateView(Ctx: JContext): JView;
begin
  Result := PaintView(Ctx);
end;

procedure TPaintBox.Paint;
begin
  if Assigned(FOnPaint) then FOnPaint(Self);
end;

procedure TImage.SetStretch(Value: Boolean);
begin
  FStretch := Value;
  UpdateView;
end;

procedure TImage.SetCenter(Value: Boolean);
begin
  FCenter := Value;
  UpdateView;
end;

procedure TImage.SetProportional(Value: Boolean);
begin
  FProportional := Value;
  UpdateView;
end;

procedure TImage.SetAutoSize(Value: Boolean);
begin
  FAutoSize := Value;
  PictureChanged(Self);
end;

constructor TRadioGroup.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TStringList.Create;
  FItems.OnChange := ItemsChanged;
  FItemIndex := -1;
  FColumns := 1;
end;

{ a radio button per item, those over the items' count gone }
procedure TRadioGroup.ItemsChanged(Sender: TObject);
var
  I, Old: Integer;
begin
  Old := Length(FButtons);
  for I := FItems.Count to Old - 1 do FButtons[I].Parent := nil;
  SetLength(FButtons, FItems.Count);
  for I := Old to FItems.Count - 1 do
  begin
    FButtons[I] := TRadioButton.Create(Self);
    FButtons[I].OnClick := ButtonClicked;
    FButtons[I].Parent := Self;
  end;
  for I := 0 to FItems.Count - 1 do FButtons[I].Caption := FItems[I];
  { a form's ItemIndex comes before its Items }
  ArrangeButtons;
  SetItemIndex(FItemIndex);
end;

{ the buttons in Columns columns, the rows sharing the height under the caption, each button centred in its row - as
  tall as its text, with the device's look as its widget needs }
procedure TRadioGroup.ArrangeButtons;
var
  I, Rows, Top0, RowH, ColW, H: Integer;
begin
  if Length(FButtons) = 0 then Exit;
  Rows := (Length(FButtons) + FColumns - 1) div FColumns;
  Top0 := -Font.Height + 4;
  RowH := (Height - Top0 - 4) div Rows;
  ColW := (Width - 10) div FColumns;
  for I := 0 to High(FButtons) do
  begin
    H := -Font.Height + 4;
    if DeviceLook and (FButtons[I].DeviceHeight > H) then H := FButtons[I].DeviceHeight;
    FButtons[I].SetBounds(8 + (I div Rows) * ColW, Top0 + (I mod Rows) * RowH + (RowH - H) div 2, ColW - 4, H);
  end;
end;

procedure TRadioGroup.Refresh;
begin
  inherited Refresh;
  ArrangeButtons;
end;

{ OnClick when an item is chosen, not on a tap of the frame }
function TRadioGroup.NeedsClicks: Boolean;
begin
  Result := False;
end;

procedure TRadioGroup.ButtonClicked(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to High(FButtons) do
    if FButtons[I] = Sender then FItemIndex := I;
  Click;
end;

procedure TRadioGroup.SetItemIndex(Value: Integer);
var
  I: Integer;
begin
  FItemIndex := Value;
  for I := 0 to High(FButtons) do FButtons[I].Checked := I = Value;
end;

procedure TRadioGroup.SetColumns(Value: Integer);
begin
  if Value < 1 then Value := 1;
  FColumns := Value;
  ArrangeButtons;
end;

{ ---- TShape ---- }

constructor TShape.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 65;
  Height := 65;
  FPen := TPen.Create;
  FPen.OnChange := StyleChanged;
  FBrush := TBrush.Create;
  FBrush.OnChange := StyleChanged;
end;

procedure TShape.StyleChanged(Sender: TObject);
begin
  Changed;
end;

procedure TShape.SetPen(Value: TPen);
begin
  FPen.Assign(Value);
  Changed;
end;

procedure TShape.SetBrush(Value: TBrush);
begin
  FBrush.Assign(Value);
  Changed;
end;

procedure TShape.SetShape(Value: TShapeType);
begin
  FShape := Value;
  Changed;
end;

{ the VCL's: the outline inside the bounds by half the pen, a square or circle in the middle of the shorter side, a
  rounded rectangle's corners a quarter of it }
procedure TShape.Paint;
var
  X, Y, W, H, S: Integer;
begin
  Canvas.Pen := FPen;
  Canvas.Brush := FBrush;
  X := FPen.Width div 2;
  Y := X;
  W := Width - FPen.Width + 1;
  H := Height - FPen.Width + 1;
  if FPen.Width = 0 then
  begin
    Dec(W);
    Dec(H);
  end;
  if W < H then S := W else S := H;
  if FShape in [stSquare, stRoundSquare, stCircle] then
  begin
    Inc(X, (W - S) div 2);
    Inc(Y, (H - S) div 2);
    W := S;
    H := S;
  end;
  case FShape of
    stRectangle, stSquare: Canvas.Rectangle(X, Y, X + W, Y + H);
    stRoundRect, stRoundSquare: Canvas.RoundRect(X, Y, X + W, Y + H, S div 4, S div 4);
  else
    Canvas.Ellipse(X, Y, X + W, Y + H);
  end;
end;

{ ---- TSplitter ---- }

constructor TSplitter.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Align := alLeft;
  Width := 3;
  FMinSize := 30;
  FResizeStyle := rsPattern;
  FAutoSnap := True;
end;

{ the VCL's: the visible control of its alignment whose edge it touches }
function TSplitter.FindControl: TControl;
var
  I: Integer;
  C: TControl;
begin
  Result := nil;
  if Parent = nil then Exit;
  for I := 0 to Parent.ControlCount - 1 do
  begin
    C := Parent.Controls[I];
    if (C = Self) or not C.Visible or (C.Align <> Align) then Continue;
    case Align of
      alLeft: if C.Left + C.Width = Left then Result := C;
      alRight: if C.Left = Left + Width then Result := C;
      alTop: if C.Top + C.Height = Top then Result := C;
      alBottom: if C.Top = Top + Height then Result := C;
    end;
    if Result <> nil then Exit;
  end;
end;

function TSplitter.WantsTouches: Boolean;
begin
  Result := True;
end;

procedure TSplitter.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FControl := FindControl;
  if Align in [alLeft, alRight] then FDown := X else FDown := Y;
  if FControl = nil then Exit;
  if Align in [alLeft, alRight] then FSize := FControl.Width else FSize := FControl.Height;
end;

{ the control's new size by the finger's move from where it went down - the splitter moves with it, so the place under
  the finger stays its own -, at least MinSize and leaving MinSize of the parent }
procedure TSplitter.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Delta, NewSize, Most: Integer;
  Accept: Boolean;
begin
  inherited MouseMove(Shift, X, Y);
  if FControl = nil then Exit;
  if Align in [alLeft, alRight] then Delta := X - FDown else Delta := Y - FDown;
  if Align in [alRight, alBottom] then Delta := -Delta;
  NewSize := FSize + Delta;
  case Align of
    alLeft: Most := Parent.ClientW - FControl.Left - Width - FMinSize;
    alRight: Most := FControl.Left + FControl.Width - Width - FMinSize;
    alTop: Most := Parent.ClientH - FControl.Top - Height - FMinSize;
  else
    Most := FControl.Top + FControl.Height - Height - FMinSize;
  end;
  if NewSize > Most then NewSize := Most;
  if NewSize < FMinSize then NewSize := FMinSize;
  if NewSize = FSize then Exit;
  Accept := True;
  if Assigned(FOnCanResize) then FOnCanResize(Self, NewSize, Accept);
  if not Accept then Exit;
  FSize := NewSize;
  if Align in [alLeft, alRight] then FControl.Width := NewSize else FControl.Height := NewSize;
  Parent.Realign;
end;

procedure TSplitter.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (FControl <> nil) and Assigned(FOnMoved) then FOnMoved(Self);
  FControl := nil;
end;

constructor TPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 185;
  Height := 41;
  FBevelOuter := bvRaised;
  FBevelWidth := 1;
end;

procedure TPanel.AdjustClientRect(var Rect: TRect);
var
  N: Integer;
begin
  N := FBorderWidth;
  if FBevelOuter <> bvNone then Inc(N, FBevelWidth);
  if FBevelInner <> bvNone then Inc(N, FBevelWidth);
  Rect := Types.Rect(Rect.Left + N, Rect.Top + N, Rect.Right - N, Rect.Bottom - N);
end;

function TPanel.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  FTitle := JTextView.Create(Ctx);
  F.addView(FTitle);
  Result := F;
end;

{ its colour in an outlined frame, its caption in its middle under the controls it holds }
procedure TPanel.UpdateView;
begin
  inherited UpdateView;
  if FTitle = nil then Exit;
  View.setBackground(RoundBox(Self, ColorToArgb(Color), ThemeColor(trOutlineVariant), 1, FieldRadius));
  FTitle.setText(StripHotkey(Caption));
  ApplyFont(FTitle);
  FTitle.setIncludeFontPadding(False);
  FTitle.setGravity(GRAVITY_CENTER);
  FTitle.setLayoutParams(LayoutAt(0, 0, -1, -1));
end;

function TBevel.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  FLine := JView.Create(Ctx);
  F.addView(FLine);
  Result := F;
end;

procedure TBevel.SetShape(Value: TBevelShape);
begin
  FShape := Value;
  UpdateView;
end;

{ a box or frame its outline, a line one pixel of the form along its edge, a spacer nothing }
procedure TBevel.UpdateView;
var
  W, H, L: Integer;
begin
  inherited UpdateView;
  if FLine = nil then Exit;
  W := Px(Width);
  H := Px(Height);
  L := Px(1);
  if L < 1 then L := 1;
  View.setBackground(nil);
  FLine.setBackgroundColor(ThemeColor(trOutlineVariant));
  FLine.setVisibility(VIEW_VISIBLE);
  case FShape of
    bsBox, bsFrame:
      begin
        View.setBackground(RoundBox(Self, 0, ThemeColor(trOutlineVariant), 1, 0));
        FLine.setVisibility(VIEW_GONE);
      end;
    bsTopLine: FLine.setLayoutParams(LayoutAt(0, 0, W, L));
    bsBottomLine: FLine.setLayoutParams(LayoutAt(0, H - L, W, L));
    bsLeftLine: FLine.setLayoutParams(LayoutAt(0, 0, L, H));
    bsRightLine: FLine.setLayoutParams(LayoutAt(W - L, 0, L, H));
  else
    FLine.setVisibility(VIEW_GONE);
  end;
end;

{ ---- TLabeledEdit ---- }

procedure TBoundLabel.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  if Owner is TLabeledEdit then TLabeledEdit(Owner).PlaceLabel;
end;

constructor TLabeledEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLabelSpacing := 3;
  FEditLabel := TBoundLabel.Create(Self);
  FEditLabel.Name := 'SubLabel';
  FEditLabel.FocusControl := Self;
end;

{ as the VCL's SetLabelPosition: above or below at the edit's left, beside it in the middle of its height }
procedure TLabeledEdit.PlaceLabel;
var
  X, Y: Integer;
begin
  if (FEditLabel = nil) or FPlacing then Exit;
  case FLabelPosition of
    lpAbove:
      begin
        X := Left;
        Y := Top - FEditLabel.Height - FLabelSpacing;
      end;
    lpBelow:
      begin
        X := Left;
        Y := Top + Height + FLabelSpacing;
      end;
    lpLeft:
      begin
        X := Left - FEditLabel.Width - FLabelSpacing;
        Y := Top + (Height - FEditLabel.Height) div 2;
      end;
  else
    X := Left + Width + FLabelSpacing;
    Y := Top + (Height - FEditLabel.Height) div 2;
  end;
  FPlacing := True;
  try
    FEditLabel.SetBounds(X, Y, FEditLabel.Width, FEditLabel.Height);
  finally
    FPlacing := False;
  end;
end;

procedure TLabeledEdit.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  PlaceLabel;
end;

procedure TLabeledEdit.SetLabelPosition(Value: TLabelPosition);
begin
  FLabelPosition := Value;
  PlaceLabel;
end;

procedure TLabeledEdit.SetLabelSpacing(Value: Integer);
begin
  FLabelSpacing := Value;
  PlaceLabel;
end;

{ the label on the edit's parent, shown and enabled with it }
procedure TLabeledEdit.UpdateView;
begin
  inherited UpdateView;
  if FEditLabel = nil then Exit;
  if FEditLabel.Parent <> Parent then FEditLabel.Parent := Parent;
  FEditLabel.Visible := Visible;
  FEditLabel.Enabled := Enabled;
  PlaceLabel;
end;

{ ---- TColorBox ---- }

const
  StandardColorsCount = 16;
  ExtendedColorsCount = 4;
  { Delphi 7's pretty names where splitting the name at its capitals does not give them }
  PrettyNames: array[0..8] of record Value: TColor; Name: string; end = (
    (Value: clMedGray; Name: 'Medium Gray'), (Value: clAppWorkSpace; Name: 'Application Workspace'),
    (Value: clBtnFace; Name: 'Button Face'), (Value: clBtnHighlight; Name: 'Button Highlight'),
    (Value: clBtnShadow; Name: 'Button Shadow'), (Value: clBtnText; Name: 'Button Text'),
    (Value: clHighlight; Name: 'Highlight Background'), (Value: clInfoBk; Name: 'Info Background'),
    (Value: clMenu; Name: 'Menu Background'));

constructor TColorBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FStyle := [cbStandardColors, cbExtendedColors, cbSystemColors];
  FSelected := clBlack;
  FDefaultColorColor := clBlack;
  FNoneColorColor := clBlack;
  Width := 145;
  Height := 22;
  Populate;
end;

{ a colour's name as Style asks: Delphi 7's pretty name, or its capitals split ('clMoneyGreen': Money Green) }
procedure TColorBox.AddName(const S: string);
var
  C: TColor;
  I, From: Integer;
  Name: string;
begin
  C := StringToColor(S);
  Name := S;
  if cbPrettyNames in FStyle then
  begin
    Name := '';
    for I := 0 to High(PrettyNames) do
      if PrettyNames[I].Value = C then Name := PrettyNames[I].Name;
    if C = clInfoText then Name := 'Info Text';
    if C = clWindow then Name := 'Window Background';
    if C = clHighlightText then Name := 'Highlight Text';
    if C = clMenuText then Name := 'Menu Text';
    if C = cl3DDkShadow then Name := '3D Dark Shadow';
    if C = cl3DLight then Name := '3D Light';
    if Name = '' then
    begin
      if Copy(S, 1, 2) = 'cl' then From := 3 else From := 1;
      for I := From to Length(S) do
      begin
        if (S[I] in ['A'..'Z']) and (Name <> '') then Name := Name + ' ';
        Name := Name + S[I];
      end;
    end;
  end;
  Items.Add(Name);
  SetLength(FColors, Items.Count);
  FColors[Items.Count - 1] := C;
end;

{ as the VCL's PopulateList: Graphics' colours, those Style leaves out taken away, Custom... first }
procedure TColorBox.Populate;
var
  Names: TStringList;
  Kept: array of TColor;
  I, N, K: Integer;
  Keep: Boolean;
  C: TColor;
begin
  Items.BeginUpdate;
  try
    Items.Clear;
    SetLength(FColors, 0);
    GetColorValues(AddName);
    Names := TStringList.Create;
    try
      SetLength(Kept, Length(FColors));
      K := 0;
      for I := 0 to Items.Count - 1 do
      begin
        C := FColors[I];
        if I < StandardColorsCount then Keep := cbStandardColors in FStyle
        else if I < StandardColorsCount + ExtendedColorsCount then Keep := cbExtendedColors in FStyle
        else Keep := cbSystemColors in FStyle;
        if C = clNone then Keep := cbIncludeNone in FStyle;
        if C = clDefault then Keep := cbIncludeDefault in FStyle;
        if Keep then
        begin
          Names.Add(Items[I]);
          Kept[K] := C;
          Inc(K);
        end;
      end;
      Items.Clear;
      if cbCustomColor in FStyle then
      begin
        Items.Add('Custom...');
        N := 1;
      end
      else
        N := 0;
      SetLength(FColors, K + N);
      if N = 1 then FColors[0] := clBlack;
      for I := 0 to K - 1 do
      begin
        Items.Add(Names[I]);
        FColors[I + N] := Kept[I];
      end;
    finally
      Names.Free;
    end;
  finally
    Items.EndUpdate;
  end;
  SetSelected(FSelected);
end;

procedure TColorBox.SetStyle(Value: TColorBoxStyle);
begin
  FStyle := Value;
  Populate;
end;

{ the item of that colour chosen (Custom... when none has it and it is there) }
procedure TColorBox.SetSelected(Value: TColor);
var
  I, Found: Integer;
begin
  FSelected := Value;
  Found := -1;
  for I := 0 to Length(FColors) - 1 do
    if (FColors[I] = Value) and not ((I = 0) and (cbCustomColor in FStyle)) and (Found < 0) then Found := I;
  if (Found < 0) and (cbCustomColor in FStyle) and (Length(FColors) > 0) then
  begin
    FColors[0] := Value;
    Found := 0;
  end;
  ItemIndex := Found;
end;

function TColorBox.GetColor(Index: Integer): TColor;
begin
  Result := FColors[Index];
end;

function TColorBox.GetColorName(Index: Integer): string;
begin
  Result := Items[Index];
end;

function TColorBox.Shown(C: TColor): TColor;
begin
  if C = clDefault then Result := FDefaultColorColor
  else if C = clNone then Result := FNoneColorColor
  else Result := C;
end;

function TColorBox.Swatch(C: TColor; Size: Integer): JGradientDrawable;
begin
  Result := RoundBox(Self, ColorToArgb(Shown(C)), ThemeColor(trOutline), 1, 0);
  Result.setSize(Px(Size), Px(Size));
  Result.setBounds(0, 0, Px(Size), Px(Size));
end;

{ Custom... asks for its colour in the colour dialog first, as Delphi 7's PickCustomColor; Cancel keeps the colour
  chosen before }
procedure TColorBox.Chosen(Index: Integer);
var
  D: TColorDialog;
begin
  if (Index = 0) and (cbCustomColor in FStyle) then
  begin
    D := TColorDialog.Create(nil);
    try
      D.Color := FColors[0];
      if not D.Execute then
      begin
        SetSelected(FSelected);
        ShowItems;
        Exit;
      end;
      FColors[0] := D.Color;
    finally
      D.Free;
    end;
  end;
  if (Index >= 0) and (Index < Length(FColors)) then FSelected := FColors[Index];
  inherited Chosen(Index);
end;

{ the field: the chosen colour's swatch, as tall as the field less 6 px, before its name }
procedure TColorBox.ShowItems;
begin
  inherited ShowItems;
  if (View = nil) or (FField = nil) or (FField.Shown = nil) then Exit;
  if ItemIndex >= 0 then FField.Shown.setCompoundDrawables(Swatch(FColors[ItemIndex], Height - 6), nil, nil, nil)
  else FField.Shown.setCompoundDrawables(nil, nil, nil, nil);
  FField.Shown.setCompoundDrawablePadding(Px(4));
end;

{ the list: Android's popup menu, a swatch as each item's icon }
procedure TColorBox.Click;
var
  P: JPopupMenu;
  I: Integer;
begin
  if (View = nil) or (Items.Count = 0) then Exit;
  P := JPopupMenu.Create(AndroidActivity, View);
  for I := 0 to Items.Count - 1 do P.getMenu.add(0, I + 1, I, Items[I]).setIcon(Swatch(FColors[I], 16));
  { Android 10 and later: an older one shows the items without their swatches }
  if AndroidSdkLevel >= 29 then P.setForceShowIcon(True);
  P.setOnMenuItemClickListener(Self);
  P.show;
end;

end.