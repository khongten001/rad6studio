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
  milliseconds on the program's thread), TImage (an ImageView of its TPicture: a form's picture is an asset of the APK)
  and TRadioGroup (a group box of radio buttons, one per item, in its columns). }

interface

uses
  Classes, Graphics, Controls, StdCtrls, AndroidApi;

type
  TBevelShape = (bsBox, bsFrame, bsTopLine, bsBottomLine, bsLeftLine, bsRightLine, bsSpacer);

  TPanel = class(TWinControl)
  private
    FTitle: JTextView;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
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
    FStretch, FCenter, FProportional, FAutoSize, FTransparent: Boolean;
    procedure PictureChanged(Sender: TObject);
    procedure SetStretch(Value: Boolean);
    procedure SetCenter(Value: Boolean);
    procedure SetProportional(Value: Boolean);
    procedure SetAutoSize(Value: Boolean);
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Picture: TPicture read FPicture;
    property Stretch: Boolean read FStretch write SetStretch;
    property Center: Boolean read FCenter write SetCenter;
    property Proportional: Boolean read FProportional write SetProportional;
    property AutoSize: Boolean read FAutoSize write SetAutoSize;
    property Transparent: Boolean read FTransparent write FTransparent;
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

implementation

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
  Mode: string;
begin
  inherited UpdateView;
  if View = nil then Exit;
  B := FPicture.Bitmap;
  if B = nil then
  begin
    JImageView(View).setImageBitmap(nil);
    Exit;
  end;
  if FStretch or FProportional then
  begin
    if not FProportional then Mode := 'FIT_XY'
    else if FCenter then Mode := 'FIT_CENTER'
    else Mode := 'FIT_START';
  end
  else
  begin
    B := JBitmap.createScaledBitmap(B, Px(FPicture.Width), Px(FPicture.Height), True);
    if FCenter then Mode := 'CENTER' else Mode := 'MATRIX';
  end;
  JImageView(View).setScaleType(JScaleType.valueOf(Mode));
  JImageView(View).setImageBitmap(B);
end;

procedure TImage.PictureChanged(Sender: TObject);
begin
  if FAutoSize and (FPicture.Bitmap <> nil) then SetBounds(Left, Top, FPicture.Width, FPicture.Height);
  UpdateView;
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

{ the buttons in Columns columns, the rows sharing the height under the caption }
procedure TRadioGroup.ArrangeButtons;
var
  I, Rows, Top0, RowH, ColW: Integer;
begin
  if Length(FButtons) = 0 then Exit;
  Rows := (Length(FButtons) + FColumns - 1) div FColumns;
  Top0 := -Font.Height + 4;
  RowH := (Height - Top0 - 4) div Rows;
  ColW := (Width - 10) div FColumns;
  for I := 0 to High(FButtons) do
    FButtons[I].SetBounds(8 + (I div Rows) * ColW, Top0 + (I mod Rows) * RowH + (RowH + Font.Height - 4) div 2,
      ColW - 4, -Font.Height + 4);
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
  FTitle.setText(Caption);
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

end.
