{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Forms;

{ D6 Studio's Forms for Android programs: a form is a view the Activity shows, the designed form scaled as one picture
  - the form and its controls, their fonts, frames and marks - so that its designed width is always the window's,
  larger or smaller than the design; its client area at least as tall as the window (Align and Anchors use the spare
  height) and, with AutoScroll as on Windows, large enough for every control, a taller form scrolling; laid out and scaled again whenever Android sizes the window (a turn, a fold). Its
  OnPaint draws on its Canvas under its controls. Its components come from its .dfm: the compiler gives the form's
  class a _DfmLoad method that makes them, which the constructor calls; then OnCreate. Application.CreateForm makes a
  form and shows the first one.
  Forms shown are stacked: a form fills the screen over the one before it, a dialog form (BorderStyle bsDialog) floats
  over it in a window of its own at the main form's scale, its caption above its client area; Back closes the top one,
  Close and Hide show the one beneath again. ShowModal runs Android's message loop again until ModalResult is set
  (ModalLoop: the loop ended by an exception a posted message raises), then OnCloseQuery and OnClose, as Delphi 7's.
  Application.Run runs the message loop so that an exception an event lets out is shown (OnException), as Delphi 7's,
  and the program goes on.
  The activity's lifecycle is the application's, as a Windows program's: OnActivate and OnDeactivate when it comes to
  the front and leaves it, OnMinimize and OnRestore when it goes to the background and comes back. The theme is the
  device's light or dark one, or the one the program asks for (System.ThemeMode): in the dark one the system colours
  are dark (Graphics' DarkColors) and so is Android's window; a switch while the program runs makes the activity again
  in the new theme - the forms, floating forms and alerts shown in it, every form's colours again - and tells
  OnSettingChange ('ImmersiveColorSet'), as Windows does. }

interface

uses
  Windows, SysUtils, Classes, Graphics, Controls, AndroidApi;

type
  TCloseAction = (caNone, caHide, caFree, caMinimize);
  TFormBorderStyle = (bsNone, bsSingle, bsSizeable, bsDialog, bsToolWindow, bsSizeToolWin);
  TBorderStyle = bsNone..bsSingle;
  TBorderIcon = (biSystemMenu, biMinimize, biMaximize, biHelp);
  TBorderIcons = set of TBorderIcon;
  TFormStyle = (fsNormal, fsMDIChild, fsMDIForm, fsStayOnTop);
  TCloseEvent = procedure(Sender: TObject; var Action: TCloseAction) of object;
  TCloseQueryEvent = procedure(Sender: TObject; var CanClose: Boolean) of object;
  TExceptionEvent = procedure(Sender: TObject; E: Exception) of object;
  TSettingChangeEvent = procedure(Sender: TObject; Flag: Integer; const Section: string; var Result: Longint) of object;
  TCustomForm = class;

  { the form's window: the keys to a focused control inside, before the keyboard's input method has them (it takes the
    keys it types) }
  TFormRoot = class(JScrollView)
  public
    Form: TCustomForm;
    function dispatchKeyEventPreIme(E: JKeyEvent): Boolean; override;
    { the form's bars kept at the window's edges (PinBars) }
    procedure onScrollChanged(L, T, OldL, OldT: Integer); override;
  end;

  { the window's size, to its form; a floating form's keys its views did not take (Back closes it) }
  TFormLayout = class(TObject, JOnGlobalLayoutListener, JDialogOnKeyListener)
  public
    Form: TCustomForm;
    procedure onGlobalLayout;
    function onKey(D: JDialogInterface; KeyCode: Integer; E: JKeyEvent): Boolean;
  end;

  { a modal loop's answer: 0 while it runs (ModalLoop, EndModal) }
  TModalState = class
  public
    Result: Integer;
  end;

  TCustomForm = class(TWinControl)
  private
    FClientWidth, FClientHeight: Integer;
    FScale: Double;
    FOnCreate, FOnShow, FOnDestroy, FOnPaint, FOnHide, FOnActivate, FOnDeactivate: TNotifyEvent;
    FOnClose: TCloseEvent;
    FOnCloseQuery: TCloseQueryEvent;
    FRoot: TFormRoot;
    FSideways: JHorizontalScrollView; // inside FRoot: a form wider than the window scrolls sideways
    FLayout: TFormLayout;
    FRootW, FRootH: Integer;        // the window's size the form was last laid out for
    FWidthNow, FHeightNow: Integer; // the client area's size there
    FBorderStyle: TFormBorderStyle;
    FBorderIcons: TBorderIcons;
    FFormStyle: TFormStyle;
    FModalResult: TModalResult;
    FModal: TModalState;            // ShowModal's loop while it runs
    FShowing: Boolean;
    FDialog: JDialog;               // a floating form's window while it shows
    FAutoScroll: Boolean;
    procedure SetClientWidth(Value: Integer);
    procedure SetClientHeight(Value: Integer);
    procedure Measure;
    procedure WindowSized;
    { the client area's size of the .dfm: ClientWidth / ClientHeight, else Width / Height }
    function DesignWidth: Integer;
    function DesignHeight: Integer;
    { AutoScroll's range, as the VCL's: across (Vert False) or down, the farthest edge of a control aligned to the left /
      top or anchored to that side alone, plus the sizes of those aligned to the right / bottom; 0 without AutoScroll }
    function AutoRange(Vert: Boolean): Integer;
    { the client area for a window WindowH form pixels tall: the designed one, at least as tall as the window and as
      large as AutoScroll's range }
    procedure SizeClient(WindowH: Integer);
    { the form's own controls aligned to its top and bottom kept at the window's edges while the rest scrolls between
      them, as FireMonkey's bars outside a scroll box }
    procedure PinBars;
    { the scale that makes the designed width W screen pixels, larger or smaller than the design; a floating form's the
      main form's (DialogScale) }
    function FitScale(W: Integer): Double;
    procedure Attach;
    procedure ShowFloating;
    procedure CloseModal;
    procedure SetModalResult(Value: TModalResult);
    procedure SetVisible(Value: Boolean);
    procedure SetBorderStyle(Value: TFormBorderStyle);
  protected
    procedure SetCaption(const Value: string); override;
    procedure UpdateView; override;
    procedure Paint; override;
    { the components of the form's .dfm made (the compiler writes it for each form) }
    procedure _DfmLoad; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ClientW: Integer; override;
    function ClientH: Integer; override;
    function Scale: Double; override;
    procedure Realign; override;
    { a dialog form shown as one: over the form beneath, in a window of its own }
    function Floating: Boolean;
    procedure Show;
    procedure Hide;
    { shown until ModalResult is set and the form lets itself close; the ModalResult }
    function ShowModal: Integer;
    { as Delphi 7's: OnCloseQuery, then OnClose's action - hidden (caHide), freed (caFree), kept (caNone); the main
      form's ends the program; a modal form's ModalResult mrCancel }
    procedure Close;
    function CloseQuery: Boolean; virtual;
    { freed once the event that asks for it is over }
    procedure Release;
    property ClientWidth: Integer read FClientWidth write SetClientWidth;
    property ClientHeight: Integer read FClientHeight write SetClientHeight;
    { the form scrolls to every control, also one beyond its client area (True, as Delphi 7's) }
    property AutoScroll: Boolean read FAutoScroll write FAutoScroll;
    property BorderStyle: TFormBorderStyle read FBorderStyle write SetBorderStyle;
    property BorderIcons: TBorderIcons read FBorderIcons write FBorderIcons;
    property FormStyle: TFormStyle read FFormStyle write FFormStyle;
    property ModalResult: TModalResult read FModalResult write SetModalResult;
    property Visible: Boolean read FShowing write SetVisible;
    property OnCreate: TNotifyEvent read FOnCreate write FOnCreate;
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
    property OnHide: TNotifyEvent read FOnHide write FOnHide;
    property OnActivate: TNotifyEvent read FOnActivate write FOnActivate;
    property OnDeactivate: TNotifyEvent read FOnDeactivate write FOnDeactivate;
    property OnClose: TCloseEvent read FOnClose write FOnClose;
    property OnCloseQuery: TCloseQueryEvent read FOnCloseQuery write FOnCloseQuery;
    property OnDestroy: TNotifyEvent read FOnDestroy write FOnDestroy;
    { the form's own drawing, under its controls, on its Canvas }
    property Canvas: TCanvas read GetCanvas;
    property OnPaint: TNotifyEvent read FOnPaint write FOnPaint;
    { its controls' keys to its OnKeyDown, OnKeyPress and OnKeyUp first }
    property KeyPreview: Boolean read FKeyPreview write FKeyPreview;
  end;

  TForm = class(TCustomForm)
  end;

  { as the VCL's: its controls in its client area - inside its border, Windows' 2 px - scrolled when they reach past it
    (AutoScroll's range, the form's: ControlsRange), in Material's outlined frame of its colour }
  TScrollBox = class(TWinControl)
  private
    FScroll: JScrollView;
    FSideways: JHorizontalScrollView;
    FContent: JFrameLayout;
    FBorderStyle: TBorderStyle;
    FAutoScroll: Boolean;
    function Border: Integer;
    procedure SetBorderStyle(Value: TBorderStyle);
    procedure PlaceContent;
  protected
    function CreateView(Ctx: JContext): JView; override;
    function ChildGroup: JViewGroup; override;
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    function ClientW: Integer; override;
    function ClientH: Integer; override;
    procedure Realign; override;
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle;
    property AutoScroll: Boolean read FAutoScroll write FAutoScroll;
  end;

  TFormClass = class of TForm;

  TApplication = class(TComponent)
  private
    FMainForm: TCustomForm;
    FTitle: string;
    FActive: Boolean;
    FHandle: LongWord;
    FOnException: TExceptionEvent;
    FOnActivate, FOnDeactivate, FOnMinimize, FOnRestore: TNotifyEvent;
    FOnSettingChange: TSettingChangeEvent;
  public
    procedure Initialize;
    procedure CreateForm(InstanceClass: TComponentClass; var Reference);
    { the message loop from now on: an exception an event lets out goes to OnException, else ShowException }
    procedure Run;
    procedure Terminate;
    procedure ProcessMessages;
    { E's message in an error box, as Delphi 7's (EAbort's: none) }
    procedure ShowException(E: Exception);
    { an alert with Text, Caption its title, Flags' buttons (MB_OK ... MB_RETRYCANCEL); the button's ID (IDOK ...) }
    function MessageBox(Text, Caption: PChar; Flags: Longint): Integer;
    property MainForm: TCustomForm read FMainForm;
    property Title: string read FTitle write FTitle;
    { Windows' HWND of the application: 0, for the calls that take one (ShellExecute) }
    property Handle: LongWord read FHandle;
    { the program is in front (between the activity's onResume and onPause) }
    property Active: Boolean read FActive;
    property OnException: TExceptionEvent read FOnException write FOnException;
    { the program comes to the front, and leaves it (another app, the home screen, the recent apps over it) }
    property OnActivate: TNotifyEvent read FOnActivate write FOnActivate;
    property OnDeactivate: TNotifyEvent read FOnDeactivate write FOnDeactivate;
    { the program goes to the background (nothing of it shows), and comes back }
    property OnMinimize: TNotifyEvent read FOnMinimize write FOnMinimize;
    property OnRestore: TNotifyEvent read FOnRestore write FOnRestore;
    { the device's theme switched between light and dark: Section 'ImmersiveColorSet', as Windows' WM_SETTINGCHANGE }
    property OnSettingChange: TSettingChangeEvent read FOnSettingChange write FOnSettingChange;
  end;

{ the form whose control C is (nil: none) }
function GetParentForm(C: TControl): TCustomForm;
{ Android's message loop run again until State.Result is set (EndModal) - the events go on meanwhile, an exception
  they let out shown as Application.Run's -; with State nil for good }
procedure ModalLoop(State: TModalState);
{ State's loop told to end with AResult once the event that ends it is over }
procedure EndModal(State: TModalState; AResult: Integer);
{ Android's alert dialog, waiting for its answer (ModalLoop): Title (none: ''), Msg, Buttons from the left - more than
  three one under the other -, Field under the message (nil: none); the index of the button chosen, Cancel's on Back
  (-1: Back does nothing) - Dialogs' MessageDlg and InputQuery, ShowException, MessageBox }
function AlertBox(const Title, Msg: string; const Buttons: array of string; Cancel: Integer; Field: JView): Integer;

var
  Application: TApplication;

implementation

type
  { a modal loop's end, or a release, once the message running now is over }
  TModalEnder = class(TObject, JRunnable)
  public
    State: TModalState;
    procedure run;
  end;

  { a form freed (Release), or closed (Back), once the message running now is over: Close's OnCloseQuery may ask in a
    box that waits, which a key's dispatch by Android must not }
  TFormRunner = class(TObject, JRunnable)
  public
    Form: TCustomForm;
    Freeing: Boolean;
    procedure run;
  end;

  { Application.Run's loop, posted: it starts once the activity is up }
  TRunner = class(TObject, JRunnable)
  public
    procedure run;
  end;

  { Classes' RunAside on the main thread: a modal loop runs the screen's messages until the method is over }
  TScreenWait = class(TAsideWait)
  private
    FState: TModalState;
  public
    constructor Create; override;
    procedure Wait; override;
    procedure Finished; override;
  end;

const
  { a floating form's window, in form pixels: its padding around the caption and the client area, its corners; its
    caption's size against the form's font }
  DialogPadding = 24;
  DialogRadius = 24;
  DialogTitleSize = 1.6;

var
  { the forms shown, the top last; the modal loops running, the innermost last; the form whose views the activity
    shows; the form that has the keys; every form; the alerts waiting for an answer }
  Shown, ModalStates, AllForms, Alerts: TList;
  { the activity is made again for a new theme: its lifecycle meanwhile is no event of the application's; the new
    one's forms take the theme's colours and OnSettingChange is told }
  Recreating, ThemePending: Boolean;
  { the activity was stopped: its start is OnRestore }
  Stopped: Boolean;
  Attached, ActiveForm: TCustomForm;
  { ends the top modal loop - Android has no other way out of a Looper.loop run again -: raised by a message the loop's
    end posts, caught by the loop, known by its identity. A Java exception, not a Pascal one: the debugger stops at the
    program's Pascal exceptions only, and this one is the runtime's }
  ModalEnd: JRuntimeException;

function GetParentForm(C: TControl): TCustomForm;
begin
  while (C <> nil) and (C.Parent <> nil) do C := C.Parent;
  if C is TCustomForm then Result := TCustomForm(C) else Result := nil;
end;

{ the error E made, an Exception (a Java one's text) }
function ErrorOf(E: JThrowable): Exception;
begin
  Result := Exception.Create(E.toString);
end;

procedure HandleError(E: Exception);
begin
  if E is EAbort then Exit;
  if Assigned(Application.FOnException) then Application.FOnException(Application, E)
  else Application.ShowException(E);
end;

procedure ModalLoop(State: TModalState);
begin
  if State <> nil then ModalStates.Add(State);
  try
    while (State = nil) or (State.Result = 0) do
      try
        JLooper.loop;
      except
        on E: Exception do HandleError(E);
        on E: JThrowable do if E <> ModalEnd then HandleError(ErrorOf(E));
      end;
  finally
    if State <> nil then ModalStates.Remove(State);
  end;
end;

procedure EndModal(State: TModalState; AResult: Integer);
var
  R: TModalEnder;
begin
  State.Result := AResult;
  R := TModalEnder.Create;
  R.State := State;
  PostRunnable(R, 0);
end;

{ the innermost loop's end now; an outer one's once the loops inside it are over }
procedure TModalEnder.run;
begin
  if (ModalStates.Count > 0) and (ModalStates.Last = State) then raise ModalEnd;
  if ModalStates.IndexOf(State) >= 0 then PostRunnable(Self, 20);
end;

procedure TFormRunner.run;
begin
  if Freeing then Form.Free else Form.Close;
end;

{ Form freed (Freeing) or closed once the message running now is over }
procedure PostForm(Form: TCustomForm; Freeing: Boolean);
var
  R: TFormRunner;
begin
  R := TFormRunner.Create;
  R.Form := Form;
  R.Freeing := Freeing;
  PostRunnable(R, 0);
end;

procedure TRunner.run;
begin
  ModalLoop(nil);
end;

constructor TScreenWait.Create;
begin
  inherited Create;
  FState := TModalState.Create;
end;

procedure TScreenWait.Wait;
begin
  ModalLoop(FState);
end;

procedure TScreenWait.Finished;
begin
  EndModal(FState, 1);
end;

{ the top form shown, and the top one that fills the screen (nil: none) }
function TopForm: TCustomForm;
begin
  if Shown.Count = 0 then Result := nil else Result := TCustomForm(Shown.Last);
end;

function TopScreen: TCustomForm;
var
  I: Integer;
begin
  Result := nil;
  for I := Shown.Count - 1 downto 0 do
    if not TCustomForm(Shown[I]).Floating then
    begin
      Result := TCustomForm(Shown[I]);
      Exit;
    end;
end;

{ the top form has the keys: OnDeactivate of the one that had them, OnActivate of it }
procedure ActivateTop;
var
  Old: TCustomForm;
begin
  if TopForm = ActiveForm then Exit;
  Old := ActiveForm;
  ActiveForm := TopForm;
  if (Old <> nil) and Assigned(Old.FOnDeactivate) then Old.FOnDeactivate(Old);
  if (ActiveForm <> nil) and Assigned(ActiveForm.FOnActivate) then ActiveForm.FOnActivate(ActiveForm);
end;

{ the scale of a floating form of the designed width W: the main form's, smaller when the window would be wider than the
  screen }
function DialogScale(W: Integer): Double;
var
  Most: Double;
begin
  if (Application.MainForm <> nil) and (Application.MainForm.Scale > 0) then Result := Application.MainForm.Scale
  else Result := 1;
  Most := AndroidActivity.getResources.getDisplayMetrics.widthPixels * 0.92 / (W + 2 * DialogPadding);
  if Result > Most then Result := Most;
end;

constructor TCustomForm.Create(AOwner: TComponent);
var
  Ctx: JContext;
  I: Integer;
begin
  inherited Create(AOwner);
  AllForms.Add(Self);
  FScale := 1;
  FAutoScroll := True;
  FBorderStyle := bsSizeable;
  FBorderIcons := [biSystemMenu, biMinimize, biMaximize];
  Ctx := AndroidActivity;
  SetView(PaintView(Ctx));
  FRoot := TFormRoot.Create(Ctx);
  FRoot.Form := Self;
  FRoot.setFitsSystemWindows(True);
  FSideways := JHorizontalScrollView.Create(Ctx);
  FRoot.addView(FSideways);
  FSideways.addView(View);
  Color := clBtnFace;
  BeginLoading;
  _DfmLoad;
  for I := 0 to ComponentCount - 1 do Components[I].Loaded;
  Loaded;
  KeepAnchors;
  Measure;
  FLayout := TFormLayout.Create;
  FLayout.Form := Self;
  FRoot.getViewTreeObserver.addOnGlobalLayoutListener(FLayout);
  if Assigned(FOnCreate) then FOnCreate(Self);
end;

destructor TCustomForm.Destroy;
begin
  if FShowing then Hide;
  if Assigned(FOnDestroy) then FOnDestroy(Self);
  AllForms.Remove(Self);
  inherited Destroy;
end;

procedure TCustomForm._DfmLoad;
begin
end;

procedure TCustomForm.Paint;
begin
  if Assigned(FOnPaint) then FOnPaint(Self);
end;

function TCustomForm.ClientW: Integer;
begin
  if FWidthNow > 0 then Result := FWidthNow else Result := DesignWidth;
end;

function TCustomForm.ClientH: Integer;
begin
  if FHeightNow > 0 then Result := FHeightNow else Result := DesignHeight;
end;

procedure TFormLayout.onGlobalLayout;
begin
  Form.WindowSized;
end;

{ the window has its size: the form scaled to its width (FitScale), its client area as tall as the window at least and
  as large as AutoScroll's range (SizeClient) - a taller one scrolls -, the controls laid out and shown again in the
  scale }
procedure TCustomForm.WindowSized;
var
  W, H: Integer;
begin
  { inside the padding of the system's bars (fitsSystemWindows) }
  W := FRoot.getWidth - FRoot.getPaddingLeft - FRoot.getPaddingRight;
  H := FRoot.getHeight - FRoot.getPaddingTop - FRoot.getPaddingBottom;
  if (W <= 0) or (H <= 0) or ((W = FRootW) and (H = FRootH)) then Exit;
  FRootW := W;
  FRootH := H;
  FScale := FitScale(W);
  SizeClient(Trunc(H / FScale));
  { wider than the window only when AutoScroll's range is: the form then scrolls sideways too }
  if FWidthNow > DesignWidth then W := Round(FWidthNow * FScale);
  View.setLayoutParams(JFrameLayoutParams.Create(W, Round(FHeightNow * FScale)));
  Realign;
  Refresh;
end;

procedure TCustomForm.SizeClient(WindowH: Integer);
var
  R: Integer;
begin
  FWidthNow := DesignWidth;
  R := AutoRange(False);
  if R > FWidthNow then FWidthNow := R;
  FHeightNow := DesignHeight;
  if WindowH > FHeightNow then FHeightNow := WindowH;
  R := AutoRange(True);
  if R > FHeightNow then FHeightNow := R;
end;

function TCustomForm.AutoRange(Vert: Boolean): Integer;
begin
  if FAutoScroll then Result := ControlsRange(Vert) else Result := 0;
end;

procedure TCustomForm.Realign;
begin
  inherited Realign;
  PinBars;
end;

{ moved by the scroll and drawn over the content: a top bar by the scroll, a bottom one up from its place at the client
  area's end to the window's bottom; in Align's order, at most half the window's height of them - a form made of
  top-aligned panels still scrolls -, the others in their places }
procedure TCustomForm.PinBars;
var
  I, Room, ScrollY, Up, H: Integer;
  A: TAlign;
  C: TControl;
  Pin: array[TAlign] of Boolean;
begin
  if Floating or (FRootH <= 0) then Exit;
  ScrollY := FRoot.getScrollY;
  Up := 1;
  Room := FRootH div 2;
  Pin[alTop] := True;
  Pin[alBottom] := True;
  for A := alTop to alBottom do
    for I := 0 to ControlCount - 1 do
    begin
      C := Controls[I];
      if (C.Align <> A) or not C.Visible or (C.View = nil) then Continue;
      H := Round(C.Height * FScale);
      if Pin[A] and (H <= Room) then
      begin
        Dec(Room, H);
        { the first is the lowest: its view's bottom, as its place rounds it (UpdateBounds), to the window's }
        if (A = alBottom) and (Up > 0) then
        begin
          Up := ScrollY + FRootH - Round(C.Top * FScale) - H;
          if Up > 0 then Up := 0;
        end;
        if A = alTop then C.View.setTranslationY(ScrollY) else C.View.setTranslationY(Up);
        C.View.bringToFront;
      end
      else
      begin
        Pin[A] := False;
        C.View.setTranslationY(0);
      end;
    end;
end;

function TCustomForm.FitScale(W: Integer): Double;
begin
  if Floating then Result := DialogScale(DesignWidth) else Result := W / DesignWidth;
  if Result <= 0 then Result := 1;
end;

function TCustomForm.Scale: Double;
begin
  Result := FScale;
end;

{ the scale until the window has its size (WindowSized): the designed width as the screen's; the form's view as large
  as its client area }
procedure TCustomForm.Measure;
var
  M: JDisplayMetrics;
begin
  M := AndroidActivity.getResources.getDisplayMetrics;
  FScale := FitScale(M.widthPixels);
  SizeClient(0);
  View.setLayoutParams(JFrameLayoutParams.Create(Round(FWidthNow * FScale), Round(FHeightNow * FScale)));
end;

function TCustomForm.DesignWidth: Integer;
begin
  if FClientWidth > 0 then Result := FClientWidth else Result := Width;
end;

function TCustomForm.DesignHeight: Integer;
begin
  if FClientHeight > 0 then Result := FClientHeight else Result := Height;
end;

procedure TCustomForm.SetClientWidth(Value: Integer);
begin
  FClientWidth := Value;
  Measure;
end;

procedure TCustomForm.SetClientHeight(Value: Integer);
begin
  FClientHeight := Value;
  Measure;
end;

procedure TCustomForm.SetBorderStyle(Value: TFormBorderStyle);
begin
  FBorderStyle := Value;
  Measure;
end;

procedure TCustomForm.SetCaption(const Value: string);
begin
  inherited SetCaption(Value);
  if Attached = Self then AndroidActivity.setTitle(Value);
end;

procedure TCustomForm.UpdateView;
begin
  inherited UpdateView;
  if View <> nil then View.setBackgroundColor(ColorToArgb(Color));
end;

function TCustomForm.Floating: Boolean;
begin
  Result := (FBorderStyle = bsDialog) and (Application.MainForm <> nil) and (Application.MainForm <> Self);
end;

{ the form's views as the activity's content: taken from an activity of before first (one Android ended or left behind) }
procedure TCustomForm.Attach;
var
  Parent: JObject;
begin
  Parent := FRoot.getParent;
  if Parent is JViewGroup then JViewGroup(Parent).removeView(FRoot);
  FRoot.setFitsSystemWindows(True);
  AndroidActivity.setContentView(FRoot);
  AndroidActivity.setTitle(Caption);
  Attached := Self;
  _SetHasContent;
end;

{ the form in a window of its own over the activity's: its caption, then its client area at the main form's scale, in its
  colour with round corners; the window not closed by a touch outside it, its Back the form's Close }
procedure TCustomForm.ShowFloating;
var
  Box: JLinearLayout;
  Title: JTextView;
  Parent: JObject;
  Pad: Integer;
begin
  Measure;
  Refresh;
  FDialog := JDialog.Create(AndroidActivity);
  FDialog.requestWindowFeature(FEATURE_NO_TITLE);
  Box := JLinearLayout.Create(AndroidActivity);
  Box.setOrientation(LINEAR_VERTICAL);
  Pad := Px(DialogPadding);
  Box.setPadding(Pad, Pad, Pad, Pad);
  Title := JTextView.Create(AndroidActivity);
  ApplyFont(Title);
  Title.setTextSize(COMPLEX_UNIT_PX, Font.Size * 96 / 72 * Scale * DialogTitleSize);
  Title.setText(Caption);
  Title.setPadding(0, 0, 0, Pad * 2 div 3);
  Box.addView(Title);
  Parent := FRoot.getParent;
  if Parent is JViewGroup then JViewGroup(Parent).removeView(FRoot);
  FRoot.setFitsSystemWindows(False);
  Box.addView(FRoot);
  FDialog.setContentView(Box);
  FDialog.setCancelable(False);
  FDialog.setCanceledOnTouchOutside(False);
  FDialog.setOnKeyListener(FLayout);
  FDialog.show;
  FDialog.getWindow.setBackgroundDrawable(RoundBox(Self, ColorToArgb(Color), 0, 0, DialogRadius));
  FDialog.getWindow.setLayout(Round((DesignWidth + 2 * DialogPadding) * FScale), WRAP_CONTENT);
end;

{ Back closes the floating form; its other keys, which no control of it had, are its own }
function TFormLayout.onKey(D: JDialogInterface; KeyCode: Integer; E: JKeyEvent): Boolean;
begin
  if KeyCode = KEYCODE_BACK then
  begin
    if E.getAction = 1 then PostForm(Form, False);
    Result := True;
  end
  else
    Result := Form.KeyEvent(E);
end;

procedure TCustomForm.Show;
begin
  Shown.Remove(Self);
  Shown.Add(Self);
  if Floating then
  begin
    if FDialog = nil then ShowFloating;
  end
  else if Attached <> Self then
    Attach;
  if not FShowing then
  begin
    FShowing := True;
    if Assigned(FOnShow) then FOnShow(Self);
  end;
  ActivateTop;
end;

procedure TCustomForm.Hide;
var
  F: TCustomForm;
begin
  if not FShowing then Exit;
  FShowing := False;
  Shown.Remove(Self);
  if FDialog <> nil then
  begin
    FDialog.dismiss;
    FDialog := nil;
  end
  else if Attached = Self then
  begin
    F := TopScreen;
    if F <> nil then F.Attach;
  end;
  if Assigned(FOnHide) then FOnHide(Self);
  ActivateTop;
end;

procedure TCustomForm.SetVisible(Value: Boolean);
begin
  if Value then Show else Hide;
end;

function TCustomForm.CloseQuery: Boolean;
begin
  Result := True;
  if Assigned(FOnCloseQuery) then FOnCloseQuery(Self, Result);
end;

procedure TCustomForm.Close;
var
  Action: TCloseAction;
begin
  if FModal <> nil then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  if not CloseQuery then Exit;
  Action := caHide;
  if Assigned(FOnClose) then FOnClose(Self, Action);
  if Action = caNone then Exit;
  if Application.MainForm = Self then Application.Terminate
  else if Action = caFree then Release
  else Hide;
end;

procedure TCustomForm.Release;
begin
  Hide;
  PostForm(Self, True);
end;

procedure TCustomForm.SetModalResult(Value: TModalResult);
begin
  FModalResult := Value;
  if (FModal <> nil) and (Value <> 0) then EndModal(FModal, Value);
end;

{ ModalResult set: OnCloseQuery, then OnClose - caNone keeps the form shown, caFree frees it after ShowModal }
procedure TCustomForm.CloseModal;
var
  Action: TCloseAction;
begin
  Action := caNone;
  if CloseQuery then
  begin
    Action := caHide;
    if Assigned(FOnClose) then FOnClose(Self, Action);
  end;
  if Action = caNone then FModalResult := 0
  else if Action = caFree then Release;
end;

function TCustomForm.ShowModal: Integer;
begin
  if FShowing or (FModal <> nil) then raise EInvalidOperation.Create('Cannot make a visible window modal');
  FModalResult := 0;
  FModal := TModalState.Create;
  try
    Show;
    repeat
      ModalLoop(FModal);
      CloseModal;
      FModal.Result := FModalResult;
    until FModalResult <> 0;
    Result := FModalResult;
  finally
    FModal := nil;
    Hide;
  end;
end;

{ a new activity of the running program: its forms in it, as they were - no OnShow, as a Windows program's forms
  switched to; a floating form's window made again in it }

{ a key of the device's keyboard to form F's control that has the focus in its window, else to F }
function KeyToForm(F: TCustomForm; E: JKeyEvent): Boolean;
var
  V: JView;
  C: TControl;
begin
  Result := False;
  if F = nil then Exit;
  if F.FDialog <> nil then V := F.FDialog.getCurrentFocus else V := AndroidActivity.getCurrentFocus;
  C := nil;
  if V <> nil then C := F.FindView(V);
  if C = nil then C := F;
  Result := C.KeyEvent(E);
end;

function TFormRoot.dispatchKeyEventPreIme(E: JKeyEvent): Boolean;
begin
  Result := KeyToForm(Form, E) or inherited dispatchKeyEventPreIme(E);
end;

procedure TFormRoot.onScrollChanged(L, T, OldL, OldT: Integer);
begin
  inherited onScrollChanged(L, T, OldL, OldT);
  if Form <> nil then Form.PinBars;
end;

{ the Activity's keys: Back closes the top form that fills the screen (the main form's Close ends the program); with a
  view focused the form's window had the other keys first (TFormRoot), else they are the form's }
function FormKeyEvent(E: JObject): Boolean;
var
  K: JKeyEvent;
begin
  K := JKeyEvent(E);
  if K.getKeyCode = KEYCODE_BACK then
  begin
    if (K.getAction = 1) and (TopScreen <> nil) then PostForm(TopScreen, False);
    Result := TopScreen <> nil;
    Exit;
  end;
  Result := (AndroidActivity.getCurrentFocus = nil) and KeyToForm(TopScreen, K);
end;

type
  TAlertButtons = array of string;

  { an alert's answer: a button of its own (Which: DIALOG_BUTTON_*), a button of its list (Index), Back; what it shows,
    so that a new activity shows it again }
  TAlertAnswer = class(TObject, JDialogOnClickListener, JDialogOnKeyListener)
  public
    State: TModalState;
    Count, Cancel: Integer;
    Dialog: JAlertDialog;
    Title, Msg: string;
    Buttons: TAlertButtons;
    Field: JView;
    { the alert's dialog made in the activity there is now, and shown }
    procedure Show;
    procedure Answer(Index: Integer);
    procedure onClick(D: JDialogInterface; Which: Integer);
    function onKey(D: JDialogInterface; KeyCode: Integer; E: JKeyEvent): Boolean;
  end;

  TAlertButton = class(TObject, JOnClickListener)
  public
    Owner: TAlertAnswer;
    Index: Integer;
    procedure onClick(V: JView);
  end;

procedure TAlertAnswer.Answer(Index: Integer);
begin
  if Dialog <> nil then Dialog.dismiss;
  EndModal(State, Index + 1);
end;

{ Android's buttons from the right: positive, negative, neutral - the alert's last three from the left }
procedure TAlertAnswer.onClick(D: JDialogInterface; Which: Integer);
begin
  case Which of
    DIALOG_BUTTON_POSITIVE: Answer(Count - 1);
    DIALOG_BUTTON_NEGATIVE: Answer(Count - 2);
    DIALOG_BUTTON_NEUTRAL: Answer(Count - 3);
  end;
end;

function TAlertAnswer.onKey(D: JDialogInterface; KeyCode: Integer; E: JKeyEvent): Boolean;
begin
  Result := KeyCode = KEYCODE_BACK;
  if Result and (E.getAction = 1) and (Cancel >= 0) then Answer(Cancel);
end;

procedure TAlertButton.onClick(V: JView);
begin
  Owner.Answer(Index);
end;

procedure TAlertAnswer.Show;
var
  A: TAlertAnswer;
  B: JAlertDialogBuilder;
  Box: JLinearLayout;
  Text: JTextView;
  Btn: TAlertButton;
  I, Pad: Integer;
  Density: Single;
  Parent: JObject;
begin
  A := Self;
  B := JAlertDialogBuilder.Create(AndroidActivity);
  if Title <> '' then B.setTitle(Title);
  Density := AndroidActivity.getResources.getDisplayMetrics.density;
  Pad := Round(24 * Density);
  if Length(Buttons) <= 3 then
  begin
    if Msg <> '' then B.setMessage(Msg);
    if Length(Buttons) >= 1 then B.setPositiveButton(Buttons[High(Buttons)], A);
    if Length(Buttons) >= 2 then B.setNegativeButton(Buttons[High(Buttons) - 1], A);
    if Length(Buttons) = 3 then B.setNeutralButton(Buttons[0], A);
    Box := nil;
  end
  else
  begin
    { more buttons than Android's three: the message, then the buttons one under the other }
    Box := JLinearLayout.Create(AndroidActivity);
    Box.setOrientation(LINEAR_VERTICAL);
    Box.setPadding(Pad, Pad div 2, Pad, 0);
    Text := JTextView.Create(AndroidActivity);
    Text.setText(Msg);
    Text.setPadding(0, 0, 0, Pad div 2);
    Box.addView(Text);
    for I := 0 to High(Buttons) do
    begin
      Text := JButton.Create(AndroidActivity);
      Text.setText(Buttons[I]);
      Text.setTextColor(ThemeColor(trPrimary));
      Text.setBackground(Pressable(nil, Faded(ThemeColor(trPrimary), 12)));
      Btn := TAlertButton.Create;
      Btn.Owner := A;
      Btn.Index := I;
      Text.setOnClickListener(Btn);
      Box.addView(Text);
    end;
    B.setView(Box);
  end;
  if Field <> nil then
  begin
    Parent := Field.getParent;
    if Parent is JViewGroup then JViewGroup(Parent).removeView(Field);
    Box := JLinearLayout.Create(AndroidActivity);
    Box.setPadding(Pad, 0, Pad, 0);
    Box.addView(Field);
    B.setView(Box);
  end;
  B.setCancelable(False);
  B.setOnKeyListener(A);
  A.Dialog := B.show;
  if Field <> nil then A.Dialog.getWindow.setSoftInputMode(SOFT_INPUT_STATE_VISIBLE);
end;

function AlertBox(const Title, Msg: string; const Buttons: array of string; Cancel: Integer; Field: JView): Integer;
var
  A: TAlertAnswer;
  I: Integer;
begin
  A := TAlertAnswer.Create;
  A.State := TModalState.Create;
  A.Title := Title;
  A.Msg := Msg;
  SetLength(A.Buttons, Length(Buttons));
  for I := 0 to High(Buttons) do A.Buttons[I] := Buttons[I];
  A.Count := Length(Buttons);
  A.Cancel := Cancel;
  A.Field := Field;
  A.Show;
  Alerts.Add(A);
  try
    ModalLoop(A.State);
  finally
    Alerts.Remove(A);
  end;
  Result := A.State.Result - 1;
end;

{ the program's theme is dark: the one it asks for, else the device's }
function DarkNow: Boolean;
begin
  case ThemeMode of
    1: Result := False;
    2: Result := True;
  else
    Result := AndroidActivity.getResources.getConfiguration.uiMode and UI_MODE_NIGHT_MASK = UI_MODE_NIGHT_YES;
  end;
end;

{ the activity's theme and the system colours by DarkNow: Android's dark theme for its window, title bar, dialogs and
  menus (before the activity's content is set); the light one is the activity's own }
procedure ApplyTheme;
var
  Id: Integer;
begin
  DarkColors := DarkNow;
  ThemeChanged;
  if not DarkColors then Exit;
  Id := AndroidActivity.getResources.getIdentifier('Theme.DeviceDefault', 'style', 'android');
  if Id <> 0 then AndroidActivity.setTheme(Id);
end;

{ C's colours again, those of its controls: their views' look (Refresh) and their drawing }
procedure Recolour(C: TControl);
var
  I: Integer;
begin
  if C is TWinControl then
    for I := 0 to TWinControl(C).ControlCount - 1 do Recolour(TWinControl(C).Controls[I]);
  C.Invalidate;
end;

{ a new activity of the program that runs (Android's, or the theme's): its theme, then the forms shown, their floating
  windows and the alerts waiting in it; after a new theme every form's colours and OnSettingChange }
procedure ShowAgain;
var
  I: Integer;
  F: TCustomForm;
  R: Longint;
begin
  ApplyTheme;
  if ThemePending then
    for I := 0 to AllForms.Count - 1 do
    begin
      F := TCustomForm(AllForms[I]);
      F.Refresh;
      Recolour(F);
    end;
  F := TopScreen;
  if F <> nil then F.Attach;
  for I := 0 to Shown.Count - 1 do
  begin
    F := TCustomForm(Shown[I]);
    if F.FDialog <> nil then F.ShowFloating;
  end;
  for I := 0 to Alerts.Count - 1 do TAlertAnswer(Alerts[I]).Show;
  if not ThemePending then Exit;
  ThemePending := False;
  R := 0;
  if Assigned(Application.FOnSettingChange) then Application.FOnSettingChange(Application, 0, 'ImmersiveColorSet', R);
end;

{ the theme the device has now is not the program's: the dialogs of this activity closed (the new one shows them
  again), the activity made again }
procedure ThemeSwitched;
var
  I: Integer;
  F: TCustomForm;
begin
  if DarkNow = DarkColors then Exit;
  for I := 0 to Alerts.Count - 1 do
    if TAlertAnswer(Alerts[I]).Dialog <> nil then TAlertAnswer(Alerts[I]).Dialog.dismiss;
  for I := 0 to Shown.Count - 1 do
  begin
    F := TCustomForm(Shown[I]);
    if F.FDialog <> nil then F.FDialog.dismiss;
  end;
  Recreating := True;
  ThemePending := True;
  AndroidActivity.recreate;
end;

{ the activity's lifecycle as the application's events; none while it is made again for a theme }
procedure ActivityEvent(Event: Integer);
var
  E: TNotifyEvent;
begin
  E := nil;
  case Event of
    ActivityStart:
      if Stopped and not Recreating then
      begin
        Stopped := False;
        E := Application.FOnRestore;
      end;
    ActivityResume:
      if Recreating then Recreating := False
      else
      begin
        Application.FActive := True;
        E := Application.FOnActivate;
      end;
    ActivityPause:
      if not Recreating then
      begin
        Application.FActive := False;
        E := Application.FOnDeactivate;
      end;
    ActivityStop:
      if not Recreating then
      begin
        Stopped := True;
        E := Application.FOnMinimize;
      end;
    ActivityConfigChanged:
      if not Recreating then ThemeSwitched;
  end;
  if not Assigned(E) then Exit;
  try
    E(Application);
  except
    on X: Exception do HandleError(X);
  end;
end;

{ ---- TScrollBox ---- }

constructor TScrollBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 185;
  Height := 41;
  FBorderStyle := bsSingle;
  FAutoScroll := True;
end;

function TScrollBox.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  FScroll := JScrollView.Create(Ctx);
  FSideways := JHorizontalScrollView.Create(Ctx);
  FContent := JFrameLayout.Create(Ctx);
  FSideways.addView(FContent);
  FScroll.addView(FSideways);
  F.addView(FScroll);
  Result := F;
end;

function TScrollBox.ChildGroup: JViewGroup;
begin
  Result := FContent;
end;

function TScrollBox.Border: Integer;
begin
  if FBorderStyle = bsSingle then Result := 2 else Result := 0;
end;

function TScrollBox.ClientW: Integer;
begin
  Result := Width - 2 * Border;
end;

function TScrollBox.ClientH: Integer;
begin
  Result := Height - 2 * Border;
end;

procedure TScrollBox.SetBorderStyle(Value: TBorderStyle);
begin
  FBorderStyle := Value;
  UpdateView;
  Realign;
end;

{ the scrolled views inside the border, the content as large as the client area and AutoScroll's range }
procedure TScrollBox.PlaceContent;
var
  W, H, R: Integer;
begin
  if FScroll = nil then Exit;
  FScroll.setLayoutParams(LayoutAt(Px(Border), Px(Border), Px(ClientW), Px(ClientH)));
  W := ClientW;
  H := ClientH;
  if FAutoScroll then
  begin
    R := ControlsRange(False);
    if R > W then W := R;
    R := ControlsRange(True);
    if R > H then H := R;
  end;
  FContent.setLayoutParams(JFrameLayoutParams.Create(Px(W), Px(H)));
end;

procedure TScrollBox.UpdateView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  if FBorderStyle = bsSingle then
    View.setBackground(RoundBox(Self, ColorToArgb(Color), ThemeColor(trOutline), 1, FieldRadius))
  else
    View.setBackgroundColor(ColorToArgb(Color));
  PlaceContent;
end;

procedure TScrollBox.Realign;
begin
  inherited Realign;
  PlaceContent;
end;

procedure TApplication.Initialize;
begin
end;

procedure TApplication.CreateForm(InstanceClass: TComponentClass; var Reference);
var
  Inst: TComponent;
begin
  Inst := TComponent(JClass(InstanceClass).newInstance);
  TComponent(Reference) := Inst;
  Inst.Create(Self);
  if (FMainForm = nil) and (Inst is TCustomForm) then
  begin
    FMainForm := TCustomForm(Inst);
    FMainForm.Show;
  end;
end;

procedure TApplication.Run;
begin
  PostRunnable(TRunner.Create, 0);
end;

procedure TApplication.Terminate;
begin
  AndroidActivity.finish;
end;

procedure TApplication.ProcessMessages;
begin
end;

procedure TApplication.ShowException(E: Exception);
var
  Msg: string;
begin
  Msg := E.Message;
  if (Msg <> '') and (Msg[Length(Msg)] > '.') then Msg := Msg + '.';
  AlertBox(FTitle, Msg, ['OK'], 0, nil);
end;

function TApplication.MessageBox(Text, Caption: PChar; Flags: Longint): Integer;
const
  { MB_OK .. MB_RETRYCANCEL: the buttons' results from the left, the one of Back }
  Results: array[0..5, 0..2] of Integer = ((IDOK, 0, 0), (IDOK, IDCANCEL, 0), (IDABORT, IDRETRY, IDIGNORE),
    (IDYES, IDNO, IDCANCEL), (IDYES, IDNO, 0), (IDRETRY, IDCANCEL, 0));
  Captions: array[1..7] of string = ('OK', 'Cancel', 'Abort', 'Retry', 'Ignore', 'Yes', 'No');
var
  Kind, I, N, Cancel: Integer;
  Buttons: array of string;
begin
  Kind := Flags and 7;
  if Kind > 5 then Kind := 0;
  N := 0;
  while (N < 3) and (Results[Kind, N] <> 0) do Inc(N);
  SetLength(Buttons, N);
  Cancel := -1;
  for I := 0 to N - 1 do
  begin
    Buttons[I] := Captions[Results[Kind, I]];
    if Results[Kind, I] = IDCANCEL then Cancel := I;
  end;
  if (Cancel < 0) and (N = 1) then Cancel := 0;
  I := AlertBox(StrPas(Caption), StrPas(Text), Buttons, Cancel, nil);
  if I < 0 then Result := IDCANCEL else Result := Results[Kind, I];
end;

initialization
  Application := TApplication.Create(nil);
  Shown := TList.Create;
  ModalStates := TList.Create;
  ModalEnd := JRuntimeException.Create('modal end');
  AllForms := TList.Create;
  Alerts := TList.Create;
  ReattachHook := ShowAgain;
  KeyEventHook := FormKeyEvent;
  ActivityEventHook := ActivityEvent;
  AsideWaitClass := TScreenWait;
  ApplyTheme;
end.
