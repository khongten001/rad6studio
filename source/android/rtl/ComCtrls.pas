{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit ComCtrls;

{ D6 Studio's ComCtrls for Android programs: Delphi 7's TProgressBar, TTrackBar, TStatusBar, TPageControl with its
  TTabSheets, TListView in its report view and TUpDown, with the VCL's properties and events, drawn on their canvas in
  Material 3's look - a progress bar's and a track bar's tracks in the theme's colours, a status bar's panels, a page
  control's tabs with the active one's line under it, a list view's column headers and rows, an up-down control's two
  halves with their arrows - at the places the form designer gives their parts. }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, ImgList, Menus, Buttons, ToolWin, AndroidApi, MaterialRoles;

type
  TProgressBarOrientation = (pbHorizontal, pbVertical);
  TTrackBarOrientation = (trHorizontal, trVertical);
  TTickMark = (tmBottomRight, tmTopLeft, tmBoth);
  TTickStyle = (tsNone, tsAuto, tsManual);
  TStatusPanelStyle = (psText, psOwnerDraw);
  TStatusPanelBevel = (pbNone, pbLowered, pbRaised);
  TViewStyle = (vsIcon, vsSmallIcon, vsList, vsReport);
  TTabPosition = (tpTop, tpBottom, tpLeft, tpRight);
  TTabChangingEvent = procedure(Sender: TObject; var AllowChange: Boolean) of object;
  TUDAlignButton = (udLeft, udRight);
  TUDOrientation = (udHorizontal, udVertical);
  TUDBtnType = (btNext, btPrev);
  TUDClickEvent = procedure(Sender: TObject; Button: TUDBtnType) of object;
  TUDChangingEvent = procedure(Sender: TObject; var AllowChange: Boolean) of object;

  TDateTimeKind = (dtkDate, dtkTime);
  TDTDateMode = (dmComboBox, dmUpDown);
  TDTDateFormat = (dfShort, dfLong);
  TDTCalAlignment = (dtaLeft, dtaRight);

  { as the VCL's: a field showing a date (Kind dtkDate) or a time - its own Format, Windows' codes, or the short or long
    date or the time of SysUtils' formats -, the combo box's field; a tap opens Android's date or time dialog, the one
    chosen OnChange }
  TDateTimePicker = class(TControl, JOnDateSetListener, JOnTimeSetListener)
  private
    FField: TArrowField;
    FDateTime: TDateTime;
    FKind: TDateTimeKind;
    FDateMode: TDTDateMode;
    FDateFormat: TDTDateFormat;
    FCalAlignment: TDTCalAlignment;
    FFormat: string;
    FMinDate, FMaxDate: TDate;
    FShowCheckbox, FChecked, FParseInput: Boolean;
    FOnChange, FOnCloseUp, FOnDropDown: TNotifyEvent;
    function GetDate: TDate;
    procedure SetDate(Value: TDate);
    function GetTime: TTime;
    procedure SetTime(Value: TTime);
    procedure SetDateTime(Value: TDateTime);
    procedure SetKind(Value: TDateTimeKind);
    procedure SetFormat(const Value: string);
    procedure SetDateFormat(Value: TDTDateFormat);
    { the text the field shows }
    function Shown: string;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
    function NeedsClicks: Boolean; override;
    procedure Change; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    function DeviceHeight: Integer; override;
    { OnDropDown, then Android's dialog of the date or the time }
    procedure Click; override;
    procedure onDateSet(View: JDatePicker; Year, Month, DayOfMonth: Integer);
    procedure onTimeSet(View: JTimePicker; HourOfDay, Minute: Integer);
    property Date: TDate read GetDate write SetDate;
    property Time: TTime read GetTime write SetTime;
    property DateTime: TDateTime read FDateTime write SetDateTime;
    property Kind: TDateTimeKind read FKind write SetKind;
    property DateMode: TDTDateMode read FDateMode write FDateMode;
    property DateFormat: TDTDateFormat read FDateFormat write SetDateFormat;
    property CalAlignment: TDTCalAlignment read FCalAlignment write FCalAlignment;
    property Format: string read FFormat write SetFormat;
    property MinDate: TDate read FMinDate write FMinDate;
    property MaxDate: TDate read FMaxDate write FMaxDate;
    property ShowCheckbox: Boolean read FShowCheckbox write FShowCheckbox;
    property Checked: Boolean read FChecked write FChecked;
    property ParseInput: Boolean read FParseInput write FParseInput;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnCloseUp: TNotifyEvent read FOnCloseUp write FOnCloseUp;
    property OnDropDown: TNotifyEvent read FOnDropDown write FOnDropDown;
  end;

  TTreeNode = class;
  TTreeNodes = class;
  TTreeView = class;

  TTreeNode = class(TPersistent)
  private
    FOwner: TTreeNodes;
    FParent: TTreeNode;
    FChildren: TList;
    FText: string;
    FData: Pointer;
    FImageIndex, FSelectedIndex, FStateIndex, FOverlayIndex: Integer;
    FExpanded, FHasChildren: Boolean;
    function GetCount: Integer;
    function GetItem(Index: Integer): TTreeNode;
    function GetLevel: Integer;
    function GetIndex: Integer;
    function GetSelected: Boolean;
    procedure SetSelected(Value: Boolean);
    procedure SetText(const Value: string);
    procedure SetExpanded(Value: Boolean);
    function GetHasChildren: Boolean;
    procedure SetHasChildren(Value: Boolean);
    function GetTreeView: TTreeView;
    function GetAbsoluteIndex: Integer;
    { this one's list: its parent's children or the roots }
    function Siblings: TList;
  public
    constructor Create(AOwner: TTreeNodes);
    destructor Destroy; override;
    procedure Delete;
    procedure DeleteChildren;
    procedure Expand(Recurse: Boolean);
    procedure Collapse(Recurse: Boolean);
    function GetFirstChild: TTreeNode;
    function GetLastChild: TTreeNode;
    function GetNextSibling: TTreeNode;
    function GetPrevSibling: TTreeNode;
    { the next node in the order of the tree: the first child, else the next sibling of it or of a parent }
    function GetNext: TTreeNode;
    function IndexOf(Value: TTreeNode): Integer;
    function HasAsParent(Value: TTreeNode): Boolean;
    property Text: string read FText write SetText;
    property Data: Pointer read FData write FData;
    property ImageIndex: Integer read FImageIndex write FImageIndex;
    property SelectedIndex: Integer read FSelectedIndex write FSelectedIndex;
    property StateIndex: Integer read FStateIndex write FStateIndex;
    property OverlayIndex: Integer read FOverlayIndex write FOverlayIndex;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property HasChildren: Boolean read GetHasChildren write SetHasChildren;
    property Count: Integer read GetCount;
    property Item[Index: Integer]: TTreeNode read GetItem; default;
    property Parent: TTreeNode read FParent;
    property Level: Integer read GetLevel;
    property Index: Integer read GetIndex;
    property AbsoluteIndex: Integer read GetAbsoluteIndex;
    property Selected: Boolean read GetSelected write SetSelected;
    property Owner: TTreeNodes read FOwner;
    property TreeView: TTreeView read GetTreeView;
  end;

  TNodeAttachMode = (naAdd, naAddFirst, naAddChild, naAddChildFirst, naInsert);

  TTreeNodes = class(TPersistent)
  private
    FOwner: TTreeView;
    FRoots: TList;
    FUpdateCount: Integer;
    function GetCount: Integer;
    function GetNode(Index: Integer): TTreeNode;
    { a new node S with Ptr into Parent's children (nil: the roots) at Index (-1: the end) }
    function AddAt(Parent: TTreeNode; Index: Integer; const S: string; Ptr: Pointer): TTreeNode;
    procedure Changed;
  public
    constructor Create(AOwner: TTreeView);
    destructor Destroy; override;
    function Add(Sibling: TTreeNode; const S: string): TTreeNode;
    function AddObject(Sibling: TTreeNode; const S: string; Ptr: Pointer): TTreeNode;
    function AddFirst(Sibling: TTreeNode; const S: string): TTreeNode;
    function AddChild(Parent: TTreeNode; const S: string): TTreeNode;
    function AddChildObject(Parent: TTreeNode; const S: string; Ptr: Pointer): TTreeNode;
    function AddChildFirst(Parent: TTreeNode; const S: string): TTreeNode;
    function Insert(Sibling: TTreeNode; const S: string): TTreeNode;
    procedure Delete(Node: TTreeNode);
    procedure Clear;
    procedure BeginUpdate;
    procedure EndUpdate;
    function GetFirstNode: TTreeNode;
    property Count: Integer read GetCount;
    property Item[Index: Integer]: TTreeNode read GetNode; default;
    property Owner: TTreeView read FOwner;
  end;

  TTVChangedEvent = procedure(Sender: TObject; Node: TTreeNode) of object;
  TTVChangingEvent = procedure(Sender: TObject; Node: TTreeNode; var AllowChange: Boolean) of object;
  TTVExpandingEvent = procedure(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean) of object;
  TTVCollapsingEvent = procedure(Sender: TObject; Node: TTreeNode; var AllowCollapse: Boolean) of object;
  TTVExpandedEvent = procedure(Sender: TObject; Node: TTreeNode) of object;

  { as the VCL's: its nodes drawn in an outlined field - a row of 16 each shown, Indent a level, Windows' dotted lines,
    Material's arrows for the buttons -, a drag scrolling them; a tap on a button expands or collapses its node, a tap
    on a row selects it }
  TTreeView = class(TDrawnControl)
  private
    FItems: TTreeNodes;
    FSelected: TTreeNode;
    FImages: TCustomImageList;
    FScrollY, FDownY, FLastY: Integer;
    FMoved: Boolean;
    FIndent: Integer;
    FShowButtons, FShowLines, FShowRoot, FReadOnly, FHideSelection, FRowSelect, FAutoExpand: Boolean;
    FOnChange: TTVChangedEvent;
    FOnChanging: TTVChangingEvent;
    FOnExpanding: TTVExpandingEvent;
    FOnCollapsing: TTVCollapsingEvent;
    FOnExpanded, FOnCollapsed: TTVExpandedEvent;
    procedure SetSelected(Value: TTreeNode);
    procedure SetIndent(Value: Integer);
    procedure SetShowLines(Value: Boolean);
    { the nodes shown - those whose parents are all expanded - in their order }
    procedure ShownNodes(List: TList);
    { node N's column: its button's and lines' }
    function Column(N: TTreeNode): Integer;
    { a tap at X, Y of the control }
    procedure Tapped(X, Y: Integer);
    { N expanded or collapsed as the VCL's: OnExpanding / OnCollapsing may refuse it, then OnExpanded / OnCollapsed }
    procedure Toggle(N: TTreeNode);
    { the scroll kept within the rows }
    procedure Clamp;
  protected
    procedure UpdateView; override;
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the nodes shown again }
    procedure Changed;
    procedure FullExpand;
    procedure FullCollapse;
    function GetNodeAt(X, Y: Integer): TTreeNode;
    property Items: TTreeNodes read FItems;
    property Canvas: TCanvas read GetCanvas;
    property Selected: TTreeNode read FSelected write SetSelected;
    { a node's ImageIndex - SelectedIndex while selected - before its text }
    property Images: TCustomImageList read FImages write FImages;
    property Indent: Integer read FIndent write SetIndent;
    property ShowButtons: Boolean read FShowButtons write FShowButtons;
    property ShowLines: Boolean read FShowLines write SetShowLines;
    property ShowRoot: Boolean read FShowRoot write FShowRoot;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property HideSelection: Boolean read FHideSelection write FHideSelection;
    property RowSelect: Boolean read FRowSelect write FRowSelect;
    property AutoExpand: Boolean read FAutoExpand write FAutoExpand;
    property OnChange: TTVChangedEvent read FOnChange write FOnChange;
    property OnChanging: TTVChangingEvent read FOnChanging write FOnChanging;
    property OnExpanding: TTVExpandingEvent read FOnExpanding write FOnExpanding;
    property OnExpanded: TTVExpandedEvent read FOnExpanded write FOnExpanded;
    property OnCollapsing: TTVCollapsingEvent read FOnCollapsing write FOnCollapsing;
    property OnCollapsed: TTVExpandedEvent read FOnCollapsed write FOnCollapsed;
  end;

  TUpDown = class;

  { an up-down control's button held: its step again and again, as Windows repeats it }
  TUpDownRepeat = class(TObject, JRunnable)
  public
    UpDown: TUpDown;
    Active: Boolean;
    procedure run;
  end;

  { as the VCL's: two halves - up and down, or right and left -, a tap on one a step of Increment from Min to Max
    (Wrap: round), the associated edit showing Position; drawn as an outlined field split in two, Material's arrows in
    the halves }
  TUpDown = class(TDrawnControl)
  private
    FMin, FMax, FPosition, FIncrement: Integer;
    FWrap, FThousands, FArrowKeys: Boolean;
    FAssociate: TControl;
    FAlignButton: TUDAlignButton;
    FOrientation: TUDOrientation;
    FPressed: Integer;             // the half held: 0 none, 1 the next one (up, right), 2 the previous one
    FRepeat: TUpDownRepeat;
    FOnClick: TUDClickEvent;
    FOnChanging: TUDChangingEvent;
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    procedure SetAssociate(Value: TControl);
    procedure SetOrientation(Value: TUDOrientation);
    { the associated edit's text: Position, its digits grouped with Thousands }
    procedure ShowPosition;
    { the half at X, Y: 1 the next, 2 the previous }
    function HalfAt(X, Y: Integer): Integer;
    procedure StopRepeat;
  protected
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    { a step of the button, as a tap on it: OnChanging may refuse it, then Position, OnClick }
    procedure Step(Button: TUDBtnType);
    property Min: Integer read FMin write SetMin;
    property Max: Integer read FMax write SetMax;
    property Position: Integer read FPosition write SetPosition;
    property Increment: Integer read FIncrement write FIncrement;
    property Wrap: Boolean read FWrap write FWrap;
    property Thousands: Boolean read FThousands write FThousands;
    property ArrowKeys: Boolean read FArrowKeys write FArrowKeys;
    property Associate: TControl read FAssociate write SetAssociate;
    property AlignButton: TUDAlignButton read FAlignButton write FAlignButton;
    property Orientation: TUDOrientation read FOrientation write SetOrientation;
    property OnClick: TUDClickEvent read FOnClick write FOnClick;
    property OnChanging: TUDChangingEvent read FOnChanging write FOnChanging;
  end;


  TProgressBar = class(TDrawnControl)
  private
    FMin, FMax, FPosition, FStep: Integer;
    FOrientation: TProgressBarOrientation;
    FSmooth: Boolean;
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    procedure SetOrientation(Value: TProgressBarOrientation);
  protected
    { Material's linear progress: its track, the part done from the start in the primary colour, round ends }
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure StepIt;
    procedure StepBy(Delta: Integer);
    property Min: Integer read FMin write SetMin;
    property Max: Integer read FMax write SetMax;
    property Position: Integer read FPosition write SetPosition;
    property Step: Integer read FStep write FStep;
    property Orientation: TProgressBarOrientation read FOrientation write SetOrientation;
    property Smooth: Boolean read FSmooth write FSmooth;
  end;

  TTrackBar = class(TDrawnControl)
  private
    FMin, FMax, FPosition, FFrequency, FLineSize, FPageSize, FThumbLength, FSelStart, FSelEnd: Integer;
    FOrientation: TTrackBarOrientation;
    FTickMarks: TTickMark;
    FTickStyle: TTickStyle;
    FSliderVisible: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    procedure SetFrequency(Value: Integer);
    procedure SetTickMarks(Value: TTickMark);
    procedure SetTickStyle(Value: TTickStyle);
    { the track's ends and its line's place across it, in form pixels; the place of a position on it }
    procedure TrackPlace(var A, B, Across: Integer);
    function PlaceOf(Value: Integer): Integer;
    procedure MoveTo(X, Y: Integer);
  protected
    { Material's slider: the track - the primary colour up to the thumb, the secondary container's after it -, the thumb,
      the ticks where Windows draws them }
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure Changed; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    property Min: Integer read FMin write SetMin;
    property Max: Integer read FMax write SetMax;
    property Position: Integer read FPosition write SetPosition;
    property Frequency: Integer read FFrequency write SetFrequency;
    property LineSize: Integer read FLineSize write FLineSize;
    property PageSize: Integer read FPageSize write FPageSize;
    property ThumbLength: Integer read FThumbLength write FThumbLength;
    property SelStart: Integer read FSelStart write FSelStart;
    property SelEnd: Integer read FSelEnd write FSelEnd;
    property Orientation: TTrackBarOrientation read FOrientation write FOrientation;
    property TickMarks: TTickMark read FTickMarks write SetTickMarks;
    property TickStyle: TTickStyle read FTickStyle write SetTickStyle;
    property SliderVisible: Boolean read FSliderVisible write FSliderVisible;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TStatusBar = class;

  TStatusPanel = class(TCollectionItem)
  private
    FText: string;
    FWidth: Integer;
    FAlignment: TAlignment;
    FBevel: TStatusPanelBevel;
    FStyle: TStatusPanelStyle;
    procedure SetText(const Value: string);
    procedure SetWidth(Value: Integer);
    procedure SetAlignment(Value: TAlignment);
  public
    constructor Create(Collection: TCollection); override;
    property Text: string read FText write SetText;
    property Width: Integer read FWidth write SetWidth;
    property Alignment: TAlignment read FAlignment write SetAlignment;
    property Bevel: TStatusPanelBevel read FBevel write FBevel;
    property Style: TStatusPanelStyle read FStyle write FStyle;
  end;

  TStatusPanels = class(TCollection)
  private
    FStatusBar: TStatusBar;
    function GetItem(Index: Integer): TStatusPanel;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(StatusBar: TStatusBar);
    function Add: TStatusPanel;
    property Items[Index: Integer]: TStatusPanel read GetItem; default;
  end;

  TStatusBar = class(TDrawnControl)
  private
    FPanels: TStatusPanels;
    FSimplePanel, FSizeGrip, FAutoHint, FUseSystemFont: Boolean;
    FSimpleText: string;
    procedure SetSimplePanel(Value: Boolean);
    procedure SetSimpleText(const Value: string);
  protected
    { the panels side by side, the last one to the end, a line between them; their texts in the font, as Windows
      places them }
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Panels: TStatusPanels read FPanels;
    property SimplePanel: Boolean read FSimplePanel write SetSimplePanel;
    property SimpleText: string read FSimpleText write SetSimpleText;
    property SizeGrip: Boolean read FSizeGrip write FSizeGrip;
    property AutoHint: Boolean read FAutoHint write FAutoHint;
    property UseSystemFont: Boolean read FUseSystemFont write FUseSystemFont;
  end;

  TPageControl = class;

  { as the VCL's: a strip of tabs over a client area - the tabs' captions where Windows' tab control has them, the
    active one in the primary colour with Material's line under it, a line under the strip; a tap on a tab chooses it
    (OnChanging may refuse, then OnChange). TPageControl's tabs are its sheets', TTabControl's its Tabs }
  TCustomTabControl = class(TWinControl)
  private
    FTabPosition: TTabPosition;
    FMultiLine: Boolean;
    FTabHeight, FTabWidth: Integer;
    FOnChange: TNotifyEvent;
    FOnChanging: TTabChangingEvent;
  protected
    { the tabs: their count, a tab's caption, whether it shows, the chosen one (-1: none), one chosen by a tap }
    function TabCount: Integer; virtual; abstract;
    function TabCaption(Index: Integer): string; virtual; abstract;
    function TabShown(Index: Integer): Boolean; virtual;
    { whether any tab shows: without one Windows' tab control has no strip, its client area 6 px from its top }
    function AnyTabShown: Boolean;
    function ActiveTab: Integer; virtual; abstract;
    procedure TabChosen(Index: Integer); virtual; abstract;
    { a shown tab's place on the strip, from Left to Right in form pixels }
    procedure TabPlace(Index: Integer; var Left, Right: Integer);
    function CreateView(Ctx: JContext): JView; override;
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Change; virtual;
    function CanChange: Boolean; virtual;
    { the client area under the tabs (Windows' display rectangle) }
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    function DisplayRect: TRect;
    property TabPosition: TTabPosition read FTabPosition write FTabPosition;
    property MultiLine: Boolean read FMultiLine write FMultiLine;
    property Canvas: TCanvas read GetCanvas;
    property TabHeight: Integer read FTabHeight write FTabHeight;
    property TabWidth: Integer read FTabWidth write FTabWidth;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnChanging: TTabChangingEvent read FOnChanging write FOnChanging;
  end;

  { as the VCL's: tabs without pages - Tabs' strings, TabIndex the chosen one; its controls lie in its client area }
  TTabControl = class(TCustomTabControl)
  private
    FTabs: TStrings;
    FTabIndex: Integer;
    procedure TabsChanged(Sender: TObject);
    procedure SetTabIndex(Value: Integer);
  protected
    function TabCount: Integer; override;
    function TabCaption(Index: Integer): string; override;
    function ActiveTab: Integer; override;
    procedure TabChosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Tabs: TStrings read FTabs;
    property TabIndex: Integer read FTabIndex write SetTabIndex;
  end;

  TTabSheet = class(TWinControl)
  private
    FPageControl: TPageControl;
    FTabVisible: Boolean;
    FImageIndex: Integer;
    function GetPageIndex: Integer;
    function GetTabIndex: Integer;
    procedure SetPageControl(Value: TPageControl);
    procedure SetTabVisible(Value: Boolean);
  protected
    procedure SetCaption(const Value: string); override;
  public
    constructor Create(AOwner: TComponent); override;
    property PageControl: TPageControl read FPageControl write SetPageControl;
    property PageIndex: Integer read GetPageIndex;
    property TabIndex: Integer read GetTabIndex;
    property TabVisible: Boolean read FTabVisible write SetTabVisible;
    property ImageIndex: Integer read FImageIndex write FImageIndex;
  end;

  TPageControl = class(TCustomTabControl)
  private
    FPages: TList;
    FActivePage: TTabSheet;
    function GetPage(Index: Integer): TTabSheet;
    function GetPageCount: Integer;
    function GetActivePageIndex: Integer;
    procedure SetActivePage(Value: TTabSheet);
    procedure SetActivePageIndex(Value: Integer);
    procedure ShowPages;
  protected
    { the tabs are the sheets' (their captions, their TabVisible) }
    function TabCount: Integer; override;
    function TabCaption(Index: Integer): string; override;
    function TabShown(Index: Integer): Boolean; override;
    function ActiveTab: Integer; override;
    procedure TabChosen(Index: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure InsertControl(AControl: TControl); override;
    { the sheets in the client area under the tabs (Windows' display rectangle), their controls laid out in them }
    procedure Realign; override;
    procedure KeepAnchors; override;
    function FindNextPage(CurPage: TTabSheet; GoForward, CheckTabVisible: Boolean): TTabSheet;
    procedure SelectNextPage(GoForward: Boolean);
    property PageCount: Integer read GetPageCount;
    property Pages[Index: Integer]: TTabSheet read GetPage;
    property ActivePage: TTabSheet read FActivePage write SetActivePage;
    property ActivePageIndex: Integer read GetActivePageIndex write SetActivePageIndex;
  end;

  TToolBar = class;

  TToolButtonStyle = (tbsButton, tbsCheck, tbsDropDown, tbsSeparator, tbsDivider);

  { as the VCL's: a tool bar's button - its image from the tool bar's Images, its caption with ShowCaptions (beside the
    image with List, under it else); tbsCheck stays down (Grouped: one of the adjacent grouped buttons), tbsDropDown
    shows its DropdownMenu from its arrow, a MenuItem's items show when it is tapped; separators and dividers keep their
    Width. A flat speed button in Material's look }
  TToolButton = class(TSpeedButton, JOnMenuItemClickListener)
  private
    FStyle: TToolButtonStyle;
    FImageIndex: Integer;
    FGrouped, FMarked, FIndeterminate, FWrap, FAutoSize: Boolean;
    FDropdownMenu: TPopupMenu;
    FMenuItem: TMenuItem;
    FShown: TMenuItem;             // the item whose items a popup shows
    FPressX: Integer;              // where a press began: on a drop-down button's arrow or not
    procedure SetStyle(Value: TToolButtonStyle);
    procedure SetImageIndex(Value: Integer);
    procedure SetDownState(Value: Boolean);
    function GetDown: Boolean;
    procedure ShowItems(Item: TMenuItem);
  protected
    function ShownCaption: string; override;
    { left of a drop-down's arrow; a caption with no image under the room Windows keeps for one }
    function ContentRect: TRect; override;
    procedure Paint; override;
    function NeedsClicks: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function WantsTouches: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    { the tool bar's image of ImageIndex as the glyph, its size and layout the tool bar's }
    procedure SyncImage;
    function ToolBar: TToolBar;
    function onMenuItemClick(Item: JMenuItem): Boolean;
    property Style: TToolButtonStyle read FStyle write SetStyle;
    property ImageIndex: Integer read FImageIndex write SetImageIndex;
    property Down: Boolean read GetDown write SetDownState;
    property Grouped: Boolean read FGrouped write FGrouped;
    property Marked: Boolean read FMarked write FMarked;
    property Indeterminate: Boolean read FIndeterminate write FIndeterminate;
    property Wrap: Boolean read FWrap write FWrap;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
    property DropdownMenu: TPopupMenu read FDropdownMenu write FDropdownMenu;
    property MenuItem: TMenuItem read FMenuItem write FMenuItem;
  end;

  { as the VCL's: a row of tool buttons along the form's top, ButtonWidth x ButtonHeight each; Images give them their
    pictures, ShowCaptions their captions; its EdgeBorders a line where Windows draws its edges }
  TToolBar = class(TToolWindow)
  private
    FImages, FDisabledImages, FHotImages: TCustomImageList;
    FButtonWidth, FButtonHeight, FIndent: Integer;
    FShowCaptions, FList, FFlat, FWrapable, FTransparent, FAutoSize: Boolean;
    FMenu: TMainMenu;
    procedure SetImages(Value: TCustomImageList);
    procedure SetButtonWidth(Value: Integer);
    procedure SetButtonHeight(Value: Integer);
    procedure SetShowCaptions(Value: Boolean);
    procedure SetList(Value: Boolean);
    function GetButton(Index: Integer): TToolButton;
    function GetButtonCount: Integer;
    { the buttons' sizes and pictures again }
    procedure SyncButtons;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure InsertControl(AControl: TControl); override;
    procedure Loaded; override;
    property ButtonCount: Integer read GetButtonCount;
    property Buttons[Index: Integer]: TToolButton read GetButton;
    property Images: TCustomImageList read FImages write SetImages;
    property DisabledImages: TCustomImageList read FDisabledImages write FDisabledImages;
    property HotImages: TCustomImageList read FHotImages write FHotImages;
    property ButtonWidth: Integer read FButtonWidth write SetButtonWidth;
    property ButtonHeight: Integer read FButtonHeight write SetButtonHeight;
    property Indent: Integer read FIndent write FIndent;
    property ShowCaptions: Boolean read FShowCaptions write SetShowCaptions;
    property List: Boolean read FList write SetList;
    property Flat: Boolean read FFlat write FFlat;
    property Wrapable: Boolean read FWrapable write FWrapable;
    property Transparent: Boolean read FTransparent write FTransparent;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
    property Menu: TMainMenu read FMenu write FMenu;
    property Canvas: TCanvas read GetCanvas;
  end;

  TRichEdit = class;

  TAttributeType = (atSelected, atDefaultText);
  TConsistentAttribute = (caBold, caColor, caFace, caItalic, caSize, caStrikeOut, caUnderline, caProtected);
  TConsistentAttributes = set of TConsistentAttribute;

  { as the VCL's: a rich edit's text attributes - DefAttributes the whole text's (its font), SelAttributes the
    selection's (Android's spans over it) }
  TTextAttributes = class(TPersistent)
  private
    FRichEdit: TRichEdit;
    FType: TAttributeType;
    FColor: TColor;
    FName: string;
    FSize: Integer;
    FStyle: TFontStyles;
    procedure SetColor(Value: TColor);
    procedure SetName(const Value: string);
    procedure SetSize(Value: Integer);
    procedure SetStyle(Value: TFontStyles);
    function GetHeight: Integer;
    procedure SetHeight(Value: Integer);
    function GetConsistentAttributes: TConsistentAttributes;
    { what was set: the whole font, or a span over the selection }
    procedure Applied(Span: JObject);
  public
    constructor Create(AOwner: TRichEdit; AttributeType: TAttributeType);
    procedure Assign(Source: TPersistent); override;
    property Color: TColor read FColor write SetColor;
    property Name: string read FName write SetName;
    property Size: Integer read FSize write SetSize;
    property Height: Integer read GetHeight write SetHeight;
    property Style: TFontStyles read FStyle write SetStyle;
    property ConsistentAttributes: TConsistentAttributes read GetConsistentAttributes;
  end;

  TNumberingStyle = (nsNone, nsBullet);

  { as the VCL's: a rich edit's paragraph - its Alignment the text's; the indents and numbering kept }
  TParaAttributes = class(TPersistent)
  private
    FRichEdit: TRichEdit;
    FAlignment: TAlignment;
    FFirstIndent, FLeftIndent, FRightIndent: Longint;
    FNumbering: TNumberingStyle;
    procedure SetAlignment(Value: TAlignment);
  public
    constructor Create(AOwner: TRichEdit);
    property Alignment: TAlignment read FAlignment write SetAlignment;
    property FirstIndent: Longint read FFirstIndent write FFirstIndent;
    property LeftIndent: Longint read FLeftIndent write FLeftIndent;
    property RightIndent: Longint read FRightIndent write FRightIndent;
    property Numbering: TNumberingStyle read FNumbering write FNumbering;
  end;

  TSearchType = (stWholeWord, stMatchCase);
  TSearchTypes = set of TSearchType;

  { as the VCL's: a memo whose text takes attributes - colour, face, size, style - over its selection, and the
    paragraph's alignment. Its Lines are text: a file of rich text format loads as its text with PlainText or not }
  TRichEdit = class(TMemo)
  private
    FDefAttributes, FSelAttributes: TTextAttributes;
    FParagraph: TParaAttributes;
    FPlainText, FHideScrollBars, FWantTabs: Boolean;
    FOnSelectionChange: TNotifyEvent;
    procedure SetDefAttributes(Value: TTextAttributes);
    procedure SetSelAttributes(Value: TTextAttributes);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the position of SearchStr from StartPos within SearchLength characters (-1: not there) }
    function FindText(const SearchStr: string; StartPos, SearchLength: Integer; Options: TSearchTypes): Integer;
    property DefAttributes: TTextAttributes read FDefAttributes write SetDefAttributes;
    property SelAttributes: TTextAttributes read FSelAttributes write SetSelAttributes;
    property Paragraph: TParaAttributes read FParagraph;
    property PlainText: Boolean read FPlainText write FPlainText;
    property HideScrollBars: Boolean read FHideScrollBars write FHideScrollBars;
    property WantTabs: Boolean read FWantTabs write FWantTabs;
    property OnSelectionChange: TNotifyEvent read FOnSelectionChange write FOnSelectionChange;
  end;

  TCalDayOfWeek = (dowMonday, dowTuesday, dowWednesday, dowThursday, dowFriday, dowSaturday, dowSunday,
    dowLocaleDefault);

  { as the VCL's: a month - its title between the arrows to the month before and after, the weekdays, six weeks of
    days (the other months' faded), Date's day in Material's primary circle, today's circled, the Today line under
    them -; a tap on an arrow shows the month before or after, a tap on a day chooses it (OnClick) }
  TMonthCalendar = class(TDrawnControl)
  private
    FDate, FMinDate, FMaxDate, FEndDate: TDateTime;
    FShown: TDateTime;             // the first day of the month shown
    FFirstDayOfWeek: TCalDayOfWeek;
    FShowToday, FShowTodayCircle, FWeekNumbers, FMultiSelect, FAutoSize: Boolean;
    FMaxSelectRange: Integer;
    procedure SetDate(Value: TDateTime);
    procedure SetFirstDayOfWeek(Value: TCalDayOfWeek);
    { the rows' height and the grid's top: the title, the weekdays, six weeks, the Today line }
    function RowH: Integer;
    function FirstShown: TDateTime;
  protected
    procedure Paint; override;
    function NeedsClicks: Boolean; override;
    function WantsTouches: Boolean; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    property Date: TDateTime read FDate write SetDate;
    property EndDate: TDateTime read FEndDate write FEndDate;
    property MinDate: TDateTime read FMinDate write FMinDate;
    property MaxDate: TDateTime read FMaxDate write FMaxDate;
    property FirstDayOfWeek: TCalDayOfWeek read FFirstDayOfWeek write SetFirstDayOfWeek;
    property ShowToday: Boolean read FShowToday write FShowToday;
    property ShowTodayCircle: Boolean read FShowTodayCircle write FShowTodayCircle;
    property WeekNumbers: Boolean read FWeekNumbers write FWeekNumbers;
    property MultiSelect: Boolean read FMultiSelect write FMultiSelect;
    property MaxSelectRange: Integer read FMaxSelectRange write FMaxSelectRange;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
  end;

  THeaderControl = class;

  THeaderSectionStyle = (hsText, hsOwnerDraw);
  TSectionTrackState = (tsTrackBegin, tsTrackMove, tsTrackEnd);

  { as the VCL's: a header's section - its text, width and the limits of a drag }
  THeaderSection = class(TCollectionItem)
  private
    FText: string;
    FWidth, FMinWidth, FMaxWidth, FImageIndex: Integer;
    FAlignment: TAlignment;
    FAllowClick, FAutoSize: Boolean;
    FStyle: THeaderSectionStyle;
    procedure SetText(const Value: string);
    procedure SetWidth(Value: Integer);
    procedure SetAlignment(Value: TAlignment);
    function GetLeft: Integer;
    function GetRight: Integer;
  public
    constructor Create(Collection: TCollection); override;
    property Left: Integer read GetLeft;
    property Right: Integer read GetRight;
    property Text: string read FText write SetText;
    property Width: Integer read FWidth write SetWidth;
    property MinWidth: Integer read FMinWidth write FMinWidth;
    property MaxWidth: Integer read FMaxWidth write FMaxWidth;
    property Alignment: TAlignment read FAlignment write SetAlignment;
    property AllowClick: Boolean read FAllowClick write FAllowClick;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
    property ImageIndex: Integer read FImageIndex write FImageIndex;
    property Style: THeaderSectionStyle read FStyle write FStyle;
  end;

  THeaderSections = class(TCollection)
  private
    FHeaderControl: THeaderControl;
    function GetItem(Index: Integer): THeaderSection;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(HeaderControl: THeaderControl);
    function Add: THeaderSection;
    property Items[Index: Integer]: THeaderSection read GetItem; default;
  end;

  TSectionNotifyEvent = procedure(HeaderControl: THeaderControl; Section: THeaderSection) of object;
  TSectionTrackEvent = procedure(HeaderControl: THeaderControl; Section: THeaderSection; Width: Integer;
    State: TSectionTrackState) of object;

  { as the VCL's: a header's sections side by side - their texts where Windows' header has them, a line between them,
    one under them -; a tap on a section is OnSectionClick, a drag of the line after it sizes it (OnSectionTrack, then
    OnSectionResize) }
  THeaderControl = class(TDrawnControl)
  private
    FSections: THeaderSections;
    FResizing: Integer;            // the section a drag sizes (-1: none)
    FDragFrom, FDragWidth: Integer;
    FHotTrack, FDragReorder, FFullDrag: Boolean;
    FOnSectionClick, FOnSectionResize: TSectionNotifyEvent;
    FOnSectionTrack: TSectionTrackEvent;
    function SectionAt(X: Integer; Edge: Boolean): Integer;
  protected
    procedure Paint; override;
    function WantsTouches: Boolean; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Sections: THeaderSections read FSections;
    property HotTrack: Boolean read FHotTrack write FHotTrack;
    property DragReorder: Boolean read FDragReorder write FDragReorder;
    property FullDrag: Boolean read FFullDrag write FFullDrag;
    property OnSectionClick: TSectionNotifyEvent read FOnSectionClick write FOnSectionClick;
    property OnSectionResize: TSectionNotifyEvent read FOnSectionResize write FOnSectionResize;
    property OnSectionTrack: TSectionTrackEvent read FOnSectionTrack write FOnSectionTrack;
  end;

  TListView = class;
  TListItems = class;

  TListColumn = class(TCollectionItem)
  private
    FCaption: string;
    FWidth: Integer;
    FAlignment: TAlignment;
    FAutoSize: Boolean;
    FImageIndex, FMinWidth, FMaxWidth, FTag: Integer;
    procedure SetCaption(const Value: string);
    procedure SetWidth(Value: Integer);
  public
    constructor Create(Collection: TCollection); override;
    property Caption: string read FCaption write SetCaption;
    property Width: Integer read FWidth write SetWidth;
    property Alignment: TAlignment read FAlignment write FAlignment;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
    property ImageIndex: Integer read FImageIndex write FImageIndex;
    property MinWidth: Integer read FMinWidth write FMinWidth;
    property MaxWidth: Integer read FMaxWidth write FMaxWidth;
    property Tag: Integer read FTag write FTag;
  end;

  TListColumns = class(TCollection)
  private
    FOwner: TListView;
    function GetItem(Index: Integer): TListColumn;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TListView);
    function Add: TListColumn;
    property Items[Index: Integer]: TListColumn read GetItem; default;
  end;

  TListItem = class(TPersistent)
  private
    FOwner: TListItems;
    FCaption: string;
    FSubItems: TStrings;
    FData: Pointer;
    FImageIndex, FStateIndex, FOverlayIndex: Integer;
    FChecked: Boolean;
    procedure SetCaption(const Value: string);
    function GetIndex: Integer;
    function GetSelected: Boolean;
    procedure SetSelected(Value: Boolean);
    procedure SubItemsChanged(Sender: TObject);
  public
    constructor Create(AOwner: TListItems);
    procedure Delete;
    property Caption: string read FCaption write SetCaption;
    property SubItems: TStrings read FSubItems;
    property Data: Pointer read FData write FData;
    property Index: Integer read GetIndex;
    property Selected: Boolean read GetSelected write SetSelected;
    property Checked: Boolean read FChecked write FChecked;
    property ImageIndex: Integer read FImageIndex write FImageIndex;
    property StateIndex: Integer read FStateIndex write FStateIndex;
    property OverlayIndex: Integer read FOverlayIndex write FOverlayIndex;
    property Owner: TListItems read FOwner;
  end;

  TListItems = class(TPersistent)
  private
    FOwner: TListView;
    FItems: TList;
    FUpdateCount: Integer;
    function GetCount: Integer;
    function GetItem(Index: Integer): TListItem;
    procedure Changed;
  public
    constructor Create(AOwner: TListView);
    function Add: TListItem;
    function Insert(Index: Integer): TListItem;
    procedure Delete(Index: Integer);
    procedure Clear;
    procedure BeginUpdate;
    procedure EndUpdate;
    function IndexOf(Value: TListItem): Integer;
    property Count: Integer read GetCount;
    property Item[Index: Integer]: TListItem read GetItem; default;
    property Owner: TListView read FOwner;
  end;

  TLVSelectItemEvent = procedure(Sender: TObject; Item: TListItem; Selected: Boolean) of object;
  TItemChange = (ctText, ctImage, ctState);
  TLVChangeEvent = procedure(Sender: TObject; Item: TListItem; Change: TItemChange) of object;

  { a row's tap, to its list view }
  TListViewRow = class(TObject, JOnClickListener)
  public
    List: TListView;
    Index: Integer;
    procedure onClick(V: JView);
  end;

  TListView = class(TControl)
  private
    FColumns: TListColumns;
    FItems: TListItems;
    FViewStyle: TViewStyle;
    FItemIndex: Integer;
    FRowSelect, FGridLines, FShowColumnHeaders, FReadOnly, FHideSelection, FCheckboxes, FMultiSelect: Boolean;
    FHeader, FRows: JFrameLayout;
    FOnSelectItem: TLVSelectItemEvent;
    FOnChange: TLVChangeEvent;
    function GetSelected: TListItem;
    procedure SetSelected(Value: TListItem);
    procedure SetItemIndex(Value: Integer);
    procedure SetViewStyle(Value: TViewStyle);
    procedure SetShowColumnHeaders(Value: Boolean);
    procedure SetGridLines(Value: Boolean);
    { a text at X .. X + W of a row or the header, as Windows' list view places it in its column }
    function Cell(Parent: JFrameLayout; const Text: string; X, Y, W, H: Integer; Alignment: TAlignment): JTextView;
  protected
    function CreateView(Ctx: JContext): JView; override;
    procedure UpdateView; override;
    function NeedsClicks: Boolean; override;
    { the header's captions and a row per item - its caption and subitems in the columns -, the selected one in
      Material's colours of a selection }
    procedure ShowItems;
    procedure Chosen(Index: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    property Columns: TListColumns read FColumns;
    property Items: TListItems read FItems;
    property ViewStyle: TViewStyle read FViewStyle write SetViewStyle;
    property ItemIndex: Integer read FItemIndex write SetItemIndex;
    property Selected: TListItem read GetSelected write SetSelected;
    property RowSelect: Boolean read FRowSelect write FRowSelect;
    property GridLines: Boolean read FGridLines write SetGridLines;
    property ShowColumnHeaders: Boolean read FShowColumnHeaders write SetShowColumnHeaders;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property HideSelection: Boolean read FHideSelection write FHideSelection;
    property Checkboxes: Boolean read FCheckboxes write FCheckboxes;
    property MultiSelect: Boolean read FMultiSelect write FMultiSelect;
    property OnSelectItem: TLVSelectItemEvent read FOnSelectItem write FOnSelectItem;
    property OnChange: TLVChangeEvent read FOnChange write FOnChange;
  end;

implementation

const
  { the parts' geometry in form pixels, as the form designer (Windows' common controls with themes) places them: a
    track bar's track from its ends and its line's place; a status bar panel's text inset and its drop under the bar's
    middle; a page control's tab strip, a tab's text inset and an inactive tab's text lower than the active one's, the
    sheets' client area inside it; a list view's header and rows }
  TrackInset = 11;
  TrackLine = 11;
  TrackThumb = 8;
  TickGap = 14;
  PanelInset = 2;
  PanelDrop = 2;
  TabDrop = 2;
  TabStrip = 20;
  TabInset = 6;
  SheetLeft = 4;
  SheetTop = 24;
  SheetTopNoTabs = 6;
  SheetRight = 4;
  SheetBottom = 4;
  HeaderHeight = 24;
  RowHeight = 17;
  CellInset = 6;


{ ---- TTreeNode ---- }

const
  { a tree's rows, in form pixels, as Windows' with the form's font: their height, the field's border, the text after its
    column, the lines' and the button's middle in a column }
  TreeRow = 16;
  TreeBorder = 2;
  TreeTextGap = 5;
  TreeLine = 12;

constructor TTreeNode.Create(AOwner: TTreeNodes);
begin
  inherited Create;
  FOwner := AOwner;
  FChildren := TList.Create;
  FImageIndex := -1;
  FSelectedIndex := -1;
  FStateIndex := -1;
  FOverlayIndex := -1;
end;

destructor TTreeNode.Destroy;
begin
  DeleteChildren;
  FChildren.Free;
  inherited Destroy;
end;

function TTreeNode.Siblings: TList;
begin
  if FParent <> nil then Result := FParent.FChildren else Result := FOwner.FRoots;
end;

function TTreeNode.GetCount: Integer;
begin
  Result := FChildren.Count;
end;

function TTreeNode.GetItem(Index: Integer): TTreeNode;
begin
  Result := TTreeNode(FChildren[Index]);
end;

function TTreeNode.GetLevel: Integer;
var
  P: TTreeNode;
begin
  Result := 0;
  P := FParent;
  while P <> nil do
  begin
    Inc(Result);
    P := P.FParent;
  end;
end;

function TTreeNode.GetIndex: Integer;
begin
  Result := Siblings.IndexOf(Self);
end;

function TTreeNode.GetAbsoluteIndex: Integer;
var
  N: TTreeNode;
begin
  Result := 0;
  N := FOwner.GetFirstNode;
  while (N <> nil) and (N <> Self) do
  begin
    Inc(Result);
    N := N.GetNext;
  end;
end;

function TTreeNode.GetTreeView: TTreeView;
begin
  Result := FOwner.FOwner;
end;

function TTreeNode.GetSelected: Boolean;
begin
  Result := TreeView.FSelected = Self;
end;

procedure TTreeNode.SetSelected(Value: Boolean);
begin
  if Value then TreeView.Selected := Self
  else if Selected then TreeView.Selected := nil;
end;

procedure TTreeNode.SetText(const Value: string);
begin
  FText := Value;
  FOwner.Changed;
end;

procedure TTreeNode.SetExpanded(Value: Boolean);
begin
  if Value = FExpanded then Exit;
  FExpanded := Value;
  FOwner.Changed;
end;

function TTreeNode.GetHasChildren: Boolean;
begin
  Result := FHasChildren or (FChildren.Count > 0);
end;

procedure TTreeNode.SetHasChildren(Value: Boolean);
begin
  FHasChildren := Value;
  FOwner.Changed;
end;

procedure TTreeNode.Delete;
begin
  FOwner.Delete(Self);
end;

procedure TTreeNode.DeleteChildren;
begin
  while FChildren.Count > 0 do TTreeNode(FChildren.Last).Delete;
end;

procedure TTreeNode.Expand(Recurse: Boolean);
var
  I: Integer;
begin
  Expanded := True;
  if Recurse then
    for I := 0 to Count - 1 do Item[I].Expand(True);
end;

procedure TTreeNode.Collapse(Recurse: Boolean);
var
  I: Integer;
begin
  Expanded := False;
  if Recurse then
    for I := 0 to Count - 1 do Item[I].Collapse(True);
end;

function TTreeNode.GetFirstChild: TTreeNode;
begin
  if FChildren.Count > 0 then Result := TTreeNode(FChildren[0]) else Result := nil;
end;

function TTreeNode.GetLastChild: TTreeNode;
begin
  if FChildren.Count > 0 then Result := TTreeNode(FChildren.Last) else Result := nil;
end;

function TTreeNode.GetNextSibling: TTreeNode;
var
  L: TList;
  I: Integer;
begin
  L := Siblings;
  I := L.IndexOf(Self);
  if (I >= 0) and (I < L.Count - 1) then Result := TTreeNode(L[I + 1]) else Result := nil;
end;

function TTreeNode.GetPrevSibling: TTreeNode;
var
  L: TList;
  I: Integer;
begin
  L := Siblings;
  I := L.IndexOf(Self);
  if I > 0 then Result := TTreeNode(L[I - 1]) else Result := nil;
end;

function TTreeNode.GetNext: TTreeNode;
var
  N: TTreeNode;
begin
  Result := GetFirstChild;
  if Result <> nil then Exit;
  N := Self;
  while (N <> nil) and (Result = nil) do
  begin
    Result := N.GetNextSibling;
    N := N.FParent;
  end;
end;

function TTreeNode.IndexOf(Value: TTreeNode): Integer;
begin
  Result := FChildren.IndexOf(Value);
end;

function TTreeNode.HasAsParent(Value: TTreeNode): Boolean;
var
  P: TTreeNode;
begin
  Result := False;
  P := FParent;
  while (P <> nil) and not Result do
  begin
    Result := P = Value;
    P := P.FParent;
  end;
end;

{ ---- TTreeNodes ---- }

constructor TTreeNodes.Create(AOwner: TTreeView);
begin
  inherited Create;
  FOwner := AOwner;
  FRoots := TList.Create;
end;

destructor TTreeNodes.Destroy;
begin
  Clear;
  FRoots.Free;
  inherited Destroy;
end;

procedure TTreeNodes.Changed;
begin
  if FUpdateCount = 0 then FOwner.Changed;
end;

procedure TTreeNodes.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TTreeNodes.EndUpdate;
begin
  Dec(FUpdateCount);
  Changed;
end;

function TTreeNodes.AddAt(Parent: TTreeNode; Index: Integer; const S: string; Ptr: Pointer): TTreeNode;
var
  L: TList;
begin
  Result := TTreeNode.Create(Self);
  Result.FParent := Parent;
  Result.FText := S;
  Result.FData := Ptr;
  if Parent <> nil then L := Parent.FChildren else L := FRoots;
  if (Index < 0) or (Index > L.Count) then L.Add(Result) else L.Insert(Index, Result);
  Changed;
end;

function TTreeNodes.Add(Sibling: TTreeNode; const S: string): TTreeNode;
begin
  Result := AddObject(Sibling, S, nil);
end;

function TTreeNodes.AddObject(Sibling: TTreeNode; const S: string; Ptr: Pointer): TTreeNode;
begin
  if Sibling <> nil then Result := AddAt(Sibling.FParent, -1, S, Ptr) else Result := AddAt(nil, -1, S, Ptr);
end;

function TTreeNodes.AddFirst(Sibling: TTreeNode; const S: string): TTreeNode;
begin
  if Sibling <> nil then Result := AddAt(Sibling.FParent, 0, S, nil) else Result := AddAt(nil, 0, S, nil);
end;

function TTreeNodes.AddChild(Parent: TTreeNode; const S: string): TTreeNode;
begin
  Result := AddAt(Parent, -1, S, nil);
end;

function TTreeNodes.AddChildObject(Parent: TTreeNode; const S: string; Ptr: Pointer): TTreeNode;
begin
  Result := AddAt(Parent, -1, S, Ptr);
end;

function TTreeNodes.AddChildFirst(Parent: TTreeNode; const S: string): TTreeNode;
begin
  Result := AddAt(Parent, 0, S, nil);
end;

function TTreeNodes.Insert(Sibling: TTreeNode; const S: string): TTreeNode;
begin
  if Sibling = nil then Result := AddAt(nil, -1, S, nil)
  else Result := AddAt(Sibling.FParent, Sibling.Index, S, nil);
end;

procedure TTreeNodes.Delete(Node: TTreeNode);
begin
  if (FOwner.FSelected = Node) or ((FOwner.FSelected <> nil) and FOwner.FSelected.HasAsParent(Node)) then
    FOwner.FSelected := nil;
  Node.Siblings.Remove(Node);
  Node.Free;
  Changed;
end;

procedure TTreeNodes.Clear;
begin
  BeginUpdate;
  try
    while FRoots.Count > 0 do Delete(TTreeNode(FRoots.Last));
  finally
    EndUpdate;
  end;
end;

function TTreeNodes.GetFirstNode: TTreeNode;
begin
  if FRoots.Count > 0 then Result := TTreeNode(FRoots[0]) else Result := nil;
end;

function TTreeNodes.GetCount: Integer;
var
  N: TTreeNode;
begin
  Result := 0;
  N := GetFirstNode;
  while N <> nil do
  begin
    Inc(Result);
    N := N.GetNext;
  end;
end;

function TTreeNodes.GetNode(Index: Integer): TTreeNode;
begin
  Result := GetFirstNode;
  while (Result <> nil) and (Index > 0) do
  begin
    Dec(Index);
    Result := Result.GetNext;
  end;
end;

{ ---- TTreeView ---- }


constructor TTreeView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 121;
  Height := 97;
  Color := clWindow;
  FItems := TTreeNodes.Create(Self);
  FIndent := 19;
  FShowButtons := True;
  FShowLines := True;
  FShowRoot := True;
  FHideSelection := True;
end;

destructor TTreeView.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TTreeView.UpdateView;
begin
  inherited UpdateView;
  if View = nil then Exit;
  View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
end;

procedure TTreeView.Changed;
begin
  Clamp;
  Invalidate;
end;

procedure TTreeView.Clamp;
var
  L: TList;
  Most: Integer;
begin
  L := TList.Create;
  try
    ShownNodes(L);
    Most := L.Count * TreeRow - (Height - 2 * TreeBorder);
  finally
    L.Free;
  end;
  if FScrollY > Most then FScrollY := Most;
  if FScrollY < 0 then FScrollY := 0;
end;

function TTreeView.WantsTouches: Boolean;
begin
  Result := True;
end;

procedure TTreeView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDownY := Y;
  FLastY := Y;
  FMoved := False;
end;

{ a drag scrolls the rows (a few pixels' move is still a tap) }
procedure TTreeView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Old: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not FMoved and (Abs(Y - FDownY) < 4) then Exit;
  FMoved := True;
  Old := FScrollY;
  Inc(FScrollY, FLastY - Y);
  FLastY := Y;
  Clamp;
  if FScrollY <> Old then Invalidate;
end;

procedure TTreeView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if not FMoved then Tapped(X, Y);
end;

procedure TTreeView.ShownNodes(List: TList);
var
  N, P: TTreeNode;
  Shown: Boolean;
begin
  N := FItems.GetFirstNode;
  while N <> nil do
  begin
    Shown := True;
    P := N.FParent;
    while (P <> nil) and Shown do
    begin
      Shown := P.FExpanded;
      P := P.FParent;
    end;
    if Shown then List.Add(N);
    N := N.GetNext;
  end;
end;

function TTreeView.Column(N: TTreeNode): Integer;
begin
  Result := N.Level;
  if not FShowRoot then Dec(Result);
end;

procedure TTreeView.SetIndent(Value: Integer);
begin
  FIndent := Value;
  Changed;
end;

procedure TTreeView.SetShowLines(Value: Boolean);
begin
  FShowLines := Value;
  Changed;
end;

procedure TTreeView.SetSelected(Value: TTreeNode);
var
  Allow: Boolean;
begin
  if Value = FSelected then Exit;
  Allow := True;
  if Assigned(FOnChanging) then FOnChanging(Self, Value, Allow);
  if not Allow then Exit;
  FSelected := Value;
  Invalidate;
  if Assigned(FOnChange) then FOnChange(Self, Value);
end;

procedure TTreeView.Toggle(N: TTreeNode);
var
  Allow: Boolean;
begin
  Allow := True;
  if N.FExpanded then
  begin
    if Assigned(FOnCollapsing) then FOnCollapsing(Self, N, Allow);
    if not Allow then Exit;
    N.Expanded := False;
    if Assigned(FOnCollapsed) then FOnCollapsed(Self, N);
  end
  else
  begin
    if Assigned(FOnExpanding) then FOnExpanding(Self, N, Allow);
    if not Allow then Exit;
    N.Expanded := True;
    if Assigned(FOnExpanded) then FOnExpanded(Self, N);
  end;
end;

procedure TTreeView.FullExpand;
var
  N: TTreeNode;
begin
  FItems.BeginUpdate;
  try
    N := FItems.GetFirstNode;
    while N <> nil do
    begin
      N.FExpanded := True;
      N := N.GetNext;
    end;
  finally
    FItems.EndUpdate;
  end;
end;

procedure TTreeView.FullCollapse;
var
  N: TTreeNode;
begin
  FItems.BeginUpdate;
  try
    N := FItems.GetFirstNode;
    while N <> nil do
    begin
      N.FExpanded := False;
      N := N.GetNext;
    end;
  finally
    FItems.EndUpdate;
  end;
end;

function TTreeView.GetNodeAt(X, Y: Integer): TTreeNode;
var
  L: TList;
  R: Integer;
begin
  Result := nil;
  L := TList.Create;
  try
    ShownNodes(L);
    R := (Y - TreeBorder + FScrollY) div TreeRow;
    if (Y >= TreeBorder) and (R < L.Count) then Result := TTreeNode(L[R]);
  finally
    L.Free;
  end;
end;

{ X, Y of the control: a node's button expands or collapses it, its row selects it (OnClick too) }
procedure TTreeView.Tapped(X, Y: Integer);
var
  L: TList;
  R, C, FX: Integer;
  N: TTreeNode;
begin
  if not Enabled or (Y < TreeBorder) then Exit;
  L := TList.Create;
  try
    ShownNodes(L);
    R := (Y - TreeBorder + FScrollY) div TreeRow;
    if (R < 0) or (R >= L.Count) then Exit;
    N := TTreeNode(L[R]);
  finally
    L.Free;
  end;
  FX := X - TreeBorder;
  C := Column(N);
  if FShowButtons and N.HasChildren and (C >= 0) and (FX >= C * FIndent) and (FX < (C + 1) * FIndent) then
    Toggle(N)
  else
  begin
    Selected := N;
    if FAutoExpand and N.HasChildren and not N.FExpanded then Toggle(N);
    Click;
  end;
end;

{ the rows: the lines of Windows' tree, dotted, from a node to its siblings and children; a button's Material arrow,
  right when collapsed, down when expanded; the text after its column, the selected one's in Material's colours of a
  selection }
procedure TTreeView.Paint;
var
  L: TList;
  I, C, X, Y, Mid, TX, LX, A: Integer;
  N, P: TTreeNode;
  Mark: TMarkDrawable;
begin
  L := TList.Create;
  try
    ShownNodes(L);
    { inside the border, the rows scrolled; the positions below are the rows', from the border on }
    Canvas.Handle.clipRect(TreeBorder, TreeBorder, Width - TreeBorder, Height - TreeBorder);
    Canvas.Handle.translate(TreeBorder, TreeBorder - FScrollY);
    Canvas.Brush.Style := bsClear;
    for I := 0 to L.Count - 1 do
    begin
      N := TTreeNode(L[I]);
      Y := I * TreeRow;
      if (Y + TreeRow < FScrollY) or (Y > FScrollY + Height) then Continue;
      Mid := Y + TreeRow div 2;
      C := Column(N);
      TX := (C + 1) * FIndent + TreeTextGap;
      if C < 0 then TX := TreeTextGap;
      LX := TX;
      if (FImages <> nil) and (N.FImageIndex >= 0) then
      begin
        if (N = FSelected) and (N.FSelectedIndex >= 0) then A := N.FSelectedIndex else A := N.FImageIndex;
        FImages.Draw(Canvas, TX - 2, Y + (TreeRow - FImages.Height) div 2, A, Enabled);
        Inc(TX, FImages.Width + 1);
      end;
      if N = FSelected then
      begin
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := ArgbToColor(ThemeColor(trSecondaryContainer));
        Canvas.FillRect(Rect(TX - 2, Y, TX + Canvas.TextWidth(N.FText) + 2, Y + TreeRow));
        Canvas.Brush.Style := bsClear;
      end;
      if FShowLines and (C >= 0) then
      begin
        Canvas.Pen.Color := ArgbToColor(ThemeColor(trOutline));
        Canvas.Pen.Width := 1;
        Canvas.Pen.Style := psDot;
        X := C * FIndent + TreeLine;
        { to the node, up to the one before it, down to the next sibling }
        Canvas.MoveTo(X, Mid);
        Canvas.LineTo(LX - 3, Mid);
        if (N.GetPrevSibling <> nil) or (N.FParent <> nil) then
        begin
          Canvas.MoveTo(X, Y);
          Canvas.LineTo(X, Mid);
        end;
        if N.GetNextSibling <> nil then
        begin
          Canvas.MoveTo(X, Mid);
          Canvas.LineTo(X, Y + TreeRow);
        end;
        { the lines of its parents that go on below it }
        P := N.FParent;
        while P <> nil do
        begin
          A := Column(P);
          if (A >= 0) and (P.GetNextSibling <> nil) then
          begin
            Canvas.MoveTo(A * FIndent + TreeLine, Y);
            Canvas.LineTo(A * FIndent + TreeLine, Y + TreeRow);
          end;
          P := P.FParent;
        end;
        Canvas.Pen.Style := psSolid;
      end;
      if FShowButtons and N.HasChildren and (C >= 0) then
      begin
        Mark := TMarkDrawable.Create;
        if N.FExpanded then Mark.Kind := mkArrow else Mark.Kind := mkArrowRight;
        if Enabled then Mark.Accent := ThemeColor(trOnSurfaceVariant)
        else Mark.Accent := Faded(ThemeColor(trOnSurface), 38);
        X := C * FIndent + TreeLine;
        { the line under it hidden: the field's colour behind the arrow }
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := Color;
        Canvas.FillRect(Rect(X - 5, Mid - 5, X + 6, Mid + 6));
        Canvas.Brush.Style := bsClear;
        { 20 wide: the triangle 8 across, as wide as Windows' button }
        Mark.setBounds(X - 10, Mid - 10, X + 10, Mid + 10);
        Mark.draw(Canvas.Handle);
      end;
      if N = FSelected then Canvas.Font.Color := ArgbToColor(ThemeColor(trOnSecondaryContainer))
      else if Enabled then Canvas.Font.Color := Font.Color
      else Canvas.Font.Color := ArgbToColor(Faded(ColorToArgb(Font.Color), 38));
      Canvas.TextOut(TX, Y + (TreeRow - Canvas.TextHeight(N.FText)) div 2, N.FText);
    end;
  finally
    L.Free;
  end;
end;

{ ---- TDateTimePicker ---- }

{ a date-time picker's Format - Windows' codes: d M y h H m s t and 'text' - as FormatDateTime's }
function PickerFormat(const F: string): string;
var
  I, N: Integer;
  C: Char;
begin
  Result := '';
  I := 1;
  while I <= Length(F) do
  begin
    C := F[I];
    if C = '''' then
    begin
      N := I + 1;
      while (N <= Length(F)) and (F[N] <> '''') do Inc(N);
      Result := Result + '"' + Copy(F, I + 1, N - I - 1) + '"';
      I := N + 1;
      Continue;
    end;
    N := I;
    while (N <= Length(F)) and (F[N] = C) do Inc(N);
    N := N - I;
    case C of
      'd': Result := Result + StringOfChar('d', N);
      'M': Result := Result + StringOfChar('m', N);
      'y': if N <= 2 then Result := Result + 'yy' else Result := Result + 'yyyy';
      'h', 'H': Result := Result + StringOfChar('h', N);
      'm': Result := Result + StringOfChar('n', N);
      's': Result := Result + StringOfChar('s', N);
      't': Result := Result + 'ampm';
    else
      Result := Result + '"' + StringOfChar(C, N) + '"';
    end;
    Inc(I, N);
  end;
end;

constructor TDateTimePicker.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 186;
  Height := 21;
  Color := clWindow;
  FDateTime := Now;
  FChecked := True;
end;

function TDateTimePicker.CreateView(Ctx: JContext): JView;
begin
  FField := TArrowField.Create;
  Result := FField.Make(Ctx);
end;

procedure TDateTimePicker.UpdateView;
begin
  inherited UpdateView;
  if (View <> nil) and (FField <> nil) then FField.Show(Self, Shown);
end;

function TDateTimePicker.DeviceHeight: Integer;
begin
  Result := NaturalHeight;
end;

function TDateTimePicker.NeedsClicks: Boolean;
begin
  Result := True;
end;

function TDateTimePicker.Shown: string;
begin
  if FFormat <> '' then Result := FormatDateTime(PickerFormat(FFormat), FDateTime)
  else if FKind = dtkTime then Result := FormatDateTime(LongTimeFormat, FDateTime)
  else if FDateFormat = dfLong then Result := FormatDateTime(LongDateFormat, FDateTime)
  else Result := FormatDateTime(ShortDateFormat, FDateTime);
end;

function TDateTimePicker.GetDate: TDate;
begin
  Result := Trunc(FDateTime);
end;

procedure TDateTimePicker.SetDate(Value: TDate);
begin
  SetDateTime(Trunc(Value) + Frac(FDateTime));
end;

function TDateTimePicker.GetTime: TTime;
begin
  Result := Frac(FDateTime);
end;

procedure TDateTimePicker.SetTime(Value: TTime);
begin
  SetDateTime(Trunc(FDateTime) + Frac(Value));
end;

procedure TDateTimePicker.SetDateTime(Value: TDateTime);
begin
  FDateTime := Value;
  UpdateView;
end;

procedure TDateTimePicker.SetKind(Value: TDateTimeKind);
begin
  FKind := Value;
  UpdateView;
end;

procedure TDateTimePicker.SetFormat(const Value: string);
begin
  FFormat := Value;
  UpdateView;
end;

procedure TDateTimePicker.SetDateFormat(Value: TDTDateFormat);
begin
  FDateFormat := Value;
  UpdateView;
end;

procedure TDateTimePicker.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TDateTimePicker.Click;
var
  Y, M, D, H, N, S, Ms: Word;
  Dlg: JDatePickerDialog;
begin
  inherited Click;
  if not Enabled then Exit;
  if Assigned(FOnDropDown) then FOnDropDown(Self);
  if FKind = dtkDate then
  begin
    DecodeDate(FDateTime, Y, M, D);
    Dlg := JDatePickerDialog.Create(AndroidActivity, Self, Y, M - 1, D);
    if FMinDate > 0 then Dlg.getDatePicker.setMinDate(Round((Trunc(FMinDate) - 25569) * 86400000.0));
    if FMaxDate > 0 then Dlg.getDatePicker.setMaxDate(Round((Trunc(FMaxDate) - 25569) * 86400000.0));
    Dlg.show;
  end
  else
  begin
    DecodeTime(FDateTime, H, N, S, Ms);
    JTimePickerDialog.Create(AndroidActivity, Self, H, N, JDateFormat.is24HourFormat(AndroidActivity)).show;
  end;
end;

procedure TDateTimePicker.onDateSet(View: JDatePicker; Year, Month, DayOfMonth: Integer);
begin
  SetDate(EncodeDate(Year, Month + 1, DayOfMonth));
  Change;
  if Assigned(FOnCloseUp) then FOnCloseUp(Self);
end;

procedure TDateTimePicker.onTimeSet(View: JTimePicker; HourOfDay, Minute: Integer);
begin
  SetTime(EncodeTime(HourOfDay, Minute, 0, 0));
  Change;
  if Assigned(FOnCloseUp) then FOnCloseUp(Self);
end;

{ ---- TUpDown ---- }

procedure TUpDownRepeat.run;
begin
  if not Active or (UpDown.FPressed = 0) then Exit;
  if UpDown.FPressed = 1 then UpDown.Step(btNext) else UpDown.Step(btPrev);
  PostRunnable(Self, 100);
end;

constructor TUpDown.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 17;
  Height := 25;
  FMax := 100;
  FIncrement := 1;
  FThousands := True;
  FArrowKeys := True;
  FAlignButton := udRight;
  FOrientation := udVertical;
end;

procedure TUpDown.SetMin(Value: Integer);
begin
  FMin := Value;
  if FPosition < FMin then Position := FMin;
end;

procedure TUpDown.SetMax(Value: Integer);
begin
  FMax := Value;
  if FPosition > FMax then Position := FMax;
end;

procedure TUpDown.SetPosition(Value: Integer);
begin
  if Value < FMin then Value := FMin;
  if Value > FMax then Value := FMax;
  FPosition := Value;
  ShowPosition;
end;

procedure TUpDown.SetAssociate(Value: TControl);
begin
  FAssociate := Value;
  ShowPosition;
end;

procedure TUpDown.SetOrientation(Value: TUDOrientation);
begin
  FOrientation := Value;
  Changed;
end;

procedure TUpDown.ShowPosition;
begin
  if not (FAssociate is TCustomEdit) then Exit;
  if FThousands and ((FPosition >= 1000) or (FPosition <= -1000)) then
    TCustomEdit(FAssociate).Text := Format('%.0n', [FPosition * 1.0])
  else
    TCustomEdit(FAssociate).Text := IntToStr(FPosition);
end;

procedure TUpDown.Step(Button: TUDBtnType);
var
  Allow: Boolean;
  P: Integer;
begin
  Allow := True;
  if Assigned(FOnChanging) then FOnChanging(Self, Allow);
  if not Allow then Exit;
  { a number typed into the edit counts, as Windows' buddy's }
  P := FPosition;
  if FAssociate is TCustomEdit then
    P := StrToIntDef(StringReplace(TCustomEdit(FAssociate).Text, ThousandSeparator, '', [rfReplaceAll]), P);
  if Button = btNext then Inc(P, FIncrement) else Dec(P, FIncrement);
  if P > FMax then
    if FWrap then P := FMin else P := FMax;
  if P < FMin then
    if FWrap then P := FMax else P := FMin;
  Position := P;
  if Assigned(FOnClick) then FOnClick(Self, Button);
end;

function TUpDown.HalfAt(X, Y: Integer): Integer;
begin
  if FOrientation = udVertical then
  begin
    if Y < Height div 2 then Result := 1 else Result := 2;
  end
  else if X >= Width div 2 then Result := 1
  else Result := 2;
end;

function TUpDown.WantsTouches: Boolean;
begin
  Result := True;
end;

procedure TUpDown.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  FPressed := HalfAt(X, Y);
  Changed;
  if FPressed = 1 then Step(btNext) else Step(btPrev);
  StopRepeat;
  FRepeat := TUpDownRepeat.Create;
  FRepeat.UpDown := Self;
  FRepeat.Active := True;
  PostRunnable(FRepeat, 400);
end;

procedure TUpDown.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  StopRepeat;
  FPressed := 0;
  Changed;
end;

procedure TUpDown.StopRepeat;
begin
  if FRepeat <> nil then FRepeat.Active := False;
  FRepeat := nil;
end;

{ an outlined field split in two by a line, the held half in Material's pressed colour, an arrow in each half's middle }
procedure TUpDown.Paint;
var
  Mark: TMarkDrawable;
  W, H, S, I: Integer;
  Half: TRect;
  Line, Ink: Integer;
begin
  W := Width;
  H := Height;
  if Enabled then
  begin
    Line := ThemeColor(trOutline);
    Ink := ThemeColor(trOnSurfaceVariant);
  end
  else
  begin
    Line := ThemeColor(trOutlineVariant);
    Ink := Line;
  end;
  for I := 1 to 2 do
  begin
    if FOrientation = udVertical then
    begin
      if I = 1 then Half := Rect(0, 0, W, H div 2) else Half := Rect(0, H div 2, W, H);
    end
    else if I = 1 then Half := Rect(W div 2, 0, W, H)
    else Half := Rect(0, 0, W div 2, H);
    if FPressed = I then
    begin
      Canvas.Pen.Style := psClear;
      Canvas.Brush.Color := ArgbToColor(ThemeColor(trSecondaryContainer));
      Canvas.FillRect(Half);
    end;
    { the arrow's square: 12 form pixels - its triangle 5 long and in the square's middle, Windows' arrows' size whatever
      the button's }
    S := 12;
    Mark := TMarkDrawable.Create;
    if FOrientation = udVertical then
    begin
      if I = 1 then Mark.Kind := mkArrowUp else Mark.Kind := mkArrow;
    end
    else if I = 1 then Mark.Kind := mkArrowRight
    else Mark.Kind := mkArrowLeft;
    Mark.Accent := Ink;
    Mark.setBounds((Half.Left + Half.Right - S) div 2, (Half.Top + Half.Bottom - S) div 2,
      (Half.Left + Half.Right + S) div 2, (Half.Top + Half.Bottom + S) div 2);
    Mark.draw(Canvas.Handle);
  end;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := ArgbToColor(Line);
  Canvas.Pen.Width := 1;
  Canvas.Brush.Style := bsClear;
  Canvas.RoundRect(0, 0, W, H, FieldRadius * 2, FieldRadius * 2);
  if FOrientation = udVertical then
  begin
    Canvas.MoveTo(0, H div 2);
    Canvas.LineTo(W, H div 2);
  end
  else
  begin
    Canvas.MoveTo(W div 2, 0);
    Canvas.LineTo(W div 2, H);
  end;
end;

{ ---- TProgressBar ---- }

constructor TProgressBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 150;
  Height := 16;
  FMax := 100;
  FStep := 10;
end;

procedure TProgressBar.SetMin(Value: Integer);
begin
  FMin := Value;
  Changed;
end;

procedure TProgressBar.SetMax(Value: Integer);
begin
  FMax := Value;
  Changed;
end;

procedure TProgressBar.SetPosition(Value: Integer);
begin
  if Value < FMin then Value := FMin;
  if Value > FMax then Value := FMax;
  FPosition := Value;
  Changed;
end;

procedure TProgressBar.SetOrientation(Value: TProgressBarOrientation);
begin
  FOrientation := Value;
  Changed;
end;

{ as Windows': past Max it starts again at Min }
procedure TProgressBar.StepIt;
begin
  if FPosition + FStep > FMax then Position := FMin + (FPosition + FStep - FMax) else Position := FPosition + FStep;
end;

procedure TProgressBar.StepBy(Delta: Integer);
begin
  Position := FPosition + Delta;
end;

procedure TProgressBar.Paint;
var
  W, H, Done, R: Integer;
  Fill, Track: TColor;
begin
  W := Width;
  H := Height;
  if Enabled then
  begin
    Fill := ArgbToColor(ThemeColor(trPrimary));
    Track := ArgbToColor(ThemeColor(trSecondaryContainer));
  end
  else
  begin
    Fill := ArgbToColor(ThemeColor(trOutlineVariant));
    Track := ArgbToColor(ThemeColor(trOutlineVariant));
  end;
  Canvas.Pen.Style := psClear;
  Canvas.Brush.Color := Track;
  if FOrientation = pbHorizontal then R := H else R := W;
  Canvas.RoundRect(0, 0, W, H, R, R);
  if FMax <= FMin then Exit;
  Canvas.Brush.Color := Fill;
  if FOrientation = pbHorizontal then
  begin
    Done := Round(W * (FPosition - FMin) / (FMax - FMin));
    if Done > 0 then
    begin
      if Done < H then Done := H;
      Canvas.RoundRect(0, 0, Done, H, R, R);
    end;
  end
  else
  begin
    Done := Round(H * (FPosition - FMin) / (FMax - FMin));
    if Done > 0 then
    begin
      if Done < W then Done := W;
      Canvas.RoundRect(0, H - Done, W, H, R, R);
    end;
  end;
end;

{ ---- TTrackBar ---- }

constructor TTrackBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 150;
  Height := 45;
  FMax := 10;
  FFrequency := 1;
  FLineSize := 1;
  FPageSize := 2;
  FThumbLength := 20;
  FTickStyle := tsAuto;
  FSliderVisible := True;
end;

procedure TTrackBar.SetMin(Value: Integer);
begin
  FMin := Value;
  if FPosition < FMin then FPosition := FMin;
  inherited Changed;
end;

procedure TTrackBar.SetMax(Value: Integer);
begin
  FMax := Value;
  if FPosition > FMax then FPosition := FMax;
  inherited Changed;
end;

procedure TTrackBar.SetPosition(Value: Integer);
begin
  if Value < FMin then Value := FMin;
  if Value > FMax then Value := FMax;
  if Value = FPosition then Exit;
  FPosition := Value;
  inherited Changed;
  Changed;
end;

procedure TTrackBar.SetFrequency(Value: Integer);
begin
  FFrequency := Value;
  inherited Changed;
end;

procedure TTrackBar.SetTickMarks(Value: TTickMark);
begin
  FTickMarks := Value;
  inherited Changed;
end;

procedure TTrackBar.SetTickStyle(Value: TTickStyle);
begin
  FTickStyle := Value;
  inherited Changed;
end;

procedure TTrackBar.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TTrackBar.TrackPlace(var A, B, Across: Integer);
begin
  if FOrientation = trHorizontal then
  begin
    A := TrackInset;
    B := Width - TrackInset;
  end
  else
  begin
    A := TrackInset;
    B := Height - TrackInset;
  end;
  Across := TrackLine;
end;

function TTrackBar.PlaceOf(Value: Integer): Integer;
var
  A, B, Across: Integer;
begin
  TrackPlace(A, B, Across);
  if FMax <= FMin then Result := A else Result := A + Round((B - A) * (Value - FMin) / (FMax - FMin));
end;

procedure TTrackBar.Paint;
var
  A, B, Across, T, I, P: Integer;
  On, Off: TColor;
begin
  TrackPlace(A, B, Across);
  T := PlaceOf(FPosition);
  if Enabled then
  begin
    On := ArgbToColor(ThemeColor(trPrimary));
    Off := ArgbToColor(ThemeColor(trSecondaryContainer));
  end
  else
  begin
    On := ArgbToColor(ThemeColor(trOutlineVariant));
    Off := On;
  end;
  Canvas.Pen.Style := psClear;
  { the ticks: Min, Max and every Frequency between (tsAuto) }
  if (FTickStyle = tsAuto) and (FFrequency > 0) and (FMax > FMin) then
  begin
    Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutline));
    I := FMin;
    while I <= FMax do
    begin
      P := PlaceOf(I);
      if FOrientation = trHorizontal then
      begin
        if FTickMarks in [tmBottomRight, tmBoth] then Canvas.Ellipse(P - 1, Across + TickGap - 1, P + 2, Across + TickGap + 2);
        if FTickMarks in [tmTopLeft, tmBoth] then Canvas.Ellipse(P - 1, Across - TickGap - 1, P + 2, Across - TickGap + 2);
      end
      else
      begin
        if FTickMarks in [tmBottomRight, tmBoth] then Canvas.Ellipse(Across + TickGap - 1, P - 1, Across + TickGap + 2, P + 2);
        if FTickMarks in [tmTopLeft, tmBoth] then Canvas.Ellipse(Across - TickGap - 1, P - 1, Across - TickGap + 2, P + 2);
      end;
      Inc(I, FFrequency);
    end;
  end;
  if FOrientation = trHorizontal then
  begin
    Canvas.Brush.Color := Off;
    Canvas.RoundRect(A, Across - 2, B, Across + 2, 4, 4);
    Canvas.Brush.Color := On;
    Canvas.RoundRect(A, Across - 2, T, Across + 2, 4, 4);
    if FSliderVisible then Canvas.Ellipse(T - TrackThumb, Across - TrackThumb, T + TrackThumb, Across + TrackThumb);
  end
  else
  begin
    Canvas.Brush.Color := Off;
    Canvas.RoundRect(Across - 2, A, Across + 2, B, 4, 4);
    Canvas.Brush.Color := On;
    Canvas.RoundRect(Across - 2, A, Across + 2, T, 4, 4);
    if FSliderVisible then Canvas.Ellipse(Across - TrackThumb, T - TrackThumb, Across + TrackThumb, T + TrackThumb);
  end;
end;

function TTrackBar.WantsTouches: Boolean;
begin
  Result := True;
end;

{ the position nearest the touch, as a drag of Windows' thumb gives it }
procedure TTrackBar.MoveTo(X, Y: Integer);
var
  A, B, Across, P: Integer;
begin
  if not Enabled then Exit;
  TrackPlace(A, B, Across);
  if FOrientation = trHorizontal then P := X else P := Y;
  if B <= A then Exit;
  Position := FMin + Round((P - A) * (FMax - FMin) / (B - A));
end;

procedure TTrackBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  MoveTo(X, Y);
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure TTrackBar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  MoveTo(X, Y);
  inherited MouseMove(Shift, X, Y);
end;

{ ---- TStatusBar ---- }

constructor TStatusPanel.Create(Collection: TCollection);
begin
  FWidth := 50;
  FBevel := pbLowered;
  inherited Create(Collection);
end;

procedure TStatusPanel.SetText(const Value: string);
begin
  FText := Value;
  Changed(False);
end;

procedure TStatusPanel.SetWidth(Value: Integer);
begin
  FWidth := Value;
  Changed(True);
end;

procedure TStatusPanel.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  Changed(False);
end;

constructor TStatusPanels.Create(StatusBar: TStatusBar);
begin
  inherited Create(TStatusPanel);
  FStatusBar := StatusBar;
end;

function TStatusPanels.Add: TStatusPanel;
begin
  Result := TStatusPanel(inherited Add);
end;

function TStatusPanels.GetItem(Index: Integer): TStatusPanel;
begin
  Result := TStatusPanel(inherited Items[Index]);
end;

procedure TStatusPanels.Update(Item: TCollectionItem);
begin
  FStatusBar.Changed;
end;

constructor TStatusBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPanels := TStatusPanels.Create(Self);
  FSizeGrip := True;
  FUseSystemFont := True;
  { Windows' font of status bars: 9 points }
  Font.Size := 9;
  Width := 19;
  Height := 19;
  Align := alBottom;
end;

procedure TStatusBar.SetSimplePanel(Value: Boolean);
begin
  FSimplePanel := Value;
  Changed;
end;

procedure TStatusBar.SetSimpleText(const Value: string);
begin
  FSimpleText := Value;
  Changed;
end;

{ S in a cell from L to R of Canvas at Y, by Al: Inset in from the side it keeps to (a status bar's panel, a header's
  section) }
procedure CellText(Canvas: TCanvas; const S: string; L, R, Y, Inset: Integer; Al: TAlignment);
var
  TX: Integer;
begin
  case Al of
    taRightJustify: TX := R - Inset - Canvas.TextWidth(S);
    taCenter: TX := (L + R - Canvas.TextWidth(S)) div 2;
  else
    TX := L + Inset;
  end;
  Canvas.TextOut(TX, Y, S);
end;

procedure TStatusBar.Paint;
var
  I, X, R, TH: Integer;
  P: TStatusPanel;

  procedure PanelText(const S: string; L, R: Integer; Al: TAlignment);
  begin
    CellText(Canvas, S, L, R, (Height - TH) div 2 + PanelDrop, PanelInset, Al);
  end;

begin
  { its own ground, as Windows' status bar: a form keeps it over the content that scrolls under it }
  Canvas.Brush.Color := Color;
  Canvas.FillRect(Rect(0, 0, Width, Height));
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  Canvas.FillRect(Rect(0, 0, Width, 1));
  Canvas.Brush.Style := bsClear;
  TH := Canvas.TextHeight('Ag');
  if FSimplePanel or (FPanels.Count = 0) then
  begin
    if FSimplePanel then PanelText(FSimpleText, 0, Width, taLeftJustify);
    Exit;
  end;
  X := 0;
  for I := 0 to FPanels.Count - 1 do
  begin
    P := FPanels[I];
    if I = FPanels.Count - 1 then R := Width else R := X + P.Width;
    { a panel after the first begins after the line between them }
    if I = 0 then PanelText(P.Text, X, R, P.Alignment) else PanelText(P.Text, X + 1, R, P.Alignment);
    if I < FPanels.Count - 1 then
    begin
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
      Canvas.FillRect(Rect(R, 4, R + 1, Height - 3));
      Canvas.Brush.Style := bsClear;
    end;
    X := R;
  end;
end;

{ ---- TPageControl ---- }

constructor TTabSheet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTabVisible := True;
  FImageIndex := -1;
end;

function TTabSheet.GetPageIndex: Integer;
begin
  if FPageControl = nil then Result := -1 else Result := FPageControl.FPages.IndexOf(Self);
end;

function TTabSheet.GetTabIndex: Integer;
var
  I: Integer;
begin
  Result := -1;
  if (FPageControl = nil) or not FTabVisible then Exit;
  for I := 0 to FPageControl.FPages.Count - 1 do
  begin
    if TTabSheet(FPageControl.FPages[I]).FTabVisible then Inc(Result);
    if FPageControl.FPages[I] = Self then Exit;
  end;
end;

procedure TTabSheet.SetPageControl(Value: TPageControl);
begin
  Parent := Value;
end;

procedure TTabSheet.SetTabVisible(Value: Boolean);
begin
  FTabVisible := Value;
  if FPageControl = nil then Exit;
  FPageControl.Realign;
  FPageControl.Invalidate;
end;

procedure TTabSheet.SetCaption(const Value: string);
begin
  inherited SetCaption(Value);
  if FPageControl <> nil then FPageControl.Invalidate;
end;

constructor TPageControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPages := TList.Create;
  Width := 289;
  Height := 193;
end;

function TPageControl.GetPage(Index: Integer): TTabSheet;
begin
  Result := TTabSheet(FPages[Index]);
end;

function TPageControl.GetPageCount: Integer;
begin
  Result := FPages.Count;
end;

function TPageControl.GetActivePageIndex: Integer;
begin
  if FActivePage = nil then Result := -1 else Result := FPages.IndexOf(FActivePage);
end;

procedure TPageControl.SetActivePageIndex(Value: Integer);
begin
  if (Value >= 0) and (Value < FPages.Count) then ActivePage := TTabSheet(FPages[Value]) else ActivePage := nil;
end;

procedure TPageControl.SetActivePage(Value: TTabSheet);
begin
  if (Value <> nil) and (Value.FPageControl <> Self) then Exit;
  FActivePage := Value;
  ShowPages;
  Invalidate;
end;

{ the active sheet shown, the others hidden }
procedure TPageControl.ShowPages;
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do TTabSheet(FPages[I]).Visible := FPages[I] = FActivePage;
end;

function TPageControl.TabCount: Integer;
begin
  Result := FPages.Count;
end;

function TPageControl.TabCaption(Index: Integer): string;
begin
  Result := TTabSheet(FPages[Index]).Caption;
end;

function TPageControl.TabShown(Index: Integer): Boolean;
begin
  Result := TTabSheet(FPages[Index]).FTabVisible;
end;

function TPageControl.ActiveTab: Integer;
begin
  Result := GetActivePageIndex;
end;

procedure TPageControl.TabChosen(Index: Integer);
begin
  ActivePage := TTabSheet(FPages[Index]);
end;

procedure TPageControl.InsertControl(AControl: TControl);
var
  R: TRect;
begin
  inherited InsertControl(AControl);
  if not (AControl is TTabSheet) then Exit;
  FPages.Add(AControl);
  TTabSheet(AControl).FPageControl := Self;
  R := DisplayRect;
  AControl.SetBounds(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
  if FActivePage = nil then FActivePage := TTabSheet(AControl);
  ShowPages;
  Invalidate;
end;

procedure TPageControl.KeepAnchors;
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do TTabSheet(FPages[I]).KeepAnchors;
end;

procedure TPageControl.Realign;
var
  I: Integer;
  R: TRect;
begin
  R := DisplayRect;
  for I := 0 to FPages.Count - 1 do
  begin
    TTabSheet(FPages[I]).SetBounds(R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
    TTabSheet(FPages[I]).Realign;
  end;
end;

{ ---- TCustomTabControl ---- }

function TCustomTabControl.CreateView(Ctx: JContext): JView;
begin
  Result := PaintView(Ctx);
end;

function TCustomTabControl.TabShown(Index: Integer): Boolean;
begin
  Result := True;
end;

function TCustomTabControl.AnyTabShown: Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to TabCount - 1 do
    if TabShown(I) then Exit;
  Result := False;
end;

function TCustomTabControl.DisplayRect: TRect;
begin
  if AnyTabShown then Result := Rect(SheetLeft, SheetTop, Width - SheetRight, Height - SheetBottom)
  else Result := Rect(SheetLeft, SheetTopNoTabs, Width - SheetRight, Height - SheetBottom);
end;

procedure TCustomTabControl.AdjustClientRect(var Rect: TRect);
begin
  Rect := DisplayRect;
end;

{ Windows' tabs side by side from the left, each as wide as its caption and its insets }
procedure TCustomTabControl.TabPlace(Index: Integer; var Left, Right: Integer);
var
  I, X: Integer;
begin
  X := 2;
  Left := 0;
  Right := 0;
  Canvas.Font := Font;
  for I := 0 to TabCount - 1 do
  begin
    if not TabShown(I) then Continue;
    Left := X;
    if FTabWidth > 0 then X := X + FTabWidth else X := X + Canvas.TextWidth(TabCaption(I)) + 2 * TabInset;
    Right := X;
    if I = Index then Exit;
  end;
end;

procedure TCustomTabControl.Paint;
var
  I, L, R, TH, A: Integer;
begin
  if not AnyTabShown then Exit;
  TH := Canvas.TextHeight('Ag');
  A := ActiveTab;
  Canvas.Pen.Style := psClear;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  Canvas.FillRect(Rect(0, TabStrip, Width, TabStrip + 1));
  for I := 0 to TabCount - 1 do
  begin
    if not TabShown(I) then Continue;
    TabPlace(I, L, R);
    if I = A then
    begin
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := ArgbToColor(ThemeColor(trPrimary));
      Canvas.RoundRect(L + 2, TabStrip - 2, R - 2, TabStrip + 1, 3, 3);
      Canvas.Font.Color := ArgbToColor(ThemeColor(trPrimary));
    end
    else
      Canvas.Font.Color := Font.Color;
    Canvas.Brush.Style := bsClear;
    { Windows raises the active tab: the others' texts lower }
    if I = A then Canvas.TextOut(L + TabInset, (TabStrip - TH) div 2, TabCaption(I))
    else Canvas.TextOut(L + TabInset, (TabStrip - TH) div 2 + TabDrop, TabCaption(I));
  end;
end;

function TCustomTabControl.WantsTouches: Boolean;
begin
  Result := True;
end;

{ a tap on a tab: that one, as Windows' tab control takes a click }
procedure TCustomTabControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I, L, R: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Y < 0) or (Y >= TabStrip) or not Enabled then Exit;
  for I := 0 to TabCount - 1 do
  begin
    if not TabShown(I) then Continue;
    TabPlace(I, L, R);
    if (X >= L) and (X < R) and (I <> ActiveTab) then
    begin
      if not CanChange then Exit;
      TabChosen(I);
      Change;
      Exit;
    end;
  end;
end;

function TCustomTabControl.CanChange: Boolean;
begin
  Result := True;
  if Assigned(FOnChanging) then FOnChanging(Self, Result);
end;

procedure TCustomTabControl.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ ---- TTabControl ---- }

constructor TTabControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTabs := TStringList.Create;
  FTabs.OnChange := TabsChanged;
  FTabIndex := -1;
  Width := 289;
  Height := 193;
end;

destructor TTabControl.Destroy;
begin
  FTabs.Free;
  inherited Destroy;
end;

{ the first tab chosen once there are tabs, as Windows' tab control does }
procedure TTabControl.TabsChanged(Sender: TObject);
begin
  if (FTabIndex < 0) and (FTabs.Count > 0) then FTabIndex := 0;
  if FTabIndex >= FTabs.Count then FTabIndex := FTabs.Count - 1;
  Invalidate;
end;

procedure TTabControl.SetTabIndex(Value: Integer);
begin
  if (Value < -1) or (Value >= FTabs.Count) then Exit;
  FTabIndex := Value;
  Invalidate;
end;

function TTabControl.TabCount: Integer;
begin
  Result := FTabs.Count;
end;

function TTabControl.TabCaption(Index: Integer): string;
begin
  Result := FTabs[Index];
end;

function TTabControl.ActiveTab: Integer;
begin
  Result := FTabIndex;
end;

procedure TTabControl.TabChosen(Index: Integer);
begin
  TabIndex := Index;
end;
function TPageControl.FindNextPage(CurPage: TTabSheet; GoForward, CheckTabVisible: Boolean): TTabSheet;
var
  I, Start: Integer;
begin
  Result := nil;
  if FPages.Count = 0 then Exit;
  Start := FPages.IndexOf(CurPage);
  if Start < 0 then
    if GoForward then Start := FPages.Count - 1 else Start := 0;
  I := Start;
  repeat
    if GoForward then I := (I + 1) mod FPages.Count else I := (I + FPages.Count - 1) mod FPages.Count;
    Result := TTabSheet(FPages[I]);
    if not CheckTabVisible or Result.FTabVisible then Exit;
  until I = Start;
  Result := nil;
end;

procedure TPageControl.SelectNextPage(GoForward: Boolean);
var
  P: TTabSheet;
begin
  P := FindNextPage(FActivePage, GoForward, True);
  if (P <> nil) and (P <> FActivePage) and CanChange then
  begin
    ActivePage := P;
    Change;
  end;
end;

{ ---- TListView ---- }

constructor TListColumn.Create(Collection: TCollection);
begin
  FWidth := 50;
  FImageIndex := -1;
  inherited Create(Collection);
end;

procedure TListColumn.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TListColumn.SetWidth(Value: Integer);
begin
  FWidth := Value;
  Changed(True);
end;

constructor TListColumns.Create(AOwner: TListView);
begin
  inherited Create(TListColumn);
  FOwner := AOwner;
end;

function TListColumns.Add: TListColumn;
begin
  Result := TListColumn(inherited Add);
end;

function TListColumns.GetItem(Index: Integer): TListColumn;
begin
  Result := TListColumn(inherited Items[Index]);
end;

procedure TListColumns.Update(Item: TCollectionItem);
begin
  FOwner.ShowItems;
end;

constructor TListItem.Create(AOwner: TListItems);
begin
  inherited Create;
  FOwner := AOwner;
  FImageIndex := -1;
  FSubItems := TStringList.Create;
  TStringList(FSubItems).OnChange := SubItemsChanged;
end;

procedure TListItem.SubItemsChanged(Sender: TObject);
begin
  FOwner.Changed;
end;

procedure TListItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  FOwner.Changed;
end;

function TListItem.GetIndex: Integer;
begin
  Result := FOwner.IndexOf(Self);
end;

function TListItem.GetSelected: Boolean;
begin
  Result := FOwner.FOwner.FItemIndex = Index;
end;

procedure TListItem.SetSelected(Value: Boolean);
begin
  if Value then FOwner.FOwner.ItemIndex := Index
  else if Selected then FOwner.FOwner.ItemIndex := -1;
end;

procedure TListItem.Delete;
begin
  FOwner.Delete(Index);
end;

constructor TListItems.Create(AOwner: TListView);
begin
  inherited Create;
  FOwner := AOwner;
  FItems := TList.Create;
end;

function TListItems.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TListItems.GetItem(Index: Integer): TListItem;
begin
  Result := TListItem(FItems[Index]);
end;

function TListItems.IndexOf(Value: TListItem): Integer;
begin
  Result := FItems.IndexOf(Value);
end;

procedure TListItems.Changed;
begin
  if FUpdateCount = 0 then FOwner.ShowItems;
end;

function TListItems.Add: TListItem;
begin
  Result := Insert(FItems.Count);
end;

function TListItems.Insert(Index: Integer): TListItem;
begin
  Result := TListItem.Create(Self);
  FItems.Insert(Index, Result);
  Changed;
end;

procedure TListItems.Delete(Index: Integer);
begin
  FItems.Delete(Index);
  if FOwner.FItemIndex >= FItems.Count then FOwner.FItemIndex := -1;
  Changed;
end;

procedure TListItems.Clear;
begin
  FItems.Clear;
  FOwner.FItemIndex := -1;
  Changed;
end;

procedure TListItems.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TListItems.EndUpdate;
begin
  Dec(FUpdateCount);
  Changed;
end;

procedure TListViewRow.onClick(V: JView);
begin
  List.Chosen(Index);
end;

constructor TListView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FColumns := TListColumns.Create(Self);
  FItems := TListItems.Create(Self);
  FItemIndex := -1;
  FShowColumnHeaders := True;
  FHideSelection := True;
  Color := clWindow;
  Width := 250;
  Height := 150;
end;

{ an outlined field: the header fixed at its top, the rows scrolling under it }
function TListView.CreateView(Ctx: JContext): JView;
var
  F: JFrameLayout;
  S: JScrollView;
begin
  F := JFrameLayout.Create(Ctx);
  FHeader := JFrameLayout.Create(Ctx);
  F.addView(FHeader);
  S := JScrollView.Create(Ctx);
  FRows := JFrameLayout.Create(Ctx);
  S.addView(FRows);
  F.addView(S);
  Result := F;
end;

function TListView.NeedsClicks: Boolean;
begin
  Result := False;
end;

procedure TListView.UpdateView;
begin
  inherited UpdateView;
  ShowItems;
end;

procedure TListView.SetViewStyle(Value: TViewStyle);
begin
  FViewStyle := Value;
  ShowItems;
end;

procedure TListView.SetShowColumnHeaders(Value: Boolean);
begin
  FShowColumnHeaders := Value;
  ShowItems;
end;

procedure TListView.SetGridLines(Value: Boolean);
begin
  FGridLines := Value;
  ShowItems;
end;

function TListView.GetSelected: TListItem;
begin
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then Result := FItems[FItemIndex] else Result := nil;
end;

procedure TListView.SetSelected(Value: TListItem);
begin
  if Value = nil then ItemIndex := -1 else ItemIndex := Value.Index;
end;

procedure TListView.SetItemIndex(Value: Integer);
begin
  if Value = FItemIndex then Exit;
  FItemIndex := Value;
  ShowItems;
end;

{ a tap on a row: the one left's OnChange (ctState) and OnSelectItem (False), then its own's (True), then OnClick, as
  the VCL's list view tells them }
procedure TListView.Chosen(Index: Integer);
var
  Old: TListItem;
begin
  if not Enabled then Exit;
  if Index <> FItemIndex then
  begin
    Old := Selected;
    FItemIndex := Index;
    ShowItems;
    if Old <> nil then
    begin
      if Assigned(FOnChange) then FOnChange(Self, Old, ctState);
      if Assigned(FOnSelectItem) then FOnSelectItem(Self, Old, False);
    end;
    if Assigned(FOnChange) then FOnChange(Self, Selected, ctState);
    if Assigned(FOnSelectItem) then FOnSelectItem(Self, Selected, True);
  end;
  Click;
end;

function TListView.Cell(Parent: JFrameLayout; const Text: string; X, Y, W, H: Integer; Alignment: TAlignment): JTextView;
begin
  Result := JTextView.Create(AndroidActivity);
  Result.setText(Text);
  ApplyFont(Result);
  Result.setIncludeFontPadding(False);
  Result.setSingleLine(True);
  case Alignment of
    taRightJustify: Result.setGravity(GRAVITY_RIGHT_CENTER);
    taCenter: Result.setGravity(GRAVITY_CENTER);
  else
    Result.setGravity(GRAVITY_LEFT_CENTER);
  end;
  Result.setPadding(Px(CellInset), 0, Px(CellInset), 0);
  Result.setLayoutParams(LayoutAt(Px(X), Px(Y), Px(W), Px(H)));
  Parent.addView(Result);
end;

procedure TListView.ShowItems;
var
  I, J, X, W, HeadH: Integer;
  It: TListItem;
  Row: JFrameLayout;
  TV: JTextView;
  Tap: TListViewRow;
  S: string;
  Al: TAlignment;
  Cols: Integer;
begin
  if (View = nil) or (FHeader = nil) then Exit;
  View.setBackground(FieldFrame(Self, ColorToArgb(Color)));
  View.setPadding(Px(2), Px(2), Px(2), Px(2));
  FHeader.removeAllViews;
  FRows.removeAllViews;
  Cols := FColumns.Count;
  if (FViewStyle = vsReport) and FShowColumnHeaders and (Cols > 0) then HeadH := HeaderHeight else HeadH := 0;
  FHeader.setLayoutParams(LayoutAt(0, 0, -1, Px(HeadH)));
  JView(FRows.getParent).setLayoutParams(LayoutAt(0, Px(HeadH), -1, -1));
  X := 0;
  if HeadH > 0 then
  begin
    for J := 0 to Cols - 1 do
    begin
      TV := Cell(FHeader, FColumns[J].Caption, X, 0, FColumns[J].Width, HeadH, FColumns[J].Alignment);
      TV.setTextColor(ThemeColor(trOnSurfaceVariant));
      Inc(X, FColumns[J].Width);
    end;
    TV := JTextView.Create(AndroidActivity);
    TV.setBackgroundColor(ThemeColor(trOutlineVariant));
    TV.setLayoutParams(LayoutAt(0, Px(HeadH) - Px(1), -1, Px(1)));
    FHeader.addView(TV);
  end;
  for I := 0 to FItems.Count - 1 do
  begin
    It := FItems[I];
    Row := JFrameLayout.Create(AndroidActivity);
    Row.setLayoutParams(LayoutAt(0, Px(I * RowHeight), -1, Px(RowHeight)));
    if I = FItemIndex then Row.setBackgroundColor(ThemeColor(trSecondaryContainer));
    Tap := TListViewRow.Create;
    Tap.List := Self;
    Tap.Index := I;
    Row.setOnClickListener(Tap);
    X := 0;
    if (FViewStyle <> vsReport) or (Cols = 0) then
      Cell(Row, It.Caption, 0, 0, Width, RowHeight, taLeftJustify)
    else
      for J := 0 to Cols - 1 do
      begin
        W := FColumns[J].Width;
        if J = 0 then S := It.Caption
        else if J - 1 < It.SubItems.Count then S := It.SubItems[J - 1]
        else S := '';
        if J = 0 then Al := taLeftJustify else Al := FColumns[J].Alignment;
        TV := Cell(Row, S, X, 0, W, RowHeight, Al);
        if I = FItemIndex then TV.setTextColor(ThemeColor(trOnSecondaryContainer));
        Inc(X, W);
      end;
    FRows.addView(Row);
  end;
  FRows.setLayoutParams(LayoutAt(0, 0, -1, Px(FItems.Count * RowHeight)));
end;

{ ---- THeaderControl ---- }

constructor THeaderSection.Create(Collection: TCollection);
begin
  FWidth := 50;
  FMaxWidth := 10000;
  FAllowClick := True;
  FImageIndex := -1;
  inherited Create(Collection);
end;

procedure THeaderSection.SetText(const Value: string);
begin
  FText := Value;
  Changed(False);
end;

procedure THeaderSection.SetWidth(Value: Integer);
begin
  FWidth := Value;
  Changed(False);
end;

procedure THeaderSection.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  Changed(False);
end;

function THeaderSection.GetLeft: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Index - 1 do Inc(Result, THeaderSection(Collection.Items[I]).FWidth);
end;

function THeaderSection.GetRight: Integer;
begin
  Result := GetLeft + FWidth;
end;

constructor THeaderSections.Create(HeaderControl: THeaderControl);
begin
  inherited Create(THeaderSection);
  FHeaderControl := HeaderControl;
end;

function THeaderSections.Add: THeaderSection;
begin
  Result := THeaderSection(inherited Add);
end;

function THeaderSections.GetItem(Index: Integer): THeaderSection;
begin
  Result := THeaderSection(inherited Items[Index]);
end;

procedure THeaderSections.Update(Item: TCollectionItem);
begin
  FHeaderControl.Changed;
end;

constructor THeaderControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSections := THeaderSections.Create(Self);
  FResizing := -1;
  Align := alTop;
  Height := 17;
end;

destructor THeaderControl.Destroy;
begin
  FSections.Free;
  inherited Destroy;
end;

{ the sections' texts in the middle of the height, a line after each, one under them all }
procedure THeaderControl.Paint;
var
  I, X, TH: Integer;
  S: THeaderSection;
begin
  Canvas.Brush.Color := Color;
  Canvas.FillRect(Rect(0, 0, Width, Height));
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  Canvas.FillRect(Rect(0, Height - 1, Width, Height));
  TH := Canvas.TextHeight('Ag');
  X := 0;
  for I := 0 to FSections.Count - 1 do
  begin
    S := FSections[I];
    Canvas.Brush.Style := bsClear;
    if Enabled then Canvas.Font.Color := Font.Color
    else Canvas.Font.Color := ArgbToColor(Faded(ColorToArgb(Font.Color), 38));
    if S.FStyle = hsText then CellText(Canvas, S.FText, X, X + S.FWidth, (Height - TH) div 2, CellInset, S.FAlignment);
    Inc(X, S.FWidth);
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
    Canvas.FillRect(Rect(X - 1, 3, X, Height - 3));
  end;
end;

function THeaderControl.WantsTouches: Boolean;
begin
  Result := True;
end;

{ the section at X; Edge: the one whose line after it is within a finger's reach of X (-1: none) }
function THeaderControl.SectionAt(X: Integer; Edge: Boolean): Integer;
var
  I, R: Integer;
begin
  Result := -1;
  R := 0;
  for I := 0 to FSections.Count - 1 do
  begin
    Inc(R, FSections[I].FWidth);
    if Edge and (Abs(X - R) <= 6) then Result := I
    else if not Edge and (X < R) and (Result < 0) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

procedure THeaderControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  FResizing := SectionAt(X, True);
  if FResizing < 0 then Exit;
  FDragFrom := X;
  FDragWidth := FSections[FResizing].FWidth;
  if Assigned(FOnSectionTrack) then FOnSectionTrack(Self, FSections[FResizing], FDragWidth, tsTrackBegin);
end;

procedure THeaderControl.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  W: Integer;
  S: THeaderSection;
begin
  inherited MouseMove(Shift, X, Y);
  if FResizing < 0 then Exit;
  S := FSections[FResizing];
  W := FDragWidth + X - FDragFrom;
  if W < S.FMinWidth then W := S.FMinWidth;
  if W > S.FMaxWidth then W := S.FMaxWidth;
  if Assigned(FOnSectionTrack) then FOnSectionTrack(Self, S, W, tsTrackMove);
  S.Width := W;
end;

procedure THeaderControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
  S: THeaderSection;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FResizing >= 0 then
  begin
    S := FSections[FResizing];
    FResizing := -1;
    if Assigned(FOnSectionTrack) then FOnSectionTrack(Self, S, S.FWidth, tsTrackEnd);
    if Assigned(FOnSectionResize) then FOnSectionResize(Self, S);
    Exit;
  end;
  if not Enabled then Exit;
  I := SectionAt(X, False);
  if (I >= 0) and FSections[I].FAllowClick and Assigned(FOnSectionClick) then FOnSectionClick(Self, FSections[I]);
end;

{ ---- TToolBar, TToolButton ---- }

const
  { a drop-down button's arrow part at its right: Windows' tool bar makes such a button this much wider than the others }
  DropArrow = 15;

constructor TToolButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FImageIndex := -1;
  Flat := True;
end;

function TToolButton.ToolBar: TToolBar;
begin
  if Parent is TToolBar then Result := TToolBar(Parent) else Result := nil;
end;

procedure TToolButton.SetStyle(Value: TToolButtonStyle);
begin
  FStyle := Value;
  WatchTouches;
  Invalidate;
end;

procedure TToolButton.SetImageIndex(Value: Integer);
begin
  FImageIndex := Value;
  SyncImage;
end;

procedure TToolButton.SyncImage;
var
  B: TBitmap;
begin
  if (ToolBar = nil) or (ToolBar.FImages = nil) or (FImageIndex < 0) or (FImageIndex >= ToolBar.FImages.Count) then
  begin
    if Glyph.Width > 0 then
    begin
      B := TBitmap.Create;
      try
        Glyph := B;
      finally
        B.Free;
      end;
    end;
    Exit;
  end;
  B := TBitmap.Create;
  try
    ToolBar.FImages.GetBitmap(FImageIndex, B);
    Glyph := B;
  finally
    B.Free;
  end;
  if ToolBar.FList then Layout := blGlyphLeft else Layout := blGlyphTop;
end;

function TToolButton.ShownCaption: string;
begin
  if (ToolBar <> nil) and ToolBar.FShowCaptions then Result := inherited ShownCaption else Result := '';
end;

function TToolButton.ContentRect: TRect;
begin
  Result := inherited ContentRect;
  if FStyle = tbsDropDown then Dec(Result.Right, DropArrow);
  { measured in the form designer's tool bar: a caption under no image lies as if 6 px of image and gap were above it }
  if (ToolBar <> nil) and ToolBar.FShowCaptions and not ToolBar.FList and (Glyph.Width = 0) then Inc(Result.Top, 6);
end;

function TToolButton.GetDown: Boolean;
begin
  Result := FDown;
end;

procedure TToolButton.SetDownState(Value: Boolean);
begin
  if Value = FDown then Exit;
  FDown := Value;
  UpdateView;
end;

function TToolButton.NeedsClicks: Boolean;
begin
  Result := not (FStyle in [tbsSeparator, tbsDivider]);
end;

function TToolButton.WantsTouches: Boolean;
begin
  Result := FStyle = tbsDropDown;
end;

{ a separator draws nothing, a divider a line in its middle; a drop-down button its arrow at the right }
procedure TToolButton.Paint;
var
  M: TMarkDrawable;
  H: Integer;
begin
  if FStyle = tbsSeparator then Exit;
  if FStyle = tbsDivider then
  begin
    Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
    Canvas.FillRect(Rect(Width div 2, 2, Width div 2 + 1, Height - 2));
    Exit;
  end;
  inherited Paint;
  if FStyle = tbsDropDown then
  begin
    { Material's triangle is 10 of its square's 24: 7 px wide, as Windows' arrow }
    H := 17;
    M := TMarkDrawable.Create;
    M.Kind := mkArrow;
    if Enabled then M.Accent := ColorToArgb(Font.Color) else M.Accent := Faded(ColorToArgb(Font.Color), 38);
    M.setBounds(Width - (DropArrow + H) div 2, (Height - H) div 2, Width - (DropArrow + H) div 2 + H, (Height - H) div 2 + H);
    M.draw(Canvas.Handle);
  end;
end;

{ tbsCheck as the VCL's: down and up again, a grouped one the only down one of its group of adjacent grouped buttons
  (up again only with AllowAllUp); a MenuItem's items shown; then OnClick or the action }
procedure TToolButton.Click;
var
  I, Me: Integer;
  B: TToolButton;
begin
  { a tap on a drop-down button's arrow shows its DropdownMenu, no click }
  if (FStyle = tbsDropDown) and (FDropdownMenu <> nil) and (FPressX >= Width - DropArrow) then
  begin
    FPressX := 0;
    FDropdownMenu.PopupAt(View);
    Exit;
  end;
  if FStyle = tbsCheck then
    if FGrouped and (ToolBar <> nil) then
    begin
      if not FDown then
      begin
        Me := 0;
        while (Me < ToolBar.ControlCount) and (ToolBar.Controls[Me] <> Self) do Inc(Me);
        for I := Me - 1 downto 0 do
        begin
          if not (ToolBar.Controls[I] is TToolButton) then Break;
          B := TToolButton(ToolBar.Controls[I]);
          if not B.FGrouped or (B.FStyle <> tbsCheck) then Break;
          B.SetDownState(False);
        end;
        for I := Me + 1 to ToolBar.ControlCount - 1 do
        begin
          if not (ToolBar.Controls[I] is TToolButton) then Break;
          B := TToolButton(ToolBar.Controls[I]);
          if not B.FGrouped or (B.FStyle <> tbsCheck) then Break;
          B.SetDownState(False);
        end;
        SetDownState(True);
      end
      else if AllowAllUp then SetDownState(False);
    end
    else
      SetDownState(not FDown);
  if FMenuItem <> nil then ShowItems(FMenuItem);
  inherited Click;
end;

procedure TToolButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FPressX := X;
end;

{ Item's items in Android's popup menu at the button }
procedure TToolButton.ShowItems(Item: TMenuItem);
var
  P: JPopupMenu;
begin
  if (View = nil) or (Item.Count = 0) then Exit;
  P := JPopupMenu.Create(AndroidActivity, View);
  Item.FillMenu(P.getMenu, False);
  FShown := Item;
  P.setOnMenuItemClickListener(Self);
  P.show;
end;

function TToolButton.onMenuItemClick(Item: JMenuItem): Boolean;
begin
  Result := (FShown <> nil) and FShown.ClickById(Item.getItemId);
end;

constructor TToolBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FButtonWidth := 23;
  FButtonHeight := 22;

  Align := alTop;
  Height := 29;
end;

function TToolBar.CreateView(Ctx: JContext): JView;
begin
  Result := PaintView(Ctx);
end;

{ its ground, a line where Windows draws its edges }
procedure TToolBar.Paint;
begin
  Canvas.Brush.Color := Color;
  Canvas.FillRect(Rect(0, 0, Width, Height));
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  if ebTop in EdgeBorders then Canvas.FillRect(Rect(0, 0, Width, 1));
  if ebBottom in EdgeBorders then Canvas.FillRect(Rect(0, Height - 1, Width, Height));
  if ebLeft in EdgeBorders then Canvas.FillRect(Rect(0, 0, 1, Height));
  if ebRight in EdgeBorders then Canvas.FillRect(Rect(Width - 1, 0, Width, Height));
end;

function TToolBar.GetButtonCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TToolButton then Inc(Result);
end;

function TToolBar.GetButton(Index: Integer): TToolButton;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TToolButton then
    begin
      if Index = 0 then
      begin
        Result := TToolButton(Controls[I]);
        Exit;
      end;
      Dec(Index);
    end;
end;

{ a button's size the tool bar's - a separator's width its own -; one added by the program after the last one }
procedure TToolBar.InsertControl(AControl: TControl);
var
  B: TToolButton;
  X, I: Integer;
begin
  inherited InsertControl(AControl);
  if not (AControl is TToolButton) then Exit;
  B := TToolButton(AControl);
  if not (csLoading in ComponentState) then
  begin
    X := FIndent;
    for I := 0 to ControlCount - 1 do
      if (Controls[I] <> B) and (Controls[I] is TToolButton) and (Controls[I].Left + Controls[I].Width > X) then
        X := Controls[I].Left + Controls[I].Width;
    B.Left := X;
    if ebTop in EdgeBorders then B.Top := 2 else B.Top := 0;
  end;
  if B.FStyle in [tbsSeparator, tbsDivider] then B.Height := FButtonHeight
  else B.SetBounds(B.Left, B.Top, FButtonWidth, FButtonHeight);
  B.SyncImage;
end;

procedure TToolBar.Loaded;
begin
  inherited Loaded;
  SyncButtons;
end;

procedure TToolBar.SyncButtons;
var
  I: Integer;
  B: TToolButton;
begin
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TToolButton then
    begin
      B := TToolButton(Controls[I]);
      if B.FStyle in [tbsSeparator, tbsDivider] then B.Height := FButtonHeight
      else if B.FStyle = tbsDropDown then B.SetBounds(B.Left, B.Top, FButtonWidth + DropArrow, FButtonHeight)
      else B.SetBounds(B.Left, B.Top, FButtonWidth, FButtonHeight);
      B.SyncImage;
      B.Invalidate;
    end;
end;

procedure TToolBar.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  SyncButtons;
end;

procedure TToolBar.SetButtonWidth(Value: Integer);
begin
  FButtonWidth := Value;
  SyncButtons;
end;

procedure TToolBar.SetButtonHeight(Value: Integer);
begin
  FButtonHeight := Value;
  SyncButtons;
end;

procedure TToolBar.SetShowCaptions(Value: Boolean);
begin
  FShowCaptions := Value;
  SyncButtons;
end;

procedure TToolBar.SetList(Value: Boolean);
begin
  FList := Value;
  SyncButtons;
end;

{ ---- TMonthCalendar ---- }

constructor TMonthCalendar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 191;
  Height := 154;
  FShowToday := True;
  FShowTodayCircle := True;
  FFirstDayOfWeek := dowLocaleDefault;
  FMaxSelectRange := 31;
  SetDate(SysUtils.Date);
end;

procedure TMonthCalendar.SetDate(Value: TDateTime);
var
  Y, M, D: Word;
begin
  FDate := Trunc(Value);
  FEndDate := FDate;
  DecodeDate(FDate, Y, M, D);
  FShown := EncodeDate(Y, M, 1);
  Changed;
end;

procedure TMonthCalendar.SetFirstDayOfWeek(Value: TCalDayOfWeek);
begin
  FFirstDayOfWeek := Value;
  Changed;
end;

{ ten rows of the height: the title, the weekdays, six weeks, the Today line (and a gap) }
function TMonthCalendar.RowH: Integer;
begin
  Result := Height div 10;
  if Result < 8 then Result := 8;
end;

{ the first day of the first week shown: the week's first day (Monday by default, as Windows in most locales) on or
  before the month's first }
function TMonthCalendar.FirstShown: TDateTime;
var
  First, Dow: Integer;
begin
  if FFirstDayOfWeek = dowLocaleDefault then First := 0 else First := Ord(FFirstDayOfWeek);
  { DayOfWeek: 1 Sunday .. 7 Saturday; as Monday 0 .. Sunday 6 }
  Dow := (DayOfWeek(FShown) + 5) mod 7;
  Result := FShown - ((Dow - First + 7) mod 7);
  if Result = FShown then Result := FShown - 7;
end;

procedure TMonthCalendar.Paint;
var
  R, CW, I, J, First, TH, X, Y: Integer;
  Day: TDateTime;
  Y1, M1, D1, Y2, M2, D2, ShownMonth: Word;
  S: string;
  Fore, Faint: TColor;
begin
  R := RowH;
  CW := Width div 7;
  TH := Canvas.TextHeight('Ag');
  if Enabled then Fore := Font.Color else Fore := ArgbToColor(Faded(ColorToArgb(Font.Color), 38));
  Faint := ArgbToColor(Faded(ColorToArgb(Font.Color), 38));
  Canvas.Brush.Color := ArgbToColor(ColorToArgb(clWindow));
  Canvas.FillRect(Rect(0, 0, Width, Height));
  Canvas.Brush.Style := bsClear;
  { the title between its arrows }
  DecodeDate(FShown, Y1, M1, D1);
  Canvas.Font.Color := Fore;
  Canvas.Font.Style := [fsBold];
  S := LongMonthNames[M1] + ' ' + IntToStr(Y1);
  Canvas.TextOut((Width - Canvas.TextWidth(S)) div 2, (R - TH) div 2 + 2, S);
  Canvas.Font.Style := [];
  Canvas.TextOut(6, (R - TH) div 2 + 2, '<');
  Canvas.TextOut(Width - 6 - Canvas.TextWidth('>'), (R - TH) div 2 + 2, '>');
  { the weekdays' first letters }
  if FFirstDayOfWeek = dowLocaleDefault then First := 0 else First := Ord(FFirstDayOfWeek);
  Canvas.Font.Color := ArgbToColor(ThemeColor(trOnSurfaceVariant));
  for J := 0 to 6 do
  begin
    S := Copy(ShortDayNames[(First + J + 1) mod 7 + 1], 1, 2);
    Canvas.TextOut(J * CW + (CW - Canvas.TextWidth(S)) div 2, R + (R - TH) div 2, S);
  end;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ArgbToColor(ThemeColor(trOutlineVariant));
  Canvas.FillRect(Rect(4, 2 * R - 1, Width - 4, 2 * R));
  { six weeks }
  Day := FirstShown;
  DecodeDate(FShown, Y2, ShownMonth, D2);
  for I := 0 to 5 do
    for J := 0 to 6 do
    begin
      DecodeDate(Day, Y1, M1, D1);
      X := J * CW;
      Y := (2 + I) * R;
      S := IntToStr(D1);
      Canvas.Pen.Style := psClear;
      if Trunc(Day) = Trunc(FDate) then
      begin
        Canvas.Brush.Style := bsSolid;
        Canvas.Brush.Color := ArgbToColor(ThemeColor(trPrimary));
        Canvas.Ellipse(X + (CW - R) div 2, Y, X + (CW + R) div 2, Y + R);
        Canvas.Font.Color := ArgbToColor(ThemeColor(trOnPrimary));
      end
      else
      begin
        if FShowTodayCircle and (Trunc(Day) = Trunc(SysUtils.Date)) then
        begin
          Canvas.Pen.Style := psSolid;
          Canvas.Pen.Color := ArgbToColor(ThemeColor(trPrimary));
          Canvas.Brush.Style := bsClear;
          Canvas.Ellipse(X + (CW - R) div 2, Y, X + (CW + R) div 2, Y + R);
        end;
        if M1 = ShownMonth then Canvas.Font.Color := Fore else Canvas.Font.Color := Faint;
      end;
      Canvas.Brush.Style := bsClear;
      Canvas.TextOut(X + (CW - Canvas.TextWidth(S)) div 2, Y + (R - TH) div 2, S);
      Day := Day + 1;
    end;
  if FShowToday then
  begin
    Canvas.Font.Color := Fore;
    S := 'Today: ' + DateToStr(SysUtils.Date);
    Canvas.TextOut(6, 8 * R + (R - TH) div 2 + 2, S);
  end;
end;

function TMonthCalendar.NeedsClicks: Boolean;
begin
  Result := False;
end;

function TMonthCalendar.WantsTouches: Boolean;
begin
  Result := True;
end;

{ the arrows a month back or on, a day chosen - a day of the month before or after shows its month -, Today today }
procedure TMonthCalendar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  R, CW, Row, Col: Integer;
  Y1, M1, D1: Word;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if not Enabled then Exit;
  R := RowH;
  CW := Width div 7;
  if Y < R then
  begin
    DecodeDate(FShown, Y1, M1, D1);
    if X < Width div 4 then FShown := IncMonth(FShown, -1)
    else if X > Width - Width div 4 then FShown := IncMonth(FShown, 1);
    Changed;
    Exit;
  end;
  if (Y >= 8 * R) and FShowToday then
  begin
    Date := SysUtils.Date;
    Click;
    Exit;
  end;
  if Y < 2 * R then Exit;
  Row := (Y - 2 * R) div R;
  Col := X div CW;
  if (Row > 5) or (Col > 6) then Exit;
  Date := FirstShown + Row * 7 + Col;
  Click;
end;

{ ---- TRichEdit ---- }

constructor TTextAttributes.Create(AOwner: TRichEdit; AttributeType: TAttributeType);
begin
  inherited Create;
  FRichEdit := AOwner;
  FType := AttributeType;
  FColor := clWindowText;
  FName := 'MS Sans Serif';
  FSize := 8;
end;

{ the default attributes set the rich edit's font; the selected ones a span over the selection }
procedure TTextAttributes.Applied(Span: JObject);
var
  S, L: Integer;
begin
  if FType = atDefaultText then
  begin
    FRichEdit.Font.Color := FColor;
    FRichEdit.Font.Name := FName;
    FRichEdit.Font.Size := FSize;
    FRichEdit.Font.Style := FStyle;
    Exit;
  end;
  if (FRichEdit.View = nil) or (Span = nil) then Exit;
  S := FRichEdit.SelStart;
  L := FRichEdit.SelLength;
  if L <= 0 then Exit;
  { Spanned.SPAN_EXCLUSIVE_EXCLUSIVE }
  JEditable(JTextView(FRichEdit.View).getText).setSpan(Span, S, S + L, 33);
end;

procedure TTextAttributes.SetColor(Value: TColor);
begin
  FColor := Value;
  if FType = atDefaultText then Applied(nil) else Applied(JForegroundColorSpan.Create(ColorToArgb(Value)));
end;

procedure TTextAttributes.SetName(const Value: string);
begin
  FName := Value;
  if FType = atDefaultText then Applied(nil) else Applied(JTypefaceSpan.Create(Value));
end;

procedure TTextAttributes.SetSize(Value: Integer);
begin
  FSize := Value;
  if FType = atDefaultText then Applied(nil)
  else Applied(JAbsoluteSizeSpan.Create(Round(Value * 96 / 72 * FRichEdit.Scale)));
end;

{ bold and italic as one span; underlined and struck out spans of their own }
procedure TTextAttributes.SetStyle(Value: TFontStyles);
var
  B: Integer;
begin
  FStyle := Value;
  if FType = atDefaultText then
  begin
    Applied(nil);
    Exit;
  end;
  B := 0;
  if fsBold in Value then B := B or 1;
  if fsItalic in Value then B := B or 2;
  if B <> 0 then Applied(JStyleSpan.Create(B));
  if fsUnderline in Value then Applied(JUnderlineSpan.Create);
  if fsStrikeOut in Value then Applied(JStrikethroughSpan.Create);
end;

function TTextAttributes.GetHeight: Integer;
begin
  Result := Round(FSize * 96 / 72);
end;

procedure TTextAttributes.SetHeight(Value: Integer);
begin
  SetSize(Round(Abs(Value) * 72 / 96));
end;

function TTextAttributes.GetConsistentAttributes: TConsistentAttributes;
begin
  Result := [caBold, caColor, caFace, caItalic, caSize, caStrikeOut, caUnderline];
end;

procedure TTextAttributes.Assign(Source: TPersistent);
begin
  if Source is TFont then
  begin
    FColor := TFont(Source).Color;
    FName := TFont(Source).Name;
    FSize := TFont(Source).Size;
    SetStyle(TFont(Source).Style);
    SetColor(FColor);
    SetSize(FSize);
  end
  else if Source is TTextAttributes then
  begin
    FColor := TTextAttributes(Source).FColor;
    FName := TTextAttributes(Source).FName;
    FSize := TTextAttributes(Source).FSize;
    SetStyle(TTextAttributes(Source).FStyle);
    SetColor(FColor);
    SetSize(FSize);
  end
  else
    inherited Assign(Source);
end;

constructor TParaAttributes.Create(AOwner: TRichEdit);
begin
  inherited Create;
  FRichEdit := AOwner;
end;

procedure TParaAttributes.SetAlignment(Value: TAlignment);
const
  Gravity: array[TAlignment] of Integer = (51, 53, 49);   // TOP | LEFT, RIGHT, CENTER_HORIZONTAL
begin
  FAlignment := Value;
  if FRichEdit.View <> nil then JTextView(FRichEdit.View).setGravity(Gravity[Value]);
end;

constructor TRichEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDefAttributes := TTextAttributes.Create(Self, atDefaultText);
  FSelAttributes := TTextAttributes.Create(Self, atSelected);
  FParagraph := TParaAttributes.Create(Self);
  FHideScrollBars := True;
end;

destructor TRichEdit.Destroy;
begin
  FDefAttributes.Free;
  FSelAttributes.Free;
  FParagraph.Free;
  inherited Destroy;
end;

procedure TRichEdit.SetDefAttributes(Value: TTextAttributes);
begin
  FDefAttributes.Assign(Value);
end;

procedure TRichEdit.SetSelAttributes(Value: TTextAttributes);
begin
  FSelAttributes.Assign(Value);
end;

function TRichEdit.FindText(const SearchStr: string; StartPos, SearchLength: Integer; Options: TSearchTypes): Integer;
var
  S, F: string;
  P: Integer;
begin
  Result := -1;
  S := Copy(Text, StartPos + 1, SearchLength);
  F := SearchStr;
  if not (stMatchCase in Options) then
  begin
    S := AnsiUpperCase(S);
    F := AnsiUpperCase(F);
  end;
  P := Pos(F, S);
  while P > 0 do
  begin
    if not (stWholeWord in Options) or
      (((P = 1) or not (S[P - 1] in ['0'..'9', 'A'..'Z', 'a'..'z', '_'])) and
      ((P + Length(F) > Length(S)) or not (S[P + Length(F)] in ['0'..'9', 'A'..'Z', 'a'..'z', '_']))) then
    begin
      Result := StartPos + P - 1;
      Exit;
    end;
    S[P] := #0;
    P := Pos(F, S);
  end;
end;

end.