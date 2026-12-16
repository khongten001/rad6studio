{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdUI;

{ D6 Studio - appearance core.
  The IDE is drawn with the visual styles of Windows and nothing else:
  the parts the VCL does not draw are painted here through the theme API. Everything is
  expressed in system colours and system/dialog metrics. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ComCtrls, Menus,
  UxTheme, Themes, CommCtrl, ImgList;

type
  TUIButtonState = (bsNormal, bsHot, bsDown, bsChecked, bsDisabled);
  { where a strip of tabs lies next to its view: below it, above it, to its left, to its right }
  TUITabSide = (tsBottom, tsTop, tsLeft, tsRight);
  { edges of a rectangle, named as those sides }
  TUIEdges = set of TUITabSide;
  { glyphs of the Object Inspector's value buttons }
  TUIGlyph = (ugDropArrow,      // the open tree item's chevron (UIDrawTreeGlyph): value list button
              ugEllipsis);      // three 2 x 2 dots, 2 px apart: dialog button
  { where a scroll arrow points (UIDrawArrow) }
  TUIArrowDir = (uaLeft, uaUp, uaRight, uaDown);

var
  UIFont: TFont;          // UI text
  { The user's choice (Environment Options | Appearance, [UI] FontName / FontSize); set before
    InitAppearance. '' and 0 mean the message font of the system (Segoe UI 9). }
  UIFontOverride: string;
  UIFontSizeOverride: Integer;

{ --- start-up ------------------------------------------------------------------------------- }

{ False when this Windows cannot draw the IDE: a version without visual styles (before Windows
  XP), or visual styles that are turned off. Reason says which; the program must not start. }
function UIThemesAvailable(var Reason: string): Boolean;
procedure InitAppearance;                   // call once, before the first window is created
procedure UIApplyFont(AFont: TFont); overload;
procedure UIApplyFont(AForm: TCustomForm); overload;
{ Environment Options | Preferences | User interface | Fixed-size font ([UI] DebugFontName /
  DebugFontSize) into F - the font of the debugger's views and of text that keeps its columns: by
  default the system's monospace font (Consolas, before Vista Courier New) at the UI font's size }
procedure UIAssignFixedFont(F: TFont);
const
  UIFixedFontNameKey = 'DebugFontName';    // [UI]: the fixed-size font's name, '' its default
  UIFixedFontSizeKey = 'DebugFontSize';    // [UI]: its size, 0 its default
{ A form from the form designer (.dfm) is laid out for the font it was designed with: Segoe
  UI 9, the UI font. UIPrepareForm gives a dialog the UI font and - when that has other metrics
  (a font the user chose, a system with another message font) - lays its controls out for it.
  A dialog whose .dfm says Position = poOwnerFormCenter or poMainFormCenter is centred on the main window when
  it is first shown, whatever window opened it (TOwnerCenter). Its Help button - btnHelp, HelpButton, HelpBtn or
  bHelp of its band, as the dialog names its buttons, with no handler or action of its own - shows the help F1 gives
  where the keyboard was before the button took it, else the dialog's; a dialog SdHelp's help map has no help for
  hides it (THelpButton). Call it first thing in OnCreate. }
{ test support (test command writedlg): a dialog is created only to be laid out for the
  UI font and written back as its .dfm - its OnCreate stops after UIPrepareForm }
var
  UILayoutPass: Boolean = False;

procedure UIPrepareForm(AForm: TCustomForm);
{ every control inside Parent, at any depth, enabled (On) or greyed - but Keep and what it holds }
procedure UIEnableChildren(Parent: TWinControl; On: Boolean; Keep: TControl = nil);
{ Windows' high-contrast mode is on }
function UIHighContrast: Boolean;
{ Root's flat lines in cl3DLight (TShape: the line above the band of the buttons, the Options dialog's
  dividers) in clBtnShadow while high contrast is on: there cl3DLight may be the face's own colour and
  the line would vanish. UIPrepareForm calls it }
procedure UIContrastLines(Root: TComponent);
{ ... for a frame (the sections of the Options dialog): the UI font and, when that has other
  metrics, a layout for it, and its menus in D6 Studio's look (a popup of the frame is not the
  dialog's) - frames have no OnCreate: their constructor calls it. Not the flicker
  measures (UIReduceFlicker): a frame made in code has no parent yet; its maker takes them once
  it has one. }
procedure UIPrepareFrame(AFrame: TCustomFrame);
{ test support: Root laid out again with the font it has for a client of Width x Height -
  the sections of the Options dialog for the size of its pages }
procedure UILayoutTo(Root: TWinControl; Width, Height: Integer);
{ a dialog's body - every control but Band, the band of its command buttons - into Host, DX, DY from its
  place: the windowed controls in their tab order (each joins the end of Host's), then the others. For a
  dialog whose body is shown as a page of another (the package editor's Add). }
procedure UIMoveBody(Dialog: TWinControl; Band: TControl; Host: TWinControl; DX, DY: Integer);
{ Double buffering for the controls under Root that flicker when they change (tab controls,
  list boxes, status bars: the VCL's buffer; tool bars: their own, UIModernToolBar - list and
  tree views have theirs from the modernized VCL, ComCtrls.DoubleBufferedViews: the VCL's
  DoubleBuffered breaks their scrolling), and horizontal tracking for the list boxes
  (UITrackListWidth). UIPrepareForm does it for a dialog; call it again for controls created
  later. }
procedure UIReduceFlicker(Root: TWinControl);
procedure UIReduceFlickerOf(C: TControl);         // ... for C and what is inside it
{ Horizontal tracking: as the
  editor's scroll width, the horizontal range of a list box grows to the widest row it has shown
  - a scroll bar only then - and starts again when the list is emptied or gets another font.
  UIReduceFlicker gives it to every list box. A row is measured as its text from the start of its
  item rectangle (+ 2, where the VCL draws it); an owner-drawn row that shows more says where it
  ends with UIListRowWidth while it is drawn. A list whose own code sets its range
  (LB_SETHORIZONTALEXTENT: an expert's list, which measures its rows itself) keeps it: the tracker
  measures that list no more. }
procedure UITrackListWidth(List: TCustomListBox);
procedure UIListRowWidth(List: TCustomListBox; Right: Integer);
{ a header control above the list (in a parent that clips it) scrolls with the list's rows, and a section
  given another width paints the rows again }
procedure UIListHeader(List: TCustomListBox; Header: TWinControl);
{ a list view's item chosen and given the caret; Show: scrolled into view }
procedure UIChooseItem(It: TListItem; Show: Boolean = True);
{ nodes of Tree deleted with the objects of their Data: N and every node below it, only the nodes below it (ChildrenOnly),
  or with N = nil every node. OnDeletion cannot free them: when the tree's window is made again (a view docked,
  floated or moved) TCustomTreeView.DestroyWnd keeps the nodes with their Data, clears them - OnDeletion runs for each -
  and CreateWnd makes them again with the same Data }
procedure UIDeleteNodes(Tree: TTreeView; N: TTreeNode; ChildrenOnly: Boolean);
{ a tree's nodes as one text for the test channel's state: each node's text after a '>' per level and before a ';',
  the first Max nodes }
function UITreeText(Tree: TTreeView; Max: Integer): string;
{ a list that fits its rows itself (the completion list, the inspector's drop-down) or shortens
  them (the Components view): no tracking }
procedure UINoListTracking(List: TCustomListBox);
{ a list or tree view's rows as the IDE shows them: no dotted focus rectangle and no highlight under the pointer -
  the selection alone shows the chosen row, in Windows Explorer's look (the modernized ComCtrls' theme);
  UIReduceFlicker gives it to every list and tree view, the list boxes hide their rectangle by their tracker }
procedure UIPlainRows(View: TWinControl);
{ Padding: a tracked list box's
  rows are at least its text and UIListPadY pixels above and below it - the tracker raises the
  rows' height (WM_MEASUREITEM, LB_SETITEMHEIGHT), and draws the rows of a plain list box
  itself (it becomes lbOwnerDrawFixed: text centred, Windows' colours). An owner-drawn row
  centres its text with UIListTextTop. A list whose rows are dense on purpose (the CPU view)
  opts out with UINoListPadding. }
const
  UIListPadY = 2;
procedure UINoListPadding(List: TCustomListBox);
function UIListTextTop(DC: HDC; const R: TRect): Integer;    // the text of DC's font, centred in R
{ a row of a list box as the tracker draws a plain one - owner drawing that adds to some rows
  draws the others so: the ground and the text colour of a row (the selection's when Selected),
  and the row whole - its ground, Text 2 px in and centred in the list's font, its width
  reported (UIListRowWidth) }
procedure UIListRowColors(List: TCustomListBox; Selected: Boolean; out Back, Fore: TColor);
procedure UIDrawListRow(List: TCustomListBox; DC: HDC; const R: TRect; const Text: string; Selected: Boolean);
{ a control whose painting follows its width all along - an owner-drawn list's rows with text at the
  right, a line across, text cut with an ellipsis; a Scintilla window, whose blank margin at the right
  a wider window kept as a line through the text (one per step of a drag), a narrower one lost: painted
  again whole, without an erase, when its width changes - at once: the strip a wider window gains shows
  the pixels of its frame of before until it is painted (the code editor's minimap twice), and a batch
  of moves goes on laying out other windows first. Without CS_HREDRAW a new size repaints only what it
  uncovers, and Windows copies the rest as it was }
procedure UIRepaintOnWidth(Control: TWinControl);
{ Control, a window laid over a place of its parent that keeps its gaps to the parent's right and bottom
  edges (the code editor's window over its slot), takes a new size of its parent at once - before the
  parent lays out its other children, whose layout (the page's bars) puts the place right only later.
  Until then a copy of the parent's old pixels showed what is anchored at its right (the minimap, the
  scroll bars) a step off during a splitter's drag. Its own placement follows as before and finds it there
  when the guess was right. One control per parent }
procedure UIFollowParentSize(Control: TWinControl);
{ a flat line under a control and Padding pixels of space below the line (the tool bar), Margin
  pixels of space around its client area (above the line too) - in its
  non-client area, so its layout and automatic size stay as they are. (A tool bar's BorderWidth
  is no margin: the VCL counts it twice, TWinControl's and TToolWindow's - the buttons were cut.)
  SideMargin, TopMargin: the space left and right of the client area, above it, instead (-1: Margin) }
procedure UIBottomBorder(Control: TWinControl; Padding: Integer; Margin: Integer = 0; SideMargin: Integer = -1;
  TopMargin: Integer = -1);
{ ... the line above it, Padding pixels of space above the line (a status line under a page) }
procedure UITopBorder(Control: TWinControl; Padding: Integer; Margin: Integer = 0);
{ a control's non-client area calculated again (WM_NCCALCSIZE) and painted, at once if it has a window - after a
  hook or a style changed what its frame is }
procedure UIFrameChanged(Control: TWinControl);
{ the parts of a page of the file area, as the Diagram tab has them: the tool bar at its top - or the
  strip that holds it with what goes with it (a find
  box) - in the main window's tool-row look: its ground (UIBarColor), 2 px around what it holds,
  as high as that, a flat line between it and the page; a status line at its bottom with a flat
  line between the page and it }
procedure UIPageBar(Bar: TWinControl);
procedure UIPageStatus(Status: TWinControl);
{ what a strip holds in the middle of its height H: a tool bar by its buttons' height }
procedure UICentreChildren(Strip: TWinControl; H: Integer);
{ a combo box or an edit framed by the flat border of the views' lists (UIDrawBorder) instead of
  the theme's }
procedure UIFlatBorder(Control: TWinControl);
{ the flat border's left and / or right line alone, in the non-client area of a control without a border of its own
  (BorderStyle bsNone): a list whose top and bottom meet the lines of what lies above and below it - and a side at
  the page's own frame without one }
procedure UISideBorders(Control: TWinControl; Left: Boolean = True; Right: Boolean = True);
{ an edit box's grey hint while it is empty (EM_SETCUEBANNER), set again with each new window;
  Focused: also while the box has the focus (one that takes the focus when its dialog opens) }
procedure UICueBanner(Edit: TCustomEdit; const Cue: WideString; Focused: Boolean = False);
{ the hint of a filter box over a list (SdCompBar.TSdNameFilter's text or mask) }
const
  UIFilterCue = 'Filter (* and ? for a mask)';
function UITestOrigin(var X, Y: Integer): Boolean;   // D6S_POS=x,y places windows for automated UI tests
function UITestMode: Boolean;                        // True for the cloaked test instance (D6S_POS set)
procedure UITestYieldForeground;                     // test instance: never keep the user's keyboard
{ Form.Show, but the window appears only when it is laid out at its real size and painted }
procedure UIShowPainted(Form: TCustomForm);
{ windows on the screen: R - a window's place - whole on the work
  area of the monitor nearest to it: no larger than the area (Shrink; else a larger one keeps
  its top left on it), moved inside it }
procedure UIFitWorkArea(var R: TRect; Shrink: Boolean = True);
{ pop-ups (tooltips): R moved inside the work area of the monitor that holds Anchor - the point it
  is shown for, the nearest monitor when the point is on none -, not of the one R lies on most: a
  long tip that starts near a monitor's right edge stays on that monitor; a larger one keeps its
  top left on it }
procedure UIFitWorkAreaAt(var R: TRect; const Anchor: TPoint);
{ a tooltip R that covers the line of text Line (screen coordinates; the text it is shown for stays
  in view, and the pointer resting there is not under a tip that takes the mouse - SdHints' value
  tip): below the line when it fits on the work area of the line's monitor there, else above it,
  else on the side with more room, as far from the line as the area allows - it covers the line
  then. A tip off the line stays where it is }
procedure UITipOffLine(var R: TRect; const Line: TRect);
{ the work area of the monitor nearest to window Wnd (the monitors as they are now) }
function UIWorkArea(Wnd: HWND): TRect;
{ ... of the monitor that holds point P (the nearest one when P is on none) }
function UIWorkAreaAt(const P: TPoint): TRect;
{ a window W x H centred on window Wnd, Offset px down and right of that (screen coordinates),
  whole on one monitor - one larger than the work area keeps its caption on it }
function UICentredOn(Wnd: HWND; W, H: Integer; Offset: Integer = 0): TRect;
{ the drop-down list of Box as wide as its widest item (text in the box's font, ItemExtra more for
  what an owner-drawn row shows besides it, and the list's scroll bar), never narrower than the box
  nor wider than its monitor's work area: from the box's OnDropDown, when its items are known; Style: the
  font's style the widest row may be drawn in }
procedure UIFitDropDown(Box: TCustomComboBox; ItemExtra: Integer = 0; Style: TFontStyles = []);
{ some monitor's work area shows enough of the top Height pixels of a window at R - its caption -
  to take it with the mouse: 32 px of them, their whole height }
function UICaptionOnScreen(const R: TRect; Height: Integer): Boolean;
{ test mode, D6S_STARTSHOT=<file.bmp>: the window as UIShowPainted painted it, captured by the
  program itself - the frame that stays on the screen while the start-up project opens (no
  capture from outside gets it: PrintWindow waits for the message loop); the start-up screen
  writes its frames to D6S_SPLASHSHOT the same way }
procedure UITestStartShot(Form: TCustomForm; const Variable: string = 'D6S_STARTSHOT');

var
  UITestErases: Integer;                { WM_ERASEBKGND messages seen in test mode }

{ test mode: background erases (e) and parent-background paints (p) per window class,
  'class=e/p;...'; Reset clears the counts }
function UITestEraseText(Reset: Boolean): string;

{ --- metrics (derived from the UI font) ------------------------------------------------- }

function DluX(X: Integer): Integer;
function UITextHeight: Integer;
function UIEditHeight: Integer;             // text height + 8
function UIPaneCaptionHeight: Integer;      // a docked view's title bar and the margin below it
{ the height of Font's text (tmHeight), measured on the screen: no window is needed for it (a
  list's rows before the list has one) }
function UIFontHeight(Font: TFont): Integer;
{ the face of Windows' icon font (Windows 11: Segoe Fluent Icons, 10: Segoe MDL2 Assets), '' without
  one; looked up once }
function UIIconFontFace: string;

type
  TUINonClientFont = (ncCaption, ncSmallCaption, ncMenu, ncStatus, ncMessage);

{ a font of the system's non-client metrics (SPI_GETNONCLIENTMETRICS): of window captions, tool
  window captions, menus, status bars, message boxes - the last is the UI font's origin. False
  when the system does not say. }
function UINonClientFont(Which: TUINonClientFont; var LF: TLogFont): Boolean;

{ --- presses that the IDE's controls track themselves (the dock's captions, tabs and splitters,
  the list of the Components view) ------------------------------------------------------------
  A press becomes a drag once the pointer is more than 4 px away from where it began. It ends
  without a change when another window takes the mouse while the button is still down (letting
  go releases the capture first: that is no loss), or on Esc: the VCL hands a key to the window
  that holds the mouse first, as CN_KEYDOWN (TApplication.IsKeyMsg); answered with Result = 1,
  the key goes no further. Positions come from the mouse messages. }

function UIDragStarted(const From, P: TPoint): Boolean;
function UICaptureLost(C: TWinControl; const Message: TMessage): Boolean;     // WM_CAPTURECHANGED
function UIPressEscape(C: TWinControl; const Message: TWMKey): Boolean;       // CN_KEYDOWN
{ WM_MOUSELEAVE to Wnd once the pointer leaves its client area or enters a child of it: a control that marks
  what lies under the pointer takes the mark away then (TrackMouseEvent, TME_LEAVE: once - call it again
  after each WM_MOUSELEAVE) }
procedure UITrackMouseLeave(Wnd: HWND);
{ the whole wheel notches of a WM_MOUSEWHEEL delta, times PerNotch; the rest stays in Acc for the
  next message (a touch pad sends parts of a notch); a turn the other way drops it }
function UIWheelSteps(var Acc: Integer; WheelDelta, PerNotch: Integer): Integer;
{ the scroll bars of a control that scrolls its content itself (the hex and image views, the
  diagram, the Object Inspector). UISetScrollBar: Bar's range is the content's Size (in the bar's
  units), Page of it in view, at Pos - a bar not needed goes, or stays disabled (KeepWhenFull).
  UIScrollPos: where a WM_HSCROLL / WM_VSCROLL takes the content from Pos - a line (Line) or a
  page (Page) on, the thumb's track position (all 32 bits), the start, or Last; Pos itself for a
  code that moves nothing (SB_ENDSCROLL) }
procedure UISetScrollBar(Wnd: HWND; Bar, Size, Page, Pos: Integer; KeepWhenFull: Boolean = False);
function UIScrollPos(Wnd: HWND; Bar, Code, Pos, Line, Page, Last: Integer): Integer;
{ UIScrollPos for a view that scrolls by its Origin in pixels and clamps the end itself (the
  diagram, the designer's zoom): the origin after a WM_HSCROLL / WM_VSCROLL of Bar; a line Line
  pixels, a page the view less a line }
function UIScrollOrigin(Control: TWinControl; Bar, Code: Integer; const Origin: TPoint; Line: Integer): TPoint;
{ both in one piece: OnCancel(Control) is called when Control loses the mouse while the button is
  down, or gets Esc while it holds the mouse (the key goes no further). A hook of the control's
  window procedure (TUIWindowHook), one per control; the control's own handlers of the two
  messages run first. }
procedure UIOnPressCancel(Control: TWinControl; OnCancel: TNotifyEvent);

{ --- window procedure hooks -------------------------------------------------------------------
  A hook is owned by its control: it takes the control's window procedure (Active) and gives it
  back when it goes - with the control, or freed before. Hook handles a message and passes it on
  through FOldProc. The appearance's own are hooks (list tracking, flat borders, the look of menus
  and tool bars, UIOnPressCancel); a unit that needs the messages of a control it does not own
  derives one instead of replacing WindowProc itself (the editor's scroll bars, the column tree's
  rows). }
type
  TUIWindowHook = class(TComponent)
  protected
    FControl: TWinControl;
    FOldProc: TWndMethod;  // nil: not hooked
    procedure Hook(var Message: TMessage); virtual; abstract;
  public
    constructor Create(AControl: TWinControl; Active: Boolean); reintroduce;
    destructor Destroy; override;
    property Control: TWinControl read FControl;
  end;
  TUIWindowHookClass = class of TUIWindowHook;

{ Control's hook of the class AClass (or of one derived from it); nil when it has none }
function UIFindHook(Control: TWinControl; AClass: TUIWindowHookClass): TUIWindowHook;

{ every window of the calling thread: each top-level window, then its child windows of the same
  thread (a child of another thread is left out: a message sent to it would wait for that thread) }
type
  TUIWindowVisit = procedure(Wnd: HWND; Data: Pointer);
procedure UIEachThreadWindow(Visit: TUIWindowVisit; Data: Pointer);

{ Obj is there to be used: its memory and its class's are readable and its class is a class. An
  object an unloaded module made or owns may have neither - the module's memory manager gave the memory
  back, its classes went with its code - while the IDE still holds it (a form, a window, a component). }
function UIObjectAlive(Obj: TObject): Boolean;

{ The forms of Module's classes freed while its code is there, before it is unloaded: what they own
  (another expert's components too) goes with them - a module that leaves a form behind would have
  its memory go with the module and its components point to an owner that is gone. Found first, then
  each freed while the screen still has it (freeing one may free others); a failure is reported with
  Context. }
procedure UIFreeModuleForms(Module: HMODULE; const Context: string);

{ Unloads a module whose code has run in the IDE - a package (UnloadPackage) or a DLL (FreeLibrary)
  -: its forms freed first (UIFreeModuleForms), then the module, then the windows that still lead to
  code or objects that are gone are mended, so that no message calls them: a dead link of a control's
  hook chain is cut out, and a window whose control is gone has its messages go to DefWindowProc. An
  exception its finalization lets go is logged, not shown. }
procedure UIUnloadModule(Module: HMODULE; Package: Boolean);

{ --- a drop-down list drawn as a header's text -----------------------------------------------------
  TUIHeaderCombo hooks a combo box (csDropDownList) and paints its closed box as the text of what it lies on:
  bold on its parent's ground, underlined under the pointer or while its list is open, the open tree item's
  chevron after it, without the combo box's frame and button; through a bitmap, in one piece. Its list is the
  combo box's own (it scrolls with the wheel, which a menu taller than the screen does not), owner-drawn: the
  rows 6 px in, the Current one in bold, the list as wide as its longest name in bold and as many rows high as fit
  between the box and its monitor's work area's bottom: it opens below the box. The hook makes the box
  csOwnerDrawFixed, its rows the UI text's height and 3 px; the box's OnDropDown, OnCloseUp and OnSelect stay
  its owner's. }
type
  TUIHeaderCombo = class(TUIWindowHook)
  private
    FText: string;
    FTextColor: TColor;
    FCurrent: string;
    FHot: Boolean;
    function Box: TCustomComboBox;
    function ShownText: string;
    procedure SetHot(Value: Boolean);
    procedure SetText(const Value: string);
    procedure SetTextColor(Value: TColor);
    procedure PaintBox(DC: HDC);
    procedure DrawRow(const Item: TDrawItemStruct);
    procedure FitRows;
  protected
    procedure Hook(var Message: TMessage); override;
  public
    constructor Create(ABox: TCustomComboBox); reintroduce;
    { the box's width that shows the longest of Texts whole, in bold with the chevron after it }
    function TextWidth(Texts: TStrings): Integer;
    { the closed box's text; '': the item chosen }
    property Text: string read FText write SetText;
    { its colour (clWindowText) }
    property TextColor: TColor read FTextColor write SetTextColor;
    { the item drawn in bold in the list: the one shown }
    property Current: string read FCurrent write FCurrent;
  end;

{ --- base classes of D6 Studio's own controls ---------------------------------------------------
  TSdControl: a control that paints itself. Windows never erases it: Paint and
  the children cover the client - what lies under children that do not is EraseGround's. Without
  CS_HREDRAW / CS_VREDRAW a new size repaints only what it uncovers; RedrawWhole keeps them for a
  control whose whole drawing follows its size. Buffered: Paint draws through a bitmap of the
  control's size (PaintBuffer) and copies the region to paint in one piece. Buffered and
  RedrawWhole are set in the constructor, before the window is made. }
type
  TSdControl = class(TCustomControl)
  private
    FBuffer: TBitmap;
    FBuffered: Boolean;
    FRedrawWhole: Boolean;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
    procedure EraseGround(DC: HDC); virtual;         // the erase: nothing
    procedure PaintBuffer(C: TCanvas); virtual;      // Buffered: the drawing, on the buffer's canvas
    property Buffered: Boolean read FBuffered write FBuffered;
    property RedrawWhole: Boolean read FRedrawWhole write FRedrawWhole;
  public
    destructor Destroy; override;
  end;

  { a TSdControl that scrolls its content itself by a pixel origin (the designer's zoom, the
    diagram): the scroll bars show ContentSize in the client and the origin stays inside it; a line
    of the bars is LineSize pixels, a page the client less a line (UIScrollOrigin) }
  TSdScrollControl = class(TSdControl)
  private
    FBarsBusy: Boolean;      // UpdateScrollBars runs (a bar that comes or goes resizes the client)
    procedure WMHScroll(var Message: TWMHScroll); message WM_HSCROLL;
    procedure WMVScroll(var Message: TWMVScroll); message WM_VSCROLL;
  protected
    FOrigin: TPoint;         // the content's point at the client's top left: the scroll positions
    function ContentSize: TPoint; virtual; abstract;
    function LineSize: Integer; virtual; abstract;
    { the bars set to ContentSize and the client, the origin kept inside them }
    procedure UpdateScrollBars;
    { the origin moved to (X, Y): the bars set, the client painted again }
    procedure ScrollTo(X, Y: Integer);
  end;

  { a list that pops up over every window without taking the activation from the one it serves
    (the editor's completion list, the Object Inspector's drop-down): a bordered, topmost tool
    window on the desktop once made (its VCL parent only creates it), CS_SAVEBITS, no
    CS_HREDRAW / CS_VREDRAW; its selection drawn as focused; outside the list tracking - it is as
    wide as its entries }
  TSdPopupList = class(TCustomListBox)
  private
    procedure WMMouseActivate(var Message: TWMMouseActivate); message WM_MOUSEACTIVATE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ShowAt(X, Y, W, H: Integer);           // there, topmost, not activated
    procedure HideList;
  end;

{ several controls of one parent to new bounds in one DeferWindowPos batch: they repaint once,
  together, and the background never shows between them (flicker) }
procedure UIMoveControls(const Controls: array of TWinControl; const Bounds: array of TRect);
{ Control and its children paint what they have to now, not when the message queue is empty (a
  shown window only): after each step of a drag that lays them out again (a splitter) - the next
  step comes sooner than the paint, and a window moved again with its paint pending cannot have its
  pixels copied: Windows repaints all of it and its children (the form being designed flickered on
  every step), or what the move copied stays on the screen until the drag stops (the History tab's
  editors) }
procedure UIPaintNow(Control: TWinControl);
{ a container and its shown windowed children draw nothing while they change (Freeze True), then
  are drawn once, frame and children too (Freeze False): a tool bar repaints whole for every
  button it gets or loses (the VCL makes all of them again). PaintNow False: drawn at the next
  paint, not at once (the centre's pages: several may be swapped before one is shown) }
procedure UIFreezeRedraw(Container: TWinControl; Freeze: Boolean; PaintNow: Boolean = True);
{ windows of a container replaced by others (the centre's pages): between
  UIBeginSwap and UIEndSwap nothing of the container reaches the screen, the old windows stay
  there whole; after the command the container is drawn, children and all, in one piece (through
  one buffer). Shown window by window, the parts of a new page not drawn yet showed the old page
  for up to 35 ms (the design view: the stage, then the form, then each control). Swaps nest: a
  swap inside another (a page's view changed while its page comes up) ends with the outer one }
procedure UIBeginSwap(Container: TWinControl);
procedure UIEndSwap(Container: TWinControl);
{ Wnd has a pixel format (OpenGL): it presents its frames on the window itself (SwapBuffers), not in
  the DC a paint gives it - a buffer it is painted through (TWinControl.WMPaint's, WS_EX_COMPOSITED's)
  stays black there and covers them when it is copied to the screen }
function UIDrawsOnWindow(Wnd: HWND): Boolean;
{ a swap of Container (UIBeginSwap) for as long as the result is held: UIEndSwap when it is
  released - at the end of the routine that holds it, an exception too, or when set to nil. nil for
  no container }
function UISwapping(Container: TWinControl): IInterface;
{ between UIBeginSwap and UIEndSwap of Container: Companion, a window outside it that changes with
  the swap (the file tabs above the centre's pages), reaches the screen neither before the container,
  and is drawn in the same paint as it - a closed file's tab and its page go together }
procedure UISwapCompanion(Container, Companion: TWinControl);
{ a container that shows none of its children (the centre without files) is drawn as an empty
  view: its colour, the views' flat border and the icon IconName of the program in the middle,
  Size px (halved while the container is too small for it), in one paint through a buffer }
procedure UIEmptyView(Container: TWinControl; const IconName: string; Size: Integer);
{ the same with a picture in place of the icon: PictureName, a PNG among the program's RCDATA
  resources, is ink - each pixel's alpha its strength -, drawn in black on a light ground and in
  white on a dark one, at Opacity per cent: a watermark in the container's bottom right corner,
  12 px (96 DPI) from its edges. It is Height px high at 96 DPI (scaled with the container's DPI),
  smaller while the container is too small to hold it with those margins }
procedure UIEmptyPicture(Container: TWinControl; const PictureName: string; Height, Opacity: Integer);
{ the same with a picture in its colours - a photograph, a painting -: PictureName, one among the
  program's RCDATA resources in any format GDI+ reads, over the whole container, without the border
  - as large as that needs, what overflows cut equally at two opposite sides }
procedure UIEmptyPhoto(Container: TWinControl; const PictureName: string);
{ the same with the whole picture inside the container: as large as fits, centred, nothing cut -
  the picture's own ground shows around it }
procedure UIEmptyPhotoFit(Container: TWinControl; const PictureName: string);
{ the same in its colours, a watermark in the container's bottom right corner: Height px high at
  96 DPI (scaled with the container's DPI), Opacity per cent, 12 px (96 DPI) from its edges, smaller
  while the container is too small to hold it with those margins - UIEmptyPicture for a photograph }
procedure UIEmptyPhotoCorner(Container: TWinControl; const PictureName: string;
  Height, Opacity: Integer);
{ a tool bar separator in R, a TToolButton separator's place: a 1 px line in the separators' grey on
  Back (UISeparatorColor) where the theme's separator has its line - 2 px left of R's middle, 2 px
  short of its ends -, across R when R is wider than high (between the rows of a wrapped bar) }
procedure UIDrawToolSeparator(DC: HDC; const R: TRect; Back: TColor);
{ the grey of the menus' and the tool bars' separators on Back }
function UISeparatorColor(Back: TColor): TColor;
{ a strip's scroll arrow: a solid triangle in Color pointing Dir, centred on (CX, CY), D (at least 2) half its
  base - the Components view's letter bar, the designer's palette bar }
procedure UIDrawArrow(C: TCanvas; CX, CY, D: Integer; Dir: TUIArrowDir; Color: TColor);
const
  UIScrollArrowWidth = 16;           // a strip's scroll arrow: the palette bar's buttons', a tab strip's (tfScroll)
{ a strip's scroll arrow in R: its flat button in State while it scrolls and the arrow in the text colour, the arrow grey
  (no button) while nothing lies beyond it; Back: pointing left, else right }
procedure UIDrawScrollArrow(C: TCanvas; const R: TRect; Back, Scrolls: Boolean; State: TUIButtonState;
  Ground: TColor);

{ --- drawing primitives --------------------------------------------------------------------- }

procedure UIFill(DC: HDC; const R: TRect; Color: TColor);
procedure UIFrame(DC: HDC; const R: TRect; Color: TColor; Open: TUIEdges = []);   // a 1 px frame, Open edges left out
{ a colour's swatch before a text in a row from Top to Bottom (the debugger's TColor values): a
  framed square two thirds of the row high at X, empty for clNone and clDefault; UISwatchWidth: the
  width it takes with the gap after it }
procedure UIDrawSwatch(DC: HDC; X, Top, Bottom: Integer; Color: TColor);
function UISwatchWidth(Top, Bottom: Integer): Integer;
procedure UIHLine(DC: HDC; X1, X2, Y: Integer; Color: TColor);
procedure UIVLine(DC: HDC; X, Y1, Y2: Integer; Color: TColor);
{ dotted lines, every other pixel from X1 to X2 (from Y1 to Y2), the end excluded: on the even
  coordinates - the dots of neighbouring lines line up wherever they start -, or (FromStart) from
  the line's first pixel on }
procedure UIDottedHLine(DC: HDC; X1, X2, Y: Integer; Color: TColor; FromStart: Boolean = False);
{ a wavy line from X1 to X2 between Y and Y + 2 - under a misspelled word }
procedure UIDrawWavyLine(DC: HDC; X1, X2, Y: Integer; Color: TColor);
procedure UIDottedVLine(DC: HDC; X, Y1, Y2: Integer; Color: TColor; FromStart: Boolean = False);
procedure UIText(DC: HDC; const S: string; var R: TRect; Flags: Cardinal; Color: TColor);
procedure UITextW(DC: HDC; const W: WideString; var R: TRect; Flags: Cardinal; Color: TColor);
function UITextWidth(DC: HDC; const S: string): Integer;
{ painting through a kept bitmap (no flicker): a control that fills and then draws
  on the screen shows the bare fill for a moment whenever it paints - a resize repaints it whole.
  UIBufferDC gives the DC of Buffer, made and sized to Control when needed (the control keeps it
  and frees it); the control paints there, and UIBufferFlush copies Canvas's clip rectangle to the
  screen in one piece. }
function UIBufferDC(var Buffer: TBitmap; Control: TControl): HDC;
procedure UIBufferFlush(Buffer: TBitmap; Canvas: TCanvas);
{ painting once through a bitmap made for it: UIBufferBegin makes a bitmap of R's size for DC
  (False, nothing made: R is empty) and gives its DC, MemDC, the origin at R's top left - drawn in
  R's coordinates -; UIBufferCopy puts the origin back (a list box leaves it moved by its scroll)
  and copies the bitmap to R on DC in one piece; UIBufferFree frees what Begin made (in a finally,
  after Copy) }
type
  TUIBuffer = record
    Target, MemDC: HDC;
    R: TRect;
    Bmp, OldBmp: HBITMAP;
  end;
function UIBufferBegin(DC: HDC; const R: TRect; var B: TUIBuffer): Boolean;
procedure UIBufferCopy(var B: TUIBuffer);
procedure UIBufferFree(var B: TUIBuffer);
{ a 32-bit DIB section, top-down (the first row first), Width x Height; Bits: its pixels row after
  row, a Cardinal $AARRGGBB each. 0 (Bits nil) when it cannot be made; the caller deletes it }
function UICreateDib32(Width, Height: Integer; out Bits: PCardinal): HBITMAP;
{ a layered window's whole picture: W x H px of DC's 32-bit bitmap, premultiplied, its top left at
  X, Y on the screen (UpdateLayeredWindow, ULW_ALPHA: it places and sizes the window too); False
  when Windows refuses it }
function UIUpdateLayered(Wnd: HWND; DC: HDC; X, Y, W, H: Integer): Boolean;
{ W x H px of the 32-bit bitmap Bmp, premultiplied, from SrcX, SrcY laid on DC at X, Y with its
  transparency, at Opacity per cent (AlphaBlend) }
procedure UIAlphaDraw(DC: HDC; Bmp: HBITMAP; X, Y, W, H, SrcX, SrcY, Opacity: Integer);

{ the docked views' captions and the tabs }
{ Active: those of Windows' title bars (a chosen tab's accent, the designer's marks); else a quiet
  grey bar with the face's text - the caption of a docked group without the keyboard, a list's
  selection without the focus }
procedure UITitleColors(out Back, Fore: TColor; Active: Boolean = True);
{ the mark of where the keyboard is - the caption of the docked group it is in, the chosen file's
  tab while it is in the pages: the selection's tint on the face colour, with the face's text }
procedure UIFocusColors(out Back, Fore: TColor);
{ the colours Windows draws a window's title bar in, Active or inactive: its ground and its text }
procedure UIWindowTitleColors(out Back, Fore: TColor; Active: Boolean);
type
  { a button of a caption left of its close box: the pin standing (the group is docked) or lying (it
    hides at the edge); a floating group's Maximize, Restore and Dock }
  TUICaptionGlyph = (cgNone, cgPin, cgUnpinned, cgMaximize, cgRestore, cgDock);

{ a caption in R: the bar with the title, the buttons Glyphs (in States) from the close box
  leftwards - Glyphs[0] in slot 1 ... - and the close box }
procedure UIDrawPaneCaption(DC: HDC; const R: TRect; const Text: string;
  const Glyphs: array of TUICaptionGlyph; const States: array of TUIButtonState;
  CloseState: TUIButtonState; Active: Boolean);
function UIPaneCaptionButton(const R: TRect; Index: Integer): TRect;   // 0 the pin, 1 the close box
function UIPaneCaptionSlot(const R: TRect; Slot: Integer): TRect;     // 0 the close box, 1 left of it ...
{ a close box; Cross not clNone: at rest only its cross, in that colour (a caption's), else a grey
  square (a tab's) }
procedure UIDrawCloseBox(DC: HDC; const R: TRect; State: TUIButtonState; Cross: TColor = clNone);
{ the side of a close box - a caption's, a file tab's, Peek Definition's: the caption buttons' (16 px
  with Segoe UI 9) }
function UICloseBoxSize: Integer;

type
  { box Index - the close box of tab Index, a button of a caption, a part of Peek Definition's
    header (False: there is no such box) }
  TSdTabBoxFunc = function(Index: Integer; out R: TRect): Boolean of object;

  { Boxes that act when a press ends on them: the close boxes of a row of tabs, the buttons of a
    caption, the close box and the file's name in Peek Definition's header. A box is hot under the
    pointer and pressed while a press that began on it is over it; letting go there is a click.
    Positions come from the mouse messages; the control repaints the boxes that change. }
  TSdPressBoxes = class
  private
    FControl: TWinControl;
    FBox: TSdTabBoxFunc;
    FHot, FDown: Integer;           // -1: none
    procedure Repaint(Index: Integer);
    procedure SetHot(Value: Integer);
  public
    constructor Create(AControl: TWinControl; ABox: TSdTabBoxFunc);
    function BoxAt(X, Y: Integer): Integer;
    function State(Index: Integer): TUIButtonState;
    function Press(X, Y: Integer): Boolean;          // the left button went down: on a box?
    procedure Move(X, Y: Integer);
    function Release(X, Y: Integer): Integer;        // let go: the tab to close, or -1
    procedure Reset;                                 // the pointer left, the capture went, tabs changed
    function Pressed: Boolean;
    property Hot: Integer read FHot;                 // the box under the pointer, -1 none
  end;

{ a file tab's mark in its close box's place: green while the file is Modified, else light grey }
procedure UIDrawTabDot(DC: HDC; const R: TRect; Modified: Boolean);
function UIBlend(A, B: TColor; Percent: Integer): TColor;           // Percent of A
{ a colour's brightness, 0 .. 255: its luminance (299 R + 587 G + 114 B) div 1000 }
function UILuma(Color: TColor): Integer;
{ a dark colour - white text on it: its luminance below 128 }
function UIIsDark(Color: TColor): Boolean;
{ a tint of the selection colour on Back: the inspector's selected row, a list's selection while
  the list has not the focus }
function UISelectionTint(Back: TColor): TColor;
{ OpenEdges: a chosen tab's edges drawn without their line, besides the one towards its view (the accent goes with
  its outer edge) }
procedure UIDrawTab(DC: HDC; const R: TRect; const Text: WideString; State: TUIButtonState;
  Side: TUITabSide; CloseBox: Boolean = False; CloseState: TUIButtonState = bsNormal;
  Images: TCustomImageList = nil; ImageIndex: Integer = -1; TextColor: TColor = clNone;
  BackColor: TColor = clNone; OpenEdges: TUIEdges = []);
{ a tab's edge that faces its view, for a strip at Side of it: the strip's side seen from the view, turned round }
function UITowardsView(Side: TUITabSide): TUITabSide;
{ one edge of R's 1 px frame (UIFrame with the others open) }
procedure UIEdgeLine(DC: HDC; const R: TRect; Edge: TUITabSide; Color: TColor);
{ a chosen tab's accent (UIDrawTab draws it): its outer edge - Side, where the strip lies next to its
  view - in the colour of Windows' title bars }
procedure UIDrawTabAccent(DC: HDC; const R: TRect; Side: TUITabSide);
const
  { Windows' error red, readable on the window colour and on the face colour: what tells of something
    wrong - the title of the Error List's tab while there are errors, a diagram's circular references }
  UIErrorRed = TColor($003834D1);
  UIErrorTabText = UIErrorRed;
{ what a tab is longer for an icon of Images before its title (0: none) }
function UITabImageRoom(Images: TCustomImageList; ImageIndex: Integer): Integer;
function UITabCloseRect(const R: TRect): TRect;   // the close box of a file tab in R
function UITabCloseRoom: Integer;                   // what a tab is longer for its close box
function UIDockTabHeight: Integer;
procedure UIDrawComponentTile(DC: HDC; const R: TRect; Bmp: TBitmap);              // 28 x 28, Delphi 6's
procedure UIDrawExpandBox(DC: HDC; X, Y: Integer; Expanded: Boolean; Size: Integer = 9);   // Size x Size at X, Y (odd)
{ the visual style's glyph of a tree item - Explorer's trees: a chevron - in R, open or closed, as
  the trees draw it under the pointer (Hot); without the style the expand box. Its side: the
  style's, at least the expand box's 9 px. The theme is opened when first drawn and again after
  UICloseTreeTheme (a theme change). }
procedure UIDrawTreeGlyph(DC: HDC; const R: TRect; Opened: Boolean; Hot: Boolean = False);
function UITreeGlyphSize(DC: HDC): Integer;
{ the visual style's selected tree item - Explorer's trees: the box comctl32 draws round the selected
  item, Focused or not - as Box, drawn only inside Clip (the part of a row that is painted over
  comctl32's: the box stays one with what comctl32 drew left of Clip); False without the style }
function UIDrawTreeSelection(DC: HDC; const Box, Clip: TRect; Focused: Boolean): Boolean;
procedure UICloseTreeTheme;
function UICheckBoxSize: Integer;          // the visual style's check box (13 at 96 DPI)
procedure UIDrawGlyphButton(DC: HDC; const R: TRect; Glyph: TUIGlyph; State: TUIButtonState);
procedure UIDrawBorder(DC: HDC; const R: TRect);           // the flat 1 px border of the views' lists
{ a view's status line in R (UIDockTabHeight high), right under the view's frame: the frame's sides
  go on down and close under it, the frame's bottom line above parts the two; Text in the UI font,
  in Ink on Ground (a view's: clBtnText on clBtnFace) }
procedure UIDrawViewStatus(DC: HDC; const R: TRect; const Text: string; Ground, Ink: TColor);
procedure UIPaintFrameBorder(Wnd: HWND);                   // ... as the frame of a WS_BORDER window (WM_NCPAINT)
{ a tool button's highlight: a square box in a soft tint of the accent colour with a darker
  edge (bsHot), a stronger tint for bsDown and bsChecked; nothing for the other states }
procedure UIDrawFlatButton(DC: HDC; const R: TRect; State: TUIButtonState; Ground: TColor = clBtnFace);
{ the inside of that box on Ground: the soft tint (bsHot), Strong the stronger one }
function UIAccentTint(Ground: TColor; Strong: Boolean = False): TColor;
procedure UIDrawGripper(DC: HDC; const R: TRect);                                 // single raised bar
{ the ground of the menu bar and of the tool row under it, one colour for both: a system colour,
  white }
function UIBarColor: TColor;

{ --- menus and tool bars in D6 Studio's flat style --------------------------------------------
  TMainMenu, TPopupMenu and TToolBar in a modern look: menus with a light ground, an icon
  column, an accent box and separators of their own; tool
  bars with the same box, square. UIModernMenus draws every item
  of Form's menu bar and of every popup menu of the program (the VCL shows them all through its
  PopupList); UIOwnerDrawMenus makes the menus of a form drawn so (UIPrepareForm does it for a
  dialog); UIReduceFlicker gives every tool bar UIModernToolBar. UIMenuTextW: the text of an
  item whose caption cannot hold it (a Reopen entry outside the code page), '' for its caption. }
procedure UIModernMenus(Form: TCustomForm);
procedure UIOwnerDrawMenus(Owner: TComponent);
{ The packages loaded since the last call (the program itself left out) draw what they draw on the desktop window
  (GetWindowDC, GetDCEx of GetDesktopWindow) while a menu window of the program is open into a DC off the screen.
  The XP style of the RX / JVCL menu painters draws each item's frame lines on the desktop: with the desktop
  composition of Windows 8 and later every such call waits for the composition and shows nothing - a menu of three
  items took 380 ms, painted item after item. Called after a package is loaded, before its units initialize. }
procedure UIMenusOffDesktop;
{ S as a menu item's caption, its "&" shown and no access key (a file's, a category's name) }
function UINoAccel(const S: string): string;
{ Items' separators shown only where they separate visible items: none first, last or after another - for a menu
  whose items are shown or hidden by what it is about (Items: a menu's Items or a submenu) }
procedure UIMenuLinesBetween(Items: TMenuItem);
procedure UIModernToolBar(Bar: TToolBar);
{ Bar's buttons, while they show their icons alone, an even number of pixels wider and higher than an icon:
  comctl32 puts half the spare pixels, rounded down, before the image, so an odd spare (its default padding
  makes 23 x 22 of a 16 px icon) leaves the icon 1 px left of or above the button's centre - one more pixel
  where the spare is odd (24 x 22). UIModernToolBar does it, so does a view bar whose captions are turned off;
  the page bar makes its row high enough for it (TSdPageBar.Arrange) }
procedure UIEvenToolButtons(Bar: TToolBar);
{ the height comctl32 gives Bar's buttons (TB_GETBUTTONSIZE; Bar's window is made for it): above
  ButtonHeight when they need more - their captions beside a drop-down arrow (comctl32 6: 30 px for
  22), an image or a font higher than it }
function UIToolButtonHeight(Bar: TToolBar): Integer;
{ The tool bar of a view of the dock (TSdDockPanel.ToolBar gives it): flat buttons in one row, with
  their icons only or each with its caption to the right of it (UIViewBarCaptionsWanted; by default
  as the .dfm says: List set), the hints shown, as high as its buttons and two pixels more - on a
  ground of its own (the view's colour, painted in the bar's buffer: no parent has to paint under it).
  It lies inside the view's frame: the frame's top and sides round it and UIInsideBarSpace pixels
  above and beside the buttons are the bar's non-client area (UIDrawInsideBarFrame), its Height
  counts them, and the view's own top border, under the bar, is the line between them }
procedure UIViewToolBar(Bar: TToolBar);

type
  { whether a view's bar shows its captions; Default: the bar's .dfm (List set) }
  TUIViewBarCaptionsEvent = function(Bar: TToolBar; Default: Boolean): Boolean of object;

var
  { asked by UIViewToolBar for each bar it is given (unassigned: Default) - the choice the IDE keeps
    for the bar's view }
  UIViewBarCaptionsWanted: TUIViewBarCaptionsEvent;

{ the view a bar of UIViewToolBar belongs to, as the name its choice of captions is kept under: its
  owner's class without the T (one for every package editor), else the bar's name }
function UIViewBarKey(Bar: TToolBar): string;
{ Bar is a view's bar that UIViewToolBar was given and that still exists (compared, never read: Bar
  may be gone) }
function UIIsViewToolBar(Bar: TToolBar): Boolean;
{ every view bar of Bar's view (UIViewBarKey) with its captions to the right of the icons, or its
  icons alone; the caller lays out what lies under a bar whose height changed }
procedure UIShowViewBarCaptions(Bar: TToolBar; Show: Boolean);
{ a modern tool bar (UIModernToolBar) on a ground of its own, its Color painted in its buffer: under a
  double-buffered parent, which skips the erase a flat bar asks of it }
procedure UIToolBarOwnGround(Bar: TToolBar);

const
  UIInsideBarSpace = 2;        // the space above and beside a view's tool bar buttons inside its frame, in the bar's colour

{ the part of a view's frame round its tool bar (UIViewToolBar), Frame the bar's window: the flat 1 px lines at its
  top and sides, inside them UIInsideBarSpace rows above the buttons and as many columns beside them in Ground - the
  bar's colour; the bottom is open }
procedure UIDrawInsideBarFrame(DC: HDC; const Frame: TRect; Ground: TColor);
{ a drop-down button's face drops its menu as its arrow does - the VCL's own drop-down, the button
  pressed while the menu is open }
procedure UIDropButtonMenu(Button: TToolButton);

{ --- the actions' states at idle --------------------------------------------------------------
  At every idle the VCL updates the action of every visible tool button and menu bar item of every
  form (TApplication.DoActionIdle; the main form's walk goes into the docked views, which are forms of
  their own as well), and of every item of a menu that opens. Each update runs the action list's
  OnUpdate, Application's OnActionUpdate, the action's own OnUpdate and, when none of them answers,
  asks every showing control of the active form for the action (CM_ACTIONUPDATE) - which no control
  answers for a plain TAction - and then disables it when it has no OnExecute.
  UIOwnActionStates gives every action list of Owner without an OnUpdate one that answers at once for
  a plain TAction without an OnUpdate of its own - its state is set by the code of its owner (the main
  form's UpdateActionStates, a view's UpdateCommands) - with the VCL's result: disabled when it has no
  OnExecute (DisableIfNoHandler). Application's OnActionUpdate, which comes after the list's, is then not
  asked about such an action (an expert's TApplicationEvents cannot change its state). Another action is
  updated as before (its OnUpdate, a standard action's targets).
  UIActionPassDue is True once for each pass of the updates (Pass: the caller's own number of the
  pass it was True for last): a view's UpdateCommands, run by its action list's OnUpdate, once per pass
  rather than once for every button. UINextActionPass begins a new pass: at every idle, and for every
  message the program takes from its queue - a key or a click that runs an action updates its state
  first (TCustomAction.Execute), as it would without the passes. }
procedure UIOwnActionStates(Owner: TComponent);
procedure UINextActionPass;
function UIActionPassDue(var Pass: Cardinal): Boolean;

{ The images of Images for disabled commands: Disabled, a list with the same indexes (greyed as
  Visual Studio greys its images) - the menus draw a disabled item's image from it,
  the tool bars that show Images get it as their disabled image list. 0: the menus grey Images'
  image (ILS_SATURATE) and the tool bars grey it themselves. }
procedure UIDisabledImages(Images: TCustomImageList; Disabled: HIMAGELIST);
{ a pixel of a disabled image as Visual Studio greys it (P and the result $AARRGGBB, straight
  alpha): the disabled image lists (SdIcons.DisabledIcons) and a disabled tool button's drop-down
  arrow }
function UIGreyPixel(P: Cardinal): Cardinal;

{ --- a tree's place across a refill ------------------------------------------------------------
  Expanding a node scrolls a tree view to show its children: a tree filled again and opened
  ends at the last folder it opened (the bottom). UISaveTreePlace takes the first row in view
  and the selection (as paths of captions) before the refill, UIRestoreTreePlace finds them
  again after it (else their nearest parent that is still there; the selection only when it is
  in an open branch) and shows that row first - an empty place (Default) shows the tree's top. }
type
  TUITreePlace = record
    TopPath, SelPath: string;
  end;

function UISaveTreePlace(Tree: TTreeView): TUITreePlace;
procedure UIRestoreTreePlace(Tree: TTreeView; const Place: TUITreePlace);
{ A tree whose double click opens or closes no node - its boxes and its keys still do: the Code
  Explorer's, the Project Manager's (Delphi's act on the node). A hook of the tree (TUIWindowHook)
  keeps the tree from toggling the node it double-clicks; the tree's OnDblClick asks
  UITreeDblClickNode for the node the double click hit (by its message's point; nil: none, or the
  node's box) }
procedure UITreeNoDblClickToggle(Tree: TCustomTreeView);
function UITreeDblClickNode(Tree: TCustomTreeView): TTreeNode;
{ a tree whose own drag of a node (TVN_BEGINDRAG) its view handles while the VCL's drag stays off (DragMode
  dmManual): the window's TVS_DISABLEDRAGDROP, which the VCL gives it then, taken off - also a window made anew -,
  so that Windows tells a drag at all }
procedure UITreeOwnDrag(Tree: TCustomTreeView);
{ a tree's node in bold or not: a state of its item in the tree's window, which a new window of the
  tree does not keep (set it again then) }
procedure UITreeSetBold(Node: TTreeNode; Bold: Boolean);
{ a report list's header shows the column it is sorted by (-1 none) with the theme's arrow, up for
  Ascending; only the columns that change repaint }
procedure UIListSortArrow(List: TCustomListView; Column: Integer; Ascending: Boolean);

type
  { the text of row Index of a virtual list view (its first column's) }
  TUIListRowText = function(List: TListView; Index: Integer): string of object;

{ A virtual list view (OwnerData: its rows asked for as they are drawn).
  UIFillVirtualList makes its rows anew: Count of them, every row drawn again, the row Chosen selected and
  focused (-1 none), the row that was at its top there still when the list has it (the list's window is made).
  UIDispStateImage gives a row's state image in LVN_GETDISPINFO with its image - the list keeps no state of its
  own: StateIndex an image of its state images (-1 none; check boxes: 0 unchecked, 1 checked).
  UIFindListRow is its typing to find a row (OnDataFind, LVN_ODFINDITEM): the first of its Count rows from
  Start on - round to the top when Wrap - whose text (RowText) begins with Text, letter case aside; -1 none. }
procedure UIFillVirtualList(List: TListView; Count, Chosen: Integer);
type
  TUIRefillProc = procedure of object;
{ for a virtual list view's hook: its window made again (WM_CREATE) - the number of rows is the window's, so Refill
  runs once the window is there (a message posted to it). True: Message was one of the two and is handled }
function UIRefillAfterCreate(var Message: TMessage; Control: TWinControl; OldProc: TWndMethod;
  Refill: TUIRefillProc): Boolean;
procedure UIDispStateImage(var Item: TLVItem; StateIndex: Integer);
function UIFindListRow(List: TListView; Count: Integer; RowText: TUIListRowText; const Text: string; Start: Integer;
  Wrap: Boolean): Integer;

{ a view that shows Shown in place of Hidden keeps the keyboard: when it is in Hidden (or in one
  of its children) it goes to Shown, which is visible already - once Hidden is hidden, the VCL
  would give it to the form (and an auto-hidden dock group that is out would go in) }
procedure UIPassKeyboard(Hidden, Shown: TWinControl);
{ the first control in Parent's tab order that can take the keyboard (its children's too); nil: none }
function UIFirstControl(Parent: TWinControl): TWinControl;
{ a name under the path above it - menus, a section -, joined by a right-pointing angle quotation
  mark (U+203A): "Edit", the mark, "Folding"; Path '' gives Name }
function UIPathText(const Path, Name: string): string;

{ --- the clipboard ------------------------------------------------------------------------------
  UIOpenClipboard: OpenClipboard for Wnd, tried again for a moment while another program holds
  the clipboard (10 more tries, 10 ms apart). While it is open (and emptied by the caller):
  UIClipboardSet puts Size bytes at Data on it in Format (False: no memory, or Windows refused it);
  UIClipboardGet takes the block of Format (False: none) - all the memory Windows keeps for it
  (GlobalSize: a text ends at its first zero character). CloseClipboard is the caller's. }
function UIOpenClipboard(Wnd: HWND): Boolean;
function UIClipboardSet(Format: UINT; Data: Pointer; Size: Integer): Boolean;
function UIClipboardGet(Format: UINT; out Data: string): Boolean;
{ ... W on it as Unicode text (CF_UNICODETEXT, with its closing zero) }
function UIClipboardSetText(const W: WideString): Boolean;

{ an http:// or https:// address }
function UIIsUrl(const S: string): Boolean;
{ the web page Url in the user's browser; False when Url is not an http(s) address or the browser
  could not be started }
function UIOpenUrl(const Url: string): Boolean;

var
  UIMenuTextW: function(Item: TMenuItem): WideString = nil;

implementation

uses
  MultiMon, ExtCtrls, CheckLst, ShellAPI, ActnList, SdEncoding, SdResImage, SdSettings, SdHelp, SdDiag;

procedure InstallTestGuard; forward;

var
  BaseX, BaseY, TextH: Integer;
  MetricsValid: Boolean;
  OffDesktopDoneTo: PLibModule;    // LibModuleList as UIMenusOffDesktop last left it

function UINonClientFont(Which: TUINonClientFont; var LF: TLogFont): Boolean;
type
  { NONCLIENTMETRICS as it was before Vista (the size dcc32's Windows.pas knows) }
  TNCM = record
    cbSize: UINT;
    iBorderWidth: Integer;
    iScrollWidth: Integer;
    iScrollHeight: Integer;
    iCaptionWidth: Integer;
    iCaptionHeight: Integer;
    lfCaptionFont: TLogFont;
    iSmCaptionWidth: Integer;
    iSmCaptionHeight: Integer;
    lfSmCaptionFont: TLogFont;
    iMenuWidth: Integer;
    iMenuHeight: Integer;
    lfMenuFont: TLogFont;
    lfStatusFont: TLogFont;
    lfMessageFont: TLogFont;
  end;
var
  NCM: TNCM;
begin
  FillChar(NCM, SizeOf(NCM), 0);
  NCM.cbSize := SizeOf(NCM);
  Result := SystemParametersInfo(SPI_GETNONCLIENTMETRICS, SizeOf(NCM), @NCM, 0);
  if Result then
    case Which of
      ncCaption: LF := NCM.lfCaptionFont;
      ncSmallCaption: LF := NCM.lfSmCaptionFont;
      ncMenu: LF := NCM.lfMenuFont;
      ncStatus: LF := NCM.lfStatusFont;
    else
      LF := NCM.lfMessageFont;
    end;
end;

procedure SetupFonts;
var
  LF: TLogFont;
begin
  if UIFont = nil then UIFont := TFont.Create;
  if UINonClientFont(ncMessage, LF) then
  begin
    UIFont.Name := LF.lfFaceName;
    UIFont.Height := LF.lfHeight;
  end
  else
  begin
    UIFont.Name := 'Segoe UI';
    UIFont.Size := 9;
  end;
  UIFont.Charset := DEFAULT_CHARSET;
  if UIFontOverride <> '' then UIFont.Name := UIFontOverride;
  if UIFontSizeOverride > 0 then UIFont.Size := UIFontSizeOverride;
  UIFont.Color := clWindowText;
  UIFont.Style := [];
  MetricsValid := False;
end;

function UIThemesAvailable(var Reason: string): Boolean;
begin
  Result := False;
  InitThemeLibrary;
  if (Win32Platform <> VER_PLATFORM_WIN32_NT) or (Win32MajorVersion < 5) or
    (Win32MajorVersion = 5) and (Win32MinorVersion < 1) then
    Reason := 'This version of Windows has no visual styles. D6 Studio needs Windows XP or later.'
  else if not ThemeServices.ThemesAvailable then
    Reason := 'The visual styles of Windows are not available to this program.'
  else if not ThemeServices.ThemesEnabled then
    Reason := 'The visual styles of Windows are turned off: the "Windows Classic" theme is in use, ' +
      'or visual styles are disabled for this program in its compatibility settings.'
  else
    Result := True;
end;

procedure InitAppearance;
begin
  InitThemeLibrary;
  SetupFonts;
  InstallTestGuard;
end;

{ --- automated UI tests ----------------------------------------------------------------------

  With D6S_POS set, every top-level window of the process is DWM-cloaked before it is shown:
  the windows sit on a real monitor and paint exactly as usual (a window outside the desktop
  never receives a non-empty paint region), yet they are neither displayed nor hit by the
  mouse. PrintWindow reads their content.

  A cloaked window can still become the foreground window - Windows lets a program that was
  just started take that place - and the user would then type into a window nobody can see.
  The test instance therefore hands the foreground back to the window the user was working in
  as soon as it gets it, and discards keyboard and mouse input that arrives meanwhile (the
  messages the test scripts post arrive while it is in the background). }

const
  CloakProp = 'D6SCloaked';
  DWMWA_CLOAK = 13;

var
  TestHook, TestMsgHook: HHOOK;
  TestUserWindow: HWND;         // the foreground window of another program, as last seen
  TestFgLocked: Boolean;        // foreground changes are locked while the instance starts
  DwmSetAttr: function(Wnd: HWND; Attr: DWORD; Value: Pointer; Size: DWORD): HRESULT; stdcall;

const
  LSFW_LOCK = 1;
  LSFW_UNLOCK = 2;

function LockSetForegroundWindow(LockCode: UINT): BOOL; stdcall; external user32 name 'LockSetForegroundWindow';


function OwnWindow(Wnd: HWND): Boolean;
var
  Pid: DWORD;
begin
  Pid := 0;
  Result := (Wnd <> 0) and (GetWindowThreadProcessId(Wnd, @Pid) <> 0) and (Pid = GetCurrentProcessId);
end;

procedure ReleaseForeground;
var
  W: HWND;
begin
  if not OwnWindow(GetForegroundWindow) then Exit;
  W := TestUserWindow;
  if not IsWindow(W) or not IsWindowVisible(W) or OwnWindow(W) then
  begin
    { the topmost visible window of another program }
    W := GetTopWindow(0);
    while (W <> 0) and (not IsWindowVisible(W) or OwnWindow(W) or (GetWindowTextLength(W) = 0)) do
      W := GetWindow(W, GW_HWNDNEXT);
  end;
  if W <> 0 then SetForegroundWindow(W);
end;

function TestMsgProc(Code: Integer; W: WPARAM; L: LPARAM): LRESULT; stdcall;
var
  M: PMsg;
  Fg: HWND;
begin
  if (Code = HC_ACTION) and (W = PM_REMOVE) then
  begin
    M := PMsg(L);
    if TestFgLocked then
    begin
      { the message loop runs: the windows of the start-up are on the screen }
      TestFgLocked := False;
      LockSetForegroundWindow(LSFW_UNLOCK);
    end;
    Fg := GetForegroundWindow;
    if OwnWindow(Fg) then
    begin
      { real input: it was meant for the window the user was working in }
      if (M^.message >= WM_KEYFIRST) and (M^.message <= WM_KEYLAST) or
        (M^.message >= WM_MOUSEFIRST) and (M^.message <= WM_MOUSELAST) then
        M^.message := WM_NULL;
      ReleaseForeground;
    end
    else if Fg <> 0 then
      TestUserWindow := Fg;
  end;
  Result := CallNextHookEx(TestMsgHook, Code, W, L);
end;

var
  EraseCounts: TStringList;      // class name -> erases (low word) and parent paints (high word)

procedure CountErase(const Cls: string; ParentPaint: Boolean);
var
  I, N: Integer;
begin
  if EraseCounts = nil then EraseCounts := TStringList.Create;
  I := EraseCounts.IndexOf(Cls);
  if I < 0 then I := EraseCounts.AddObject(Cls, nil);
  N := Integer(EraseCounts.Objects[I]);
  if ParentPaint then Inc(N, $10000) else Inc(N);
  EraseCounts.Objects[I] := TObject(N);
end;

function UITestEraseText(Reset: Boolean): string;
var
  I, N: Integer;
begin
  Result := '';
  if EraseCounts = nil then Exit;
  for I := 0 to EraseCounts.Count - 1 do
  begin
    N := Integer(EraseCounts.Objects[I]);
    Result := Result + Format('%s=%d/%d;', [EraseCounts[I], N and $FFFF, N shr 16]);
  end;
  if Reset then EraseCounts.Clear;
end;

function TestHookProc(Code: Integer; W: WPARAM; L: LPARAM): LRESULT; stdcall;
var
  Wnd: HWND;
  One: BOOL;
  Cls: array[0..31] of Char;
begin
  if Code = HC_ACTION then
  begin
    Wnd := PCWPStruct(L)^.hwnd;
    case PCWPStruct(L)^.message of
      WM_NCCREATE, WM_CREATE, WM_SHOWWINDOW, WM_WINDOWPOSCHANGING, WM_NCACTIVATE, WM_NCPAINT,
      WM_INITDIALOG, WM_INITMENUPOPUP:
        if (GetProp(Wnd, CloakProp) = 0) and (GetAncestor(Wnd, GA_PARENT) = GetDesktopWindow) then
        begin
          One := True;
          if DwmSetAttr(Wnd, DWMWA_CLOAK, @One, SizeOf(One)) = S_OK then SetProp(Wnd, CloakProp, 1);
        end;
      WM_NCDESTROY:
        RemoveProp(Wnd, CloakProp);
      WM_ACTIVATEAPP:
        { the application is being activated: have the message hook look at the foreground
          window right after this }
        if PCWPStruct(L)^.wParam <> 0 then PostThreadMessage(GetCurrentThreadId, WM_NULL, 0, 0);
      WM_ERASEBKGND, WM_PRINTCLIENT:
        begin
          { repaint statistics: lets a test see whether an idle window keeps redrawing and
            which windows repaint when something small changes (flicker) }
          Cls[0] := #0;
          GetClassName(Wnd, Cls, SizeOf(Cls));
          CountErase(Cls, PCWPStruct(L)^.message = WM_PRINTCLIENT);
          if PCWPStruct(L)^.message = WM_ERASEBKGND then Inc(UITestErases);
        end;
    end;
  end;
  Result := CallNextHookEx(TestHook, Code, W, L);
end;

{ DwmSetWindowAttribute, loaded once (nil without DWM) }
function DwmAvailable: Boolean;
var
  Dwm: HMODULE;
begin
  if not Assigned(DwmSetAttr) then
  begin
    Dwm := LoadLibrary('dwmapi.dll');
    if Dwm <> 0 then @DwmSetAttr := GetProcAddress(Dwm, 'DwmSetWindowAttribute');
  end;
  Result := Assigned(DwmSetAttr);
end;

procedure InstallTestGuard;
var
  X, Y: Integer;
begin
  if (TestHook <> 0) or not UITestOrigin(X, Y) then Exit;
  { never show an uncloaked test window on the user's desktop }
  if not DwmAvailable then ExitProcess(3);
  TestUserWindow := GetForegroundWindow;
  { A program that was just started may take the foreground with its first window. While that
    right is ours, lock foreground changes until the message loop runs: the main window then
    appears without taking the keyboard from the user. (The lock ends by itself with the
    user's next click on another window.) }
  TestFgLocked := LockSetForegroundWindow(LSFW_LOCK);
  TestHook := SetWindowsHookEx(WH_CALLWNDPROC, @TestHookProc, 0, GetCurrentThreadId);
  { never keep the keyboard either }
  TestMsgHook := SetWindowsHookEx(WH_GETMESSAGE, @TestMsgProc, 0, GetCurrentThreadId);
  { no task bar button either }
  ShowWindow(Application.Handle, SW_HIDE);
  SetWindowLong(Application.Handle, GWL_EXSTYLE,
    GetWindowLong(Application.Handle, GWL_EXSTYLE) or WS_EX_TOOLWINDOW);
  ShowWindow(Application.Handle, SW_SHOWNOACTIVATE);
end;

procedure UIApplyFont(AFont: TFont);
begin
  if UIFont = nil then SetupFonts;
  AFont.Name := UIFont.Name;
  AFont.Height := UIFont.Height;
  AFont.Charset := UIFont.Charset;
end;

procedure UIApplyFont(AForm: TCustomForm);
begin
  UIApplyFont(TForm(AForm).Font);
end;

procedure UIAssignFixedFont(F: TFont);
var
  Name: string;
  Size: Integer;
begin
  if UIFont = nil then SetupFonts;
  Name := Settings.ReadString('UI', UIFixedFontNameKey, '');
  if Name = '' then
    if Screen.Fonts.IndexOf('Consolas') >= 0 then Name := 'Consolas' else Name := 'Courier New';
  Size := Settings.ReadInteger('UI', UIFixedFontSizeKey, 0);
  if Size <= 0 then Size := UIFont.Size;
  F.Name := Name;
  F.Size := Size;
end;

function UITestMode: Boolean;
begin
  Result := TestHook <> 0;
end;

procedure UITestYieldForeground;
begin
  if TestHook <> 0 then ReleaseForeground;
end;

{ Windows shows a window and erases it and its children before the VCL gets its WM_SIZE: a form
  shown maximized from a smaller size was painted with the layout of that size, its dock
  captions in the middle of the window for a split second at start. DWM keeps the window
  cloaked meanwhile; the test
  instance stays cloaked anyway. }
procedure UIShowPainted(Form: TCustomForm);
var
  Cloak: BOOL;
  Cloaked: Boolean;
begin
  Form.HandleNeeded;
  Cloak := True;
  Cloaked := not UITestMode and DwmAvailable and
    (DwmSetAttr(Form.Handle, DWMWA_CLOAK, @Cloak, SizeOf(Cloak)) = S_OK);
  Form.Show;
  RedrawWindow(Form.Handle, nil, 0, RDW_UPDATENOW or RDW_ALLCHILDREN);
  if Cloaked then
  begin
    Cloak := False;
    DwmSetAttr(Form.Handle, DWMWA_CLOAK, @Cloak, SizeOf(Cloak));
  end;
end;

procedure UITestStartShot(Form: TCustomForm; const Variable: string);
var
  FileName: string;
  R: TRect;
  Bmp: TBitmap;
  DC: HDC;
begin
  FileName := GetEnvironmentVariable(Variable);
  if not UITestMode or (FileName = '') then Exit;
  GetWindowRect(Form.Handle, R);
  Bmp := TBitmap.Create;
  DC := GetWindowDC(Form.Handle);    // what the window painted (its DWM surface; also cloaked)
  try
    Bmp.PixelFormat := pf24bit;
    Bmp.Width := R.Right - R.Left;
    Bmp.Height := R.Bottom - R.Top;
    BitBlt(Bmp.Canvas.Handle, 0, 0, Bmp.Width, Bmp.Height, DC, 0, 0, SRCCOPY);
    Bmp.SaveToFile(FileName);
  finally
    ReleaseDC(Form.Handle, DC);
    Bmp.Free;
  end;
end;

function UITestOrigin(var X, Y: Integer): Boolean;
var
  S: string;
  P: Integer;
begin
  Result := False;
  S := GetEnvironmentVariable('D6S_POS');
  P := Pos(',', S);
  if P = 0 then Exit;
  X := StrToIntDef(Trim(Copy(S, 1, P - 1)), 0);
  Y := StrToIntDef(Trim(Copy(S, P + 1, MaxInt)), 0);
  Result := True;
end;

{ --- metrics --- }

{ the dialog base units of a font: average character width and height (4 x 8 dialog units) }
procedure MeasureFont(Font: HFONT; var BX, BY: Integer);
const
  Sample = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
var
  DC: HDC;
  Old: HFONT;
  Sz: TSize;
  TM: TTextMetric;
begin
  DC := GetDC(0);
  Old := SelectObject(DC, Font);
  GetTextMetrics(DC, TM);
  GetTextExtentPoint32(DC, Sample, 52, Sz);
  SelectObject(DC, Old);
  ReleaseDC(0, DC);
  BX := (Sz.cx div 26 + 1) div 2;
  BY := TM.tmHeight;
end;

procedure NeedMetrics;
begin
  if MetricsValid then Exit;
  if UIFont = nil then SetupFonts;
  MeasureFont(UIFont.Handle, BaseX, BaseY);
  TextH := BaseY;
  MetricsValid := True;
end;

function DluX(X: Integer): Integer;
begin
  NeedMetrics;
  Result := MulDiv(X, BaseX, 4);
end;

function UITextHeight: Integer;
begin
  NeedMetrics;
  Result := TextH;
end;

function UIEditHeight: Integer;
begin
  Result := UITextHeight + 8;
end;

function UIFontHeight(Font: TFont): Integer;
var
  DC: HDC;
  Old: HGDIOBJ;
  TM: TTextMetric;
begin
  DC := GetDC(0);
  try
    Old := SelectObject(DC, Font.Handle);
    GetTextMetrics(DC, TM);
    SelectObject(DC, Old);
  finally
    ReleaseDC(0, DC);
  end;
  Result := TM.tmHeight;
end;

{ --- presses tracked by the controls themselves --- }

const
  DragThreshold = 4;      // pixels before a press becomes a drag

function UIDragStarted(const From, P: TPoint): Boolean;
begin
  Result := (Abs(P.X - From.X) > DragThreshold) or (Abs(P.Y - From.Y) > DragThreshold);
end;

function UICaptureLost(C: TWinControl; const Message: TMessage): Boolean;
begin
  Result := (GetKeyState(VK_LBUTTON) < 0) and (HWND(Message.LParam) <> C.Handle);
end;

function UIPressEscape(C: TWinControl; const Message: TWMKey): Boolean;
begin
  Result := (Message.CharCode = VK_ESCAPE) and C.HandleAllocated and (GetCapture = C.Handle);
end;

procedure UITrackMouseLeave(Wnd: HWND);
var
  T: Windows.TTrackMouseEvent;          // CommCtrl declares one too
begin
  T.cbSize := SizeOf(T);
  T.dwFlags := TME_LEAVE;
  T.hwndTrack := Wnd;
  T.dwHoverTime := 0;
  TrackMouseEvent(T);
end;

function UIWheelSteps(var Acc: Integer; WheelDelta, PerNotch: Integer): Integer;
begin
  if (Acc <> 0) and ((Acc > 0) <> (WheelDelta > 0)) then Acc := 0;
  Inc(Acc, WheelDelta * PerNotch);
  Result := Acc div WHEEL_DELTA;
  Dec(Acc, Result * WHEEL_DELTA);
end;

procedure UISetScrollBar(Wnd: HWND; Bar, Size, Page, Pos: Integer; KeepWhenFull: Boolean);
var
  SI: TScrollInfo;
  Flag: Longint;
  Had: Boolean;
begin
  FillChar(SI, SizeOf(SI), 0);
  SI.cbSize := SizeOf(SI);
  SI.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
  if KeepWhenFull then SI.fMask := SI.fMask or SIF_DISABLENOSCROLL;
  if Size > 1 then SI.nMax := Size - 1;
  if Page > 0 then SI.nPage := Page;
  SI.nPos := Pos;
  if Bar = SB_VERT then Flag := WS_VSCROLL else Flag := WS_HSCROLL;
  Had := GetWindowLong(Wnd, GWL_STYLE) and Flag <> 0;
  SetScrollInfo(Wnd, Bar, SI, True);
  { the bar shown or hidden: the window's frame made again around it - Windows leaves it as it was when the bar comes
    while the window is not drawn (WM_SETREDRAW off), and the client area then covers the bar }
  if (Bar <> SB_CTL) and (Had <> (GetWindowLong(Wnd, GWL_STYLE) and Flag <> 0)) then
    SetWindowPos(Wnd, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

function UIScrollPos(Wnd: HWND; Bar, Code, Pos, Line, Page, Last: Integer): Integer;
var
  SI: TScrollInfo;
begin
  Result := Pos;
  case Code of
    SB_LINEUP: Dec(Result, Line);
    SB_LINEDOWN: Inc(Result, Line);
    SB_PAGEUP: Dec(Result, Page);
    SB_PAGEDOWN: Inc(Result, Page);
    SB_THUMBTRACK, SB_THUMBPOSITION:
      begin
        FillChar(SI, SizeOf(SI), 0);
        SI.cbSize := SizeOf(SI);
        SI.fMask := SIF_TRACKPOS;
        if GetScrollInfo(Wnd, Bar, SI) then Result := SI.nTrackPos;
      end;
    SB_TOP: Result := 0;
    SB_BOTTOM: Result := Last;
  end;
end;

function UIScrollOrigin(Control: TWinControl; Bar, Code: Integer; const Origin: TPoint; Line: Integer): TPoint;
var
  Page: Integer;
begin
  Result := Origin;
  if Bar = SB_HORZ then Page := Control.ClientWidth else Page := Control.ClientHeight;
  Dec(Page, Line);
  if Page < Line then Page := Line;
  if Bar = SB_HORZ then
    Result.X := UIScrollPos(Control.Handle, Bar, Code, Origin.X, Line, Page, MaxInt div 2)
  else
    Result.Y := UIScrollPos(Control.Handle, Bar, Code, Origin.Y, Line, Page, MaxInt div 2);
end;

{ --- forms from the form designer ------------------------------------------------------------

  A .dfm holds pixel positions for the font the form was designed with (MS Sans Serif 8: base
  units 6 x 13). For a UI font with other metrics the controls are laid out again here. The
  VCL's own ScaleBy uses one factor for both directions and scales every edge, which leaves
  controls of one kind with different sizes and rows with different gaps; this keeps a dialog
  as regular as it was drawn. Sizes and gaps are what is scaled - never positions:

  Vertically a dialog flows from the top.
  * A control one text line high (edit, combo box, check box, label, a status cell) grows by
    the difference of the text heights: its height is "text + padding", not dialog units.
    Inside such a control nothing moves. Buttons keep their height in dialog units, other
    controls are scaled, pictures and thin lines stay as they are.
  * Every control hangs below its nearest neighbour above with the scaled gap; a control with
    nothing above it keeps its scaled distance from the top.
  * A group box or panel is as high as its content needs (plus its scaled bottom padding);
    boxes side by side stay equally high. The form is as high as its content needs.
  * A tab sheet has the size the page control gives it: there a control anchored to the
    bottom (Anchors) follows the bottom edge or - anchored to top and bottom - is stretched.
  * A label stays on the text line of its FocusControl.

  Horizontally the form is scaled and
  * an edge keeps its scaled distance from the nearer side of its parent: margins stay
    symmetric, what was aligned stays aligned;
  * a control narrower than half its parent keeps its width in dialog units - two buttons of
    75 px become two of 88 - at the side it is nearer to; a wider one stretches between its
    two edges;
  * a row of equal controls keeps its gaps: chained from the side it is nearer to (buttons),
    or - reaching from side to side - sharing the width between the margins (boxes). }

type
  TLabelCracker = class(TCustomLabel);
  TControlAccess = class(TControl);
  TWinControlAccess = class(TWinControl);

  TLayoutItem = class
    Control: TControl;
    R: TRect;                   // bounds as designed
    N: TRect;                   // new bounds
    CW, CH: Integer;            // client size as designed (containers)
    Kids: TList;                // the items of its controls (containers)
    Follows: TLayoutItem;       // a label: the control whose text line it shares
    Seen: Boolean;
    destructor Destroy; override;
  end;

  TLayoutScaler = class
  private
    FItems: TList;              // every item (owned)
    FBX0, FBY0, FBX1, FBY1: Integer;
    function Find(C: TControl): TLayoutItem;
    function ScaleX(V: Integer): Integer;
    function ScaleY(V: Integer): Integer;
    function SizeX(V: Integer): Integer;
    function SizeY(V: Integer): Integer;
    function MapX(E, P0, P1: Integer): Integer;
    function OneLine(It: TLayoutItem): Boolean;
    function Wraps(It: TLayoutItem): Boolean;
    function Natural(It: TLayoutItem): Integer;
    function HeightOf(It: TLayoutItem): Integer;
    procedure FlowRow(Line: TList; First, Last, PW0: Integer);
    procedure Rows(Kids: TList; PW0: Integer);
    procedure HLayout(Kids: TList; PW0, PW1: Integer);
    function VLayout(Kids: TList; PH0, PH1: Integer; Flat: Boolean): Integer;
  public
    Root: TList;                // the items of the form's controls
    constructor Create(BX0, BY0, BX1, BY1: Integer);
    destructor Destroy; override;
    procedure Capture(Parent: TWinControl; List: TList);
    function Layout(Parent: TWinControl; Kids: TList; PW0, PH0, PW1, PH1: Integer): Integer;
    procedure Reapply(Kids: TList);
  end;

destructor TLayoutItem.Destroy;
begin
  Kids.Free;
  inherited;
end;

constructor TLayoutScaler.Create(BX0, BY0, BX1, BY1: Integer);
begin
  inherited Create;
  FItems := TList.Create;
  Root := TList.Create;
  FBX0 := BX0;
  FBY0 := BY0;
  FBX1 := BX1;
  FBY1 := BY1;
end;

destructor TLayoutScaler.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do TObject(FItems[I]).Free;
  FItems.Free;
  Root.Free;
  inherited;
end;

function TLayoutScaler.Find(C: TControl): TLayoutItem;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
  begin
    Result := TLayoutItem(FItems[I]);
    if Result.Control = C then Exit;
  end;
  Result := nil;
end;

procedure TLayoutScaler.Capture(Parent: TWinControl; List: TList);
var
  I: Integer;
  It: TLayoutItem;
  C: TControl;
begin
  for I := 0 to Parent.ControlCount - 1 do
  begin
    C := Parent.Controls[I];
    It := TLayoutItem.Create;
    It.Control := C;
    It.R := C.BoundsRect;
    It.N := It.R;
    FItems.Add(It);
    List.Add(It);
    if (C is TWinControl) and (TWinControl(C).ControlCount > 0) then
    begin
      It.CW := TWinControl(C).ClientWidth;
      It.CH := TWinControl(C).ClientHeight;
      It.Kids := TList.Create;
      Capture(TWinControl(C), It.Kids);
    end;
  end;
end;

function TLayoutScaler.ScaleX(V: Integer): Integer;
begin
  Result := MulDiv(V, FBX1, FBX0);
end;

function TLayoutScaler.ScaleY(V: Integer): Integer;
begin
  Result := MulDiv(V, FBY1, FBY0);
end;

{ a size in dialog units: 75 px -> 50 units -> 88 px }
function TLayoutScaler.SizeX(V: Integer): Integer;
begin
  Result := MulDiv(MulDiv(V, 4, FBX0), FBX1, 4);
end;

function TLayoutScaler.SizeY(V: Integer): Integer;
begin
  Result := MulDiv(MulDiv(V, 8, FBY0), FBY1, 8);
end;

{ an edge keeps its distance from the nearer side of the parent }
function TLayoutScaler.MapX(E, P0, P1: Integer): Integer;
begin
  if E * 2 <= P0 then Result := ScaleX(E)
  else Result := P1 - ScaleX(P0 - E);
end;

{ one line of text and its padding: edit, combo box, check box, label, status cell }
function TLayoutScaler.OneLine(It: TLayoutItem): Boolean;
begin
  Result := not (It.Control is TButton) and not (It.Control is TImage) and
    (It.R.Bottom - It.R.Top <= 2 * FBY0);
end;

{ a box that is as high as its content needs }
function TLayoutScaler.Wraps(It: TLayoutItem): Boolean;
var
  I: Integer;
begin
  Result := (It.Kids <> nil) and (It.Kids.Count > 0) and (It.Control.Align = alNone) and
    not (It.Control is TPageControl) and not (It.Control is TTabSheet) and not OneLine(It);
  if Result then
    for I := 0 to It.Kids.Count - 1 do
      if TLayoutItem(It.Kids[I]).Control.Align <> alNone then Result := False;
end;

function TLayoutScaler.Natural(It: TLayoutItem): Integer;
begin
  Result := VLayout(It.Kids, It.CH, -1, False) + (It.R.Bottom - It.R.Top - It.CH);
end;

function TLayoutScaler.HeightOf(It: TLayoutItem): Integer;
var
  C: TControl;
  H0: Integer;
begin
  C := It.Control;
  H0 := It.R.Bottom - It.R.Top;
  if (C is TCustomLabel) and TLabelCracker(C).AutoSize then
    Result := C.Height                  // the label has measured itself in the new font
  else if (C is TImage) or (H0 < FBY0) then Result := H0
  else if (C is TCustomLabel) and TLabelCracker(C).WordWrap then Result := ScaleY(H0)
  else if C is TButton then Result := SizeY(H0)
  else if OneLine(It) then Result := H0 + (FBY1 - FBY0)
  else if Wraps(It) then Result := Natural(It)
  else Result := ScaleY(H0);
end;

procedure TLayoutScaler.FlowRow(Line: TList; First, Last, PW0: Integer);
var
  M, X, X1, W, Gaps, Count: Integer;
  A, B: TLayoutItem;
begin
  A := TLayoutItem(Line[First]);
  B := TLayoutItem(Line[Last]);
  Count := Last - First + 1;
  if (A.R.Left * 4 < PW0) and ((PW0 - B.R.Right) * 4 < PW0) then
  begin
    { from side to side: the boxes share what the margins and the gaps leave }
    X := A.N.Left;
    X1 := B.N.Right;
    Gaps := 0;
    for M := First + 1 to Last do
      Inc(Gaps, ScaleX(TLayoutItem(Line[M]).R.Left - TLayoutItem(Line[M - 1]).R.Right));
    W := (X1 - X - Gaps) div Count;
    for M := First to Last do
    begin
      B := TLayoutItem(Line[M]);
      if M > First then Inc(X, ScaleX(B.R.Left - TLayoutItem(Line[M - 1]).R.Right));
      B.N.Left := X;
      if M = Last then B.N.Right := X1 else B.N.Right := X + W;
      X := B.N.Right;
    end;
  end
  else if A.R.Left <= PW0 - B.R.Right then
    { nearer to the left side: chained to the right }
    for M := First + 1 to Last do
    begin
      A := TLayoutItem(Line[M - 1]);
      B := TLayoutItem(Line[M]);
      OffsetRect(B.N, A.N.Right + ScaleX(B.R.Left - A.R.Right) - B.N.Left, 0);
    end
  else
    for M := Last - 1 downto First do
    begin
      A := TLayoutItem(Line[M]);
      B := TLayoutItem(Line[M + 1]);
      OffsetRect(A.N, B.N.Left - ScaleX(B.R.Left - A.R.Right) - A.N.Right, 0);
    end;
end;

{ equal controls of one kind next to each other in one row keep their gaps }
procedure TLayoutScaler.Rows(Kids: TList; PW0: Integer);
var
  I, J, K, Last, Gap: Integer;
  A, B: TLayoutItem;
  Line: TList;
begin
  for I := 0 to Kids.Count - 1 do TLayoutItem(Kids[I]).Seen := False;
  Line := TList.Create;
  try
    for I := 0 to Kids.Count - 1 do
    begin
      A := TLayoutItem(Kids[I]);
      if A.Seen or (A.Control.Align <> alNone) then Continue;
      Line.Clear;
      for J := 0 to Kids.Count - 1 do
      begin
        B := TLayoutItem(Kids[J]);
        if B.Seen or (B.Control.Align <> alNone) or (B.Control.ClassType <> A.Control.ClassType) or
          (B.R.Top <> A.R.Top) or (B.R.Bottom <> A.R.Bottom) or
          (Abs((B.R.Right - B.R.Left) - (A.R.Right - A.R.Left)) > 2) then Continue;
        B.Seen := True;
        K := 0;
        while (K < Line.Count) and (TLayoutItem(Line[K]).R.Left <= B.R.Left) do Inc(K);
        Line.Insert(K, B);
      end;
      K := 0;
      while K < Line.Count do
      begin
        Last := K;
        while Last + 1 < Line.Count do
        begin
          Gap := TLayoutItem(Line[Last + 1]).R.Left - TLayoutItem(Line[Last]).R.Right;
          if (Gap < 0) or (Gap > 2 * FBX0) then Break;
          Inc(Last);
        end;
        if Last > K then FlowRow(Line, K, Last, PW0);
        K := Last + 1;
      end;
    end;
  finally
    Line.Free;
  end;
end;

procedure TLayoutScaler.HLayout(Kids: TList; PW0, PW1: Integer);
var
  I, L, R, W, W0: Integer;
  It: TLayoutItem;
  C: TControl;
begin
  for I := 0 to Kids.Count - 1 do
  begin
    It := TLayoutItem(Kids[I]);
    C := It.Control;
    if C.Align <> alNone then Continue;
    W0 := It.R.Right - It.R.Left;
    L := MapX(It.R.Left, PW0, PW1);
    R := MapX(It.R.Right, PW0, PW1);
    if (C is TCustomLabel) and TLabelCracker(C).AutoSize then
      R := L + C.Width
    else
    begin
      if C is TImage then W := W0
      else if W0 * 2 <= PW0 then W := SizeX(W0)
      else W := R - L;
      if It.R.Left <= PW0 - It.R.Right then R := L + W else L := R - W;
    end;
    It.N.Left := L;
    It.N.Right := R;
  end;
  Rows(Kids, PW0);
end;

{ Lays the controls out vertically; PH1 is the new client height of the parent, or -1 when
  the parent is as high as its content needs. Returns that height. }
function TLayoutScaler.VLayout(Kids: TList; PH0, PH1: Integer; Flat: Boolean): Integer;
var
  I, J, K, H, Gap, Best, Last, RowTop, Low0, Low1: Integer;
  It, P, Up: TLayoutItem;
  Order: TList;
  C: TControl;
begin
  Result := PH1;
  Order := TList.Create;
  try
    { heights; the order from the top }
    for I := 0 to Kids.Count - 1 do
    begin
      It := TLayoutItem(Kids[I]);
      It.Follows := nil;
      C := It.Control;
      if C.Align <> alNone then Continue;
      H := HeightOf(It);
      if Flat then It.N.Top := It.R.Top else It.N.Top := ScaleY(It.R.Top);
      It.N.Bottom := It.N.Top + H;
      if (C is TCustomLabel) and (TLabelCracker(C).FocusControl <> nil) then
      begin
        P := Find(TLabelCracker(C).FocusControl);
        if (P <> nil) and (Kids.IndexOf(P) >= 0) and (Abs(It.R.Top - P.R.Top) <= 6) then It.Follows := P;
      end;
      J := 0;
      while (J < Order.Count) and (TLayoutItem(Order[J]).R.Top <= It.R.Top) do Inc(J);
      Order.Insert(J, It);
    end;
    if not Flat then
    begin
      { boxes side by side stay equally high }
      for I := 0 to Order.Count - 1 do
      begin
        It := TLayoutItem(Order[I]);
        if not Wraps(It) then Continue;
        for J := 0 to Order.Count - 1 do
        begin
          P := TLayoutItem(Order[J]);
          if (P <> It) and Wraps(P) and (P.R.Top = It.R.Top) and (P.R.Bottom = It.R.Bottom) and
            (P.N.Bottom - P.N.Top > It.N.Bottom - It.N.Top) then
            It.N.Bottom := It.N.Top + (P.N.Bottom - P.N.Top);
        end;
      end;
      { every control hangs below its nearest neighbour above; the controls of one row (one
        top in the design) keep one top }
      I := 0;
      while I < Order.Count do
      begin
        Last := I;
        while (Last + 1 < Order.Count) and
          (TLayoutItem(Order[Last + 1]).R.Top = TLayoutItem(Order[I]).R.Top) do Inc(Last);
        RowTop := -MaxInt;
        for K := I to Last do
        begin
          It := TLayoutItem(Order[K]);
          if It.Follows <> nil then Continue;
          Up := nil;
          Best := MaxInt;
          for J := 0 to I - 1 do
          begin
            P := TLayoutItem(Order[J]);
            if P.Follows <> nil then Continue;
            Gap := It.R.Top - P.R.Bottom;
            if (Gap >= 0) and (Gap < Best) and (P.R.Left < It.R.Right) and (It.R.Left < P.R.Right) then
            begin
              Best := Gap;
              Up := P;
            end;
          end;
          if Up <> nil then H := Up.N.Bottom + ScaleY(Best) else H := It.N.Top;
          if H > RowTop then RowTop := H;
        end;
        if RowTop > -MaxInt then
          for K := I to Last do
          begin
            It := TLayoutItem(Order[K]);
            if It.Follows = nil then OffsetRect(It.N, 0, RowTop - It.N.Top);
          end;
        I := Last + 1;
      end;
    end;
    { a label stays on the text line of the control it belongs to }
    for I := 0 to Order.Count - 1 do
    begin
      It := TLayoutItem(Order[I]);
      if It.Follows <> nil then
        OffsetRect(It.N, 0, It.Follows.N.Top + (It.R.Top - It.Follows.R.Top) - It.N.Top);
    end;
    if PH1 >= 0 then
    begin
      { a parent of a given size: what is anchored to its bottom follows it }
      for I := 0 to Order.Count - 1 do
      begin
        It := TLayoutItem(Order[I]);
        if akBottom in It.Control.Anchors then
          if akTop in It.Control.Anchors then
            It.N.Bottom := PH1 - ScaleY(PH0 - It.R.Bottom)
          else
            OffsetRect(It.N, 0, PH1 - ScaleY(PH0 - It.R.Bottom) - It.N.Bottom);
      end;
    end
    else if Order.Count > 0 then
    begin
      { as high as the content needs: the lowest control and the padding below it }
      Low0 := 0;
      Low1 := 0;
      for I := 0 to Order.Count - 1 do
      begin
        It := TLayoutItem(Order[I]);
        if It.R.Bottom > Low0 then Low0 := It.R.Bottom;
        if It.N.Bottom > Low1 then Low1 := It.N.Bottom;
      end;
      { a control of the design may reach below the parent (Delphi's Tool Options): no margin then }
      if Low0 > PH0 then Low0 := PH0;
      if Flat then Result := Low1 + (PH0 - Low0) else Result := Low1 + ScaleY(PH0 - Low0);
    end
    else
      Result := ScaleY(PH0);
  finally
    Order.Free;
  end;
end;

{ Lays out the controls of Parent, whose new client size is PW1 x PH1 (PH1 = -1: as high as
  the content needs), and then what is inside them. Returns the client height. The new size
  is passed down rather than read from the controls: while the form's alignment is disabled,
  aligned controls and tab sheets still have their old size. }
function TLayoutScaler.Layout(Parent: TWinControl; Kids: TList; PW0, PH0, PW1, PH1: Integer): Integer;
var
  I, W, H: Integer;
  It: TLayoutItem;
  C: TControl;
  Flat: Boolean;
begin
  Flat := not (Parent is TCustomForm) and (PH0 <= 2 * FBY0);
  HLayout(Kids, PW0, PW1);
  Result := VLayout(Kids, PH0, PH1, Flat);
  for I := 0 to Kids.Count - 1 do
  begin
    It := TLayoutItem(Kids[I]);
    C := It.Control;
    if (C.Align = alNone) and not (C is TTabSheet) then
      C.SetBounds(It.N.Left, It.N.Top, It.N.Right - It.N.Left, It.N.Bottom - It.N.Top);
  end;
  for I := 0 to Kids.Count - 1 do
  begin
    It := TLayoutItem(Kids[I]);
    if It.Kids = nil then Continue;
    C := It.Control;
    if (C.Align <> alNone) or (C is TTabSheet) then
    begin
      { placed by its parent: it grows with the parent in the directions it is stretched }
      W := It.CW;
      H := It.CH;
      if (C is TTabSheet) or (C.Align in [alClient, alTop, alBottom]) then Inc(W, PW1 - PW0);
      if (C is TTabSheet) or (C.Align in [alClient, alLeft, alRight]) then Inc(H, Result - PH0);
      Layout(TWinControl(C), It.Kids, It.CW, It.CH, W, H);
    end
    else if Wraps(It) then
      Layout(TWinControl(C), It.Kids, It.CW, It.CH,
        It.N.Right - It.N.Left - (It.R.Right - It.R.Left - It.CW), -1)
    else
      Layout(TWinControl(C), It.Kids, It.CW, It.CH,
        It.N.Right - It.N.Left - (It.R.Right - It.R.Left - It.CW),
        It.N.Bottom - It.N.Top - (It.R.Bottom - It.R.Top - It.CH));
  end;
end;

{ The bounds of the layout once more, after the form has its final size: a control anchored to
  the bottom or the right was moved again by the VCL when the form grew (its anchor rules were
  those of the old size); setting its bounds now also gives it the rules of the new size. }
procedure TLayoutScaler.Reapply(Kids: TList);
var
  I: Integer;
  It: TLayoutItem;
  C: TControl;
begin
  for I := 0 to Kids.Count - 1 do
  begin
    It := TLayoutItem(Kids[I]);
    C := It.Control;
    if (C.Align = alNone) and not (C is TTabSheet) and (C.Anchors <> [akLeft, akTop]) then
      C.SetBounds(It.N.Left, It.N.Top, It.N.Right - It.N.Left, It.N.Bottom - It.N.Top);
    if It.Kids <> nil then Reapply(It.Kids);
  end;
end;

{ a control with a font of its own (a bold title) keeps the style and gets the UI font }
procedure ApplyOwnFonts(Parent: TWinControl);
var
  I: Integer;
  C: TControl;
begin
  for I := 0 to Parent.ControlCount - 1 do
  begin
    C := Parent.Controls[I];
    if not TControlAccess(C).ParentFont then UIApplyFont(TControlAccess(C).Font);
    if C is TWinControl then ApplyOwnFonts(TWinControl(C));
  end;
end;

procedure UIReduceFlicker(Root: TWinControl);
var
  I: Integer;
begin
  for I := 0 to Root.ControlCount - 1 do UIReduceFlickerOf(Root.Controls[I]);
end;

{ List and tree views need nothing here: the modernized VCL paints them double-buffered and
  erases nothing first (ComCtrls.DoubleBufferedViews), in Windows Explorer's look
  (ExplorerThemeViews). }
procedure UIReduceFlickerOf(C: TControl);
begin
  if csDesigning in C.ComponentState then Exit;          // a form being designed is the user's
  if (C is TCustomTabControl) or (C is TCustomListBox) or (C is TCustomStatusBar) then
    TWinControl(C).DoubleBuffered := True;
  if C is TCustomListBox then UITrackListWidth(TCustomListBox(C));
  if (C is TCustomListView) or (C is TCustomTreeView) then UIPlainRows(TWinControl(C));
  if C is TToolBar then UIModernToolBar(TToolBar(C));
  if C is TWinControl then UIReduceFlicker(TWinControl(C));
end;

{ --- window procedure hooks ------------------------------------------------------------------ }

{ TUIWindowHook (interface): the appearance's hooks are at most one of a class per control
  (UIFindHook) }
constructor TUIWindowHook.Create(AControl: TWinControl; Active: Boolean);
begin
  inherited Create(AControl);
  FControl := AControl;
  if Active then
  begin
    FOldProc := FControl.WindowProc;
    FControl.WindowProc := Hook;
  end;
end;

destructor TUIWindowHook.Destroy;
var
  P: TWndMethod;
  I: Integer;
  H: TUIWindowHook;
begin
  if Assigned(FOldProc) then
  begin
    P := FControl.WindowProc;
    if TMethod(P).Data = Self then
      FControl.WindowProc := FOldProc
    else
      { freed before a hook installed after it: that hook passes the messages on to this one's
        procedure from now on - it would call into the freed object otherwise }
      for I := 0 to FControl.ComponentCount - 1 do
        if (FControl.Components[I] <> Self) and (FControl.Components[I] is TUIWindowHook) then
        begin
          H := TUIWindowHook(FControl.Components[I]);
          if Assigned(H.FOldProc) and (TMethod(H.FOldProc).Data = Self) then H.FOldProc := FOldProc;
        end;
  end;
  inherited Destroy;
end;

function UIFindHook(Control: TWinControl; AClass: TUIWindowHookClass): TUIWindowHook;
var
  I: Integer;
begin
  for I := 0 to Control.ComponentCount - 1 do
    if Control.Components[I] is AClass then
    begin
      Result := TUIWindowHook(Control.Components[I]);
      Exit;
    end;
  Result := nil;
end;

type
  TWindowVisitParam = record
    Visit: TUIWindowVisit;
    Data: Pointer;
  end;
  PWindowVisitParam = ^TWindowVisitParam;

function VisitChildWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
begin
  if GetWindowThreadProcessId(Wnd, nil) = GetCurrentThreadId then
    PWindowVisitParam(Param).Visit(Wnd, PWindowVisitParam(Param).Data);
  Result := True;
end;

function VisitTopWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
begin
  PWindowVisitParam(Param).Visit(Wnd, PWindowVisitParam(Param).Data);
  EnumChildWindows(Wnd, @VisitChildWindow, Param);
  Result := True;
end;

procedure UIEachThreadWindow(Visit: TUIWindowVisit; Data: Pointer);
var
  P: TWindowVisitParam;
begin
  P.Visit := Visit;
  P.Data := Data;
  EnumThreadWindows(GetCurrentThreadId, @VisitTopWindow, LPARAM(@P));
end;

{ The regions VirtualQuery reported during one walk of the windows (UIUnloadModule's mending), so that
  the checks of thousands of components and hooks take a system call per region, not per address. On
  only while nothing frees memory; a region's answer holds for every address inside it. }
type
  TRegionAnswer = record
    First, Last: Cardinal;
    Readable: Boolean;
  end;

var
  RegionCacheOn: Boolean;
  RegionCache: array[0..63] of TRegionAnswer;
  RegionCacheCount, RegionCacheNext: Integer;

procedure RegionCacheStart;
begin
  RegionCacheCount := 0;
  RegionCacheNext := 0;
  RegionCacheOn := True;
end;

procedure RegionCacheStop;
begin
  RegionCacheOn := False;
  RegionCacheCount := 0;
end;

{ Size bytes at P committed and readable }
function Readable(P: Pointer; Size: Cardinal): Boolean;

  function At(A: Cardinal): Boolean;
  var
    M: TMemoryBasicInformation;
    I: Integer;
  begin
    Result := False;
    if A < $10000 then Exit;
    if RegionCacheOn then
      for I := 0 to RegionCacheCount - 1 do
        if (A >= RegionCache[I].First) and (A <= RegionCache[I].Last) then
        begin
          Result := RegionCache[I].Readable;
          Exit;
        end;
    if VirtualQuery(Pointer(A), M, SizeOf(M)) <> SizeOf(M) then Exit;
    Result := (M.State = MEM_COMMIT) and (M.Protect and (PAGE_NOACCESS or PAGE_GUARD) = 0) and (M.Protect <> 0);
    if RegionCacheOn and (M.RegionSize > 0) then
    begin
      RegionCache[RegionCacheNext].First := Cardinal(M.BaseAddress);
      RegionCache[RegionCacheNext].Last := Cardinal(M.BaseAddress) + M.RegionSize - 1;
      RegionCache[RegionCacheNext].Readable := Result;
      RegionCacheNext := (RegionCacheNext + 1) mod Length(RegionCache);
      if RegionCacheCount < Length(RegionCache) then Inc(RegionCacheCount);
    end;
  end;

begin
  Result := At(Cardinal(P)) and At(Cardinal(P) + Size - 1);
end;

function UIObjectAlive(Obj: TObject): Boolean;
var
  V: Pointer;
begin
  Result := False;
  if not Readable(Obj, SizeOf(Pointer)) then Exit;
  V := PPointer(Obj)^;
  { the class's part before its methods, from vmtSelfPtr on, which InheritsFrom and ClassName read }
  if not Readable(Pointer(Integer(V) + vmtSelfPtr), -vmtSelfPtr) then Exit;
  Result := PPointer(Integer(V) + vmtSelfPtr)^ = V;
end;

{ a link of a hook chain: its code still loaded and its object (the hook) still there }
function LinkAlive(const M: TWndMethod): Boolean;
begin
  Result := Readable(TMethod(M).Code, 1) and ((TMethod(M).Data = nil) or UIObjectAlive(TObject(TMethod(M).Data)));
end;

{ UIUnloadModule's mending of one window. A dead link of the control's chain is replaced with what
  lies under it of the IDE's own - its next hook (the control's hooks in the order they were made),
  else the control's WndProc -: what the dead hook passed its messages on to is not known. A
  component that is gone is not looked at. Called by Windows (EnumThreadWindows): no exception
  leaves it. }
procedure MendWindow(Wnd: HWND; Data: Pointer);
var
  C: TWinControl;
  Comp: TComponent;
  H: TUIWindowHook;
  Below: TWndMethod;
  I: Integer;
begin
  try
    C := FindControl(Wnd);
    if C = nil then Exit;
    if not UIObjectAlive(C) then
    begin
      if IsWindowUnicode(Wnd) then SetWindowLongW(Wnd, GWL_WNDPROC, Longint(@DefWindowProcW))
      else SetWindowLongA(Wnd, GWL_WNDPROC, Longint(@DefWindowProcA));
      Exit;
    end;
    Below := TWinControlAccess(C).WndProc;
    for I := 0 to C.ComponentCount - 1 do
    begin
      Comp := C.Components[I];
      if not UIObjectAlive(Comp) or not (Comp is TUIWindowHook) then Continue;
      H := TUIWindowHook(Comp);
      if not Assigned(H.FOldProc) then Continue;
      if not LinkAlive(H.FOldProc) then H.FOldProc := Below;
      Below := H.Hook;
    end;
    if not LinkAlive(C.WindowProc) then C.WindowProc := Below;
  except
    { the report allocates and frees memory: the regions found so far may no longer hold }
    RegionCacheStop;
    ReportCaughtError('a window mended after a module was unloaded');
  end;
end;

{ System's ExceptProc while a module is unloaded: an exception its finalization lets go goes into
  the log instead of SysUtils.ExceptHandler's box; the finalization ends with Halt as there }
procedure UnloadExceptHandler(ExceptObject: TObject; ExceptAddr: Pointer);
begin
  ReportCaughtError('the finalization of a module being unloaded', ExceptObject);
  Halt(1);
end;

procedure UIFreeModuleForms(Module: HMODULE; const Context: string);
var
  Found: TList;
  F: TCustomForm;
  I, J: Integer;
begin
  Found := TList.Create;
  try
    for I := 0 to Screen.CustomFormCount - 1 do
    begin
      F := Screen.CustomForms[I];
      if UIObjectAlive(F) and (HMODULE(FindClassHInstance(F.ClassType)) = Module) then Found.Add(F);
    end;
    for I := Found.Count - 1 downto 0 do
      try
        for J := 0 to Screen.CustomFormCount - 1 do
          if Screen.CustomForms[J] = Found[I] then
          begin
            Screen.CustomForms[J].Free;
            Break;
          end;
      except
        ReportCaughtError(Context);
      end;
  finally
    Found.Free;
  end;
end;

procedure UIUnloadModule(Module: HMODULE; Package: Boolean);
var
  OldExceptProc: Pointer;
  Name: array[0..MAX_PATH] of Char;
begin
  UIFreeModuleForms(Module, 'a form of a module being unloaded, freed');
  OldExceptProc := ExceptProc;
  ExceptProc := @UnloadExceptHandler;
  try
    if Package then UnloadPackage(Module)
    else FreeLibrary(Module);
  finally
    ExceptProc := OldExceptProc;
    { the list entry UIMenusOffDesktop stopped at may have gone with the module: the next call goes over them all }
    OffDesktopDoneTo := nil;
    { a module still loaded (another load of it holds it) keeps its hooks: they are live }
    if GetModuleFileName(Module, Name, Length(Name)) = 0 then
    begin
      RegionCacheStart;
      try
        UIEachThreadWindow(MendWindow, nil);
      finally
        RegionCacheStop;
      end;
    end;
  end;
end;

{ --- the end of a press without a change (Esc, the mouse taken away) --------------------------- }

type
  TPressGuard = class(TUIWindowHook)
  private
    FOnCancel: TNotifyEvent;
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TPressGuard.Hook(var Message: TMessage);
begin
  case Message.Msg of
    CN_KEYDOWN:
      if UIPressEscape(FControl, TWMKey(Message)) then
      begin
        if Assigned(FOnCancel) then FOnCancel(FControl);
        Message.Result := 1;
        Exit;
      end;
    WM_CAPTURECHANGED:
      begin
        FOldProc(Message);
        if UICaptureLost(FControl, Message) and Assigned(FOnCancel) then FOnCancel(FControl);
        Exit;
      end;
  end;
  FOldProc(Message);
end;

procedure UIOnPressCancel(Control: TWinControl; OnCancel: TNotifyEvent);
var
  G: TPressGuard;
begin
  G := TPressGuard(UIFindHook(Control, TPressGuard));
  if G = nil then G := TPressGuard.Create(Control, True);
  G.FOnCancel := OnCancel;
end;

{ --- a flat line under a control (the tool bar host) or above it (a status line) -------------- }

type
  { in the non-client area: the control's layout and its automatic size stay as they are }
  TEdgeLine = class(TUIWindowHook)
  private
    FTop: Boolean;                 // the line above the client area, else under it
    FPadding: Integer;             // between the line and the window's edge
    FMargin: Integer;              // between the client area and the line
    FFarMargin: Integer;           // on the client area's other side (above it for a line under it)
    FSideMargin: Integer;          // left and right of it
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TEdgeLine.Hook(var Message: TMessage);
var
  DC: HDC;
  R: TRect;
  Line: Integer;
begin
  FOldProc(Message);
  case Message.Msg of
    WM_NCCALCSIZE:     { the first rectangle, in both forms of the message: the client area }
      with PRect(Message.LParam)^ do
      begin
        Inc(Left, FSideMargin);
        Dec(Right, FSideMargin);
        if FTop then
        begin
          Inc(Top, FMargin + 1 + FPadding);
          Dec(Bottom, FFarMargin);
        end
        else
        begin
          Inc(Top, FFarMargin);
          Dec(Bottom, FMargin + 1 + FPadding);
        end;
      end;
    WM_NCPAINT:
      begin
        DC := GetWindowDC(FControl.Handle);
        if DC = 0 then Exit;
        try
          GetWindowRect(FControl.Handle, R);
          OffsetRect(R, -R.Left, -R.Top);
          { the margin around the client area, the line, the padding beyond the line }
          if FTop then Line := FPadding else Line := R.Bottom - 1 - FPadding;
          SaveDC(DC);
          try
            if FTop then
              ExcludeClipRect(DC, FSideMargin, Line + 1 + FMargin, R.Right - FSideMargin, R.Bottom - FFarMargin)
            else ExcludeClipRect(DC, FSideMargin, FFarMargin, R.Right - FSideMargin, Line - FMargin);
            UIFill(DC, R, TControlAccess(FControl).Color);
            FillRect(DC, Rect(R.Left, Line, R.Right, Line + 1), GetSysColorBrush(COLOR_BTNSHADOW));
          finally
            RestoreDC(DC, -1);
          end;
        finally
          ReleaseDC(FControl.Handle, DC);
        end;
      end;
  end;
end;

procedure UIFrameChanged(Control: TWinControl);
begin
  if Control.HandleAllocated then
    SetWindowPos(Control.Handle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or
      SWP_NOZORDER or SWP_NOACTIVATE);
end;

procedure EdgeLine(Control: TWinControl; Top: Boolean; Padding, Margin, SideMargin, FarMargin: Integer);
var
  E: TEdgeLine;
begin
  E := TEdgeLine(UIFindHook(Control, TEdgeLine));
  if E = nil then E := TEdgeLine.Create(Control, True);
  E.FTop := Top;
  E.FPadding := Padding;
  E.FMargin := Margin;
  if SideMargin < 0 then SideMargin := Margin;
  E.FSideMargin := SideMargin;
  if FarMargin < 0 then FarMargin := Margin;
  E.FFarMargin := FarMargin;
  UIFrameChanged(Control);
end;

procedure UIBottomBorder(Control: TWinControl; Padding: Integer; Margin: Integer; SideMargin: Integer;
  TopMargin: Integer);
begin
  EdgeLine(Control, False, Padding, Margin, SideMargin, TopMargin);
end;

procedure UITopBorder(Control: TWinControl; Padding: Integer; Margin: Integer);
begin
  EdgeLine(Control, True, Padding, Margin, -1, -1);
end;

procedure UIPageBar(Bar: TWinControl);
const
  Margin = 2;
var
  I, H, CH: Integer;
  C: TControl;
begin
  { as high as what it holds: a tool bar's buttons, an edit }
  if Bar is TToolBar then H := TToolBar(Bar).ButtonHeight
  else
  begin
    H := 0;
    for I := 0 to Bar.ControlCount - 1 do
    begin
      C := Bar.Controls[I];
      if C is TToolBar then CH := TToolBar(C).ButtonHeight else CH := C.Height;
      if CH > H then H := CH;
    end;
  end;
  TControlAccess(Bar).Color := UIBarColor;
  TControlAccess(Bar).AutoSize := False;
  UIBottomBorder(Bar, 0, Margin);
  Bar.Height := H + 2 * Margin + 1;
  if not (Bar is TToolBar) then UICentreChildren(Bar, H);
end;

procedure UICentreChildren(Strip: TWinControl; H: Integer);
var
  I: Integer;
  C: TControl;
begin
  for I := 0 to Strip.ControlCount - 1 do
  begin
    C := Strip.Controls[I];
    if C is TToolBar then C.Top := (H - TToolBar(C).ButtonHeight) div 2 else C.Top := (H - C.Height) div 2;
  end;
end;

{ Its text changes as one works (the pixel under the mouse, the caret): the strip paints itself
  whole through a buffer, nothing erased on the screen - with its parent's ground (a themed
  panel's) the label's place was erased on the screen at each change, through the page, before
  its text came: it flickered }
procedure UIPageStatus(Status: TWinControl);
begin
  { no ParentBackground in D6's VCL: the control fills with its own Color }
  Status.DoubleBuffered := True;
  UITopBorder(Status, 0);
  Status.Height := Status.Height + 1;
end;

{ --- horizontal tracking of list boxes ------------------------------------------------------- }

const
  RowMargin = 2;           // before a row's text and after it (TCustomListBox.DrawItem)

{ --- the dotted focus rectangle of lists and trees ------------------------------------------------ }

{ Wnd's focus rectangle hidden by its window's UI state }
procedure HideFocusRect(Wnd: HWND);
begin
  SendMessage(Wnd, WM_UPDATEUISTATE, MakeWParam(UIS_SET, UISF_HIDEFOCUS), 0);
end;

{ Message, a WM_UPDATEUISTATE / WM_CHANGEUISTATE, without the showing of the focus rectangle that a key press
  asks for; False: nothing is left to pass on }
function KeepFocusRectHidden(var Message: TMessage): Boolean;
begin
  if LoWord(Message.WParam) = UIS_CLEAR then
    Message.WParam := MakeWParam(UIS_CLEAR, HiWord(Message.WParam) and not UISF_HIDEFOCUS);
  Result := HiWord(Message.WParam) <> 0;
end;

type
  { a list or tree view's rows without the focus rectangle and the highlight under the pointer (UIPlainRows) }
  TPlainRowsHook = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

{ The view's own drawing shows the focused row's rectangle whatever the UI state says (the Explorer theme's list
  views): every row is drawn without its focus and hot flags (NM_CUSTOMDRAW's CDIS_FOCUS, CDIS_HOT, which the view
  reads back after the item's notification), the rows asked for when the view's own handlers do not ask for them.
  The theme's highlight under the pointer is the list view's own: it starts it from a mouse move, in an active window.
  A move without a button down reaches the VCL (hints, OnMouseMove) but not the view's window procedure - the VCL's
  DefaultHandler calls DefWndProc, Windows' plain one for that call -; a move with a button down (a drag, a rubber
  band) reaches it as before.
  The characters of Enter, Ctrl+Enter and Esc go no further: the view's incremental search finds no row for them and
  beeps, and the view's commands of these keys run on their WM_KEYDOWN (OnKeyDown, NM_RETURN) - a name being edited
  has a window of its own }
procedure TPlainRowsHook.Hook(var Message: TMessage);
var
  CD: PNMCustomDraw;
  Own: Pointer;
begin
  case Message.Msg of
    WM_CHAR:
      if not (TWMChar(Message).CharCode in [13, 10, 27]) then FOldProc(Message);
    WM_SETFOCUS:
      begin
        HideFocusRect(FControl.Handle);
        FOldProc(Message);
      end;
    WM_UPDATEUISTATE, WM_CHANGEUISTATE:
      if KeepFocusRectHidden(Message) then FOldProc(Message);
    WM_MOUSEMOVE:
      if (FControl is TCustomListView) and
        (TWMMouse(Message).Keys and (MK_LBUTTON or MK_RBUTTON or MK_MBUTTON) = 0) then
      begin
        Own := TWinControlAccess(FControl).DefWndProc;
        TWinControlAccess(FControl).DefWndProc := @DefWindowProc;
        try
          FOldProc(Message);
        finally
          TWinControlAccess(FControl).DefWndProc := Own;
        end;
      end
      else
        FOldProc(Message);
    CN_NOTIFY:
      if TWMNotify(Message).NMHdr^.code = NM_CUSTOMDRAW then
      begin
        CD := PNMCustomDraw(TWMNotify(Message).NMHdr);
        if CD^.dwDrawStage = CDDS_ITEMPREPAINT then CD^.uItemState := CD^.uItemState and not (CDIS_FOCUS or CDIS_HOT);
        FOldProc(Message);
        if CD^.dwDrawStage = CDDS_PREPAINT then Message.Result := Message.Result or CDRF_NOTIFYITEMDRAW;
      end
      else
        FOldProc(Message);
  else
    FOldProc(Message);
  end;
end;

procedure UIPlainRows(View: TWinControl);
begin
  if UIFindHook(View, TPlainRowsHook) <> nil then Exit;
  TPlainRowsHook.Create(View, True);
  if View.HandleAllocated then HideFocusRect(View.Handle);
end;

type
  TListBoxAccess = class(TCustomListBox);

  { owned by its list: takes the list's window procedure and follows the rows drawn (FOldProc
    nil: the list does not track - UINoListTracking). A list box gives an owner-drawn row the
    whole range (rcItem from 0) and scrolls the drawing, so the rows' painting stays as it is. }
  TListTracker = class(TUIWindowHook)
  private
    FList: TCustomListBox;
    FHeader: TWinControl;
    FWidest: Integer;      // the right end of the widest row drawn since the list was emptied
    FExtent: Integer;      // the range the list has
    FReported: Boolean;    // the row being drawn said where it ends (UIListRowWidth)
    FPosted: Boolean;      // a new range is on its way to the list
    FScrollPos: Integer;   // where the header was placed
    FNoPad: Boolean;       // rows as the list sets them (UINoListPadding)
    FDrawsRows: Boolean;   // a plain list box made owner-drawn: the tracker draws its rows
    FOwnRange: Boolean;    // the list's own code sets its range: not measured any more
    FSetting: Boolean;     // the range being set is the tracker's
    FAnchorPending: Boolean; // the header and the list keep their alignment until the list has its window
    function RowHeight: Integer;
    procedure DrawRow(DIS: PDrawItemStruct);
    function TextRight(DC: HDC; Left, Index: Integer): Integer;
    procedure Grow(Right: Integer);
    procedure SetExtent;
    procedure Restart;
    procedure MeasureShown;
    procedure PaintBuffered;
    procedure PlaceHeader;
    procedure AnchorHeader;
    procedure ChooseAt(const P: TPoint);
  protected
    procedure Hook(var Message: TMessage); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AList: TCustomListBox; Track: Boolean); reintroduce;
  end;

var
  TrackMsg: Cardinal;      // posted to a list after a wider row was drawn

function FindTracker(List: TCustomListBox): TListTracker;
begin
  Result := TListTracker(UIFindHook(List, TListTracker));
end;

constructor TListTracker.Create(AList: TCustomListBox; Track: Boolean);
begin
  inherited Create(AList, Track);
  FList := AList;
  if Track and (TrackMsg = 0) then TrackMsg := RegisterWindowMessage('D6Studio.ListTracking');
end;

{ the text of the list's font and UIListPadY above and below it }
function TListTracker.RowHeight: Integer;
begin
  Result := UIFontHeight(TListBoxAccess(FList).Font) + 2 * UIListPadY;
end;

{ a row of a plain list box: as Windows draws it, the text centred in the padded row }
procedure TListTracker.DrawRow(DIS: PDrawItemStruct);
begin
  if Integer(DIS^.itemID) < 0 then UIFill(DIS^.hDC, DIS^.rcItem, TListBoxAccess(FList).Color)
  else UIDrawListRow(FList, DIS^.hDC, DIS^.rcItem, FList.Items[DIS^.itemID], DIS^.itemState and ODS_SELECTED <> 0);
end;

procedure UIListRowColors(List: TCustomListBox; Selected: Boolean; out Back, Fore: TColor);
begin
  if Selected then
  begin
    Back := clHighlight;
    Fore := clHighlightText;
  end
  else
  begin
    Back := TListBoxAccess(List).Color;
    if List.Enabled then Fore := TListBoxAccess(List).Font.Color else Fore := clGrayText;
  end;
end;

procedure UIDrawListRow(List: TCustomListBox; DC: HDC; const R: TRect; const Text: string; Selected: Boolean);
var
  T: TRect;
  Back, Fore: TColor;
  Old: HGDIOBJ;
begin
  UIListRowColors(List, Selected, Back, Fore);
  UIFill(DC, R, Back);
  Old := SelectObject(DC, TListBoxAccess(List).Font.Handle);
  try
    T := R;
    Inc(T.Left, 2);
    UIText(DC, Text, T, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX, Fore);
    UIListRowWidth(List, T.Left + UITextWidth(DC, Text));
  finally
    SelectObject(DC, Old);
  end;
end;

procedure TListTracker.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FHeader) then FHeader := nil;
end;

function TListTracker.TextRight(DC: HDC; Left, Index: Integer): Integer;
var
  Old: HFONT;
begin
  Old := SelectObject(DC, TListBoxAccess(FList).Font.Handle);
  Result := Left + RowMargin + UITextWidth(DC, FList.Items[Index]);
  SelectObject(DC, Old);
end;

procedure TListTracker.Grow(Right: Integer);
begin
  if FOwnRange then Exit;
  Inc(Right, RowMargin);
  if Right <= FWidest then Exit;
  FWidest := Right;
  { set after the painting: a new range shows the scroll bar, which paints the list again }
  if not FPosted and FList.HandleAllocated then
  begin
    FPosted := True;
    PostMessage(FList.Handle, TrackMsg, 0, 0);
  end;
end;

procedure TListTracker.SetExtent;
begin
  if FOwnRange or (FWidest = FExtent) or not FList.HandleAllocated then Exit;
  FExtent := FWidest;
  FSetting := True;
  try
    SendMessage(FList.Handle, LB_SETHORIZONTALEXTENT, FExtent, 0);
  finally
    FSetting := False;
  end;
end;

procedure TListTracker.Restart;
begin
  FWidest := 0;
  SetExtent;
end;

{ the rows a list box draws itself (no owner drawing): those in view, after each painting }
procedure TListTracker.MeasureShown;
var
  DC: HDC;
  First, Last, H, I: Integer;
begin
  H := SendMessage(FList.Handle, LB_GETITEMHEIGHT, 0, 0);
  if (FList.Items.Count = 0) or (H <= 0) then Exit;
  First := SendMessage(FList.Handle, LB_GETTOPINDEX, 0, 0);
  Last := First + FList.ClientHeight div H;
  if Last >= FList.Items.Count then Last := FList.Items.Count - 1;
  DC := GetDC(FList.Handle);
  try
    for I := First to Last do Grow(TextRight(DC, 0, I));
  finally
    ReleaseDC(FList.Handle, DC);
  end;
end;

{ The VCL's double buffering (TWinControl.WMPaint), but the rows are painted by the list box:
  the VCL paints them itself into a buffer (TCustomListBox.WMPaint with a DC) - not scrolled
  sideways (old and new text mixed), every row as unselected, and row 0 also of an empty list.
  The list box draws them scrolled, through a window origin moved by the scroll position, and
  leaves the DC so: the origin goes back before the buffer is copied. }
procedure TListTracker.PaintBuffered;
var
  DC: HDC;
  B: TUIBuffer;
  PS: TPaintStruct;
  SaveDpi: Integer;
begin
  { the theme's parts for the monitor of the list, as the VCL's WMPaint (which this takes the place
    of) gives them - a TCheckListBox's check glyphs on a monitor of another DPI }
  SaveDpi := Themes.GetThemePaintDpi;
  Themes.SetThemePaintDpi(GetControlDpi(FList));
  try
    DC := BeginPaint(FList.Handle, PS);
    try
      if UIBufferBegin(DC, FList.ClientRect, B) then
      try
        FList.Perform(WM_ERASEBKGND, B.MemDC, B.MemDC);
        CallWindowProc(TListBoxAccess(FList).DefWndProc, FList.Handle, WM_PAINT, B.MemDC, 0);
        UIBufferCopy(B);
      finally
        UIBufferFree(B);
      end;
    finally
      EndPaint(FList.Handle, PS);
    end;
  finally
    Themes.SetThemePaintDpi(SaveDpi);
  end;
end;

procedure TListTracker.PlaceHeader;
begin
  FScrollPos := GetScrollPos(FList.Handle, SB_HORZ);
  FHeader.SetBounds(FList.Left - FScrollPos, FHeader.Top, FList.Width + FScrollPos, FHeader.Height);
end;

{ The header moves left with the rows: neither may be aligned any more - both are anchored to the
  parent instead. Done once the parent has its window: anchors set before take a parent without a
  window at its outer size, so in a bordered parent they would leave both short by its border. A
  list that filled its parent fills its client area under the header, the header its width. }
procedure TListTracker.AnchorHeader;
var
  LR, HR: TRect;
begin
  FAnchorPending := False;
  if FHeader = nil then Exit;
  LR := FList.BoundsRect;
  HR := FHeader.BoundsRect;
  if (FList.Align = alClient) and (FList.Parent <> nil) then
  begin
    LR := FList.Parent.ClientRect;
    if HR.Bottom > LR.Top then LR.Top := HR.Bottom;
    HR.Left := LR.Left;
    HR.Right := LR.Right;
  end;
  FHeader.Align := alNone;
  FList.Align := alNone;
  FHeader.BoundsRect := HR;
  FList.BoundsRect := LR;
  FHeader.Anchors := [akLeft, akTop, akRight];
  FList.Anchors := [akLeft, akTop, akRight, akBottom];
  PlaceHeader;
end;

procedure TListTracker.Hook(var Message: TMessage);
var
  DIS: PDrawItemStruct;
begin
  if Message.Msg = TrackMsg then
  begin
    FPosted := False;
    if FAnchorPending then AnchorHeader;
    SetExtent;
    Exit;
  end;
  case Message.Msg of
    CN_DRAWITEM:
      begin
        DIS := TWMDrawItem(Message).DrawItemStruct;
        { an empty list with the focus asks for row 0 (its focus rectangle): the VCL draws it
          as no row - the lists' own drawing would read a row that is not there }
        if Integer(DIS^.itemID) >= FList.Items.Count then DIS^.itemID := Cardinal(-1);
        { no dotted focus rectangle: the selection shows the row }
        DIS^.itemState := DIS^.itemState and not ODS_FOCUS;
        FReported := False;
        { a plain list box's row; a handler given later (a dialog sets Style and OnDrawItem in
          OnCreate, after UIPrepareForm) draws its own }
        if FDrawsRows and not Assigned(TListBoxAccess(FList).OnDrawItem) then DrawRow(DIS)
        else FOldProc(Message);
        { the VCL has moved rcItem.Left past what it draws first (a check list's box) }
        if not FReported and not FOwnRange and (Integer(DIS^.itemID) >= 0) and
          (Integer(DIS^.itemID) < FList.Items.Count) then
          Grow(TextRight(DIS^.hDC, DIS^.rcItem.Left, DIS^.itemID));
      end;
    WM_PAINT:
      begin
        if (Message.WParam = 0) and FList.DoubleBuffered then PaintBuffered
        else FOldProc(Message);
        if (TListBoxAccess(FList).Style = lbStandard) and not FOwnRange then MeasureShown;
      end;
    LB_SETHORIZONTALEXTENT:
      begin
        { a range the list's own code sets: its rows are measured there (a virtual list's rows
          have no text to measure here) }
        if not FSetting then FOwnRange := True;
        FOldProc(Message);
      end;
    LB_RESETCONTENT, WM_SETFONT:
      begin
        FOldProc(Message);
        Restart;
        { a font chosen later (the fixed-size font): the rows of an owner-drawn list follow it -
          Windows measures them once, when the list is made (a plain list box re-measured them
          itself) }
        if (Message.Msg = WM_SETFONT) and not FNoPad and (TListBoxAccess(FList).Style = lbOwnerDrawFixed) then
        begin
          SendMessage(FList.Handle, LB_SETITEMHEIGHT, 0, TListBoxAccess(FList).ItemHeight);
          FList.Invalidate;
        end;
      end;
    CN_MEASUREITEM:
      begin
        FOldProc(Message);
        if not FNoPad then
          with TWMMeasureItem(Message).MeasureItemStruct^ do
            if Integer(itemHeight) < RowHeight then itemHeight := RowHeight;
      end;
    LB_SETITEMHEIGHT:
      begin
        if not FNoPad and (Message.LParam < RowHeight) then Message.LParam := RowHeight;
        FOldProc(Message);
      end;
    WM_SETFOCUS:
      begin
        { a list box that draws its rows itself (lbStandard) hides its focus rectangle by the
          window's UI state: hidden here, and kept so below }
        HideFocusRect(FList.Handle);
        FOldProc(Message);
      end;
    WM_UPDATEUISTATE, WM_CHANGEUISTATE:
      if KeepFocusRectHidden(Message) then FOldProc(Message);
    LB_DELETESTRING:
      begin
        FOldProc(Message);
        if Message.Result = 0 then Restart;          // the last row went
      end;
    WM_DESTROY:
      begin
        FOldProc(Message);
        FWidest := 0;                                 // the range was the window's
        FExtent := 0;
        FPosted := False;
      end;
    WM_RBUTTONDOWN:
      begin
        ChooseAt(SmallPointToPoint(TWMMouse(Message).Pos));
        FOldProc(Message);
      end;
  else
    FOldProc(Message);
  end;
  if (FHeader <> nil) and FList.HandleAllocated then
    if FAnchorPending then
    begin
      { the list has its window: the anchoring comes once its making is over (TrackMsg) }
      if not FPosted then
      begin
        FPosted := True;
        PostMessage(FList.Handle, TrackMsg, 0, 0);
      end;
    end
    else if (Message.Msg = WM_WINDOWPOSCHANGED) or (GetScrollPos(FList.Handle, SB_HORZ) <> FScrollPos) then
      PlaceHeader;
end;

{ a right press chooses the row under it, as a left press does, before the list's menu opens: the menu's commands
  act on the chosen row. A multi-select list keeps its selection when the row is part of it. The list hears of a new
  choice as of a click (LBN_SELCHANGE comes only from the list's own mouse handling) }
procedure TListTracker.ChooseAt(const P: TPoint);
var
  I: Integer;
  L: TListBoxAccess;
begin
  L := TListBoxAccess(FList);
  I := L.ItemAtPos(P, True);
  if I < 0 then Exit;
  if L.MultiSelect then
  begin
    if L.Selected[I] then Exit;
    L.ClearSelection;
    L.Selected[I] := True;
    L.ItemIndex := I;
  end
  else
  begin
    if L.ItemIndex = I then Exit;
    L.ItemIndex := I;
  end;
  L.Click;
end;

procedure UITrackListWidth(List: TCustomListBox);
var
  T: TListTracker;
begin
  if FindTracker(List) <> nil then Exit;
  T := TListTracker.Create(List, True);
  { a plain list box: its rows drawn by the tracker, padded (a check list box draws its own);
    not in a layout pass, which writes the .dfm }
  if not UILayoutPass and (TListBoxAccess(List).Style = lbStandard) and not (List is TCheckListBox) then
  begin
    T.FDrawsRows := True;
    TListBoxAccess(List).Style := lbOwnerDrawFixed;
  end;
end;

procedure UINoListPadding(List: TCustomListBox);
var
  T: TListTracker;
begin
  T := FindTracker(List);
  if T = nil then T := TListTracker.Create(List, True);
  T.FNoPad := True;
end;

function UIListTextTop(DC: HDC; const R: TRect): Integer;
var
  TM: TTextMetric;
begin
  GetTextMetrics(DC, TM);
  Result := R.Top + (R.Bottom - R.Top - TM.tmHeight) div 2;
end;

procedure UIListRowWidth(List: TCustomListBox; Right: Integer);
var
  T: TListTracker;
begin
  T := FindTracker(List);
  if (T = nil) or not Assigned(T.FOldProc) then Exit;
  T.FReported := True;
  T.Grow(Right);
end;

procedure UIChooseItem(It: TListItem; Show: Boolean);
begin
  It.Selected := True;
  It.Focused := True;
  if Show then It.MakeVisible(False);
end;

function UITreeText(Tree: TTreeView; Max: Integer): string;
var
  N: TTreeNode;
  K: Integer;
begin
  Result := '';
  N := Tree.Items.GetFirstNode;
  K := 0;
  while (N <> nil) and (K < Max) do
  begin
    Result := Result + StringOfChar('>', N.Level) + N.Text + ';';
    N := N.GetNext;
    Inc(K);
  end;
end;

procedure UIDeleteNodes(Tree: TTreeView; N: TTreeNode; ChildrenOnly: Boolean);
var
  Items: TList;
  C: TTreeNode;
  I: Integer;
begin
  Items := TList.Create;
  try
    if N = nil then C := Tree.Items.GetFirstNode else C := N.GetFirstChild;
    while (C <> nil) and ((N = nil) or C.HasAsParent(N)) do
    begin
      Items.Add(C.Data);
      C := C.GetNext;
    end;
    if N = nil then
      Tree.Items.Clear
    else if ChildrenOnly then
      N.DeleteChildren
    else
    begin
      Items.Add(N.Data);
      N.Delete;
    end;
    { after the nodes: deleting the chosen one reads its object (OnChange) }
    for I := 0 to Items.Count - 1 do TObject(Items[I]).Free;
  finally
    Items.Free;
  end;
end;
type
  { UIListHeader's: a hook of the header, owned by it - a section given another width (dragged, or set in
    code) paints the list's rows again: an owner-drawn row places its columns by the sections' widths }
  THeaderWidthFollow = class(TUIWindowHook)
  private
    FList: TCustomListBox;
  protected
    procedure Hook(var Message: TMessage); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  end;

procedure THeaderWidthFollow.Hook(var Message: TMessage);
var
  N: PHDNotify;
begin
  FOldProc(Message);
  if (Message.Msg <> CN_NOTIFY) or (FList = nil) or not FList.HandleAllocated then Exit;
  N := PHDNotify(TWMNotify(Message).NMHdr);
  if ((N^.Hdr.code = HDN_ITEMCHANGEDA) or (N^.Hdr.code = HDN_ITEMCHANGEDW)) and (N^.PItem <> nil) and
    (N^.PItem^.Mask and HDI_WIDTH <> 0) then
    InvalidateRect(FList.Handle, nil, False);
end;

procedure THeaderWidthFollow.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FList) then FList := nil;
end;

procedure UIListHeader(List: TCustomListBox; Header: TWinControl);
var
  T: TListTracker;
  F: THeaderWidthFollow;
begin
  UITrackListWidth(List);
  T := FindTracker(List);
  if not Assigned(T.FOldProc) then Exit;
  T.FHeader := Header;
  Header.FreeNotification(T);
  { anchored now if the list has its window, else once it has (TListTracker.AnchorHeader) }
  if List.HandleAllocated then T.AnchorHeader else T.FAnchorPending := True;
  if UIFindHook(Header, THeaderWidthFollow) = nil then
  begin
    F := THeaderWidthFollow.Create(Header, True);
    F.FList := List;
    List.FreeNotification(F);
  end;
end;

procedure UINoListTracking(List: TCustomListBox);
var
  T: TListTracker;
begin
  T := FindTracker(List);
  if (T <> nil) and Assigned(T.FOldProc) then FreeAndNil(T);
  if T = nil then TListTracker.Create(List, False);
end;

type
  { UIRepaintOnWidth's: owned by its control }
  TWidthRepaint = class(TUIWindowHook)
  private
    FWidth: Integer;       // the width last painted at
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TWidthRepaint.Hook(var Message: TMessage);
var
  P: PWindowPos;
begin
  FOldProc(Message);
  if Message.Msg <> WM_WINDOWPOSCHANGED then Exit;
  P := TWMWindowPosChanged(Message).WindowPos;
  if (P^.flags and SWP_NOSIZE <> 0) or (P^.cx = FWidth) then Exit;
  FWidth := P^.cx;
  RedrawWindow(FControl.Handle, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW);
end;

procedure UIRepaintOnWidth(Control: TWinControl);
begin
  if UIFindHook(Control, TWidthRepaint) = nil then TWidthRepaint.Create(Control, True);
end;

type
  { UIFollowParentSize's: a hook of the parent, owned by it }
  TParentSizeFollow = class(TUIWindowHook)
  private
    FChild: TWinControl;
    FWidth, FHeight: Integer;   // the parent's client size last seen
  protected
    procedure Hook(var Message: TMessage); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  end;

procedure TParentSizeFollow.Hook(var Message: TMessage);
var
  W, H, DW, DH: Integer;
begin
  { at WM_SIZE: the parent has its new bounds (WM_WINDOWPOSCHANGED's UpdateBounds), its children are aligned
    after it - earlier, a resize of the child left the parent's alignment its old width }
  if (Message.Msg = WM_SIZE) and (Message.WParam <> SIZE_MINIMIZED) then
  begin
    W := LoWord(Message.LParam);
    H := HiWord(Message.LParam);
    DW := W - FWidth;
    DH := H - FHeight;
    FWidth := W;
    FHeight := H;
    { the window alone: the VCL takes its bounds from its WM_WINDOWPOSCHANGED, without aligning the parent }
    if (FChild <> nil) and ((DW <> 0) or (DH <> 0)) and FChild.Visible and (FChild.Parent = FControl) and
      FChild.HandleAllocated and (FChild.Width + DW > 0) and (FChild.Height + DH > 0) then
      SetWindowPos(FChild.Handle, 0, 0, 0, FChild.Width + DW, FChild.Height + DH,
        SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOOWNERZORDER);
  end;
  FOldProc(Message);
end;

procedure TParentSizeFollow.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FChild) then FChild := nil;
end;

procedure UIFollowParentSize(Control: TWinControl);
var
  F: TParentSizeFollow;
begin
  if Control.Parent = nil then Exit;
  F := TParentSizeFollow(UIFindHook(Control.Parent, TParentSizeFollow));
  if F = nil then
  begin
    F := TParentSizeFollow.Create(Control.Parent, True);
    F.FWidth := Control.Parent.ClientWidth;
    F.FHeight := Control.Parent.ClientHeight;
  end;
  if F.FChild = Control then Exit;
  if F.FChild <> nil then F.FChild.RemoveFreeNotification(F);
  F.FChild := Control;
  Control.FreeNotification(F);
end;

{ --- windows on the screen ------------------------------------------------------------------- }

{ the work area of monitor Mon. The API, not Screen.MonitorFromRect: Delphi 6's Screen keeps the
  monitors it found first and answers nil for one plugged in since }
function MonitorWorkArea(Mon: HMONITOR; var W: TRect): Boolean;
var
  Info: TMonitorInfo;
begin
  Info.cbSize := SizeOf(Info);
  Result := MultiMon.GetMonitorInfo(Mon, @Info);
  if Result then W := Info.rcWork;
end;

{ R inside the work area of monitor Mon: UIFitWorkArea, UIFitWorkAreaAt }
procedure FitMonitorWorkArea(var R: TRect; Mon: HMONITOR; Shrink: Boolean);
var
  W: TRect;
begin
  if not MonitorWorkArea(Mon, W) then Exit;
  if Shrink then
  begin
    if R.Right - R.Left > W.Right - W.Left then R.Right := R.Left + W.Right - W.Left;
    if R.Bottom - R.Top > W.Bottom - W.Top then R.Bottom := R.Top + W.Bottom - W.Top;
  end;
  { right and bottom first: a window larger than the area keeps its caption on it }
  if R.Right > W.Right then OffsetRect(R, W.Right - R.Right, 0);
  if R.Left < W.Left then OffsetRect(R, W.Left - R.Left, 0);
  if R.Bottom > W.Bottom then OffsetRect(R, 0, W.Bottom - R.Bottom);
  if R.Top < W.Top then OffsetRect(R, 0, W.Top - R.Top);
end;

procedure UIFitWorkArea(var R: TRect; Shrink: Boolean);
begin
  FitMonitorWorkArea(R, MultiMon.MonitorFromRect(@R, MONITOR_DEFAULTTONEAREST), Shrink);
end;

procedure UIFitWorkAreaAt(var R: TRect; const Anchor: TPoint);
begin
  FitMonitorWorkArea(R, MultiMon.MonitorFromPoint(Anchor, MONITOR_DEFAULTTONEAREST), False);
end;

procedure UITipOffLine(var R: TRect; const Line: TRect);
var
  W: TRect;
  H, Top: Integer;
begin
  if (R.Top >= Line.Bottom) or (R.Bottom <= Line.Top) then Exit;
  if not MonitorWorkArea(MultiMon.MonitorFromPoint(Line.TopLeft, MONITOR_DEFAULTTONEAREST), W) then Exit;
  H := R.Bottom - R.Top;
  if Line.Bottom + H <= W.Bottom then Top := Line.Bottom
  else if Line.Top - H >= W.Top then Top := Line.Top - H
  else if W.Bottom - Line.Bottom >= Line.Top - W.Top then Top := W.Bottom - H
  else Top := W.Top;
  if Top < W.Top then Top := W.Top;          // taller than the area: its top on it
  OffsetRect(R, 0, Top - R.Top);
end;

function UIWorkArea(Wnd: HWND): TRect;
begin
  if not MonitorWorkArea(MultiMon.MonitorFromWindow(Wnd, MONITOR_DEFAULTTONEAREST), Result) then
    SystemParametersInfo(SPI_GETWORKAREA, 0, @Result, 0);
end;

function UIWorkAreaAt(const P: TPoint): TRect;
begin
  Result := Controls.MonitorWorkAreaAt(P);
end;

function UICentredOn(Wnd: HWND; W, H: Integer; Offset: Integer): TRect;
var
  O: TRect;
begin
  GetWindowRect(Wnd, O);
  Result := Bounds(O.Left + (O.Right - O.Left - W) div 2 + Offset, O.Top + (O.Bottom - O.Top - H) div 2 + Offset, W, H);
  UIFitWorkArea(Result, False);
end;

type
  TComboAccess = class(TCustomComboBox);

procedure UIFitDropDown(Box: TCustomComboBox; ItemExtra: Integer; Style: TFontStyles);
var
  I, W, Item, Most: Integer;
  Area: TRect;
begin
  W := Box.Width;
  Box.Canvas.Font := TComboAccess(Box).Font;
  Box.Canvas.Font.Style := Style;
  { the row's text 2 px in, as the list draws it, and as much after it; the scroll bar }
  ItemExtra := ItemExtra + 4 + GetSystemMetrics(SM_CXVSCROLL);
  for I := 0 to Box.Items.Count - 1 do
  begin
    Item := Box.Canvas.TextWidth(Box.Items[I]) + ItemExtra;
    if Item > W then W := Item;
  end;
  Area := UIWorkArea(Box.Handle);
  Most := Area.Right - Area.Left;
  if W > Most then W := Most;
  Box.Perform(CB_SETDROPPEDWIDTH, W, 0);
end;

{ --- TUIHeaderCombo }

const
  HeaderRowIndent = 6;                 // a row's text from the list's left edge, and as much after it
  HeaderGlyphGap = 3;                  // the chevron after the text

constructor TUIHeaderCombo.Create(ABox: TCustomComboBox);
begin
  inherited Create(ABox, True);
  FTextColor := clWindowText;
  TComboAccess(ABox).Style := csOwnerDrawFixed;
  TComboAccess(ABox).ItemHeight := UITextHeight + 3;
end;

function TUIHeaderCombo.Box: TCustomComboBox;
begin
  Result := TCustomComboBox(FControl);
end;

function TUIHeaderCombo.ShownText: string;
begin
  if FText <> '' then Result := FText
  else if (Box.ItemIndex >= 0) and (Box.ItemIndex < Box.Items.Count) then Result := Box.Items[Box.ItemIndex]
  else Result := '';
end;

function TUIHeaderCombo.TextWidth(Texts: TStrings): Integer;
var
  DC: HDC;
  F: TFont;
  Old: HFONT;
  I, W: Integer;
begin
  Result := 0;
  F := TFont.Create;
  DC := GetDC(0);
  try
    F.Assign(TComboAccess(Box).Font);
    F.Style := [fsBold];
    Old := SelectObject(DC, F.Handle);
    for I := 0 to Texts.Count - 1 do
    begin
      W := UITextWidth(DC, Texts[I]);
      if W > Result then Result := W;
    end;
    Inc(Result, HeaderGlyphGap + UITreeGlyphSize(DC) + 1);
    SelectObject(DC, Old);
  finally
    ReleaseDC(0, DC);
    F.Free;
  end;
end;

procedure TUIHeaderCombo.SetHot(Value: Boolean);
begin
  if FHot = Value then Exit;
  FHot := Value;
  Box.Invalidate;
end;

procedure TUIHeaderCombo.SetText(const Value: string);
begin
  if FText = Value then Exit;
  FText := Value;
  Box.Invalidate;
end;

procedure TUIHeaderCombo.SetTextColor(Value: TColor);
begin
  if FTextColor = Value then Exit;
  FTextColor := Value;
  Box.Invalidate;
end;

{ the closed box: the text in bold on the parent's ground, as much of it as leaves room for the chevron, the
  chevron right after it }
procedure TUIHeaderCombo.PaintBox(DC: HDC);
var
  R, T: TRect;
  B: TUIBuffer;
  F: TFont;
  S: string;
  G, W: Integer;
  Ground: TColor;
begin
  Windows.GetClientRect(Box.Handle, R);
  if UIBufferBegin(DC, R, B) then DC := B.MemDC else Exit;
  F := TFont.Create;
  try
    if Box.Parent <> nil then Ground := TWinControlAccess(Box.Parent).Color else Ground := clBtnFace;
    UIFill(DC, R, Ground);
    F.Assign(TComboAccess(Box).Font);
    F.Color := FTextColor;
    if FHot or Box.DroppedDown then F.Style := [fsBold, fsUnderline] else F.Style := [fsBold];
    SelectObject(DC, F.Handle);
    SetBkMode(DC, TRANSPARENT);
    Windows.SetTextColor(DC, ColorToRGB(F.Color));
    S := ShownText;
    G := UITreeGlyphSize(DC);
    W := UITextWidth(DC, S);
    if W > R.Right - R.Left - G - HeaderGlyphGap - 1 then W := R.Right - R.Left - G - HeaderGlyphGap - 1;
    if W < 0 then W := 0;
    T := R;
    T.Right := T.Left + W;
    DrawText(DC, PChar(S), -1, T, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS);
    T.Left := T.Right + HeaderGlyphGap;
    T.Right := T.Left + G;
    T.Top := (R.Top + R.Bottom - G) div 2;
    T.Bottom := T.Top + G;
    UIDrawTreeGlyph(DC, T, True, FHot);
    UIBufferCopy(B);
  finally
    SelectObject(B.MemDC, GetStockObject(SYSTEM_FONT));
    UIBufferFree(B);
    F.Free;
  end;
end;

{ a row of the list: the name 6 px in, the Current one in bold }
procedure TUIHeaderCombo.DrawRow(const Item: TDrawItemStruct);
var
  C: TCanvas;
  R: TRect;
  S: string;
begin
  C := Box.Canvas;
  C.Handle := Item.hDC;
  try
    C.Font := TComboAccess(Box).Font;
    if Integer(Item.itemID) < Box.Items.Count then S := Box.Items[Item.itemID] else S := '';
    if (S <> '') and SameText(S, FCurrent) then C.Font.Style := [fsBold];
    if Item.itemState and ODS_SELECTED <> 0 then
    begin
      C.Brush.Color := clHighlight;
      C.Font.Color := clHighlightText;
    end
    else
    begin
      C.Brush.Color := clWindow;
      C.Font.Color := clWindowText;
    end;
    R := Item.rcItem;
    C.FillRect(R);
    Inc(R.Left, HeaderRowIndent);
    DrawText(C.Handle, PChar(S), -1, R, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS);
  finally
    C.Handle := 0;
  end;
end;

{ the list's rows: as many as fit on the box's monitor below the box, so that it opens there (Windows opens a list
  above that does not fit below); the VCL sizes the list by DropDownCount after CBN_DROPDOWN }
procedure TUIHeaderCombo.FitRows;
var
  R, Area: TRect;
  Room: Integer;
begin
  GetWindowRect(Box.Handle, R);
  Area := UIWorkArea(Box.Handle);
  Room := (Area.Bottom - R.Bottom - 2) div TComboAccess(Box).ItemHeight;
  if Room < 1 then Room := 1;
  TComboAccess(Box).DropDownCount := Room;
end;

procedure TUIHeaderCombo.Hook(var Message: TMessage);
var
  PS: TPaintStruct;
  DC: HDC;
  Item: PDrawItemStruct;
begin
  case Message.Msg of
    WM_ERASEBKGND:
      begin
        Message.Result := 1;
        Exit;
      end;
    WM_PAINT, WM_PRINTCLIENT:
      begin
        if Message.WParam <> 0 then
          PaintBox(HDC(Message.WParam))
        else
        begin
          DC := BeginPaint(FControl.Handle, PS);
          try
            PaintBox(DC);
          finally
            EndPaint(FControl.Handle, PS);
          end;
        end;
        Message.Result := 0;
        Exit;
      end;
    CN_DRAWITEM:
      begin
        { Windows draws the closed box's item when the choice changes: it is painted as the header }
        Item := TWMDrawItem(Message).DrawItemStruct;
        if Item.itemState and ODS_COMBOBOXEDIT <> 0 then PaintBox(Item.hDC)
        else if Integer(Item.itemID) >= 0 then DrawRow(Item^);
        Message.Result := 1;
        Exit;
      end;
    CN_COMMAND:
      case TWMCommand(Message).NotifyCode of
        CBN_DROPDOWN:
          begin
            SetHot(False);
            UIFitDropDown(Box, 2 * HeaderRowIndent - 4, [fsBold]);
            FitRows;
          end;
        CBN_CLOSEUP:
          begin
            FOldProc(Message);
            Box.Invalidate;
            Exit;
          end;
      end;
    CM_MOUSEENTER, CM_MOUSELEAVE:
      SetHot(Message.Msg = CM_MOUSEENTER);
  end;
  FOldProc(Message);
end;

type
  PCaptionTest = ^TCaptionTest;
  TCaptionTest = record
    Cap: TRect;
    Found: Boolean;
  end;

function CaptionTestProc(Mon: HMONITOR; DC: HDC; R: PRect; Data: LPARAM): Boolean; stdcall;
var
  Info: TMonitorInfo;
  X: TRect;
begin
  Info.cbSize := SizeOf(Info);
  with PCaptionTest(Data)^ do
    if not Found and MultiMon.GetMonitorInfo(Mon, @Info) and IntersectRect(X, Cap, Info.rcWork) and
      (X.Right - X.Left >= 32) and (X.Bottom - X.Top = Cap.Bottom - Cap.Top) then Found := True;
  Result := True;                      // every monitor: the enumeration goes on
end;

function UICaptionOnScreen(const R: TRect; Height: Integer): Boolean;
var
  T: TCaptionTest;
begin
  { the monitors as they are now, from the API: Delphi 6's Screen keeps the ones it found first
    (one unplugged since stays in its list, one plugged in is not there) }
  T.Cap := Rect(R.Left, R.Top, R.Right, R.Top + Height);
  T.Found := False;
  MultiMon.EnumDisplayMonitors(0, nil, CaptionTestProc, LPARAM(@T));
  Result := T.Found;
end;

{ A dialog centred on the main window when it is first shown (Position = poOwnerFormCenter or poMainFormCenter in its
  .dfm), whatever window opened it. The VCL's own centring turns a negative x or y into 0
  (TCustomForm.CMShowingChanged), and SetWindowToMonitor then puts the dialog at that place on the owner's monitor: a
  dialog of a window on a monitor left of (or above) the primary one opened at that monitor's edge. The hook places the
  window in the SetWindowPos that shows it - after the VCL's places, before anything is seen -, once, as the VCL does: a
  modeless dialog shown again stays where it was put. What it is centred on is taken when the VCL starts to show it
  (CM_SHOWINGCHANGED). }
type
  TOwnerCenter = class(TUIWindowHook)
  protected
    FPlaced: Boolean;
    FOwnerForm: TCustomForm;     // what it is centred on, from CM_SHOWINGCHANGED to the placing
    procedure Hook(var Message: TMessage); override;
  end;

{ F can have a dialog centred on it: a shown top-level window, not minimized }
function CentreOn(F, Dialog: TCustomForm): Boolean;
begin
  Result := (F <> nil) and (F <> Dialog) and F.HandleAllocated and IsWindowVisible(F.Handle) and
    not IsIconic(F.Handle) and (GetWindowLong(F.Handle, GWL_STYLE) and WS_CHILD = 0);
end;

{ what a dialog is centred on: the main window, whatever window - a floating view, a docked one, another dialog -
  opened it; nil while it is no window to centre on (not shown yet, minimized) }
function DialogOwner(Dialog: TCustomForm): TCustomForm;
begin
  Result := Application.MainForm;
  if not CentreOn(Result, Dialog) then Result := nil;
end;

procedure TOwnerCenter.Hook(var Message: TMessage);
var
  P: PWindowPos;
  F: TCustomForm;
  R: TRect;
  W, H: Integer;
begin
  if (Message.Msg = CM_SHOWINGCHANGED) and not FPlaced and FControl.Showing then
    FOwnerForm := DialogOwner(TCustomForm(FControl))
  else if (Message.Msg = WM_WINDOWPOSCHANGING) and not FPlaced then
  begin
    P := PWindowPos(Message.LParam);
    if P^.flags and SWP_SHOWWINDOW <> 0 then
    begin
      FPlaced := True;
      F := FOwnerForm;
      FOwnerForm := nil;
      if F <> nil then
      begin
        GetWindowRect(FControl.Handle, R);
        W := R.Right - R.Left;
        H := R.Bottom - R.Top;
        if P^.flags and SWP_NOSIZE = 0 then
        begin
          W := P^.cx;
          H := P^.cy;
        end;
        { whole on one monitor - never cut: a dialog larger than the area keeps its caption on it }
        R := UICentredOn(F.Handle, W, H);
        P^.x := R.Left;
        P^.y := R.Top;
        P^.flags := P^.flags and not SWP_NOMOVE;
      end;
    end;
  end;
  FOldProc(Message);
end;

{ Root's controls laid out by TLayoutScaler from the font metrics BX0 x BY0 to the UI font's, for
  a client CW1 wide and CH1 high (-1: as high as the content needs); Fonts: the UI font given to
  Root and to the controls with a font of their own first }
procedure LayoutRoot(Root: TWinControl; BX0, BY0, CW1, CH1: Integer; Fonts: Boolean);
var
  CW0, CH0: Integer;
  S: TLayoutScaler;
begin
  S := TLayoutScaler.Create(BX0, BY0, BaseX, BaseY);
  try
    CW0 := Root.ClientWidth;
    CH0 := Root.ClientHeight;
    S.Capture(Root, S.Root);
    Root.DisableAlign;
    try
      if Fonts then
      begin
        UIApplyFont(TControlAccess(Root).Font);
        ApplyOwnFonts(Root);
      end;
      Root.ClientWidth := CW1;
      Root.ClientHeight := S.Layout(Root, S.Root, CW0, CH0, Root.ClientWidth, CH1);
    finally
      Root.EnableAlign;
    end;
    S.Reapply(S.Root);
  finally
    S.Free;
  end;
end;

{ a form's or a frame's font of the .dfm as it is on this system: the UI font for it, and a new
  layout when the metrics differ - as wide as scaled, as high as the content needs }
procedure PrepareRoot(Root: TWinControl);
var
  BX0, BY0: Integer;
begin
  MeasureFont(TControlAccess(Root).Font.Handle, BX0, BY0);
  if ((BX0 = BaseX) and (BY0 = BaseY)) or (BX0 <= 0) or (BY0 <= 0) then
  begin
    UIApplyFont(TControlAccess(Root).Font);
    ApplyOwnFonts(Root);
  end
  else
    LayoutRoot(Root, BX0, BY0, MulDiv(Root.ClientWidth, BaseX, BX0), -1, True);
end;

{ A dialog's Help button: the help F1 gives at the window that had the keyboard before the button took it - a box,
  a page shown, which the help map may know better than the dialog -, or at the button, whose walk up reaches the
  dialog. That window is the one WM_SETFOCUS names; one of another form, or gone, counts as none. }
type
  THelpButton = class(TUIWindowHook)
  protected
    FBefore: HWND;               // the window that had the keyboard before the button
    procedure Hook(var Message: TMessage); override;
  public
    procedure Click(Sender: TObject);
  end;

procedure THelpButton.Hook(var Message: TMessage);
begin
  if Message.Msg = WM_SETFOCUS then FBefore := HWND(Message.WParam);
  FOldProc(Message);
end;

procedure THelpButton.Click(Sender: TObject);
var
  F: TCustomForm;
  Wnd: HWND;
begin
  F := GetParentForm(FControl);
  if F = nil then Exit;
  Wnd := FBefore;
  if (Wnd = 0) or not IsChild(F.Handle, Wnd) then Wnd := FControl.Handle;
  ShowHelpAt(Wnd);
end;

const
  { a Help button's names, after the dialog's own names of its buttons: btnCancel, CancelButton, CancelBtn, bCancel }
  HelpButtonNames: array[0..3] of string = ('btnHelp', 'HelpButton', 'HelpBtn', 'bHelp');

procedure PrepareHelpButton(AForm: TCustomForm);
var
  I, Context: Integer;
  C: TComponent;
  Keyword: string;
begin
  for I := Low(HelpButtonNames) to High(HelpButtonNames) do
  begin
    C := AForm.FindComponent(HelpButtonNames[I]);
    if C is TButton then
    begin
      if Assigned(TButton(C).OnClick) or (TButton(C).Action <> nil) or (UIFindHook(TButton(C), THelpButton) <> nil) then
        Exit;
      if HelpTargetFor(AForm, Context, Keyword) in [htTopic, htDelphiKeyword] then
        TButton(C).OnClick := THelpButton.Create(TButton(C), True).Click
      else
        TButton(C).Visible := False;
      Exit;
    end;
  end;
end;

{ A modal dialog's Esc pressed in a control that keeps Esc for itself (DLGC_WANTALLKEYS: a multi-line memo, the code
  editor) goes to the dialog as it does from any other control - its Cancel or Close button. CM_CHILDKEY reaches the
  form before the control acts on the key; a dialog without such a button leaves the key to the control. }
type
  TEscapeCancel = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TEscapeCancel.Hook(var Message: TMessage);
var
  Child: TWinControl;
begin
  if (Message.Msg = CM_CHILDKEY) and (Message.WParam = VK_ESCAPE) and
    (fsModal in TCustomForm(FControl).FormState) then
  begin
    Child := TWinControl(Message.LParam);
    if (Child <> nil) and (Child.Perform(WM_GETDLGCODE, 0, 0) and DLGC_WANTALLKEYS <> 0) and
      (FControl.Perform(CM_DIALOGKEY, VK_ESCAPE, 0) <> 0) then
    begin
      Message.Result := 1;
      Exit;
    end;
  end;
  FOldProc(Message);
end;

procedure UIEnableChildren(Parent: TWinControl; On: Boolean; Keep: TControl);
var
  I: Integer;
begin
  for I := 0 to Parent.ControlCount - 1 do
  begin
    if Parent.Controls[I] = Keep then Continue;
    Parent.Controls[I].Enabled := On;
    if Parent.Controls[I] is TWinControl then UIEnableChildren(TWinControl(Parent.Controls[I]), On, Keep);
  end;
end;

procedure UIPrepareForm(AForm: TCustomForm);
begin
  NeedMetrics;
  UIReduceFlicker(AForm);
  { not for a layout pass: OwnerDraw would be written into the .dfm }
  if not UILayoutPass then UIOwnerDrawMenus(AForm);
  { centred on its owner or the main window (not for a layout pass either: the form's own
    components are written) }
  if not UILayoutPass and (TForm(AForm).Position in [poOwnerFormCenter, poMainFormCenter]) and
    (UIFindHook(AForm, TOwnerCenter) = nil) then TOwnerCenter.Create(AForm, True);
  { not for a layout pass: the colours would be written into the .dfm }
  if not UILayoutPass then UIContrastLines(AForm);
  { not for a layout pass: an OnClick of another object than the form cannot be written }
  if not UILayoutPass then PrepareHelpButton(AForm);
  if not UILayoutPass and (UIFindHook(AForm, TEscapeCancel) = nil) then TEscapeCancel.Create(AForm, True);
  PrepareRoot(AForm);
end;

function UIHighContrast: Boolean;
var
  HC: THighContrast;
begin
  FillChar(HC, SizeOf(HC), 0);
  HC.cbSize := SizeOf(HC);
  Result := SystemParametersInfo(SPI_GETHIGHCONTRAST, SizeOf(HC), @HC, 0) and
    (HC.dwFlags and HCF_HIGHCONTRASTON <> 0);
end;

procedure UIContrastLines(Root: TComponent);
var
  I: Integer;
  S: TShape;
begin
  if not UIHighContrast then Exit;
  for I := 0 to Root.ComponentCount - 1 do
    if Root.Components[I] is TShape then
    begin
      S := TShape(Root.Components[I]);
      if S.Pen.Color = cl3DLight then S.Pen.Color := clBtnShadow;
      if S.Brush.Color = cl3DLight then S.Brush.Color := clBtnShadow;
    end;
end;

procedure UIPrepareFrame(AFrame: TCustomFrame);
begin
  NeedMetrics;
  if not UILayoutPass then UIOwnerDrawMenus(AFrame);
  PrepareRoot(AFrame);
end;

procedure UIMoveBody(Dialog: TWinControl; Band: TControl; Host: TWinControl; DX, DY: Integer);

  function Next(Windowed: Boolean): TControl;
  var
    I: Integer;
    C: TControl;
  begin
    Result := nil;
    for I := 0 to Dialog.ControlCount - 1 do
    begin
      C := Dialog.Controls[I];
      if (C = Band) or ((C is TWinControl) <> Windowed) then Continue;
      if (Result = nil) or not Windowed or (TWinControl(C).TabOrder < TWinControl(Result).TabOrder) then Result := C;
      if not Windowed then Exit;
    end;
  end;

  procedure Move(C: TControl);
  begin
    C.Parent := Host;
    if (DX <> 0) or (DY <> 0) then C.SetBounds(C.Left + DX, C.Top + DY, C.Width, C.Height);
  end;

var
  C: TControl;
begin
  C := Next(True);
  while C <> nil do
  begin
    Move(C);
    C := Next(True);
  end;
  C := Next(False);
  while C <> nil do
  begin
    Move(C);
    C := Next(False);
  end;
end;
procedure UILayoutTo(Root: TWinControl; Width, Height: Integer);
begin
  NeedMetrics;
  LayoutRoot(Root, BaseX, BaseY, Width, Height, False);
end;

{ --- primitives --- }

function UISelectionTint(Back: TColor): TColor;
begin
  Result := UIBlend(clHighlight, Back, 22);
end;

procedure UIMoveControls(const Controls: array of TWinControl; const Bounds: array of TRect);
var
  I: Integer;
  DWP: HDWP;
begin
  DWP := BeginDeferWindowPos(Length(Controls));
  for I := 0 to High(Controls) do
    if (DWP <> 0) and Controls[I].HandleAllocated and not EqualRect(Controls[I].BoundsRect, Bounds[I]) then
      DWP := DeferWindowPos(DWP, Controls[I].Handle, 0, Bounds[I].Left, Bounds[I].Top,
        Bounds[I].Right - Bounds[I].Left, Bounds[I].Bottom - Bounds[I].Top,
        SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOOWNERZORDER);
  if DWP <> 0 then EndDeferWindowPos(DWP);
  { the VCL's state, and what the batch could not take (no window yet, a failed batch) }
  for I := 0 to High(Controls) do
    if not EqualRect(Controls[I].BoundsRect, Bounds[I]) then Controls[I].BoundsRect := Bounds[I];
end;

procedure UIPaintNow(Control: TWinControl);
begin
  if Control.HandleAllocated and IsWindowVisible(Control.Handle) then
    RedrawWindow(Control.Handle, nil, 0, RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

{ WM_SETREDRAW: True also makes a window visible (Windows keeps "redraw off" as a hidden
  WS_VISIBLE) - only windows the VCL counts as showing are switched, both ways (a window made
  visible behind the VCL's back stays so when the VCL hides the control later: TSdDock.Apply) }
procedure UIFreezeRedraw(Container: TWinControl; Freeze: Boolean; PaintNow: Boolean = True);
var
  I: Integer;
  C: TControl;
  Flags: Cardinal;
begin
  if not Container.HandleAllocated or not Container.Showing then Exit;
  for I := 0 to Container.ControlCount - 1 do
  begin
    C := Container.Controls[I];
    if (C is TWinControl) and TWinControl(C).Showing and TWinControl(C).HandleAllocated then
      SendMessage(TWinControl(C).Handle, WM_SETREDRAW, Ord(not Freeze), 0);
  end;
  SendMessage(Container.Handle, WM_SETREDRAW, Ord(not Freeze), 0);
  if not Freeze then
  begin
    Flags := RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN;
    if PaintNow then Flags := Flags or RDW_UPDATENOW;
    RedrawWindow(Container.Handle, nil, 0, Flags);
  end;
end;

{ UIBeginSwap / UIEndSwap: Windows paints a window with WS_EX_COMPOSITED and all its children
  bottom to top through one buffer - when the window itself is painted (RedrawWindow with
  RDW_UPDATENOW; measured: a container covered by its children gets no WM_PAINT of its own, and
  the children painted one by one). The paint is a posted message: it comes after the command that
  swapped (a posted message goes before any WM_PAINT), once for several swaps in one command (the
  files of a desktop), and the style goes again after it. }
const
  WM_SDSWAPPAINT = WM_APP + $1A0;

type
  { a companion of a swap, held: its paints are let go without drawing - WM_SETREDRAW does not hold
    them (measured: the file tabs, a comctl32 tab control, painted twice inside TCM_DELETEITEM / the
    VCL's TabsChanged with it off) - until the swap's paint draws it whole }
  TSwapHold = class(TUIWindowHook)
  protected
    FHeld: Boolean;
    procedure Hook(var Message: TMessage); override;
  end;

  TSwapPaint = class(TUIWindowHook)
  protected
    FPending: Boolean;
    FDepth: Integer;                 // UIBeginSwap's not ended yet: only the outermost freezes and ends
    FCompanions: array of HWND;      // held with the container (UISwapCompanion)
    procedure Hook(var Message: TMessage); override;
    { the companions drawn again: at once (Paint), else at their next paint }
    procedure ReleaseCompanions(Paint: Boolean);
  end;

procedure TSwapHold.Hook(var Message: TMessage);
var
  PS: TPaintStruct;
begin
  if FHeld and FControl.HandleAllocated then
    if (Message.Msg = WM_PAINT) and (Message.WParam = 0) then
    begin
      BeginPaint(FControl.Handle, PS);
      EndPaint(FControl.Handle, PS);
      Message.Result := 0;
      Exit;
    end
    else if Message.Msg = WM_ERASEBKGND then
    begin
      Message.Result := 1;
      Exit;
    end;
  FOldProc(Message);
end;

procedure TSwapPaint.ReleaseCompanions(Paint: Boolean);
var
  I: Integer;
  C: TWinControl;
  Hold: TSwapHold;
begin
  for I := 0 to High(FCompanions) do
    if IsWindow(FCompanions[I]) then
    begin
      C := FindControl(FCompanions[I]);
      if C <> nil then
      begin
        Hold := TSwapHold(UIFindHook(C, TSwapHold));
        if Hold <> nil then Hold.FHeld := False;
      end;
      if Paint then
        RedrawWindow(FCompanions[I], nil, 0, RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN or
          RDW_UPDATENOW)
      else
        RedrawWindow(FCompanions[I], nil, 0, RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN);
    end;
  FCompanions := nil;
end;

function UIDrawsOnWindow(Wnd: HWND): Boolean;
var
  DC: HDC;
begin
  Result := False;
  DC := GetDC(Wnd);
  if DC = 0 then Exit;
  Result := GetPixelFormat(DC) <> 0;
  ReleaseDC(Wnd, DC);
end;

type
  { what the buffer of a swap's paint covers, listed before it }
  TSwapCovered = record
    Frames: TList;                   // the shown windows with a client edge or scroll bars
    OnWindow: TList;                 // the shown windows that draw on themselves (UIDrawsOnWindow)
  end;
  PSwapCovered = ^TSwapCovered;

function AddSwapCovered(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
begin
  if IsWindowVisible(Wnd) then
  begin
    if (GetWindowLong(Wnd, GWL_EXSTYLE) and WS_EX_CLIENTEDGE <> 0) or
      (GetWindowLong(Wnd, GWL_STYLE) and (WS_HSCROLL or WS_VSCROLL) <> 0) then
      PSwapCovered(Param).Frames.Add(Pointer(Wnd));
    if UIDrawsOnWindow(Wnd) then PSwapCovered(Param).OnWindow.Add(Pointer(Wnd));
  end;
  Result := True;
end;

{ What is painted through the window's DC does not survive the paint through the buffer: it is
  covered by the buffer's black when the buffer comes to the screen. The themed client edge of
  comctl32's controls (measured: a list view in report view, which makes its frame invalid when it
  is shown - the user saw the black edge until something repainted it) and the scroll bars of any
  window (a list view without a border: its scroll bars were black) - their frames -, and the whole
  of a window that draws on itself (an OpenGL control on a designed form). Those are painted again
  at once after it, without the style; the windows are listed before, so that only they are painted
  then. }
procedure TSwapPaint.Hook(var Message: TMessage);
var
  H: HWND;
  Covered: TSwapCovered;
  I: Integer;
begin
  if Message.Msg <> WM_SDSWAPPAINT then
  begin
    FOldProc(Message);
    Exit;
  end;
  FPending := False;
  H := FControl.Handle;
  Covered.Frames := TList.Create;
  Covered.OnWindow := TList.Create;
  try
    EnumChildWindows(H, @AddSwapCovered, LPARAM(@Covered));
    RedrawWindow(H, nil, 0, RDW_UPDATENOW or RDW_ALLCHILDREN);
    ReleaseCompanions(True);
    SetWindowLong(H, GWL_EXSTYLE, GetWindowLong(H, GWL_EXSTYLE) and not WS_EX_COMPOSITED);
    for I := 0 to Covered.Frames.Count - 1 do
      if IsWindow(HWND(Covered.Frames[I])) then SendMessage(HWND(Covered.Frames[I]), WM_NCPAINT, 1, 0);
    for I := 0 to Covered.OnWindow.Count - 1 do
      if IsWindow(HWND(Covered.OnWindow[I])) then
        RedrawWindow(HWND(Covered.OnWindow[I]), nil, 0, RDW_INVALIDATE or RDW_UPDATENOW);
  finally
    Covered.OnWindow.Free;
    Covered.Frames.Free;
  end;
end;

procedure UIBeginSwap(Container: TWinControl);
var
  S: TSwapPaint;
begin
  if not Container.HandleAllocated or not Container.Showing then Exit;
  S := TSwapPaint(UIFindHook(Container, TSwapPaint));
  if S = nil then S := TSwapPaint.Create(Container, True);
  Inc(S.FDepth);
  if S.FDepth > 1 then Exit;
  SetWindowLong(Container.Handle, GWL_EXSTYLE, GetWindowLong(Container.Handle, GWL_EXSTYLE) or WS_EX_COMPOSITED);
  UIFreezeRedraw(Container, True);
end;

procedure UIEndSwap(Container: TWinControl);
var
  S: TSwapPaint;
begin
  S := TSwapPaint(UIFindHook(Container, TSwapPaint));
  if S <> nil then
  begin
    if S.FDepth > 1 then
    begin
      Dec(S.FDepth);
      Exit;
    end;
    S.FDepth := 0;
  end;
  if not Container.HandleAllocated or not Container.Showing then
  begin
    { no paint of the swap comes: the companions paint as they would }
    if S <> nil then S.ReleaseCompanions(False);
    Exit;
  end;
  UIFreezeRedraw(Container, False, False);
  if (S <> nil) and not S.FPending then
  begin
    S.FPending := True;
    PostMessage(Container.Handle, WM_SDSWAPPAINT, 0, 0);
  end;
end;

type
  TSwapScope = class(TInterfacedObject)
  private
    FContainer: TWinControl;
  public
    constructor Create(Container: TWinControl);
    destructor Destroy; override;
  end;

constructor TSwapScope.Create(Container: TWinControl);
begin
  inherited Create;
  FContainer := Container;
  UIBeginSwap(Container);
end;

destructor TSwapScope.Destroy;
begin
  UIEndSwap(FContainer);
  inherited;
end;

function UISwapping(Container: TWinControl): IInterface;
begin
  if Container = nil then
    Result := nil
  else
    Result := TSwapScope.Create(Container);
end;

procedure UISwapCompanion(Container, Companion: TWinControl);
var
  S: TSwapPaint;
  Hold: TSwapHold;
  H: HWND;
  I: Integer;
begin
  if (Companion = nil) or not Companion.HandleAllocated or not Companion.Showing then Exit;
  S := TSwapPaint(UIFindHook(Container, TSwapPaint));
  if S = nil then Exit;                  // UIBeginSwap made none: Container is not shown
  Hold := TSwapHold(UIFindHook(Companion, TSwapHold));
  if Hold = nil then Hold := TSwapHold.Create(Companion, True);
  Hold.FHeld := True;
  H := Companion.Handle;
  for I := 0 to High(S.FCompanions) do
    if S.FCompanions[I] = H then Exit;
  SetLength(S.FCompanions, Length(S.FCompanions) + 1);
  S.FCompanions[High(S.FCompanions)] := H;
end;

{ UIEmptyView, UIEmptyPicture, UIEmptyPhoto: the hook erases nothing while the container is empty -
  the windows that went keep their pixels until the paint replaces them all at once (no bare ground
  in between). A resize repaints the whole container (the VCL's CS_HREDRAW / CS_VREDRAW), so the
  icon stays centred and the picture in its corner. }
type
  TEmptyView = class(TUIWindowHook)
  protected
    FIcon: HICON;
    FSize: Integer;
    FPicture: TSdImage;           // UIEmptyPicture's (its alpha the ink) or UIEmptyPhoto's, decoded
    FBase: TSdImage;              // the picture at its full size for the container's DPI
    FHeight, FOpacity: Integer;
    FPhoto: Boolean;              // FPicture is UIEmptyPhoto's: in its colours, over the container
    FPhotoFit: Boolean;           // ... inside it: as large as fits, nothing cut
    FPhotoCorner: Boolean;        // ... in its bottom right corner, FHeight px high at FOpacity
    FInk: HBITMAP;                // FBase at the size and in the colour drawn - UIEmptyPhoto's
    FInkW, FInkH: Integer;        // picture at the size drawn -: premultiplied
    FInkWhite: Boolean;
    function IsEmpty: Boolean;
    procedure Clear;
    procedure DropInk;
    procedure PaintPicture(DC: HDC; const R: TRect);
    procedure PaintPhoto(DC: HDC; const R: TRect);
    procedure PaintTo(DC: HDC);
    procedure Hook(var Message: TMessage); override;
  public
    destructor Destroy; override;
  end;

  { on the parent of an empty view's container: its moves copy no pixels while the view is empty }
  TEmptyParentHook = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

destructor TEmptyView.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TEmptyView.Clear;
begin
  if FIcon <> 0 then DestroyIcon(FIcon);
  FIcon := 0;
  FreeAndNil(FPicture);
  FreeAndNil(FBase);
  FPhoto := False;
  FPhotoFit := False;
  FPhotoCorner := False;
  DropInk;
end;

procedure TEmptyView.DropInk;
begin
  if FInk <> 0 then DeleteObject(FInk);
  FInk := 0;
end;


function TEmptyView.IsEmpty: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to FControl.ControlCount - 1 do
    if FControl.Controls[I].Visible then Exit;
  Result := True;
end;

{ the picture in the bottom right corner of R, Margin px (96 DPI) from its right and bottom edges:
  FHeight px high at 96 DPI - FBase, scaled from the decoded picture again when the DPI changes -;
  where R is too small to hold it with its margins, as large as they leave, in steps of Step px (a
  scaling takes some 10 ms: fewer of them while the container is resized). FInk keeps it at the
  size and in the colour drawn, premultiplied - made again when one of them or FBase changes, and
  kept only once it is filled (a scaling that fails is tried again at the next paint) -, and
  AlphaBlend lays it on the ground at FOpacity per cent }
procedure TEmptyView.PaintPicture(DC: HDC; const R: TRect);
const
  Margin = 12;
  Step = 8;
var
  Dpi, W, H, M, Fit, ByWidth, I: Integer;
  White: Boolean;
  Scaled, Src: TSdImage;
  Ink: HBITMAP;
  Bits: PCardinal;
  A: Cardinal;
begin
  Dpi := GetControlDpi(FControl);
  H := MulDiv(FHeight, Dpi, 96);
  if H <= 0 then Exit;
  if (FBase = nil) or (FBase.Height <> H) then
  begin
    FreeAndNil(FBase);
    DropInk;
    FBase := ScaleImage(FPicture, MulDiv(H, FPicture.Width, FPicture.Height), H, True);
  end;
  W := FBase.Width;
  H := FBase.Height;
  if (W <= 0) or (H <= 0) then Exit;
  M := MulDiv(Margin, Dpi, 96);
  Fit := R.Bottom - 2 * M;
  ByWidth := MulDiv(R.Right - 2 * M, H, W);               // the height that the width allows
  if ByWidth < Fit then Fit := ByWidth;
  if Fit < H then
  begin
    if Fit > Step then H := Fit - Fit mod Step else H := Fit;
    W := MulDiv(H, FBase.Width, FBase.Height);
  end;
  if (W <= 0) or (H <= 0) then Exit;
  White := UIIsDark(TControlAccess(FControl).Color);
  if (FInk = 0) or (W <> FInkW) or (H <> FInkH) or (White <> FInkWhite) then
  begin
    DropInk;
    if (W = FBase.Width) and (H = FBase.Height) then Scaled := nil
    else Scaled := ScaleImage(FBase, W, H, True);
    try
      if Scaled <> nil then Src := Scaled else Src := FBase;
      Ink := UICreateDib32(W, H, Bits);
      if Ink = 0 then Exit;
      for I := 0 to W * H - 1 do
      begin
        A := Src.Pixels[I] shr 24;
        if White then Bits^ := A shl 24 or A shl 16 or A shl 8 or A
        else Bits^ := A shl 24;
        Inc(Bits);
      end;
      FInk := Ink;
      FInkW := W;
      FInkH := H;
      FInkWhite := White;
    finally
      Scaled.Free;
    end;
  end;
  UIAlphaDraw(DC, FInk, R.Right - M - W, R.Bottom - M - H, W, H, 0, 0, FOpacity);
end;

{ UIEmptyPhoto's picture over the whole of R: as large as covering R needs, what overflows cut
  equally at two opposite sides, in its colours. FInk keeps it at that size, premultiplied - made again when
  R's size changes (a resize, another DPI). UIEmptyPhotoCorner's picture goes in its bottom right
  corner instead: FHeight px high at 96 DPI, Margin px from the edges, scaled down in steps of Step
  px while R is too small for it, and laid on the ground at FOpacity per cent }
procedure TEmptyView.PaintPhoto(DC: HDC; const R: TRect);
const
  Margin = 12;
  Step = 8;
var
  Dpi, W, H, M, Fit, ByWidth: Integer;
  Scaled: TSdImage;
  Ink: HBITMAP;
begin
  if FPhotoCorner then
  begin
    Dpi := GetControlDpi(FControl);
    H := MulDiv(FHeight, Dpi, 96);
    if H <= 0 then Exit;
    W := MulDiv(H, FPicture.Width, FPicture.Height);
    if (W <= 0) or (H <= 0) then Exit;
    M := MulDiv(Margin, Dpi, 96);
    Fit := R.Bottom - 2 * M;
    ByWidth := MulDiv(R.Right - 2 * M, H, W);
    if ByWidth < Fit then Fit := ByWidth;
    if Fit < H then
    begin
      if Fit > Step then H := Fit - Fit mod Step else H := Fit;
      W := MulDiv(H, FPicture.Width, FPicture.Height);
    end;
    if (W <= 0) or (H <= 0) then Exit;
    if (FInk = 0) or (W <> FInkW) or (H <> FInkH) then
    begin
      DropInk;
      Scaled := ScaleImage(FPicture, W, H, True);
      try
        Ink := ImageToPremultipliedDib(Scaled);
        if Ink = 0 then Exit;
        FInk := Ink;
        FInkW := W;
        FInkH := H;

      finally
        Scaled.Free;
      end;
    end;
    UIAlphaDraw(DC, FInk, R.Right - M - W, R.Bottom - M - H, W, H, 0, 0, FOpacity);
    Exit;
  end;
  W := R.Right;
  H := MulDiv(W, FPicture.Height, FPicture.Width);
  if FPhotoFit then
  begin
    if H > R.Bottom then
    begin
      H := R.Bottom;
      W := MulDiv(H, FPicture.Width, FPicture.Height);
    end;
  end
  else if H < R.Bottom then
  begin
    H := R.Bottom;
    W := MulDiv(H, FPicture.Width, FPicture.Height);
  end;
  if (W <= 0) or (H <= 0) then Exit;
  if (FInk = 0) or (W <> FInkW) or (H <> FInkH) then
  begin
    DropInk;
    Scaled := ScaleImage(FPicture, W, H, True);
    try
      Ink := ImageToPremultipliedDib(Scaled);
      if Ink = 0 then Exit;
      FInk := Ink;
      FInkW := W;
      FInkH := H;
    finally
      Scaled.Free;
    end;
  end;
  if FPhotoFit then
    UIAlphaDraw(DC, FInk, (R.Right - W) div 2, (R.Bottom - H) div 2, W, H, 0, 0, 100)
  else
    UIAlphaDraw(DC, FInk, 0, 0, R.Right, R.Bottom, (W - R.Right) div 2, (H - R.Bottom) div 2, 100);
end;

procedure TEmptyView.PaintTo(DC: HDC);
const
  Margin = 8;
var
  R: TRect;
  B: TUIBuffer;
  S: Integer;
begin
  Windows.GetClientRect(FControl.Handle, R);

  if not UIBufferBegin(DC, R, B) then Exit;
  try
    UIFill(B.MemDC, R, TControlAccess(FControl).Color);
    if not FPhoto then UIDrawBorder(B.MemDC, R);
    if FPicture <> nil then
    begin
      if FPhoto then PaintPhoto(B.MemDC, R) else PaintPicture(B.MemDC, R);
    end
    else
    begin
      S := FSize;
      while (S > 16) and ((S + 2 * Margin > R.Right) or (S + 2 * Margin > R.Bottom)) do S := S div 2;
      if (FIcon <> 0) and (S + 2 * Margin <= R.Right) and (S + 2 * Margin <= R.Bottom) then
        DrawIconEx(B.MemDC, (R.Right - S) div 2, (R.Bottom - S) div 2, FIcon, S, S, 0, 0, DI_NORMAL);
    end;
    UIBufferCopy(B);
  finally
    UIBufferFree(B);
  end;
end;

{ a move or resize of the window that holds an empty view's container copies no pixels while the
  view is empty: Windows would shift the old picture with the window's origin (the dock moves the
  centre's host down when the file tabs' row appears above it) and show it there until the paint
  that follows puts it back in its corner. The paint redraws the whole container anyway. The
  container itself only changes its size in the host, and a resize repaints it whole. Only a child
  window: a top-level one (a dialog with a picture panel) moves as a whole, its copied pixels are
  right, and discarding them would repaint all its controls at every step of a drag }
procedure TEmptyParentHook.Hook(var Message: TMessage);
var
  I: Integer;
  C: TControl;
  V: TEmptyView;
begin
  if (Message.Msg = WM_WINDOWPOSCHANGING) and
    (GetWindowLong(FControl.Handle, GWL_STYLE) and WS_CHILD <> 0) then
    for I := 0 to FControl.ControlCount - 1 do
    begin
      C := FControl.Controls[I];
      if not (C is TWinControl) or not C.Visible then Continue;
      V := TEmptyView(UIFindHook(TWinControl(C), TEmptyView));
      if (V <> nil) and V.IsEmpty then
      begin
        with PWindowPos(Message.LParam)^ do
          if flags and (SWP_NOMOVE or SWP_NOSIZE) <> SWP_NOMOVE or SWP_NOSIZE then
            flags := flags or SWP_NOCOPYBITS;
        Break;
      end;
    end;
  FOldProc(Message);
end;

procedure TEmptyView.Hook(var Message: TMessage);
var
  PS: TPaintStruct;
  DC: HDC;
begin
  if ((Message.Msg = WM_ERASEBKGND) or (Message.Msg = WM_PAINT)) and IsEmpty then
  begin
    Message.Result := 1;
    if Message.Msg = WM_PAINT then
    begin
      Message.Result := 0;
      if Message.WParam <> 0 then
        PaintTo(HDC(Message.WParam))
      else
      begin
        DC := BeginPaint(FControl.Handle, PS);
        try
          PaintTo(DC);
        finally
          EndPaint(FControl.Handle, PS);
        end;
      end;
    end;
    Exit;
  end;
  FOldProc(Message);
  { its icon or picture lies in the middle or at a corner: a new size paints all of it again, the container's class
    may repaint only what the size uncovers (SdPanels) }
  if (Message.Msg = WM_SIZE) and IsEmpty and FControl.HandleAllocated then InvalidateRect(FControl.Handle, nil, False);
end;

{ the container's empty view - made when it has none -, without an icon or a picture }
function EmptyViewOf(Container: TWinControl): TEmptyView;
begin
  Result := TEmptyView(UIFindHook(Container, TEmptyView));
  if Result = nil then Result := TEmptyView.Create(Container, True);
  if (Container.Parent <> nil) and (UIFindHook(Container.Parent, TEmptyParentHook) = nil) then
    TEmptyParentHook.Create(Container.Parent, True);
  Result.Clear;
end;

procedure UIEmptyView(Container: TWinControl; const IconName: string; Size: Integer);
var
  V: TEmptyView;
begin
  V := EmptyViewOf(Container);
  V.FSize := Size;
  V.FIcon := LoadImage(HInstance, PChar(IconName), IMAGE_ICON, Size, Size, LR_DEFAULTCOLOR);
  if Container.HandleAllocated then InvalidateRect(Container.Handle, nil, False);
end;

{ the view's picture from the program's RCDATA resource PictureName - none when it is missing, GDI+
  cannot read it or it is empty -, and the container painted again }
procedure LoadEmptyPicture(V: TEmptyView; Container: TWinControl; const PictureName: string);
var
  Res: HRSRC;
  Data: string;
begin
  Res := FindResource(HInstance, PChar(PictureName), RT_RCDATA);
  if Res <> 0 then
  begin
    SetString(Data, PChar(LockResource(LoadResource(HInstance, Res))), SizeofResource(HInstance, Res));
    try
      V.FPicture := PictureToImage(Data);
    except
      on EResImage do ;              // no GDI+, or nothing it reads: the view without its picture
    end;
    if (V.FPicture <> nil) and ((V.FPicture.Width = 0) or (V.FPicture.Height = 0)) then
      FreeAndNil(V.FPicture);
  end;
  if Container.HandleAllocated then InvalidateRect(Container.Handle, nil, False);

end;

procedure UIEmptyPicture(Container: TWinControl; const PictureName: string; Height, Opacity: Integer);
var
  V: TEmptyView;
begin
  V := EmptyViewOf(Container);
  if Opacity < 0 then Opacity := 0
  else if Opacity > 100 then Opacity := 100;
  V.FHeight := Height;
  V.FOpacity := Opacity;
  LoadEmptyPicture(V, Container, PictureName);
end;

procedure UIEmptyPhoto(Container: TWinControl; const PictureName: string);
var
  V: TEmptyView;
begin
  V := EmptyViewOf(Container);
  V.FPhoto := True;
  V.FPhotoFit := False;
  LoadEmptyPicture(V, Container, PictureName);
end;

procedure UIEmptyPhotoFit(Container: TWinControl; const PictureName: string);
var
  V: TEmptyView;
begin
  V := EmptyViewOf(Container);
  V.FPhoto := True;
  V.FPhotoFit := True;
  LoadEmptyPicture(V, Container, PictureName);
end;

procedure UIEmptyPhotoCorner(Container: TWinControl; const PictureName: string;
  Height, Opacity: Integer);
var
  V: TEmptyView;
begin
  V := EmptyViewOf(Container);
  if Opacity < 0 then Opacity := 0
  else if Opacity > 100 then Opacity := 100;
  V.FPhoto := True;
  V.FPhotoFit := False;
  V.FPhotoCorner := True;
  V.FHeight := Height;
  V.FOpacity := Opacity;
  LoadEmptyPicture(V, Container, PictureName);
end;

procedure UIDrawToolSeparator(DC: HDC; const R: TRect; Back: TColor);
const
  Inset = 2;                        // the line's ends from R's, and its place left of R's middle:
                                    // where the theme's separator has its line
var
  C: TColor;
begin
  C := UISeparatorColor(Back);
  if R.Right - R.Left > R.Bottom - R.Top then
    UIHLine(DC, R.Left + Inset, R.Right - Inset, R.Top + (R.Bottom - R.Top) div 2 - Inset, C)
  else
    UIVLine(DC, R.Left + (R.Right - R.Left) div 2 - Inset, R.Top + Inset, R.Bottom - Inset, C);
end;

function UISeparatorColor(Back: TColor): TColor;
begin
  Result := UIBlend(clBtnShadow, Back, 60);
end;

procedure UIDrawArrow(C: TCanvas; CX, CY, D: Integer; Dir: TUIArrowDir; Color: TColor);
begin
  if D < 2 then D := 2;
  C.Brush.Color := Color;
  C.Brush.Style := bsSolid;
  C.Pen.Color := Color;
  case Dir of
    uaUp: C.Polygon([Point(CX - D, CY + D div 2), Point(CX + D, CY + D div 2), Point(CX, CY - D div 2 - 1)]);
    uaDown: C.Polygon([Point(CX - D, CY - D div 2), Point(CX + D, CY - D div 2), Point(CX, CY + D div 2 + 1)]);
    uaLeft: C.Polygon([Point(CX + D div 2, CY - D), Point(CX + D div 2, CY + D), Point(CX - D div 2 - 1, CY)]);
    uaRight: C.Polygon([Point(CX - D div 2, CY - D), Point(CX - D div 2, CY + D), Point(CX + D div 2 + 1, CY)]);
  end;
end;

procedure UIDrawScrollArrow(C: TCanvas; const R: TRect; Back, Scrolls: Boolean; State: TUIButtonState;
  Ground: TColor);
const
  Dirs: array[Boolean] of TUIArrowDir = (uaRight, uaLeft);
var
  Ink: TColor;
begin
  if Scrolls then
  begin
    UIDrawFlatButton(C.Handle, R, State, Ground);
    Ink := clBtnText;
  end
  else
    Ink := clGrayText;
  UIDrawArrow(C, (R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2, (R.Right - R.Left) div 4, Dirs[Back], Ink);
end;

procedure UIFill(DC: HDC; const R: TRect; Color: TColor);
var
  Old: COLORREF;
begin
  Old := SetBkColor(DC, ColorToRGB(Color));
  ExtTextOut(DC, 0, 0, ETO_OPAQUE, @R, nil, 0, nil);
  SetBkColor(DC, Old);
end;

{ a 1 px frame (the expand box) }
procedure UIFrame(DC: HDC; const R: TRect; Color: TColor; Open: TUIEdges);
begin
  if not (tsTop in Open) then UIFill(DC, Rect(R.Left, R.Top, R.Right, R.Top + 1), Color);
  if not (tsBottom in Open) then UIFill(DC, Rect(R.Left, R.Bottom - 1, R.Right, R.Bottom), Color);
  if not (tsLeft in Open) then UIFill(DC, Rect(R.Left, R.Top, R.Left + 1, R.Bottom), Color);
  if not (tsRight in Open) then UIFill(DC, Rect(R.Right - 1, R.Top, R.Right, R.Bottom), Color);
end;

function UISwatchSize(Top, Bottom: Integer): Integer;
begin
  Result := ((Bottom - Top) * 2 + 1) div 3;
  if Result < 6 then Result := 6;
end;

function UISwatchWidth(Top, Bottom: Integer): Integer;
var
  S: Integer;
begin
  S := UISwatchSize(Top, Bottom);
  if S div 3 > 3 then Result := S + S div 3 else Result := S + 3;
end;

procedure UIDrawSwatch(DC: HDC; X, Top, Bottom: Integer; Color: TColor);
var
  S: Integer;
  R: TRect;
begin
  S := UISwatchSize(Top, Bottom);
  R := Bounds(X, Top + (Bottom - Top - S) div 2, S, S);
  if (Color <> clNone) and (Color <> clDefault) then UIFill(DC, R, Color);
  UIFrame(DC, R, clBtnShadow);
end;

procedure UIHLine(DC: HDC; X1, X2, Y: Integer; Color: TColor);
begin
  UIFill(DC, Rect(X1, Y, X2, Y + 1), Color);
end;

function UITowardsView(Side: TUITabSide): TUITabSide;
const
  Towards: array[TUITabSide] of TUITabSide = (tsTop, tsBottom, tsRight, tsLeft);
begin
  Result := Towards[Side];
end;

procedure UIEdgeLine(DC: HDC; const R: TRect; Edge: TUITabSide; Color: TColor);
begin
  UIFrame(DC, R, Color, [tsBottom, tsTop, tsLeft, tsRight] - [Edge]);
end;

procedure UIDrawTabAccent(DC: HDC; const R: TRect; Side: TUITabSide);
var
  Bar, TitleText: TColor;
begin
  UITitleColors(Bar, TitleText);
  if ColorToRGB(Bar) = ColorToRGB(clWindow) then Bar := clHighlight;   // white title bars
  UIEdgeLine(DC, R, Side, Bar);
end;

procedure UIVLine(DC: HDC; X, Y1, Y2: Integer; Color: TColor);
begin
  UIFill(DC, Rect(X, Y1, X + 1, Y2), Color);
end;

procedure UIDrawWavyLine(DC: HDC; X1, X2, Y: Integer; Color: TColor);
var
  Pen, Old: HPEN;
  X: Integer;
  Up: Boolean;
begin
  if X2 <= X1 then Exit;
  Pen := CreatePen(PS_SOLID, 1, ColorToRGB(Color));
  Old := SelectObject(DC, Pen);
  MoveToEx(DC, X1, Y + 2, nil);
  X := X1;
  Up := True;
  while X < X2 do
  begin
    Inc(X, 2);
    if X > X2 then X := X2;
    if Up then LineTo(DC, X, Y) else LineTo(DC, X, Y + 2);
    Up := not Up;
  end;
  SelectObject(DC, Old);
  DeleteObject(Pen);
end;

procedure UIDottedHLine(DC: HDC; X1, X2, Y: Integer; Color: TColor; FromStart: Boolean);
var
  X: Integer;
  C: COLORREF;
begin
  C := ColorToRGB(Color);
  X := X1;
  if not FromStart then Inc(X, X1 and 1);
  while X < X2 do
  begin
    SetPixelV(DC, X, Y, C);
    Inc(X, 2);
  end;
end;

procedure UIDottedVLine(DC: HDC; X, Y1, Y2: Integer; Color: TColor; FromStart: Boolean);
var
  Y: Integer;
  C: COLORREF;
begin
  C := ColorToRGB(Color);
  Y := Y1;
  if not FromStart then Inc(Y, Y1 and 1);
  while Y < Y2 do
  begin
    SetPixelV(DC, X, Y, C);
    Inc(Y, 2);
  end;
end;

procedure UIText(DC: HDC; const S: string; var R: TRect; Flags: Cardinal; Color: TColor);
begin
  { explicitly in the system code page: Delphi's own string -> WideString conversion uses the code
    page of the user's locale, which can differ }
  UITextW(DC, ToWide(S, CP_ACP), R, Flags, Color);
end;

procedure UITextW(DC: HDC; const W: WideString; var R: TRect; Flags: Cardinal; Color: TColor);
var
  OldC: COLORREF;
  OldM: Integer;
begin
  OldC := SetTextColor(DC, ColorToRGB(Color));
  OldM := SetBkMode(DC, TRANSPARENT);
  DrawTextW(DC, PWideChar(W), Length(W), R, Flags);
  SetBkMode(DC, OldM);
  SetTextColor(DC, OldC);
end;

function UITextWidth(DC: HDC; const S: string): Integer;
var
  Sz: TSize;
begin
  if S = '' then
    Result := 0
  else
  begin
    GetTextExtentPoint32(DC, PChar(S), Length(S), Sz);
    Result := Sz.cx;
  end;
end;

function UIBufferDC(var Buffer: TBitmap; Control: TControl): HDC;
begin
  if Buffer = nil then Buffer := TBitmap.Create;
  if (Buffer.Width <> Control.Width) or (Buffer.Height <> Control.Height) then
  begin
    Buffer.Width := Control.Width;
    Buffer.Height := Control.Height;
  end;
  Result := Buffer.Canvas.Handle;
end;

procedure UIBufferFlush(Buffer: TBitmap; Canvas: TCanvas);
var
  Clip: TRect;
begin
  Clip := Canvas.ClipRect;
  BitBlt(Canvas.Handle, Clip.Left, Clip.Top, Clip.Right - Clip.Left, Clip.Bottom - Clip.Top,
    Buffer.Canvas.Handle, Clip.Left, Clip.Top, SRCCOPY);
end;

function UIBufferBegin(DC: HDC; const R: TRect; var B: TUIBuffer): Boolean;
begin
  FillChar(B, SizeOf(B), 0);
  Result := (R.Right > R.Left) and (R.Bottom > R.Top);
  if not Result then Exit;
  B.Target := DC;
  B.R := R;
  B.MemDC := CreateCompatibleDC(DC);
  B.Bmp := CreateCompatibleBitmap(DC, R.Right - R.Left, R.Bottom - R.Top);
  B.OldBmp := SelectObject(B.MemDC, B.Bmp);
  SetWindowOrgEx(B.MemDC, R.Left, R.Top, nil);
end;

procedure UIBufferCopy(var B: TUIBuffer);
begin
  if B.MemDC = 0 then Exit;
  SetWindowOrgEx(B.MemDC, 0, 0, nil);
  BitBlt(B.Target, B.R.Left, B.R.Top, B.R.Right - B.R.Left, B.R.Bottom - B.R.Top, B.MemDC, 0, 0, SRCCOPY);
end;

procedure UIBufferFree(var B: TUIBuffer);
begin
  if B.MemDC = 0 then Exit;
  SelectObject(B.MemDC, B.OldBmp);
  DeleteObject(B.Bmp);
  DeleteDC(B.MemDC);
  B.MemDC := 0;
end;

procedure UIAlphaDraw(DC: HDC; Bmp: HBITMAP; X, Y, W, H, SrcX, SrcY, Opacity: Integer);
var
  BmpDC: HDC;
  Old: HGDIOBJ;
  Blend: TBlendFunction;
begin
  if Bmp = 0 then Exit;
  BmpDC := CreateCompatibleDC(DC);
  Old := SelectObject(BmpDC, Bmp);
  try
    Blend.BlendOp := AC_SRC_OVER;
    Blend.BlendFlags := 0;
    Blend.SourceConstantAlpha := (Opacity * 255 + 50) div 100;
    Blend.AlphaFormat := AC_SRC_ALPHA;
    AlphaBlend(DC, X, Y, W, H, BmpDC, SrcX, SrcY, W, H, Blend);
  finally
    SelectObject(BmpDC, Old);
    DeleteDC(BmpDC);
  end;
end;

function UICreateDib32(Width, Height: Integer; out Bits: PCardinal): HBITMAP;
var
  BI: TBitmapInfo;
  P: Pointer;
begin
  FillChar(BI, SizeOf(BI), 0);
  BI.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  BI.bmiHeader.biWidth := Width;
  BI.bmiHeader.biHeight := -Height;                 // negative: top-down
  BI.bmiHeader.biPlanes := 1;
  BI.bmiHeader.biBitCount := 32;
  BI.bmiHeader.biCompression := BI_RGB;
  P := nil;
  Result := CreateDIBSection(0, BI, DIB_RGB_COLORS, P, 0, 0);
  if Result = 0 then P := nil;
  Bits := P;
end;

function UIUpdateLayered(Wnd: HWND; DC: HDC; X, Y, W, H: Integer): Boolean;
var
  ScreenDC: HDC;
  Blend: TBlendFunction;
  Dst, Src: TPoint;
  Size: TSize;
begin
  ScreenDC := GetDC(0);
  try
    Dst := Point(X, Y);
    Size.cx := W;
    Size.cy := H;
    Src := Point(0, 0);
    Blend.BlendOp := AC_SRC_OVER;
    Blend.BlendFlags := 0;
    Blend.SourceConstantAlpha := 255;
    Blend.AlphaFormat := AC_SRC_ALPHA;
    Result := UpdateLayeredWindow(Wnd, ScreenDC, @Dst, @Size, DC, @Src, 0, @Blend, ULW_ALPHA);
  finally
    ReleaseDC(0, ScreenDC);
  end;
end;

{ --- TSdControl, TSdPopupList --- }

destructor TSdControl.Destroy;
begin
  FBuffer.Free;
  inherited Destroy;
end;

procedure TSdControl.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if not FRedrawWhole then
    with Params.WindowClass do style := style and not (CS_HREDRAW or CS_VREDRAW);
end;

procedure TSdControl.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  EraseGround(Message.DC);
  Message.Result := 1;
end;

procedure TSdControl.EraseGround(DC: HDC);
begin
end;

procedure TSdControl.Paint;
begin
  if not FBuffered then Exit;
  UIBufferDC(FBuffer, Self);
  PaintBuffer(FBuffer.Canvas);
  UIBufferFlush(FBuffer, Canvas);
end;

procedure TSdControl.PaintBuffer(C: TCanvas);
begin
end;

{ TSdScrollControl }

procedure TSdScrollControl.UpdateScrollBars;
var
  Size: TPoint;

  procedure Clamp;
  begin
    if FOrigin.X > Size.X - ClientWidth then FOrigin.X := Size.X - ClientWidth;
    if FOrigin.X < 0 then FOrigin.X := 0;
    if FOrigin.Y > Size.Y - ClientHeight then FOrigin.Y := Size.Y - ClientHeight;
    if FOrigin.Y < 0 then FOrigin.Y := 0;
  end;

begin
  if not HandleAllocated or FBarsBusy then Exit;
  FBarsBusy := True;
  try
    Size := ContentSize;
    Clamp;
    UISetScrollBar(Handle, SB_HORZ, Size.X, ClientWidth, FOrigin.X);
    UISetScrollBar(Handle, SB_VERT, Size.Y, ClientHeight, FOrigin.Y);
    { a bar that came or went changed the client: the positions again }
    Clamp;
  finally
    FBarsBusy := False;
  end;
end;

procedure TSdScrollControl.ScrollTo(X, Y: Integer);
begin
  if (X = FOrigin.X) and (Y = FOrigin.Y) then Exit;
  FOrigin := Point(X, Y);
  UpdateScrollBars;
  Invalidate;
end;

procedure TSdScrollControl.WMHScroll(var Message: TWMHScroll);
var
  P: TPoint;
begin
  P := UIScrollOrigin(Self, SB_HORZ, Message.ScrollCode, FOrigin, LineSize);
  ScrollTo(P.X, P.Y);
end;

procedure TSdScrollControl.WMVScroll(var Message: TWMVScroll);
var
  P: TPoint;
begin
  P := UIScrollOrigin(Self, SB_VERT, Message.ScrollCode, FOrigin, LineSize);
  ScrollTo(P.X, P.Y);
end;

constructor TSdPopupList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Visible := False;
  Ctl3D := False;
  ParentCtl3D := False;
  TabStop := False;
  IntegralHeight := False;
  BorderStyle := bsNone;
  UINoListTracking(Self);
end;

procedure TSdPopupList.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  with Params do
  begin
    Style := Style or WS_BORDER;
    ExStyle := WS_EX_TOOLWINDOW or WS_EX_TOPMOST;
    { CS_DBLCLKS stays: a double click chooses in the completion list }
    WindowClass.Style := WindowClass.Style and not (CS_HREDRAW or CS_VREDRAW) or CS_SAVEBITS;
  end;
end;

procedure TSdPopupList.CreateWnd;
begin
  inherited CreateWnd;
  Windows.SetParent(Handle, 0);
  CallWindowProc(DefWndProc, Handle, WM_SETFOCUS, 0, 0);
end;

procedure TSdPopupList.WMMouseActivate(var Message: TWMMouseActivate);
begin
  Message.Result := MA_NOACTIVATE;
end;

procedure TSdPopupList.ShowAt(X, Y, W, H: Integer);
begin
  SetWindowPos(Handle, HWND_TOPMOST, X, Y, W, H, SWP_NOACTIVATE or SWP_SHOWWINDOW);
end;

procedure TSdPopupList.HideList;
begin
  if HandleAllocated then
    SetWindowPos(Handle, 0, 0, 0, 0, 0, SWP_NOZORDER or SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE or
      SWP_HIDEWINDOW);
end;

var
  { the title bars' colours as UIWindowTitleColors last read them from the registry (TitleRead),
    active and inactive, and when: the captions and the chosen tabs paint many times a second while
    the dock is resized }
  TitleRead: Boolean;
  TitleReadTick: Cardinal;
  TitleBack, TitleFore: array[Boolean] of TColor;

const
  TitleKeepMs = 500;          // the colours read are used again for so long

{ The colours Windows draws the title bars in. Active: the accent colour when Settings show it on
  title bars (DWM ColorPrevalence = 1, AccentColor: $AABBGGRR - a TColor in its low three bytes), else
  white; the text white on a dark bar, black on a light one. Inactive: with the accent shown, the
  inactive colour the user gave (AccentColorInactive), else white; the text 40 per cent of black on a
  light bar (#999999 on white: measured on Windows 11, also on AccentColorInactive's #D8D8D8),
  of white on a dark one. Read again when TitleKeepMs have passed since the last reading, and at once
  after a change of the colours (TMenuLook: the main window's WM_SETTINGCHANGE,
  WM_DWMCOLORIZATIONCOLORCHANGED ...): a caption that repaints shows a colour the user has just
  changed. }
procedure UIWindowTitleColors(out Back, Fore: TColor; Active: Boolean);
var
  K: HKEY;
  Prevalence, Accent, Inactive, Size: DWORD;
  HasAccent, HasInactive: Boolean;
begin
  if not TitleRead or (GetTickCount - TitleReadTick >= TitleKeepMs) then
  begin
    HasAccent := False;
    HasInactive := False;
    if RegOpenKeyEx(HKEY_CURRENT_USER, 'Software\Microsoft\Windows\DWM', 0, KEY_READ, K) = ERROR_SUCCESS then
    try
      Size := SizeOf(DWORD);
      if (RegQueryValueEx(K, 'ColorPrevalence', nil, nil, PByte(@Prevalence), @Size) = ERROR_SUCCESS) and
        (Prevalence <> 0) then
      begin
        Size := SizeOf(DWORD);
        HasAccent := RegQueryValueEx(K, 'AccentColor', nil, nil, PByte(@Accent), @Size) = ERROR_SUCCESS;
        Size := SizeOf(DWORD);
        HasInactive := RegQueryValueEx(K, 'AccentColorInactive', nil, nil, PByte(@Inactive), @Size) = ERROR_SUCCESS;
      end;
    finally
      RegCloseKey(K);
    end;
    if HasAccent then TitleBack[True] := TColor(Accent and $FFFFFF) else TitleBack[True] := clWindow;
    if UIIsDark(TitleBack[True]) then TitleFore[True] := clWhite else TitleFore[True] := clBlack;
    if HasInactive then TitleBack[False] := TColor(Inactive and $FFFFFF) else TitleBack[False] := clWindow;
    if UIIsDark(TitleBack[False]) then TitleFore[False] := UIBlend(clWhite, TitleBack[False], 40)
    else TitleFore[False] := UIBlend(clBlack, TitleBack[False], 40);
    TitleReadTick := GetTickCount;
    TitleRead := True;
  end;
  Back := TitleBack[Active];
  Fore := TitleFore[Active];
end;

procedure UIFocusColors(out Back, Fore: TColor);
begin
  UIWindowTitleColors(Back, Fore, True);
end;

procedure UITitleColors(out Back, Fore: TColor; Active: Boolean);
begin
  if Active then
    UIWindowTitleColors(Back, Fore, True)
  else
  begin
    Back := UIBlend(clBtnShadow, clBtnFace, 25);
    Fore := clBtnText;
  end;
end;

const
  CaptionMargin = 2;          // the face colour between a docked view's title bar and the view
  CloseRedHot = $004343E0;    // the close button of Windows' tool windows under the pointer:
  CloseRedDown = $003D3D99;   // #E04343, pressed #993D3D
  ModifiedGreen = $0043A02E;  // a modified file's dot on its tab (UIDrawTabDot): #2EA043
  CaptionFocusFore = clNone;  // the title of the docked group with the keyboard (clNone: the title bars' text)
  CaptionFore = clBtnText;    // ... of the other groups
  TabCloseGap = 5;            // between a tab's close box and the tab's end
  FileTabDrop = 1;            // a file tab's title and close box below the tab's middle

{ the title bar (the text with 7 px of room, centred: 22 px at Segoe UI 9, so that its 16 px
  buttons lie in its middle) and the margin below it }
function UIPaneCaptionHeight: Integer;
begin
  Result := UITextHeight + 7 + CaptionMargin;
end;

{ a square of R's height div Part, at least 5, in the middle of R: the mark of a close box (the
  cross, Part 3) or of a file tab (its dot, Part 2). Its side has the parity of R's, so that it
  lies exactly in the middle - 5 in 13 or 17, 6 in 16 }
function MarkSquare(const R: TRect; Part: Integer): TRect;
var
  N: Integer;
begin
  N := (R.Bottom - R.Top) div Part;
  if N < 5 then N := 5;
  if Odd(N) <> Odd(R.Bottom - R.Top) then Inc(N);
  Result.Left := R.Left + (R.Right - R.Left - N) div 2;
  Result.Top := R.Top + (R.Bottom - R.Top - N) div 2;
  Result.Right := Result.Left + N;
  Result.Bottom := Result.Top + N;
end;

{ A close box: while the pointer is over it or it is pressed a square in the red of the close
  button of a tool window, else, on a tab, one in the shadow's grey - with the cross of that
  button in white -, or on a caption (Cross) only the cross in that colour; the cross 5 x 5 px in
  an odd box, 6 x 6 in an even one, a third of the box with a large UI font: in each row a 2 px
  stroke from either side, meeting in the middle in one pixel (odd) or two (even). }
procedure UIDrawCloseBox(DC: HDC; const R: TRect; State: TUIButtonState; Cross: TColor = clNone);
var
  M: TRect;
  N, Y, K, A, B: Integer;
  Color: TColor;
begin
  Color := clWhite;
  case State of
    bsHot: UIFill(DC, R, CloseRedHot);
    bsDown: UIFill(DC, R, CloseRedDown);
  else
    if Cross = clNone then UIFill(DC, R, clBtnShadow) else Color := Cross;
  end;
  M := MarkSquare(R, 3);
  N := M.Right - M.Left;
  for Y := 0 to N - 1 do
  begin
    K := N - 1 - Y;                              // the strokes' distance from the sides
    if Y < K then K := Y;
    A := M.Left + K;
    B := M.Left + N - 1 - K;
    if A = B then
      UIFill(DC, Rect(A, M.Top + Y, A + 1, M.Top + Y + 1), Color)
    else
    begin
      UIFill(DC, Rect(A, M.Top + Y, A + 2, M.Top + Y + 1), Color);
      UIFill(DC, Rect(B - 1, M.Top + Y, B + 1, M.Top + Y + 1), Color);
    end;
  end;
end;

{ ---------------------------------------------------------------- TSdPressBoxes }

constructor TSdPressBoxes.Create(AControl: TWinControl; ABox: TSdTabBoxFunc);
begin
  inherited Create;
  FControl := AControl;
  FBox := ABox;
  FHot := -1;
  FDown := -1;
end;

function TSdPressBoxes.BoxAt(X, Y: Integer): Integer;
var
  R: TRect;
begin
  Result := 0;
  while FBox(Result, R) do
  begin
    if PtInRect(R, Point(X, Y)) then Exit;
    Inc(Result);
  end;
  Result := -1;
end;

function TSdPressBoxes.State(Index: Integer): TUIButtonState;
begin
  if Index < 0 then Result := bsNormal
  else if FDown >= 0 then
  begin
    if (Index = FDown) and (Index = FHot) then Result := bsDown else Result := bsNormal;
  end
  else if Index = FHot then Result := bsHot
  else Result := bsNormal;
end;

procedure TSdPressBoxes.Repaint(Index: Integer);
var
  R: TRect;
begin
  if (Index >= 0) and FControl.HandleAllocated and FBox(Index, R) then
    InvalidateRect(FControl.Handle, @R, False);
end;

procedure TSdPressBoxes.SetHot(Value: Integer);
begin
  if Value = FHot then Exit;
  Repaint(FHot);
  FHot := Value;
  Repaint(FHot);
end;

function TSdPressBoxes.Press(X, Y: Integer): Boolean;
var
  I: Integer;
begin
  I := BoxAt(X, Y);
  SetHot(-1);
  FDown := I;
  SetHot(I);
  Result := I >= 0;
end;

procedure TSdPressBoxes.Move(X, Y: Integer);
begin
  SetHot(BoxAt(X, Y));
end;

function TSdPressBoxes.Release(X, Y: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  if FDown < 0 then Exit;
  I := BoxAt(X, Y);
  if I = FDown then Result := I;
  Repaint(FDown);
  FDown := -1;
  SetHot(-1);
  SetHot(I);
end;

procedure TSdPressBoxes.Reset;
begin
  Repaint(FDown);
  FDown := -1;
  SetHot(-1);
end;

function TSdPressBoxes.Pressed: Boolean;
begin
  Result := FDown >= 0;
end;

{ A file tab's mark: a dot in the middle of R (its close box), an odd size about half of R's
  height - 7 px in a 13 px box -, green for a modified file, else a light grey between the
  shadow and the face }
procedure UIDrawTabDot(DC: HDC; const R: TRect; Modified: Boolean);
var
  M: TRect;
  Color: COLORREF;
  Brush: HBRUSH;
  Pen: HPEN;
  OldBrush: HBRUSH;
  OldPen: HPEN;
begin
  M := MarkSquare(R, 2);
  if Modified then Color := ModifiedGreen
  else Color := ColorToRGB(UIBlend(clBtnShadow, clBtnFace, 60));
  Brush := CreateSolidBrush(Color);
  Pen := CreatePen(PS_SOLID, 1, Color);
  OldBrush := SelectObject(DC, Brush);
  OldPen := SelectObject(DC, Pen);
  Ellipse(DC, M.Left, M.Top, M.Right, M.Bottom);
  SelectObject(DC, OldPen);
  SelectObject(DC, OldBrush);
  DeleteObject(Pen);
  DeleteObject(Brush);
end;

{ the side of a caption's buttons in a caption Height high (the bar and the margin below it): 6 px
  less than the bar - 16 px with Segoe UI 9. Every close box has it too (UICloseBoxSize) }
function CaptionButtonSide(Height: Integer): Integer;
begin
  Result := Height - CaptionMargin - 6;
end;

{ The buttons at the right end of a caption's bar, squares 6 px less than the bar, in its middle
  from top to bottom (3 px above and below), 2 px from its right end, 1 px apart: the close box
  last (slot 0), the others before it. }
function UIPaneCaptionSlot(const R: TRect; Slot: Integer): TRect;
var
  S, T: Integer;
begin
  S := CaptionButtonSide(R.Bottom - R.Top);
  T := R.Top + 3;
  Result := Rect(R.Right - S - 2, T, R.Right - 2, T + S);
  OffsetRect(Result, -Slot * (S + 1), 0);
end;

{ a docked caption's: the close box last, the pin before it }
function UIPaneCaptionButton(const R: TRect; Index: Integer): TRect;
begin
  if Index = 0 then Result := UIPaneCaptionSlot(R, 1) else Result := UIPaneCaptionSlot(R, 0);
end;

{ the square a caption's glyph is drawn in: 7 x 7 in an odd box, 8 x 8 in an even one, so that it
  lies exactly in the middle; E 1 for the 8 px one }
function GlyphSquare(const R: TRect; out E: Integer): TRect;
var
  N: Integer;
begin
  E := Ord(not Odd(R.Bottom - R.Top));
  N := 7 + E;
  Result.Left := R.Left + (R.Right - R.Left - N) div 2;
  Result.Top := R.Top + (R.Bottom - R.Top - N) div 2;
  Result.Right := Result.Left + N;
  Result.Bottom := Result.Top + N;
end;

{ a 1 px frame round R }
procedure GlyphFrame(DC: HDC; const R: TRect; Color: TColor);
begin
  UIFill(DC, Rect(R.Left, R.Top, R.Right, R.Top + 1), Color);
  UIFill(DC, Rect(R.Left, R.Bottom - 1, R.Right, R.Bottom), Color);
  UIFill(DC, Rect(R.Left, R.Top, R.Left + 1, R.Bottom), Color);
  UIFill(DC, Rect(R.Right - 1, R.Top, R.Right, R.Bottom), Color);
end;

{ The pin of a caption, in the bar's text colour: pinned it stands, the point down; unpinned (the
  group hides at the edge) it lies, the point to the left - as Visual Studio draws it. 7 x 7 in an
  odd box, 8 x 8 in an even one (GlyphSquare): a head with a thick side, a collar, the needle (2 px
  wide at 8). Pins holds the standing pin's rectangles; the lying one is it turned a quarter to the
  right. }
procedure DrawPin(DC: HDC; const R: TRect; Pinned: Boolean; Fore: TColor);
type
  TPinPart = record L, T, RR, B: Integer; end;   // a rectangle of the 7 px pin, E added where it grows
const
  Pins: array[0..4] of TPinPart = (
    (L: 1; T: 0; RR: 6; B: 1),                   // head: its top
    (L: 1; T: 0; RR: 2; B: 3),                   // ... its thin side
    (L: 4; T: 0; RR: 6; B: 3),                   // ... its thick side
    (L: 0; T: 3; RR: 7; B: 4),                   // collar
    (L: 3; T: 4; RR: 4; B: 7));                  // needle
var
  N, E, X, Y, I: Integer;
  P, G: TRect;
begin
  G := GlyphSquare(R, E);                        // E 1 in an even box: the 8 px pin
  N := G.Right - G.Left;
  X := G.Left;
  Y := G.Top;
  for I := Low(Pins) to High(Pins) do
  begin
    { the 8 px pin: one more column right of the middle (4 and up), one more row below the head }
    P.Left := Pins[I].L + E * Ord(Pins[I].L >= 4);
    P.Right := Pins[I].RR + E * Ord(Pins[I].RR >= 4);
    P.Top := Pins[I].T + E * Ord(Pins[I].T >= 3);
    P.Bottom := Pins[I].B + E * Ord(Pins[I].B >= 3);
    if Pinned then
      UIFill(DC, Rect(X + P.Left, Y + P.Top, X + P.Right, Y + P.Bottom), Fore)
    else
      UIFill(DC, Rect(X + N - P.Bottom, Y + P.Left, X + N - P.Top, Y + P.Right), Fore);
  end;
end;

{ A floating group's buttons, 1 px lines in the glyph's square (GlyphSquare) as Windows draws its
  caption buttons: Maximize a frame; Restore two frames, the one in front at the bottom left, of the
  one behind only what it leaves; Dock a frame with a pane filled along its left side. }
procedure DrawWindowGlyph(DC: HDC; const R: TRect; Glyph: TUICaptionGlyph; Fore: TColor);
var
  G: TRect;
  E, N, X, Y: Integer;
begin
  G := GlyphSquare(R, E);
  N := G.Right - G.Left;
  X := G.Left;
  Y := G.Top;
  case Glyph of
    cgMaximize:
      GlyphFrame(DC, G, Fore);
    cgRestore:
      begin
        GlyphFrame(DC, Rect(X, Y + 2, X + N - 2, Y + N), Fore);
        UIFill(DC, Rect(X + 2, Y, X + N, Y + 1), Fore);              // behind: its top
        UIFill(DC, Rect(X + N - 1, Y, X + N, Y + N - 2), Fore);      // ... its right side
        UIFill(DC, Rect(X + 2, Y + 1, X + 3, Y + 2), Fore);          // ... its left side above the front
        UIFill(DC, Rect(X + N - 2, Y + N - 3, X + N, Y + N - 2), Fore);   // ... its bottom right of it
      end;
    cgDock:
      begin
        GlyphFrame(DC, G, Fore);
        UIFill(DC, Rect(X, Y, X + 3, Y + N), Fore);
      end;
  end;
end;

{ a button of a caption in R: a shade of the text colour behind the glyph under the pointer, a
  deeper one pressed; the glyph in the bar's text colour }
procedure DrawCaptionGlyph(DC: HDC; const R: TRect; Glyph: TUICaptionGlyph; State: TUIButtonState;
  Back, Fore: TColor);
begin
  if Glyph = cgNone then Exit;
  if State = bsHot then UIFill(DC, R, UIBlend(Fore, Back, 25))
  else if State = bsDown then UIFill(DC, R, UIBlend(Fore, Back, 45));
  if Glyph in [cgPin, cgUnpinned] then DrawPin(DC, R, Glyph = cgPin, Fore)
  else DrawWindowGlyph(DC, R, Glyph, Fore);
end;

{ The caption of a view: a bar in UIFocusColors while the keyboard is in its group (Active), else
  in the inactive title colours (UITitleColors); the title in the UI font 5 px from its left end,
  the buttons and the close box at its right end (a docked group's pin, a floating group's
  Maximize or Restore and Dock); the margin below it. }
procedure UIDrawPaneCaption(DC: HDC; const R: TRect; const Text: string;
  const Glyphs: array of TUICaptionGlyph; const States: array of TUIButtonState;
  CloseState: TUIButtonState; Active: Boolean);
var
  Bar, TR, B: TRect;
  Old: HFONT;
  Back, Fore: TColor;
  I, Left: Integer;
  State: TUIButtonState;
begin
  if UIFont = nil then SetupFonts;
  if Active then
  begin
    UIFocusColors(Back, Fore);
    if CaptionFocusFore <> clNone then Fore := CaptionFocusFore;
  end
  else
  begin
    UITitleColors(Back, Fore, False);
    Fore := CaptionFore;
  end;
  Bar := Rect(R.Left, R.Top, R.Right, R.Bottom - CaptionMargin);
  UIFill(DC, Bar, Back);
  UIFill(DC, Rect(R.Left, Bar.Bottom, R.Right, R.Bottom), clBtnFace);
  B := UIPaneCaptionSlot(R, 0);
  UIDrawCloseBox(DC, B, CloseState, Fore);
  Left := B.Left;                               // the title runs up to the last button
  for I := 0 to High(Glyphs) do
    if Glyphs[I] <> cgNone then
    begin
      B := UIPaneCaptionSlot(R, I + 1);
      if I <= High(States) then State := States[I] else State := bsNormal;
      DrawCaptionGlyph(DC, B, Glyphs[I], State, Back, Fore);
      Left := B.Left;
    end;
  TR := Bar;
  Inc(TR.Left, 5);
  TR.Right := Left - 2;
  Old := SelectObject(DC, UIFont.Handle);
  UIText(DC, Text, TR, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS, Fore);
  SelectObject(DC, Old);
end;

function UICloseBoxSize: Integer;
begin
  Result := CaptionButtonSide(UIPaneCaptionHeight);
end;

function UITabCloseRoom: Integer;
begin
  Result := UICloseBoxSize;
end;

{ The close box of a file tab drawn in R (a tab above its pages; the dock's tabs have none):
  TabCloseGap from its right end, FileTabDrop below the middle from top to bottom, as the title. }
function UITabCloseRect(const R: TRect): TRect;
var
  S, A, B: Integer;
begin
  S := UICloseBoxSize;
  A := R.Right - R.Left - TabCloseGap - S;
  B := (R.Bottom - R.Top - S) div 2 + FileTabDrop;
  Result := Rect(R.Left + A, R.Top + B, R.Left + A + S, R.Top + B + S);
end;

{ a colour between A and B: Percent of A }
function UIBlend(A, B: TColor; Percent: Integer): TColor;
var
  CA, CB: COLORREF;
begin
  CA := ColorToRGB(A);
  CB := ColorToRGB(B);
  Result := RGB((GetRValue(CA) * Percent + GetRValue(CB) * (100 - Percent)) div 100,
    (GetGValue(CA) * Percent + GetGValue(CB) * (100 - Percent)) div 100,
    (GetBValue(CA) * Percent + GetBValue(CB) * (100 - Percent)) div 100);
end;

function UILuma(Color: TColor): Integer;
var
  C: COLORREF;
begin
  C := ColorToRGB(Color);
  Result := (GetRValue(C) * 299 + GetGValue(C) * 587 + GetBValue(C) * 114) div 1000;
end;

function UIIsDark(Color: TColor): Boolean;
begin
  Result := UILuma(Color) < 128;
end;

{ The title of a tab beside its view is drawn level and turned: in a bitmap kept between tabs and
  paints (grown to the largest tab; its memory DC with it), in the UI font without ClearType -
  made again when the UI font is another. }
var
  TurnDC: HDC;
  TurnBmp, TurnOldBmp: HBITMAP;
  TurnW, TurnH: Integer;
  TurnFont: HFONT;
  TurnLF: TLogFont;

{ the memory DC with a bitmap of at least W x H, compatible with DC }
function TurnSurface(DC: HDC; W, H: Integer): HDC;
begin
  if (TurnDC = 0) or (W > TurnW) or (H > TurnH) then
  begin
    if W < TurnW then W := TurnW;
    if H < TurnH then H := TurnH;
    if TurnDC = 0 then
      TurnDC := CreateCompatibleDC(DC)
    else
    begin
      SelectObject(TurnDC, TurnOldBmp);
      DeleteObject(TurnBmp);
    end;
    TurnBmp := CreateCompatibleBitmap(DC, W, H);
    TurnOldBmp := SelectObject(TurnDC, TurnBmp);
    TurnW := W;
    TurnH := H;
  end;
  Result := TurnDC;
end;

function TurnedFont: HFONT;
var
  LF: TLogFont;
begin
  FillChar(LF, SizeOf(LF), 0);
  GetObject(UIFont.Handle, SizeOf(LF), @LF);
  LF.lfQuality := ANTIALIASED_QUALITY;
  if (TurnFont = 0) or not CompareMem(@LF, @TurnLF, SizeOf(LF)) then
  begin
    if TurnFont <> 0 then DeleteObject(TurnFont);
    TurnFont := CreateFontIndirect(LF);
    TurnLF := LF;
  end;
  Result := TurnFont;
end;

procedure FreeTurnCache;
begin
  if TurnDC <> 0 then
  begin
    SelectObject(TurnDC, TurnOldBmp);
    DeleteObject(TurnBmp);
    DeleteDC(TurnDC);
    TurnDC := 0;
  end;
  if TurnFont <> 0 then DeleteObject(TurnFont);
  TurnFont := 0;
end;

{ A tab - of the dock's groups, the Code / Design tabs, the inspector's, the file tabs:
  flat. The tab chosen (bsChecked) has the window colour, joining
  its view, and the views' flat line along its three outer edges (a tab above its view: left, top
  and right); the others the face colour - a shade darker under the pointer (bsHot) -
  and a dimmed title. The title in the UI font, centred; on a strip left of its view it reads
  upwards, right of it downwards. CloseBox (the file tabs, above their pages): the tab ends in a
  close box (UITabCloseRect, its own state CloseState; bsDisabled: its room only, no box) and the
  title is centred in the rest.
  Images[ImageIndex] (when given): an icon before the title, both centred together and turned
  with it; a tab too short cuts the title (its ellipsis), not the icon. TextColor (when not
  clNone): the title's colour in every state, in place of the state's. BackColor (when not
  clNone): the tab's ground in place of the state's. The chosen tab's outer
  edge is in the colour of Windows' title bars (UIDrawTabAccent): it marks the tab chosen, whether
  its view has the keyboard or not. }
procedure UIDrawTab(DC: HDC; const R: TRect; const Text: WideString; State: TUIButtonState;
  Side: TUITabSide; CloseBox: Boolean; CloseState: TUIButtonState;
  Images: TCustomImageList; ImageIndex: Integer; TextColor: TColor; BackColor: TColor; OpenEdges: TUIEdges);
const
  FLAGS = DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS;
var
  L, T: Integer;                    // the tab along the strip, across it
  TextEnd: Integer;                 // where its title ends along it (as the tab reads)
  Back, Fore: TColor;
  TR: TRect;
  MemDC: HDC;
  Old: HFONT;
  P: array[0..2] of TPoint;

  { the title in Box of D (level), with the icon before it }
  procedure Title(D: HDC; Box: TRect);
  var
    Room, TW, X: Integer;
    Sz: TSize;
  begin
    Room := UITabImageRoom(Images, ImageIndex);
    if Room = 0 then
    begin
      UITextW(D, Text, Box, FLAGS, Fore);
      Exit;
    end;
    TW := 0;
    if (Text <> '') and GetTextExtentPoint32W(D, PWideChar(Text), Length(Text), Sz) then TW := Sz.cx;
    if TW > Box.Right - Box.Left - Room then TW := Box.Right - Box.Left - Room;
    if TW < 0 then TW := 0;
    X := Box.Left + (Box.Right - Box.Left - Room - TW) div 2;
    ImageList_DrawEx(Images.Handle, ImageIndex, D, X, Box.Top + (Box.Bottom - Box.Top - Images.Height) div 2,
      0, 0, CLR_NONE, CLR_NONE, ILD_TRANSPARENT);
    Box := Rect(X + Room, Box.Top, X + Room + TW, Box.Bottom);
    UITextW(D, Text, Box, FLAGS and not DT_CENTER, Fore);
  end;

begin
  if UIFont = nil then SetupFonts;
  if Side in [tsLeft, tsRight] then
  begin
    L := R.Bottom - R.Top;
    T := R.Right - R.Left;
  end
  else
  begin
    L := R.Right - R.Left;
    T := R.Bottom - R.Top;
  end;
  if (L <= 0) or (T <= 0) then Exit;
  TextEnd := L - 4;
  if CloseBox then TextEnd := L - TabCloseGap - UICloseBoxSize;   // the box's left edge
  case State of
    bsChecked:
      begin
        Back := clWindow;
        Fore := clWindowText;
      end;
    bsHot:
      begin
        Back := UIBlend(clBtnFace, clBtnShadow, 80);
        Fore := clBtnText;
      end;
  else
    Back := clBtnFace;
    Fore := UIBlend(clBtnText, clBtnFace, 70);
  end;
  if TextColor <> clNone then Fore := TextColor;
  if BackColor <> clNone then Back := BackColor;
  if Side in [tsTop, tsBottom] then
  begin
    UIFill(DC, R, Back);
    TR := Rect(R.Left + 4, R.Top, R.Left + TextEnd, R.Bottom);
    if CloseBox then OffsetRect(TR, 0, FileTabDrop);   // a file tab
    Old := SelectObject(DC, UIFont.Handle);
    Title(DC, TR);
    SelectObject(DC, Old);
  end
  else
  begin
    { the title turned: drawn level in a bitmap of the tab's colour, without ClearType (its
      colour fringes would lie across the turned glyphs), then turned into place }
    MemDC := TurnSurface(DC, L, T);
    UIFill(MemDC, Rect(0, 0, L, T), Back);
    Old := SelectObject(MemDC, TurnedFont);
    TR := Rect(4, 0, TextEnd, T);
    Title(MemDC, TR);
    SelectObject(MemDC, Old);
    if Side = tsLeft then
    begin
      { a quarter turn to the left: the title reads upwards }
      P[0] := Point(R.Left, R.Bottom);
      P[1] := Point(R.Left, R.Top);
      P[2] := Point(R.Right, R.Bottom);
    end
    else
    begin
      P[0] := Point(R.Right, R.Top);
      P[1] := Point(R.Right, R.Bottom);
      P[2] := Point(R.Left, R.Top);
    end;
    PlgBlt(DC, P, MemDC, 0, 0, L, T, 0, 0, 0);
  end;
  { the views' flat line along its three outer edges; the edge towards its view stays open - there
    the view's frame meets it -, and OpenEdges; its outer edge the accent, unless it is open }
  if State = bsChecked then
  begin
    UIFrame(DC, R, clBtnShadow, [UITowardsView(Side)] + OpenEdges);
    if not (Side in OpenEdges) then UIDrawTabAccent(DC, R, Side);
  end;
  { a caption's close box: the cross alone in the title's colour, the red square under the pointer }
  if CloseBox and (CloseState <> bsDisabled) then UIDrawCloseBox(DC, UITabCloseRect(R), CloseState, Fore);
end;

{ the icon and a 4 px gap before the title }
function UITabImageRoom(Images: TCustomImageList; ImageIndex: Integer): Integer;
begin
  if (Images <> nil) and (ImageIndex >= 0) and (ImageIndex < Images.Count) then Result := Images.Width + 4
  else Result := 0;
end;

{ a strip of tabs: text height + 6 (21 with Segoe UI 9) }
function UIDockTabHeight: Integer;
begin
  Result := UITextHeight + 6;
end;

{ A component as Delphi 6 shows a non-visual one on a form (measured from a screenshot): a
  clBtnFace tile with a 1 px raised bevel - the top line the full width, the left one stopping
  above the bottom line, the bottom line the full width, the right one starting below the top
  line - and the 24 x 24 bitmap at (2, 2). Also the rows of the Components view's classic look. }
procedure UIDrawComponentTile(DC: HDC; const R: TRect; Bmp: TBitmap);
var
  C: TCanvas;
  Saved: Integer;
begin
  UIFill(DC, R, clBtnFace);
  UIHLine(DC, R.Left, R.Right, R.Top, clBtnHighlight);
  UIVLine(DC, R.Left, R.Top, R.Bottom - 1, clBtnHighlight);
  UIVLine(DC, R.Right - 1, R.Top + 1, R.Bottom, clBtnShadow);
  UIHLine(DC, R.Left, R.Right, R.Bottom - 1, clBtnShadow);
  if Bmp = nil then Exit;
  { a canvas lent the DC selects the stock objects into it when it lets go: the caller's font and
    brush (a list box's canvas) come back with RestoreDC }
  Saved := SaveDC(DC);
  C := TCanvas.Create;
  try
    C.Handle := DC;
    C.Draw(R.Left + 2, R.Top + 2, Bmp);
  finally
    C.Handle := 0;
    C.Free;
    RestoreDC(DC, Saved);
  end;
end;

{ The expand box of the Delphi 6 Object Inspector: a black 9 x 9 frame on white with a 5 px
  plus or minus. Delphi draws it itself: it is not an element of the visual style. }
procedure UIDrawExpandBox(DC: HDC; X, Y: Integer; Expanded: Boolean; Size: Integer);
var
  R: TRect;
  M: Integer;
begin
  Size := Size or 1;               // odd: the glyph has a middle pixel
  M := Size div 2;
  R := Rect(X, Y, X + Size, Y + Size);
  UIFill(DC, R, clWindow);
  UIFrame(DC, R, clBtnText);
  UIHLine(DC, X + 2, X + Size - 2, Y + M, clBtnText);
  if not Expanded then UIVLine(DC, X + M, Y + 2, Y + Size - 2, clBtnText);
end;

const
  { the visual style's glyph of a tree view's item under the pointer (Vista) }
  TVP_HOTGLYPH = 4;
  HGLPS_CLOSED = 1;
  HGLPS_OPENED = 2;

var
  TreeTheme: HTHEME;                 // Explorer's tree view: the glyphs
  TreeThemeOpened: Boolean;
  TreeInk: TRect;                    // where the open glyph's pixels lie in its part ...
  TreeInkSize: Integer;              // ... of this side; 0: not measured

function TreeGlyphTheme: HTHEME;
begin
  if not TreeThemeOpened and Assigned(OpenThemeData) then
  begin
    TreeThemeOpened := True;
    TreeTheme := OpenThemeData(0, 'Explorer::TreeView');
    if TreeTheme = 0 then TreeTheme := OpenThemeData(0, 'TreeView');
  end;
  Result := TreeTheme;
end;

procedure UICloseTreeTheme;
begin
  if (TreeTheme <> 0) and Assigned(CloseThemeData) then CloseThemeData(TreeTheme);
  TreeTheme := 0;
  TreeThemeOpened := False;
  TreeInkSize := 0;
end;

function UITreeGlyphSize(DC: HDC): Integer;
var
  S: TSize;
begin
  Result := 9;
  if (TreeGlyphTheme <> 0) and Assigned(GetThemePartSize) and
    (GetThemePartSize(TreeTheme, DC, TVP_GLYPH, GLPS_CLOSED, nil, TS_DRAW, S) = S_OK) and (S.cx > Result) then
    Result := S.cx;
end;

function UIDrawTreeSelection(DC: HDC; const Box, Clip: TRect; Focused: Boolean): Boolean;
const
  States: array[Boolean] of Integer = (TREIS_SELECTEDNOTFOCUS, TREIS_SELECTED);
begin
  Result := (TreeGlyphTheme <> 0) and Assigned(DrawThemeBackground) and
    (DrawThemeBackground(TreeTheme, DC, TVP_TREEITEM, States[Focused], Box, @Clip) = S_OK);
end;

procedure UIDrawTreeGlyph(DC: HDC; const R: TRect; Opened, Hot: Boolean);
const
  States: array[Boolean] of Integer = (GLPS_CLOSED, GLPS_OPENED);
  HotStates: array[Boolean] of Integer = (HGLPS_CLOSED, HGLPS_OPENED);
begin
  if (TreeGlyphTheme <> 0) and Assigned(DrawThemeBackground) then
  begin
    if Hot and (DrawThemeBackground(TreeTheme, DC, TVP_HOTGLYPH, HotStates[Opened], R, nil) = S_OK) then Exit;
    if DrawThemeBackground(TreeTheme, DC, TVP_GLYPH, States[Opened], R, nil) = S_OK then Exit;
  end;
  UIDrawExpandBox(DC, R.Left + (R.Right - R.Left - 9) div 2, R.Top + (R.Bottom - R.Top - 9) div 2, Opened);
end;

{ The pixels of the open glyph in its S x S part: the visual styles do not centre the chevron in
  the part (Windows 11: columns 3 - 11 and rows 5 - 10 of 16), so a glyph centred on its own is
  centred by its ink. Measured once per side and theme, on white; the whole part if nothing shows. }
function TreeGlyphInk(S: Integer): TRect;
const
  Paper = 245;                       // a channel below this is ink (antialiased edges included)
var
  Bmp: HBITMAP;
  Bits, P: PCardinal;
  MemDC: HDC;
  Old: HGDIOBJ;
  X, Y: Integer;
  C: Cardinal;
  Ink: TRect;
begin
  if TreeInkSize <> S then
  begin
    TreeInkSize := S;
    TreeInk := Rect(0, 0, S, S);
    Bmp := UICreateDib32(S, S, Bits);
    if Bmp <> 0 then
    begin
      MemDC := CreateCompatibleDC(0);
      Old := SelectObject(MemDC, Bmp);
      try
        FillChar(Bits^, S * S * SizeOf(Cardinal), $FF);
        UIDrawTreeGlyph(MemDC, Rect(0, 0, S, S), True);
        GdiFlush;
        Ink := Rect(S, S, 0, 0);
        P := Bits;
        for Y := 0 to S - 1 do
          for X := 0 to S - 1 do
          begin
            C := P^;
            if (C and $FF < Paper) or ((C shr 8) and $FF < Paper) or ((C shr 16) and $FF < Paper) then
            begin
              if X < Ink.Left then Ink.Left := X;
              if Y < Ink.Top then Ink.Top := Y;
              if X >= Ink.Right then Ink.Right := X + 1;
              if Y >= Ink.Bottom then Ink.Bottom := Y + 1;
            end;
            Inc(P);
          end;
        if Ink.Left < Ink.Right then TreeInk := Ink;
      finally
        SelectObject(MemDC, Old);
        DeleteDC(MemDC);
        DeleteObject(Bmp);
      end;
    end;
  end;
  Result := TreeInk;
end;

function UICheckBoxSize: Integer;
var
  S: TSize;
begin
  Result := 13;
  if ThemeServices.ThemesEnabled and
    (GetThemePartSize(ThemeServices.Theme[teButton], 0, BP_CHECKBOX, CBS_UNCHECKEDNORMAL, nil,
    TS_DRAW, S) = S_OK) and (S.cy > 0) then
    Result := S.cy;
end;

{ One flat line in the shadow colour around R - no classic bevel. }
procedure UIDrawBorder(DC: HDC; const R: TRect);
begin
  UIFrame(DC, R, clBtnShadow);
end;

procedure UIDrawViewStatus(DC: HDC; const R: TRect; const Text: string; Ground, Ink: TColor);
var
  T: TRect;
  Old: HFONT;
begin
  UIFill(DC, R, Ground);
  UIVLine(DC, R.Left, R.Top, R.Bottom, clBtnShadow);
  UIVLine(DC, R.Right - 1, R.Top, R.Bottom, clBtnShadow);
  UIHLine(DC, R.Left, R.Right, R.Bottom - 1, clBtnShadow);
  T := R;
  InflateRect(T, -4, 0);
  Old := SelectObject(DC, UIFont.Handle);
  UIText(DC, Text, T, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or DT_PATH_ELLIPSIS,
    Ink);
  SelectObject(DC, Old);
end;

{ A window with WS_BORDER has a 1 px frame that Windows draws black: after its WM_NCPAINT this
  draws the IDE's flat border over it (the scroll bars in the frame stay Windows'). }
procedure UIPaintFrameBorder(Wnd: HWND);
var
  DC: HDC;
  R: TRect;
begin
  DC := GetWindowDC(Wnd);
  if DC = 0 then Exit;
  try
    GetWindowRect(Wnd, R);
    OffsetRect(R, -R.Left, -R.Top);
    UIDrawBorder(DC, R);
  finally
    ReleaseDC(Wnd, DC);
  end;
end;

type
  { paints the flat border over the theme's frame. A combo box draws its frame in its client
    area: after WM_PAINT - into the buffer when it paints double-buffered (the VCL sends
    WM_PAINT again with its memory DC), so the theme's line never reaches the screen. An edit's
    frame is its client edge, 2 px of non-client area: after WM_NCPAINT, the outer line the
    border and the inner one the edit's colour. }
  TFlatBorder = class(TUIWindowHook)
  private
    FBufferDrawn: Boolean;  // a combo box's paint drew the frame into the VCL's buffer
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TFlatBorder.Hook(var Message: TMessage);

  { the frame, and the theme's rounded corners inside it filled as the face next to them }
  procedure PaintCombo(DC: HDC);
  var
    W, H: Integer;
  begin
    W := FControl.Width;
    H := FControl.Height;
    UIDrawBorder(DC, Rect(0, 0, W, H));
    SetPixel(DC, 1, 1, GetPixel(DC, 2, 1));
    SetPixel(DC, W - 2, 1, GetPixel(DC, W - 3, 1));
    SetPixel(DC, 1, H - 2, GetPixel(DC, 2, H - 2));
    SetPixel(DC, W - 2, H - 2, GetPixel(DC, W - 3, H - 2));
  end;

var
  DC: HDC;
  R: TRect;
begin
  { a paint of a combo box: drawn into the buffer when the VCL paints through one (the WM_PAINT it sends with its
    DC, inside this one), else on the screen - not both: the buffer reaches the screen with the frame, and a frame
    drawn on the screen as well read its corners' pixels back from it, which is slow }
  if (Message.Msg = WM_PAINT) and (Message.WParam = 0) and (FControl is TCustomComboBox) then
    FBufferDrawn := False;
  FOldProc(Message);
  if not FControl.HandleAllocated then Exit;
  if FControl is TCustomComboBox then
  begin
    if Message.Msg <> WM_PAINT then Exit;
    if Message.WParam <> 0 then
    begin
      PaintCombo(HDC(Message.WParam));
      FBufferDrawn := True;
    end
    else if not FBufferDrawn then
    begin
      DC := GetDC(FControl.Handle);
      try
        PaintCombo(DC);
      finally
        ReleaseDC(FControl.Handle, DC);
      end;
    end;
  end
  else if (Message.Msg = WM_NCPAINT) or (Message.Msg = WM_NCACTIVATE) then
  begin
    DC := GetWindowDC(FControl.Handle);
    try
      R := Rect(0, 0, FControl.Width, FControl.Height);
      UIDrawBorder(DC, R);
      InflateRect(R, -1, -1);
      UIFrame(DC, R, TControlAccess(FControl).Color);
    finally
      ReleaseDC(FControl.Handle, DC);
    end;
  end;
end;

procedure UIFlatBorder(Control: TWinControl);
begin
  if UIFindHook(Control, TFlatBorder) = nil then TFlatBorder.Create(Control, True);
  if Control.HandleAllocated then
    RedrawWindow(Control.Handle, nil, 0, RDW_INVALIDATE or RDW_FRAME);
end;

type
  { 1 px of non-client area at the left and / or the right side, a line in the border's colour; a scroll bar
    stays beside the client area, inside the lines }
  TSideBorders = class(TUIWindowHook)
  private
    FLeft, FRight: Boolean;
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TSideBorders.Hook(var Message: TMessage);
var
  DC: HDC;
  R: TRect;
begin
  FOldProc(Message);
  case Message.Msg of
    WM_NCCALCSIZE:
      with PRect(Message.LParam)^ do
      begin
        if FLeft then Inc(Left);
        if FRight then Dec(Right);
      end;
    WM_NCPAINT, WM_NCACTIVATE:
      if FControl.HandleAllocated then
      begin
        DC := GetWindowDC(FControl.Handle);
        if DC = 0 then Exit;
        try
          GetWindowRect(FControl.Handle, R);
          OffsetRect(R, -R.Left, -R.Top);
          if FLeft then UIVLine(DC, 0, 0, R.Bottom, clBtnShadow);
          if FRight then UIVLine(DC, R.Right - 1, 0, R.Bottom, clBtnShadow);
        finally
          ReleaseDC(FControl.Handle, DC);
        end;
      end;
  end;
end;

procedure UISideBorders(Control: TWinControl; Left: Boolean; Right: Boolean);
var
  H: TSideBorders;
begin
  H := TSideBorders(UIFindHook(Control, TSideBorders));
  if H = nil then H := TSideBorders.Create(Control, True);
  H.FLeft := Left;
  H.FRight := Right;
  UIFrameChanged(Control);
end;

type
  TCueBanner = class(TUIWindowHook)
  private
    FCue: WideString;
    FFocused: Boolean;
    procedure Apply;
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TCueBanner.Apply;
begin
  if FControl.HandleAllocated then
    SendMessage(FControl.Handle, EM_SETCUEBANNER, Ord(FFocused), LPARAM(PWideChar(FCue)));
end;

procedure TCueBanner.Hook(var Message: TMessage);
begin
  FOldProc(Message);
  if Message.Msg = WM_CREATE then Apply;
end;

procedure UICueBanner(Edit: TCustomEdit; const Cue: WideString; Focused: Boolean = False);
var
  H: TCueBanner;
begin
  H := TCueBanner(UIFindHook(Edit, TCueBanner));
  if H = nil then H := TCueBanner.Create(Edit, True);
  H.FCue := Cue;
  H.FFocused := Focused;
  H.Apply;
end;

{ A themed push button's face is transparent at the rounded corners: the caller's background
  shows there. }
var
  PushInset: Integer = -1;

{ How many pixels the visual style leaves untouched around a push button: the styles of
  Windows 10 and 11 draw the frame 1 px inside the rectangle, the older ones on its edge. }
function ThemedPushInset: Integer;
const
  Probe = TColor($00FD01FE);
var
  Bmp: TBitmap;
  R: TRect;
begin
  if PushInset < 0 then
  begin
    PushInset := 0;
    Bmp := TBitmap.Create;
    try
      Bmp.PixelFormat := pf24bit;
      Bmp.Width := 32;
      Bmp.Height := 32;
      Bmp.Canvas.Brush.Color := Probe;
      R := Rect(0, 0, 32, 32);
      Bmp.Canvas.FillRect(R);
      ThemeServices.DrawElement(Bmp.Canvas.Handle, ThemeServices.GetElementDetails(tbPushButtonNormal), R);
      while (PushInset < 4) and (Bmp.Canvas.Pixels[PushInset, 16] = Probe) and
        (Bmp.Canvas.Pixels[16, PushInset] = Probe) do
        Inc(PushInset);
      if PushInset = 4 then PushInset := 0;     // nothing was drawn at all
    finally
      Bmp.Free;
    end;
  end;
  Result := PushInset;
end;

{ A glyph centred on the value's clWindow ground, with no frame or box in any state: the open
  tree item's chevron of the visual style (value list) or three 2 x 2 dots 2 px apart (dialog).
  Only bsDisabled shows: the dots in clGrayText. }
procedure UIDrawGlyphButton(DC: HDC; const R: TRect; Glyph: TUIGlyph; State: TUIButtonState);
var
  W, H, X, Y, I, S: Integer;
  C: TColor;
  Ink: TRect;
begin
  UIFill(DC, R, clWindow);
  if State = bsDisabled then C := clGrayText else C := clWindowText;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  case Glyph of
    ugDropArrow:
      begin
        { the chevron's ink centred; an odd remainder goes above it and left of it, as the
          chevron's antialiased point makes its lowest row the faintest }
        S := UITreeGlyphSize(DC);
        Ink := TreeGlyphInk(S);
        X := R.Left + (W - (Ink.Right - Ink.Left) + 1) div 2 - Ink.Left;
        Y := R.Top + (H - (Ink.Bottom - Ink.Top) + 1) div 2 - Ink.Top;
        UIDrawTreeGlyph(DC, Rect(X, Y, X + S, Y + S), True);
      end;
    ugEllipsis:
      begin
        X := R.Left + (W - 10) div 2;
        Y := R.Top + (H - 2) div 2;
        for I := 0 to 2 do UIFill(DC, Rect(X + I * 4, Y, X + I * 4 + 2, Y + 2), C);
      end;
  end;
end;

function UIAccentTint(Ground: TColor; Strong: Boolean): TColor;
const
  Tint: array[Boolean] of Integer = (12, 25);
begin
  Result := UIBlend(clHighlight, Ground, Tint[Strong]);
end;

{ the accent box of tool buttons and menu items (Visual Studio's, square - no round corners): a
  tint of the accent colour on Ground, light
  under the pointer, Strong when pressed, checked or chosen, in a 1 px edge of the accent colour
  darkened }
procedure DrawAccent(DC: HDC; const R: TRect; Ground: TColor; Strong: Boolean);
begin
  UIFill(DC, R, UIBlend(clHighlight, clBtnText, 70));
  UIFill(DC, Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1), UIAccentTint(Ground, Strong));
end;

procedure UIDrawFlatButton(DC: HDC; const R: TRect; State: TUIButtonState; Ground: TColor);
begin
  case State of
    bsHot: DrawAccent(DC, R, Ground, False);
    bsDown, bsChecked: DrawAccent(DC, R, Ground, True);
  end;
end;

function UIBarColor: TColor;
begin
  Result := clWindow;
end;

procedure UIDrawGripper(DC: HDC; const R: TRect);
var
  RR: TRect;
begin
  RR := R;
  ThemeServices.DrawElement(DC, ThemeServices.GetElementDetails(trGripper), RR);
end;

{ --- menus in D6 Studio's flat style -----------------------------------------------------------
  Visual Studio 2019's menus on a white ground: square boxes with a 1 px edge, 22 px items,
  separators from the text column. Every item is drawn in a bitmap and copied in one piece (no
  flicker: ground, box and text went to the screen one after the other). }

const
  ODS_NOACCEL = $0100;              // not in Delphi 6's Windows.pas
  MenuGutter = 26;                  // a popup's icon column (the icon centred in it)
  MenuTextX = 32;                   // where an item's text starts
  MenuSeparatorX = 28;              // where a separator starts
  MenuArrowRoom = 24;               // the submenu arrow at the right end
  MenuShortcutGap = 32;             // between the text and the shortcut
  MenuBarPadX = 10;                 // a menu bar item: room beside its text

function MenuItemHeight: Integer;   // a popup's item; 22 px for Segoe UI 9, as Visual Studio's
begin
  Result := UITextHeight + 7;
end;


{ an item's text; a caption with a tab (a key the editor handles itself, not a menu shortcut:
  '&Code Completion'#9'Ctrl+Space') is text before it and shortcut after it, as Windows' own
  menus show it }
function MenuItemText(Item: TMenuItem): WideString;
var
  P: Integer;
begin
  Result := '';
  if Assigned(UIMenuTextW) then Result := UIMenuTextW(Item);
  if Result = '' then Result := ToWide(Item.Caption, CP_ACP);
  P := Pos(WideChar(#9), Result);
  if P > 0 then Result := Copy(Result, 1, P - 1);
end;

function MenuShortcutText(Item: TMenuItem): string;
var
  P: Integer;
begin
  Result := '';
  if Item.Count > 0 then Exit;
  if Item.ShortCut <> 0 then
    Result := ShortCutToText(Item.ShortCut)
  else
  begin
    P := Pos(#9, Item.Caption);
    if P > 0 then Result := Copy(Item.Caption, P + 1, MaxInt);
  end;
end;

function IsMenuBarItem(Item: TMenuItem): Boolean;
begin
  Result := (Item.Parent <> nil) and (Item.Parent.Parent = nil) and (Item.GetParentMenu is TMainMenu);
end;

procedure MeasureMenuItem(Item: TMenuItem; var W, H: Integer);
var
  DC: HDC;
  Old: HGDIOBJ;
  R: TRect;
  T: WideString;
  S: string;
  TW, SW: Integer;
begin
  if Item.IsLine then
  begin
    W := 16;
    H := 9;
    Exit;
  end;
  if UIFont = nil then SetupFonts;
  DC := GetDC(0);
  Old := SelectObject(DC, UIFont.Handle);
  try
    T := MenuItemText(Item);
    R := Rect(0, 0, 0, 0);
    DrawTextW(DC, PWideChar(T), Length(T), R, DT_CALCRECT or DT_SINGLELINE);
    TW := R.Right;
    S := MenuShortcutText(Item);
    if S <> '' then SW := UITextWidth(DC, S) else SW := 0;
  finally
    SelectObject(DC, Old);
    ReleaseDC(0, DC);
  end;
  if IsMenuBarItem(Item) then
  begin
    { padding beside the text; the bar's height is Windows' own (SM_CYMENU: an owner-drawn item's
      height does not change it) }
    W := TW + 2 * MenuBarPadX;
    H := UITextHeight + 6;
  end
  else
  begin
    W := MenuTextX + TW + MenuArrowRoom;
    if SW > 0 then Inc(W, MenuShortcutGap + SW);
    H := MenuItemHeight;
  end;
  { Windows makes an owner-drawn item wider by its check mark column - also in the menu bar }
  Dec(W, GetSystemMetrics(SM_CXMENUCHECK) - 1);
end;

var
  IconFace: string;            // UIIconFontFace's answer ...
  IconFaceKnown: Boolean;      // ... once looked up
  CheckFont: HFONT;            // the icon font of the menus' check marks (0: not made yet)

function UIIconFontFace: string;
const
  Faces: array[0..1] of string = ('Segoe Fluent Icons', 'Segoe MDL2 Assets');
var
  I: Integer;
  DC: HDC;
  F: HFONT;
  Old: HGDIOBJ;
  Face: array[0..LF_FACESIZE] of Char;
begin
  if not IconFaceKnown then
  begin
    IconFaceKnown := True;
    DC := GetDC(0);
    try
      for I := Low(Faces) to High(Faces) do
      begin
        F := CreateFont(-16, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
          CLIP_DEFAULT_PRECIS, DEFAULT_QUALITY, DEFAULT_PITCH, PChar(Faces[I]));
        { Windows gives another font when the face is not there }
        Old := SelectObject(DC, F);
        GetTextFace(DC, SizeOf(Face), Face);
        SelectObject(DC, Old);
        DeleteObject(F);
        if SameText(Face, Faces[I]) then
        begin
          IconFace := Faces[I];
          Break;
        end;
      end;
    finally
      ReleaseDC(0, DC);
    end;
  end;
  Result := IconFace;
end;

{ Windows' icon font for the menus' check marks, 0 without one }
function MenuCheckFont: HFONT;
const
  CLEARTYPE_QUALITY = 5;
begin
  if (CheckFont = 0) and (UIIconFontFace <> '') then
    CheckFont := CreateFont(-16, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
      CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, PChar(UIIconFontFace));
  Result := CheckFont;
end;

{ the check mark of a menu item (Radio: its bullet) in Color, centred in R: the glyphs of
  Windows' own menus, CheckMark and RadioBullet of its icon font; without that font the visual
  style's MENU_POPUPCHECK }
procedure DrawMenuCheck(DC: HDC; const R: TRect; Radio, Disabled: Boolean; Color: TColor);
const
  MENU_POPUPCHECK = 11;
  MC_CHECKMARKNORMAL = 1;
  MC_BULLETNORMAL = 3;
  Glyphs: array[Boolean] of Word = ($E73E, $E915);
var
  D: TThemedElementDetails;
  Size: TSize;
  G: TRect;
  Old: HGDIOBJ;
  W: WideChar;
begin
  if MenuCheckFont <> 0 then
  begin
    Old := SelectObject(DC, MenuCheckFont);
    try
      W := WideChar(Glyphs[Radio]);
      G := R;
      SetBkMode(DC, TRANSPARENT);
      SetTextColor(DC, ColorToRGB(Color));
      DrawTextW(DC, @W, 1, G, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    finally
      SelectObject(DC, Old);
    end;
    Exit;
  end;
  if not ThemeServices.ThemesEnabled then Exit;
  { a part of Windows Vista's MENU class, which Delphi 6's element list does not name: the
    details by number, drawn through the VCL's theme of the class }
  D.Element := teMenu;
  D.Part := MENU_POPUPCHECK;
  if Radio then D.State := MC_BULLETNORMAL else D.State := MC_CHECKMARKNORMAL;
  if Disabled then Inc(D.State);
  if GetThemePartSize(ThemeServices.Theme[teMenu], DC, D.Part, D.State, nil, TS_TRUE, Size) <> S_OK then
  begin
    Size.cx := R.Right - R.Left;
    Size.cy := R.Bottom - R.Top;
  end;
  G.Left := R.Left + (R.Right - R.Left - Size.cx) div 2;
  G.Top := R.Top + (R.Bottom - R.Top - Size.cy) div 2;
  G.Right := G.Left + Size.cx;
  G.Bottom := G.Top + Size.cy;
  ThemeServices.DrawElement(DC, D, G);
end;

var
  DisabledFor: TCustomImageList;    // UIDisabledImages
  DisabledList: HIMAGELIST;

procedure DrawMenuImage(Images: TCustomImageList; Index: Integer; DC: HDC; X, Y: Integer; Disabled: Boolean);
var
  P: TImageListDrawParamsEx;        // comctl32 6's: with fState
begin
  FillChar(P, SizeOf(P), 0);
  P.cbSize := SizeOf(P);
  P.himl := Images.Handle;
  if Disabled and (Images = DisabledFor) and (DisabledList <> 0) then
  begin
    P.himl := DisabledList;
    Disabled := False;
  end;
  P.i := Index;
  P.hdcDst := DC;
  P.x := X;
  P.y := Y;
  P.rgbBk := CLR_NONE;
  P.rgbFg := CLR_NONE;
  P.fStyle := ILD_TRANSPARENT;
  if Disabled then P.fState := ILS_SATURATE;
  ImageList_DrawIndirect(@P);
end;

var
  { a menu of the menu bar is open: its item is drawn open (else under the pointer - in the
    keyboard's menu mode Windows selects an item without opening its menu) }
  MenuBarOpen: Boolean;
  OpenBarItem: TRect;          // ... that item, screen coordinates

{ the colour of Windows' frame around a popup (the open menu bar item continues it) }
function MenuFrameColor: TColor;
begin
  Result := clBtnShadow;
end;

procedure DrawMenuItem(Item: TMenuItem; DC: HDC; const R: TRect; State: UINT);
var
  Selected, Disabled, Checked: Boolean;
  Back, Fore: TColor;
  Old: HGDIOBJ;
  TR, CR: TRect;
  T: WideString;
  S: string;
  Images: TCustomImageList;
  Index, Flags: Integer;
begin
  if UIFont = nil then SetupFonts;
  Selected := State and (ODS_SELECTED or ODS_HOTLIGHT) <> 0;
  Disabled := State and (ODS_DISABLED or ODS_GRAYED) <> 0;
  Checked := State and ODS_CHECKED <> 0;
  if Disabled or (State and ODS_INACTIVE <> 0) then Fore := clGrayText else Fore := clMenuText;
  Flags := DT_SINGLELINE or DT_VCENTER;
  if State and ODS_NOACCEL <> 0 then Flags := Flags or DT_HIDEPREFIX;
  Old := SelectObject(DC, UIFont.Handle);
  try
    if IsMenuBarItem(Item) then Back := UIBarColor else Back := clWindow;
    UIFill(DC, R, Back);
    if IsMenuBarItem(Item) then
    begin
      { the menu bar: a light box under the pointer; while its menu is open a box of the menu's
        frame, open at the bottom towards the menu (OpenMenuGap). Both are as high as the bar
        (the bar's height is Windows' own) }
      if not Disabled then
        if (State and ODS_SELECTED <> 0) and MenuBarOpen then
        begin
          UIFill(DC, R, MenuFrameColor);
          UIFill(DC, Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom), Back);
        end
        else if State and (ODS_SELECTED or ODS_HOTLIGHT) <> 0 then
          DrawAccent(DC, R, Back, False);
      TR := R;
      UITextW(DC, MenuItemText(Item), TR, Flags or DT_CENTER, Fore);
      Exit;
    end;
    { a popup: the icons in a column of their own (not shaded: the menu's margins above the
      first item and below the last cannot be drawn on, a shade stopped short there) }
    if Item.IsLine then
    begin
      UIHLine(DC, R.Left + MenuSeparatorX, R.Right, (R.Top + R.Bottom) div 2, UISeparatorColor(Back));
      Exit;
    end;
    if Selected and not Disabled then DrawAccent(DC, R, Back, True);
    { the icon on a box when checked; a checked item without one has Windows' check mark (a
      bullet for a radio item) }
    CR := Rect(R.Left + 2, R.Top + 2, R.Left + MenuGutter - 2, R.Bottom - 2);
    if Checked then DrawAccent(DC, CR, Back, True);
    Images := Item.GetImageList;
    Index := Item.ImageIndex;
    if (Images <> nil) and (Index >= 0) and (Index < Images.Count) then
      DrawMenuImage(Images, Index, DC, R.Left + (MenuGutter - Images.Width) div 2,
        R.Top + (R.Bottom - R.Top - Images.Height) div 2, Disabled)
    else if Checked then
      DrawMenuCheck(DC, CR, Item.RadioItem, Disabled, Fore);
    { the text, the shortcut at the right, the submenu's arrow }
    TR := Rect(R.Left + MenuTextX, R.Top, R.Right - MenuArrowRoom, R.Bottom);
    T := MenuItemText(Item);
    UITextW(DC, T, TR, Flags or DT_LEFT, Fore);
    S := MenuShortcutText(Item);
    if S <> '' then
    begin
      TR := Rect(R.Left + MenuTextX, R.Top, R.Right - MenuArrowRoom, R.Bottom);
      UIText(DC, S, TR, DT_SINGLELINE or DT_VCENTER or DT_RIGHT or DT_NOPREFIX, Fore);
    end;
    { a submenu's arrow is Windows' own: it draws one after the item in any case }
  finally
    SelectObject(DC, Old);
  end;
end;

{ DrawMenuItem in a bitmap, then copied: the screen never shows the ground without the rest }
procedure DrawMenuItemBuffered(Item: TMenuItem; DC: HDC; const R: TRect; State: UINT);
var
  B: TUIBuffer;
begin
  if not UIBufferBegin(DC, R, B) then Exit;
  try
    DrawMenuItem(Item, B.MemDC, R, State);
    UIBufferCopy(B);
  finally
    UIBufferFree(B);
  end;
end;

{ the menu messages of an owner window: True when an item of Menu (or of the popup menus) was
  measured or drawn. A popup about to open gets the light ground beside its items. }
function HandleMenuMessage(var Message: TMessage; Menu: TMenu; Popups: Boolean): Boolean;
var
  Item: TMenuItem;
  W, H: Integer;
  MI: TMenuInfo;

  function Find(ID: UINT): TMenuItem;
  var
    K: Integer;
  begin
    Result := nil;
    if Menu <> nil then Result := Menu.FindItem(ID, fkCommand);
    if (Result = nil) and Popups then
      for K := 0 to PopupList.Count - 1 do
      begin
        Result := TPopupMenu(PopupList[K]).FindItem(ID, fkCommand);
        if Result <> nil then Exit;
      end;
  end;

begin
  Result := False;
  case Message.Msg of
    WM_INITMENUPOPUP:
      if HiWord(Message.LParam) = 0 then         // not the window menu
      begin
        FillChar(MI, SizeOf(MI), 0);
        MI.cbSize := SizeOf(MI);
        MI.fMask := MIM_BACKGROUND;
        MI.hbrBack := GetSysColorBrush(COLOR_WINDOW);
        SetMenuInfo(HMENU(Message.WParam), MI);
      end;
    WM_MEASUREITEM:
      with PMeasureItemStruct(Message.LParam)^ do
        if CtlType = ODT_MENU then
        begin
          Item := Find(itemID);
          if Item = nil then Exit;
          W := itemWidth;
          H := itemHeight;
          MeasureMenuItem(Item, W, H);
          itemWidth := W;
          itemHeight := H;
          Message.Result := 1;
          Result := True;
        end;
    WM_DRAWITEM:
      with PDrawItemStruct(Message.LParam)^ do
        if CtlType = ODT_MENU then
        begin
          Item := Find(itemID);
          if Item = nil then Exit;
          DrawMenuItemBuffered(Item, hDC, rcItem, itemState);
          Message.Result := 1;
          Result := True;
        end;
  end;
end;

{ the menu bar's ground beside its items (UIBarColor), drawn again when it changes. Windows' own
  is COLOR_MENUBAR, and a new menu bar has it: the VCL makes the bar's menu again when its
  top-level items change (TMenuItem.RebuildHandle destroys the emptied menu, CM_MENUCHANGED sets
  the new one) - an expert's menu does that }
procedure SetMenuBarGround(Form: TCustomForm);
var
  MI: TMenuInfo;
  Bar: HMENU;
  Brush: HBRUSH;
begin
  if (TForm(Form).Menu = nil) or (csDestroying in Form.ComponentState) or
    (csDestroying in TForm(Form).Menu.ComponentState) then Exit;
  Bar := TForm(Form).Menu.Handle;
  Brush := GetSysColorBrush(UIBarColor and $FF);   // a system colour: its index is the low byte
  FillChar(MI, SizeOf(MI), 0);
  MI.cbSize := SizeOf(MI);
  MI.fMask := MIM_BACKGROUND;
  if GetMenuInfo(Bar, MI) and (MI.hbrBack = Brush) then Exit;
  MI.fMask := MIM_BACKGROUND;
  MI.hbrBack := Brush;
  SetMenuInfo(Bar, MI);
  if Form.HandleAllocated then DrawMenuBar(Form.Handle);
end;

type
  { the menu bar's items, at the form that has it; the line Windows draws under the bar is left
    as it is: it separates the bar from the client area (the tool row). A change of Windows'
    colours that the main window hears makes UITitleColors read the title bars' colours again,
    a change of the visual style UIDrawTreeGlyph open the style's tree view part again. }
  TMenuLook = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TMenuLook.Hook(var Message: TMessage);
var
  Bar: HMENU;
  Index: Integer;

  { M is a menu of the menu bar (not a submenu, not the window menu): True, the bar and its
    item's index and place on the screen }
  function OfBar(M: HMENU; var R: TRect): Boolean;
  var
    I: Integer;
  begin
    Result := False;
    Bar := GetMenu(FControl.Handle);
    if Bar = 0 then Exit;
    for I := 0 to GetMenuItemCount(Bar) - 1 do
      if GetSubMenu(Bar, I) = M then
      begin
        Index := I;
        Result := GetMenuItemRect(FControl.Handle, Bar, I, R);
        Exit;
      end;
  end;

  { the bar's item of the menu M drawn again in its present state, at R (screen coordinates) -
    only that item: DrawMenuBar would paint the whole bar, its ground first and then each item,
    twice for every item the pointer slides over while a menu is open (flicker) }
  procedure RepaintBarItem(M: HMENU; R: TRect);
  var
    Item: TMenuItem;
    W: TRect;
    MS, State: UINT;
    DC: HDC;
  begin
    if TForm(FControl).Menu = nil then Exit;
    Item := TForm(FControl).Menu.FindItem(Integer(M), fkHandle);
    if Item = nil then Exit;
    MS := GetMenuState(Bar, Index, MF_BYPOSITION);
    if MS = $FFFFFFFF then Exit;
    State := 0;
    if MS and MF_HILITE <> 0 then State := State or ODS_SELECTED;
    if MS and MF_GRAYED <> 0 then State := State or ODS_GRAYED;
    if MS and MF_DISABLED <> 0 then State := State or ODS_DISABLED;
    if SendMessage(FControl.Handle, WM_QUERYUISTATE, 0, 0) and UISF_HIDEACCEL <> 0 then
      State := State or ODS_NOACCEL;
    if GetActiveWindow <> FControl.Handle then State := State or ODS_INACTIVE;
    { the bar lies in the window's non-client area: window coordinates }
    GetWindowRect(FControl.Handle, W);
    OffsetRect(R, -W.Left, -W.Top);
    DC := GetWindowDC(FControl.Handle);
    if DC = 0 then Exit;
    try
      DrawMenuItemBuffered(Item, DC, R, State);
    finally
      ReleaseDC(FControl.Handle, DC);
    end;
  end;

var
  R: TRect;
begin
  case Message.Msg of
    WM_SETTINGCHANGE, WM_SYSCOLORCHANGE, WM_THEMECHANGED, WM_DWMCOLORIZATIONCOLORCHANGED:
      TitleRead := False;
  end;
  if Message.Msg = WM_THEMECHANGED then UICloseTreeTheme;
  if ((Message.Msg = WM_INITMENUPOPUP) and (HiWord(Message.LParam) = 0)) or (Message.Msg = WM_UNINITMENUPOPUP) then
    if OfBar(HMENU(Message.WParam), R) then
    begin
      MenuBarOpen := Message.Msg = WM_INITMENUPOPUP;
      OpenBarItem := R;
      RepaintBarItem(HMENU(Message.WParam), R);
    end;
  if not HandleMenuMessage(Message, TForm(FControl).Menu, False) then FOldProc(Message);
  { the form has set its menu again, perhaps a new one }
  if Message.Msg = CM_MENUCHANGED then SetMenuBarGround(TCustomForm(FControl));
end;

var
  PopupProc: Pointer;      // the window procedure of the VCL's PopupList.Window

{ every popup menu's items: at the hidden window of the VCL's PopupList, which owns them all }
function PopupLookProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
var
  M: TMessage;
begin
  M.Msg := Msg;
  M.WParam := WParam;
  M.LParam := LParam;
  M.Result := 0;
  if HandleMenuMessage(M, nil, True) then Result := M.Result
  else Result := CallWindowProc(PopupProc, Wnd, Msg, WParam, LParam);
end;

{ The menus' own windows (class #32768, made by Windows while a menu opens): the menu of the
  open menu bar item is joined to it - no top edge under the item, as in Visual Studio. Windows
  11's rounded corners and border of its own stay (no DWM call). }
const
  MenuProcProp = 'D6SMenuProc';

var
  MenuCBT: HHOOK;
  MenuWindows: Integer;            // the menu windows of the thread that exist now
  OffDesktopDC: HDC;               // the packages' drawing on the desktop while a menu is open

{ the top edge of a menu's frame under the open menu bar item, in the menu's background (DC: a
  WM_PRINT's, else the window's) }
procedure OpenMenuGap(Wnd: HWND; PrintDC: HDC);
var
  W: TRect;
  L, R: Integer;
  DC: HDC;
begin
  if not MenuBarOpen then Exit;
  GetWindowRect(Wnd, W);
  if Abs(W.Top - OpenBarItem.Bottom) > 1 then Exit;   // a submenu, or a menu elsewhere
  L := OpenBarItem.Left + 1;
  if L < W.Left + 1 then L := W.Left + 1;
  R := OpenBarItem.Right - 1;
  if R > W.Right - 1 then R := W.Right - 1;
  if R <= L then Exit;
  if PrintDC <> 0 then DC := PrintDC else DC := GetWindowDC(Wnd);
  try
    UIFill(DC, Rect(L - W.Left, 0, R - W.Left, 1), clWindow);
  finally
    if PrintDC = 0 then ReleaseDC(Wnd, DC);
  end;
end;

function MenuWndProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
var
  Old: Pointer;
begin
  Old := Pointer(GetProp(Wnd, MenuProcProp));
  Result := CallWindowProc(Old, Wnd, Msg, WParam, LParam);
  case Msg of
    WM_NCPAINT:
      OpenMenuGap(Wnd, 0);
    WM_PRINT:
      if LParam and PRF_NONCLIENT <> 0 then OpenMenuGap(Wnd, HDC(WParam));
    WM_NCDESTROY:
      begin
        SetWindowLong(Wnd, GWL_WNDPROC, Integer(Old));
        RemoveProp(Wnd, MenuProcProp);
        Dec(MenuWindows);
      end;
  end;
end;

function MenuCBTProc(Code: Integer; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
var
  Wnd: HWND;
  Cls: array[0..7] of Char;
begin
  if Code = HCBT_CREATEWND then
  begin
    Wnd := HWND(WParam);
    if (GetClassName(Wnd, Cls, SizeOf(Cls)) = 6) and (StrComp(Cls, '#32768') = 0) and
      (GetProp(Wnd, MenuProcProp) = 0) then
    begin
      SetProp(Wnd, MenuProcProp, THandle(SetWindowLong(Wnd, GWL_WNDPROC, Integer(@MenuWndProc))));
      Inc(MenuWindows);
    end;
  end;
  Result := CallNextHookEx(MenuCBT, Code, WParam, LParam);
end;

{ the desktop window, while a menu window of the program is open }
function MenuOverDesktop(Wnd: HWND): Boolean;
begin
  Result := (MenuWindows > 0) and (Wnd <> 0) and (Wnd = GetDesktopWindow);
end;

{ OffDesktopDC, made once: a memory DC with a 1 x 1 32-bit DIB, so that a bitmap made compatible with it has colours }
function OffDesktop: HDC;
var
  Bits: PCardinal;
  Bmp: HBITMAP;
begin
  if OffDesktopDC = 0 then
  begin
    OffDesktopDC := CreateCompatibleDC(0);
    Bmp := UICreateDib32(1, 1, Bits);
    if Bmp <> 0 then SelectObject(OffDesktopDC, Bmp);
  end;
  Result := OffDesktopDC;
end;

{ the packages' GetWindowDC, GetDCEx and ReleaseDC (UIMenusOffDesktop) }
function MenuGetWindowDC(Wnd: HWND): HDC; stdcall;
begin
  if MenuOverDesktop(Wnd) then Result := OffDesktop
  else Result := GetWindowDC(Wnd);
end;

function MenuGetDCEx(Wnd: HWND; Rgn: HRGN; Flags: DWORD): HDC; stdcall;
begin
  if MenuOverDesktop(Wnd) then
  begin
    { with these flags the region is the system's to delete }
    if (Rgn <> 0) and (Flags and (DCX_INTERSECTRGN or DCX_EXCLUDERGN) <> 0) then DeleteObject(Rgn);
    Result := OffDesktop;
  end
  else Result := GetDCEx(Wnd, Rgn, Flags);
end;

function MenuReleaseDC(Wnd: HWND; DC: HDC): Integer; stdcall;
begin
  if (DC <> 0) and (DC = OffDesktopDC) then Result := 1
  else Result := ReleaseDC(Wnd, DC);
end;

procedure UIMenusOffDesktop;
var
  User: HMODULE;
  M: PLibModule;
begin
  User := GetModuleHandle(user32);
  { a module loaded is put first in the list: the ones before the first done are new }
  M := LibModuleList;
  while (M <> nil) and (M <> OffDesktopDoneTo) do
  begin
    if M.Instance <> HInstance then
    begin
      RedirectImport(M.Instance, GetProcAddress(User, 'GetWindowDC'), @MenuGetWindowDC);
      RedirectImport(M.Instance, GetProcAddress(User, 'GetDCEx'), @MenuGetDCEx);
      RedirectImport(M.Instance, GetProcAddress(User, 'ReleaseDC'), @MenuReleaseDC);
    end;
    M := M.Next;
  end;
  OffDesktopDoneTo := LibModuleList;
end;

type
  TMenuItemAccess = class(TMenuItem);

procedure UIOwnerDrawMenus(Owner: TComponent);
var
  I: Integer;
  M: TMenu;
begin
  for I := 0 to Owner.ComponentCount - 1 do
    if (Owner.Components[I] is TMenu) and not TMenu(Owner.Components[I]).OwnerDraw then
    begin
      M := TMenu(Owner.Components[I]);
      M.OwnerDraw := True;
      { OwnerDraw makes the submenus again, not the menu's own items: a menu bar built before
        its Images were known (they are a reference of the .dfm) kept Windows' items. A change
        of the first item makes them again. }
      if M.Items.Count > 0 then TMenuItemAccess(M.Items[0]).MenuChanged(True);
    end;
end;

function UINoAccel(const S: string): string;
begin
  Result := StringReplace(S, '&', '&&', [rfReplaceAll]);
end;

procedure UIMenuLinesBetween(Items: TMenuItem);
var
  I: Integer;
  It, Pending: TMenuItem;
  AfterItem: Boolean;
begin
  AfterItem := False;                // a visible item since the last separator shown
  Pending := nil;                    // the last separator shown, while no visible item follows it
  for I := 0 to Items.Count - 1 do
  begin
    It := Items[I];
    if It.IsLine then
    begin
      It.Visible := AfterItem;
      if AfterItem then Pending := It;
      AfterItem := False;
    end
    else if It.Visible then
    begin
      AfterItem := True;
      Pending := nil;
    end;
  end;
  if Pending <> nil then Pending.Visible := False;
end;

procedure UIModernMenus(Form: TCustomForm);
begin
  if (PopupProc = nil) and (PopupList <> nil) and (PopupList.Window <> 0) then
    PopupProc := Pointer(SetWindowLong(PopupList.Window, GWL_WNDPROC, Integer(@PopupLookProc)));
  if MenuCBT = 0 then MenuCBT := SetWindowsHookEx(WH_CBT, @MenuCBTProc, 0, GetCurrentThreadId);
  { the hook first: making the menus owner-drawn measures the menu bar's items again }
  if UIFindHook(Form, TMenuLook) = nil then TMenuLook.Create(Form, True);
  UIOwnerDrawMenus(Form);
  SetMenuBarGround(Form);
end;

{ --- tool bars: a rounded accent highlight ---------------------------------------------------- }

const
  TBCDRF_NOBACKGROUND = $00400000;   // comctl32 6: no button background (not in Delphi 6)
  TB_GETITEMDROPDOWNRECT = WM_USER + 103;   // comctl32 6: the drop-down part of a button

type
  TToolBarLook = class(TUIWindowHook)
  private
    FOwnGround: Boolean;            // its ground its own colour (UIViewToolBar), else its parent's
    FViewBar: Boolean;              // a view's bar (UIViewToolBar): in ViewBars, inside the view's frame
    procedure PaintInsideBarFrame;  // ... the frame round it, its non-client area (UIDrawInsideBarFrame)
  protected
    procedure Hook(var Message: TMessage); override;
  public
    destructor Destroy; override;
  end;
  TPixelRow = array[0..MaxInt div 8] of Cardinal;    // a row of a 32-bit DIB: $AARRGGBB
  PPixelRow = ^TPixelRow;

var
  { the greyed arrow of DrawDisabledDropArrow, made for one size, theme DPI (Themes.GetThemePaintDpi)
    and theme handle - made again for others, and after a change of Windows' theme or colours
    (TToolBarLook clears GreyArrowW) }
  GreyArrowW, GreyArrowH, GreyArrowDpi: Integer;
  GreyArrowTheme: HTHEME;
  GreyArrowPix: array of Cardinal;     // each pixel greyed (UIGreyPixel): $AARRGGBB
  GreyArrowOn: array of Boolean;       // ... the arrow covers the pixel: its opacity is above 0

{ the theme's normal drop-down arrow of W x H greyed: its colour and opacity read off two
  renderings, on black and on white, then through UIGreyPixel }
procedure MakeGreyArrow(W, H: Integer);
var
  X, Y, A: Integer;
  OnWhite: Boolean;
  Bmp: array[Boolean] of TBitmap;
  RowB, RowW: PPixelRow;
  D: TThemedElementDetails;

  { a channel of Pix (drawn on black: colour x opacity) as it is, opacity A }
  function Channel(Pix: Cardinal; Shift, A: Integer): Cardinal;
  begin
    Result := ((Pix shr Shift) and $FF) * 255 div Cardinal(A);
    if Result > 255 then Result := 255;
  end;

begin
  GreyArrowW := 0;
  SetLength(GreyArrowPix, W * H);
  SetLength(GreyArrowOn, W * H);
  D := ThemeServices.GetElementDetails(ttbSplitButtonDropDownNormal);
  Bmp[False] := nil;
  Bmp[True] := nil;
  try
    for OnWhite := False to True do
    begin
      Bmp[OnWhite] := TBitmap.Create;
      Bmp[OnWhite].PixelFormat := pf32bit;
      Bmp[OnWhite].Width := W;
      Bmp[OnWhite].Height := H;
      if OnWhite then UIFill(Bmp[OnWhite].Canvas.Handle, Rect(0, 0, W, H), clWhite)
      else UIFill(Bmp[OnWhite].Canvas.Handle, Rect(0, 0, W, H), clBlack);
      ThemeServices.DrawElement(Bmp[OnWhite].Canvas.Handle, D, Rect(0, 0, W, H));
    end;
    for Y := 0 to H - 1 do
    begin
      RowB := Bmp[False].ScanLine[Y];
      RowW := Bmp[True].ScanLine[Y];
      for X := 0 to W - 1 do
      begin
        { drawn on white it is what it is on black plus the white it lets through }
        A := 255 - (Integer((RowW^[X] shr 8) and $FF) - Integer((RowB^[X] shr 8) and $FF));
        GreyArrowOn[Y * W + X] := A > 0;
        if A <= 0 then Continue;
        if A > 255 then A := 255;
        GreyArrowPix[Y * W + X] := UIGreyPixel(Cardinal(A) shl 24 or Channel(RowB^[X], 16, A) shl 16 or
          Channel(RowB^[X], 8, A) shl 8 or Channel(RowB^[X], 0, A));
      end;
    end;
  finally
    Bmp[False].Free;
    Bmp[True].Free;
  end;
  GreyArrowW := W;
  GreyArrowH := H;
end;

{ The drop-down arrow of a disabled tool button, greyed as the disabled images are. Windows draws
  the theme's
  disabled arrow (TP_SPLITBUTTONDROPDOWN: #707276, the enabled one #282828), which looked enabled
  beside images at a quarter of their opacity. Over it the bar's ground again, then the theme's
  normal arrow greyed (MakeGreyArrow, made once for the size and the theme), blended over the
  ground pixel by pixel. }
procedure DrawDisabledDropArrow(Bar: TToolBar; DC: HDC; Command: Integer);
var
  I, X, Y, W, H, K, Dpi: Integer;
  R: TRect;
  Btn: TTBButton;
  Q, QA: Cardinal;
  G: COLORREF;
  Theme: HTHEME;

  function Mix(QC, GC, QA: Cardinal): Cardinal;
  begin
    Result := (QC * QA + GC * (255 - QA)) div 255;
  end;

begin
  I := SendMessage(Bar.Handle, TB_COMMANDTOINDEX, Command, 0);
  if (I < 0) or (SendMessage(Bar.Handle, TB_GETBUTTON, I, Integer(@Btn)) = 0) or
    (Btn.fsStyle and TBSTYLE_DROPDOWN = 0) or
    (SendMessage(Bar.Handle, TB_GETITEMDROPDOWNRECT, I, Integer(@R)) = 0) then Exit;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  if (W <= 0) or (H <= 0) then Exit;
  ThemeServices.DrawParentBackground(Bar.Handle, DC, nil, False, @R);
  Dpi := Themes.GetThemePaintDpi;
  Theme := ThemeServices.Theme[teToolBar];
  if (W <> GreyArrowW) or (H <> GreyArrowH) or (Dpi <> GreyArrowDpi) or (Theme <> GreyArrowTheme) then
  begin
    MakeGreyArrow(W, H);
    GreyArrowDpi := Dpi;
    GreyArrowTheme := Theme;
  end;
  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      K := Y * W + X;
      if not GreyArrowOn[K] then Continue;
      Q := GreyArrowPix[K];
      QA := Q shr 24;
      G := GetPixel(DC, R.Left + X, R.Top + Y);
      if G = CLR_INVALID then G := ColorToRGB(Bar.Color);
      SetPixel(DC, R.Left + X, R.Top + Y, RGB(Mix((Q shr 16) and $FF, GetRValue(G), QA),
        Mix((Q shr 8) and $FF, GetGValue(G), QA), Mix(Q and $FF, GetBValue(G), QA)));
    end;
end;

{ the bar's separators in D6 Studio's grey (UIDrawToolSeparator) over the theme's: each one's place
  on the bar's ground, its line again. Custom draw sends no item notice for a separator, so this
  comes after the bar has painted (in its buffer: nothing of the theme's line reaches the screen) }
procedure DrawSeparators(Bar: TToolBar; DC: HDC);
var
  I, N: Integer;
  B: TTBButton;
  R: TRect;
begin
  N := SendMessage(Bar.Handle, TB_BUTTONCOUNT, 0, 0);
  for I := 0 to N - 1 do
    if (SendMessage(Bar.Handle, TB_GETBUTTON, I, LPARAM(@B)) <> 0) and
      (B.fsStyle and TBSTYLE_SEP <> 0) and (B.fsState and TBSTATE_HIDDEN = 0) and
      (SendMessage(Bar.Handle, TB_GETITEMRECT, I, LPARAM(@R)) <> 0) then
    begin
      UIFill(DC, R, Bar.Color);
      UIDrawToolSeparator(DC, R, Bar.Color);
    end;
end;

{ the bar's disabled image list as UIDisabledImages says, before it paints (the VCL sets none
  while the bar has no DisabledImages of its own, so the bar keeps it) }
procedure SyncDisabledImages(Bar: TToolBar);
var
  L: HIMAGELIST;
begin
  if not Bar.HandleAllocated or (Bar.DisabledImages <> nil) or (Bar.Images = nil) then Exit;
  if Bar.Images = DisabledFor then L := DisabledList else L := 0;
  if HIMAGELIST(SendMessage(Bar.Handle, TB_GETDISABLEDIMAGELIST, 0, 0)) <> L then
    SendMessage(Bar.Handle, TB_SETDISABLEDIMAGELIST, 0, L);
end;

{ An item of a bar of captions that has no image (an expert's: the AI harness's composer) drawn here, its caption
  centred in the button in the bar's font: the tool bar would put it at the left of a button made wider. False - the
  tool bar's own drawing - for an item with an image or a drop-down arrow }
function DrawCaptionItem(Bar: TToolBar; DC: HDC; const R: TRect; Command: Integer; State: UINT): Boolean;
const
  CDIS_SHOWKEYBOARDCUES = $0200;
var
  Info: TTBButtonInfoW;
  Buf: array[0..255] of WideChar;
  RR: TRect;
  Flags: UINT;
  Old: HGDIOBJ;
  Ink: TColor;
begin
  Result := False;
  if not Bar.ShowCaptions then Exit;
  FillChar(Info, SizeOf(Info), 0);
  FillChar(Buf, SizeOf(Buf), 0);
  Info.cbSize := SizeOf(Info);
  Info.dwMask := TBIF_IMAGE or TBIF_STYLE or TBIF_TEXT;
  Info.pszText := @Buf[0];
  Info.cchText := Length(Buf) - 1;
  if Bar.Perform(TB_GETBUTTONINFOW, Command, LPARAM(@Info)) < 0 then Exit;
  if ((Bar.Images <> nil) and (Info.iImage >= 0)) or (Info.fsStyle and TBSTYLE_DROPDOWN <> 0) or (Buf[0] = #0) then Exit;
  if State and CDIS_DISABLED <> 0 then Ink := clGrayText else Ink := clBtnText;
  Flags := DT_CENTER or DT_VCENTER or DT_SINGLELINE;
  if State and CDIS_SHOWKEYBOARDCUES = 0 then Flags := Flags or DT_HIDEPREFIX;
  RR := R;
  Old := SelectObject(DC, Bar.Font.Handle);
  UITextW(DC, WideString(PWideChar(@Buf[0])), RR, Flags, Ink);
  SelectObject(DC, Old);
  Result := True;
end;

{ The bar paints double-buffered (comctl32 6: TBSTYLE_EX_DOUBLEBUFFER - its ground, the parent's,
  comes into the buffer too) and erases nothing on the screen: the VCL's erase painted the ground
  there first and the buttons came after it - a docked view's bar flickered at every step of a
  resize (Windows repaints the children of a window that moves and changes size at once). The
  style is added to whatever the bar is given (TToolBar.CreateWnd sets its own). }
procedure TToolBarLook.Hook(var Message: TMessage);
var
  CD: PNMTBCustomDraw;
  S: UINT;
begin
  case Message.Msg of
    WM_CREATE:
      begin
        FOldProc(Message);
        SyncDisabledImages(TToolBar(FControl));       // a new window of the bar
        Exit;
      end;
    TB_SETEXTENDEDSTYLE:
      Message.LParam := Message.LParam or TBSTYLE_EX_DOUBLEBUFFER;
    WM_ERASEBKGND:
      begin
        Message.Result := 1;
        Exit;
      end;
    WM_THEMECHANGED, WM_SYSCOLORCHANGE:
      GreyArrowW := 0;                                 // the greyed drop-down arrow is made again
    { a view's bar inside the view's frame: the frame's top and sides and the space above and beside the buttons
      are its non-client area, painted by itself; the bottom is the view's own top border }
    WM_NCCALCSIZE:
      if FViewBar then
      begin
        FOldProc(Message);
        with TWMNCCalcSize(Message).CalcSize_Params^.rgrc[0] do
        begin
          Inc(Left, 1 + UIInsideBarSpace);
          Inc(Top, 1 + UIInsideBarSpace);
          Dec(Right, 1 + UIInsideBarSpace);
        end;
        Exit;
      end;
    WM_NCPAINT:
      if FViewBar then
      begin
        PaintInsideBarFrame;
        Message.Result := 0;
        Exit;
      end;
    CM_COLORCHANGED:
      if FViewBar then
      begin
        FOldProc(Message);
        PaintInsideBarFrame;
        Exit;
      end;
  end;
  if (Message.Msg = CN_NOTIFY) and (TWMNotify(Message).NMHdr^.code = NM_CUSTOMDRAW) then
  begin
    CD := PNMTBCustomDraw(TWMNotify(Message).NMHdr);
    case CD^.nmcd.dwDrawStage of
      CDDS_PREPAINT:
        begin
          { a view's bar on its own ground, over the parent's that a flat bar has drawn first }
          if FOwnGround then UIFill(CD^.nmcd.hdc, CD^.nmcd.rc, TToolBar(FControl).Color);
          Message.Result := CDRF_NOTIFYITEMDRAW or CDRF_NOTIFYPOSTPAINT;
        end;
      CDDS_POSTPAINT:
        begin
          DrawSeparators(TToolBar(FControl), CD^.nmcd.hdc);
          Message.Result := CDRF_DODEFAULT;
        end;
      CDDS_ITEMPREPAINT:
        begin
          S := CD^.nmcd.uItemState;
          { on the bar's own ground (the tool row's is the menu bar's: UIBarColor) }
          if S and CDIS_DISABLED = 0 then
            if S and CDIS_SELECTED <> 0 then UIDrawFlatButton(CD^.nmcd.hdc, CD^.nmcd.rc, bsDown, TToolBar(FControl).Color)
            else if S and CDIS_CHECKED <> 0 then UIDrawFlatButton(CD^.nmcd.hdc, CD^.nmcd.rc, bsChecked, TToolBar(FControl).Color)
            else if S and CDIS_HOT <> 0 then UIDrawFlatButton(CD^.nmcd.hdc, CD^.nmcd.rc, bsHot, TToolBar(FControl).Color);
          { the tool bar draws the image (and a drop-down arrow) only; a disabled button's arrow
            is greyed afterwards as its image is (DrawDisabledDropArrow) }
          Message.Result := CDRF_DODEFAULT or TBCDRF_NOBACKGROUND or TBCDRF_NOEDGES or TBCDRF_NOOFFSET;
          if S and CDIS_DISABLED <> 0 then Message.Result := Message.Result or CDRF_NOTIFYPOSTPAINT;
          if DrawCaptionItem(TToolBar(FControl), CD^.nmcd.hdc, CD^.nmcd.rc, Integer(CD^.nmcd.dwItemSpec), S) then
            Message.Result := CDRF_SKIPDEFAULT;
        end;
      CDDS_ITEMPOSTPAINT:
        begin
          DrawDisabledDropArrow(TToolBar(FControl), CD^.nmcd.hdc, CD^.nmcd.dwItemSpec);
          Message.Result := CDRF_DODEFAULT;
        end;
    else
      Message.Result := CDRF_DODEFAULT;
    end;
    Exit;
  end;
  FOldProc(Message);
end;

procedure TToolBarLook.PaintInsideBarFrame;
var
  DC: HDC;
  R: TRect;
begin
  if not TWinControl(FControl).HandleAllocated then Exit;
  GetWindowRect(TWinControl(FControl).Handle, R);
  OffsetRect(R, -R.Left, -R.Top);
  DC := GetWindowDC(TWinControl(FControl).Handle);
  try
    ExcludeClipRect(DC, R.Left + 1 + UIInsideBarSpace, R.Top + 1 + UIInsideBarSpace, R.Right - 1 - UIInsideBarSpace,
      R.Bottom);
    UIDrawInsideBarFrame(DC, R, TToolBar(FControl).Color);
  finally
    ReleaseDC(TWinControl(FControl).Handle, DC);
  end;
end;

procedure UIEvenToolButtons(Bar: TToolBar);
begin
  if (Bar.Images = nil) or Bar.ShowCaptions then Exit;
  if Odd(Bar.ButtonWidth - Bar.Images.Width) then Bar.ButtonWidth := Bar.ButtonWidth + 1;
  if Odd(Bar.ButtonHeight - Bar.Images.Height) then Bar.ButtonHeight := Bar.ButtonHeight + 1;
end;

procedure UIModernToolBar(Bar: TToolBar);
begin
  if UIFindHook(Bar, TToolBarLook) = nil then TToolBarLook.Create(Bar, True);
  UIEvenToolButtons(Bar);
  SyncDisabledImages(Bar);
  if Bar.HandleAllocated then
  begin
    { through the hook: double-buffered from now on }
    Bar.Perform(TB_SETEXTENDEDSTYLE, 0, Bar.Perform(TB_GETEXTENDEDSTYLE, 0, 0));
    Bar.Invalidate;
  end;
end;

var
  ViewBars: TList;                  // the TToolBarLook of every view bar (UIViewToolBar) while it exists

destructor TToolBarLook.Destroy;
begin
  if ViewBars <> nil then ViewBars.Remove(Self);
  inherited;
end;

function UIToolButtonHeight(Bar: TToolBar): Integer;
begin
  Bar.HandleNeeded;
  Result := HiWord(Bar.Perform(TB_GETBUTTONSIZE, 0, 0));
end;

{ Bar with each caption to the right of its icon - list style, each button as wide as its caption,
  the bar as high as comctl32 makes them (UIToolButtonHeight: a drop-down arrow beside captions makes
  them 30 px) -, or with its icons alone, a button's command named by its hint, the buttons an icon's
  size (its image and comctl32's padding: 23 x 22 for 16 px; the VCL keeps the captioned size it read
  back otherwise) - neither in list style nor sized each by itself: a list bar draws its icons at the
  buttons' left, and a button sized to its caption keeps that width -; 2 px more than the buttons
  either way, and the frame's top round it (UIViewToolBar) }
procedure SetBarCaptions(Bar: TToolBar; Show: Boolean);
const
  Frame = 1 + UIInsideBarSpace;
var
  I: Integer;
  Pad: Cardinal;
  Had: Boolean;
begin
  Had := Bar.ShowCaptions;
  Bar.List := Show;
  for I := 0 to Bar.ButtonCount - 1 do
    if not (Bar.Buttons[I].Style in [tbsSeparator, tbsDivider]) then Bar.Buttons[I].AutoSize := Show;
  Bar.ShowCaptions := Show;
  if Show then
    Bar.Height := UIToolButtonHeight(Bar) + 2 + Frame
  else
  begin
    { a bar that had its captions: back to an icon's buttons (comctl32's padding read from its window) }
    if (Bar.Images <> nil) and (Had or Bar.HandleAllocated) then
    begin
      Bar.HandleNeeded;
      Pad := Bar.Perform(TB_GETPADDING, 0, 0);
      Bar.ButtonWidth := Bar.Images.Width + LoWord(Pad);
      Bar.ButtonHeight := Bar.Images.Height + HiWord(Pad);
    end;
    UIEvenToolButtons(Bar);
    Bar.Height := Bar.ButtonHeight + 2 + Frame;
  end;
end;

procedure UIViewToolBar(Bar: TToolBar);
var
  L: TToolBarLook;
  Show: Boolean;
begin
  Bar.Align := alNone;
  Bar.AutoSize := False;
  Bar.EdgeBorders := [];
  Bar.Flat := True;
  Bar.Wrapable := False;
  Bar.Transparent := False;
  Bar.ParentShowHint := False;
  Bar.ShowHint := True;
  UIToolBarOwnGround(Bar);
  L := TToolBarLook(UIFindHook(Bar, TToolBarLook));
  if not L.FViewBar then
  begin
    L.FViewBar := True;
    if ViewBars = nil then ViewBars := TList.Create;
    ViewBars.Add(L);
    { the frame round it: its non-client area from now on }
    UIFrameChanged(Bar);
  end;
  Show := Bar.List;
  if Assigned(UIViewBarCaptionsWanted) then Show := UIViewBarCaptionsWanted(Bar, Show);
  SetBarCaptions(Bar, Show);
end;

function UIViewBarKey(Bar: TToolBar): string;
begin
  if Bar.Owner <> nil then
  begin
    Result := Bar.Owner.ClassName;
    if (Result <> '') and (Result[1] = 'T') then Delete(Result, 1, 1);
  end
  else
    Result := Bar.Name;
end;

function UIIsViewToolBar(Bar: TToolBar): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (Bar = nil) or (ViewBars = nil) then Exit;
  for I := 0 to ViewBars.Count - 1 do
    if TToolBarLook(ViewBars[I]).FControl = Bar then
    begin
      Result := True;
      Exit;
    end;
end;

procedure UIShowViewBarCaptions(Bar: TToolBar; Show: Boolean);
var
  I: Integer;
  Key: string;
  B: TToolBar;
begin
  if not UIIsViewToolBar(Bar) then Exit;
  Key := UIViewBarKey(Bar);
  for I := 0 to ViewBars.Count - 1 do
  begin
    B := TToolBar(TToolBarLook(ViewBars[I]).FControl);
    if UIViewBarKey(B) = Key then SetBarCaptions(B, Show);
  end;
end;

procedure UIToolBarOwnGround(Bar: TToolBar);
begin
  UIModernToolBar(Bar);
  TToolBarLook(UIFindHook(Bar, TToolBarLook)).FOwnGround := True;
end;

procedure UIDrawInsideBarFrame(DC: HDC; const Frame: TRect; Ground: TColor);
begin
  UIFrame(DC, Frame, clBtnShadow, [tsBottom]);
  UIFill(DC, Rect(Frame.Left + 1, Frame.Top + 1, Frame.Right - 1, Frame.Top + 1 + UIInsideBarSpace), Ground);
  UIFill(DC, Rect(Frame.Left + 1, Frame.Top + 1, Frame.Left + 1 + UIInsideBarSpace, Frame.Bottom), Ground);
  UIFill(DC, Rect(Frame.Right - 1 - UIInsideBarSpace, Frame.Top + 1, Frame.Right - 1, Frame.Bottom), Ground);
end;

type
  TToolBarAccess = class(TToolBar);     // CheckMenuDropdown

procedure UIDropButtonMenu(Button: TToolButton);
begin
  TToolBarAccess(Button.Parent as TToolBar).CheckMenuDropdown(Button);
end;

{ ---------------------------------------------------------------- the actions' states at idle }

type
  { the OnUpdate UIOwnActionStates gives (a class method: no object to own it) }
  TUIActionStates = class
  public
    class procedure ListUpdate(Action: TBasicAction; var Handled: Boolean);
  end;

var
  ActionPass: Cardinal = 1;      // the pass of the updates now - never 0, so a caller's Pass of 0 is due at once

class procedure TUIActionStates.ListUpdate(Action: TBasicAction; var Handled: Boolean);
begin
  if (Action.ClassType <> TAction) or Assigned(Action.OnUpdate) then Exit;
  Handled := True;
  if TAction(Action).DisableIfNoHandler and not Assigned(Action.OnExecute) then TAction(Action).Enabled := False;
end;

procedure UIOwnActionStates(Owner: TComponent);
var
  I: Integer;
begin
  for I := 0 to Owner.ComponentCount - 1 do
    if (Owner.Components[I] is TActionList) and not Assigned(TActionList(Owner.Components[I]).OnUpdate) then
      TActionList(Owner.Components[I]).OnUpdate := TUIActionStates.ListUpdate;
end;

procedure UINextActionPass;
begin
  Inc(ActionPass);
  if ActionPass = 0 then ActionPass := 1;
end;

function UIActionPassDue(var Pass: Cardinal): Boolean;
begin
  Result := Pass <> ActionPass;
  Pass := ActionPass;
end;

procedure SyncBars(C: TWinControl);
var
  I: Integer;
begin
  if C is TToolBar then SyncDisabledImages(TToolBar(C));
  for I := 0 to C.ControlCount - 1 do
    if C.Controls[I] is TWinControl then SyncBars(TWinControl(C.Controls[I]));
end;

procedure UIDisabledImages(Images: TCustomImageList; Disabled: HIMAGELIST);
var
  I: Integer;
begin
  DisabledFor := Images;
  DisabledList := Disabled;
  for I := 0 to Screen.FormCount - 1 do SyncBars(Screen.Forms[I]);
end;

{ Visual Studio's disabled images: its ImageThemingUtilities.GrayscaleDIBits with its
  ImageLibrary.DefaultGrayscaleBiasColor #40FFFFFF:
  the luminance 0.30 R + 0.59 G + 0.11 B in every channel, the alpha a quarter }
function UIGreyPixel(P: Cardinal): Cardinal;
var
  L: Cardinal;
begin
  L := (30 * ((P shr 16) and $FF) + 59 * ((P shr 8) and $FF) + 11 * (P and $FF)) * 255 div 25600;
  Result := ((P shr 24) div 4) shl 24 or L shl 16 or L shl 8 or L;
end;

{ ---------------------------------------------------------------- a tree's place }

{ a node as its captions from the top level down, each ended by a tab ('' for none) }
function TreeNodePath(N: TTreeNode): string;
begin
  Result := '';
  while N <> nil do
  begin
    Result := N.Text + #9 + Result;
    N := N.Parent;
  end;
end;

{ the node of a TreeNodePath, else the deepest of its parents that is still there }
function FindTreeNodePath(Tree: TTreeView; const Path: string): TTreeNode;
var
  Rest, Part: string;
  N: TTreeNode;
  P: Integer;
begin
  Result := nil;
  Rest := Path;
  N := Tree.Items.GetFirstNode;
  while Rest <> '' do
  begin
    P := Pos(#9, Rest);
    Part := Copy(Rest, 1, P - 1);
    Delete(Rest, 1, P);
    while (N <> nil) and (N.Text <> Part) do N := N.getNextSibling;
    if N = nil then Exit;
    Result := N;
    N := N.getFirstChild;
  end;
end;

function UISaveTreePlace(Tree: TTreeView): TUITreePlace;
begin
  Result.TopPath := TreeNodePath(Tree.TopItem);
  Result.SelPath := TreeNodePath(Tree.Selected);
end;

procedure UIListSortArrow(List: TCustomListView; Column: Integer; Ascending: Boolean);
var
  H: HWND;
  HI: THDItem;
  I, F: Integer;
begin
  if not List.HandleAllocated then Exit;
  H := ListView_GetHeader(List.Handle);
  for I := 0 to Header_GetItemCount(H) - 1 do
  begin
    FillChar(HI, SizeOf(HI), 0);
    HI.Mask := HDI_FORMAT;
    Header_GetItem(H, I, HI);
    F := HI.fmt and not (HDF_SORTUP or HDF_SORTDOWN);
    if I = Column then
      if Ascending then F := F or HDF_SORTUP else F := F or HDF_SORTDOWN;
    if F <> HI.fmt then
    begin
      HI.fmt := F;
      Header_SetItem(H, I, HI);
    end;
  end;
end;

var
  UIRefillMessage: UINT;        // posted by UIRefillAfterCreate

function UIRefillAfterCreate(var Message: TMessage; Control: TWinControl; OldProc: TWndMethod;
  Refill: TUIRefillProc): Boolean;
begin
  Result := True;
  if Message.Msg = WM_CREATE then
  begin
    OldProc(Message);
    PostMessage(Control.Handle, UIRefillMessage, 0, 0);
  end
  else if (UIRefillMessage <> 0) and (Message.Msg = UIRefillMessage) then
    Refill
  else
    Result := False;
end;

procedure UIFillVirtualList(List: TListView; Count, Chosen: Integer);
var
  Top, Now: Integer;
  H: HWND;
  R1, R2: TRect;
begin
  Top := -1;
  if List.HandleAllocated then Top := ListView_GetTopIndex(List.Handle);
  List.Items.Count := Count;
  H := List.Handle;
  ListView_SetItemState(H, -1, 0, LVIS_SELECTED or LVIS_FOCUSED);
  if (Chosen >= 0) and (Chosen < Count) then
    ListView_SetItemState(H, Chosen, LVIS_SELECTED or LVIS_FOCUSED, LVIS_SELECTED or LVIS_FOCUSED);
  Now := ListView_GetTopIndex(H);
  if (Top >= 0) and (Top < Count) and (Now <> Top) and ListView_GetItemRect(H, Top, R1, LVIR_BOUNDS) and
    ListView_GetItemRect(H, Now, R2, LVIR_BOUNDS) then
    ListView_Scroll(H, 0, R1.Top - R2.Top);
  List.Invalidate;
end;

procedure UIDispStateImage(var Item: TLVItem; StateIndex: Integer);
begin
  if (Item.mask and LVIF_IMAGE = 0) or (Item.iSubItem <> 0) then Exit;
  Item.mask := Item.mask or LVIF_STATE;
  Item.stateMask := LVIS_STATEIMAGEMASK;
  Item.state := IndexToStateImageMask(StateIndex + 1);
end;

function UIFindListRow(List: TListView; Count: Integer; RowText: TUIListRowText; const Text: string; Start: Integer;
  Wrap: Boolean): Integer;
var
  I, K: Integer;
begin
  Result := -1;
  if (Count = 0) or (Text = '') then Exit;
  if (Start < 0) or (Start >= Count) then Start := 0;
  for K := 0 to Count - 1 do
  begin
    I := Start + K;
    if I >= Count then
      if Wrap then Dec(I, Count) else Exit;
    if AnsiStrLIComp(PChar(RowText(List, I)), PChar(Text), Length(Text)) = 0 then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

procedure UIPassKeyboard(Hidden, Shown: TWinControl);
var
  A: TWinControl;
begin
  A := Screen.ActiveControl;
  if (Hidden = nil) or (Shown = nil) or (Hidden = Shown) or (A = nil) then Exit;
  if ((A = Hidden) or Hidden.ContainsControl(A)) and Shown.CanFocus then Shown.SetFocus;
end;

function UIFirstControl(Parent: TWinControl): TWinControl;
begin
  Result := TWinControlAccess(Parent).FindNextControl(nil, True, True, False);
end;

function UIPathText(const Path, Name: string): string;
begin
  if Path = '' then Result := Name else Result := Path + ' ' + WideToIde(WideChar($203A)) + ' ' + Name;
end;

procedure UIRestoreTreePlace(Tree: TTreeView; const Place: TUITreePlace);
var
  N, P: TTreeNode;
begin
  N := FindTreeNodePath(Tree, Place.SelPath);
  if N <> nil then
  begin
    P := N.Parent;
    while (P <> nil) and P.Expanded do P := P.Parent;
    if P = nil then Tree.Selected := N;
  end;
  N := FindTreeNodePath(Tree, Place.TopPath);
  if N = nil then N := Tree.Items.GetFirstNode;
  if N <> nil then Tree.TopItem := N;
end;

type
  { UITreeNoDblClickToggle's hook: the tree's NM_DBLCLK is answered "handled", which keeps the
    tree from toggling the node hit (its default processing) - what the double click's OnDblClick
    then does (a tree made anew, its nodes opened) is left alone; the point of the double click }
  TDblClickHook = class(TUIWindowHook)
  private
    FPos: TPoint;                   // the double click's point (client)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TDblClickHook.Hook(var Message: TMessage);
begin
  if Message.Msg = WM_LBUTTONDBLCLK then
    FPos := Point(SmallInt(LoWord(Message.LParam)), SmallInt(HiWord(Message.LParam)))
  else if (Message.Msg = CN_NOTIFY) and (TWMNotify(Message).NMHdr^.code = NM_DBLCLK) then
  begin
    Message.Result := 1;
    Exit;
  end;
  FOldProc(Message);
end;

type
  { UITreeOwnDrag's hook: TVS_DISABLEDRAGDROP off as the window is made (CreateParams gives it every time) }
  TTreeDragHook = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TreeDragOn(Tree: TWinControl);
var
  S: Longint;
begin
  if not Tree.HandleAllocated then Exit;
  S := GetWindowLong(Tree.Handle, GWL_STYLE);
  if S and TVS_DISABLEDRAGDROP <> 0 then SetWindowLong(Tree.Handle, GWL_STYLE, S and not TVS_DISABLEDRAGDROP);
end;

procedure TTreeDragHook.Hook(var Message: TMessage);
begin
  FOldProc(Message);
  if Message.Msg = WM_CREATE then TreeDragOn(FControl);
end;

procedure UITreeOwnDrag(Tree: TCustomTreeView);
begin
  if UIFindHook(Tree, TTreeDragHook) = nil then TTreeDragHook.Create(Tree, True);
  TreeDragOn(Tree);
end;

procedure UITreeNoDblClickToggle(Tree: TCustomTreeView);
begin
  if UIFindHook(Tree, TDblClickHook) = nil then TDblClickHook.Create(Tree, True);
end;

procedure UITreeSetBold(Node: TTreeNode; Bold: Boolean);
var
  Item: TTVItem;
begin
  if Node = nil then Exit;
  FillChar(Item, SizeOf(Item), 0);
  Item.mask := TVIF_STATE or TVIF_HANDLE;
  Item.hItem := Node.ItemId;
  Item.stateMask := TVIS_BOLD;
  if Bold then Item.state := TVIS_BOLD;
  TreeView_SetItem(Node.TreeView.Handle, Item);
end;

function UITreeDblClickNode(Tree: TCustomTreeView): TTreeNode;
var
  H: TDblClickHook;
begin
  Result := nil;
  H := TDblClickHook(UIFindHook(Tree, TDblClickHook));
  if (H <> nil) and not (htOnButton in Tree.GetHitTestInfoAt(H.FPos.X, H.FPos.Y)) then
    Result := Tree.GetNodeAt(H.FPos.X, H.FPos.Y);
end;

{ ---------------------------------------------------------------- web pages }

function UIIsUrl(const S: string): Boolean;
begin
  Result := SameText(Copy(S, 1, 7), 'http://') or SameText(Copy(S, 1, 8), 'https://');
end;

function UIOpenUrl(const Url: string): Boolean;
begin
  Result := UIIsUrl(Url) and (ShellExecute(0, 'open', PChar(Url), nil, nil, SW_SHOWNORMAL) > 32);
end;

{ ---------------------------------------------------------------- the clipboard }

function UIOpenClipboard(Wnd: HWND): Boolean;
var
  I: Integer;
begin
  { another program may hold the clipboard a moment }
  Result := OpenClipboard(Wnd);
  I := 0;
  while not Result and (I < 10) do
  begin
    Sleep(10);
    Inc(I);
    Result := OpenClipboard(Wnd);
  end;
end;

function UIClipboardSet(Format: UINT; Data: Pointer; Size: Integer): Boolean;
var
  G: HGLOBAL;
  D: Pointer;
begin
  Result := False;
  G := GlobalAlloc(GMEM_MOVEABLE, Size);
  if G = 0 then Exit;
  D := GlobalLock(G);
  if D = nil then
  begin
    GlobalFree(G);
    Exit;
  end;
  Move(Data^, D^, Size);
  GlobalUnlock(G);
  { the clipboard owns the memory once it took it }
  Result := SetClipboardData(Format, G) <> 0;
  if not Result then GlobalFree(G);
end;

function UIClipboardSetText(const W: WideString): Boolean;
begin
  Result := UIClipboardSet(CF_UNICODETEXT, PWideChar(W), (Length(W) + 1) * SizeOf(WideChar));
end;

function UIClipboardGet(Format: UINT; out Data: string): Boolean;
var
  H: THandle;
  P: Pointer;
begin
  Data := '';
  Result := False;
  H := GetClipboardData(Format);
  if H = 0 then Exit;
  P := GlobalLock(H);
  if P = nil then Exit;
  try
    SetString(Data, PChar(P), GlobalSize(H));
  finally
    GlobalUnlock(H);
  end;
  Result := True;
end;

initialization
  UIRefillMessage := RegisterWindowMessage('D6Studio.VirtualListRefill');

finalization
  if MenuCBT <> 0 then UnhookWindowsHookEx(MenuCBT);
  if CheckFont <> 0 then DeleteObject(CheckFont);
  FreeTurnCache;
  UICloseTreeTheme;
  FreeAndNil(UIFont);
  FreeAndNil(EraseCounts);
  FreeAndNil(ViewBars);

end.