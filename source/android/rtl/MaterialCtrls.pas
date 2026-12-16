{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit MaterialCtrls;

{ Material 3's controls that Delphi 7 has no counterpart of: a switch, a slider, an outlined text field, a search bar, a
  card, chips, a segmented button, a floating action button, a circular progress indicator, a list, badges, a snackbar,
  a bottom navigation bar, tabs, a navigation drawer, a bottom sheet, the form's top app bar, and date and time pickers.
  One source for both sides: D6 Studio's Android compiler compiles it with the Android
  runtime, Delphi 7 into the MaterialControls package (Material Controls for D6 Studio), whose design package puts the controls on the palette's page
  Material Controls. Each control derives from TMaterialControl and paints itself on its Canvas in Material 3's colour
  roles - the device's palette on Android, the baseline in the Form Designer (MaterialRoles) - or the colours of its own
  (Colors, TMaterialColors), and takes the mouse, on Android the touches, as the VCL's controls do. Sizes are in form
  pixels, Material's dp. A control of one's own derives from TMaterialControl the same way. }

interface

uses
  {$IFDEF ANDROID}
  AndroidApi,
  {$ELSE}
  Windows, Messages, ShellScaling, SdVclTheme,
  {$ENDIF}
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, ExtCtrls, ComCtrls, ImgList, ActnList, Forms, MaterialRoles;

type
  { a symbol of Material's, drawn with the canvas: an item's or a button's picture without an image list }
  TMaterialIcon = (miNone, miAdd, miClose, miCheck, miMenu, miSearch, miHome, miEdit, miDelete, miShare, miSettings,
    miFavorite, miPerson, miBack, miForward, miRefresh);

  { the colours of a Material control or component over Material 3's roles: Accent in place of the primary role (and the
    containers made from it), Surface in place of its own ground - clDefault, the default, keeps the role, the device's
    palette in its theme; a colour of one's own stays in the dark theme. A change calls OnChange }
  TMaterialColors = class(TPersistent)
  private
    FAccent, FSurface: TColor;
    FOnChange: TNotifyEvent;
    procedure SetAccent(Value: TColor);
    procedure SetSurface(Value: TColor);
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
    { Accent, else Role's colour (trPrimary; trInversePrimary on an inverse surface) }
    function AccentOr(Role: TThemeRole): TColor;
    { what is drawn on AccentOr: black or white, whichever stands out from Accent, else Role's (trOnPrimary) }
    function OnAccentOr(Role: TThemeRole): TColor;
    { a container of the accent: Accent faint over Ground, else Role's (trPrimaryContainer, trSecondaryContainer) }
    function Container(Role: TThemeRole; Ground: TColor): TColor;
    { what is drawn on Container: Accent, else Role's (trOnPrimaryContainer, trOnSecondaryContainer) }
    function OnContainer(Role: TThemeRole): TColor;
    { Surface, else Default (a role's colour, or the parent's ground) }
    function SurfaceOr(Default: TColor): TColor;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property Accent: TColor read FAccent write SetAccent default clDefault;
    property Surface: TColor read FSurface write SetSurface default clDefault;
  end;

  { The base of every Material control, and of one of your own: a control that draws itself in its Paint, on Android a
    view that also holds views (a card's controls, a text field's edit). It is drawn again when a property changes
    (Redraw), a tap is its Click (on Android from the touches: its view has no click listener of its own), and its own
    colours lie over Material's roles (Colors). A control of your own derives from it, draws in Paint with the methods
    below - its ground, Material's boxes, shadow, texts and icons, the disabled state's faded colours -, takes its
    colours from Colors, RoleColor and TextColorOf, calls Redraw from its properties' setters, and handles MouseDown /
    MouseMove / MouseUp; its unit, on the project's search path, compiles for Android and in its design package for the
    Form Designer, whose palette offers it to Android forms }
  TMaterialControl = class(TCustomControl)
  private
    FColors: TMaterialColors;
    {$IFNDEF ANDROID}
    FGround: TColor;                 // while PaintWindow runs: what the parent shows under the control
    FGroundKnown: Boolean;
    FPicture: HBITMAP;               // the last picture PaintWindow made, at its pixels; 0: none
    FPictureBits: Pointer;
    FPictureW, FPictureH, FPictureDpi: Integer;
    FPictureGround: TColor;
    FTextLeft, FTextBase: Integer;   // the picture's first text: where it begins and its baseline; NoTextLine: none
    procedure DropPicture;
    function ParentGround: TColor;
    {$ENDIF}
    procedure SetColors(Value: TMaterialColors);
    procedure ColorsChange(Sender: TObject);
  protected
    { drawn again: after a property that changes the picture }
    procedure Redraw;
    { Colors changed: the control drawn again }
    procedure ColorsChanged; virtual;
    { the colour behind the control: its parent's }
    function Ground: TColor;
    { Color at Percent over Ground: Material's disabled state - 38 for texts and marks, 12 for frames and fills }
    function Faded(Color: TColor; Percent: Integer): TColor;
    { Role's colour for a text, or Font.Color when it is not clWindowText (the default) }
    function TextColorOf(Role: TThemeRole): TColor;
    { on Canvas, in the control's pixels: a box with corners of Radius - Fill (clNone: none), a frame of Stroke Width
      wide (clNone: none) -, an elevated box's shadow, S with its left edge or its middle at X and its middle at Y, an
      icon of Size pixels centred on X, Y }
    procedure FillBox(R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
    procedure FillShadow(R: TRect; Radius: Integer);
    procedure WriteText(X, Y: Integer; const S: string; Color: TColor);
    procedure WriteTextCentred(X, Y: Integer; const S: string; Color: TColor);
    procedure DrawIcon(Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
    { the control's size in the units it draws and takes the mouse in - form pixels at 96 DPI, Material's dp -: Width and
      Height, on Windows at another DPI their size at 96 }
    function AreaWidth: Integer;
    function AreaHeight: Integer;
    { Value in those units as the control's pixels - a child control's place -, and the control's pixels in those units }
    function Px(Value: Integer): Integer;
    function FromPx(Value: Integer): Integer;
    { Canvas given Font in those units: on Windows a raster font (MS Sans Serif), or one Windows draws in another face, as
      Roboto, else Segoe UI, which smooth and scale as Android's text }
    procedure UseFont(C: TCanvas);
    { Font's size in those units: in pixels (its height), in points; a size in points given to Canvas }
    function FontPixels: Integer;
    function FontPoints: Integer;
    procedure SetFontPoints(C: TCanvas; Points: Integer);
    { what the control takes of its action besides the caption, enabled state, hint and visibility TControl's link gives:
      a checked state (TSwitch, TChip) and an image (TFloatingActionButton) - a control that has them says so (False:
      none), and gives and takes their values }
    function TakesChecked: Boolean; virtual;
    function GetCheckedState: Boolean; virtual;
    procedure SetCheckedState(Value: Boolean); virtual;
    function TakesImageIndex: Boolean; virtual;
    function GetImageIndexState: Integer; virtual;
    procedure SetImageIndexState(Value: Integer); virtual;
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); override;
    {$IFDEF ANDROID}
    function GetActionLinkClass: TActionLinkClass; override;
    {$ELSE}
    function GetActionLinkClass: TControlActionLinkClass; override;
    {$ENDIF}
    {$IFDEF ANDROID}
    procedure UpdateView; override;
    function WantsTouches: Boolean; override;
    function NeedsClicks: Boolean; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$ELSE}
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    { Paint at Supersample times the control's size in 96-DPI units, averaged down to its pixels (ResampleBGRA): shapes and
      icons smoothed as on Android, at any DPI; then the texts at its pixels, as Windows draws any control's text. The
      picture is kept and drawn again as it is until the control is invalidated or its size, DPI or ground changes: the
      form designer's zoomed view prints the whole form at each step of a drag }
    procedure PaintWindow(DC: HDC); override;
    { the control's line of text in its pixels from its top-left, for the Form Designer's snap lines: the baseline of the
      first text Paint writes and, unless that text is centred, where it begins (else Left is NoTextLine); False: Paint
      writes none. Asked through TextLineMessage unless TextLineControl names a child whose text is the control's line - a
      window of its own (an edit), which the Form Designer reads as it reads any (nil, the default: none) }
    function TextLine(var Left, Base: Integer): Boolean; virtual;
    function TextLineControl: TControl; virtual;
    { the mouse's positions in 96-DPI units, as Paint lays the control out; TextLineMessage answered }
    procedure WndProc(var Message: TMessage); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    {$IFNDEF ANDROID}
    { the kept picture dropped: the next paint draws the control again }
    procedure Invalidate; override;
    {$ENDIF}
  published
    property Colors: TMaterialColors read FColors write SetColors;
    {$IFNDEF ANDROID}
    property Align;
    property Anchors;
    property Enabled;
    property Font;
    property ParentFont;
    property Hint;
    property ShowHint;
    property ParentShowHint;
    property Visible;
    property OnClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    {$ENDIF}
  end;

  { a Material control's link to its action, as Delphi 7's buttons' link: its checked state and its image follow the
    action's too, where the control has them (TMaterialControl.TakesChecked, TakesImageIndex) }
  TMaterialActionLink = class(TControlActionLink)
  protected
    function IsCheckedLinked: Boolean; override;
    function IsImageIndexLinked: Boolean; override;
    procedure SetChecked(Value: Boolean); override;
    procedure SetImageIndex(Value: Integer); override;
  end;

  { the base of the Material components - those that show views of their own over their form (a snackbar, a navigation
    drawer) or give it its top app bar -: their own colours over Material's roles (Colors) }
  TMaterialComponent = class(TComponent)
  private
    FColors: TMaterialColors;
    procedure SetColors(Value: TMaterialColors);
    procedure ColorsChange(Sender: TObject);
  protected
    { Colors changed: what the component shows drawn again }
    procedure ColorsChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Colors: TMaterialColors read FColors write SetColors;
  end;

  { Material's switch: a track with its thumb, the text beside it (Alignment taLeftJustify: the text at the left, the
    switch at the right, as in a list); a tap turns it, then OnClick }
  TSwitch = class(TMaterialControl)
  private
    FChecked: Boolean;
    FAlignment: TAlignment;
    procedure SetChecked(Value: Boolean);
    procedure SetAlignment(Value: TAlignment);
  protected
    procedure Paint; override;
    function TakesChecked: Boolean; override;
    function GetCheckedState: Boolean; override;
    procedure SetCheckedState(Value: Boolean); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  published
    {$IFNDEF ANDROID}
    property Action;
    property Caption;
    {$ENDIF}
    property Checked: Boolean read FChecked write SetChecked default False;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
  end;

  { Material's slider: a track from Min to Max, its thumb at Position, moved by a drag (a step of Frequency, 0 any);
    ShowValue: the value in a bubble over the thumb while it moves; OnChange }
  TSlider = class(TMaterialControl)
  private
    FMin, FMax, FPosition, FFrequency: Integer;
    FShowValue, FDragging: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    function ThumbX: Integer;
    procedure MoveTo(X: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Min: Integer read FMin write SetMin default 0;
    property Max: Integer read FMax write SetMax default 100;
    property Position: Integer read FPosition write SetPosition default 0;
    property Frequency: Integer read FFrequency write FFrequency default 0;
    property ShowValue: Boolean read FShowValue write FShowValue default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { the base of the Material controls that hold an edit (a text field, a search bar): the edit inside, borderless on the
    control's ground, its Text and OnChange; a tap on the control gives it the focus, and the control is drawn again
    when it takes or loses it (EditFocused) or its text changes. PlaceEdit puts it where the control shows it: at each
    of these changes and the control's resizing }
  TMaterialEditControl = class(TMaterialControl)
  private
    FEdit: TEdit;
    FEditFocused: Boolean;
    FOnChange: TNotifyEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure EditEnter(Sender: TObject);
    procedure EditExit(Sender: TObject);
    procedure EditChange(Sender: TObject);
  protected
    { the edit placed for the control's size and state }
    procedure PlaceEdit; virtual; abstract;
    { the edit at X, W wide, its text in the middle of the band from Top to Bottom - in 96-DPI units -; on Windows in the
      face the control's own text is drawn in (UseFont), as tall as its line }
    procedure PutEdit(X, Top, Bottom, W: Integer);
    { the edit's text changed: the control drawn again, OnChange }
    procedure TextChanged; virtual;
    { a tap at X, Y gives the edit the focus (not on an icon of the control's own) }
    function FocusAt(X, Y: Integer): Boolean; virtual;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    function TextLineControl: TControl; override;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    procedure CMFontChanged(var Message: TMessage); message CM_FONTCHANGED;
    {$ENDIF}
    { the edit has the focus }
    property EditFocused: Boolean read FEditFocused;
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    { the edit inside: its other properties }
    property Edit: TEdit read FEdit;
  published
    property Text: string read GetText write SetText;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's outlined text field: an edit inside a frame whose label (Caption) lies in it while it is empty and has no
    focus, and else floats onto the frame's top, small; the frame and the label in the primary colour while it has the
    focus; Text, OnChange }
  TTextField = class(TMaterialEditControl)
  private
    function LabelHeight: Integer;
    function Floating: Boolean;
  protected
    procedure PlaceEdit; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
  end;

  { Material's search bar: a pill holding its leading icon (LeadingIcon, the magnifier by default; a tap on it:
    OnLeadingClick - a menu or back icon's work), an edit for the query with Caption as its hint while it is empty, and
    once it has text an x that clears it. Enter - on Android a keyboard's or the soft keyboard's search key - calls
    OnSearch }
  TSearchBar = class(TMaterialEditControl{$IFDEF ANDROID}, JOnEditorActionListener{$ENDIF})
  private
    FLeadingIcon: TMaterialIcon;
    FOnSearch, FOnLeadingClick: TNotifyEvent;
    {$IFDEF ANDROID}
    FKeySet: Boolean;                 // the keyboard's search key given to the edit's view
    {$ENDIF}
    procedure SetLeadingIcon(Value: TMaterialIcon);
    procedure EditKeyPress(Sender: TObject; var Key: Char);
  protected
    procedure PlaceEdit; override;
    procedure Paint; override;
    function FocusAt(X, Y: Integer): Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    { the query searched for: OnSearch }
    procedure Search;
    {$IFDEF ANDROID}
    function onEditorAction(V: JTextView; ActionId: Integer; E: JKeyEvent): Boolean;
    {$ENDIF}
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
    property LeadingIcon: TMaterialIcon read FLeadingIcon write SetLeadingIcon default miSearch;
    property OnSearch: TNotifyEvent read FOnSearch write FOnSearch;
    property OnLeadingClick: TNotifyEvent read FOnLeadingClick write FOnLeadingClick;
  end;

  TCardKind = (ckElevated, ckFilled, ckOutlined);

  { Material's card: a rounded surface that holds controls - elevated (a shadow under it), filled or outlined }
  TCard = class(TMaterialControl)
  private
    FKind: TCardKind;
    procedure SetKind(Value: TCardKind);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Kind: TCardKind read FKind write SetKind default ckElevated;
  end;

  TChipKind = (chAssist, chFilter, chInput, chSuggestion);

  { Material's chip: a small rounded label - an assist chip's action, a filter chip's choice (a tap checks it, a mark
    in front), an input chip's entry (its x at the right: OnRemove), a suggestion; Icon in front }
  TChip = class(TMaterialControl)
  private
    FKind: TChipKind;
    FChecked: Boolean;
    FIcon: TMaterialIcon;
    FDownX: Integer;
    FOnRemove: TNotifyEvent;
    procedure SetKind(Value: TChipKind);
    procedure SetChecked(Value: Boolean);
    procedure SetIcon(Value: TMaterialIcon);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    { a filter chip's checked state is its action's }
    function TakesChecked: Boolean; override;
    function GetCheckedState: Boolean; override;
    procedure SetCheckedState(Value: Boolean); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  published
    {$IFNDEF ANDROID}
    property Action;
    property Caption;
    {$ENDIF}
    property Kind: TChipKind read FKind write SetKind default chAssist;
    property Checked: Boolean read FChecked write SetChecked default False;
    property Icon: TMaterialIcon read FIcon write SetIcon default miNone;
    property OnRemove: TNotifyEvent read FOnRemove write FOnRemove;
  end;

  { the base of the Material controls whose items a tap checks - one (ItemIndex) or, with MultiSelect, several (Checked):
    a chip group, a segmented button. Their items are a descendant's; a tap on one is Toggle, then OnChange }
  TMaterialChoice = class(TMaterialControl)
  private
    FChecks: array of Boolean;   // the items checked, by their indexes (past its end: not checked)
    FMultiSelect: Boolean;
    FOnChange: TNotifyEvent;
    function GetChecked(Index: Integer): Boolean;
    procedure SetChecked(Index: Integer; Value: Boolean);
    function GetItemIndex: Integer;
    procedure SetItemIndex(Value: Integer);
  protected
    { how many items there are }
    function ItemCount: Integer; virtual; abstract;
    { the items changed: the control drawn again (the checks kept: an index read from the form's file before the items
      stays; those past the items are not counted) }
    procedure ItemsChanged(Sender: TObject);
    { Index tapped: checked - with MultiSelect turned -, then OnChange }
    procedure Toggle(Index: Integer);
  public
    property Checked[Index: Integer]: Boolean read GetChecked write SetChecked;
  published
    property MultiSelect: Boolean read FMultiSelect write FMultiSelect default False;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's chips of a set: a chip for each of Items, in rows; filter chips (MultiSelect: several checked, else one,
    ItemIndex) or suggestion chips; a tap: OnChange }
  TChipGroup = class(TMaterialChoice)
  private
    FItems: TStrings;
    FRects: array of TRect;      // the chips' places, as Paint laid them out
    procedure SetItems(Value: TStrings);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Items: TStrings read FItems write SetItems;
  end;

  { Material's floating action button: a rounded square in the primary container's colour, its Icon (or an image of
    Images) in the middle; with a Caption an extended one, the text beside the icon }
  TFloatingActionButton = class(TMaterialControl)
  private
    FIcon: TMaterialIcon;
    FImages: TCustomImageList;
    FImageIndex: Integer;
    procedure SetIcon(Value: TMaterialIcon);
    procedure SetImages(Value: TCustomImageList);
    procedure SetImageIndex(Value: Integer);
  protected
    procedure Paint; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
    { its image is its action's ImageIndex (in Images) }
    function TakesImageIndex: Boolean; override;
    function GetImageIndexState: Integer; override;
    procedure SetImageIndexState(Value: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    {$IFNDEF ANDROID}
    property Action;
    property Caption;
    {$ENDIF}
    property Icon: TMaterialIcon read FIcon write SetIcon default miAdd;
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
  end;

  { Material's circular progress indicator: Position of Max as an arc of a ring, or with Indeterminate an arc turning
    until it is turned off }
  TCircularProgress = class(TMaterialControl)
  private
    FPosition, FMax, FTurn: Integer;
    FIndeterminate: Boolean;
    FTimer: TTimer;
    procedure SetPosition(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetIndeterminate(Value: Boolean);
    procedure Tick(Sender: TObject);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Position: Integer read FPosition write SetPosition default 0;
    property Max: Integer read FMax write SetMax default 100;
    property Indeterminate: Boolean read FIndeterminate write SetIndeterminate default False;
  end;

  { an item of a bottom navigation bar, a navigation drawer, a segmented button, a list or an app bar's actions: its
    text, its Icon or an image of the control's Images, its Badge - -1 none, 0 a dot, else the number (over 999: 999+),
    on its icon, in a drawer or a list at its right }
  TNavigationItem = class(TCollectionItem)
  private
    FCaption: string;
    FIcon: TMaterialIcon;
    FImageIndex: Integer;
    FBadge: Integer;
    procedure SetCaption(const Value: string);
    procedure SetIcon(Value: TMaterialIcon);
    procedure SetImageIndex(Value: Integer);
    procedure SetBadge(Value: Integer);
  public
    constructor Create(Collection: TCollection); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Icon: TMaterialIcon read FIcon write SetIcon default miNone;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
    property Badge: Integer read FBadge write SetBadge default -1;
  end;

  { the items of a bottom navigation bar or a navigation drawer: a change repaints Owner }
  TNavigationItems = class(TCollection)
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TNavigationItem;
  protected
    procedure Update(Item: TCollectionItem); override;
    {$IFNDEF ANDROID}
    function GetOwner: TPersistent; override;
    {$ENDIF}
  public
    constructor Create(AOwner: TPersistent);
    { the items of ItemClass, a class derived from TNavigationItem (an app bar's actions) }
    constructor CreateOf(AOwner: TPersistent; ItemClass: TCollectionItemClass);
    function Add: TNavigationItem;
    property Items[Index: Integer]: TNavigationItem read GetItem; default;
  end;

  { the base of the bars that choose one of their items, side by side in equal columns, and show a page control's page
    of the same index (a bottom navigation, a tab bar): a tap on a column chooses its item - the index, PageControl's page,
    OnChange }
  TMaterialPager = class(TMaterialControl)
  private
    FPageControl: TPageControl;
    FOnChange: TNotifyEvent;
    procedure SetPageControl(Value: TPageControl);
  protected
    FIndex: Integer;                  // the item chosen
    { how many items lie side by side }
    function ItemCount: Integer; virtual; abstract;
    { Value chosen: PageControl's page of that index shown, the bar drawn again }
    procedure SetIndex(Value: Integer);
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  published
    property PageControl: TPageControl read FPageControl write SetPageControl;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's navigation bar at the bottom of the screen (aligned to it): its Items side by side, the chosen one's icon
    on a pill; a tap chooses one - ItemIndex, PageControl's page of that index, OnChange }
  TBottomNavigation = class(TMaterialPager)
  private
    FItems: TNavigationItems;
    FImages: TCustomImageList;
    procedure SetItems(Value: TNavigationItems);
    procedure SetImages(Value: TCustomImageList);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    {$IFNDEF ANDROID}
    { aligned to the bottom when made: the form's file keeps another Align, alNone too }
    property Align default alBottom;
    {$ENDIF}
    property Items: TNavigationItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
    property ItemIndex: Integer read FIndex write SetIndex default 0;
  end;

  { Material's tabs: Tabs side by side, the chosen one's text in the primary colour over its indicator; a tap chooses
    one - TabIndex, PageControl's page of that index, OnChange }
  TTabBar = class(TMaterialPager)
  private
    FTabs: TStrings;
    procedure SetTabs(Value: TStrings);
    procedure TabsChanged(Sender: TObject);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Tabs: TStrings read FTabs write SetTabs;
    property TabIndex: Integer read FIndex write SetIndex default 0;
  end;

  { Material's segmented button: Items side by side in an outlined pill, each its Caption and Icon (or an image of
    Images); the checked ones on the secondary container's colour with a check mark - one (ItemIndex) or, with
    MultiSelect, several; a tap: OnChange }
  TSegmentedButton = class(TMaterialChoice)
  private
    FItems: TNavigationItems;
    FImages: TCustomImageList;
    procedure SetItems(Value: TNavigationItems);
    procedure SetImages(Value: TCustomImageList);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Items: TNavigationItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
  end;

  { an item of a Material list: Caption its headline, Text its supporting text under it, its Icon or an image of the
    list's Images at its left, Trailing a short text at its right (or its Badge's number) }
  TMaterialListItem = class(TNavigationItem)
  private
    FText, FTrailing: string;
    procedure SetText(const Value: string);
    procedure SetTrailing(const Value: string);
  published
    property Text: string read FText write SetText;
    property Trailing: string read FTrailing write SetTrailing;
  end;

  { a Material list's items }
  TMaterialListItems = class(TNavigationItems)
  private
    function GetItem(Index: Integer): TMaterialListItem;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TMaterialListItem;
    property Items[Index: Integer]: TMaterialListItem read GetItem; default;
  end;

  TMaterialListEvent = procedure(Sender: TObject; Index: Integer) of object;

  { Material's list: Items in rows - 56 px with a headline alone, 72 with supporting text -, a line between them with
    Dividers, the chosen one (ItemIndex; -1 none) on the secondary container's colour. A drag scrolls it when its rows
    are taller than it; a tap chooses an item: ItemIndex, OnItemClick }
  TMaterialList = class(TMaterialControl)
  private
    FItems: TMaterialListItems;
    FImages: TCustomImageList;
    FItemIndex: Integer;
    FDividers: Boolean;
    FTopY: Integer;                   // the pixels scrolled
    FDownY, FDownTop: Integer;        // where a touch began, the scroll then
    FDragging: Boolean;               // the touch has moved the rows
    FOnItemClick: TMaterialListEvent;
    procedure SetItems(Value: TMaterialListItems);
    procedure SetImages(Value: TCustomImageList);
    procedure SetItemIndex(Value: Integer);
    procedure SetDividers(Value: Boolean);
    procedure SetTopY(Value: Integer);
    { the icons' column: an item has an icon or an image }
    function HasPictures: Boolean;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Index's row height; the rows' height together; the item at Y in the control's pixels (-1: none) }
    function RowHeight(Index: Integer): Integer;
    function ContentHeight: Integer;
    function ItemAt(Y: Integer): Integer;
    { the list scrolled so that Index's row shows }
    procedure ScrollTo(Index: Integer);
  published
    property Items: TMaterialListItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
    property ItemIndex: Integer read FItemIndex write SetItemIndex default -1;
    property Dividers: Boolean read FDividers write SetDividers default False;
    property OnItemClick: TMaterialListEvent read FOnItemClick write FOnItemClick;
  end;

  { Material's badge on its own, to lie over another control's corner: Value 0 a small dot, else the number on a pill
    (over 999: 999+; -1 nothing), in the error colour; centred in the control }
  TBadge = class(TMaterialControl)
  private
    FValue: Integer;
    procedure SetValue(Value: Integer);
  protected
    procedure Paint; override;
    {$IFDEF ANDROID}
    procedure UpdateView; override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Value: Integer read FValue write SetValue default 0;
  end;

  TSnackbar = class;

  { a snackbar's bar on its form }
  TSnackbarView = class(TMaterialControl)
  private
    FBar: TSnackbar;
    FActionLeft: Integer;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  end;

  { Material's snackbar: Show puts Text on a dark bar at the bottom of its form (the owner) for Duration milliseconds,
    with ActionCaption's action at its right - a tap: OnAction, and the bar goes }
  TSnackbar = class(TMaterialComponent)
  private
    FText, FActionCaption: string;
    FDuration: Integer;
    FView: TSnackbarView;
    FTimer: TTimer;
    FOnAction: TNotifyEvent;
    procedure Expired(Sender: TObject);
  protected
    procedure ColorsChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Show;
    procedure ShowText(const AText: string);
    procedure Hide;
    procedure DoAction;
    function Showing: Boolean;
  published
    property Text: string read FText write FText;
    property ActionCaption: string read FActionCaption write FActionCaption;
    property Duration: Integer read FDuration write FDuration default 4000;
    property OnAction: TNotifyEvent read FOnAction write FOnAction;
  end;

  TSheetScrim = class;

  { how a modal sheet - a navigation drawer's, a bottom sheet - follows a finger. Travel is the sheet's way from its
    open place toward its shut one (0 open, Extent shut), along its axis: Sign -1 when it shuts toward smaller
    coordinates (a drawer, to the left), 1 toward larger ones (a bottom sheet, down). A drag moves it (Start, Move,
    Finish, in its form's pixels along the axis); let go, it shuts when flung that way or past half of Extent, else it
    opens again. OnPlace puts the sheet at Travel, OnShut closes it. While it is open, on Android a scrim dims the form
    under it - as much as the sheet is out - and a tap on the scrim closes it; Back closes the newest open sheet of the
    form shown first }
  TSheetMotion = class
  private
    FOwner: TComponent;
    FSign, FTravel, FExtent: Integer;
    FBase, FStart, FPos: Integer;
    FDragged: Boolean;
    FTime: TDateTime;
    FVelocity: Double;                // the last move's toward the shut place, in form pixels a millisecond
    FForm: TWinControl;
    FScrim: TSheetScrim;
    FOnPlace, FOnShut: TNotifyEvent;
  public
    constructor Create(AOwner: TComponent; Sign: Integer; OnPlace, OnShut: TNotifyEvent);
    destructor Destroy; override;
    { the sheet opened over Form, Extent pixels along the axis: the scrim made (raised under the sheet: Z), Travel 0 }
    procedure Open(Form: TWinControl; Extent, Z: Integer);
    { the sheet closed: the scrim gone }
    procedure Close;
    function IsOpen: Boolean;
    procedure SetTravel(Value: Integer);
    procedure Start(Pos: Integer);
    procedure Move(Pos: Integer);
    { True when the finger moved the sheet, which then shuts or opens again; False: a tap }
    function Finish: Boolean;
    { the place along the axis, in the form's pixels, of X, Y in C - a sheet that Travel moves (Moved) or not }
    function FormPos(C: TControl; X, Y: Integer; Moved: Boolean): Integer;
    property Travel: Integer read FTravel write SetTravel;
    property Extent: Integer read FExtent;
    property Form: TWinControl read FForm;
  end;

  { a part of an open sheet that a finger moves (its motion's Start, Move, Finish): a drawer's sheet, the scrim; a touch
    that did not move it is Tapped }
  TSheetPart = class(TMaterialControl)
  private
    FMotion: TSheetMotion;
  protected
    { the part moves with the sheet }
    function Moved: Boolean; virtual;
    procedure Tapped(X, Y: Integer); virtual; abstract;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  end;

  { the form under an open sheet: on Android dimmed (Material's scrim); a tap closes the sheet }
  TSheetScrim = class(TSheetPart)
  protected
    procedure Tapped(X, Y: Integer); override;
    {$IFDEF ANDROID}
    procedure UpdateView; override;
    {$ENDIF}
  end;

  TNavigationDrawer = class;

  { a drawer's sheet at the left of its form; a tap on an item chooses it }
  TDrawerSheet = class(TSheetPart)
  private
    FDrawer: TNavigationDrawer;
  protected
    procedure Paint; override;
    function Moved: Boolean; override;
    procedure Tapped(X, Y: Integer); override;
  end;

  { Material's modal navigation drawer: Open slides its sheet over its form (the owner) from the left - Header at its
    top, then Items, the chosen one on a pill -; a tap on an item chooses it (ItemIndex, OnChange) and closes it, as a
    tap beside it does. The sheet follows a drag: let go past half its width, or flung, it closes, else it opens again;
    on Android a swipe from the form's left edge pulls it out (SwipeOpen), and Back closes it }
  TNavigationDrawer = class(TMaterialComponent)
  private
    FItems: TNavigationItems;
    FImages: TCustomImageList;
    FHeader: string;
    FItemIndex: Integer;
    FSheet: TDrawerSheet;
    FMotion: TSheetMotion;
    FOnChange: TNotifyEvent;
    FSwipeOpen: Boolean;
    FOnOpen, FOnClose: TNotifyEvent;
    { the sheet at its motion's Travel: shifted left by it }
    procedure MotionPlace(Sender: TObject);
    procedure MotionShut(Sender: TObject);
    procedure SetSwipeOpen(Value: Boolean);
    { on Android 10 and later the middle 200 dp of the form's left edge kept from the system's Back gesture while the
      drawer opens by a swipe }
    procedure ReserveEdge;
    procedure SetItems(Value: TNavigationItems);
    procedure SetImages(Value: TCustomImageList);
  protected
    procedure ColorsChanged; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    function Opened: Boolean;
    { Index chosen as a tap chooses it: ItemIndex, OnChange, the drawer closed }
    procedure Choose(Index: Integer);
    { a drag of the sheet, at FormX in its form's pixels: started, moved, ended - True when the finger moved the sheet,
      which then opens or closes (a tap otherwise) }
    procedure DragStart(FormX: Integer);
    procedure DragMove(FormX: Integer);
    function DragEnd: Boolean;
  published
    property Items: TNavigationItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
    property Header: string read FHeader write FHeader;
    property ItemIndex: Integer read FItemIndex write FItemIndex default 0;
    property SwipeOpen: Boolean read FSwipeOpen write SetSwipeOpen default True;
    property OnOpen: TNotifyEvent read FOnOpen write FOnOpen;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's modal bottom sheet: a surface with round top corners and a drag handle (DragHandle) that holds the
    controls designed on it. Hidden while the program runs until Open slides it up at the bottom of its form, as wide as
    the form, as tall as designed, over a scrim; a drag down past half its height, a fling down, a tap on the scrim or
    Back closes it. OnOpen, OnClose }
  TBottomSheet = class(TMaterialControl)
  private
    FMotion: TSheetMotion;
    FDragHandle: Boolean;
    FTop: Integer;                    // its top while it is open, in its form's pixels
    FOnOpen, FOnClose: TNotifyEvent;
    procedure SetDragHandle(Value: Boolean);
    procedure MotionPlace(Sender: TObject);
    procedure MotionShut(Sender: TObject);
  protected
    procedure Paint; override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    function Opened: Boolean;
  published
    property DragHandle: Boolean read FDragHandle write SetDragHandle default True;
    property OnOpen: TNotifyEvent read FOnOpen write FOnOpen;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
  end;

  TAppBarNavigation = (anAuto, anNone, anBack, anMenu);
  { the bar's title at the left (asSmall), in its middle (asCenterAligned), or where the project's options put it }
  TAppBarStyle = (asDefault, asSmall, asCenterAligned);
  TShowAsAction = (saIfRoom, saAlways, saNever);

  { an action of a form's app bar: an icon on the bar - its Icon, or an image of the bar's Images -, with ShowAs saIfRoom
    while the bar has room, saAlways always; else, and with saNever, its Caption a line of the bar's overflow menu }
  TAppBarAction = class(TNavigationItem)
  private
    FShowAs: TShowAsAction;
    FEnabled, FVisible: Boolean;
    procedure SetShowAs(Value: TShowAsAction);
    procedure SetEnabled(Value: Boolean);
    procedure SetVisible(Value: Boolean);
  public
    constructor Create(Collection: TCollection); override;
  published
    property ShowAs: TShowAsAction read FShowAs write SetShowAs default saIfRoom;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Visible: Boolean read FVisible write SetVisible default True;
  end;

  { an app bar's actions: a change shows the bar again }
  TAppBarActions = class(TNavigationItems)
  private
    function GetItem(Index: Integer): TAppBarAction;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TAppBarAction;
    property Items[Index: Integer]: TAppBarAction read GetItem; default;
  end;

  TAppBarActionEvent = procedure(Sender: TObject; Action: TAppBarAction) of object;

  { Material's top app bar of the form that owns it, on Android the activity's own bar - the colours Project | Options |
    Android | Appearance gives it - while that form is shown: its Title (empty: the form's Caption) and Subtitle (empty:
    the options'), its navigation icon - anAuto the back arrow on a form shown over the main one, anBack always, anMenu
    Material's menu icon, which opens Drawer, anNone none - and its Actions, the menu of a TMainMenu after them. A tap on
    the navigation icon calls OnNavigate (the back arrow without it closes the form, as Back), on an action OnActionClick.
    Its look over the options': Colors.Surface its ground, Colors.Accent its title and icons (clDefault: the options'),
    Elevation its shadow in dp (-1: the options'), Style asSmall its title at the left, asCenterAligned in its middle
    (asDefault: where the options put it). On Windows it shows
    nothing }
  TAppBar = class(TMaterialComponent)
  private
    FTitle, FSubtitle: string;
    FNavigation: TAppBarNavigation;
    FDrawer: TNavigationDrawer;
    FActions: TAppBarActions;
    FImages: TCustomImageList;
    FOnNavigate: TNotifyEvent;
    FOnActionClick: TAppBarActionEvent;
    FElevation: Integer;
    FStyle: TAppBarStyle;
    procedure SetTitle(const Value: string);
    procedure SetElevation(Value: Integer);
    procedure SetStyle(Value: TAppBarStyle);
    procedure SetSubtitle(const Value: string);
    procedure SetNavigation(Value: TAppBarNavigation);
    procedure SetDrawer(Value: TNavigationDrawer);
    procedure SetActions(Value: TAppBarActions);
    procedure SetImages(Value: TCustomImageList);
  protected
    procedure ColorsChanged; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the bar shown again while its form is the one shown: after a change in code }
    procedure Refresh;
    { what a tap on the navigation icon does: Drawer opened (anMenu), OnNavigate }
    procedure Navigate;
    { what a tap on Action does: OnActionClick }
    procedure ActionClick(Action: TAppBarAction);
  published
    property Title: string read FTitle write SetTitle;
    property Subtitle: string read FSubtitle write SetSubtitle;
    property Navigation: TAppBarNavigation read FNavigation write SetNavigation default anAuto;
    property Drawer: TNavigationDrawer read FDrawer write SetDrawer;
    property Actions: TAppBarActions read FActions write SetActions;
    property Images: TCustomImageList read FImages write SetImages;
    property Elevation: Integer read FElevation write SetElevation default -1;
    property Style: TAppBarStyle read FStyle write SetStyle default asDefault;
    property OnNavigate: TNotifyEvent read FOnNavigate write FOnNavigate;
    property OnActionClick: TAppBarActionEvent read FOnActionClick write FOnActionClick;
  end;

  { the base of the pickers, a dialog's components: Execute shows the picker and waits for its answer - True when one
    was chosen -, on Android the device's own dialog, on Windows a dialog of Windows' controls }
  TMaterialPicker = class(TMaterialComponent{$IFDEF ANDROID}, JDialogOnDismissListener{$ENDIF})
  private
    {$IFDEF ANDROID}
    FState: TModalState;
    {$ENDIF}
  protected
    FChosen: Boolean;                 // the dialog's answer: a value chosen
    {$IFDEF ANDROID}
    { D shown, its answer waited for (FChosen set by its listener) }
    function Run(D: JDialog): Boolean;
    {$ELSE}
    { a dialog with Picker above OK and Cancel shown, its answer waited for - Take reads the value chosen before the
      dialog goes }
    function Run(const ACaption: string; Picker: TWinControl): Boolean;
    procedure Take(Picker: TWinControl); virtual; abstract;
    {$ENDIF}
  public
    function Execute: Boolean; virtual; abstract;
    {$IFDEF ANDROID}
    procedure onDismiss(D: JDialogInterface);
    {$ENDIF}
  end;

  { Material's date picker: Execute lets the user choose a day - Date, between MinDate and MaxDate (0: no limit) }
  TMaterialDatePicker = class(TMaterialPicker{$IFDEF ANDROID}, JOnDateSetListener{$ENDIF})
  private
    FDate, FMinDate, FMaxDate: TDateTime;
  {$IFNDEF ANDROID}
  protected
    procedure Take(Picker: TWinControl); override;
  {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    function Execute: Boolean; override;
    {$IFDEF ANDROID}
    procedure onDateSet(View: JDatePicker; Year, Month, DayOfMonth: Integer);
    {$ENDIF}
  published
    property Date: TDateTime read FDate write FDate;
    property MinDate: TDateTime read FMinDate write FMinDate;
    property MaxDate: TDateTime read FMaxDate write FMaxDate;
  end;

  TPickerClock = (pcDevice, pc12Hour, pc24Hour);

  { Material's time picker: Execute lets the user choose a time of day - Time -, on a clock of 12 or 24 hours (Clock;
    pcDevice the device's setting) }
  TMaterialTimePicker = class(TMaterialPicker{$IFDEF ANDROID}, JOnTimeSetListener{$ENDIF})
  private
    FTime: TDateTime;
    FClock: TPickerClock;
  {$IFNDEF ANDROID}
  protected
    procedure Take(Picker: TWinControl); override;
  {$ENDIF}
  public
    function Execute: Boolean; override;
    {$IFDEF ANDROID}
    procedure onTimeSet(View: JTimePicker; HourOfDay, Minute: Integer);
    {$ENDIF}
  published
    property Time: TDateTime read FTime write FTime;
    property Clock: TPickerClock read FClock write FClock default pcDevice;
  end;

{ the colour of Material's Role: the device's palette on Android, the light baseline on Windows }
function RoleColor(Role: TThemeRole): TColor;
{ Fore over Back at Percent of its strength (Material's states: 38 disabled, 12 a disabled frame) }
function Mix(Fore, Back: TColor; Percent: Integer): TColor;
{ Role's colour for a text in F, or F's own colour when it is not clWindowText (the default) }
function TextColor(F: TFont; Role: TThemeRole): TColor;
{ Icon drawn in Color, Size pixels square, centred on X, Y }
procedure DrawMaterialIcon(C: TCanvas; Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
{ a badge's text: '' for a dot (0), the number, 999+ over 999 }
function BadgeText(Value: Integer): string;
{ a badge's size for Value: 6 x 6 a dot, else 16 high and as wide as its text (16 at least) }
function BadgeSize(C: TCanvas; Value: Integer): TPoint;
{ a badge of Value (-1: none) in R: the error colour's dot or pill, its number in the on-error colour }
procedure DrawBadge(C: TCanvas; R: TRect; Value: Integer);
{ a badge of Value on the top right corner of a 24 px icon centred on X, Y }
procedure DrawIconBadge(C: TCanvas; X, Y, Value: Integer);

{$IFNDEF ANDROID}
const
  { a line of text a control has not: TextLine's Left when its text begins at no fixed place }
  NoTextLine = Low(Integer);

var
  { RegisterWindowMessage('D6Studio.TextLine'): the Form Designer asks a control for its line of text - LParam points to
    a TPoint set to where its text begins (X; NoTextLine: at no fixed place) and its baseline (Y), in the control's
    pixels from its top-left; the result 1 answers so, another but 0 is a child control (a TControl) whose line of text
    is the control's. TMaterialControl answers it with TextLineControl, else TextLine }
  TextLineMessage: Cardinal;
{$ENDIF}

implementation

{$IFNDEF ANDROID}
uses
  Themes;

type
  { the protected members of the VCL's controls: a parent's colour (public on Android, where a cast is checked as Java
    checks it) }
  TControlAccess = class(TControl);
{$ENDIF}

{ ---- drawing ---- }

function RoleColor(Role: TThemeRole): TColor;
{$IFNDEF ANDROID}
var
  C: Integer;
{$ENDIF}
begin
  {$IFDEF ANDROID}
  Result := ArgbToColor(ThemeColor(Role));
  {$ELSE}
  C := BaselineColors[False, Role];
  Result := TColor(((C and $FF) shl 16) or (C and $FF00) or ((C shr 16) and $FF));
  {$ENDIF}
end;

function Mix(Fore, Back: TColor; Percent: Integer): TColor;
var
  F, B, R, G, L: Integer;
begin
  F := ColorToRGB(Fore);
  B := ColorToRGB(Back);
  R := ((F and $FF) * Percent + (B and $FF) * (100 - Percent)) div 100;
  G := (((F shr 8) and $FF) * Percent + ((B shr 8) and $FF) * (100 - Percent)) div 100;
  L := (((F shr 16) and $FF) * Percent + ((B shr 16) and $FF) * (100 - Percent)) div 100;
  Result := TColor(R or (G shl 8) or (L shl 16));
end;

{ the colour behind C: its parent's; on Windows, while a Material control paints, what its parent shows under it - a
  themed page's, a parent background's (TMaterialControl.ParentGround) }
function GroundOf(C: TControl): TColor;
begin
  {$IFNDEF ANDROID}
  if (C is TMaterialControl) and TMaterialControl(C).FGroundKnown then
  begin
    Result := TMaterialControl(C).FGround;
    Exit;
  end;
  {$ENDIF}
  if C.Parent = nil then Result := clBtnFace
  else
    {$IFDEF ANDROID}
    Result := C.Parent.Color;
    {$ELSE}
    Result := TControlAccess(C.Parent).Color;
    {$ENDIF}
end;

{ Value, in 96-DPI units, as the pixels of C (a control, or the form a component shows views on) }
function ToPixels(C: TControl; Value: Integer): Integer;
begin
  {$IFDEF ANDROID}
  Result := Value;
  {$ELSE}
  Result := ScaleForDpi(Value, C);
  {$ENDIF}
end;

{$IFNDEF ANDROID}
const
  { the pixels a control's 96-DPI unit is drawn at before its picture is averaged down }
  Supersample = 4;

var
  OtherFaces: TStringList;         // faces asked of DrawnOtherwise: 1 drawn in TextFace, 0 as they are
  MaterialFace: string;            // TextFace once found

{ Face is drawn in TextFace: a raster font (MS Sans Serif ...), which neither smooths nor scales, or a face Windows draws
  in another (MS Sans Serif in a DPI-aware program: Microsoft Sans Serif) - Android draws them in its own }
function DrawnOtherwise(const Face: string): Boolean;
var
  I: Integer;
  DC: HDC;
  F, Old: HFONT;
  M: TTextMetric;
  Real: array[0..LF_FACESIZE] of Char;
begin
  if OtherFaces = nil then
  begin
    OtherFaces := TStringList.Create;
    OtherFaces.Sorted := True;
    OtherFaces.CaseSensitive := False;
  end;
  I := OtherFaces.IndexOf(Face);
  if I >= 0 then
  begin
    Result := OtherFaces.Objects[I] <> nil;
    Exit;
  end;
  DC := GetDC(0);
  F := CreateFont(-11, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
    DEFAULT_QUALITY, DEFAULT_PITCH, PChar(Face));
  Old := SelectObject(DC, F);
  GetTextMetrics(DC, M);
  Real[0] := #0;
  GetTextFace(DC, SizeOf(Real), Real);
  SelectObject(DC, Old);
  DeleteObject(F);
  ReleaseDC(0, DC);
  Result := (M.tmPitchAndFamily and (TMPF_VECTOR or TMPF_TRUETYPE) = 0) or not SameText(Real, Face);
  OtherFaces.AddObject(Face, TObject(Ord(Result)));
end;

{ the face a raster font's text is drawn in: Android's Roboto when Windows has it, else Segoe UI }
function TextFace: string;
begin
  if MaterialFace = '' then
    if Screen.Fonts.IndexOf('Roboto') >= 0 then MaterialFace := 'Roboto' else MaterialFace := 'Segoe UI';
  Result := MaterialFace;
end;
{$ENDIF}
const
  { the pen of an outline: a closed shape's inside its bounds, as Android's canvas strokes it (TCanvas.Inset) - a frame
    at the control's edge whole -, lines and arcs on their path }
  {$IFDEF ANDROID}
  OutlinePen = psSolid;
  {$ELSE}
  OutlinePen = psInsideFrame;
  {$ENDIF}

{ a rounded box: Fill (clNone: none), a frame of Stroke's colour Width pixels wide (clNone: none) }
procedure Box(C: TCanvas; R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
begin
  if Fill = clNone then C.Brush.Style := bsClear
  else
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := Fill;
  end;
  if Stroke = clNone then C.Pen.Style := psClear
  else
  begin
    C.Pen.Style := OutlinePen;
    C.Pen.Color := Stroke;
    C.Pen.Width := Width;
  end;
  C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Radius * 2, Radius * 2);
end;

{ Material's shadow of an elevated surface: two rounded boxes under it, a little lower, a shade darker than Ground }
procedure Shadow(C: TCanvas; R: TRect; Ground: TColor; Radius: Integer);
begin
  Box(C, Rect(R.Left, R.Top + 2, R.Right, R.Bottom + 2), Mix(clBlack, Ground, 8), clNone, 1, Radius);
  Box(C, Rect(R.Left, R.Top + 1, R.Right, R.Bottom + 1), Mix(clBlack, Ground, 14), clNone, 1, Radius);
end;

{$IFNDEF ANDROID}
const
  { text in twelfths of a unit: Android's size of a font, its points * 96 / 72, is a fraction of a pixel (8 points: 10.67),
    a GDI font's height whole pixels - in twelfths every size in points is exact }
  TextFine = 12;

type
  { a text a control's Paint wrote, drawn once its shapes are averaged down (TMaterialControl.PaintWindow) }
  TPendingText = class
  public
    X, Y: Integer;
    Text: string;
    Font: TFont;
    Centred: Boolean;            // X depends on the text: it gives no place where the control's text begins
    destructor Destroy; override;
  end;

var
  { while a control paints: the canvas of its pixels, where its texts are measured and drawn by Windows as any
    control's - not smoothed with its shapes -, and the texts written so far (nil: texts drawn where they are written) }
  TextCanvas: TCanvas;
  PendingTexts: TList;

destructor TPendingText.Destroy;
begin
  Font.Free;
  inherited Destroy;
end;

type
  { what BeginFineText changed, for EndFineText }
  TFineText = record
    Height: Integer;             // the font's height before
    Saved: TXForm;               // the transform before
  end;

{ C's font TextFine times larger at Android's size, under a transform TextFine times smaller, until EndFineText; False:
  the canvas has no such transform (not TMaterialControl's painting), the text as it is }
function BeginFineText(C: TCanvas; var F: TFineText): Boolean;
var
  X: TXForm;
begin
  Result := GetGraphicsMode(C.Handle) = GM_ADVANCED;
  if not Result then Exit;
  F.Height := C.Font.Height;
  GetWorldTransform(C.Handle, F.Saved);
  C.Font.Height := -Round(MulDiv(Abs(F.Height), 72, USER_DEFAULT_SCREEN_DPI) * USER_DEFAULT_SCREEN_DPI / 72 * TextFine);
  FillChar(X, SizeOf(X), 0);
  X.eM11 := 1 / TextFine;
  X.eM22 := X.eM11;
  ModifyWorldTransform(C.Handle, X, MWT_LEFTMULTIPLY);
end;

procedure EndFineText(C: TCanvas; const F: TFineText);
begin
  SetWorldTransform(C.Handle, F.Saved);
  C.Font.Height := F.Height;
end;{$ENDIF}

{ S's width in C's font, at Android's size of it }
function TextWidthOf(C: TCanvas; const S: string): Integer;
{$IFNDEF ANDROID}
var
  F: TFineText;
{$ENDIF}
begin
  {$IFNDEF ANDROID}
  if TextCanvas <> nil then
  begin
    TextCanvas.Font := C.Font;
    C := TextCanvas;
  end;
  if BeginFineText(C, F) then
  begin
    Result := (C.TextWidth(S) + TextFine div 2) div TextFine;
    EndFineText(C, F);
    Exit;
  end;
  {$ENDIF}
  Result := C.TextWidth(S);
end;

{ the top of the text cell whose middle is at Y, in C's units Scale times finer, in C's font as it is }
function CellTop(C: TCanvas; Y, Scale: Integer): Integer;
begin
  Result := Y * Scale - C.TextHeight('Wg') div 2;
end;

{ S in Color, its left edge at X, its middle at Y; Centred: X was worked out from S's width, as a centred text's }
procedure PlaceText(C: TCanvas; X, Y: Integer; const S: string; Color: TColor; Centred: Boolean);
{$IFNDEF ANDROID}
var
  F: TFineText;
  T: TPendingText;
{$ENDIF}
begin
  C.Brush.Style := bsClear;
  C.Font.Color := Color;
  {$IFNDEF ANDROID}
  if TextCanvas <> nil then
  begin
    T := TPendingText.Create;
    T.X := X;
    T.Y := Y;
    T.Text := S;
    T.Centred := Centred;
    T.Font := TFont.Create;
    T.Font.PixelsPerInch := C.Font.PixelsPerInch;
    T.Font.Assign(C.Font);
    PendingTexts.Add(T);
    Exit;
  end;
  if BeginFineText(C, F) then
  begin
    C.TextOut(X * TextFine, CellTop(C, Y, TextFine), S);
    EndFineText(C, F);
    Exit;
  end;
  {$ENDIF}
  C.TextOut(X, CellTop(C, Y, 1), S);
end;

{ S in Color, its left edge at X, its middle at Y }
procedure TextAt(C: TCanvas; X, Y: Integer; const S: string; Color: TColor);
begin
  PlaceText(C, X, Y, S, Color, False);
end;

{ S in Color, its middle at X, Y }
procedure TextCentred(C: TCanvas; X, Y: Integer; const S: string; Color: TColor);
begin
  PlaceText(C, X - TextWidthOf(C, S) div 2, Y, S, Color, True);
end;

{$IFNDEF ANDROID}
{ the baseline of a text TextAt draws in C's font with its middle at Y, in the pixels of C's units at Dpi - a half
  rounded up, as GDI places the text }
function BaselineAt(C: TCanvas; Y, Dpi: Integer): Integer;
var
  F: TFineText;
  M: TTextMetric;
  Scale: Integer;
begin
  Scale := 1;
  if BeginFineText(C, F) then Scale := TextFine;
  Result := CellTop(C, Y, Scale);
  GetTextMetrics(C.Handle, M);
  Inc(Result, M.tmAscent);
  if Scale <> 1 then EndFineText(C, F);
  Result := (Result * Dpi + Scale * USER_DEFAULT_SCREEN_DPI div 2) div (Scale * USER_DEFAULT_SCREEN_DPI);
end;
{$ENDIF}

procedure DrawMaterialIcon(C: TCanvas; Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
var
  U, I: Integer;
  P: array of TPoint;
  T: Double;

  function S(V: Integer): Integer;
  begin
    Result := V * Size div 24;
  end;

begin
  if Icon = miNone then Exit;
  U := Size div 12;
  if U < 1 then U := 1;
  C.Pen.Style := OutlinePen;
  C.Pen.Color := Color;
  C.Pen.Width := U;
  C.Brush.Style := bsClear;
  case Icon of
    miAdd:
      begin
        C.MoveTo(X - S(7), Y);
        C.LineTo(X + S(7), Y);
        C.MoveTo(X, Y - S(7));
        C.LineTo(X, Y + S(7));
      end;
    miClose:
      begin
        C.MoveTo(X - S(6), Y - S(6));
        C.LineTo(X + S(6), Y + S(6));
        C.MoveTo(X + S(6), Y - S(6));
        C.LineTo(X - S(6), Y + S(6));
      end;
    miCheck:
      begin
        C.MoveTo(X - S(7), Y);
        C.LineTo(X - S(2), Y + S(5));
        C.LineTo(X + S(8), Y - S(5));
      end;
    miMenu:
      for I := -1 to 1 do
      begin
        C.MoveTo(X - S(9), Y + I * S(6));
        C.LineTo(X + S(9), Y + I * S(6));
      end;
    miSearch:
      begin
        C.Ellipse(X - S(8), Y - S(8), X + S(4), Y + S(4));
        C.MoveTo(X + S(2), Y + S(2));
        C.LineTo(X + S(8), Y + S(8));
      end;
    miHome:
      begin
        C.MoveTo(X - S(9), Y);
        C.LineTo(X, Y - S(8));
        C.LineTo(X + S(9), Y);
        C.Rectangle(X - S(6), Y - S(2), X + S(6), Y + S(8));
      end;
    miEdit:
      begin
        C.MoveTo(X - S(7), Y + S(7));
        C.LineTo(X + S(5), Y - S(5));
        C.LineTo(X + S(7), Y - S(3));
        C.LineTo(X - S(5), Y + S(9));
        C.LineTo(X - S(7), Y + S(9));
        C.LineTo(X - S(7), Y + S(7));
      end;
    miDelete:
      begin
        C.MoveTo(X - S(8), Y - S(6));
        C.LineTo(X + S(8), Y - S(6));
        C.MoveTo(X - S(3), Y - S(8));
        C.LineTo(X + S(3), Y - S(8));
        C.Rectangle(X - S(6), Y - S(5), X + S(6), Y + S(9));
      end;
    miShare:
      begin
        C.MoveTo(X + S(6), Y - S(6));
        C.LineTo(X - S(6), Y);
        C.LineTo(X + S(6), Y + S(6));
        C.Brush.Style := bsSolid;
        C.Brush.Color := Color;
        C.Ellipse(X + S(3), Y - S(9), X + S(9), Y - S(3));
        C.Ellipse(X - S(9), Y - S(3), X - S(3), Y + S(3));
        C.Ellipse(X + S(3), Y + S(3), X + S(9), Y + S(9));
      end;
    miSettings:
      begin
        C.Ellipse(X - S(6), Y - S(6), X + S(6), Y + S(6));
        C.Ellipse(X - S(2), Y - S(2), X + S(2), Y + S(2));
        for I := 0 to 7 do
        begin
          T := I * Pi / 4;
          C.MoveTo(X + Round(S(6) * Cos(T)), Y + Round(S(6) * Sin(T)));
          C.LineTo(X + Round(S(9) * Cos(T)), Y + Round(S(9) * Sin(T)));
        end;
      end;
    miFavorite:
      begin
        { the heart's curve: x = 16 sin^3 t, y = -(13 cos t - 5 cos 2t - 2 cos 3t - cos 4t), scaled to the icon }
        SetLength(P, 25);
        for I := 0 to 24 do
        begin
          T := I * 2 * Pi / 24;
          P[I].X := X + Round(S(16) * Sin(T) * Sin(T) * Sin(T) / 2);
          P[I].Y := Y - Round(S(1) * (13 * Cos(T) - 5 * Cos(2 * T) - 2 * Cos(3 * T) - Cos(4 * T)) / 2) - S(1);
        end;
        C.Polyline(P);
      end;
    miPerson:
      begin
        C.Ellipse(X - S(4), Y - S(9), X + S(4), Y - S(1));
        C.Arc(X - S(8), Y + S(1), X + S(8), Y + S(17), X + S(8), Y + S(9), X - S(8), Y + S(9));
      end;
    miBack:
      begin
        C.MoveTo(X + S(8), Y);
        C.LineTo(X - S(8), Y);
        C.MoveTo(X - S(2), Y - S(6));
        C.LineTo(X - S(8), Y);
        C.LineTo(X - S(2), Y + S(6));
      end;
    miForward:
      begin
        C.MoveTo(X - S(8), Y);
        C.LineTo(X + S(8), Y);
        C.MoveTo(X + S(2), Y - S(6));
        C.LineTo(X + S(8), Y);
        C.LineTo(X + S(2), Y + S(6));
      end;
    miRefresh:
      begin
        C.Arc(X - S(7), Y - S(7), X + S(7), Y + S(7), X + S(7), Y, X, Y - S(7));
        C.MoveTo(X, Y - S(7));
        C.LineTo(X + S(4), Y - S(10));
        C.MoveTo(X, Y - S(7));
        C.LineTo(X + S(4), Y - S(4));
      end;
  end;
end;

{ an item's picture: an image of Images when it has one, else its Icon }
procedure DrawItemPicture(C: TCanvas; Images: TCustomImageList; ImageIndex: Integer; Icon: TMaterialIcon; X, Y: Integer;
  Color: TColor; Enabled: Boolean);
begin
  if (Images <> nil) and (ImageIndex >= 0) and (ImageIndex < Images.Count) then
    Images.Draw(C, X - Images.Width div 2, Y - Images.Height div 2, ImageIndex, Enabled)
  else
    DrawMaterialIcon(C, Icon, X, Y, 24, Color);
end;

function BadgeText(Value: Integer): string;
begin
  if Value <= 0 then Result := ''
  else if Value > 999 then Result := '999+'
  else Result := IntToStr(Value);
end;

{ the badge's text in Material's small label: 11 px }
procedure BadgeFont(C: TCanvas);
begin
  C.Font.Height := -11;
  C.Font.Style := [];
end;

function BadgeSize(C: TCanvas; Value: Integer): TPoint;
begin
  if Value <= 0 then
  begin
    Result := Point(6, 6);
    Exit;
  end;
  BadgeFont(C);
  Result := Point(TextWidthOf(C, BadgeText(Value)) + 8, 16);
  if Result.X < 16 then Result.X := 16;
end;

procedure DrawBadge(C: TCanvas; R: TRect; Value: Integer);
begin
  if Value < 0 then Exit;
  Box(C, R, RoleColor(trError), clNone, 1, (R.Bottom - R.Top) div 2);
  if Value = 0 then Exit;
  BadgeFont(C);
  TextCentred(C, (R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2, BadgeText(Value), RoleColor(trOnError));
end;

{ a dot at the icon's top right corner; a pill 4 px right of the icon's middle, 14 px above it }
procedure DrawIconBadge(C: TCanvas; X, Y, Value: Integer);
var
  S: TPoint;
  F: TFont;
begin
  if Value < 0 then Exit;
  F := TFont.Create;
  try
    F.Assign(C.Font);
    S := BadgeSize(C, Value);
    if Value = 0 then DrawBadge(C, Rect(X + 6, Y - 12, X + 12, Y - 6), 0)
    else DrawBadge(C, Rect(X + 4, Y - 14, X + 4 + S.X, Y + 2), Value);
    C.Font.Assign(F);
  finally
    F.Free;
  end;
end;

{ a chip in R: its kind's frame or fill, a check mark in front when Checked (a filter chip), its Icon in front, an input
  chip's x at the right; in Colors over the roles, its text in Font's colour }
procedure DrawChip(C: TCanvas; R: TRect; const Text: string; Kind: TChipKind; Checked: Boolean; Icon: TMaterialIcon;
  Enabled: Boolean; Ground: TColor; Colors: TMaterialColors; Font: TFont);
var
  Ink, Fill, Edge: TColor;
  X, Mid: Integer;
begin
  Mid := (R.Top + R.Bottom) div 2;
  Ink := TextColor(Font, trOnSurfaceVariant);
  if Checked then
  begin
    Fill := Colors.Container(trSecondaryContainer, Ground);
    Edge := clNone;
    Ink := Colors.OnContainer(trOnSecondaryContainer);
  end
  else
  begin
    Fill := Colors.SurfaceOr(clNone);
    Edge := RoleColor(trOutlineVariant);
  end;
  if not Enabled then
  begin
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
    if Fill <> clNone then Fill := Mix(RoleColor(trOnSurface), Ground, 12);
    if Edge <> clNone then Edge := Mix(RoleColor(trOnSurface), Ground, 12);
  end;
  Box(C, R, Fill, Edge, 1, 8);
  X := R.Left + 16;
  if Checked and (Kind = chFilter) then
  begin
    DrawMaterialIcon(C, miCheck, R.Left + 17, Mid, 18, Ink);
    X := R.Left + 34;
  end
  else if Icon <> miNone then
  begin
    DrawMaterialIcon(C, Icon, R.Left + 17, Mid, 18, Ink);
    X := R.Left + 34;
  end;
  TextAt(C, X, Mid, Text, Ink);
  if Kind = chInput then DrawMaterialIcon(C, miClose, R.Right - 17, Mid, 18, Ink);
end;

{ a chip's width for Text: its padding, a mark or icon in front, an input chip's x }
function ChipWidth(C: TCanvas; const Text: string; Kind: TChipKind; Checked: Boolean; Icon: TMaterialIcon): Integer;
begin
  Result := TextWidthOf(C, Text) + 32;
  if (Checked and (Kind = chFilter)) or (Icon <> miNone) then Inc(Result, 18);
  if Kind = chInput then Inc(Result, 26);
end;

{ on Android C drawn above its siblings - Android's own widgets have an elevation that puts them over views without one,
  whatever their order -: Dp of Material's, in its pixels }
procedure RaiseView(C: TControl; Dp: Integer);
begin
  {$IFDEF ANDROID}
  if C.View <> nil then C.View.setTranslationZ(Dp * C.Scale);
  {$ENDIF}
end;

{ Owner told when Value, a component it refers to, is freed (Windows' FreeNotification: its Notification clears the
  reference); on Android a form's components go with it }
procedure Follow(Owner, Value: TComponent);
begin
  {$IFNDEF ANDROID}
  if Value <> nil then Value.FreeNotification(Owner);
  {$ENDIF}
end;
{ ---- TMaterialComponent ---- }

{$IFDEF ANDROID}
var
  { every Material component made, in the order they were: a form's own app bar or drawer found by FindMaterial }
  Registered: TList;

{ the first Material component of class AClass that form F owns (nil: none) }
function FindMaterial(F: TObject; AClass: TClass): TMaterialComponent;
var
  I: Integer;
begin
  Result := nil;
  if Registered <> nil then
    for I := 0 to Registered.Count - 1 do
      if (TMaterialComponent(Registered[I]).Owner = F) and TObject(Registered[I]).InheritsFrom(AClass) then
      begin
        Result := TMaterialComponent(Registered[I]);
        Exit;
      end;
end;
{$ENDIF}

constructor TMaterialComponent.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FColors := TMaterialColors.Create;
  FColors.OnChange := ColorsChange;
  {$IFDEF ANDROID}
  if Registered = nil then Registered := TList.Create;
  Registered.Add(Self);
  {$ENDIF}
end;

destructor TMaterialComponent.Destroy;
begin
  {$IFDEF ANDROID}
  Registered.Remove(Self);
  {$ENDIF}
  FColors.Free;
  inherited Destroy;
end;

procedure TMaterialComponent.SetColors(Value: TMaterialColors);
begin
  FColors.Assign(Value);
end;

procedure TMaterialComponent.ColorsChange(Sender: TObject);
begin
  ColorsChanged;
end;

procedure TMaterialComponent.ColorsChanged;
begin
end;

{ ---- TMaterialColors ---- }

constructor TMaterialColors.Create;
begin
  inherited Create;
  FAccent := clDefault;
  FSurface := clDefault;
end;

procedure TMaterialColors.Assign(Source: TPersistent);
begin
  if Source is TMaterialColors then
  begin
    FAccent := TMaterialColors(Source).FAccent;
    FSurface := TMaterialColors(Source).FSurface;
    if Assigned(FOnChange) then FOnChange(Self);
  end
  else
    inherited Assign(Source);
end;

procedure TMaterialColors.SetAccent(Value: TColor);
begin
  FAccent := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TMaterialColors.SetSurface(Value: TColor);
begin
  FSurface := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TMaterialColors.AccentOr(Role: TThemeRole): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := FAccent;
end;

function TMaterialColors.OnAccentOr(Role: TThemeRole): TColor;
var
  C: Integer;
begin
  if FAccent = clDefault then
  begin
    Result := RoleColor(Role);
    Exit;
  end;
  C := ColorToRGB(FAccent);
  if (C and $FF) * 299 + ((C shr 8) and $FF) * 587 + ((C shr 16) and $FF) * 114 > 150000 then Result := clBlack
  else Result := clWhite;
end;

function TMaterialColors.Container(Role: TThemeRole; Ground: TColor): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := Mix(FAccent, Ground, 24);
end;

function TMaterialColors.OnContainer(Role: TThemeRole): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := FAccent;
end;

function TMaterialColors.SurfaceOr(Default: TColor): TColor;
begin
  if FSurface = clDefault then Result := Default else Result := FSurface;
end;

function TextColor(F: TFont; Role: TThemeRole): TColor;
begin
  if F.Color = clWindowText then Result := RoleColor(Role) else Result := F.Color;
end;

{ ---- TMaterialControl ---- }

constructor TMaterialControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  {$IFNDEF ANDROID}
  { a window that draws itself: drawn off screen, no flicker }
  DoubleBuffered := True;
  {$ENDIF}
  FColors := TMaterialColors.Create;
  FColors.OnChange := ColorsChange;
end;

destructor TMaterialControl.Destroy;
begin
  {$IFNDEF ANDROID}
  DropPicture;
  {$ENDIF}
  FColors.Free;
  inherited Destroy;
end;

procedure TMaterialControl.SetColors(Value: TMaterialColors);
begin
  FColors.Assign(Value);
end;

procedure TMaterialControl.ColorsChange(Sender: TObject);
begin
  ColorsChanged;
end;

procedure TMaterialControl.ColorsChanged;
begin
  Redraw;
end;

procedure TMaterialControl.Redraw;
begin
  Invalidate;
end;

function TMaterialControl.Ground: TColor;
begin
  Result := GroundOf(Self);
end;

function TMaterialControl.Faded(Color: TColor; Percent: Integer): TColor;
begin
  Result := Mix(Color, GroundOf(Self), Percent);
end;

function TMaterialControl.TextColorOf(Role: TThemeRole): TColor;
begin
  Result := TextColor(Font, Role);
end;

procedure TMaterialControl.FillBox(R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
begin
  Box(Canvas, R, Fill, Stroke, Width, Radius);
end;

procedure TMaterialControl.FillShadow(R: TRect; Radius: Integer);
begin
  Shadow(Canvas, R, GroundOf(Self), Radius);
end;

procedure TMaterialControl.WriteText(X, Y: Integer; const S: string; Color: TColor);
begin
  TextAt(Canvas, X, Y, S, Color);
end;

procedure TMaterialControl.WriteTextCentred(X, Y: Integer; const S: string; Color: TColor);
begin
  TextCentred(Canvas, X, Y, S, Color);
end;

procedure TMaterialControl.DrawIcon(Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
begin
  DrawMaterialIcon(Canvas, Icon, X, Y, Size, Color);
end;

function TMaterialControl.TakesChecked: Boolean;
begin
  Result := False;
end;

function TMaterialControl.GetCheckedState: Boolean;
begin
  Result := False;
end;

procedure TMaterialControl.SetCheckedState(Value: Boolean);
begin
end;

function TMaterialControl.TakesImageIndex: Boolean;
begin
  Result := False;
end;

function TMaterialControl.GetImageIndexState: Integer;
begin
  Result := -1;
end;

procedure TMaterialControl.SetImageIndexState(Value: Integer);
begin
end;

{ as Delphi 7's buttons: CheckDefaults (the action set while the form is read) - only what the control leaves at its
  default }
procedure TMaterialControl.ActionChange(Sender: TObject; CheckDefaults: Boolean);
begin
  inherited ActionChange(Sender, CheckDefaults);
  if not (Sender is TCustomAction) then Exit;
  if TakesChecked and (not CheckDefaults or not GetCheckedState) then
    SetCheckedState(TCustomAction(Sender).Checked);
  if TakesImageIndex and (not CheckDefaults or (GetImageIndexState = -1)) then
    SetImageIndexState(TCustomAction(Sender).ImageIndex);
end;

{$IFDEF ANDROID}
function TMaterialControl.GetActionLinkClass: TActionLinkClass;
{$ELSE}
function TMaterialControl.GetActionLinkClass: TControlActionLinkClass;
{$ENDIF}
begin
  Result := TMaterialActionLink;
end;

{ ---- TMaterialActionLink ---- }

function TMaterialActionLink.IsCheckedLinked: Boolean;
begin
  Result := inherited IsCheckedLinked and TMaterialControl(FClient).TakesChecked and
    (TMaterialControl(FClient).GetCheckedState = (Action as TCustomAction).Checked);
end;

function TMaterialActionLink.IsImageIndexLinked: Boolean;
begin
  Result := inherited IsImageIndexLinked and TMaterialControl(FClient).TakesImageIndex and
    (TMaterialControl(FClient).GetImageIndexState = (Action as TCustomAction).ImageIndex);
end;

procedure TMaterialActionLink.SetChecked(Value: Boolean);
begin
  if IsCheckedLinked then TMaterialControl(FClient).SetCheckedState(Value);
end;

procedure TMaterialActionLink.SetImageIndex(Value: Integer);
begin
  if IsImageIndexLinked then TMaterialControl(FClient).SetImageIndexState(Value);
end;

function TMaterialControl.AreaWidth: Integer;
begin
  Result := FromPx(Width);
end;

function TMaterialControl.AreaHeight: Integer;
begin
  Result := FromPx(Height);
end;

function TMaterialControl.Px(Value: Integer): Integer;
begin
  Result := ToPixels(Self, Value);
end;

function TMaterialControl.FromPx(Value: Integer): Integer;
begin
  {$IFDEF ANDROID}
  Result := Value;
  {$ELSE}
  Result := MulDiv(Value, USER_DEFAULT_SCREEN_DPI, GetControlDpi(Self));
  {$ENDIF}
end;

function TMaterialControl.FontPixels: Integer;
begin
  {$IFDEF ANDROID}
  Result := -Font.Height;
  {$ELSE}
  Result := FromPx(Abs(Font.Height));
  {$ENDIF}
end;

function TMaterialControl.FontPoints: Integer;
begin
  {$IFDEF ANDROID}
  Result := Font.Size;
  {$ELSE}
  Result := MulDiv(FontPixels, 72, USER_DEFAULT_SCREEN_DPI);
  {$ENDIF}
end;

procedure TMaterialControl.SetFontPoints(C: TCanvas; Points: Integer);
begin
  {$IFDEF ANDROID}
  C.Font.Size := Points;
  {$ELSE}
  C.Font.Height := -MulDiv(Points, USER_DEFAULT_SCREEN_DPI, 72);
  {$ENDIF}
end;

procedure TMaterialControl.UseFont(C: TCanvas);
begin
  C.Font := Font;
  {$IFNDEF ANDROID}
  if DrawnOtherwise(Font.Name) then C.Font.Name := TextFace;
  C.Font.Height := -FontPixels;
  {$ENDIF}
end;

{$IFNDEF ANDROID}
{ a 32-bit top-down DIB of W x H pixels: its bitmap (0: none) and its bits }
function MakeDib(DC: HDC; W, H: Integer; var Bits: Pointer): HBITMAP;
var
  Info: TBitmapInfo;
begin
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(Info.bmiHeader);
  Info.bmiHeader.biWidth := W;
  Info.bmiHeader.biHeight := -H;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  Bits := nil;
  Result := CreateDIBSection(DC, Info, DIB_RGB_COLORS, Bits, 0, 0);
end;

{ what the parent shows under the control: with the visual styles a parent that draws its own parent's background (a
  themed tab sheet, a panel with ParentBackground) shows another colour than its Color - the pixel at the control's top
  left as the parent paints it; else the parent's Color }
function TMaterialControl.ParentGround: TColor;
var
  Mem: HDC;
  Dib, Old: HBITMAP;
  Bits: Pointer;
  R: TRect;
begin
  Result := GroundOf(Self);
  if (Parent = nil) or not HandleAllocated or not ThemeServices.ThemesEnabled or
    not SdVclTheme.ParentBackground(Parent) then Exit;
  Mem := CreateCompatibleDC(0);
  Dib := MakeDib(Mem, 1, 1, Bits);
  if Dib = 0 then
  begin
    DeleteDC(Mem);
    Exit;
  end;
  Old := SelectObject(Mem, Dib);
  try
    R := Rect(0, 0, 1, 1);
    ThemeServices.DrawParentBackground(Handle, Mem, nil, False, @R);
    GdiFlush;
    with PBGRAArray(Bits)[0] do Result := TColor(R or (G shl 8) or (B shl 16));
  finally
    SelectObject(Mem, Old);
    DeleteObject(Dib);
    DeleteDC(Mem);
  end;
end;

procedure TMaterialControl.DropPicture;
begin
  if FPicture <> 0 then DeleteObject(FPicture);
  FPicture := 0;
  FPictureBits := nil;
  FPictureDpi := 0;
end;

procedure TMaterialControl.Invalidate;
begin
  DropPicture;
  inherited Invalidate;
end;

procedure TMaterialControl.PaintWindow(DC: HDC);
var
  W, H, SW, SH, Dpi, I: Integer;
  Mem, TextDC: HDC;
  Dib, TextDib, Old, TextOld: HBITMAP;
  Info: TBitmapInfo;
  Bits, TextBits: Pointer;
  X: TXForm;
  Texts: TList;
  SavedCanvas, Pixels: TCanvas;
  T: TPendingText;
  Under: TColor;
begin
  W := Width;
  H := Height;
  if (W <= 0) or (H <= 0) then Exit;
  Dpi := GetControlDpi(Self);
  Under := ParentGround;
  if (FPicture <> 0) and ((FPictureW <> W) or (FPictureH <> H) or (FPictureDpi <> Dpi) or (FPictureGround <> Under)) then
    DropPicture;
  if FPicture = 0 then
  begin
    SW := W * Supersample;
    SH := H * Supersample;
    Dib := MakeDib(DC, SW, SH, Bits);
    if Dib = 0 then Exit;
    { the control's pixels, where the averaged shapes go and the texts are drawn: the picture kept }
    TextDib := MakeDib(DC, W, H, TextBits);
    if TextDib = 0 then
    begin
      DeleteObject(Dib);
      Exit;
    end;
    Mem := CreateCompatibleDC(DC);
    Old := SelectObject(Mem, Dib);
    TextDC := CreateCompatibleDC(DC);
    TextOld := SelectObject(TextDC, TextDib);
    SavedCanvas := TextCanvas;
    Texts := PendingTexts;
    Pixels := TCanvas.Create;
    PendingTexts := TList.Create;
    FGround := Under;
    FGroundKnown := True;
    try
      { the control's 96-DPI units at Supersample pixels each for the shapes, at its pixels for the texts }
      FillChar(X, SizeOf(X), 0);
      X.eM11 := Dpi / USER_DEFAULT_SCREEN_DPI;
      X.eM22 := X.eM11;
      SetGraphicsMode(TextDC, GM_ADVANCED);
      SetWorldTransform(TextDC, X);
      Pixels.Handle := TextDC;
      X.eM11 := X.eM11 * Supersample;
      X.eM22 := X.eM11;
      SetGraphicsMode(Mem, GM_ADVANCED);
      SetWorldTransform(Mem, X);
      TextCanvas := Pixels;
      Canvas.Lock;
      try
        Canvas.Handle := Mem;
        try
          Canvas.Brush.Style := bsSolid;
          Canvas.Brush.Color := Ground;
          Canvas.FillRect(Rect(0, 0, AreaWidth + 1, AreaHeight + 1));
          Paint;
        finally
          Canvas.Handle := 0;
        end;
      finally
        Canvas.Unlock;
      end;
      TextCanvas := nil;
      GdiFlush;
      { GDI leaves the alpha 0: opaque, as ResampleBGRA's premultiplied colours want }
      for I := 0 to SW * SH - 1 do PBGRAArray(Bits)[I].A := 255;
      ResampleBGRA(PBGRAArray(Bits), SW, SH, PBGRAArray(TextBits), W, H);
      FTextLeft := NoTextLine;
      FTextBase := NoTextLine;
      for I := 0 to PendingTexts.Count - 1 do
      begin
        T := PendingTexts[I];
        Pixels.Font := T.Font;
        if I = 0 then
        begin
          FTextBase := BaselineAt(Pixels, T.Y, Dpi);
          if not T.Centred then
            FTextLeft := (T.X * Dpi + USER_DEFAULT_SCREEN_DPI div 2) div USER_DEFAULT_SCREEN_DPI;
        end;
        TextAt(Pixels, T.X, T.Y, T.Text, T.Font.Color);
      end;
      Pixels.Handle := 0;
      GdiFlush;
      { what Paint itself invalidated (an edit placed) changes nothing of the picture: it is kept }
      DropPicture;
      FPicture := TextDib;
      FPictureBits := TextBits;
      FPictureW := W;
      FPictureH := H;
      FPictureDpi := Dpi;
      FPictureGround := Under;
      TextDib := 0;
    finally
      FGroundKnown := False;
      for I := 0 to PendingTexts.Count - 1 do TObject(PendingTexts[I]).Free;
      PendingTexts.Free;
      PendingTexts := Texts;
      TextCanvas := SavedCanvas;
      Pixels.Free;
      SelectObject(TextDC, TextOld);
      DeleteDC(TextDC);
      if TextDib <> 0 then DeleteObject(TextDib);
      SelectObject(Mem, Old);
      DeleteDC(Mem);
      DeleteObject(Dib);
    end;
  end;
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(Info.bmiHeader);
  Info.bmiHeader.biWidth := W;
  Info.bmiHeader.biHeight := -H;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  SetDIBitsToDevice(DC, 0, 0, W, H, 0, 0, 0, H, FPictureBits, Info, DIB_RGB_COLORS);
end;

{ the picture made first when there is none: its texts are placed only when it is drawn }
function TMaterialControl.TextLine(var Left, Base: Integer): Boolean;
var
  DC: HDC;
begin
  if FPicture = 0 then
  begin
    FTextLeft := NoTextLine;
    FTextBase := NoTextLine;
    DC := CreateCompatibleDC(0);
    try
      PaintWindow(DC);
    finally
      DeleteDC(DC);
    end;
  end;
  Left := FTextLeft;
  Base := FTextBase;
  Result := Base <> NoTextLine;
end;

function TMaterialControl.TextLineControl: TControl;
begin
  Result := nil;
end;

procedure TMaterialControl.WndProc(var Message: TMessage);
var
  Dpi: Integer;
  P: PPoint;
  Child: TControl;
begin
  if (Message.Msg = TextLineMessage) and (TextLineMessage <> 0) then
  begin
    Child := TextLineControl;
    if Child <> nil then
      Message.Result := LRESULT(Child)
    else
    begin
      P := PPoint(Message.LParam);
      Message.Result := Ord(TextLine(P^.X, P^.Y));
    end;
    Exit;
  end;
  if (Message.Msg >= WM_MOUSEMOVE) and (Message.Msg <= WM_MBUTTONDBLCLK) and not (csDesigning in ComponentState) then
  begin
    Dpi := GetControlDpi(Self);
    if Dpi <> USER_DEFAULT_SCREEN_DPI then
      with TWMMouse(Message) do
      begin
        XPos := MulDiv(XPos, USER_DEFAULT_SCREEN_DPI, Dpi);
        YPos := MulDiv(YPos, USER_DEFAULT_SCREEN_DPI, Dpi);
      end;
  end;
  { the system's colours or the visual style changed: the picture made again }
  if (Message.Msg = WM_THEMECHANGED) or (Message.Msg = WM_SYSCOLORCHANGE) or (Message.Msg = CM_SYSCOLORCHANGE) then
    DropPicture;
  inherited WndProc(Message);
end;
{$ENDIF}
{$IFDEF ANDROID}
procedure TMaterialControl.UpdateView;
begin
  inherited UpdateView;
  Invalidate;
end;

function TMaterialControl.WantsTouches: Boolean;
begin
  Result := True;
end;

function TMaterialControl.NeedsClicks: Boolean;
begin
  Result := False;
end;

procedure TMaterialControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if Enabled and (X >= 0) and (Y >= 0) and (X < AreaWidth) and (Y < AreaHeight) then Click;
end;
{$ELSE}
procedure TMaterialControl.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;
{$ENDIF}

{ ---- TSwitch ---- }

constructor TSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 160;
  Height := 32;
end;

procedure TSwitch.SetChecked(Value: Boolean);
begin
  if FChecked = Value then Exit;
  FChecked := Value;
  Redraw;
end;

procedure TSwitch.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  Redraw;
end;

procedure TSwitch.Click;
begin
  Checked := not Checked;
  inherited Click;
end;

function TSwitch.TakesChecked: Boolean;
begin
  Result := True;
end;

function TSwitch.GetCheckedState: Boolean;
begin
  Result := FChecked;
end;

procedure TSwitch.SetCheckedState(Value: Boolean);
begin
  Checked := Value;
end;

{ the track 52 x 32 at the right (taLeftJustify) or the left, the thumb 16 across when off, 24 when on }
procedure TSwitch.Paint;
var
  C: TCanvas;
  Ground, Track, Edge, Thumb, Ink: TColor;
  L, T, X, R, TextX: Integer;
begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  if FAlignment = taLeftJustify then L := AreaWidth - 52 else L := 0;
  T := (AreaHeight - 32) div 2;
  if FChecked then
  begin
    Track := Colors.AccentOr(trPrimary);
    Edge := clNone;
    Thumb := Colors.OnAccentOr(trOnPrimary);
  end
  else
  begin
    Track := Colors.SurfaceOr(RoleColor(trSurfaceContainerHighest));
    Edge := RoleColor(trOutline);
    Thumb := RoleColor(trOutline);
  end;
  Ink := TextColorOf(trOnSurface);
  if not Enabled then
  begin
    Track := Mix(Track, Ground, 38);
    if Edge <> clNone then Edge := Mix(Edge, Ground, 38);
    Thumb := Mix(Thumb, Ground, 38);
    Ink := Mix(Ink, Ground, 38);
  end;
  Box(C, Rect(L, T, L + 52, T + 32), Track, Edge, 2, 16);
  if FChecked then
  begin
    X := L + 36;
    R := 12;
  end
  else
  begin
    X := L + 16;
    R := 8;
  end;
  Box(C, Rect(X - R, T + 16 - R, X + R, T + 16 + R), Thumb, clNone, 1, R);
  if FChecked then DrawMaterialIcon(C, miCheck, X, T + 16, 16, Track);
  if Caption = '' then Exit;
  if FAlignment = taLeftJustify then TextX := 0 else TextX := 52 + 12;
  TextAt(C, TextX, AreaHeight div 2, Caption, Ink);
end;

{ ---- TSlider ---- }

constructor TSlider.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMax := 100;
  FShowValue := True;
  Width := 200;
  Height := 48;
end;

procedure TSlider.SetMin(Value: Integer);
begin
  FMin := Value;
  if FPosition < FMin then FPosition := FMin;
  Redraw;
end;

procedure TSlider.SetMax(Value: Integer);
begin
  FMax := Value;
  if FPosition > FMax then FPosition := FMax;
  Redraw;
end;

procedure TSlider.SetPosition(Value: Integer);
begin
  if Value < FMin then Value := FMin;
  if Value > FMax then Value := FMax;
  if FPosition = Value then Exit;
  FPosition := Value;
  Redraw;
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ the thumb's middle: the track runs from 10 to Width - 10 }
function TSlider.ThumbX: Integer;
begin
  if FMax > FMin then Result := 10 + (AreaWidth - 20) * (FPosition - FMin) div (FMax - FMin) else Result := 10;
end;

{ the position under X, to a step of Frequency }
procedure TSlider.MoveTo(X: Integer);
var
  V: Integer;
begin
  if AreaWidth <= 20 then Exit;
  V := FMin + Round((X - 10) * (FMax - FMin) / (AreaWidth - 20));
  if FFrequency > 0 then V := FMin + Round((V - FMin) / FFrequency) * FFrequency;
  Position := V;
end;

procedure TSlider.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  FDragging := True;
  MoveTo(X);
  Redraw;
end;

procedure TSlider.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if FDragging then MoveTo(X);
end;

procedure TSlider.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDragging := False;
  Redraw;
end;

{ the active track in the primary colour up to the thumb, the rest faint, the thumb a 20 px circle; while it moves the
  value in a bubble over it }
procedure TSlider.Paint;
var
  C: TCanvas;
  Ground, Active, Rest: TColor;
  Mid, X: Integer;
  S: string;
begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  Mid := AreaHeight div 2;
  X := ThumbX;
  if Enabled then Active := Colors.AccentOr(trPrimary) else Active := Mix(RoleColor(trOnSurface), Ground, 38);
  Rest := Mix(Active, Ground, 24);
  Box(C, Rect(10, Mid - 2, AreaWidth - 10, Mid + 2), Rest, clNone, 1, 2);
  Box(C, Rect(10, Mid - 2, X, Mid + 2), Active, clNone, 1, 2);
  Box(C, Rect(X - 10, Mid - 10, X + 10, Mid + 10), Active, clNone, 1, 10);
  if not (FDragging and FShowValue) then Exit;
  S := IntToStr(FPosition);
  SetFontPoints(C, FontPoints * 3 div 4 + 1);
  Box(C, Rect(X - 14, Mid - 44, X + 14, Mid - 16), Active, clNone, 1, 14);
  TextCentred(C, X, Mid - 30, S, Colors.OnAccentOr(trOnPrimary));
end;

{ ---- TMaterialEditControl ---- }

constructor TMaterialEditControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEdit := TEdit.Create(Self);
  FEdit.BorderStyle := bsNone;
  {$IFNDEF ANDROID}
  FEdit.ParentColor := True;
  {$ENDIF}
  FEdit.OnEnter := EditEnter;
  FEdit.OnExit := EditExit;
  FEdit.OnChange := EditChange;
  FEdit.Parent := Self;
end;

procedure TMaterialEditControl.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  if FEdit <> nil then PlaceEdit;
end;

procedure TMaterialEditControl.PutEdit(X, Top, Bottom, W: Integer);
var
  H{$IFNDEF ANDROID}, T, B{$ENDIF}: Integer;
  {$IFNDEF ANDROID}
  DC: HDC;
  Old: HFONT;
  M: TTextMetric;
  {$ENDIF}
begin
  {$IFDEF ANDROID}
  H := FontPixels + 8;
  FEdit.SetBounds(X, Top + (Bottom - Top - H) div 2, W, H);
  {$ELSE}
  FEdit.Font := Font;
  if DrawnOtherwise(Font.Name) then FEdit.Font.Name := TextFace;
  FEdit.Font.Color := TextColorOf(trOnSurface);
  DC := GetDC(0);
  Old := SelectObject(DC, FEdit.Font.Handle);
  GetTextMetrics(DC, M);
  SelectObject(DC, Old);
  ReleaseDC(0, DC);
  H := M.tmHeight;
  T := Px(Top);
  B := Px(Bottom);
  FEdit.SetBounds(Px(X), T + (B - T - H) div 2, Px(W), H);
  {$ENDIF}
end;

{$IFNDEF ANDROID}
{ the edit while it shows; else what Paint writes in its place (a text field's label, a search bar's hint) }
function TMaterialEditControl.TextLineControl: TControl;
begin
  if FEdit.Width > 0 then Result := FEdit else Result := nil;
end;

procedure TMaterialEditControl.CMTextChanged(var Message: TMessage);
begin
  inherited;
  PlaceEdit;
end;

procedure TMaterialEditControl.CMFontChanged(var Message: TMessage);
begin
  inherited;
  if FEdit <> nil then PlaceEdit;
end;
{$ENDIF}

function TMaterialEditControl.GetText: string;
begin
  Result := FEdit.Text;
end;

procedure TMaterialEditControl.SetText(const Value: string);
begin
  FEdit.Text := Value;
  PlaceEdit;
  Redraw;
end;

procedure TMaterialEditControl.EditEnter(Sender: TObject);
begin
  FEditFocused := True;
  PlaceEdit;
  Redraw;
end;

procedure TMaterialEditControl.EditExit(Sender: TObject);
begin
  FEditFocused := False;
  PlaceEdit;
  Redraw;
end;

procedure TMaterialEditControl.EditChange(Sender: TObject);
begin
  TextChanged;
end;

procedure TMaterialEditControl.TextChanged;
begin
  PlaceEdit;
  Redraw;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TMaterialEditControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Enabled and FocusAt(X, Y) and FEdit.CanFocus then FEdit.SetFocus;
end;

function TMaterialEditControl.FocusAt(X, Y: Integer): Boolean;
begin
  Result := True;
end;

{ ---- TTextField ---- }

constructor TTextField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  SetBounds(Left, Top, 220, 56);
end;

{ the floating label's height: three quarters of the font's line }
function TTextField.LabelHeight: Integer;
begin
  Result := (FontPixels * 3 div 4) + 4;
  if Result < 8 then Result := 8;
end;

{ the edit in the frame under the floating label's line. A Windows edit paints its ground over the label that lies in
  its place while it does not float: there it has no width until it floats, and still takes the focus }
procedure TTextField.PlaceEdit;
var
  Top0, W: Integer;
begin
  Top0 := LabelHeight div 2;
  W := AreaWidth - 32;
  if (Caption <> '') and not Floating then W := 0;
  PutEdit(16, Top0, AreaHeight, W);
end;

function TTextField.Floating: Boolean;
begin
  Result := EditFocused or (Text <> '');
end;

{ the frame from the floating label's middle down, 4 px corners, 2 px of the primary colour while focused; the label in
  it, or small on the frame's top with the frame cut behind it }
procedure TTextField.Paint;
var
  C: TCanvas;
  Ground, Edge, Ink: TColor;
  Top0, W: Integer;
begin
  C := Canvas;
  UseFont(C);
  Ground := Colors.SurfaceOr(GroundOf(Self));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  Top0 := LabelHeight div 2;
  if not Enabled then
  begin
    Edge := Mix(RoleColor(trOnSurface), Ground, 12);
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
    Box(C, Rect(0, Top0, AreaWidth, AreaHeight), clNone, Edge, 1, 4);
  end
  else if EditFocused then
  begin
    Edge := Colors.AccentOr(trPrimary);
    Ink := Edge;
    Box(C, Rect(1, Top0 + 1, AreaWidth - 1, AreaHeight - 1), clNone, Edge, 2, 4);
  end
  else
  begin
    Edge := RoleColor(trOutline);
    Ink := TextColorOf(trOnSurfaceVariant);
    Box(C, Rect(0, Top0, AreaWidth, AreaHeight), clNone, Edge, 1, 4);
  end;
  if Caption = '' then Exit;
  if Floating then
  begin
    SetFontPoints(C, FontPoints * 3 div 4 + 1);
    W := TextWidthOf(C, Caption);
    C.Brush.Style := bsSolid;
    C.Brush.Color := Ground;
    C.FillRect(Rect(12, 0, 16 + W + 4, Top0 + 3));
    TextAt(C, 16, Top0, Caption, Ink);
  end
  else
    TextAt(C, 16, FromPx(Edit.Top + Edit.Height div 2), Caption, Ink);
end;

{ ---- TSearchBar ---- }

constructor TSearchBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLeadingIcon := miSearch;
  {$IFNDEF ANDROID}
  Edit.ParentColor := False;
  {$ENDIF}
  Edit.OnKeyPress := EditKeyPress;
  SetBounds(Left, Top, 320, 56);
end;

procedure TSearchBar.SetLeadingIcon(Value: TMaterialIcon);
begin
  FLeadingIcon := Value;
  Redraw;
end;

{ the edit between the leading icon's 56 px and the x's 52. On Windows it has no width while the hint shows in its place
  (a Windows edit paints its ground over it); on Android it keeps it - its ground is clear, the hint shows through it, and
  a tap on it gives it the focus as Android's own edit takes it. There the edit's view gets the keyboard's search key
  once it is made }
procedure TSearchBar.PlaceEdit;
var
  W: Integer;
begin
  W := AreaWidth - 56 - 52;
  {$IFNDEF ANDROID}
  if (Text = '') and not EditFocused then W := 0;
  {$ENDIF}
  PutEdit(56, 0, AreaHeight, W);
  {$IFDEF ANDROID}
  if not FKeySet and (Edit.View <> nil) then
  begin
    { EditorInfo.IME_ACTION_SEARCH }
    JTextView(Edit.View).setImeOptions(3);
    JTextView(Edit.View).setOnEditorActionListener(Self);
    FKeySet := True;
  end;
  {$ENDIF}
end;

function TSearchBar.FocusAt(X, Y: Integer): Boolean;
begin
  Result := (X >= 48) and ((Text = '') or (X < AreaWidth - 48));
end;

{ the leading icon's tap: OnLeadingClick; the x's: the query cleared }
procedure TSearchBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  if X < 48 then
  begin
    if Assigned(FOnLeadingClick) then FOnLeadingClick(Self);
  end
  else if (Text <> '') and (X >= AreaWidth - 48) then Text := '';
end;

procedure TSearchBar.Search;
begin
  if Assigned(FOnSearch) then FOnSearch(Self);
end;

procedure TSearchBar.EditKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    Search;
  end;
end;

{$IFDEF ANDROID}
{ the soft keyboard's search key (a keyboard's Enter is the edit's key press, taken there) }
function TSearchBar.onEditorAction(V: JTextView; ActionId: Integer; E: JKeyEvent): Boolean;
begin
  Result := ActionId = 3;
  if Result then Search;
end;
{$ENDIF}

{ the high surface container's pill, the leading icon 16 px in, the hint or the query from 56 px, the x 16 px from the
  right while there is a query }
procedure TSearchBar.Paint;
var
  C: TCanvas;
  Ground, Fill, Ink: TColor;
  Mid: Integer;
begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  Fill := Colors.SurfaceOr(RoleColor(trSurfaceContainerHigh));
  Ink := TextColorOf(trOnSurfaceVariant);
  if not Enabled then
  begin
    Fill := Mix(RoleColor(trOnSurface), Ground, 12);
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
  end;
  {$IFNDEF ANDROID}
  if Edit.Color <> Fill then Edit.Color := Fill;
  {$ENDIF}
  Box(C, Rect(0, 0, AreaWidth, AreaHeight), Fill, clNone, 1, AreaHeight div 2);
  Mid := AreaHeight div 2;
  DrawMaterialIcon(C, FLeadingIcon, 28, Mid, 24, Ink);
  if Text <> '' then DrawMaterialIcon(C, miClose, AreaWidth - 28, Mid, 24, Ink)
  {$IFDEF ANDROID}
  else TextAt(C, 56, Mid, Caption, Ink);
  {$ELSE}
  else if Edit.Width = 0 then TextAt(C, 56, Mid, Caption, Ink);
  {$ENDIF}
end;

{ ---- TCard ---- }

constructor TCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  {$IFNDEF ANDROID}
  ControlStyle := ControlStyle + [csAcceptsControls];
  {$ENDIF}
  Width := 240;
  Height := 140;
end;

procedure TCard.SetKind(Value: TCardKind);
begin
  FKind := Value;
  Redraw;
end;

{ 12 px corners: elevated on the low surface with a shadow, filled on the highest, outlined on the surface }
procedure TCard.Paint;
var
  C: TCanvas;
  Ground: TColor;
  R: TRect;
begin
  C := Canvas;
  Ground := GroundOf(Self);
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  case FKind of
    ckElevated:
      begin
        R := Rect(0, 0, AreaWidth, AreaHeight - 2);
        Shadow(C, R, Ground, 12);
        Box(C, R, Colors.SurfaceOr(RoleColor(trSurfaceContainerLow)), clNone, 1, 12);
      end;
    ckFilled: Box(C, Rect(0, 0, AreaWidth, AreaHeight), Colors.SurfaceOr(RoleColor(trSurfaceContainerHighest)), clNone, 1, 12);
  else
    Box(C, Rect(0, 0, AreaWidth, AreaHeight), Colors.SurfaceOr(RoleColor(trSurface)), RoleColor(trOutlineVariant), 1, 12);
  end;
end;

{ ---- TChip ---- }

constructor TChip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 120;
  Height := 32;
end;

procedure TChip.SetKind(Value: TChipKind);
begin
  FKind := Value;
  Redraw;
end;

procedure TChip.SetChecked(Value: Boolean);
begin
  FChecked := Value;
  Redraw;
end;

function TChip.TakesChecked: Boolean;
begin
  Result := FKind = chFilter;
end;

function TChip.GetCheckedState: Boolean;
begin
  Result := FChecked;
end;

procedure TChip.SetCheckedState(Value: Boolean);
begin
  Checked := Value;
end;

procedure TChip.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Redraw;
end;

procedure TChip.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDownX := X;
end;

{ a tap: an input chip's x removes it (OnRemove), a filter chip turns; then OnClick }
procedure TChip.Click;
begin
  if (FKind = chInput) and (FDownX >= AreaWidth - 30) then
  begin
    if Assigned(FOnRemove) then FOnRemove(Self);
    Exit;
  end;
  if FKind = chFilter then Checked := not Checked;
  inherited Click;
end;

procedure TChip.Paint;
var
  C: TCanvas;
  T: Integer;
begin
  C := Canvas;
  UseFont(C);
  T := (AreaHeight - 32) div 2;
  if T < 0 then T := 0;
  DrawChip(C, Rect(0, T, AreaWidth, T + 32), Caption, FKind, FChecked, FIcon, Enabled, GroundOf(Self), Colors, Font);
end;

{ ---- TMaterialChoice ---- }

function TMaterialChoice.GetChecked(Index: Integer): Boolean;
begin
  Result := (Index >= 0) and (Index < Length(FChecks)) and FChecks[Index];
end;

{ an index past the checks' end - set from the form's file before the items - makes room for it }
procedure TMaterialChoice.SetChecked(Index: Integer; Value: Boolean);
var
  I: Integer;
begin
  if Index < 0 then Exit;
  if Index >= Length(FChecks) then SetLength(FChecks, Index + 1);
  if Value and not FMultiSelect then
    for I := 0 to Length(FChecks) - 1 do FChecks[I] := False;
  FChecks[Index] := Value;
  Redraw;
end;

{ the first item checked (-1: none) }
function TMaterialChoice.GetItemIndex: Integer;
var
  I, N: Integer;
begin
  Result := -1;
  N := Length(FChecks);
  if N > ItemCount then N := ItemCount;
  for I := 0 to N - 1 do
    if FChecks[I] then
    begin
      Result := I;
      Exit;
    end;
end;

procedure TMaterialChoice.SetItemIndex(Value: Integer);
var
  I: Integer;
begin
  for I := 0 to Length(FChecks) - 1 do FChecks[I] := False;
  if Value >= 0 then SetChecked(Value, True) else Redraw;
end;

procedure TMaterialChoice.ItemsChanged(Sender: TObject);
begin
  Redraw;
end;

procedure TMaterialChoice.Toggle(Index: Integer);
begin
  SetChecked(Index, not GetChecked(Index) or not FMultiSelect);
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ ---- TChipGroup ---- }

constructor TChipGroup.Create(AOwner: TComponent);
var
  L: TStringList;
begin
  inherited Create(AOwner);
  L := TStringList.Create;
  L.OnChange := ItemsChanged;
  FItems := L;
  Width := 280;
  Height := 80;
end;

destructor TChipGroup.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TChipGroup.SetItems(Value: TStrings);
begin
  FItems.Assign(Value);
end;

function TChipGroup.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

{ the chips in rows from the left, 8 px apart, a row 40 px below the last }
procedure TChipGroup.Paint;
var
  C: TCanvas;
  I, X, Y, W: Integer;
  Ground: TColor;
begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  SetLength(FRects, FItems.Count);
  X := 0;
  Y := 0;
  for I := 0 to FItems.Count - 1 do
  begin
    W := ChipWidth(C, FItems[I], chFilter, GetChecked(I), miNone);
    if (X > 0) and (X + W > AreaWidth) then
    begin
      X := 0;
      Inc(Y, 40);
    end;
    FRects[I] := Rect(X, Y, X + W, Y + 32);
    DrawChip(C, FRects[I], FItems[I], chFilter, GetChecked(I), miNone, Enabled, Ground, Colors, Font);
    Inc(X, W + 8);
  end;
end;

procedure TChipGroup.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  for I := 0 to Length(FRects) - 1 do
    if (X >= FRects[I].Left) and (X < FRects[I].Right) and (Y >= FRects[I].Top) and (Y < FRects[I].Bottom) then
    begin
      Toggle(I);
      Exit;
    end;
end;

{ ---- TFloatingActionButton ---- }

constructor TFloatingActionButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FIcon := miAdd;
  FImageIndex := -1;
  Width := 56;
  Height := 56;
end;

procedure TFloatingActionButton.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Redraw;
end;

procedure TFloatingActionButton.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

procedure TFloatingActionButton.SetImageIndex(Value: Integer);
begin
  FImageIndex := Value;
  Redraw;
end;

function TFloatingActionButton.TakesImageIndex: Boolean;
begin
  Result := True;
end;

function TFloatingActionButton.GetImageIndexState: Integer;
begin
  Result := FImageIndex;
end;

procedure TFloatingActionButton.SetImageIndexState(Value: Integer);
begin
  ImageIndex := Value;
end;

{$IFNDEF ANDROID}
procedure TFloatingActionButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the primary container's square with corners of 16 px at 56 (in proportion to its size), a shadow under it; the
  icon in the middle, or at the left of the caption }
procedure TFloatingActionButton.Paint;
var
  C: TCanvas;
  Ground, Fill, Ink: TColor;
  R: TRect;
  Radius, S, IconX, Mid: Integer;
begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  S := AreaHeight;
  if AreaWidth < S then S := AreaWidth;
  Radius := S * 16 div 56;
  R := Rect(0, 0, AreaWidth, AreaHeight - 2);
  Fill := Colors.SurfaceOr(Colors.Container(trPrimaryContainer, Ground));
  Ink := Colors.OnContainer(trOnPrimaryContainer);
  if not Enabled then
  begin
    Fill := Mix(RoleColor(trOnSurface), Ground, 12);
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
  end
  else Shadow(C, R, Ground, Radius);
  Box(C, R, Fill, clNone, 1, Radius);
  Mid := (R.Top + R.Bottom) div 2;
  if Caption = '' then
    DrawItemPicture(C, FImages, FImageIndex, FIcon, AreaWidth div 2, Mid, Ink, Enabled)
  else
  begin
    IconX := 16 + 12;
    DrawItemPicture(C, FImages, FImageIndex, FIcon, IconX, Mid, Ink, Enabled);
    TextAt(C, IconX + 12 + 8, Mid, Caption, Ink);
  end;
end;

{ ---- TCircularProgress ---- }

constructor TCircularProgress.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMax := 100;
  Width := 48;
  Height := 48;
end;

procedure TCircularProgress.SetPosition(Value: Integer);
begin
  if Value < 0 then Value := 0;
  if Value > FMax then Value := FMax;
  FPosition := Value;
  Redraw;
end;

procedure TCircularProgress.SetMax(Value: Integer);
begin
  if Value < 1 then Value := 1;
  FMax := Value;
  Redraw;
end;

procedure TCircularProgress.SetIndeterminate(Value: Boolean);
begin
  FIndeterminate := Value;
  if Value and (FTimer = nil) and not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(Self);
    FTimer.Interval := 40;
    FTimer.OnTimer := Tick;
  end;
  if FTimer <> nil then FTimer.Enabled := Value;
  Redraw;
end;

procedure TCircularProgress.Tick(Sender: TObject);
begin
  FTurn := (FTurn + 12) mod 360;
  Redraw;
end;

{ a ring 4 px wide in the faint colour, the arc of the position in the primary colour from 12 o'clock clockwise; turning,
  a quarter of it at the angle of the turn }
procedure TCircularProgress.Paint;
var
  C: TCanvas;
  Ground, Active: TColor;
  L, T, S, Mid, Rx, Sweep, Start: Integer;
  A0, A1: Double;
begin
  C := Canvas;
  Ground := GroundOf(Self);
  S := AreaWidth;
  if AreaHeight < S then S := AreaHeight;
  L := (AreaWidth - S) div 2 + 2;
  T := (AreaHeight - S) div 2 + 2;
  S := S - 4;
  Mid := S div 2;
  Rx := Mid;
  Active := Colors.AccentOr(trPrimary);
  if not Enabled then Active := Mix(RoleColor(trOnSurface), Ground, 38);
  C.Brush.Style := bsClear;
  C.Pen.Style := OutlinePen;
  C.Pen.Width := 4;
  C.Pen.Color := Mix(Active, Ground, 24);
  if not FIndeterminate then C.Ellipse(L, T, L + S, T + S);
  if FIndeterminate then
  begin
    Sweep := 270;
    Start := FTurn;
  end
  else
  begin
    Sweep := 360 * FPosition div FMax;
    Start := 0;
  end;
  if Sweep <= 0 then Exit;
  C.Pen.Color := Active;
  if Sweep >= 360 then
  begin
    C.Ellipse(L, T, L + S, T + S);
    Exit;
  end;
  { Arc runs counter-clockwise from its first point to its second: from the end of the sweep back to its start, both
    measured clockwise from 12 o'clock }
  A0 := (Start + Sweep) * Pi / 180;
  A1 := Start * Pi / 180;
  C.Arc(L, T, L + S, T + S, L + Mid + Round(Rx * Sin(A0)), T + Mid - Round(Rx * Cos(A0)),
    L + Mid + Round(Rx * Sin(A1)), T + Mid - Round(Rx * Cos(A1)));
end;

{ ---- TNavigationItem, TNavigationItems ---- }

constructor TNavigationItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FImageIndex := -1;
  FBadge := -1;
end;

procedure TNavigationItem.SetBadge(Value: Integer);
begin
  FBadge := Value;
  Changed(False);
end;

procedure TNavigationItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TNavigationItem.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Changed(False);
end;

procedure TNavigationItem.SetImageIndex(Value: Integer);
begin
  FImageIndex := Value;
  Changed(False);
end;

constructor TNavigationItems.Create(AOwner: TPersistent);
begin
  CreateOf(AOwner, TNavigationItem);
end;

constructor TNavigationItems.CreateOf(AOwner: TPersistent; ItemClass: TCollectionItemClass);
begin
  inherited Create(ItemClass);
  FOwner := AOwner;
end;

function TNavigationItems.GetItem(Index: Integer): TNavigationItem;
begin
  Result := TNavigationItem(inherited GetItem(Index));
end;

function TNavigationItems.Add: TNavigationItem;
begin
  Result := TNavigationItem(inherited Add);
end;

procedure TNavigationItems.Update(Item: TCollectionItem);
begin
  if FOwner is TControl then TControl(FOwner).Invalidate;
end;

{$IFNDEF ANDROID}
function TNavigationItems.GetOwner: TPersistent;
begin
  Result := FOwner;
end;
{$ENDIF}

{ ---- TMaterialPager ---- }

procedure TMaterialPager.SetIndex(Value: Integer);
begin
  FIndex := Value;
  if (FPageControl <> nil) and (Value >= 0) and (Value < FPageControl.PageCount) then
    FPageControl.ActivePageIndex := Value;
  Redraw;
end;

procedure TMaterialPager.SetPageControl(Value: TPageControl);
begin
  FPageControl := Value;
  Follow(Self, Value);
end;

{$IFNDEF ANDROID}
procedure TMaterialPager.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FPageControl) then FPageControl := nil;
end;
{$ENDIF}

{ the column under X: its item chosen }
procedure TMaterialPager.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled or (ItemCount = 0) or (AreaWidth <= 0) then Exit;
  I := X * ItemCount div AreaWidth;
  if (I < 0) or (I >= ItemCount) or (I = FIndex) then Exit;
  SetIndex(I);
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ ---- TBottomNavigation ---- }

constructor TBottomNavigation.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TNavigationItems.Create(Self);
  Align := alBottom;
  Height := 80;
  Width := 360;
end;

destructor TBottomNavigation.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TBottomNavigation.SetItems(Value: TNavigationItems);
begin
  FItems.Assign(Value);
end;

procedure TBottomNavigation.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

function TBottomNavigation.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

{$IFNDEF ANDROID}
procedure TBottomNavigation.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the surface container's colour; the items in equal columns, the chosen one's icon on a 64 x 32 pill of the secondary
  container's colour, the texts under the icons }
procedure TBottomNavigation.Paint;
var
  C: TCanvas;
  I, W, X: Integer;
  Ink, Fill: TColor;
  It: TNavigationItem;
begin
  C := Canvas;
  UseFont(C);
  Fill := Colors.SurfaceOr(RoleColor(trSurfaceContainer));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Fill;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  if FItems.Count = 0 then Exit;
  W := AreaWidth div FItems.Count;
  for I := 0 to FItems.Count - 1 do
  begin
    It := FItems[I];
    X := I * W + W div 2;
    if I = FIndex then
    begin
      Box(C, Rect(X - 32, 12, X + 32, 44), Colors.Container(trSecondaryContainer, Fill), clNone, 1, 16);
      Ink := Colors.OnContainer(trOnSecondaryContainer);
    end
    else Ink := TextColorOf(trOnSurfaceVariant);
    DrawItemPicture(C, FImages, It.ImageIndex, It.Icon, X, 28, Ink, Enabled);
    DrawIconBadge(C, X, 28, It.Badge);
    if I = FIndex then Ink := TextColorOf(trOnSurface);
    TextCentred(C, X, 60, It.Caption, Ink);
  end;
end;


{ ---- TTabBar ---- }

constructor TTabBar.Create(AOwner: TComponent);
var
  L: TStringList;
begin
  inherited Create(AOwner);
  L := TStringList.Create;
  L.OnChange := TabsChanged;
  FTabs := L;
  Width := 360;
  Height := 48;
end;

destructor TTabBar.Destroy;
begin
  FTabs.Free;
  inherited Destroy;
end;

procedure TTabBar.SetTabs(Value: TStrings);
begin
  FTabs.Assign(Value);
end;

procedure TTabBar.TabsChanged(Sender: TObject);
begin
  Redraw;
end;

function TTabBar.ItemCount: Integer;
begin
  Result := FTabs.Count;
end;

{ the tabs' texts in equal columns, the chosen one's in the primary colour over a 3 px indicator as wide as its text;
  a line of the outline variant along the bottom }
procedure TTabBar.Paint;
var
  C: TCanvas;
  I, W, X, TW: Integer;
  Ink, Fill: TColor;
begin
  C := Canvas;
  UseFont(C);
  Fill := Colors.SurfaceOr(RoleColor(trSurface));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Fill;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  C.Brush.Color := RoleColor(trOutlineVariant);
  C.FillRect(Rect(0, AreaHeight - 1, AreaWidth, AreaHeight));
  if FTabs.Count = 0 then Exit;
  W := AreaWidth div FTabs.Count;
  for I := 0 to FTabs.Count - 1 do
  begin
    X := I * W + W div 2;
    if I = FIndex then Ink := Colors.AccentOr(trPrimary) else Ink := TextColorOf(trOnSurfaceVariant);
    if not Enabled then Ink := Mix(RoleColor(trOnSurface), Fill, 38);
    TextCentred(C, X, AreaHeight div 2, FTabs[I], Ink);
    if I = FIndex then
    begin
      TW := TextWidthOf(C, FTabs[I]);
      Box(C, Rect(X - TW div 2, AreaHeight - 3, X + TW div 2, AreaHeight + 3), Ink, clNone, 1, 3);
    end;
  end;
end;

{ ---- TSegmentedButton ---- }

constructor TSegmentedButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TNavigationItems.Create(Self);
  Width := 320;
  Height := 40;
end;

destructor TSegmentedButton.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TSegmentedButton.SetItems(Value: TNavigationItems);
begin
  FItems.Assign(Value);
end;

procedure TSegmentedButton.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

function TSegmentedButton.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

{$IFNDEF ANDROID}
procedure TSegmentedButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

procedure TSegmentedButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled or (FItems.Count = 0) or (AreaWidth <= 0) then Exit;
  I := X * FItems.Count div AreaWidth;
  if (I >= 0) and (I < FItems.Count) then Toggle(I);
end;

{ the segments in equal columns inside the outline's pill, split by its lines; a checked one filled with the secondary
  container's colour - the ends' fills round: the first's reaches into the second, which covers it, the last's into the
  one before, mended with that one's fill -, a check mark in place of its icon, the icon (18 px) and the text centred
  together }
procedure TSegmentedButton.Paint;
var
  C: TCanvas;
  Ground, Fill, Edge, Ink: TColor;
  I, N, W, X, R, Mid, TW, Left0: Integer;
  It: TNavigationItem;
  Pic: Boolean;

  function SegmentFill(K: Integer): TColor;
  begin
    if GetChecked(K) and Enabled then Result := Colors.Container(trSecondaryContainer, Ground)
    else if GetChecked(K) then Result := Mix(RoleColor(trOnSurface), Ground, 12)
    else Result := Colors.SurfaceOr(Ground);
  end;

  procedure FillSegment(K: Integer);
  var
    X0, X1: Integer;
  begin
    Fill := SegmentFill(K);
    X0 := K * W;
    if K = N - 1 then X1 := AreaWidth else X1 := X0 + W;
    if N = 1 then Box(C, Rect(0, 0, AreaWidth, AreaHeight), Fill, clNone, 1, R)
    else if K = 0 then Box(C, Rect(0, 0, X1 + R, AreaHeight), Fill, clNone, 1, R)
    else if K = N - 1 then
    begin
      Box(C, Rect(X0 - R, 0, X1, AreaHeight), Fill, clNone, 1, R);
      C.Brush.Style := bsSolid;
      C.Brush.Color := SegmentFill(K - 1);
      C.FillRect(Rect(X0 - R, 0, X0, AreaHeight));
    end
    else
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := Fill;
      C.FillRect(Rect(X0, 0, X1, AreaHeight));
    end;
  end;

begin
  C := Canvas;
  UseFont(C);
  Ground := GroundOf(Self);
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  N := FItems.Count;
  R := AreaHeight div 2;
  if Enabled then Edge := RoleColor(trOutline) else Edge := Mix(RoleColor(trOnSurface), Ground, 12);
  if N > 0 then
  begin
    W := AreaWidth div N;
    for I := 0 to N - 1 do FillSegment(I);
  end;
  Box(C, Rect(0, 0, AreaWidth, AreaHeight), clNone, Edge, 1, R);
  if N = 0 then Exit;
  Mid := AreaHeight div 2;
  for I := 0 to N - 1 do
  begin
    It := FItems[I];
    X := I * W;
    if I > 0 then
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := Edge;
      C.FillRect(Rect(X, 0, X + 1, AreaHeight));
    end;
    if not Enabled then Ink := Mix(RoleColor(trOnSurface), Ground, 38)
    else if GetChecked(I) then Ink := Colors.OnContainer(trOnSecondaryContainer)
    else Ink := TextColorOf(trOnSurface);
    Pic := GetChecked(I) or (It.Icon <> miNone) or ((FImages <> nil) and (It.ImageIndex >= 0));
    TW := TextWidthOf(C, It.Caption);
    if Pic and (It.Caption <> '') then Left0 := X + (W - 18 - 8 - TW) div 2
    else if Pic then Left0 := X + (W - 18) div 2
    else Left0 := X + (W - TW) div 2;
    if GetChecked(I) then DrawMaterialIcon(C, miCheck, Left0 + 9, Mid, 18, Ink)
    else if Pic then DrawItemPicture(C, FImages, It.ImageIndex, It.Icon, Left0 + 9, Mid, Ink, Enabled);
    if Pic then Inc(Left0, 18 + 8);
    PlaceText(C, Left0, Mid, It.Caption, Ink, True);
  end;
end;

{ ---- TMaterialListItem, TMaterialListItems ---- }

procedure TMaterialListItem.SetText(const Value: string);
begin
  FText := Value;
  Changed(False);
end;

procedure TMaterialListItem.SetTrailing(const Value: string);
begin
  FTrailing := Value;
  Changed(False);
end;

constructor TMaterialListItems.Create(AOwner: TPersistent);
begin
  CreateOf(AOwner, TMaterialListItem);
end;

function TMaterialListItems.GetItem(Index: Integer): TMaterialListItem;
begin
  Result := TMaterialListItem(inherited GetItem(Index));
end;

function TMaterialListItems.Add: TMaterialListItem;
begin
  Result := TMaterialListItem(inherited Add);
end;

{ ---- TMaterialList ---- }

constructor TMaterialList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TMaterialListItems.Create(Self);
  FItemIndex := -1;
  Width := 320;
  Height := 240;
end;

destructor TMaterialList.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TMaterialList.SetItems(Value: TMaterialListItems);
begin
  FItems.Assign(Value);
end;

procedure TMaterialList.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

{$IFNDEF ANDROID}
procedure TMaterialList.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

procedure TMaterialList.SetItemIndex(Value: Integer);
begin
  FItemIndex := Value;
  Redraw;
end;

procedure TMaterialList.SetDividers(Value: Boolean);
begin
  FDividers := Value;
  Redraw;
end;

{ Value kept between the top and the last row's bottom at the control's bottom }
procedure TMaterialList.SetTopY(Value: Integer);
var
  Most: Integer;
begin
  Most := ContentHeight - AreaHeight;
  if Value > Most then Value := Most;
  if Value < 0 then Value := 0;
  if Value = FTopY then Exit;
  FTopY := Value;
  Redraw;
end;

function TMaterialList.RowHeight(Index: Integer): Integer;
begin
  if FItems[Index].Text = '' then Result := 56 else Result := 72;
end;

function TMaterialList.ContentHeight: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FItems.Count - 1 do Inc(Result, RowHeight(I));
end;

function TMaterialList.ItemAt(Y: Integer): Integer;
var
  I, Top0: Integer;
begin
  Result := -1;
  Top0 := -FTopY;
  for I := 0 to FItems.Count - 1 do
  begin
    if (Y >= Top0) and (Y < Top0 + RowHeight(I)) then
    begin
      Result := I;
      Exit;
    end;
    Inc(Top0, RowHeight(I));
  end;
end;

procedure TMaterialList.ScrollTo(Index: Integer);
var
  I, Top0: Integer;
begin
  if (Index < 0) or (Index >= FItems.Count) then Exit;
  Top0 := 0;
  for I := 0 to Index - 1 do Inc(Top0, RowHeight(I));
  if Top0 < FTopY then SetTopY(Top0)
  else if Top0 + RowHeight(Index) > FTopY + AreaHeight then SetTopY(Top0 + RowHeight(Index) - AreaHeight);
end;

function TMaterialList.HasPictures: Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to FItems.Count - 1 do
    if (FItems[I].Icon <> miNone) or ((FImages <> nil) and (FItems[I].ImageIndex >= 0)) then Exit;
  Result := False;
end;

procedure TMaterialList.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDownY := Y;
  FDownTop := FTopY;
  FDragging := False;
end;

{ a move of 8 px or more scrolls the rows with the finger: no tap then }
procedure TMaterialList.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if not (ssLeft in Shift) then Exit;
  if not FDragging and (Abs(Y - FDownY) >= 8) then FDragging := True;
  if FDragging then SetTopY(FDownTop - (Y - FDownY));
end;

procedure TMaterialList.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FDragging or not Enabled then
  begin
    FDragging := False;
    Exit;
  end;
  I := ItemAt(Y);
  if I < 0 then Exit;
  SetItemIndex(I);
  if Assigned(FOnItemClick) then FOnItemClick(Self, I);
end;

{ the rows from the scroll's top: the chosen one on the secondary container's colour, the picture's 24 px centred 28 px
  in, the headline from 16 px (56 with pictures) - alone in its middle, else 10 px above it with the supporting text
  10 px below -, the trailing text or badge 16 px from the right, the dividers from the texts' left edge }
procedure TMaterialList.Paint;
var
  C: TCanvas;
  Ground, Row, Ink, Sub: TColor;
  I, Y, H, TX, Mid, TW: Integer;
  It: TMaterialListItem;
  S: TPoint;
begin
  C := Canvas;
  UseFont(C);
  Ground := Colors.SurfaceOr(GroundOf(Self));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  if HasPictures then TX := 56 else TX := 16;
  Y := -FTopY;
  for I := 0 to FItems.Count - 1 do
  begin
    H := RowHeight(I);
    if (Y + H > 0) and (Y < AreaHeight) then
    begin
      It := FItems[I];
      Mid := Y + H div 2;
      Row := Ground;
      Ink := TextColorOf(trOnSurface);
      Sub := TextColorOf(trOnSurfaceVariant);
      if I = FItemIndex then
      begin
        Row := Colors.Container(trSecondaryContainer, Ground);
        C.Brush.Style := bsSolid;
        C.Brush.Color := Row;
        C.FillRect(Rect(0, Y, AreaWidth, Y + H));
        Ink := Colors.OnContainer(trOnSecondaryContainer);
        Sub := Ink;
      end;
      if not Enabled then
      begin
        Ink := Mix(RoleColor(trOnSurface), Row, 38);
        Sub := Ink;
      end;
      DrawItemPicture(C, FImages, It.ImageIndex, It.Icon, 28, Mid, Sub, Enabled);
      if It.Text = '' then TextAt(C, TX, Mid, It.Caption, Ink)
      else
      begin
        TextAt(C, TX, Mid - 10, It.Caption, Ink);
        TextAt(C, TX, Mid + 10, It.Text, Sub);
      end;
      if It.Trailing <> '' then
      begin
        TW := TextWidthOf(C, It.Trailing);
        TextAt(C, AreaWidth - 16 - TW, Mid, It.Trailing, Sub);
      end
      else if It.Badge >= 0 then
      begin
        S := BadgeSize(C, It.Badge);
        DrawBadge(C, Rect(AreaWidth - 16 - S.X, Mid - S.Y div 2, AreaWidth - 16, Mid - S.Y div 2 + S.Y), It.Badge);
        UseFont(C);
      end;
      if FDividers and (I < FItems.Count - 1) then
      begin
        C.Brush.Style := bsSolid;
        C.Brush.Color := RoleColor(trOutlineVariant);
        C.FillRect(Rect(TX, Y + H - 1, AreaWidth, Y + H));
      end;
    end;
    Inc(Y, H);
  end;
end;

{ ---- TBadge ---- }

constructor TBadge.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 24;
  Height := 16;
end;

procedure TBadge.SetValue(Value: Integer);
begin
  FValue := Value;
  Redraw;
end;

{$IFDEF ANDROID}
{ over Android's widgets, whose elevation would put them above it }
procedure TBadge.UpdateView;
begin
  inherited UpdateView;
  RaiseView(Self, 8);
end;
{$ENDIF}

procedure TBadge.Paint;
var
  C: TCanvas;
  S: TPoint;
  X, Y: Integer;
begin
  C := Canvas;
  UseFont(C);
  {$IFNDEF ANDROID}
  { a window is not seen through: its parent's ground around the badge }
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  {$ENDIF}
  S := BadgeSize(C, FValue);
  X := (AreaWidth - S.X) div 2;
  Y := (AreaHeight - S.Y) div 2;
  DrawBadge(C, Rect(X, Y, X + S.X, Y + S.Y), FValue);
end;


{ ---- TSnackbar ---- }

{ the inverse surface's bar inside 8 px of margin, 4 px corners, the text in its colour, the action at the right in the
  inverse primary }
procedure TSnackbarView.Paint;
var
  C: TCanvas;
  R: TRect;
  Mid, W: Integer;
begin
  C := Canvas;
  UseFont(C);
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  R := Rect(8, 8, AreaWidth - 8, AreaHeight - 8);
  Box(C, R, FBar.Colors.SurfaceOr(RoleColor(trInverseSurface)), clNone, 1, 4);
  Mid := (R.Top + R.Bottom) div 2;
  TextAt(C, R.Left + 16, Mid, FBar.FText, TextColorOf(trInverseOnSurface));
  FActionLeft := R.Right;
  if FBar.FActionCaption = '' then Exit;
  W := TextWidthOf(C, FBar.FActionCaption);
  FActionLeft := R.Right - 16 - W;
  TextAt(C, FActionLeft, Mid, FBar.FActionCaption, FBar.Colors.AccentOr(trInversePrimary));
end;

procedure TSnackbarView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (FBar.FActionCaption <> '') and (X >= FActionLeft - 16) then FBar.DoAction;
end;

constructor TSnackbar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDuration := 4000;
end;

destructor TSnackbar.Destroy;
begin
  Hide;
  inherited Destroy;
end;

procedure TSnackbar.ShowText(const AText: string);
begin
  FText := AText;
  Show;
end;

{ the bar aligned to the bottom of the form that owns the snackbar - on Android it stays at the window's bottom while
  the form scrolls -, gone after Duration }
procedure TSnackbar.Show;
begin
  if not (Owner is TWinControl) then Exit;
  if FView = nil then
  begin
    FView := TSnackbarView.Create(Self);
    FView.FBar := Self;
    FView.Height := ToPixels(TWinControl(Owner), 64);
    { the parent first: a control is placed by its Align when that is set with a parent }
    FView.Parent := TWinControl(Owner);
    FView.Align := alBottom;
    RaiseView(FView, 12);
  end;
  FView.Invalidate;
  {$IFNDEF ANDROID}
  FView.BringToFront;
  {$ENDIF}
  if FTimer = nil then
  begin
    FTimer := TTimer.Create(Self);
    FTimer.OnTimer := Expired;
  end;
  FTimer.Enabled := False;
  FTimer.Interval := FDuration;
  FTimer.Enabled := FDuration > 0;
end;

procedure TSnackbar.Hide;
begin
  if FTimer <> nil then FTimer.Enabled := False;
  if FView = nil then Exit;
  FView.Parent := nil;
  FView.Free;
  FView := nil;
end;

procedure TSnackbar.Expired(Sender: TObject);
begin
  Hide;
end;

procedure TSnackbar.DoAction;
begin
  Hide;
  if Assigned(FOnAction) then FOnAction(Self);
end;

function TSnackbar.Showing: Boolean;
begin
  Result := FView <> nil;
end;

{ ---- TSheetMotion, TSheetPart, TSheetScrim ---- }

var
  { the open sheets' motions, the newest last: Back closes the last one of the form shown }
  OpenSheets: TList;

{$IFDEF ANDROID}
{ Forms' BackHook: the newest open sheet of F - a drawer, a bottom sheet - closed }
function SheetBack(F: TCustomForm): Boolean;
var
  I: Integer;
  M: TSheetMotion;
begin
  Result := False;
  if OpenSheets = nil then Exit;
  for I := OpenSheets.Count - 1 downto 0 do
  begin
    M := TSheetMotion(OpenSheets[I]);
    if TObject(M.FForm) = TObject(F) then
    begin
      if Assigned(M.FOnShut) then M.FOnShut(M);
      Result := True;
      Exit;
    end;
  end;
end;
{$ENDIF}

constructor TSheetMotion.Create(AOwner: TComponent; Sign: Integer; OnPlace, OnShut: TNotifyEvent);
begin
  inherited Create;
  FOwner := AOwner;
  FSign := Sign;
  FOnPlace := OnPlace;
  FOnShut := OnShut;
  {$IFDEF ANDROID}
  if not Assigned(BackHook) then BackHook := SheetBack;
  {$ENDIF}
end;

destructor TSheetMotion.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TSheetMotion.Open(Form: TWinControl; Extent, Z: Integer);
begin
  FForm := Form;
  FExtent := Extent;
  FTravel := 0;
  FDragged := False;
  {$IFDEF ANDROID}
  if FScrim = nil then
  begin
    FScrim := TSheetScrim.Create(FOwner);
    FScrim.FMotion := Self;
    FScrim.SetBounds(0, 0, Form.ClientW, Form.ClientH);
    FScrim.Parent := Form;
    RaiseView(FScrim, Z);
  end;
  {$ENDIF}
  if OpenSheets = nil then OpenSheets := TList.Create;
  if OpenSheets.IndexOf(Self) < 0 then OpenSheets.Add(Self);
end;

procedure TSheetMotion.Close;
begin
  if OpenSheets <> nil then OpenSheets.Remove(Self);
  FTravel := 0;
  FDragged := False;
  if FScrim <> nil then
  begin
    FScrim.Parent := nil;
    FScrim.Free;
    FScrim := nil;
  end;
  FForm := nil;
end;

function TSheetMotion.IsOpen: Boolean;
begin
  Result := FForm <> nil;
end;

{ Value kept between open and shut; the scrim as dim as the sheet is out; the sheet placed }
procedure TSheetMotion.SetTravel(Value: Integer);
begin
  if Value < 0 then Value := 0;
  if Value > FExtent then Value := FExtent;
  FTravel := Value;
  {$IFDEF ANDROID}
  if (FScrim <> nil) and (FScrim.View <> nil) and (FExtent > 0) then
    FScrim.View.setBackgroundColor(($52 * (FExtent - Value) div FExtent) shl 24);
  {$ENDIF}
  if Assigned(FOnPlace) then FOnPlace(Self);
end;

procedure TSheetMotion.Start(Pos: Integer);
begin
  FBase := FTravel;
  FStart := Pos;
  FPos := Pos;
  FDragged := False;
  FVelocity := 0;
  FTime := Now;
end;

procedure TSheetMotion.Move(Pos: Integer);
var
  Ms: Double;
begin
  { a touch moves the sheet once it has moved 8 pixels: less is a tap }
  if not FDragged and (Abs(Pos - FStart) < 8) then Exit;
  FDragged := True;
  Ms := (Now - FTime) * 86400000;
  if Ms > 0 then FVelocity := FSign * (Pos - FPos) / Ms;
  FPos := Pos;
  FTime := Now;
  SetTravel(FBase + FSign * (Pos - FStart));
end;

{ let go: flung (a third of a pixel a millisecond or more) the way it went, else shut past half its extent, open short
  of it }
function TSheetMotion.Finish: Boolean;
begin
  Result := FDragged;
  FDragged := False;
  if not Result or not IsOpen then Exit;
  if (FVelocity > 0.3) or ((FVelocity >= -0.3) and (FTravel > FExtent div 2)) then
  begin
    if Assigned(FOnShut) then FOnShut(Self);
  end
  else SetTravel(0);
end;

{ along the axis from C's place in the form; on Android a moved view is drawn shifted by Travel (its translation), its
  touches in the shifted place }
function TSheetMotion.FormPos(C: TControl; X, Y: Integer; Moved: Boolean): Integer;
begin
  if FSign < 0 then Result := ToPixels(C, X) + C.Left else Result := ToPixels(C, Y) + C.Top;
  {$IFDEF ANDROID}
  if Moved then Inc(Result, FSign * FTravel);
  {$ENDIF}
end;

function TSheetPart.Moved: Boolean;
begin
  Result := False;
end;

procedure TSheetPart.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FMotion.Start(FMotion.FormPos(Self, X, Y, Moved));
end;

procedure TSheetPart.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if ssLeft in Shift then FMotion.Move(FMotion.FormPos(Self, X, Y, Moved));
end;

procedure TSheetPart.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if not FMotion.Finish then Tapped(X, Y);
end;

procedure TSheetScrim.Tapped(X, Y: Integer);
begin
  if Assigned(FMotion.FOnShut) then FMotion.FOnShut(FMotion);
end;

{$IFDEF ANDROID}
{ Material's scrim: the form under it dimmed by a black of 32 % }
procedure TSheetScrim.UpdateView;
begin
  inherited UpdateView;
  if View <> nil then View.setBackgroundColor($52000000);
end;
{$ENDIF}

{ ---- the top app bar's and the drawer's hooks into Forms and System ---- }

{$IFDEF ANDROID}
const
  { the actions' item ids in the options menu: ActionIds + the action's index }
  ActionIds = $7D000000;

type
  { an app bar's icon: a TMaterialIcon or an image of the bar's Images, in Accent, Size pixels square; its Badge (-1:
    none) at its top right }
  TAppBarIcon = class(TMarkDrawable)
  public
    Icon: TMaterialIcon;
    Images: TCustomImageList;
    ImageIndex, Badge: Integer;
    procedure draw(Canvas: JCanvas); override;
  end;

  { the options menu's items of the shown form's app bar, after a main menu's (System's AppBarMenuHook) }
  TAppBarMenu = class(TOptionsMenuHook)
  public
    Added: Integer;           // the actions put into the menu last time, taken out first
    function Prepare(Menu: JObject): Boolean; override;
    function Chosen(Item: JObject): Boolean; override;
  end;


procedure TAppBarIcon.draw(Canvas: JCanvas);
var
  R: JRect;
  C: TCanvas;
begin
  R := getBounds;
  C := TCanvas.Create;
  try
    Canvas.save;
    Canvas.translate(R.left, R.top);
    C.BeginPaint(Canvas, (R.right - R.left) / 24, 24, 24);
    DrawItemPicture(C, Images, ImageIndex, Icon, 12, 12, ArgbToColor(Accent), True);
    { a number's pill inside the icon's square, at its top right: the drawable draws nothing outside its bounds }
    if Badge = 0 then DrawIconBadge(C, 12, 12, 0)
    else if Badge > 0 then DrawBadge(C, Rect(24 - BadgeSize(C, Badge).X, 0, 24, 16), Badge);
    C.EndPaint;
    Canvas.restore;
  finally
    C.Free;
  end;
end;

{ F's app bar: the first made with F as its owner }
function FindAppBar(F: TObject): TAppBar;
begin
  Result := TAppBar(FindMaterial(F, TAppBar));
end;


var
  { a touch at the left edge of the shown form, whose drawer it may pull out: the drawer (nil: none), whether the
    touch has moved it, where it began }
  EdgeDrawer: TNavigationDrawer;
  EdgeTaken: Boolean;
  EdgeX, EdgeY: Integer;

{ System's TouchEventHook: a touch that begins within 20 dp of the shown form's left edge and moves right more than it
  moves down pulls its drawer out (SwipeOpen) - the views that had the touch get it cancelled -, the drawer then
  following it until it is let go }
function EdgeTouch(E: JObject): Boolean;
var
  M: JMotionEvent;
  F: TCustomForm;
  Loc: TIntegerDynArray;
  X, Y: Integer;
begin
  Result := False;
  M := JMotionEvent(E);
  F := AppBarForm;
  if M.getActionMasked = 0 then
  begin
    EdgeDrawer := nil;
    EdgeTaken := False;
    if (F = nil) or (F.View = nil) then Exit;
    EdgeDrawer := TNavigationDrawer(FindMaterial(F, TNavigationDrawer));
    if (EdgeDrawer = nil) or not EdgeDrawer.FSwipeOpen or EdgeDrawer.Opened then
    begin
      EdgeDrawer := nil;
      Exit;
    end;
  end;
  if (EdgeDrawer = nil) or (F = nil) or (F.View = nil) then Exit;
  SetLength(Loc, 2);
  F.View.getLocationOnScreen(Loc);
  X := Round((M.getRawX - Loc[0]) / F.Scale);
  Y := Round((M.getRawY - Loc[1]) / F.Scale);
  case M.getActionMasked of
    0:
      begin
        if X >= 20 then EdgeDrawer := nil;
        EdgeX := X;
        EdgeY := Y;
      end;
    2:
      if EdgeTaken then
      begin
        EdgeDrawer.DragMove(X);
        Result := True;
      end
      else if (X - EdgeX >= 8) and (X - EdgeX > Abs(Y - EdgeY)) then
      begin
        EdgeTaken := True;
        EdgeDrawer.Open;
        EdgeDrawer.FMotion.Travel := EdgeDrawer.FMotion.Extent;
        EdgeDrawer.DragStart(EdgeX);
        EdgeDrawer.DragMove(X);
        { this move a cancel for the views that had the touch }
        M.setAction(3);
      end;
    1, 3:
      begin
        if EdgeTaken then
        begin
          EdgeDrawer.DragEnd;
          Result := True;
        end;
        EdgeDrawer := nil;
        EdgeTaken := False;
      end;
  end;
end;

{ an icon of the app bar in Ink, 24 dp, its Badge (-1: none) }
function BarIcon(Bar: TAppBar; Icon: TMaterialIcon; ImageIndex, Ink, Badge: Integer): TAppBarIcon;
begin
  Result := TAppBarIcon.Create;
  Result.Icon := Icon;
  Result.Images := Bar.FImages;
  Result.ImageIndex := ImageIndex;
  Result.Badge := Badge;
  Result.Accent := Ink;
  Result.Size := Round(24 * AndroidActivity.getResources.getDisplayMetrics.density);
end;

{ Forms' AppBarQuery: F's own look of the bar - title, subtitle, navigation icon, colours, shadow, style }
procedure QueryAppBar(F: TCustomForm; var Look: TAppBarLook);
var
  B: TAppBar;
begin
  B := FindAppBar(F);
  if B = nil then Exit;
  if B.FTitle <> '' then Look.Title := B.FTitle;
  if B.FSubtitle <> '' then Look.Subtitle := B.FSubtitle;
  case B.FNavigation of
    anNone: Look.Up := False;
    anBack, anMenu: Look.Up := True;
  end;
  if B.Colors.Surface <> clDefault then
  begin
    Look.Kind := 2;
    Look.Color := B.Colors.Surface;
  end;
  if B.Colors.Accent <> clDefault then Look.TitleColor := B.Colors.Accent;
  if B.FElevation >= 0 then Look.Elevation := B.FElevation;
  case B.FStyle of
    asSmall: Look.Centred := False;
    asCenterAligned: Look.Centred := True;
  end;
end;

{ Forms' AppBarNavIcon: the menu icon of F's bar (anMenu) in Ink }
function NavIconOf(F: TCustomForm; Ink: Integer): JDrawable;
var
  B: TAppBar;
begin
  Result := nil;
  B := FindAppBar(F);
  if (B <> nil) and (B.FNavigation = anMenu) then Result := BarIcon(B, miMenu, -1, Ink, -1);
end;

{ Forms' AppBarNavigate: F's navigation icon tapped - taken when it opens a drawer or has OnNavigate }
function NavigateAppBar(F: TCustomForm): Boolean;
var
  B: TAppBar;
begin
  B := FindAppBar(F);
  Result := (B <> nil) and ((B.FNavigation = anMenu) or Assigned(B.FOnNavigate));
  if Result then B.Navigate;
end;

function TAppBarMenu.Prepare(Menu: JObject): Boolean;
const
  Shows: array[TShowAsAction] of Integer = (1, 2, 0);
var
  B: TAppBar;
  A: TAppBarAction;
  M: JMenuItem;
  I, Ink: Integer;
  HasInk: Boolean;
  Look: TAppBarLook;
begin
  Result := False;
  for I := 0 to Added - 1 do JMenu(Menu).removeItem(ActionIds + I);
  Added := 0;
  B := FindAppBar(AppBarForm);
  if B = nil then Exit;
  GetAppBarLook(AppBarForm, Look);
  Ink := AppBarInk(Look, HasInk);
  for I := 0 to B.FActions.Count - 1 do
  begin
    A := B.FActions[I];
    if not A.FVisible then Continue;
    M := JMenu(Menu).add(0, ActionIds + I, I, A.Caption);
    M.setShowAsAction(Shows[A.FShowAs]);
    M.setEnabled(A.FEnabled);
    if (A.Icon <> miNone) or ((B.FImages <> nil) and (A.ImageIndex >= 0)) then
      M.setIcon(BarIcon(B, A.Icon, A.ImageIndex, Ink, A.Badge));
    Result := True;
  end;
  Added := B.FActions.Count;
end;

function TAppBarMenu.Chosen(Item: JObject): Boolean;
var
  B: TAppBar;
  Id: Integer;
begin
  Result := False;
  B := FindAppBar(AppBarForm);
  Id := JMenuItem(Item).getItemId - ActionIds;
  if (B = nil) or (Id < 0) or (Id >= B.FActions.Count) then Exit;
  Result := True;
  B.ActionClick(B.FActions[Id]);
end;
{$ENDIF}

{ ---- TNavigationDrawer ---- }

{ the low surface's sheet, its right corners round; Header at its top, then the items, 56 px each, the chosen one on a
  pill of the secondary container's colour, an item's badge at the right - its number, or a dot }
procedure TDrawerSheet.Paint;
var
  C: TCanvas;
  I, Y, TW: Integer;
  Ink, Sheet: TColor;
  It: TNavigationItem;
begin
  C := Canvas;
  UseFont(C);
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  Sheet := FDrawer.Colors.SurfaceOr(RoleColor(trSurfaceContainerLow));
  Box(C, Rect(-20, 0, AreaWidth, AreaHeight), Sheet, clNone, 1, 16);
  SetFontPoints(C, FontPoints + 2);
  TextAt(C, 28, 36, FDrawer.FHeader, TextColorOf(trOnSurfaceVariant));
  UseFont(C);
  for I := 0 to FDrawer.FItems.Count - 1 do
  begin
    It := FDrawer.FItems[I];
    Y := 72 + I * 56;
    if I = FDrawer.FItemIndex then
    begin
      Box(C, Rect(12, Y, AreaWidth - 12, Y + 56), FDrawer.Colors.Container(trSecondaryContainer, Sheet), clNone, 1, 28);
      Ink := FDrawer.Colors.OnContainer(trOnSecondaryContainer);
    end
    else Ink := TextColorOf(trOnSurfaceVariant);
    DrawItemPicture(C, FDrawer.FImages, It.ImageIndex, It.Icon, 40, Y + 28, Ink, True);
    TextAt(C, 68, Y + 28, It.Caption, Ink);
    if It.Badge > 0 then
    begin
      TW := TextWidthOf(C, BadgeText(It.Badge));
      TextAt(C, AreaWidth - 36 - TW, Y + 28, BadgeText(It.Badge), Ink);
    end
    else if It.Badge = 0 then DrawBadge(C, Rect(AreaWidth - 42, Y + 25, AreaWidth - 36, Y + 31), 0);
  end;
end;

{ the sheet moves with the drawer's Travel }
function TDrawerSheet.Moved: Boolean;
begin
  Result := True;
end;

procedure TDrawerSheet.Tapped(X, Y: Integer);
var
  I: Integer;
begin
  if Y < 72 then Exit;
  I := (Y - 72) div 56;
  if (I >= 0) and (I < FDrawer.FItems.Count) then FDrawer.Choose(I);
end;

constructor TNavigationDrawer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TNavigationItems.Create(Self);
  FSwipeOpen := True;
  FMotion := TSheetMotion.Create(Self, -1, MotionPlace, MotionShut);
  {$IFDEF ANDROID}
  if not Assigned(TouchEventHook) then TouchEventHook := EdgeTouch;
  {$ENDIF}
  ReserveEdge;
end;

procedure TNavigationDrawer.SetSwipeOpen(Value: Boolean);
begin
  FSwipeOpen := Value;
  ReserveEdge;
end;

procedure TNavigationDrawer.ReserveEdge;
{$IFDEF ANDROID}
var
  L: JArrayList;
  F: TControl;
  Density: Single;
  Mid: Integer;
{$ENDIF}
begin
  {$IFDEF ANDROID}
  if (AndroidSdkLevel < 29) or not (Owner is TControl) then Exit;
  F := TControl(Owner);
  if F.View = nil then Exit;
  L := JArrayList.Create;
  if FSwipeOpen then
  begin
    Density := AndroidActivity.getResources.getDisplayMetrics.density;
    Mid := AndroidActivity.getResources.getDisplayMetrics.heightPixels div 2;
    L.add(JRect.Create(0, Mid - Round(100 * Density), Round(20 * Density), Mid + Round(100 * Density)));
  end;
  F.View.setSystemGestureExclusionRects(L);
  {$ENDIF}
end;

destructor TNavigationDrawer.Destroy;
begin
  {$IFDEF ANDROID}
  if EdgeDrawer = Self then EdgeDrawer := nil;
  {$ENDIF}
  Close;
  FMotion.Free;
  FItems.Free;
  inherited Destroy;
end;

procedure TNavigationDrawer.SetItems(Value: TNavigationItems);
begin
  FItems.Assign(Value);
end;

procedure TNavigationDrawer.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
end;

{$IFNDEF ANDROID}
procedure TNavigationDrawer.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the scrim over the form's client area, the sheet at its left - 300 px, at most 85 % of the form's width - over it }
procedure TNavigationDrawer.Open;
var
  F: TWinControl;
  W, H, SW: Integer;
begin
  if (FSheet <> nil) or not (Owner is TWinControl) then Exit;
  F := TWinControl(Owner);
  {$IFDEF ANDROID}
  W := F.ClientW;
  H := F.ClientH;
  {$ELSE}
  W := F.ClientWidth;
  H := F.ClientHeight;
  {$ENDIF}
  if W * 85 div 100 < ToPixels(F, 300) then SW := W * 85 div 100 else SW := ToPixels(F, 300);
  FMotion.Open(F, SW, 16);
  FSheet := TDrawerSheet.Create(Self);
  FSheet.FDrawer := Self;
  FSheet.FMotion := FMotion;
  FSheet.SetBounds(0, 0, SW, H);
  FSheet.Parent := F;
  RaiseView(FSheet, 17);
  {$IFNDEF ANDROID}
  FSheet.BringToFront;
  {$ENDIF}
  if Assigned(FOnOpen) then FOnOpen(Self);
end;

procedure TNavigationDrawer.Close;
var
  WasOpen: Boolean;
begin
  WasOpen := FSheet <> nil;
  FMotion.Close;
  if FSheet <> nil then
  begin
    FSheet.Parent := nil;
    FSheet.Free;
    FSheet := nil;
  end;
  if WasOpen and Assigned(FOnClose) then FOnClose(Self);
end;

function TNavigationDrawer.Opened: Boolean;
begin
  Result := FSheet <> nil;
end;

procedure TNavigationDrawer.Choose(Index: Integer);
begin
  FItemIndex := Index;
  Close;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TNavigationDrawer.MotionPlace(Sender: TObject);
begin
  if FSheet = nil then Exit;
  {$IFDEF ANDROID}
  if FSheet.View <> nil then FSheet.View.setTranslationX(-FMotion.Travel * FSheet.Scale);
  {$ELSE}
  FSheet.Left := -FMotion.Travel;
  {$ENDIF}
end;

procedure TNavigationDrawer.MotionShut(Sender: TObject);
begin
  Close;
end;

procedure TNavigationDrawer.DragStart(FormX: Integer);
begin
  FMotion.Start(FormX);
end;

procedure TNavigationDrawer.DragMove(FormX: Integer);
begin
  FMotion.Move(FormX);
end;

function TNavigationDrawer.DragEnd: Boolean;
begin
  Result := FMotion.Finish;
end;

procedure TSnackbar.ColorsChanged;
begin
  if FView <> nil then FView.Invalidate;
end;

procedure TNavigationDrawer.ColorsChanged;
begin
  if FSheet <> nil then FSheet.Invalidate;
end;

{ ---- TBottomSheet ---- }

constructor TBottomSheet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  {$IFNDEF ANDROID}
  ControlStyle := ControlStyle + [csAcceptsControls];
  {$ENDIF}
  FDragHandle := True;
  FMotion := TSheetMotion.Create(Self, 1, MotionPlace, MotionShut);
  Width := 360;
  Height := 240;
end;

destructor TBottomSheet.Destroy;
begin
  FMotion.Free;
  inherited Destroy;
end;

{ hidden while the program runs until Open }
procedure TBottomSheet.Loaded;
begin
  inherited Loaded;
  if not (csDesigning in ComponentState) then Visible := False;
end;

procedure TBottomSheet.SetDragHandle(Value: Boolean);
begin
  FDragHandle := Value;
  Redraw;
end;

{ at the bottom of its form - the owner, else its parent -, as wide as the form, over the scrim; the sheet's parent is
  the form from then on }
procedure TBottomSheet.Open;
var
  F: TWinControl;
  W, H: Integer;
begin
  if Opened then Exit;
  if Owner is TWinControl then F := TWinControl(Owner) else F := Parent;
  if F = nil then Exit;
  {$IFDEF ANDROID}
  W := F.ClientW;
  H := F.ClientH;
  {$ELSE}
  W := F.ClientWidth;
  H := F.ClientHeight;
  {$ENDIF}
  FMotion.Open(F, Height, 16);
  if Parent <> F then Parent := F;
  Align := alNone;
  FTop := H - Height;
  SetBounds(0, FTop, W, Height);
  Visible := True;
  RaiseView(Self, 17);
  {$IFNDEF ANDROID}
  BringToFront;
  {$ENDIF}
  FMotion.Travel := 0;
  if Assigned(FOnOpen) then FOnOpen(Self);
end;

procedure TBottomSheet.Close;
begin
  if not Opened then Exit;
  FMotion.Close;
  Visible := False;
  {$IFDEF ANDROID}
  if View <> nil then View.setTranslationY(0);
  {$ELSE}
  Top := FTop;
  {$ENDIF}
  if Assigned(FOnClose) then FOnClose(Self);
end;

function TBottomSheet.Opened: Boolean;
begin
  Result := FMotion.IsOpen;
end;

procedure TBottomSheet.MotionPlace(Sender: TObject);
begin
  {$IFDEF ANDROID}
  if View <> nil then View.setTranslationY(FMotion.Travel * Scale);
  {$ELSE}
  Top := FTop + FMotion.Travel;
  {$ENDIF}
end;

procedure TBottomSheet.MotionShut(Sender: TObject);
begin
  Close;
end;

{ a drag on the sheet where none of its controls lies - its handle's strip above them - moves it }
procedure TBottomSheet.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Opened then FMotion.Start(FMotion.FormPos(Self, X, Y, True));
end;

procedure TBottomSheet.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if Opened and (ssLeft in Shift) then FMotion.Move(FMotion.FormPos(Self, X, Y, True));
end;

procedure TBottomSheet.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if Opened then FMotion.Finish;
end;

{ the low surface container with round top corners of 28 px; the handle, 32 x 4, 22 px from the top in the on-surface
  variant at 40 % }
procedure TBottomSheet.Paint;
var
  C: TCanvas;
  Fill: TColor;
begin
  C := Canvas;
  {$IFNDEF ANDROID}
  { a window is not seen through: its parent's ground round the top corners (on Android the scrim shows there) }
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, AreaWidth, AreaHeight));
  {$ENDIF}
  Fill := Colors.SurfaceOr(RoleColor(trSurfaceContainerLow));
  Box(C, Rect(0, 0, AreaWidth, AreaHeight + 28), Fill, clNone, 1, 28);
  if FDragHandle then
    Box(C, Rect(AreaWidth div 2 - 16, 22, AreaWidth div 2 + 16, 26), Mix(RoleColor(trOnSurfaceVariant), Fill, 40), clNone, 1, 2);
end;

{ ---- TAppBarAction, TAppBarActions ---- }

constructor TAppBarAction.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnabled := True;
  FVisible := True;
end;

procedure TAppBarAction.SetShowAs(Value: TShowAsAction);
begin
  FShowAs := Value;
  Changed(False);
end;

procedure TAppBarAction.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
  Changed(False);
end;

procedure TAppBarAction.SetVisible(Value: Boolean);
begin
  FVisible := Value;
  Changed(False);
end;

constructor TAppBarActions.Create(AOwner: TPersistent);
begin
  CreateOf(AOwner, TAppBarAction);
end;

function TAppBarActions.GetItem(Index: Integer): TAppBarAction;
begin
  Result := TAppBarAction(inherited GetItem(Index));
end;

function TAppBarActions.Add: TAppBarAction;
begin
  Result := TAppBarAction(inherited Add);
end;

procedure TAppBarActions.Update(Item: TCollectionItem);
begin
  TAppBar(FOwner).Refresh;
end;


{ ---- TAppBar ---- }

constructor TAppBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FElevation := -1;
  FActions := TAppBarActions.Create(Self);
  {$IFDEF ANDROID}
  if AppBarMenuHook = nil then
  begin
    AppBarQuery := QueryAppBar;
    AppBarNavIcon := NavIconOf;
    AppBarNavigate := NavigateAppBar;
    AppBarMenuHook := TAppBarMenu.Create;
  end;
  {$ENDIF}
end;

destructor TAppBar.Destroy;
begin
  FActions.Free;
  inherited Destroy;
end;

procedure TAppBar.Refresh;
begin
  {$IFDEF ANDROID}
  if Owner is TCustomForm then TCustomForm(Owner).UpdateAppBar;
  {$ENDIF}
end;

procedure TAppBar.ColorsChanged;
begin
  Refresh;
end;

procedure TAppBar.SetElevation(Value: Integer);
begin
  FElevation := Value;
  Refresh;
end;

procedure TAppBar.SetStyle(Value: TAppBarStyle);
begin
  FStyle := Value;
  Refresh;
end;

procedure TAppBar.Navigate;
begin
  if (FNavigation = anMenu) and (FDrawer <> nil) then FDrawer.Open;
  if Assigned(FOnNavigate) then FOnNavigate(Self);
end;

procedure TAppBar.ActionClick(Action: TAppBarAction);
begin
  if Assigned(FOnActionClick) then FOnActionClick(Self, Action);
end;

procedure TAppBar.SetTitle(const Value: string);
begin
  FTitle := Value;
  Refresh;
end;

procedure TAppBar.SetSubtitle(const Value: string);
begin
  FSubtitle := Value;
  Refresh;
end;

procedure TAppBar.SetNavigation(Value: TAppBarNavigation);
begin
  FNavigation := Value;
  Refresh;
end;

procedure TAppBar.SetDrawer(Value: TNavigationDrawer);
begin
  FDrawer := Value;
  Follow(Self, Value);
end;

procedure TAppBar.SetActions(Value: TAppBarActions);
begin
  FActions.Assign(Value);
end;

procedure TAppBar.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Refresh;
end;

{$IFNDEF ANDROID}
procedure TAppBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then Exit;
  if AComponent = FDrawer then FDrawer := nil;
  if AComponent = FImages then FImages := nil;
end;
{$ENDIF}

{ ---- TMaterialPicker, TMaterialDatePicker, TMaterialTimePicker ---- }

{$IFDEF ANDROID}
{ the dialog's answer: its listener sets FChosen before the dialog goes; its going ends the wait }
function TMaterialPicker.Run(D: JDialog): Boolean;
begin
  FChosen := False;
  FState := TModalState.Create;
  try
    D.setOnDismissListener(Self);
    D.show;
    ModalLoop(FState);
  finally
    FState := nil;
  end;
  Result := FChosen;
end;

procedure TMaterialPicker.onDismiss(D: JDialogInterface);
begin
  if FState <> nil then EndModal(FState, 1);
end;
{$ELSE}
{ Picker 12 px in, OK and Cancel (88 x 26) under it at its right, the dialog centred on the screen }
function TMaterialPicker.Run(const ACaption: string; Picker: TWinControl): Boolean;
var
  F: TForm;
  Ok, Cancel: TButton;
  W: Integer;
begin
  F := TForm.CreateNew(nil);
  try
    F.BorderStyle := bsDialog;
    F.Caption := ACaption;
    F.Position := poScreenCenter;
    Picker.Parent := F;
    Picker.HandleNeeded;
    Picker.SetBounds(12, 12, Picker.Width, Picker.Height);
    W := Picker.Width + 24;
    if W < 12 + 88 + 8 + 88 + 12 then W := 12 + 88 + 8 + 88 + 12;
    F.ClientWidth := W;
    Ok := TButton.Create(F);
    Ok.Parent := F;
    Ok.Caption := 'OK';
    Ok.ModalResult := mrOk;
    Ok.Default := True;
    Ok.SetBounds(W - 12 - 88 - 8 - 88, Picker.Top + Picker.Height + 12, 88, 26);
    Cancel := TButton.Create(F);
    Cancel.Parent := F;
    Cancel.Caption := 'Cancel';
    Cancel.ModalResult := mrCancel;
    Cancel.Cancel := True;
    Cancel.SetBounds(W - 12 - 88, Ok.Top, 88, 26);
    F.ClientHeight := Ok.Top + 26 + 12;
    Result := F.ShowModal = mrOk;
    if Result then Take(Picker);
  finally
    F.Free;
  end;
end;
{$ENDIF}

constructor TMaterialDatePicker.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDate := Trunc(Now);
end;

{$IFDEF ANDROID}
{ Android's date picker dialog, the limits as Java's milliseconds since 1970 }
function TMaterialDatePicker.Execute: Boolean;
var
  Y, M, D: Word;
  Dlg: JDatePickerDialog;
begin
  DecodeDate(FDate, Y, M, D);
  Dlg := JDatePickerDialog.Create(AndroidActivity, Self, Y, M - 1, D);
  if FMinDate > 0 then Dlg.getDatePicker.setMinDate(Round((Trunc(FMinDate) - 25569) * 86400000.0));
  if FMaxDate > 0 then Dlg.getDatePicker.setMaxDate(Round((Trunc(FMaxDate) - 25569) * 86400000.0));
  Result := Run(Dlg);
end;

procedure TMaterialDatePicker.onDateSet(View: JDatePicker; Year, Month, DayOfMonth: Integer);
begin
  FDate := EncodeDate(Year, Month + 1, DayOfMonth);
  FChosen := True;
end;
{$ELSE}
{ Windows' month calendar }
function TMaterialDatePicker.Execute: Boolean;
var
  M: TMonthCalendar;
begin
  M := TMonthCalendar.Create(nil);
  M.AutoSize := True;
  if FMinDate > 0 then M.MinDate := Trunc(FMinDate);
  if FMaxDate > 0 then M.MaxDate := Trunc(FMaxDate);
  M.Date := Trunc(FDate);
  Result := Run('Select a Date', M);
end;

procedure TMaterialDatePicker.Take(Picker: TWinControl);
begin
  FDate := Trunc(TMonthCalendar(Picker).Date);
end;
{$ENDIF}

{$IFDEF ANDROID}
{ Android's time picker dialog }
function TMaterialTimePicker.Execute: Boolean;
var
  H, N, S, Ms: Word;
  Clock24: Boolean;
begin
  DecodeTime(FTime, H, N, S, Ms);
  case FClock of
    pc12Hour: Clock24 := False;
    pc24Hour: Clock24 := True;
  else
    Clock24 := JDateFormat.is24HourFormat(AndroidActivity);
  end;
  Result := Run(JTimePickerDialog.Create(AndroidActivity, Self, H, N, Clock24));
end;

procedure TMaterialTimePicker.onTimeSet(View: JTimePicker; HourOfDay, Minute: Integer);
begin
  FTime := EncodeTime(HourOfDay, Minute, 0, 0);
  FChosen := True;
end;
{$ELSE}
{ Windows' time picker }
function TMaterialTimePicker.Execute: Boolean;
var
  P: TDateTimePicker;
begin
  P := TDateTimePicker.Create(nil);
  P.Kind := dtkTime;
  P.Width := 120;
  P.Time := Frac(FTime);
  Result := Run('Select a Time', P);
end;

procedure TMaterialTimePicker.Take(Picker: TWinControl);
begin
  FTime := Frac(TDateTimePicker(Picker).Time);
end;
{$ENDIF}

{$IFNDEF ANDROID}
initialization
  TextLineMessage := RegisterWindowMessage('D6Studio.TextLine');

finalization
  OtherFaces.Free;
{$ENDIF}

end.
