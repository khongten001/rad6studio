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
  kept. With ParentFont a control takes its parent's font. A control that paints (TPaintBox, a form) draws on its Canvas
  in its Paint, which a TPaintView's onDraw calls; Invalidate asks for it again. A touch is the left button's
  OnMouseDown, OnMouseMove and OnMouseUp in the control's pixels, the view's own taps kept; a key of the device's keyboard
  is OnKeyDown, OnKeyPress and OnKeyUp of the focused control - the form's first with KeyPreview, the form's own when no
  control has the focus -, Windows' virtual keys; an edit's typed characters, from either keyboard, its OnKeyPress. }

interface

uses
  Types, SysUtils, Classes, Graphics, Menus, ImgList, ActnList, AndroidApi, MaterialRoles;

type
  TWinControl = class;
  TControl = class;

  { a modal form's or dialog's answer: ShowModal's, MessageDlg's (Forms, Dialogs) }
  TModalResult = Integer;
  EInvalidOperation = class(Exception);

  TAlign = (alNone, alTop, alBottom, alLeft, alRight, alClient, alCustom);

const
  mrNone = 0;
  mrOk = 1;
  mrCancel = 2;
  mrAbort = 3;
  mrRetry = 4;
  mrIgnore = 5;
  mrYes = 6;
  mrNo = 7;
  mrAll = 8;
  mrNoToAll = 9;
  mrYesToAll = 10;

