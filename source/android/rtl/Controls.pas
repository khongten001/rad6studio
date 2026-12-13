{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Controls;

{ D6 Studio's Controls for Android programs: TControl - an Android view placed at its form's coordinates, in its
  form's scale (the designed form scaled to the window's width: Forms) -, TWinControl - a view that holds others and lays them out by their Align
  and Anchors when its size changes. A control makes its view when it gets its parent; until then its properties are
  kept. With ParentFont a control takes its parent's font. }

interface

uses
  Types, Classes, Graphics, Menus, AndroidApi;

type
  TWinControl = class;
  TControl = class;

  TAlign = (alNone, alTop, alBottom, alLeft, alRight, alClient, alCustom);

  { the colour roles of Material 3 the controls' frames, fills and marks are drawn in (their texts are the form's font's) }
  TThemeRole = (trPrimary, trOnPrimary, trOutline, trOutlineVariant, trOnSurface, trOnSurfaceVariant,
    trSecondaryContainer, trOnSecondaryContainer);
  TAnchorKind = (akLeft, akTop, akRight, akBottom);
  TAnchors = set of TAnchorKind;

  { the views' clicks and long presses, to their controls }
  TClickHandler = class(TObject, JOnClickListener, JOnLongClickListener)
  public
    Control: TControl;
    procedure onClick(V: JView);
    function onLongClick(V: JView): Boolean;
  end;

  TControl = class(TComponent)
  private
    FParent: TWinControl;
    FLeft, FTop, FWidth, FHeight: Integer;
    FVisible, FEnabled: Boolean;
    FCaption: string;
    FColor: TColor;
    FFont: TFont;
    FAlign: TAlign;
    FAnchors: TAnchors;
    FAnchorRight, FAnchorBottom: Integer;   // the distances to the parent's right and bottom kept by the anchors
    FParentFont: Boolean;
    FOnClick: TNotifyEvent;
    FPopupMenu: TPopupMenu;
    FView: JView;
    FClicks: TClickHandler;
    procedure SetParent(Value: TWinControl);
    procedure SetLeft(Value: Integer);
    procedure SetTop(Value: Integer);
    procedure SetWidth(Value: Integer);
    procedure SetHeight(Value: Integer);
    procedure SetVisible(Value: Boolean);
    procedure SetEnabled(Value: Boolean);
    procedure SetColor(Value: TColor);
    procedure SetOnClick(Value: TNotifyEvent);
    procedure FontChanged(Sender: TObject);
    procedure SetParentFont(Value: Boolean);
    procedure SetAlign(Value: TAlign);
    procedure SetPopupMenu(Value: TPopupMenu);
    function Clicks: TClickHandler;
  protected
    procedure SetCaption(const Value: string); virtual;
    { the control's view, made for the Activity; the view's look set from the properties }
    function CreateView(Ctx: JContext): JView; virtual;
    procedure UpdateView; virtual;
    procedure UpdateBounds;
    { the view's width in screen pixels: the control's, scaled (WRAP_CONTENT: its content's) }
    function ViewWidth: Integer; virtual;
    function Px(Value: Integer): Integer;
    procedure SetView(V: JView);
    { the parent's font, the scale or the size changed: the view shown again }
    procedure Refresh; virtual;
    { the anchors' distances from the parent's size now }
    procedure KeepAnchors; virtual;
    { whether the view's clicks are listened to: with an OnClick (a list's choices come by other events) }
    function NeedsClicks: Boolean; virtual;
    procedure WatchClicks;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
    procedure Click; virtual;
    procedure Show;
    procedure Hide;
    { the form's scale: its pixels to the screen's }
    function Scale: Double; virtual;
    { V's text in the control's font: its size at the scale, its colour (a disabled control's at 38 % of it) }
    procedure ApplyFont(V: JTextView);
    { a line of the font's text in form pixels, as Windows gives it (13 for 8 points) }
    function LineHeight: Integer;
    { the control's top left corner on the screen, in the screen's pixels (0, 0 while it has no view) }
    function ClientOrigin: TPoint;
    property View: JView read FView;
    property Parent: TWinControl read FParent write SetParent;
    property Left: Integer read FLeft write SetLeft;
    property Top: Integer read FTop write SetTop;
    property Width: Integer read FWidth write SetWidth;
    property Height: Integer read FHeight write SetHeight;
    property Visible: Boolean read FVisible write SetVisible;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property Caption: string read FCaption write SetCaption;
    property Color: TColor read FColor write SetColor;
    property Font: TFont read FFont;
    property Align: TAlign read FAlign write SetAlign;
    property Anchors: TAnchors read FAnchors write FAnchors;
    property ParentFont: Boolean read FParentFont write SetParentFont;
    property PopupMenu: TPopupMenu read FPopupMenu write SetPopupMenu;
    property OnClick: TNotifyEvent read FOnClick write SetOnClick;
  end;

  TWinControl = class(TControl)
  private
    FControls: TList;              // its controls (nil: none yet)
    function GetControlCount: Integer;
    function GetControl(Index: Integer): TControl;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure Refresh; override;
    procedure KeepAnchors; override;
    { its client area's size: the controls laid out by Align and Anchors in it }
    function ClientW: Integer; virtual;
    function ClientH: Integer; virtual;
  public
    procedure InsertControl(AControl: TControl);
    procedure RemoveControl(AControl: TControl);
    { the controls placed again by their Align and Anchors in the client area, those inside them too }
    procedure Realign; virtual;
    property ControlCount: Integer read GetControlCount;
    property Controls[Index: Integer]: TControl read GetControl;
  end;

{ the layout of a view at X, Y in its parent, W x H (-1: as wide or tall as it) }
function LayoutAt(X, Y, W, H: Integer): JFrameLayoutParams;
{ Role's colour as Android's ARGB: the device's own palette (Android 12 and later, from its wallpaper), else Material 3's
  baseline }
function ThemeColor(Role: TThemeRole): Integer;
{ Argb at Percent of its opacity (Material 3's disabled controls: 38, their frames 12) }
function Faded(Argb, Percent: Integer): Integer;

implementation

const
  Opaque = -16777216;              // $FF000000: the alpha of an opaque colour
  { the roles' colours of Material 3's baseline, and of the device's palette (Android's system_ colours) }
  BaselineColors: array[TThemeRole] of Integer = ($6750A4, $FFFFFF, $79747E, $CAC4D0, $1D1B20, $49454F, $E8DEF8,
    $1D192B);
  SystemColors: array[TThemeRole] of string = ('system_accent1_600', 'system_accent1_0', 'system_neutral2_500',
    'system_neutral2_200', 'system_neutral1_900', 'system_neutral2_700', 'system_accent2_100', 'system_accent2_900');

var
  ThemeColors: array[TThemeRole] of Integer;
  ThemeRead: Boolean;

function ThemeColor(Role: TThemeRole): Integer;
var
  R: TThemeRole;
  Id: Integer;
begin
  if not ThemeRead then
  begin
    ThemeRead := True;
    for R := Low(TThemeRole) to High(TThemeRole) do
    begin
      Id := AndroidActivity.getResources.getIdentifier(SystemColors[R], 'color', 'android');
      if Id <> 0 then ThemeColors[R] := AndroidActivity.getColor(Id)
      else ThemeColors[R] := Opaque or BaselineColors[R];
    end;
  end;
  Result := ThemeColors[Role];
end;

function Faded(Argb, Percent: Integer): Integer;
begin
  Result := (Argb and $FFFFFF) or ((Percent * 255 div 100) shl 24);
end;

function LayoutAt(X, Y, W, H: Integer): JFrameLayoutParams;
begin
  Result := JFrameLayoutParams.Create(W, H);
  Result.leftMargin := X;
  Result.topMargin := Y;
end;

procedure TClickHandler.onClick(V: JView);
begin
  Control.Click;
end;

{ a long press shows the control's popup menu }
function TClickHandler.onLongClick(V: JView): Boolean;
begin
  Result := (Control.FPopupMenu <> nil) and Control.FPopupMenu.AutoPopup;
  if not Result then Exit;
  Control.FPopupMenu.PopupComponent := Control;
  Control.FPopupMenu.PopupAt(V);
end;

constructor TControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FVisible := True;
  FEnabled := True;
  FColor := clBtnFace;
  FFont := TFont.Create;
  FFont.OnChange := FontChanged;
  FWidth := 75;
  FHeight := 25;
  FAnchors := [akLeft, akTop];
  FParentFont := True;
end;

function TControl.Scale: Double;
begin
  if FParent <> nil then Result := FParent.Scale else Result := 1;
end;

procedure TControl.ApplyFont(V: JTextView);
begin
  V.setTextSize(COMPLEX_UNIT_PX, FFont.Size * 96 / 72 * Scale);
  if FEnabled then V.setTextColor(ColorToArgb(FFont.Color)) else V.setTextColor(Faded(ColorToArgb(FFont.Color), 38));
end;

function TControl.LineHeight: Integer;
begin
  Result := Round(FFont.Size * 96 / 72 * 1.25);
end;

function TControl.ClientOrigin: TPoint;
var
  Loc: TIntegerDynArray;
begin
  Result := Point(0, 0);
  if FView = nil then Exit;
  SetLength(Loc, 2);
  FView.getLocationOnScreen(Loc);
  Result := Point(Loc[0], Loc[1]);
end;

function TControl.Px(Value: Integer): Integer;
begin
  Result := Round(Value * Scale);
end;

function TControl.CreateView(Ctx: JContext): JView;
begin
  Result := JView.Create(Ctx);
end;

procedure TControl.UpdateView;
begin
  if FView = nil then Exit;
  if FVisible then FView.setVisibility(VIEW_VISIBLE) else FView.setVisibility(VIEW_GONE);
  FView.setEnabled(FEnabled);
end;

procedure TControl.SetView(V: JView);
begin
  FView := V;
end;

procedure TControl.UpdateBounds;
begin
  if (FView = nil) or (FParent = nil) then Exit;
  FView.setLayoutParams(LayoutAt(Px(FLeft), Px(FTop), ViewWidth, Px(FHeight)));
end;

function TControl.ViewWidth: Integer;
begin
  Result := Px(FWidth);
end;

procedure TControl.SetParent(Value: TWinControl);
begin
  if FParent = Value then Exit;
  if FParent <> nil then FParent.RemoveControl(Self);
  FParent := Value;
  if Value = nil then Exit;
  if FView = nil then
  begin
    FView := CreateView(AndroidActivity);
    if NeedsClicks then WatchClicks;
    if FPopupMenu <> nil then FView.setOnLongClickListener(Clicks);
  end;
  Value.InsertControl(Self);
  if FParentFont then FFont.Assign(Value.Font);
  UpdateView;
  UpdateBounds;
end;

procedure TControl.SetParentFont(Value: Boolean);
begin
  FParentFont := Value;
  if Value and (FParent <> nil) then FFont.Assign(FParent.Font);
end;

procedure TControl.SetAlign(Value: TAlign);
begin
  FAlign := Value;
  if FParent <> nil then FParent.Realign;
end;

procedure TControl.Refresh;
begin
  if FParentFont and (FParent <> nil) then FFont.Assign(FParent.Font);
  UpdateView;
  UpdateBounds;
end;

procedure TControl.KeepAnchors;
begin
  if FParent = nil then Exit;
  FAnchorRight := FParent.ClientW - FLeft - FWidth;
  FAnchorBottom := FParent.ClientH - FTop - FHeight;
end;

procedure TControl.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  FLeft := ALeft;
  FTop := ATop;
  FWidth := AWidth;
  FHeight := AHeight;
  UpdateBounds;
end;

procedure TControl.SetLeft(Value: Integer);
begin
  SetBounds(Value, FTop, FWidth, FHeight);
end;

procedure TControl.SetTop(Value: Integer);
begin
  SetBounds(FLeft, Value, FWidth, FHeight);
end;

procedure TControl.SetWidth(Value: Integer);
begin
  SetBounds(FLeft, FTop, Value, FHeight);
end;

procedure TControl.SetHeight(Value: Integer);
begin
  SetBounds(FLeft, FTop, FWidth, Value);
end;

procedure TControl.SetVisible(Value: Boolean);
begin
  FVisible := Value;
  UpdateView;
end;

procedure TControl.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
  UpdateView;
end;

procedure TControl.SetCaption(const Value: string);
begin
  FCaption := Value;
  UpdateView;
end;

procedure TControl.SetColor(Value: TColor);
begin
  FColor := Value;
  UpdateView;
end;

procedure TControl.FontChanged(Sender: TObject);
begin
  { a font set here is the control's own; its children with ParentFont follow }
  FParentFont := False;
  Refresh;
end;

function TControl.NeedsClicks: Boolean;
begin
  Result := Assigned(FOnClick);
end;

function TControl.Clicks: TClickHandler;
begin
  if FClicks = nil then
  begin
    FClicks := TClickHandler.Create;
    FClicks.Control := Self;
  end;
  Result := FClicks;
end;

procedure TControl.WatchClicks;
begin
  if FView <> nil then FView.setOnClickListener(Clicks);
end;

procedure TControl.SetPopupMenu(Value: TPopupMenu);
begin
  FPopupMenu := Value;
  if (FView <> nil) and (Value <> nil) then FView.setOnLongClickListener(Clicks);
end;

procedure TControl.SetOnClick(Value: TNotifyEvent);
begin
  FOnClick := Value;
  if NeedsClicks then WatchClicks;
end;

procedure TControl.Click;
begin
  if Assigned(FOnClick) then FOnClick(Self);
end;

procedure TControl.Show;
begin
  Visible := True;
end;

procedure TControl.Hide;
begin
  Visible := False;
end;

function TWinControl.CreateView(Ctx: JContext): JView;
begin
  Result := JFrameLayout.Create(Ctx);
end;

function TWinControl.GetControl(Index: Integer): TControl;
begin
  Result := TControl(FControls[Index]);
end;

function TWinControl.GetControlCount: Integer;
begin
  if FControls = nil then Result := 0 else Result := FControls.Count;
end;

function TWinControl.ClientW: Integer;
begin
  Result := Width;
end;

function TWinControl.ClientH: Integer;
begin
  Result := Height;
end;

procedure TWinControl.Refresh;
var
  I: Integer;
begin
  inherited Refresh;
  for I := 0 to ControlCount - 1 do Controls[I].Refresh;
end;

procedure TWinControl.KeepAnchors;
var
  I: Integer;
begin
  inherited KeepAnchors;
  for I := 0 to ControlCount - 1 do Controls[I].KeepAnchors;
end;

procedure TWinControl.Realign;
var
  L, T, R, B, I: Integer;
  A: TAlign;
  C: TControl;
begin
  L := 0;
  T := 0;
  R := ClientW;
  B := ClientH;
  { Delphi's order: the top, the bottom, the left, the right, then what is left for alClient }
  for A := alTop to alClient do
    for I := 0 to ControlCount - 1 do
    begin
      C := Controls[I];
      if C.FAlign <> A then Continue;
      case A of
        alTop:
          begin
            C.FLeft := L;
            C.FTop := T;
            C.FWidth := R - L;
            T := T + C.FHeight;
          end;
        alBottom:
          begin
            C.FLeft := L;
            C.FTop := B - C.FHeight;
            C.FWidth := R - L;
            B := C.FTop;
          end;
        alLeft:
          begin
            C.FLeft := L;
            C.FTop := T;
            C.FHeight := B - T;
            L := L + C.FWidth;
          end;
        alRight:
          begin
            C.FLeft := R - C.FWidth;
            C.FTop := T;
            C.FHeight := B - T;
            R := C.FLeft;
          end;
        alClient:
          begin
            C.FLeft := L;
            C.FTop := T;
            C.FWidth := R - L;
            C.FHeight := B - T;
          end;
      end;
    end;
  { the others by their anchors: a right or bottom anchor keeps its distance, both sides stretch the control }
  for I := 0 to ControlCount - 1 do
  begin
    C := Controls[I];
    if C.FAlign <> alNone then Continue;
    if akRight in C.FAnchors then
      if akLeft in C.FAnchors then C.FWidth := ClientW - C.FLeft - C.FAnchorRight
      else C.FLeft := ClientW - C.FWidth - C.FAnchorRight;
    if akBottom in C.FAnchors then
      if akTop in C.FAnchors then C.FHeight := ClientH - C.FTop - C.FAnchorBottom
      else C.FTop := ClientH - C.FHeight - C.FAnchorBottom;
  end;
  for I := 0 to ControlCount - 1 do
  begin
    Controls[I].UpdateBounds;
    if Controls[I] is TWinControl then TWinControl(Controls[I]).Realign;
  end;
end;

procedure TWinControl.InsertControl(AControl: TControl);
begin
  if FControls = nil then FControls := TList.Create;
  FControls.Add(AControl);
  if (FView <> nil) and (AControl.View <> nil) then JViewGroup(FView).addView(AControl.View);
end;

procedure TWinControl.RemoveControl(AControl: TControl);
begin
  if (FControls = nil) or (FControls.Remove(AControl) < 0) then Exit;
  if (FView <> nil) and (AControl.View <> nil) then JViewGroup(FView).removeView(AControl.View);
end;

end.
