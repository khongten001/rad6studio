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
  Types, Windows, Classes, Graphics, Controls, Forms, AndroidApi, SysUtils, ActnList, Clipbrd, MaterialRoles;

type
  { the marks: a check box's, a radio button's; Material's triangles - a combo box's drop-down arrow (mkArrow, down),
    an up-down control's -; Material's icons for a bitmap button's kind (a tick, two ticks, a cross, a question mark, a
    circular arrow, a skip arrow); a media player's (play, pause, stop, record, eject, fast forward and rewind); the app
    bar's back arrow; a bitmap of the program's (a glyph) }
  TMarkKind = (mkCheck, mkGrayed, mkRadio, mkArrow, mkArrowUp, mkArrowLeft, mkArrowRight, mkTick, mkTicks, mkCross,
    mkQuestion, mkRetry, mkSkip, mkFirst, mkLast, mkPlus, mkMinus, mkPlay, mkPause, mkStop, mkRecord, mkEject,
    mkForward, mkRewind, mkBack, mkBitmap);
  TCheckBoxState = (cbUnchecked, cbChecked, cbGrayed);
  TScrollStyle = (ssNone, ssHorizontal, ssVertical, ssBoth);
  TTextLayout = (tlTop, tlCenter, tlBottom);
  TStaticBorderStyle = (sbsNone, sbsSingle, sbsSunken);
  TScrollBarKind = (sbHorizontal, sbVertical);
  TScrollCode = (scLineUp, scLineDown, scPageUp, scPageDown, scPosition, scTrack, scTop, scBottom, scEndScroll);
  TScrollEvent = procedure(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer) of object;

  { a mark as Material 3 draws it, in its bounds (a square in their middle; mkBitmap fills them) }
  TMarkDrawable = class(JDrawable)
  public
    Kind: TMarkKind;
    Checked: Boolean;
    Accent: Integer;          // a checked mark's colour, an arrow's, an icon's; mkBitmap: its alpha
    Border: Integer;          // an unchecked mark's frame
    Tick: Integer;            // the check box's tick
    Bitmap: JBitmap;          // mkBitmap's
    Size: Integer;            // its own size in pixels, for a place that asks for it (0: none)
    procedure draw(Canvas: JCanvas); override;
    function getIntrinsicWidth: Integer; override;
    function getIntrinsicHeight: Integer; override;
    procedure setAlpha(Alpha: Integer); override;
    procedure setColorFilter(Filter: JColorFilter); override;
    function getOpacity: Integer; override;
  end;

  { a control that shows text: its caption or text in its font; a caption's & marks its shortcut key and is not shown
    ('&&' shows one), as Windows draws it }
  TTextControl = class(TControl)
  protected
    FGravity: Integer;
    FKeepAmps: Boolean;            // ShowAccelChar off: the caption's & shown
    function TextOf: string; virtual;
    function GetShowAccelChar: Boolean;
    procedure SetShowAccelChar(Value: Boolean);
    procedure UpdateView; override;
  end;

  TLabel = class(TTextControl)
  private
    FAutoSize, FWordWrap, FTransparent: Boolean;
    FAlignment: TAlignment;
    FLayout: TTextLayout;
    FFocusControl: TControl;
    procedure SetAutoSize(Value: Boolean);
    procedure SetWordWrap(Value: Boolean);
    procedure SetAlignment(Value: TAlignment);
    procedure SetLayout(Value: TTextLayout);
  protected
    function CreateView(Ctx: JContext): JView; override;
    function ViewWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    { as the VCL's: AutoSize, a label of one line as wide as its text in the device's font - which the designer's
      font, measured there, is not -; WordWrap, its lines broken at its width }
    property AutoSize: Boolean read FAutoSize write SetAutoSize;
    property WordWrap: Boolean read FWordWrap write SetWordWrap;
    { the caption's & a shortcut's mark (True, as the VCL's), or shown as it is }
    property ShowAccelChar: Boolean read GetShowAccelChar write SetShowAccelChar;
    { the text's place across (Alignment) and down (Layout) the label }
    property Alignment: TAlignment read FAlignment write SetAlignment;
    property Layout: TTextLayout read FLayout write SetLayout;
    property Transparent: Boolean read FTransparent write FTransparent;
    property FocusControl: TControl read FFocusControl write FFocusControl;
  end;

  { as the VCL's: a label in a window of its own - its BorderStyle's frame (Material's outline), the text inside it }
  TStaticText = class(TLabel)
  private
    FBorderStyle: TStaticBorderStyle;
    procedure SetBorderStyle(Value: TStaticBorderStyle);
  protected
    procedure UpdateView; override;
  public
    property BorderStyle: TStaticBorderStyle read FBorderStyle write SetBorderStyle;
  end;

  { as the VCL's: a scroll bar of its own - its arrows a line (SmallChange), the track a page (LargeChange), the thumb
    dragged (scTrack, then scPosition); OnScroll may change the position, OnChange tells it changed. Drawn in
    Material's colours where Windows draws its parts: the arrows' squares at the ends, the thumb as long as PageSize
    makes it }
  TScrollBar = class(TDrawnControl)
  private
    FKind: TScrollBarKind;
    FMin, FMax, FPosition, FPageSize, FSmallChange, FLargeChange: Integer;
    FDragging: Boolean;
    FDragFrom, FDragPos: Integer;
    FOnChange: TNotifyEvent;
    FOnScroll: TScrollEvent;
    procedure SetKind(Value: TScrollBarKind);
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    procedure SetPageSize(Value: Integer);
    { the arrows' size; the track's start and length; the thumb's start and length, in form pixels along the bar }
    function ArrowSize: Integer;
    procedure Track(var Start, Len: Integer);
    procedure Thumb(var Start, Len: Integer);
    function Highest: Integer;
    procedure DoScroll(Code: TScrollCode; Pos: Integer);
  protected
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Change; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetParams(APosition, AMin, AMax: Integer);
    property Kind: TScrollBarKind read FKind write SetKind;
    property Min: Integer read FMin write SetMin;
    property Max: Integer read FMax write SetMax;
    property Position: Integer read FPosition write SetPosition;
    property PageSize: Integer read FPageSize write SetPageSize;
    property SmallChange: Integer read FSmallChange write FSmallChange;
    property LargeChange: Integer read FLargeChange write FLargeChange;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnScroll: TScrollEvent read FOnScroll write FOnScroll;
  end;

  { as the VCL's: a click sets its form's ModalResult to the button's first (a modal form then closes); Enter clicks
    the form's Default button, Esc its Cancel button }
  TButton = class(TTextControl)
  private
    FModalResult: TModalResult;
    FDefault, FCancel: Boolean;
    procedure SetModalResult(Value: TModalResult);
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
    function NeedsClicks: Boolean; override;
    function DialogKey(Key: Word): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    function DeviceHeight: Integer; override;
    procedure Click; override;
    property ModalResult: TModalResult read FModalResult write SetModalResult;
    property Default: Boolean read FDefault write FDefault;
    property Cancel: Boolean read FCancel write FCancel;
  end;

  { an edit or a memo: OnChange when its text changes - typed or set -; its typed characters, from either keyboard, to
    OnKeyPress, which may change them or take them (#0) }
  TCustomEdit = class(TTextControl, JTextWatcher, JInputFilter, JOnFocusChangeListener)
  private
    FText: string;
    FReadOnly, FHideSelection: Boolean;
    FSelMark: JBackgroundColorSpan; // the selection shown while unfocused (HideSelection off)
    FMaxLength: Integer;
    FOnChange: TNotifyEvent;
    FBorderStyle: TBorderStyle;
    FOnEnter, FOnExit: TNotifyEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure SetBorderStyle(Value: TBorderStyle);
  protected
    FQuiet: Boolean;               // the program sets the view's text: no OnKeyPress
    function TextOf: string; override;
    function EditView(Ctx: JContext; SingleLine: Boolean): JView;
    procedure UpdateView; override;
    procedure Change; virtual;
    function TakesText: Boolean; override;
    procedure TextKey(Key: Word; Ch: Char); override;
    function GetSelStart: Integer;
    procedure SetSelStart(Value: Integer);
    function GetSelLength: Integer;
    procedure SetSelLength(Value: Integer);
    function GetSelText: string;
    procedure SetSelText(const Value: string);
    procedure SetHideSelection(Value: Boolean);
  public
    function DeviceHeight: Integer; override;
  protected
    { the selection shown in the colour Android selects in while the edit has no focus, when HideSelection is off
      (Android shows a selection only in the focused edit) }
    procedure MarkSelection;
  public
    constructor Create(AOwner: TComponent); override;
    { as the VCL's: the selection - its start, length and text -, all of it chosen, the clipboard's commands }
    procedure SelectAll;
    procedure ClearSelection;
    procedure Clear;
    procedure CopyToClipboard;
    procedure CutToClipboard;
    procedure PasteFromClipboard;
    property SelStart: Integer read GetSelStart write SetSelStart;
    property SelLength: Integer read GetSelLength write SetSelLength;
    property SelText: string read GetSelText write SetSelText;
    { as the VCL's: the selection hidden while another control has the focus (True), or shown }
    property HideSelection: Boolean read FHideSelection write SetHideSelection;
    procedure onFocusChange(V: JView; HasFocus: Boolean);
    procedure beforeTextChanged(S: JCharSequence; Start, Count, After: Integer);
    procedure onTextChanged(S: JCharSequence; Start, Before, Count: Integer);
    procedure afterTextChanged(S: JEditable);
    function filter(Source: JCharSequence; Start, Stop: Integer; Dest: JSpanned; DStart, DEnd: Integer): JCharSequence;
      virtual;
    property Text: string read GetText write SetText;
    { as the VCL's: what is typed is refused (the program may still set the text); the text typed kept to MaxLength
      characters (0: any) }
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property MaxLength: Integer read FMaxLength write FMaxLength;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    { as the VCL's: bsSingle the field's frame, bsNone none - the text on its parent's ground, its padding taken off }
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle;
    { as the VCL's: the edit took the keyboard's focus, it lost it }
    property OnEnter: TNotifyEvent read FOnEnter write FOnEnter;
    property OnExit: TNotifyEvent read FOnExit write FOnExit;
  end;

  TEdit = class(TCustomEdit)
  protected
    function CreateView(Ctx: JContext): JView; override;
    { Enter stays in the edit, as in Windows' edit of one line: no focus moved, no action of the keyboard }
    function DoKeyEvent(E: JKeyEvent): Boolean; override;
  end;

  TMemo = class(TCustomEdit)
  private
    FLines: TStrings;
    FWantReturns: Boolean;
    procedure LinesChanged(Sender: TObject);
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
    function WantsKey(Key: Word): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    { a memo grows to the widget's minimum only: its lines would make it as tall as its text }
    function DeviceHeight: Integer; override;
    property Lines: TStrings read FLines;
    { Enter a new line (True, as the VCL's), else the form's Default button's }
    property WantReturns: Boolean read FWantReturns write FWantReturns;
  end;

  { a check box or a radio button: Material's mark at the designer's place and size, the text beside it }
  TButtonControl = class(TTextControl, JOnCheckedChangeListener)
  private
    FChecked: Boolean;
    FMark: TMarkDrawable;
    function GetChecked: Boolean;
  protected
    procedure SetChecked(Value: Boolean); virtual;
    { its checked state changed - by a tap, or set -: a data-aware check box's }
    procedure Toggled; virtual;
    function MarkView(B: JCompoundButton; Kind: TMarkKind): JView;
    procedure UpdateView; override;
    { as the VCL's: the action's Checked too }
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    function GetActionLinkClass: TActionLinkClass; override;
  public
    constructor Create(AOwner: TComponent); override;
    function DeviceHeight: Integer; override;
    { a tap changed it: its mark drawn again }
    procedure onCheckedChanged(B: JCompoundButton; Checked: Boolean);
    property Checked: Boolean read GetChecked write SetChecked;
  end;

  { as the VCL's: a check box's or radio button's link to its action - its Checked too }
  TButtonActionLink = class(TControlActionLink)
  protected
    function IsCheckedLinked: Boolean; override;
    procedure SetChecked(Value: Boolean); override;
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

  { a row's tap, to its list, with where it was touched (a check list box's mark or text) }
  TListRow = class(TObject, JOnClickListener, JOnTouchListener)
  public
    List: TListBox;
    Index: Integer;
    DownX: Single;
    procedure onClick(V: JView);
    function onTouch(V: JView; E: JMotionEvent): Boolean;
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
    { item I's row, H screen pixels tall: its text in the font, the chosen one in Material's colours of a selection }
    function MakeRow(I, H: Integer): JTextView; virtual;
    { row I tapped X screen pixels from its left: it is chosen }
    procedure RowTapped(I: Integer; X: Single); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    property ItemHeight: Integer read FItemHeight write SetItemHeight;
  end;

  { an outlined field with a text at its left and Material's drop-down arrow at its right: a combo box's, a date and
    time picker's }
  TArrowField = class
  public
    Shown: JTextView;
    Arrow: JView;
    Mark: TMarkDrawable;
    { the field's views }
    function Make(Ctx: JContext): JView;
    { the frame in Control's state (a ripple when pressed), Text in its font 3 px in, the arrow in the ArrowWidth at its
      right }
    procedure Show(Control: TControl; const Text: string);
  end;

  TComboBox = class(TCustomListControl, JOnMenuItemClickListener)
  private
    FText: string;
    function GetText: string;
    procedure SetText(const Value: string);
  protected
    FField: TArrowField;
    function CreateView(Ctx: JContext): JView; override;
    function NeedsClicks: Boolean; override;
    procedure ShowItems; override;
  public
    constructor Create(AOwner: TComponent); override;
    function DeviceHeight: Integer; override;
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
    { the VCL's: under the caption's line, 2 px inside the frame }
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

const
  { the designer's geometry, in form pixels: a check box's or radio button's mark, the gap to its text; a combo box's
    arrow at its right (the corners of a field: Controls' FieldRadius) }
  MarkSize = 13;
  MarkGap = 2;
  ArrowWidth = 18;

{ Android's minimum size and padding off: the view as large as the form says }
procedure CompactView(V: JTextView);

{ a field's outlined frame in Control's state: Material's outline, 2 px of the primary colour while it has the focus, faded
  while it is disabled; filled with Fill }
function FieldFrame(Control: TControl; Fill: Integer): JDrawable;

implementation

uses
  Menus;

{ ---- TMarkDrawable ---- }

{ a path's line through Points - x, y pairs of a box of 24 at X, Y, S wide -, joined from the first }
procedure Poly(Path: JPath; X, Y, S: Single; const Points: array of Single);
var
  I: Integer;
begin
  Path.moveTo(X + S * Points[0] / 24, Y + S * Points[1] / 24);
  I := 2;
  while I < High(Points) do
  begin
    Path.lineTo(X + S * Points[I] / 24, Y + S * Points[I + 1] / 24);
    Inc(I, 2);
  end;
end;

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
    mkGrayed:
      begin
        { Material's indeterminate check box: the filled box with a dash }
        P.setColor(Accent);
        Canvas.drawRoundRect(X, Y, X + S, Y + S, S * 2 / 18, S * 2 / 18, P);
        P.setColor(Tick);
        P.setStyle(JPaintStyle.valueOf('STROKE'));
        P.setStrokeWidth(S * 2 / 18);
        P.setStrokeCap(JPaintCap.valueOf('ROUND'));
        Canvas.drawLine(X + S * 0.28, Y + S / 2, X + S * 0.72, Y + S / 2, P);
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
    mkArrow, mkArrowUp, mkArrowLeft, mkArrowRight, mkFirst, mkLast:
      begin
        { Material's drop-down arrow: a triangle 10 x 5 of 24, turned for the other directions; the first's and the
          last's (a navigator's) a triangle against a bar }
        P.setColor(Accent);
        Path := JPath.Create;
        case Kind of
          mkArrow: Poly(Path, X, Y, S, [7, 10, 17, 10, 12, 15]);
          mkFirst:
            begin
              Poly(Path, X, Y, S, [17, 7, 17, 17, 10, 12]);
              Poly(Path, X, Y, S, [7, 7, 9, 7, 9, 17, 7, 17]);
            end;
          mkLast:
            begin
              Poly(Path, X, Y, S, [7, 7, 7, 17, 14, 12]);
              Poly(Path, X, Y, S, [15, 7, 17, 7, 17, 17, 15, 17]);
            end;
          mkArrowUp: Poly(Path, X, Y, S, [7, 14, 17, 14, 12, 9]);
          mkArrowLeft: Poly(Path, X, Y, S, [14, 7, 14, 17, 9, 12]);
        else
          Poly(Path, X, Y, S, [10, 7, 10, 17, 15, 12]);
        end;
        Canvas.drawPath(Path, P);
      end;
    mkTick, mkTicks, mkCross, mkRetry, mkSkip, mkPlus, mkMinus:
      begin
        { Material's icons of 24, their strokes 2 wide with round ends }
        P.setColor(Accent);
        P.setStyle(JPaintStyle.valueOf('STROKE'));
        P.setStrokeWidth(S * 2 / 24);
        P.setStrokeCap(JPaintCap.valueOf('ROUND'));
        P.setStrokeJoin(JPaintJoin.valueOf('ROUND'));
        Path := JPath.Create;
        case Kind of
          mkTick: Poly(Path, X, Y, S, [5, 12.5, 9.5, 17, 19, 7.5]);
          mkTicks:
            begin
              Poly(Path, X, Y, S, [1.5, 12.5, 6, 17, 15.5, 7.5]);
              Poly(Path, X, Y, S, [10.5, 16, 11.5, 17, 21, 7.5]);
            end;
          mkCross:
            begin
              Poly(Path, X, Y, S, [6.5, 6.5, 17.5, 17.5]);
              Poly(Path, X, Y, S, [17.5, 6.5, 6.5, 17.5]);
            end;
          mkPlus:
            begin
              Poly(Path, X, Y, S, [12, 5.5, 12, 18.5]);
              Poly(Path, X, Y, S, [5.5, 12, 18.5, 12]);
            end;
          mkMinus: Poly(Path, X, Y, S, [5.5, 12, 18.5, 12]);
          mkRetry:
            begin
              Path.arcTo(X + S * 5 / 24, Y + S * 5 / 24, X + S * 19 / 24, Y + S * 19 / 24, -60, 300, True);
              Poly(Path, X, Y, S, [16, 3.5, 15.5, 6.9, 19, 7.5]);
            end;
        else
          begin
            Poly(Path, X, Y, S, [4, 12, 16, 12]);
            Poly(Path, X, Y, S, [11.5, 7.5, 16, 12, 11.5, 16.5]);
            Poly(Path, X, Y, S, [19.5, 6.5, 19.5, 17.5]);
          end;
        end;
        Canvas.drawPath(Path, P);
      end;
    mkBack:
      begin
        { Material's arrow_back of 24, filled }
        P.setColor(Accent);
        Path := JPath.Create;
        Poly(Path, X, Y, S, [20, 11, 7.83, 11, 13.42, 5.41, 12, 4, 4, 12, 12, 20, 13.41, 18.59, 7.83, 13, 20, 13]);
        Canvas.drawPath(Path, P);
      end;
    mkPlay, mkPause, mkStop, mkRecord, mkEject, mkForward, mkRewind:
      begin
        { Material's media icons of 24, filled }
        P.setColor(Accent);
        Path := JPath.Create;
        case Kind of
          mkPlay: Poly(Path, X, Y, S, [8, 5, 8, 19, 19, 12]);
          mkPause:
            begin
              Poly(Path, X, Y, S, [6, 5, 10, 5, 10, 19, 6, 19]);
              Poly(Path, X, Y, S, [14, 5, 18, 5, 18, 19, 14, 19]);
            end;
          mkStop: Poly(Path, X, Y, S, [6, 6, 18, 6, 18, 18, 6, 18]);
          mkRecord:
            begin
              Path.arcTo(X + S * 6 / 24, Y + S * 6 / 24, X + S * 18 / 24, Y + S * 18 / 24, 0, 180, True);
              Path.arcTo(X + S * 6 / 24, Y + S * 6 / 24, X + S * 18 / 24, Y + S * 18 / 24, 180, 180, False);
            end;
          mkEject:
            begin
              Poly(Path, X, Y, S, [12, 5, 18.7, 15, 5.3, 15]);
              Poly(Path, X, Y, S, [5, 17, 19, 17, 19, 19, 5, 19]);
            end;
          mkForward:
            begin
              Poly(Path, X, Y, S, [4, 6, 12.5, 12, 4, 18]);
              Poly(Path, X, Y, S, [13, 6, 21.5, 12, 13, 18]);
            end;
        else
          begin
            Poly(Path, X, Y, S, [11, 6, 2.5, 12, 11, 18]);
            Poly(Path, X, Y, S, [20, 6, 11.5, 12, 20, 18]);
          end;
        end;
        Canvas.drawPath(Path, P);
      end;
    mkQuestion:
      begin
        P.setColor(Accent);
        P.setTextSize(S * 20 / 24);
        P.setFakeBoldText(True);
        Canvas.drawText('?', X + (S - P.measureText('?')) / 2, Y + S * 19 / 24, P);
      end;
    mkBitmap:
      if Bitmap <> nil then
      begin
        P.setAlpha((Accent shr 24) and 255);
        P.setFilterBitmap(True);
        Canvas.drawBitmap(Bitmap, nil, R, P);
      end;
  end;
end;

function TMarkDrawable.getIntrinsicWidth: Integer;
begin
  if Size > 0 then Result := Size else Result := -1;
end;

function TMarkDrawable.getIntrinsicHeight: Integer;
begin
  if Size > 0 then Result := Size else Result := -1;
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
  if FKeepAmps then Result := Caption else Result := StripHotkey(Caption);
end;

function TTextControl.GetShowAccelChar: Boolean;
begin
  Result := not FKeepAmps;
end;

procedure TTextControl.SetShowAccelChar(Value: Boolean);
begin
  FKeepAmps := not Value;
  UpdateView;
end;

procedure TTextControl.UpdateView;
var
  TV: JTextView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  TV := JTextView(View);
  { a text set again moves an edit's cursor to its start: set only one that differs (a refresh at a new layout - the
    keyboard shown - left the cursor where a tap had put it otherwise) }
  if (TV.getText = nil) or (TV.getText.toString <> TextOf) then TV.setText(TextOf);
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

const
  AlignGravity: array[TAlignment] of Integer = (3, 5, 1);      // Gravity.LEFT, RIGHT, CENTER_HORIZONTAL
  LayoutGravity: array[TTextLayout] of Integer = (48, 16, 80); // Gravity.TOP, CENTER_VERTICAL, BOTTOM

procedure TLabel.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  FGravity := AlignGravity[FAlignment] or LayoutGravity[FLayout];
  UpdateView;
end;

procedure TLabel.SetLayout(Value: TTextLayout);
begin
  FLayout := Value;
  FGravity := AlignGravity[FAlignment] or LayoutGravity[FLayout];
  UpdateView;
end;

{ ---- TStaticText ---- }

procedure TStaticText.SetBorderStyle(Value: TStaticBorderStyle);
begin
  FBorderStyle := Value;
  UpdateView;
end;

{ the frame Windows draws inside the bounds - single 1 px, sunken 2 px -, the text inside it }
procedure TStaticText.UpdateView;
var
  B: Integer;
begin
  inherited UpdateView;
  if View = nil then Exit;
  case FBorderStyle of
    sbsSingle: B := 1;
    sbsSunken: B := 2;
  else
    B := 0;
  end;
  if B > 0 then
  begin
    View.setBackground(RoundBox(Self, ColorToArgb(Color), ThemeColor(trOutline), 1, 0));
    View.setPadding(Px(B), Px(B), Px(B), Px(B));
  end
  else
    View.setPadding(0, 0, 0, 0);
end;

{ ---- TScrollBar ---- }

constructor TScrollBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 121;
  Height := 17;
  FMax := 100;
  FSmallChange := 1;
  FLargeChange := 1;
end;

procedure TScrollBar.SetKind(Value: TScrollBarKind);
begin
  FKind := Value;
  Changed;
end;

procedure TScrollBar.SetMin(Value: Integer);
begin
  SetParams(FPosition, Value, FMax);
end;

procedure TScrollBar.SetMax(Value: Integer);
begin
  SetParams(FPosition, FMin, Value);
end;

procedure TScrollBar.SetPosition(Value: Integer);
begin
  SetParams(Value, FMin, FMax);
end;

procedure TScrollBar.SetPageSize(Value: Integer);
begin
  FPageSize := Value;
  SetParams(FPosition, FMin, FMax);
end;

{ as the VCL's: the position kept between Min and the highest a page leaves; OnChange when it moves }
procedure TScrollBar.SetParams(APosition, AMin, AMax: Integer);
var
  Old: Integer;
begin
  FMin := AMin;
  FMax := AMax;
  Old := FPosition;
  FPosition := APosition;
  if FPosition > Highest then FPosition := Highest;
  if FPosition < FMin then FPosition := FMin;
  Changed;
  if FPosition <> Old then Change;
end;

function TScrollBar.Highest: Integer;
begin
  if FPageSize > 0 then Result := FMax - FPageSize + 1 else Result := FMax;
  if Result < FMin then Result := FMin;
end;

procedure TScrollBar.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TScrollBar.ArrowSize: Integer;
begin
  if FKind = sbHorizontal then Result := Height else Result := Width;
  if FKind = sbHorizontal then
  begin
    if 2 * Result > Width then Result := Width div 2;
  end
  else if 2 * Result > Height then Result := Height div 2;
end;

procedure TScrollBar.Track(var Start, Len: Integer);
begin
  Start := ArrowSize;
  if FKind = sbHorizontal then Len := Width - 2 * Start else Len := Height - 2 * Start;
  if Len < 0 then Len := 0;
end;

{ Windows' thumb: as long as the page is of the range (as long as an arrow without a page, 8 px at least) }
procedure TScrollBar.Thumb(var Start, Len: Integer);
var
  TS, TL, Range: Integer;
begin
  Track(TS, TL);
  Range := FMax - FMin + 1;
  if FPageSize > 0 then Len := MulDiv(TL, FPageSize, Range) else Len := ArrowSize;
  if Len < 8 then Len := 8;
  if Len > TL then Len := TL;
  if Highest > FMin then Start := TS + MulDiv(TL - Len, FPosition - FMin, Highest - FMin) else Start := TS;
end;

procedure TScrollBar.Paint;
var
  A, TS, TL, S, L, W, H, M: Integer;
  Fore: TColor;
begin
  W := Width;
  H := Height;
  A := ArrowSize;
  Track(TS, TL);
  Thumb(S, L);
  if Enabled then Fore := ArgbToColor(ThemeColor(trOnSurfaceVariant))
  else Fore := ArgbToColor(Faded(ThemeColor(trOnSurface), 38));
  Canvas.Pen.Style := psClear;
  { the track: the secondary container's, round at its ends }
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trSecondaryContainer));
  if FKind = sbHorizontal then Canvas.RoundRect(TS, 0, TS + TL, H, H, H)
  else Canvas.RoundRect(0, TS, W, TS + TL, W, W);
  { the thumb: the primary colour, inset 2 px }
  if Enabled then Canvas.Brush.Color := ArgbToColor(ThemeColor(trPrimary))
  else Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  if FKind = sbHorizontal then Canvas.RoundRect(S + 2, 2, S + L - 2, H - 2, H - 4, H - 4)
  else Canvas.RoundRect(2, S + 2, W - 2, S + L - 2, W - 4, W - 4);
  { the arrows: Material's triangles in the ends' squares }
  Canvas.Brush.Color := Fore;
  M := A div 4;
  if FKind = sbHorizontal then
  begin
    Canvas.Polygon([Point(M + A div 8, H div 2), Point(A - M, H div 2 - M), Point(A - M, H div 2 + M)]);
    Canvas.Polygon([Point(W - M - A div 8, H div 2), Point(W - A + M, H div 2 - M), Point(W - A + M, H div 2 + M)]);
  end
  else
  begin
    Canvas.Polygon([Point(W div 2, M + A div 8), Point(W div 2 - M, A - M), Point(W div 2 + M, A - M)]);
    Canvas.Polygon([Point(W div 2, H - M - A div 8), Point(W div 2 - M, H - A + M), Point(W div 2 + M, H - A + M)]);
  end;
end;

function TScrollBar.WantsTouches: Boolean;
begin
  Result := True;
end;

{ ScrollPos to OnScroll with Code, then the position it leaves }
procedure TScrollBar.DoScroll(Code: TScrollCode; Pos: Integer);
var
  P: Integer;
begin
  P := Pos;
  if P > Highest then P := Highest;
  if P < FMin then P := FMin;
  if Assigned(FOnScroll) then FOnScroll(Self, Code, P);
  SetPosition(P);
end;

procedure TScrollBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  At, Len, A, S, L: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  if FKind = sbHorizontal then
  begin
    At := X;
    Len := Width;
  end
  else
  begin
    At := Y;
    Len := Height;
  end;
  A := ArrowSize;
  Thumb(S, L);
  if At < A then DoScroll(scLineUp, FPosition - FSmallChange)
  else if At >= Len - A then DoScroll(scLineDown, FPosition + FSmallChange)
  else if At < S then DoScroll(scPageUp, FPosition - FLargeChange)
  else if At >= S + L then DoScroll(scPageDown, FPosition + FLargeChange)
  else
  begin
    FDragging := True;
    FDragFrom := At;
    FDragPos := FPosition;
  end;
end;

procedure TScrollBar.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  At, TS, TL, S, L: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not FDragging then Exit;
  if FKind = sbHorizontal then At := X else At := Y;
  Track(TS, TL);
  Thumb(S, L);
  if TL - L > 0 then DoScroll(scTrack, FDragPos + MulDiv(At - FDragFrom, Highest - FMin, TL - L));
end;

procedure TScrollBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FDragging then
  begin
    FDragging := False;
    DoScroll(scPosition, FPosition);
  end;
  if Enabled then DoScroll(scEndScroll, FPosition);
end;
constructor TButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_CENTER;
end;

procedure TButton.SetModalResult(Value: TModalResult);
begin
  FModalResult := Value;
  if NeedsClicks then WatchClicks;
end;

function TButton.NeedsClicks: Boolean;
begin
  Result := inherited NeedsClicks or (FModalResult <> 0);
end;

procedure TButton.Click;
var
  F: TCustomForm;
begin
  F := GetParentForm(Self);
  if F <> nil then F.ModalResult := FModalResult;
  inherited Click;
end;

function TButton.DialogKey(Key: Word): Boolean;
begin
  Result := Enabled and Visible and ((Key = 13) and FDefault or (Key = 27) and FCancel);
  if Result then Click;
end;

function TButton.CreateView(Ctx: JContext): JView;
var
  B: JButton;
begin
  B := JButton.Create(Ctx);
  B.setAllCaps(False);
  if not DeviceLook then CompactView(B);
  Result := B;
end;

function TButton.DeviceHeight: Integer;
begin
  Result := NaturalHeight;
end;

{ Material's filled button: the primary colour, its corners fully round, the text in the colour on it }
procedure TButton.UpdateView;
begin
  inherited UpdateView;
  { the device's look: its own button, as its theme draws it }
  if (View = nil) or DeviceLook then Exit;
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
  FHideSelection := True;
  FBorderStyle := bsSingle;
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

{ as the VCL's: a text set that differs is OnChange's too }
procedure TCustomEdit.SetText(const Value: string);
begin
  if Value = GetText then Exit;
  FText := Value;
  UpdateView;
  Change;
end;

procedure TCustomEdit.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ an EditText, its text as far inside its frame as the designer's: 3 px from the left, a memo's first line 3 px down;
  its changes and typed characters to the control }
function TCustomEdit.EditView(Ctx: JContext; SingleLine: Boolean): JView;
var
  E: JEditText;
  Filters: TInputFilterArray;
begin
  E := JEditText.Create(Ctx);
  E.setSingleLine(SingleLine);
  { the device's look keeps the field's own padding and minimum height }
  if not DeviceLook then
  begin
    CompactView(E);
    if SingleLine then E.setPadding(Px(3), Px(2), Px(3), Px(2)) else E.setPadding(Px(3), Px(3), Px(3), Px(2));
  end;
  SetLength(Filters, 1);
  Filters[0] := Self;
  E.setFilters(Filters);
  E.addTextChangedListener(Self);
  E.setOnFocusChangeListener(Self);
  Result := E;
end;

procedure TCustomEdit.UpdateView;
begin
  FQuiet := True;
  try
    inherited UpdateView;
  finally
    FQuiet := False;
  end;
  if View = nil then Exit;
  if FBorderStyle = bsNone then
  begin
    View.setBackground(nil);
    View.setPadding(0, 0, 0, 0);
  end
  else if not DeviceLook then View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
end;

procedure TCustomEdit.SetBorderStyle(Value: TBorderStyle);
begin
  FBorderStyle := Value;
  UpdateView;
end;

function TCustomEdit.DeviceHeight: Integer;
begin
  Result := NaturalHeight;
end;

function TCustomEdit.TakesText: Boolean;
begin
  Result := True;
end;

procedure TCustomEdit.TextKey(Key: Word; Ch: Char);
var
  TV: JTextView;
  S, E, T: Integer;
  Typed: string;
begin
  if (View = nil) or FReadOnly then Exit;
  TV := JTextView(View);
  S := TV.getSelectionStart;
  E := TV.getSelectionEnd;
  if S > E then
  begin
    T := S;
    S := E;
    E := T;
  end;
  if S < 0 then
  begin
    S := Length(GetText);
    E := S;
  end;
  Typed := '';
  if Ch >= ' ' then Typed := Ch
  else if S = E then
    { nothing selected: the character before the caret (Backspace), after it (Delete) }
    if Ch = #8 then
    begin
      if S = 0 then Exit;
      Dec(S);
    end
    else
    begin
      if E >= Length(GetText) then Exit;
      Inc(E);
    end;
  FQuiet := True;
  try
    JEditable(TV.getText).replace(S, E, Typed);
  finally
    FQuiet := False;
  end;
end;

function TCustomEdit.GetSelStart: Integer;
begin
  if View = nil then Result := 0 else Result := JTextView(View).getSelectionStart;
  if Result < 0 then Result := 0;
end;

procedure TCustomEdit.SetSelStart(Value: Integer);
begin
  if View <> nil then JEditText(View).setSelection(Value);
  MarkSelection;
end;

function TCustomEdit.GetSelLength: Integer;
begin
  if View = nil then Result := 0
  else Result := Abs(JTextView(View).getSelectionEnd - JTextView(View).getSelectionStart);
end;

procedure TCustomEdit.SetSelLength(Value: Integer);
begin
  if View <> nil then JEditText(View).setSelection(GetSelStart, GetSelStart + Value);
  MarkSelection;
end;

function TCustomEdit.GetSelText: string;
begin
  Result := Copy(GetText, GetSelStart + 1, GetSelLength);
end;

{ the selection replaced by Value, as typed text is (OnChange) - not refused by the keys' events }
procedure TCustomEdit.SetSelText(const Value: string);
var
  S: Integer;
begin
  if View = nil then Exit;
  S := GetSelStart;
  FQuiet := True;
  try
    JEditable(JTextView(View).getText).replace(S, S + GetSelLength, Value);
  finally
    FQuiet := False;
  end;
  JEditText(View).setSelection(S + Length(Value));
  MarkSelection;
end;

procedure TCustomEdit.SelectAll;
begin
  if View <> nil then JEditText(View).selectAll;
  MarkSelection;
end;

procedure TCustomEdit.SetHideSelection(Value: Boolean);
begin
  FHideSelection := Value;
  MarkSelection;
end;

procedure TCustomEdit.MarkSelection;
var
  T: JEditable;
begin
  if View = nil then Exit;
  T := JEditable(JTextView(View).getText);
  if FSelMark <> nil then T.removeSpan(FSelMark);
  FSelMark := nil;
  if FHideSelection or View.isFocused or (GetSelLength = 0) then Exit;
  FSelMark := JBackgroundColorSpan.Create(JTextView(View).getHighlightColor);
  { Spanned.SPAN_EXCLUSIVE_EXCLUSIVE }
  T.setSpan(FSelMark, GetSelStart, GetSelStart + GetSelLength, 33);
end;

procedure TCustomEdit.onFocusChange(V: JView; HasFocus: Boolean);
begin
  MarkSelection;
  if HasFocus then
  begin
    if Assigned(FOnEnter) then FOnEnter(Self);
  end
  else if Assigned(FOnExit) then FOnExit(Self);
end;

procedure TCustomEdit.ClearSelection;
begin
  SetSelText('');
end;

procedure TCustomEdit.Clear;
begin
  SetText('');
end;

procedure TCustomEdit.CopyToClipboard;
begin
  Clipboard.AsText := GetSelText;
end;

procedure TCustomEdit.CutToClipboard;
begin
  CopyToClipboard;
  ClearSelection;
end;

procedure TCustomEdit.PasteFromClipboard;
begin
  SetSelText(Clipboard.AsText);
end;

procedure TCustomEdit.beforeTextChanged(S: JCharSequence; Start, Count, After: Integer);
begin
end;

procedure TCustomEdit.onTextChanged(S: JCharSequence; Start, Before, Count: Integer);
begin
end;

procedure TCustomEdit.afterTextChanged(S: JEditable);
var
  T: string;
begin
  T := S.toString;
  if T = FText then Exit;
  FText := T;
  Change;
end;

{ the text Source puts over Dest's DStart .. DEnd: its characters after what it keeps of Dest's (a keyboard's word
  written again with one more letter: that letter) to OnKeyPress - control characters are their keys' -, the text
  changed when OnKeyPress changed or took one (nil: as it is) }
function TCustomEdit.filter(Source: JCharSequence; Start, Stop: Integer; Dest: JSpanned; DStart, DEnd: Integer):
  JCharSequence;
var
  Old, New, Kept: string;
  P, I: Integer;
  Ch: Char;
  Changed: Boolean;
begin
  Result := nil;
  if FQuiet then Exit;
  New := Source.subSequence(Start, Stop).toString;
  Old := Dest.subSequence(DStart, DEnd).toString;
  { a read-only edit keeps what it had }
  if FReadOnly then
  begin
    Result := Old;
    Exit;
  end;
  P := 0;
  while (P < Length(Old)) and (P < Length(New)) and (Old[P + 1] = New[P + 1]) do Inc(P);
  Kept := Copy(New, 1, P);
  Changed := False;
  for I := P + 1 to Length(New) do
  begin
    Ch := New[I];
    if Ch >= ' ' then DoKeyPress(Ch);
    if Ch <> New[I] then Changed := True;
    if Ch <> #0 then Kept := Kept + Ch;
  end;
  { no more than MaxLength characters in all }
  if (FMaxLength > 0) and (Length(Dest.toString) - (DEnd - DStart) + Length(Kept) > FMaxLength) then
  begin
    Kept := Copy(Kept, 1, FMaxLength - (Length(Dest.toString) - (DEnd - DStart)));
    Changed := True;
  end;
  if Changed then Result := Kept;
end;

function TEdit.CreateView(Ctx: JContext): JView;
begin
  Result := EditView(Ctx, True);
end;

function TEdit.DoKeyEvent(E: JKeyEvent): Boolean;
begin
  Result := inherited DoKeyEvent(E);
  if (E.getKeyCode = 66) or (E.getKeyCode = 160) then Result := True;
end;

constructor TMemo.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGravity := GRAVITY_TOP_LEFT;
  FLines := TStringList.Create;
  FLines.OnChange := LinesChanged;
  FWantReturns := True;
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

function TMemo.WantsKey(Key: Word): Boolean;
begin
  Result := (Key = 13) and FWantReturns;
end;

function TMemo.CreateView(Ctx: JContext): JView;
begin
  Result := EditView(Ctx, False);
end;

function TMemo.DeviceHeight: Integer;
begin
  Result := 0;
  if View <> nil then Result := FormPixels(View.getMinimumHeight);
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
  B.setOnCheckedChangeListener(Self);
  Result := B;
  { the device's look: Android's own mark, no FMark }
  if DeviceLook then Exit;
  CompactView(B);
  B.setButtonDrawable(nil);
  B.setBackground(nil);
  FMark := TMarkDrawable.Create;
  FMark.Kind := Kind;
end;

function TButtonControl.DeviceHeight: Integer;
begin
  Result := NaturalHeight;
end;

{ the mark MarkSize square at the left, centred on the height, the text MarkGap after it, in the state's colours. The
  text's capitals are centred on the mark, as the designer draws them: Android would centre its line - the font's
  ascent and descent -, which puts Roboto's letters above the middle. So the text lies at the top of the view, a padding
  above it that brings its baseline to the middle and half the capitals' height below it; the mark, which a padding
  moves too, is moved back by its bounds }
procedure TButtonControl.UpdateView;
var
  TV: JTextView;
  P: JTextPaint;
  Ink: JRect;
  H, M, Pad, Dy: Integer;
begin
  inherited UpdateView;
  if View = nil then Exit;
  TV := JTextView(View);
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
  H := Px(Height);
  M := Px(MarkSize);
  P := TV.getPaint;
  Ink := JRect.Create(0, 0, 0, 0);
  P.getTextBounds('H', 0, 1, Ink);
  Pad := Round(H / 2 - Ink.top / 2 + P.getFontMetricsInt.ascent);
  if Pad < 0 then Pad := 0;
  TV.setGravity(GRAVITY_TOP_LEFT);
  TV.setPadding(0, Pad, 0, 0);
  { the drawable is centred in the height under the padding: back to the middle of the whole }
  Dy := (H - M) div 2 - (Pad + (H - Pad - M) div 2);
  FMark.setBounds(0, Dy, M, M + Dy);
  TV.setCompoundDrawables(FMark, nil, nil, nil);
  TV.setCompoundDrawablePadding(Px(MarkSize + MarkGap) - M);
  FMark.invalidateSelf;
end;

procedure TButtonControl.onCheckedChanged(B: JCompoundButton; Checked: Boolean);
begin
  FChecked := Checked;
  if FMark <> nil then
  begin
    FMark.Checked := Checked;
    FMark.invalidateSelf;
  end;
  Toggled;
end;

procedure TButtonControl.Toggled;
begin
end;

function TButtonControl.GetActionLinkClass: TActionLinkClass;
begin
  Result := TButtonActionLink;
end;

procedure TButtonControl.ActionChange(Sender: TObject; CheckDefaults: Boolean);
begin
  inherited ActionChange(Sender, CheckDefaults);
  if Sender is TCustomAction then
    if not CheckDefaults or not Checked then Checked := TCustomAction(Sender).Checked;
end;

function TButtonActionLink.IsCheckedLinked: Boolean;
begin
  Result := inherited IsCheckedLinked and (TButtonControl(FClient).Checked = (Action as TCustomAction).Checked);
end;

procedure TButtonActionLink.SetChecked(Value: Boolean);
begin
  if IsCheckedLinked then TButtonControl(FClient).Checked := Value;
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
  List.RowTapped(Index, DownX);
end;

function TListRow.onTouch(V: JView; E: JMotionEvent): Boolean;
begin
  if E.getActionMasked = 0 then DownX := E.getX;
  Result := False;
end;

procedure TListBox.RowTapped(I: Integer; X: Single);
begin
  Chosen(I);
end;

function TListBox.MakeRow(I, H: Integer): JTextView;
begin
  Result := JTextView.Create(AndroidActivity);
  Result.setText(Items[I]);
  ApplyFont(Result);
  Result.setIncludeFontPadding(False);
  Result.setSingleLine(True);
  Result.setGravity(GRAVITY_LEFT_CENTER);
  Result.setPadding(Px(1), 0, Px(1), 0);
  if I = ItemIndex then
  begin
    Result.setBackgroundColor(ThemeColor(trSecondaryContainer));
    Result.setTextColor(ThemeColor(trOnSecondaryContainer));
  end;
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
    TV := MakeRow(I, H);
    Row := TListRow.Create;
    Row.List := Self;
    Row.Index := I;
    TV.setOnClickListener(Row);
    TV.setOnTouchListener(Row);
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

function TArrowField.Make(Ctx: JContext): JView;
var
  F: JFrameLayout;
begin
  F := JFrameLayout.Create(Ctx);
  Shown := JTextView.Create(Ctx);
  Shown.setSingleLine(True);
  Shown.setIncludeFontPadding(False);
  Shown.setGravity(GRAVITY_LEFT_CENTER);
  F.addView(Shown);
  Result := F;
  { the device's look: its drop-down field - a spinner's background, its arrow and padding with it -, no Arrow }
  if DeviceLook then
  begin
    F.setBackground(JSpinner.Create(Ctx).getBackground);
    Exit;
  end;
  Arrow := JView.Create(Ctx);
  Mark := TMarkDrawable.Create;
  Mark.Kind := mkArrow;
  Arrow.setBackground(Mark);
  F.addView(Arrow);
end;

procedure TArrowField.Show(Control: TControl; const Text: string);
var
  W, H, A: Integer;
begin
  if Shown = nil then Exit;
  if Arrow = nil then
  begin
    { the device's look: the text inside the background's padding }
    Shown.setText(Text);
    Control.ApplyFont(Shown);
    Shown.setLayoutParams(LayoutAt(0, 0, -1, -1));
    Exit;
  end;
  Control.View.setBackground(Pressable(FieldFrame(Control, ColorToArgb(Control.Color)), Faded(ThemeColor(trOnSurface), 12)));
  W := Round(Control.Width * Control.Scale);
  H := Round(Control.Height * Control.Scale);
  A := Round(ArrowWidth * Control.Scale);
  Shown.setText(Text);
  Control.ApplyFont(Shown);
  Shown.setPadding(Round(3 * Control.Scale), 0, 0, 0);
  Shown.setLayoutParams(LayoutAt(0, 0, W - A, H));
  if Control.Enabled then Mark.Accent := ThemeColor(trOnSurfaceVariant)
  else Mark.Accent := Faded(ThemeColor(trOnSurface), 38);
  Mark.invalidateSelf;
  Arrow.setLayoutParams(LayoutAt(W - A, 0, A, H));
end;

function TComboBox.CreateView(Ctx: JContext): JView;
begin
  FField := TArrowField.Create;
  Result := FField.Make(Ctx);
end;

function TComboBox.DeviceHeight: Integer;
begin
  Result := NaturalHeight;
end;

{ a tap opens the list }
function TComboBox.NeedsClicks: Boolean;
begin
  Result := True;
end;

{ the frame in the state's colours, the text as the font and the size say, the arrow at the right }
procedure TComboBox.ShowItems;
begin
  if (View = nil) or (FField = nil) then Exit;
  FField.Show(Self, Text);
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

procedure TGroupBox.AdjustClientRect(var Rect: TRect);
begin
  Rect := Types.Rect(Rect.Left + 2, Rect.Top + LineHeight + 2, Rect.Right - 2, Rect.Bottom - 2);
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
  FTitle.setText(StripHotkey(Caption));
  ApplyFont(FTitle);
  FTitle.setIncludeFontPadding(False);
  FTitle.setGravity(GRAVITY_LEFT_CENTER);
  FTitle.setPadding(Px(2), 0, Px(2), 0);
  FTitle.setBackgroundColor(ColorToArgb(Color));
  FTitle.setLayoutParams(LayoutAt(Px(6), 0, -2, Px(LineHeight)));
end;

end.