type

  TAnchorKind = (akLeft, akTop, akRight, akBottom);
  TAnchors = set of TAnchorKind;
  TMouseButton = (mbLeft, mbRight, mbMiddle);
  TMouseEvent = procedure(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer) of object;
  TMouseMoveEvent = procedure(Sender: TObject; Shift: TShiftState; X, Y: Integer) of object;
  TKeyEvent = procedure(Sender: TObject; var Key: Word; Shift: TShiftState) of object;
  TKeyPressEvent = procedure(Sender: TObject; var Key: Char) of object;

  { the views' clicks, long presses and touches, to their controls: a touch's mouse event runs once Android's dispatch
    of it is over (TTouchRunner), so that it may wait for a message box }
  TClickHandler = class(TObject, JOnClickListener, JOnLongClickListener, JOnTouchListener)
  public
    Control: TControl;
    procedure onClick(V: JView);
    function onLongClick(V: JView): Boolean;
    function onTouch(V: JView; E: JMotionEvent): Boolean;
  end;

  { the view of a control that paints: Android's onDraw is the control's Paint on its canvas, in the form's pixels }
  TPaintView = class(JFrameLayout)
  public
    Control: TControl;
    procedure onDraw(Canvas: JCanvas); override;
  end;

  TControlActionLink = class;

  TControl = class(TComponent)
  private
    FParent: TWinControl;
    FActionLink: TControlActionLink;
    FHint: string;
    FShowHint, FParentShowHint: Boolean;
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
    FOnMouseDown, FOnMouseUp: TMouseEvent;
    FOnMouseMove: TMouseMoveEvent;
    FOnKeyDown, FOnKeyUp: TKeyEvent;
    FOnKeyPress: TKeyPressEvent;
    FPopupMenu: TPopupMenu;
    FView: JView;
    FClicks: TClickHandler;
    FCanvas: TCanvas;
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
    procedure SetOnMouseDown(Value: TMouseEvent);
    procedure SetOnMouseMove(Value: TMouseMoveEvent);
    procedure SetOnMouseUp(Value: TMouseEvent);
    function Clicks: TClickHandler;
    { the form whose KeyPreview gives it the control's keys first (nil: none) }
    function Previewer: TControl;
    { Key down or up to the previewing form, then, unless it took it (0), to the control }
    procedure DoKey(var Key: Word; Shift: TShiftState; Up: Boolean);
    function GetAction: TBasicAction;
    procedure SetAction(Value: TBasicAction);
    procedure DoActionChange(Sender: TObject);
    procedure SetHint(const Value: string);
    procedure SetShowHint(Value: Boolean);
    function HintShown: Boolean;
  protected
    { as Delphi 7's: what the control takes of its action - caption, enabled, hint, visible -; CheckDefaults: only where
      its own is the default (a form's text read) }
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); virtual;
    function GetActionLinkClass: TActionLinkClass; virtual;
    procedure SetCaption(const Value: string); virtual;
    { the control's view, made for the Activity; the view's look set from the properties }
    function CreateView(Ctx: JContext): JView; virtual;
    procedure UpdateView; virtual;
    procedure UpdateBounds;
    { the view's width in screen pixels: the control's, scaled (WRAP_CONTENT: its content's) }
    function ViewWidth: Integer; virtual;
    function Px(Value: Integer): Integer;
    { with the device's look (DeviceLook): the height in form pixels the device's widget needs - its minimum, padding and
      text -, 0 for a control that keeps its designed height (Forms' FitDeviceControls grows it to this) }
    function DeviceHeight: Integer; virtual;
    { the view's height in form pixels as Android lays it out at the control's width, its height free }
    function NaturalHeight: Integer;
    { device pixels in form pixels, up to a whole one: a view never smaller than Android measures it }
    function FormPixels(DevicePixels: Integer): Integer;
    procedure SetView(V: JView);
    { the parent's font, the scale or the size changed: the view shown again }
    procedure Refresh; virtual;
    { the anchors' distances from the parent's size now }
    procedure KeepAnchors; virtual;
    { whether the view's clicks are listened to: with an OnClick (a list's choices come by other events) }
    function NeedsClicks: Boolean; virtual;
    procedure WatchClicks;
    { a view whose drawing is the control's Paint (TPaintView) }
    function PaintView(Ctx: JContext): JView;
    { what the control draws on its canvas, which has its font and colour (TPaintBox: its OnPaint) }
    procedure Paint; virtual;
    function GetCanvas: TCanvas;
    { whether the control takes the touches itself, with no mouse event of the program's (a track bar's thumb, a page
      control's tabs): its MouseDown ... get them }
    function WantsTouches: Boolean; virtual;
    { the view's touches listened to when the control has a mouse event or WantsTouches - again after what it depends on changed }
    procedure WatchTouches;
    { the touches as the left button's: OnMouseDown, OnMouseMove, OnMouseUp }
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); virtual;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); virtual;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); virtual;
    procedure KeyDown(var Key: Word; Shift: TShiftState); virtual;
    procedure KeyUp(var Key: Word; Shift: TShiftState); virtual;
    procedure KeyPress(var Key: Char); virtual;
    { a character to the previewing form, then, unless it took it (#0), to the control }
    procedure DoKeyPress(var Key: Char);
    { whether the view takes typed text (an edit), and a key's work on it after the key's events: Ch typed over the
      selection, Backspace (#8) or Delete (Key VK_DELETE) deleting }
    function TakesText: Boolean; virtual;
    procedure TextKey(Key: Word; Ch: Char); virtual;
    { Enter or Esc that the control does not want (a memo's Enter it does): its form's Default or Cancel button's
      (DialogKey: True, it clicked) }
    function WantsKey(Key: Word): Boolean; virtual;
    function DialogKey(Key: Word): Boolean; virtual;
    { a key's events - OnKeyDown or OnKeyUp, OnKeyPress for its character - and its work; True: taken (a key set to 0,
      a character to #0), not the view's }
    function DoKeyEvent(E: JKeyEvent): Boolean; virtual;
  public
    { as the VCL's TWinControl's: the keyboard's focus to the control, whether it has it, whether it can take it (shown,
      enabled and its view focusable) }
    procedure SetFocus; virtual;
    function Focused: Boolean; virtual;
    function CanFocus: Boolean; virtual;
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); virtual;
    procedure Click; virtual;
    { the action brought up to date (its OnUpdate): Forms calls it while the program is idle }
    procedure InitiateAction; virtual;
    procedure Show;
    procedure Hide;
    { the control painted again (Android draws it when it next draws the screen) }
    procedure Invalidate;
    procedure Repaint;
    { Android's canvas of the control's view: its Paint on the control's canvas, in the control's pixels }
    procedure PaintOn(C: JCanvas);
    { a key of the device's keyboard (Android's KeyEvent) to the control as Windows' key: True, Android leaves it - its
      events run once Android's dispatch is over (DoKeyEvent), so that one may wait for a message box, and what the
      program does not take goes to the view then, the focus moved by the arrows and Tab as Android moves it; False: a
      key of Android's own (Back, the volume ...) }
    function KeyEvent(E: JKeyEvent): Boolean;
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
    property Action: TBasicAction read GetAction write SetAction;
    property ActionLink: TControlActionLink read FActionLink;
    { the hint: Android's tooltip of the view while ShowHint (a long press shows it) }
    property Hint: string read FHint write SetHint;
    property ShowHint: Boolean read FShowHint write SetShowHint;
    property ParentShowHint: Boolean read FParentShowHint write FParentShowHint;
    property OnClick: TNotifyEvent read FOnClick write SetOnClick;
    property OnMouseDown: TMouseEvent read FOnMouseDown write SetOnMouseDown;
    property OnMouseMove: TMouseMoveEvent read FOnMouseMove write SetOnMouseMove;
    property OnMouseUp: TMouseEvent read FOnMouseUp write SetOnMouseUp;
    property OnKeyDown: TKeyEvent read FOnKeyDown write FOnKeyDown;
    property OnKeyPress: TKeyPressEvent read FOnKeyPress write FOnKeyPress;
    property OnKeyUp: TKeyEvent read FOnKeyUp write FOnKeyUp;
  end;

  TWinControl = class(TControl)
  private
    FControls: TList;              // its controls (nil: none yet)
  protected
    FKeyPreview: Boolean;          // a form's KeyPreview
    function GetControlCount: Integer;
    function GetControl(Index: Integer): TControl;
    function GetHandle: LongWord;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure Refresh; override;
    procedure KeepAnchors; override;
    { the view its controls' views go into (its own; a scroll box's content) }
    function ChildGroup: JViewGroup; virtual;
    { as the VCL's: the part of the client area aligned controls fill (a panel's inside its bevels, a group box's under
      its caption) }
    procedure AdjustClientRect(var Rect: TRect); virtual;
  public
    { its client area's size: the controls laid out by Align and Anchors in it }
    function ClientW: Integer; virtual;
    function ClientH: Integer; virtual;
    procedure InsertControl(AControl: TControl); virtual;
    procedure RemoveControl(AControl: TControl);
    { the control whose view V is: this one or one inside it (nil: none) }
    function FindView(V: JView): TControl;
    function DialogKey(Key: Word): Boolean; override;
    { the controls placed again by their Align and Anchors in the client area, those inside them too }
    procedure Realign; virtual;
    { the controls' scroll range, as the VCL's: across (Vert False) or down, the farthest edge of a control aligned to
      the left / top or anchored to that side alone, plus the sizes of those aligned to the right / bottom }
    function ControlsRange(Vert: Boolean): Integer;
    property ControlCount: Integer read GetControlCount;
    property Controls[Index: Integer]: TControl read GetControl;
    { Windows' HWND of the control: a number of its own, for the calls that take one (ShellExecute) }
    property Handle: LongWord read GetHandle;
  end;

  { as Delphi 7's: a control's link to its action - its caption, enabled state, hint and visibility follow the action's }
  TControlActionLink = class(TActionLink)
  protected
    FClient: TControl;
    procedure AssignClient(AClient: TObject); override;
    function IsCaptionLinked: Boolean; override;
    function IsEnabledLinked: Boolean; override;
    function IsHintLinked: Boolean; override;
    function IsVisibleLinked: Boolean; override;
    procedure SetCaption(const Value: string); override;
    procedure SetEnabled(Value: Boolean); override;
    procedure SetHint(const Value: string); override;
    procedure SetVisible(Value: Boolean); override;
  end;

  TControlActionLinkClass = class of TControlActionLink;

  { the VCL's image list (ImgList's TCustomImageList) }
  TImageList = class(TCustomImageList)
  end;

  { a control that is its own drawing: its view a TPaintView, painted again when a property changes }
  TDrawnControl = class(TControl)
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure Changed;
  public
    property Canvas: TCanvas read GetCanvas;
  end;

  { as the VCL's: a control that paints itself (Paint, on its Canvas) and holds no controls }
  TGraphicControl = class(TDrawnControl)
  end;

  { as the VCL's: a control that paints itself and holds controls, its drawing under theirs }
  TCustomControl = class(TWinControl)
  protected
    function CreateView(Ctx: JContext): JView; override;
  public
    property Canvas: TCanvas read GetCanvas;
  end;

{ the layout of a view at X, Y in its parent, W x H (-1: as wide or tall as it) }
function LayoutAt(X, Y, W, H: Integer): JFrameLayoutParams;
{ Role's colour as Android's ARGB, in the light or the dark theme (Graphics' DarkColors): the device's own palette
  (Android 12 and later, from its wallpaper), else Material 3's baseline }
function ThemeColor(Role: TThemeRole): Integer;
{ the roles' colours read again: the theme or the device's palette changed }
procedure ThemeChanged;
{ Argb at Percent of its opacity (Material 3's disabled controls: 38, their frames 12) }
function Faded(Argb, Percent: Integer): Integer;
const
  { the corners of a field, a card, an outlined button: Material's 4, in form pixels }
  FieldRadius = 4;

{ a rounded box in Control's scale: Fill (0: none), a frame of Stroke's colour (0: none) StrokeWidth form pixels wide,
  corners of Radius form pixels }
function RoundBox(Control: TControl; Fill, Stroke: Integer; StrokeWidth, Radius: Single): JGradientDrawable;
{ Project | Options | Android | Appearance's Controls is The device's: the controls that are Android's own widgets keep the
  device's look - their backgrounds, marks, padding and heights - in place of Material 3 drawn at the designer's sizes }
function DeviceLook: Boolean;
{ D shown with a ripple of Ripple's colour when pressed }
function Pressable(D: JDrawable; Ripple: Integer): JDrawable;
implementation

const
  Opaque = -16777216;              // $FF000000: the alpha of an opaque colour

type
  { a touch's mouse event, run after Android's dispatch of the touch: Action MotionEvent's (0 down, 2 move, 1 up, 3
    cancel), X, Y in form pixels }
  TTouchRunner = class(TObject, JRunnable)
  public
    Control: TControl;
    Action, X, Y: Integer;
    procedure run;
  end;

  { a key's events, run after Android's dispatch of it (TControl.KeyEvent): Event a copy of Android's }
  TKeyRunner = class(TObject, JRunnable)
  public
    Control: TControl;
    Event: JKeyEvent;
    procedure run;
  end;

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
      Id := AndroidActivity.getResources.getIdentifier(SystemColors[DarkColors, R], 'color', 'android');
      if Id <> 0 then ThemeColors[R] := AndroidActivity.getColor(Id)
      else ThemeColors[R] := Opaque or BaselineColors[DarkColors, R];
    end;
  end;
  Result := ThemeColors[Role];
end;

procedure ThemeChanged;
begin
  ThemeRead := False;
end;

function Faded(Argb, Percent: Integer): Integer;
begin
  Result := (Argb and $FFFFFF) or ((Percent * 255 div 100) shl 24);
end;

function DeviceLook: Boolean;
begin
  Result := ControlsLook = 1;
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

function LayoutAt(X, Y, W, H: Integer): JFrameLayoutParams;
begin
  Result := JFrameLayoutParams.Create(W, H);
  Result.leftMargin := X;
  Result.topMargin := Y;
end;

procedure TPaintView.onDraw(Canvas: JCanvas);
begin
  Control.PaintOn(Canvas);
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

{ a place in the view's screen pixels as the form pixel that holds it (left of or above the view: negative) }
function FormPixel(F: Single; Scale: Double): Integer;
var
  D: Double;
begin
  D := F / Scale;
  Result := Trunc(D);
  if D < Result then Dec(Result);
end;

{ a touch as the left button: down, moves, up (a cancelled touch too). A view without taps of its own keeps the touch -
  its moves and its end come to it, wherever they are, and the scrolling form leaves them - as a window keeps the
  mouse captured; a view that clicks gets it after its control. }
function TClickHandler.onTouch(V: JView; E: JMotionEvent): Boolean;
var
  R: TTouchRunner;
begin
  Result := not (V.isClickable or V.isLongClickable);
  R := TTouchRunner.Create;
  R.Control := Control;
  R.Action := E.getActionMasked;
  if not (R.Action in [0..3]) then Exit;
  R.X := FormPixel(E.getX, Control.Scale);
  R.Y := FormPixel(E.getY, Control.Scale);
  if (R.Action = 0) and Result and (V.getParent <> nil) then V.getParent.requestDisallowInterceptTouchEvent(True);
  PostRunnable(R, 0);
end;

procedure TTouchRunner.run;
begin
  case Action of
    0: Control.MouseDown(mbLeft, [ssLeft], X, Y);
    2: Control.MouseMove([ssLeft], X, Y);
    1, 3: Control.MouseUp(mbLeft, [], X, Y);
  end;
end;

{ Android's key code as Windows' virtual key (0: a key of Android's own - Back, the volume ...) }
function VirtualKey(Code: Integer): Word;
begin
  case Code of
    7..16: Result := Code + 41;            // 0 .. 9
    29..54: Result := Code + 36;           // A .. Z
    131..142: Result := Code - 19;         // F1 .. F12
    19: Result := 38;                      // up
    20: Result := 40;                      // down
    21: Result := 37;                      // left
    22: Result := 39;                      // right
    57, 58: Result := 18;                  // Alt
    59, 60: Result := 16;                  // Shift
    113, 114: Result := 17;                // Ctrl
    61: Result := 9;                       // Tab
    62: Result := 32;                      // space
    66, 160: Result := 13;                 // Enter, the number pad's
    67: Result := 8;                       // Backspace
    111: Result := 27;                     // Esc
    112: Result := 46;                     // Delete
    124: Result := 45;                     // Insert
    122: Result := 36;                     // Home
    123: Result := 35;                     // End
    92: Result := 33;                      // Page Up
    93: Result := 34;                      // Page Down
    68: Result := 192;                     // the punctuation's VK_OEM_ keys of a US keyboard: `
    69: Result := 189;                     // -
    70: Result := 187;                     // =
    71: Result := 219;                     // [
    72: Result := 221;                     // ]
    73: Result := 220;                     // \
    74: Result := 186;                     // ;
    75: Result := 222;                     // '
    55: Result := 188;                     // ,
    56: Result := 190;                     // .
    76: Result := 191;                     // /
  else
    Result := 0;
  end;
end;

{ the character a key gives as Windows' WM_CHAR does: Enter #13, Backspace #8, Esc #27, Tab #9, Ctrl with a letter its
  control character; none with Alt }
function KeyChar(E: JKeyEvent; Key: Word; Shift: TShiftState): Char;
var
  U: Integer;
begin
  Result := #0;
  if ssAlt in Shift then Exit;
  case Key of
    13: Result := #13;
    8: Result := #8;
    27: Result := #27;
    9: Result := #9;
  else
    if ssCtrl in Shift then
    begin
      if (Key >= 65) and (Key <= 90) then Result := Chr(Key - 64);
    end
    else
    begin
      U := E.getUnicodeChar;
      if U > 0 then Result := Chr(U);
    end;
  end;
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
  FParentShowHint := True;
end;

function TControl.Scale: Double;
begin
  if FParent <> nil then Result := FParent.Scale else Result := 1;
end;

procedure TControl.ApplyFont(V: JTextView);
begin
  V.setTextSize(COMPLEX_UNIT_PX, FFont.Size * 96 / 72 * Scale);
  { always: a font made regular again, or of another family, takes its face }
  V.setTypeface(FontTypeface(FFont));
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

function TControl.DeviceHeight: Integer;
begin
  Result := 0;
end;

function TControl.NaturalHeight: Integer;
begin
  Result := 0;
  if FView = nil then Exit;
  FView.measure(ViewWidth or MEASURE_EXACTLY, MEASURE_UNSPECIFIED);
  Result := FormPixels(FView.getMeasuredHeight);
end;

function TControl.FormPixels(DevicePixels: Integer): Integer;
begin
  Result := Trunc(DevicePixels / Scale);
  if Result * Scale < DevicePixels then Inc(Result);
end;

procedure TControl.SetParent(Value: TWinControl);
var
  I: Integer;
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
    WatchTouches;
    if FHint <> '' then SetHint(FHint);
    { a control that took its controls before it had a view (a navigator's buttons): their views into its own }
    if Self is TWinControl then
      for I := 0 to TWinControl(Self).ControlCount - 1 do
        if TWinControl(Self).Controls[I].View <> nil then
          TWinControl(Self).ChildGroup.addView(TWinControl(Self).Controls[I].View);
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
  Result := Assigned(FOnClick) or (FActionLink <> nil);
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

{ its OnClick, else its action's: the action brought up to date and run (TCustomAction.Execute) }
procedure TControl.Click;
begin
  if Assigned(FOnClick) then FOnClick(Self)
  else if FActionLink <> nil then FActionLink.Execute(Self);
end;

procedure TControl.InitiateAction;
begin
  if FActionLink <> nil then FActionLink.Update;
end;

function TControl.GetAction: TBasicAction;
begin
  if FActionLink <> nil then Result := FActionLink.Action else Result := nil;
end;

function TControl.GetActionLinkClass: TActionLinkClass;
begin
  Result := TControlActionLink;
end;

procedure TControl.SetAction(Value: TBasicAction);
begin
  if Value = nil then
  begin
    FActionLink.Free;
    FActionLink := nil;
    Exit;
  end;
  if FActionLink = nil then FActionLink := TControlActionLink(GetActionLinkClass.Create(Self));
  FActionLink.Action := Value;
  FActionLink.OnChange := DoActionChange;
  ActionChange(Value, csLoading in Value.ComponentState);
  if NeedsClicks then WatchClicks;
end;

procedure TControl.DoActionChange(Sender: TObject);
begin
  if Sender = Action then ActionChange(Sender, False);
end;

procedure TControl.ActionChange(Sender: TObject; CheckDefaults: Boolean);
var
  A: TCustomAction;
begin
  if not (Sender is TCustomAction) then Exit;
  A := TCustomAction(Sender);
  if not CheckDefaults or (Caption = '') or (Caption = Name) then Caption := A.Caption;
  if not CheckDefaults or Enabled then Enabled := A.Enabled;
  if not CheckDefaults or (Hint = '') then Hint := A.Hint;
  if not CheckDefaults or Visible then Visible := A.Visible;
end;

procedure TControl.SetHint(const Value: string);
begin
  FHint := Value;
  { Android 8 and later: on an older one the call is not there }
  if (FView <> nil) and (AndroidSdkLevel >= 26) then
    if HintShown and (Value <> '') then FView.setTooltipText(Value) else FView.setTooltipText(nil);
end;

procedure TControl.SetShowHint(Value: Boolean);
begin
  FShowHint := Value;
  FParentShowHint := False;
  SetHint(FHint);
end;

{ as Delphi 7's: its own ShowHint, or with ParentShowHint its parent's }
function TControl.HintShown: Boolean;
var
  C: TControl;
begin
  C := Self;
  while C.FParentShowHint and (C.FParent <> nil) do C := C.FParent;
  Result := C.FShowHint;
end;

{ ---- TControlActionLink ---- }

procedure TControlActionLink.AssignClient(AClient: TObject);
begin
  FClient := AClient as TControl;
end;

function TControlActionLink.IsCaptionLinked: Boolean;
begin
  Result := inherited IsCaptionLinked and (FClient.Caption = (Action as TCustomAction).Caption);
end;

function TControlActionLink.IsEnabledLinked: Boolean;
begin
  Result := inherited IsEnabledLinked and (FClient.Enabled = (Action as TCustomAction).Enabled);
end;

function TControlActionLink.IsHintLinked: Boolean;
begin
  Result := inherited IsHintLinked and (FClient.Hint = (Action as TCustomAction).Hint);
end;

function TControlActionLink.IsVisibleLinked: Boolean;
begin
  Result := inherited IsVisibleLinked and (FClient.Visible = (Action as TCustomAction).Visible);
end;

procedure TControlActionLink.SetCaption(const Value: string);
begin
  if IsCaptionLinked then FClient.Caption := Value;
end;

procedure TControlActionLink.SetEnabled(Value: Boolean);
begin
  if IsEnabledLinked then FClient.Enabled := Value;
end;

procedure TControlActionLink.SetHint(const Value: string);
begin
  if IsHintLinked then FClient.Hint := Value;
end;

procedure TControlActionLink.SetVisible(Value: Boolean);
begin
  if IsVisibleLinked then FClient.Visible := Value;
end;

{ the view's touches listened to when the control has a mouse event }
procedure TControl.WatchTouches;
begin
  if (FView <> nil) and (Assigned(FOnMouseDown) or Assigned(FOnMouseMove) or Assigned(FOnMouseUp) or WantsTouches) then
    FView.setOnTouchListener(Clicks);
end;

function TControl.WantsTouches: Boolean;
begin
  Result := False;
end;

procedure TControl.SetOnMouseDown(Value: TMouseEvent);
begin
  FOnMouseDown := Value;
  WatchTouches;
end;

procedure TControl.SetOnMouseMove(Value: TMouseMoveEvent);
begin
  FOnMouseMove := Value;
  WatchTouches;
end;

procedure TControl.SetOnMouseUp(Value: TMouseEvent);
begin
  FOnMouseUp := Value;
  WatchTouches;
end;

procedure TControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FOnMouseDown) then FOnMouseDown(Self, Button, Shift, X, Y);
end;

procedure TControl.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FOnMouseMove) then FOnMouseMove(Self, Shift, X, Y);
end;

procedure TControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FOnMouseUp) then FOnMouseUp(Self, Button, Shift, X, Y);
end;

procedure TControl.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if Assigned(FOnKeyDown) then FOnKeyDown(Self, Key, Shift);
end;

procedure TControl.KeyUp(var Key: Word; Shift: TShiftState);
begin
  if Assigned(FOnKeyUp) then FOnKeyUp(Self, Key, Shift);
end;

procedure TControl.KeyPress(var Key: Char);
begin
  if Assigned(FOnKeyPress) then FOnKeyPress(Self, Key);
end;

function TControl.Previewer: TControl;
var
  R: TControl;
begin
  R := Self;
  while R.FParent <> nil do R := R.FParent;
  Result := nil;
  if (R <> Self) and TWinControl(R).FKeyPreview then Result := R;
end;

procedure TControl.DoKey(var Key: Word; Shift: TShiftState; Up: Boolean);
var
  F: TControl;
begin
  F := Previewer;
  if F <> nil then
    if Up then F.KeyUp(Key, Shift) else F.KeyDown(Key, Shift);
  if Key = 0 then Exit;
  if Up then KeyUp(Key, Shift) else KeyDown(Key, Shift);
end;

procedure TControl.DoKeyPress(var Key: Char);
var
  F: TControl;
begin
  F := Previewer;
  if F <> nil then F.KeyPress(Key);
  if Key <> #0 then KeyPress(Key);
end;

function TControl.TakesText: Boolean;
begin
  Result := False;
end;

procedure TControl.TextKey(Key: Word; Ch: Char);
begin
end;

function TControl.WantsKey(Key: Word): Boolean;
begin
  Result := False;
end;

function TControl.DialogKey(Key: Word): Boolean;
begin
  Result := False;
end;

function TWinControl.DialogKey(Key: Word): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to ControlCount - 1 do
    if Controls[I].DialogKey(Key) then
    begin
      Result := True;
      Exit;
    end;
end;

function TControl.KeyEvent(E: JKeyEvent): Boolean;
var
  R: TKeyRunner;
begin
  Result := (VirtualKey(E.getKeyCode) <> 0) and (E.getAction <= 1);
  if not Result then Exit;
  R := TKeyRunner.Create;
  R.Control := Self;
  R.Event := JKeyEvent.Create(E);
  PostRunnable(R, 0);
end;

{ the key's events; a key they leave to the view, its: an edit's cursor keys, a button's Enter; then an arrow or Tab
  the view did not take moves the focus, as Android does with a key no view took }
procedure TKeyRunner.run;
var
  V, Next: JView;
  Dir: Integer;
begin
  if Control.DoKeyEvent(Event) then Exit;
  V := Control.View;
  if V = nil then Exit;
  if V.dispatchKeyEvent(Event) or (Event.getAction <> 0) then Exit;
  case Event.getKeyCode of
    19: Dir := FOCUS_UP;
    20: Dir := FOCUS_DOWN;
    21: Dir := FOCUS_LEFT;
    22: Dir := FOCUS_RIGHT;
    61: if Event.getMetaState and 1 <> 0 then Dir := FOCUS_BACKWARD else Dir := FOCUS_FORWARD;
  else
    Dir := 0;
  end;
  if Dir = 0 then Exit;
  Next := V.focusSearch(Dir);
  if Next <> nil then Next.requestFocus;
end;

{ a key down: OnKeyDown, then OnKeyPress for its character; a key up: OnKeyUp. An edit's characters, Backspace and
  Delete are done here, in Windows' order (the input method would do them later): a character typed even when OnKeyDown
  took its key, as Windows' WM_CHAR is }
function TControl.DoKeyEvent(E: JKeyEvent): Boolean;
var
  Key: Word;
  Ch: Char;
  Shift: TShiftState;
  Meta, Action: Integer;
  Typed: Boolean;
  R: TControl;
begin
  Result := False;
  Key := VirtualKey(E.getKeyCode);
  Action := E.getAction;
  if (Key = 0) or (Action > 1) then Exit;
  Meta := E.getMetaState;
  Shift := [];
  if Meta and 1 <> 0 then Include(Shift, ssShift);
  if Meta and 2 <> 0 then Include(Shift, ssAlt);
  if Meta and $1000 <> 0 then Include(Shift, ssCtrl);
  { a shift key's own: held while it is down, as Windows has it (Android's state is the one before it) }
  case Key of
    16: if Action = 0 then Include(Shift, ssShift) else Exclude(Shift, ssShift);
    17: if Action = 0 then Include(Shift, ssCtrl) else Exclude(Shift, ssCtrl);
    18: if Action = 0 then Include(Shift, ssAlt) else Exclude(Shift, ssAlt);
  end;
  Ch := KeyChar(E, Key, Shift);
  DoKey(Key, Shift, Action = 1);
  Result := Key = 0;
  if Action = 1 then Exit;
  if not Result and ((Key = 13) or (Key = 27)) and not WantsKey(Key) then
  begin
    R := Self;
    while R.FParent <> nil do R := R.FParent;
    if R.DialogKey(Key) then
    begin
      Result := True;
      Exit;
    end;
  end;
  if Ch = #0 then
  begin
    if (Key = 46) and TakesText then
    begin
      TextKey(Key, #0);
      Result := True;
    end;
    Exit;
  end;
  Typed := TakesText and ((Ch >= ' ') or (Ch = #8));
  DoKeyPress(Ch);
  if Typed then
  begin
    if Ch <> #0 then TextKey(0, Ch);
    Result := True;
  end
  else if Ch = #0 then Result := True;
end;

procedure TControl.Show;
begin
  Visible := True;
end;

function TControl.PaintView(Ctx: JContext): JView;
var
  V: TPaintView;
begin
  V := TPaintView.Create(Ctx);
  V.Control := Self;
  V.setWillNotDraw(False);
  Result := V;
end;

function TControl.GetCanvas: TCanvas;
begin
  if FCanvas = nil then FCanvas := TCanvas.Create;
  Result := FCanvas;
end;

procedure TControl.Paint;
begin
end;

procedure TControl.PaintOn(C: JCanvas);
var
  Cv: TCanvas;
  W, H: Integer;
begin
  Cv := GetCanvas;
  W := FWidth;
  H := FHeight;
  if Self is TWinControl then
  begin
    W := TWinControl(Self).ClientW;
    H := TWinControl(Self).ClientH;
  end;
  Cv.Font := FFont;
  Cv.Brush.Color := FColor;
  Cv.BeginPaint(C, Scale, W, H);
  try
    Paint;
  finally
    Cv.EndPaint;
  end;
end;

procedure TControl.Invalidate;
begin
  if FView <> nil then FView.invalidate;
end;

procedure TControl.Repaint;
begin
  Invalidate;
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

function TWinControl.GetHandle: LongWord;
begin
  Result := LongWord(Integer(Self));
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

procedure TWinControl.AdjustClientRect(var Rect: TRect);
begin
end;

{ the VCL's order of the controls of one alignment: C1 is placed before C2 (InsertBefore of its AlignControls) }
function AlignsBefore(C1, C2: TControl; A: TAlign): Boolean;
begin
  case A of
    alTop: Result := C1.FTop < C2.FTop;
    alBottom: Result := C1.FTop + C1.FHeight >= C2.FTop + C2.FHeight;
    alLeft: Result := C1.FLeft < C2.FLeft;
    alRight: Result := C1.FLeft + C1.FWidth >= C2.FLeft + C2.FWidth;
  else
    Result := False;
  end;
end;

procedure TWinControl.Realign;
var
  L, T, R, B, I, J: Integer;
  A: TAlign;
  C: TControl;
  Area: TRect;
  Order: TList;
begin
  Area := Types.Rect(0, 0, ClientW, ClientH);
  AdjustClientRect(Area);
  L := Area.Left;
  T := Area.Top;
  R := Area.Right;
  B := Area.Bottom;
  { Delphi's order: the top, the bottom, the left, the right, then what is left for alClient; the controls of one
    alignment in the order of their places, as the VCL's }
  Order := TList.Create;
  try
    for A := alTop to alClient do
    begin
      Order.Clear;
      for I := 0 to ControlCount - 1 do
      begin
        C := Controls[I];
        if C.FAlign <> A then Continue;
        J := 0;
        while (J < Order.Count) and not AlignsBefore(C, TControl(Order[J]), A) do Inc(J);
        Order.Insert(J, C);
      end;
      for I := 0 to Order.Count - 1 do
      begin
        C := TControl(Order[I]);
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
    end;
  finally
    Order.Free;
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

function TWinControl.ControlsRange(Vert: Boolean): Integer;
var
  I, Edge, Margin: Integer;
  C: TControl;
  Near, Far: TAlign;
  Side, Other: TAnchorKind;
begin
  Result := 0;
  if Vert then
  begin
    Near := alTop;
    Far := alBottom;
    Side := akTop;
    Other := akBottom;
  end
  else
  begin
    Near := alLeft;
    Far := alRight;
    Side := akLeft;
    Other := akRight;
  end;
  Margin := 0;
  for I := 0 to ControlCount - 1 do
  begin
    C := Controls[I];
    if not C.Visible then Continue;
    if C.Align = Far then
    begin
      if Vert then Inc(Margin, C.Height) else Inc(Margin, C.Width);
    end
    else if (C.Align = Near) or ((C.Align = alNone) and (Side in C.Anchors) and not (Other in C.Anchors)) then
    begin
      if Vert then Edge := C.Top + C.Height else Edge := C.Left + C.Width;
      if Edge > Result then Result := Edge;
    end;
  end;
  Inc(Result, Margin);
end;

function TDrawnControl.CreateView(Ctx: JContext): JView;
begin
  Result := PaintView(Ctx);
end;

procedure TDrawnControl.Changed;
begin
  Invalidate;
end;

function TCustomControl.CreateView(Ctx: JContext): JView;
begin
  Result := PaintView(Ctx);
end;

procedure TControl.SetFocus;
begin
  if View <> nil then View.requestFocus;
end;

function TControl.Focused: Boolean;
begin
  Result := (View <> nil) and View.isFocused;
end;

function TControl.CanFocus: Boolean;
begin
  Result := (View <> nil) and Visible and Enabled and View.isFocusable;
end;

function TWinControl.FindView(V: JView): TControl;
var
  I: Integer;
  C: TControl;
begin
  Result := nil;
  if View = V then Result := Self;
  I := 0;
  while (Result = nil) and (I < ControlCount) do
  begin
    C := Controls[I];
    if C is TWinControl then Result := TWinControl(C).FindView(V)
    else if C.View = V then Result := C;
    Inc(I);
  end;
end;

function TWinControl.ChildGroup: JViewGroup;
begin
  Result := JViewGroup(FView);
end;

procedure TWinControl.InsertControl(AControl: TControl);
begin
  if FControls = nil then FControls := TList.Create;
  FControls.Add(AControl);
  if (FView <> nil) and (AControl.View <> nil) then ChildGroup.addView(AControl.View);
end;

procedure TWinControl.RemoveControl(AControl: TControl);
begin
  if (FControls = nil) or (FControls.Remove(AControl) < 0) then Exit;
  if (FView <> nil) and (AControl.View <> nil) then ChildGroup.removeView(AControl.View);
end;

end.
