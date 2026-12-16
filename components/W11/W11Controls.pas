{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit W11Controls;

{ The base of every Windows 11 control: TW11Control, TW11HeaderedControl, the
  flyouts' TW11PopupWindow, and the animations.

  TW11Control is a windowed control that paints itself in three layers into a
  TW11Painter and copies it to the screen in one piece (no flicker):

    PaintBackground  what lies behind the control: its parent's background and
                     surface when the parent is a TW11Control (a card, an
                     expander), the DWM backdrop (transparent) when the parent is
                     a form with a backdrop (TW11Window), else the parent's Color;
    PaintSurface     the control's own ground, which its children lie on too
                     (a card's rounded rectangle) - empty by default;
    PaintContent     everything else - empty by default;

  then the focus visual (PaintFocus) when the focus came from the keyboard.

  A control is made of parts, numbered by the control: PartAt tells which part
  lies under a point (0 is the control's body, -1 none). The base class keeps
  the part under the mouse (HotPart) and the part being pressed (PressedPart),
  gives each part its visual state (PartState) and calls PartClick when a part
  was pressed and released. A button has one part; a text box has its body and
  its clear button; a navigation view one part per item (MakePart).

  Sizes: a control designed at 96 DPI scales with the VCL of the modernized
  RTL/VCL (ChangeScale). Sizes in code go through Scale (96 DPI pixels to the
  control's DPI); sizes a control keeps in properties are scaled in
  ScaleMetrics. Text uses the Windows 11 type ramp (TextFont) unless
  SystemFont is False, when Font is the body text's font.

  Writing a control of one's own:

    type
      TMyBadge = class(TW11Control)
      protected
        procedure PaintContent(P: TW11Painter); override;
      end;

    procedure TMyBadge.PaintContent(P: TW11Painter);
    begin
      P.FillRoundRect(ClientRect, Scale(10), Palette.Accent);
      P.Text(CaptionW, ClientRect, TextFont(txCaption), Palette.TextOnAccent, whCenter);
    end;

  Animations: a TW11Animation owned by the control moves a value from where it
  is to a target over a duration (AnimateTo) or round and round (Loop); the
  control repaints at every step and reads Value when it paints. }

interface

uses Windows, Messages, Classes, Graphics, Controls, Forms, W11Paint, W11Theme, W11Visuals;

const
  { Sent to a form, answered by its TW11Window: W11BackdropClient when its
    backdrop shows through the form's client area (the controls must leave
    their background transparent), W11BackdropTitleBar when the client area
    reaches into the title bar, W11BackdropAccentTitle when the title bar is to
    show Windows' accent colour (TW11Window.AccentTitleBar), W11BackdropTitleNative
    when the client area is to reach into the title bar but Windows cannot extend the
    frame (no DWM composition: Windows XP, Vista and 7 without Aero) - the window keeps
    Windows' own title bar. 0 without a TW11Window. }
  CM_W11QUERYBACKDROP = CM_BASE + $0712;
  W11BackdropClient = 1;
  W11BackdropTitleBar = 2;
  W11BackdropAccentTitle = 4;
  W11BackdropTitleNative = 8;

  { No part. }
  W11NoPart = -1;
  { The control's body. }
  W11BodyPart = 0;

var
  { RegisterWindowMessage('D6Studio.TextLine'): D6 Studio's Form Designer asks a control for its line of
    text, for its snap lines - LParam points to a TPoint set to where the text begins (X; W11NoTextLine: at
    no fixed place) and its baseline (Y), in the control's pixels from its top-left; a result other than 0
    answers. TW11Control answers it with TextLine. }
  W11TextLineMessage: Cardinal;

type
  TW11Control = class;

  TW11Easing = (weLinear, weEaseOut, weEaseInOut);

  { A value animated for a control. Owned by the control (Create(Self)); the
    control is repainted at every step. AnimateTo jumps to its target at once in
    the designer and when Windows' animation effects are off; Loop runs anyway
    (indeterminate progress). }
  TW11Animation = class(TComponent)
  private
    FValue, FFrom, FTarget: Single;
    FStart: Cardinal;
    FDuration: Cardinal;
    FEasing: TW11Easing;
    FLooping: Boolean;
    FRunning: Boolean;
    FOnStep: TNotifyEvent;
    procedure Tick(Now: Cardinal);
    procedure SetRunning(Value: Boolean);
  public
    destructor Destroy; override;
    { Moves Value from where it is to Target in Duration milliseconds. }
    procedure AnimateTo(Target: Single; Duration: Cardinal = 167; Easing: TW11Easing = weEaseOut);
    { Sets Value at once, stopping the animation. }
    procedure Jump(Target: Single);
    { Moves Value from 0 to 1 every Period milliseconds until Stop. }
    procedure Loop(Period: Cardinal);
    procedure Stop;
    property Value: Single read FValue;
    property Target: Single read FTarget;
    property Running: Boolean read FRunning;
    { Called at every step after Value changed (the owner control is repainted
      anyway). }
    property OnStep: TNotifyEvent read FOnStep write FOnStep;
  end;

  TW11Control = class(TCustomControl)
  private
    FHotPart: Integer;
    FPressedPart: Integer;
    FSystemFont: Boolean;
    FShowFocus: Boolean;
    FMouseFocusing: Boolean;
    procedure SetSystemFont(Value: Boolean);
    procedure SetHotPart(Value: Integer);
    procedure WMEraseBkgnd(var Msg: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMSize(var Msg: TWMSize); message WM_SIZE;
    procedure PaintClipped(DC: HDC; Focus: Boolean);
    procedure WMSetFocus(var Msg: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Msg: TWMKillFocus); message WM_KILLFOCUS;
    procedure CMMouseLeave(var Msg: TMessage); message CM_MOUSELEAVE;
    procedure CMEnabledChanged(var Msg: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Msg: TMessage); message CM_TEXTCHANGED;
    procedure CMFontChanged(var Msg: TMessage); message CM_FONTCHANGED;
    procedure CMW11ThemeChanged(var Msg: TMessage); message CM_W11THEMECHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
    { a new scale: the metrics scaled (ScaleMetrics). RAD Studio's VCL scales a control for a DPI change through
      the overload that takes isDpiChange - the one of two arguments only calls it }
{$IFDEF UNICODE}
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
{$ELSE}
    procedure ChangeScale(M, D: Integer); override;
{$ENDIF}
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    { W11TextLineMessage answered with TextLine }
    procedure WndProc(var Msg: TMessage); override;

    { ---- painting: override these ---- }

    { What lies behind the control (see the unit's comment). A control that
      draws its whole client area opaque can override it with nothing. }
    procedure PaintBackground(P: TW11Painter); virtual;
    { The control's own ground, under its content and under its children. }
    procedure PaintSurface(P: TW11Painter); virtual;
    { The control's content. }
    procedure PaintContent(P: TW11Painter); virtual;
    { The focus visual: by default W11DrawFocus on FocusRect with CornerRadius,
      when the control has the focus and it came from the keyboard. }
    procedure PaintFocus(P: TW11Painter); virtual;
    { Where the focus visual goes: the client area by default. }
    function FocusRect: TRect; virtual;
    { The corner radius of the control's frame: 4 px at 96 DPI by default. }
    function CornerRadius: Single; virtual;
    { True (the default) when a change of the control's size repaints it whole, and the Windows 11
      controls in it, which paint its ground behind them. The window class has no CS_HREDRAW /
      CS_VREDRAW, so Windows keeps the pixels a resize does not uncover: a frame, a rounded corner or
      content placed by the size would stay behind at every step of a drag, in the control and in
      its children. Painting is buffered and the erase skipped, so the repaint does not flicker. A
      control whose drawing does not depend on its size may return False. }
    function RedrawOnResize: Boolean; virtual;
    { True when the focus visual shows. }
    function FocusVisible: Boolean;
    { The control's line of text for the Form Designer's snap lines, in its client area: the first line
      of text PaintTo draws - not an icon's, not a header's (wtAside) -, its baseline and, when it is
      left-aligned, where it begins (else Left is W11NoTextLine); False without one. A control whose
      text is not drawn through the painter overrides it. }
    function TextLine(var Left, Base: Integer): Boolean; virtual;

    { ---- parts and states ---- }

    { The part at (X, Y) of the client area: W11BodyPart inside it by default. }
    function PartAt(X, Y: Integer): Integer; virtual;
    { The visual state of Part: disabled, pressed, hover or rest. }
    function PartState(Part: Integer): TW11State; virtual;
    { The state of the body: PartState(W11BodyPart). }
    function BodyState: TW11State;
    { Part was pressed and released over itself: Click for the body. }
    procedure PartClick(Part: Integer); virtual;
    { The part under the mouse changed: repaints by default. }
    procedure HotPartChanged(OldPart, NewPart: Integer); virtual;
    { The part under the mouse and the part held down (W11NoPart for none). }
    property HotPart: Integer read FHotPart;
    property PressedPart: Integer read FPressedPart;

    { ---- theme, DPI, text ---- }

    { The palette in use. }
    function Palette: PW11Palette;
    { The theme changed (ModeChanged: light <-> dark): repaints by default. }
    procedure ThemeChanged(ModeChanged: Boolean); virtual;
    { The DPI the control is scaled for. }
    function Dpi: Integer;
    { Value, pixels at 96 DPI, at the control's DPI. }
    function Scale(Value: Integer): Integer;
    function ScaleF(Value: Single): Single;
    { Scales the sizes the control keeps (in properties) by M / D: called after
      the VCL scaled the bounds (a form's PixelsPerInch at load, a DPI change). }
    procedure ScaleMetrics(M, D: Integer); virtual;
    { The font of a text style: the type ramp of Windows 11 at the control's DPI,
      or, with SystemFont False, Font's face with its height as the body's. }
    function TextFont(Style: TW11TextStyle = txBody): TW11FontSpec;
    { Caption (Text) as UTF-16. }
    function CaptionW: WideString;
    { True when the form shows a DWM backdrop through its client area. }
    function OnBackdrop: Boolean;
    { Repaints the control and every TW11Control in it. }
    procedure InvalidateTree;
    { True for a child window that paints its parent's ground under it (the overlay scroll bar):
      it repaints whenever its parent does, the parent's painting being clipped from it. }
    function ShowsParentSurface: Boolean; virtual;
    { The opaque colour of the control's ground (background and surface) at (X, Y) of its client
      area; a backdrop counts as the theme's background. For GDI children (an EDIT) that need a
      colour of their own matching the ground. }
    function GroundColorAt(X, Y: Integer): TW11Color;

    { Text uses the Windows 11 type ramp when True, Font when False. }
    property SystemFont: Boolean read FSystemFont write SetSystemFont default True;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Repaints the control and its children that show its ground (ShowsParentSurface). }
    procedure Invalidate; override;
    { Paints the control into P at P's origin: background, surface, content.
      Used by Paint and by children that paint their parent's ground. }
    procedure PaintTo(P: TW11Painter);
  published
    property Align;
    property Anchors;
    property Constraints;
    property Enabled;
    property Hint;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property Visible;
    property OnContextPopup;
    property OnEnter;
    property OnExit;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnResize;
  end;

  { A control with an optional Header, a text above its field, as WinUI 3's
    input controls have (TextBox, ComboBox, NumberBox). FieldRect is the client
    area below the header; PaintHeader draws it. }
  TW11HeaderedControl = class(TW11Control)
  private
    FHeader: string;
    procedure SetHeader(const Value: string);
  protected
    { The header changed: repaints by default. }
    procedure HeaderChanged; virtual;
    { The client area below the header. }
    function FieldRect: TRect; virtual;
    { The field's state: disabled or rest (a field shows no hover of its own). }
    function FieldState: TW11State;
    procedure PaintHeader(P: TW11Painter); virtual;
    procedure PaintContent(P: TW11Painter); override;
    property Header: string read FHeader write SetHeader;
  end;

  { A flyout: a pop-up window of the desktop in the flyout's colours, rounded
    (Windows 11), with a shadow, that never takes the focus - its owner keeps
    it and passes keys on. While open it captures the mouse (CaptureMouse): a
    click outside closes it. The base of the combo box's list, the menus, the
    calendar, the time picker and the teaching tip.

    A descendant paints its content (PaintContent) and its parts like any
    TW11Control; it is shown with ShowAt or DropDown and closed with CloseUp.
    Its Parent is the owner control's form, set when it is first shown. }
  TW11PopupWindow = class(TW11Control)
  private
    FOpen: Boolean;
    FCaptureMouse: Boolean;
    FOnClose: TNotifyEvent;
    procedure WMCaptureChanged(var Msg: TMessage); message WM_CAPTURECHANGED;
    procedure WMMouseActivate(var Msg: TWMMouseActivate); message WM_MOUSEACTIVATE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure PaintBackground(P: TW11Painter); override;
    { The flyout's border. }
    procedure PaintSurface(P: TW11Painter); override;
    function CornerRadius: Single; override;
    { The flyout closed: OnClose. }
    procedure DoClose; virtual;
    { TApplication.IsKeyMsg hands the key notifications (CN_KEYDOWN, CN_CHAR ...) to the window that
      holds the mouse capture - the open flyout - instead of the focused control: they go on to the
      focused control, the field that dropped the flyout, as with no capture. Else the form took the
      arrow keys for moving the focus (CM_DIALOGKEY), and the field never saw them. }
    procedure WndProc(var Msg: TMessage); override;
  public
    constructor Create(AOwner: TComponent); override;
    { Shows the flyout at (X, Y) of the screen, W x H pixels. }
    procedure ShowAt(X, Y, W, H: Integer); virtual;
    { Shows it under Anchor (a rectangle of the screen), or over it when it does
      not fit below, inside the work area of Anchor's monitor. }
    procedure DropDown(const Anchor: TRect; W, H: Integer);
    procedure CloseUp; virtual;
    property Open: Boolean read FOpen;
    { The flyout captures the mouse while open (True by default); a flyout shown
      from another one (a sub-menu) leaves it to that one. }
    property CaptureMouse: Boolean read FCaptureMouse write FCaptureMouse;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
  end;

  { A control lent to a host while it shows there: Lend moves it in (visible),
    GiveBack puts it where it was, as it was - the content of a content dialog
    or a flyout, designed on the form. }
  TW11ContentLoan = class
  private
    FControl: TControl;
    FParent: TWinControl;
    FBounds: TRect;
    FVisible: Boolean;
    FLent: Boolean;
  public
    destructor Destroy; override;
    procedure Lend(AControl: TControl; Host: TWinControl);
    procedure GiveBack;
    property Control: TControl read FControl;
    property Lent: Boolean read FLent;
  end;

  { A borderless window owned by another form (it stays above it and goes with
    it), rounded by Windows 11, with a shadow, that takes the keyboard: the
    windows of the content dialog and the flyout (W11Dialogs, W11Flyouts) and of
    one's own. Made with CreateOwned, laid out and shown by its user. }
  TW11OwnedForm = class(TForm)
  protected
    FOwnerForm: TCustomForm;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
  public
    constructor CreateOwned(AOwnerForm: TCustomForm);
    property OwnerForm: TCustomForm read FOwnerForm;
  end;

{ The height a Header (a text above a field) takes in Control, its gap below included; 0 for none. }
function W11HeaderHeight(Control: TW11Control; const Header: string): Integer;
{ Draws Header at the top of Control's client area, in the state's text colour. }
procedure W11PaintHeader(Control: TW11Control; P: TW11Painter; const Header: string; State: TW11State);

{ Parts of controls with items: Sub (0..15) of the item Index (-1: of the
  control itself). MakePart(-1, 0) is W11BodyPart; PartIndex(W11NoPart) is -2. }
function MakePart(Index, Sub: Integer): Integer;
function PartIndex(Part: Integer): Integer;
function PartSub(Part: Integer): Integer;

type
  { A listener of a window's messages: Handled (a Before listener) skips the control's own
    procedure and the listeners after it. }
  TW11MessageEvent = procedure(var Msg: TMessage; var Handled: Boolean) of object;

{ Listens to the messages of Control's window - the form's, for the window's backdrop, an adaptive
  trigger, thumbnail buttons - through one hook of its WindowProc that every listener shares:
  Before listeners (After False) see a message first and may handle it; After listeners see it once
  the control has (Msg.Result set: they may change it). The hook lasts as long as the control, so a
  hook other code sets after it is never cut off and nothing is given back out of order. }
procedure W11ListenWindow(Control: TWinControl; Listener: TW11MessageEvent; After: Boolean = False);
procedure W11UnlistenWindow(Control: TWinControl; Listener: TW11MessageEvent);

type
  { The pass of the backdrop composer (W11Compose) that is painting a standard control: over a black
    ground, then over a white one. A W11 control that hands a standard control its ground in a pass -
    its erase or its paint into the control's DC - flattens it over the pass's colour. }
  TW11GroundPass = (gpNone, gpBlack, gpWhite);

var
  W11GroundPass: TW11GroundPass = gpNone;

{ The opaque colour of the pass under way: black, white; 0 (transparent) outside the passes. }
function W11GroundPassColor: TW11Color;

implementation

uses SysUtils, Math, DwmApi, W11Compat;

type
  TWinControlAccess = class(TWinControl);

{ ---- parts ---- }

function MakePart(Index, Sub: Integer): Integer;
begin
  Result := (Index + 1) shl 4 or (Sub and $F);
end;

function PartIndex(Part: Integer): Integer;
begin
  { W11NoPart is no item and no part of the control itself: -2, below both }
  if Part < 0 then
    Result := -2
  else
    Result := Part shr 4 - 1;
end;

function PartSub(Part: Integer): Integer;
begin
  Result := Part and $F;
end;

{ ---- the shared window hook ---- }

type
  TW11Listener = record
    Event: TW11MessageEvent;
    After: Boolean;
  end;
  TW11Listeners = array of TW11Listener;

  TW11WindowHook = class(TComponent)
  private
    FControl: TWinControl;
    FOld: TWndMethod;
    FListeners: TW11Listeners;
    procedure WndProc(var Msg: TMessage);
    function IndexOf(Event: TW11MessageEvent): Integer;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    destructor Destroy; override;
  end;

var
  WindowHooks: TList;

function SameEvent(const A, B: TW11MessageEvent): Boolean;
begin
  Result := (TMethod(A).Code = TMethod(B).Code) and (TMethod(A).Data = TMethod(B).Data);
end;

function TW11WindowHook.IndexOf(Event: TW11MessageEvent): Integer;
begin
  for Result := 0 to High(FListeners) do
    if SameEvent(FListeners[Result].Event, Event) then Exit;
  Result := -1;
end;

procedure TW11WindowHook.WndProc(var Msg: TMessage);
var
  L: TW11Listeners;
  I: Integer;
  Handled: Boolean;
begin
  { a copy: a listener may come or go while a message is handled; one gone is not called }
  L := Copy(FListeners);
  Handled := False;
  for I := 0 to High(L) do
    if not L[I].After and (IndexOf(L[I].Event) >= 0) then
    begin
      L[I].Event(Msg, Handled);
      if Handled then Exit;
    end;
  FOld(Msg);
  for I := 0 to High(L) do
    if L[I].After and (IndexOf(L[I].Event) >= 0) then
      L[I].Event(Msg, Handled);
end;

procedure TW11WindowHook.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  { the control goes (its window went before): the hook stays, idle, to the end of the program }
  if (Operation = opRemove) and (AComponent = FControl) then
  begin
    FControl := nil;
    FListeners := nil;
  end;
end;

destructor TW11WindowHook.Destroy;
var
  Mine: TWndMethod;
begin
  if FControl <> nil then
  begin
    FControl.RemoveFreeNotification(Self);
    Mine := WndProc;
    if (TMethod(FControl.WindowProc).Code = TMethod(Mine).Code) and
      (TMethod(FControl.WindowProc).Data = TMethod(Mine).Data) then
      FControl.WindowProc := FOld;
  end;
  inherited Destroy;
end;

function FindWindowHook(Control: TWinControl): TW11WindowHook;
var
  I: Integer;
begin
  if WindowHooks <> nil then
    for I := 0 to WindowHooks.Count - 1 do
    begin
      Result := TW11WindowHook(WindowHooks[I]);
      if Result.FControl = Control then Exit;
    end;
  Result := nil;
end;

procedure W11ListenWindow(Control: TWinControl; Listener: TW11MessageEvent; After: Boolean);
var
  H: TW11WindowHook;
begin
  if (Control = nil) or not Assigned(Listener) then Exit;
  H := FindWindowHook(Control);
  if H = nil then
  begin
    if WindowHooks = nil then WindowHooks := TList.Create;
    H := TW11WindowHook.Create(nil);
    H.FControl := Control;
    H.FOld := Control.WindowProc;
    Control.WindowProc := H.WndProc;
    Control.FreeNotification(H);
    WindowHooks.Add(H);
  end;
  if H.IndexOf(Listener) >= 0 then Exit;
  SetLength(H.FListeners, Length(H.FListeners) + 1);
  H.FListeners[High(H.FListeners)].Event := Listener;
  H.FListeners[High(H.FListeners)].After := After;
end;

procedure W11UnlistenWindow(Control: TWinControl; Listener: TW11MessageEvent);
var
  H: TW11WindowHook;
  I, J: Integer;
begin
  H := FindWindowHook(Control);
  if H = nil then Exit;
  I := H.IndexOf(Listener);
  if I < 0 then Exit;
  for J := I to High(H.FListeners) - 1 do
    H.FListeners[J] := H.FListeners[J + 1];
  SetLength(H.FListeners, Length(H.FListeners) - 1);
end;

procedure FreeWindowHooks;
var
  I: Integer;
  H: TW11WindowHook;
  Mine: TWndMethod;
begin
  if WindowHooks = nil then Exit;
  for I := WindowHooks.Count - 1 downto 0 do
  begin
    H := TW11WindowHook(WindowHooks[I]);
    { the listeners' units are finalized: nothing is passed to them any more }
    H.FListeners := nil;
    Mine := H.WndProc;
    if (H.FControl <> nil) and ((TMethod(H.FControl.WindowProc).Code <> TMethod(Mine).Code) or
      (TMethod(H.FControl.WindowProc).Data <> TMethod(Mine).Data)) then
      { a hook set after this one still calls it (the forms are freed after the units' finalization):
        it stays, passing every message on }
      RegisterExpectedMemoryLeak(H)
    else
      H.Free;
  end;
  WindowHooks.Free;
  WindowHooks := nil;
end;

function W11GroundPassColor: TW11Color;
const
  Colors: array[TW11GroundPass] of TW11Color = ($00000000, $FF000000, $FFFFFFFF);
begin
  Result := Colors[W11GroundPass];
end;
{ ---- the ticker: one timer for every running animation ---- }

type
  TW11Ticker = class
  private
    FWnd: HWND;
    FList: TList;
    procedure WndProc(var Msg: TMessage);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(A: TW11Animation);
    procedure Remove(A: TW11Animation);
  end;

var
  Ticker: TW11Ticker;

const
  TickerTimer = 1;
  TickerInterval = 15;

constructor TW11Ticker.Create;
begin
  inherited Create;
  FList := TList.Create;
end;

destructor TW11Ticker.Destroy;
begin
  if FWnd <> 0 then
    Classes.DeallocateHWnd(FWnd);
  FList.Free;
  inherited Destroy;
end;

procedure TW11Ticker.Add(A: TW11Animation);
begin
  if FList.IndexOf(A) >= 0 then Exit;
  FList.Add(A);
  if FWnd = 0 then
    FWnd := Classes.AllocateHWnd(WndProc);
  if FList.Count = 1 then
    SetTimer(FWnd, TickerTimer, TickerInterval, nil);
end;

procedure TW11Ticker.Remove(A: TW11Animation);
begin
  FList.Remove(A);
  if (FList.Count = 0) and (FWnd <> 0) then
    KillTimer(FWnd, TickerTimer);
end;

procedure TW11Ticker.WndProc(var Msg: TMessage);
var
  I: Integer;
  Now: Cardinal;
begin
  if Msg.Msg = WM_TIMER then
  begin
    Now := GetTickCount;
    for I := FList.Count - 1 downto 0 do
      if I < FList.Count then
        TW11Animation(FList[I]).Tick(Now);
  end
  else
    Msg.Result := DefWindowProc(FWnd, Msg.Msg, Msg.WParam, Msg.LParam);
end;

{ ---- TW11Animation ---- }

const
  SPI_GETCLIENTAREAANIMATION = $1042;

{ False when Windows' animation effects are off (Settings > Accessibility > Visual effects); asked at
  every animation, so a change of the setting applies at once. Windows before Vista does not know it. }
function AnimationsEnabled: Boolean;
var
  Animate: BOOL;
begin
  Animate := True;
  if not SystemParametersInfo(SPI_GETCLIENTAREAANIMATION, 0, @Animate, 0) then
    Animate := True;
  Result := Animate;
end;

destructor TW11Animation.Destroy;
begin
  SetRunning(False);
  inherited Destroy;
end;

procedure TW11Animation.SetRunning(Value: Boolean);
begin
  if Value = FRunning then Exit;
  FRunning := Value;
  if Value then
  begin
    if Ticker = nil then
      Ticker := TW11Ticker.Create;
    Ticker.Add(Self);
  end
  else if Ticker <> nil then
    Ticker.Remove(Self);
end;

procedure TW11Animation.AnimateTo(Target: Single; Duration: Cardinal; Easing: TW11Easing);
begin
  FLooping := False;
  FTarget := Target;
  { animations are not played in the designer, nor when the system turns them off }
  if (Duration = 0) or (FValue = Target) or ((Owner <> nil) and (csDesigning in Owner.ComponentState)) or
    not AnimationsEnabled then
  begin
    Jump(Target);
    Exit;
  end;
  FFrom := FValue;
  FStart := GetTickCount;
  FDuration := Duration;
  FEasing := Easing;
  SetRunning(True);
end;

procedure TW11Animation.Jump(Target: Single);
begin
  SetRunning(False);
  FLooping := False;
  FTarget := Target;
  if FValue <> Target then
  begin
    FValue := Target;
    if Owner is TControl then
      TControl(Owner).Invalidate;
    if Assigned(FOnStep) then
      FOnStep(Self);
  end;
end;

procedure TW11Animation.Loop(Period: Cardinal);
begin
  if Period = 0 then Period := 1000;
  FLooping := True;
  FStart := GetTickCount;
  FDuration := Period;
  FValue := 0;
  if (Owner <> nil) and (csDesigning in Owner.ComponentState) then Exit;
  SetRunning(True);
end;

procedure TW11Animation.Stop;
begin
  SetRunning(False);
  FLooping := False;
end;

procedure TW11Animation.Tick(Now: Cardinal);
var
  T: Single;
begin
  T := (Now - FStart) / FDuration;
  if FLooping then
    FValue := Frac(T)
  else
  begin
    if T >= 1 then
    begin
      T := 1;
      SetRunning(False);
    end;
    case FEasing of
      weEaseOut: T := 1 - Power(1 - T, 3);
      weEaseInOut:
        if T < 0.5 then T := 4 * T * T * T else T := 1 - Power(-2 * T + 2, 3) / 2;
    end;
    FValue := FFrom + (FTarget - FFrom) * T;
  end;
  if Owner is TControl then
    TControl(Owner).Invalidate;
  if Assigned(FOnStep) then
    FOnStep(Self);
end;

{ ---- TW11Control ---- }

constructor TW11Control.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csCaptureMouse, csDoubleClicks, csReplicatable] - [csClickEvents,
    csOpaque];
  FHotPart := W11NoPart;
  FPressedPart := W11NoPart;
  FSystemFont := True;
  DoubleBuffered := False;
  W11ThemeManager.AddClient(Self);
end;

destructor TW11Control.Destroy;
begin
  if W11ThemeManager <> nil then
    W11ThemeManager.RemoveClient(Self);
  inherited Destroy;
end;

procedure TW11Control.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  { child windows paint themselves: a control that copied its whole buffer over them (a list over
    its scroll bar, a field over its inner edit) made them flicker until they repainted }
  Params.Style := Params.Style or WS_CLIPCHILDREN;
  with Params.WindowClass do
    Style := Style and not (CS_HREDRAW or CS_VREDRAW);
end;

procedure TW11Control.WMEraseBkgnd(var Msg: TWMEraseBkgnd);
begin
  { Paint draws every pixel: the control's own erase is skipped. A child that asks for the ground
    under it - a transparent VCL control (a flat tool bar) through DrawThemeParentBackground, its DC
    the child's, its origin moved - gets it painted, or it keeps what its buffer held }
  if (Msg.DC <> 0) and HandleAllocated and (WindowFromDC(Msg.DC) <> Handle) then
    PaintClipped(Msg.DC, False);
  Msg.Result := 1;
end;

{ A child asks for the ground under it alone (its erase, its WM_PRINTCLIENT through
  DrawThemeParentBackground: the DC clipped to it, its origin moved), the backdrop composer paints a
  control twice, an update region is often a strip: painting the whole client area for each would
  paint dozens of times what is shown. The painter covers DC's clip box, its origin moved there. }
procedure TW11Control.PaintClipped(DC: HDC; Focus: Boolean);
var
  P: TW11Painter;
  R: TRect;
begin
  case GetClipBox(DC, R) of
    NULLREGION: Exit;
    ERROR: R := ClientRect;
  end;
  if not IntersectRect(R, R, ClientRect) then Exit;
  P := TW11Painter.Create(R.Right - R.Left, R.Bottom - R.Top);
  try
    P.SetOrigin(-R.Left, -R.Top);
    PaintTo(P);
    if Focus and FocusVisible then
      PaintFocus(P);
    { in a pass of the backdrop composer the paint goes into a standard control's DC, as its ground }
    if W11GroundPass <> gpNone then
      P.Flatten(W11GroundPassColor);
    P.Draw(DC, R.Left, R.Top);
  finally
    P.Free;
  end;
end;

procedure TW11Control.WMSize(var Msg: TWMSize);
begin
  inherited;
  { the controls in it paint this control's ground behind them, which the size changed too }
  if HandleAllocated and RedrawOnResize then
    InvalidateTree;
end;

function TW11Control.RedrawOnResize: Boolean;
begin
  Result := True;
end;

procedure TW11Control.Paint;
begin
  PaintClipped(Canvas.Handle, True);
end;

procedure TW11Control.PaintTo(P: TW11Painter);
begin
  PaintBackground(P);
  PaintSurface(P);
  PaintContent(P);
end;

function TW11Control.TextLine(var Left, Base: Integer): Boolean;
var
  P: TW11Painter;
begin
  P := TW11Painter.Create(ClientWidth, ClientHeight);
  try
    P.StartTextLine;
    PaintTo(P);
    Result := P.TextLine(Left, Base);
  finally
    P.Free;
  end;
end;

procedure TW11Control.WndProc(var Msg: TMessage);
var
  Line: PPoint;
begin
  if (Msg.Msg = W11TextLineMessage) and (W11TextLineMessage <> 0) then
  begin
    Line := PPoint(Msg.LParam);
    Msg.Result := Ord(TextLine(Line^.X, Line^.Y));
    Exit;
  end;
  inherited WndProc(Msg);
end;

procedure TW11Control.PaintBackground(P: TW11Painter);
begin
  if Parent is TW11Control then
  begin
    { the parent's ground under this control: the parent painted with its
      origin at this control's top left corner, negated }
    P.Save;
    try
      P.MoveOrigin(-Left, -Top);
      TW11Control(Parent).PaintBackground(P);
      TW11Control(Parent).PaintSurface(P);
    finally
      P.Restore;
    end;
  end
  else if (Parent is TCustomForm) and OnBackdrop then
    P.Clear(0)
  else if Parent <> nil then
    P.Clear(ColorToArgb(TWinControlAccess(Parent).Color))
  else
    P.Clear(Palette.SolidBackground);
end;

procedure TW11Control.PaintSurface(P: TW11Painter);
begin
end;

procedure TW11Control.PaintContent(P: TW11Painter);
begin
end;

procedure TW11Control.PaintFocus(P: TW11Painter);
begin
  W11DrawFocus(P, FocusRect, CornerRadius, Palette^, Dpi);
end;

function TW11Control.FocusRect: TRect;
begin
  Result := ClientRect;
end;

function TW11Control.CornerRadius: Single;
begin
  Result := ScaleF(4);
end;

function TW11Control.FocusVisible: Boolean;
begin
  Result := FShowFocus and Focused and not (csDesigning in ComponentState);
end;

function TW11Control.PartAt(X, Y: Integer): Integer;
begin
  if PtInRect(ClientRect, Point(X, Y)) then
    Result := W11BodyPart
  else
    Result := W11NoPart;
end;

function TW11Control.PartState(Part: Integer): TW11State;
begin
  if not Enabled then
    Result := wsDisabled
  else if (FPressedPart = Part) and (FHotPart = Part) then
    Result := wsPressed
  else if (FHotPart = Part) and ((FPressedPart = W11NoPart) or (FPressedPart = Part)) then
    Result := wsHover
  else
    Result := wsRest;
end;

function TW11Control.BodyState: TW11State;
begin
  Result := PartState(W11BodyPart);
end;

procedure TW11Control.PartClick(Part: Integer);
begin
  if Part = W11BodyPart then
    Click;
end;

procedure TW11Control.HotPartChanged(OldPart, NewPart: Integer);
begin
  Invalidate;
end;

procedure TW11Control.SetHotPart(Value: Integer);
var
  Old: Integer;
begin
  if Value = FHotPart then Exit;
  Old := FHotPart;
  FHotPart := Value;
  HotPartChanged(Old, Value);
end;

procedure TW11Control.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and Enabled then
  begin
    if TabStop and CanFocus and not Focused and not (csDesigning in ComponentState) then
    begin
      FMouseFocusing := True;
      try
        SetFocus;
      finally
        FMouseFocusing := False;
      end;
    end;
    FShowFocus := False;
    FPressedPart := PartAt(X, Y);
    SetHotPart(FPressedPart);
    Invalidate;
  end;
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure TW11Control.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  if Enabled then
    SetHotPart(PartAt(X, Y));
  inherited MouseMove(Shift, X, Y);
end;

procedure TW11Control.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Part: Integer;
begin
  if (Button = mbLeft) and (FPressedPart <> W11NoPart) then
  begin
    Part := FPressedPart;
    FPressedPart := W11NoPart;
    Invalidate;
    if Enabled and (PartAt(X, Y) = Part) then
      PartClick(Part);
  end;
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TW11Control.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if not FShowFocus then
  begin
    FShowFocus := True;
    Invalidate;
  end;
  inherited KeyDown(Key, Shift);
end;

procedure TW11Control.CMMouseLeave(var Msg: TMessage);
begin
  inherited;
  SetHotPart(W11NoPart);
end;

procedure TW11Control.WMSetFocus(var Msg: TWMSetFocus);
begin
  inherited;
  { the focus visual for focus that came from the keyboard (Tab, an accelerator), as in WinUI }
  FShowFocus := not FMouseFocusing and ((GetKeyState(VK_TAB) < 0) or (GetKeyState(VK_MENU) < 0));
  Invalidate;
end;

procedure TW11Control.WMKillFocus(var Msg: TWMKillFocus);
begin
  inherited;
  FPressedPart := W11NoPart;
  Invalidate;
end;

procedure TW11Control.CMEnabledChanged(var Msg: TMessage);
begin
  inherited;
  InvalidateTree;
end;

procedure TW11Control.CMTextChanged(var Msg: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TW11Control.CMFontChanged(var Msg: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TW11Control.CMW11ThemeChanged(var Msg: TMessage);
begin
  ThemeChanged(Msg.WParam <> 0);
end;

procedure TW11Control.ThemeChanged(ModeChanged: Boolean);
begin
  Invalidate;
end;

function TW11Control.Palette: PW11Palette;
begin
  Result := W11ThemeManager.Palette;
end;

function TW11Control.Dpi: Integer;
begin
  Result := GetControlDpi(Self);
end;

function TW11Control.Scale(Value: Integer): Integer;
begin
  Result := MulDiv(Value, Dpi, 96);
end;

function TW11Control.ScaleF(Value: Single): Single;
begin
  Result := Value * Dpi / 96;
end;

{$IFDEF UNICODE}
procedure TW11Control.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited ChangeScale(M, D, isDpiChange);
  if M <> D then
    ScaleMetrics(M, D);
end;
{$ELSE}
procedure TW11Control.ChangeScale(M, D: Integer);
begin
  inherited ChangeScale(M, D);
  if M <> D then
    ScaleMetrics(M, D);
end;
{$ENDIF}

procedure TW11Control.ScaleMetrics(M, D: Integer);
begin
end;

function TW11Control.TextFont(Style: TW11TextStyle): TW11FontSpec;
begin
  Result := W11TextStyleFont(Style, Dpi);
  if not FSystemFont then
  begin
    Result.Name := Font.Name;
    Result.Height := MulDiv(Abs(Font.Height), W11TextStyleSize(Style), W11TextStyleSize(txBody));
    if fsBold in Font.Style then
      Result.Weight := FW_BOLD;
    Result.Italic := fsItalic in Font.Style;
  end;
end;

function TW11Control.CaptionW: WideString;
begin
  Result := W11Wide(Text);
end;

function TW11Control.OnBackdrop: Boolean;
var
  Form: TCustomForm;
begin
  Form := GetParentForm(Self);
  Result := (Form <> nil) and Form.HandleAllocated and
    (Form.Perform(CM_W11QUERYBACKDROP, 0, 0) and W11BackdropClient <> 0);
end;

function TW11Control.ShowsParentSurface: Boolean;
begin
  Result := False;
end;

procedure TW11Control.Invalidate;
var
  I: Integer;
begin
  inherited Invalidate;
  for I := 0 to ControlCount - 1 do
    if (Controls[I] is TW11Control) and Controls[I].Visible and TW11Control(Controls[I]).ShowsParentSurface then
      Controls[I].Invalidate;
end;

procedure TW11Control.InvalidateTree;
var
  I: Integer;
begin
  Invalidate;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TW11Control then
      TW11Control(Controls[I]).InvalidateTree;
end;

function TW11Control.GroundColorAt(X, Y: Integer): TW11Color;
var
  P: TW11Painter;
begin
  P := TW11Painter.Create(1, 1);
  try
    P.SetOrigin(-X, -Y);
    PaintBackground(P);
    PaintSurface(P);
    Result := ArgbOverPremultiplied(P.Pixel(0, 0), Palette.SolidBackground);
  finally
    P.Free;
  end;
end;

procedure TW11Control.SetSystemFont(Value: Boolean);
begin
  if Value = FSystemFont then Exit;
  FSystemFont := Value;
  Invalidate;
end;

{ ---- TW11HeaderedControl ---- }

procedure TW11HeaderedControl.SetHeader(const Value: string);
begin
  if Value = FHeader then Exit;
  FHeader := Value;
  HeaderChanged;
end;

procedure TW11HeaderedControl.HeaderChanged;
begin
  Invalidate;
end;

function W11HeaderHeight(Control: TW11Control; const Header: string): Integer;
begin
  if Header = '' then
    Result := 0
  else
    Result := W11TextExtent(W11Wide(Header), Control.TextFont(txBody)).cy + Control.Scale(8);
end;

procedure W11PaintHeader(Control: TW11Control; P: TW11Painter; const Header: string; State: TW11State);
begin
  if Header <> '' then
    P.Text(W11Wide(Header), Rect(0, 0, Control.ClientWidth, W11HeaderHeight(Control, Header) - Control.Scale(8)),
      Control.TextFont(txBody), W11TextColor(Control.Palette^, State), whLeft, wvTop, [wtEllipsis, wtAside]);
end;

function TW11HeaderedControl.FieldRect: TRect;
begin
  Result := ClientRect;
  Inc(Result.Top, W11HeaderHeight(Self, FHeader));
end;

function TW11HeaderedControl.FieldState: TW11State;
begin
  if Enabled then Result := wsRest else Result := wsDisabled;
end;

procedure TW11HeaderedControl.PaintHeader(P: TW11Painter);
begin
  W11PaintHeader(Self, P, FHeader, FieldState);
end;

procedure TW11HeaderedControl.PaintContent(P: TW11Painter);
begin
  PaintHeader(P);
end;

{ ---- TW11ContentLoan ---- }

destructor TW11ContentLoan.Destroy;
begin
  GiveBack;
  inherited Destroy;
end;

procedure TW11ContentLoan.Lend(AControl: TControl; Host: TWinControl);
begin
  GiveBack;
  if AControl = nil then Exit;
  FControl := AControl;
  FParent := AControl.Parent;
  FBounds := AControl.BoundsRect;
  FVisible := AControl.Visible;
  AControl.Parent := Host;
  AControl.Visible := True;
  FLent := True;
end;

procedure TW11ContentLoan.GiveBack;
begin
  if not FLent then Exit;
  FLent := False;
  FControl.Visible := FVisible;
  FControl.Parent := FParent;
  FControl.BoundsRect := FBounds;
  FControl := nil;
end;

{ ---- TW11OwnedForm ---- }

constructor TW11OwnedForm.CreateOwned(AOwnerForm: TCustomForm);
begin
  CreateNew(nil);
  FOwnerForm := AOwnerForm;
  BorderStyle := bsNone;
  Position := poDesigned;
  KeyPreview := True;
end;

procedure TW11OwnedForm.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if FOwnerForm <> nil then
    Params.WndParent := FOwnerForm.Handle;
  Params.WindowClass.Style := Params.WindowClass.Style or CS_DROPSHADOW;
end;

procedure TW11OwnedForm.CreateWnd;
begin
  inherited CreateWnd;
  SetWindowCornerPreference(Handle, DWMWCP_ROUND);
end;

{ ---- TW11PopupWindow ---- }

constructor TW11PopupWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  { the flyout captures the mouse itself for as long as it is open }
  ControlStyle := ControlStyle - [csCaptureMouse];
  Visible := False;
  TabStop := False;
  FCaptureMouse := True;
end;

procedure TW11PopupWindow.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := WS_POPUP;
  Params.ExStyle := WS_EX_TOOLWINDOW or WS_EX_TOPMOST or WS_EX_NOACTIVATE;
  Params.WindowClass.Style := Params.WindowClass.Style or CS_DROPSHADOW;
end;

procedure TW11PopupWindow.CreateWnd;
begin
  inherited CreateWnd;
  { WS_POPUP without WS_CHILD: the form the VCL's Parent names owns the pop-up. It is never given to
    the desktop with SetParent, which activates the hidden window and takes the focus from the field
    that drops it }
  SetWindowCornerPreference(Handle, DWMWCP_ROUND);
end;

procedure TW11PopupWindow.WMMouseActivate(var Msg: TWMMouseActivate);
begin
  Msg.Result := MA_NOACTIVATE;
end;

procedure TW11PopupWindow.WMCaptureChanged(var Msg: TMessage);
begin
  inherited;
  if FOpen and FCaptureMouse and (HWND(Msg.LParam) <> Handle) then
    CloseUp;
end;

procedure TW11PopupWindow.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if FCaptureMouse and not PtInRect(ClientRect, Point(X, Y)) then
  begin
    CloseUp;
    Exit;
  end;
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure TW11PopupWindow.PaintBackground(P: TW11Painter);
begin
  P.Clear(Palette.Flyout);
end;

procedure TW11PopupWindow.PaintSurface(P: TW11Painter);
begin
  P.StrokeRoundRect(ClientRect, CornerRadius, 1, Palette.FlyoutStroke);
end;

function TW11PopupWindow.CornerRadius: Single;
begin
  Result := ScaleF(8);
end;

procedure TW11PopupWindow.ShowAt(X, Y, W, H: Integer);
begin
  if (Parent = nil) and (Owner is TControl) then
    Parent := GetParentForm(TControl(Owner));
  HandleNeeded;
  SetWindowPos(Handle, HWND_TOPMOST, X, Y, W, H, SWP_NOACTIVATE or SWP_SHOWWINDOW);
  FOpen := True;
  Invalidate;
  if FCaptureMouse then
    SetCapture(Handle);
end;

procedure TW11PopupWindow.DropDown(const Anchor: TRect; W, H: Integer);
var
  Pos: TPoint;
begin
  Pos := DropDownListPos(Anchor, Anchor.Left, W, H);
  ShowAt(Pos.X, Pos.Y, W, H);
end;

procedure TW11PopupWindow.CloseUp;
begin
  if not FOpen then Exit;
  FOpen := False;
  if GetCapture = Handle then
    ReleaseCapture;
  ShowWindow(Handle, SW_HIDE);
  DoClose;
end;

procedure TW11PopupWindow.DoClose;
begin
  if Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TW11PopupWindow.WndProc(var Msg: TMessage);
var
  Wnd: HWND;
  Target: TWinControl;
begin
  { IsKeyMsg sends CN_BASE + the message for every keyboard message }
  if (Msg.Msg >= CN_BASE + WM_KEYFIRST) and (Msg.Msg <= CN_BASE + WM_KEYLAST) then
  begin
    { the nearest VCL control of the focus, as IsKeyMsg finds it without a capture }
    Wnd := GetFocus;
    Target := nil;
    while (Wnd <> 0) and (Target = nil) do
    begin
      Target := FindControl(Wnd);
      if Target = nil then
        Wnd := GetParent(Wnd);
    end;
    if (Target <> nil) and (Target <> Self) then
    begin
      Msg.Result := Target.Perform(Msg.Msg, Msg.WParam, Msg.LParam);
      Exit;
    end;
  end;
  inherited WndProc(Msg);
end;

initialization
  W11TextLineMessage := RegisterWindowMessage('D6Studio.TextLine');

finalization
  FreeWindowHooks;
  FreeAndNil(Ticker);
end.
