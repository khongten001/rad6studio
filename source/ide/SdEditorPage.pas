{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdEditorPage;

{ D6 Studio - one open file: code editor, and for form units the embedded form designer.
  Also implements the source bridge that keeps the Pascal unit in step with the designer
  (component fields, uses clause, event handlers, renames). }

interface

uses SdOtaD7,
  SdCompat,
  Windows, Messages, SysUtils, Classes, Controls, Forms, ExtCtrls, Menus, SdTabStrip,
  TypInfo, SdSciDefs, SdSciEdit, SdInlineCompletion, SdEncoding, SdCodeInsight, SdDocComment, SdUnused, SdInspect, SdCodeLens, SdSciPeek, SdFormSrc, SdCompletion, SdDesignHost, SdKeymaps, SdCppSrc,
  SdFormDesigner, SdDfmConvert, SdDesignUndo, SdDiagram, SdFileNames, SdHints, SdDbgEval, SdPageBar, SdZoom, SdHistory,
  SdHistoryFrame, SdRichView, SdUnitGraph, SdProfile, SdCoverage, SdSpell, SdPanels;

const
  CM_SD_DESIGNSTEP = WM_APP + 120;    // a change of the designer is over: one undo step
  CM_SD_CODEINSIGHT = WM_APP + 121;   // code insight asked for (the Open Tools API): WParam the key (InvokeCodeInsight)

type
  { what a page's problem is (TEditorPage.ProblemKind), in the order the Error List lists them: an Error Insight
    error, a warning (a code inspection), a misspelled word, a hint (code nothing uses) }
  TProblemKind = (pkError, pkWarning, pkSpelling, pkHint);

const
  ProblemKindNames: array[TProblemKind] of string = ('Error', 'Warning', 'Spelling', 'Hint');

type
  TEditorPage = class;


  { Services the main form provides to its pages }
  { a pass over the text from the lines in view and around them (TEditorPage.FollowView): the text it was made for
    (-1: none), the part of that text done, whether its next piece lies before that part, and whether a text of the
    page was done whole once (then a later text's only as its lines come into view) }
  TViewPass = record
    Version, FromPos, ToPos: Integer;
    Up, Whole: Boolean;
  end;
  TViewRangeProc = procedure(FromPos, ToPos: Integer) of object;
  TViewClearProc = procedure of object;

  TIDEServices = class
  public
    function CodeInsight: TCodeInsight; virtual; abstract;
    { the include folders and the macros the C++ index preprocesses with (the project's, the
      environment's, $(BCB)'s own): what the C++ provider needs and cannot find by itself }
    procedure CppIndexDirs(Dirs: TStrings); virtual; abstract;
    procedure CppIndexDefines(Defines: TStrings); virtual; abstract;
    { the C++Builder root ($(BCB)), where cpp32 lives }
    function CppToolRoot: string; virtual; abstract;
    function ProjectExeBase: string; virtual; abstract;
    procedure OpenFileAt(const FileName: string; Line, Col: Integer); virtual; abstract;
    procedure PageChanged(Page: TEditorPage); virtual; abstract;
    procedure FormRenamed(Page: TEditorPage; const OldName, NewName, OldClass, NewClass: string); virtual; abstract;
    { the debugger's value tip (SdHints.TSdValueTip; nothing is called): the value of Expr (ANSI) -
      False when it has none -, and the rows of an item of it that is opened }
    function EvaluateForTip(const Expr: string; out V: TDbgVar): Boolean; virtual; abstract;
    function ChildrenForTip(const Expr: string; out Vars: TDbgVarArray): Boolean; virtual; abstract;
    procedure ToggleBreakpoint(Page: TEditorPage; Line: Integer); virtual; abstract;
    procedure ShowMessage(const Text: string); virtual; abstract;
    procedure ShowStatus(const Text: string); virtual; abstract;     // the status bar's text
    procedure EditorContextMenu(Page: TEditorPage; const ScreenPt: TPoint); virtual; abstract;
    procedure ShowPage(Page: TEditorPage); virtual; abstract;      // its file tab, without the focus
    { a command of the key mapping that is a menu command of the IDE (SdKeymaps: Find, Save ...) }
    procedure EditorCommand(Page: TEditorPage; Cmd: TEdCmd; Arg: Integer); virtual; abstract;
    { visual form inheritance: the .dfm texts of form class ClassName and of its ancestors, the
      first ancestor first (False: one of them is not to be found) - Page's project's forms first }
    function AncestorDfms(Page: TEditorPage; const ClassName: string; Dfms: TStrings): Boolean; virtual; abstract;
    { the class at the base of form class ClassName's chain of project forms - the one the first of
      them derives from (TForm, TFrame, TDataModule, a custom module's class) - with the chain's
      .dfm texts in Dfms as AncestorDfms has them; '' when one of them is not to be found }
    function FormBase(Page: TEditorPage; const ClassName: string; Dfms: TStrings): string; virtual;
    { the unit that declares form class ClassName of Page's project (as AncestorDfms finds its
      form); '' when there is none }
    function FormUnitName(Page: TEditorPage; const ClassName: string): string; virtual;
    { the header a component's unit is included by in a C++ header: "Chart.hpp", or
      "Ccalendr.h" for a C++Builder sample component, whose interface is a .h }
    function CppUnitHeader(const UnitName: string): string; virtual;
    { the icon of the program Page's form shows when its Icon is empty, as an .ico file's bytes ('': the
      IDE's own), and a key that changes when that icon may have changed }
    function ProgramIconKey(Page: TEditorPage): string; virtual;
    function ProgramIcon(Page: TEditorPage): string; virtual;
    { the program Page's form runs in gets a PE header older than version 6.0 (Project | Options |
      Linker | Modern program header off, or Target Windows XP): Windows then gives its windows with
      a fixed border the narrow frame of earlier versions; by default False }
    function OldProgramHeader(Page: TEditorPage): Boolean; virtual;
    { the Diagram tab's tool bar: one for every page, on the bar of the page whose diagram is shown }
    function DiagramBar: TWinControl; virtual; abstract;
    { the main form's other bars lent to the bar of the page shown (SdPageBar): the navigation boxes
      over the code, the zoom bar, the History tab's tool bar, the designer's tool bar - nil: none }
    function NavigationBar: TWinControl; virtual;
    function ZoomBar: TWinControl; virtual;
    function HistoryBar: TWinControl; virtual;
    function DesignerBar: TWinControl; virtual;
    function CodeBar: TWinControl; virtual;        // a bar of the code view's commands (none: nil)
    function MinimapBar: TWinControl; virtual;     // ... of its minimap's, at the bar's right end (none: nil)
    function UndoBar: TWinControl; virtual;        // Undo / Redo of the code and design views (none: nil)
    { the designer's palette bar: the design view's second bar, under its page bar (none: nil) }
    function PaletteBar: TWinControl; virtual;
    function SqlBar: TWinControl; virtual;         // a .sql page's: its connection, Run (none: nil)
    { a .sql page's completion: the names of its connection's tables, or of a table's fields after 'table.', from
      Start (the name's first character) - False: none (the default) }
    function SqlCompletions(Page: TEditorPage; List: TCIItemList; var Start: Integer): Boolean; virtual;
    { the strip of a page's views (Code, Design, Diagram, Preview, History) under it: its menu (nil: none,
      the default) and its tabs at its right end (False: at its left, the default) }
    function ViewTabsMenu: TPopupMenu; virtual;
    function ViewTabsAtRight: Boolean; virtual;
    { a page's History tab is made: its menus (the main form's) }
    procedure HistoryViewMade(View: TSdHistoryView); virtual;
    { a page's Diagram tab is made: its menu (the main form's) }
    procedure DiagramViewMade(View: TSdDiagramView); virtual;
    { the Diagram tab's Units mode: the uses graph of the project FileName belongs to (its own when it is
      a project's file), FileName's node in Focus; nil - none (the default). DiagramForeignUnits: Delphi's
      units are shown, as boxes of their names (the default: they are) }
    function UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph; virtual;
    function DiagramForeignUnits: Boolean; virtual;
    { what Page's bar holds changed (Editor Options | Navigation bar, another kind of file): the
      bar of the page shown is arranged again }
    procedure PageBarChanged(Page: TEditorPage); virtual;
    { the text of a page changed at Position (LinesAdded lines more or fewer) / a component of its
      form was renamed: the Open Tools API's notifiers hear it }
    procedure PageEdited(Page: TEditorPage; Position, LinesAdded: Integer); virtual;
    { a bookmark of Page was set, taken away or named }
    procedure BookmarksChanged(Page: TEditorPage); virtual;
    { Error Insight's errors of a page are new (TEditorPage.Errors): the status bar and the list of the
      page shown follow them }
    procedure ErrorsChanged(Page: TEditorPage); virtual;
    procedure ComponentRenamed(Page: TEditorPage; const OldName, NewName: string); virtual;
    { the zoom of a page's editor changed (Ctrl+wheel; EditorOptions.Zoom): every editor takes it }
    procedure EditorZoomed(Page: TEditorPage); virtual;
    { code insight of the Open Tools API (SdOtaCodeInsight): an expert's IOTACodeInsightManager
      for the page's file takes Key - #0 the list, #1 the parameters, #2 browse at Pos, #3 the
      hint at Pos, '.' and '(' typed. True: taken (or no code insight for the file now), D6
      Studio's own code insight does nothing. The defaults: nothing taken, all allowed. }
    function CIInvoke(Page: TEditorPage; Key: Char; Pos: Integer): Boolean; virtual;
    { D6 Studio's own code insight may run on the page: its built-in manager is the file's }
    function CIOwnAllowed(Page: TEditorPage): Boolean; virtual;
    { while an expert's list or parameter hint shows on the page: its keys first (True: taken),
      the text or the caret changed, the session ended without Done (focus lost, scrolled, the
      page goes) }
    function CIKeyDown(Page: TEditorPage; var Key: Word; Shift: TShiftState): Boolean; virtual;
    function CIKeyPress(Page: TEditorPage; var Key: Char): Boolean; virtual;
    procedure CIChanged(Page: TEditorPage); virtual;
    procedure CICancel(Page: TEditorPage); virtual;
    { an expert's inline completion follows the editor of the page shown (SdOtaStudio's IKitStudioEditor): Page's text
      changed (Inserted: text went in or out), a character typed (Enter: a line break), the caret or the text placed
      (Changed: with a change of the text); a key - True: the expert took it -; a suggestion asked for at the caret now
      (Alt+\); Text shown as an answer would be (the test channel). The defaults do nothing }
    procedure InlineChanged(Page: TEditorPage; Inserted: Boolean); virtual;
    procedure InlineTyped(Page: TEditorPage; Enter: Boolean); virtual;
    procedure InlinePlaced(Page: TEditorPage; Changed: Boolean); virtual;
    function InlineKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean; virtual;
    procedure InlineTrigger(Page: TEditorPage); virtual;
    procedure InlineAnswer(Page: TEditorPage; const Text: string); virtual;
    { a link of Page's Preview tab to the file FileName (it is there): opened - a Markdown file in
      its Preview tab at the heading Anchor ('' its top) -; the default does nothing }
    procedure OpenLink(Page: TEditorPage; const FileName: string; const Anchor: WideString); virtual;
    { a page's Preview tab is made: its menu (the main form's) }
    procedure PreviewViewMade(View: TSdRichView); virtual;
    { the quick fixes of the error at Page's caret, as a menu at ScreenPt (the light bulb clicked); the default
      does nothing }
    procedure QuickFixMenu(Page: TEditorPage; const ScreenPt: TPoint); virtual;
    { Code Lens: the counts of the project's units (SdCodeLens; nil: none); the places of a lens (TCIPlace,
      taken: the default frees them) shown as a menu at ScreenPt, a choice going there - a routine's lens
      (Routine: its name's offset in the page's text; -1 none) with its call hierarchy first }
    function LensCache: TLensCache; virtual;
    { the override markers: the Browser's model of the project group's units and FileName, as their texts are now
      (nil: none - the default; the IDE keeps it until a text changes); the targets of the marker of Line (1-based)
      of Page as a menu at ScreenPt, a choice going there (the default does nothing) }
    function TypeModel(const FileName: string): TCIBrowseModel; virtual;
    procedure OverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint); virtual;
    { Peek Definition: FileName's page, opened without being shown when it is not open (Opened); nil when it
      cannot be opened (the default: none). ClosePeeked: such a page closed again, unchanged }
    function PeekPage(const FileName: string; out Opened: Boolean): TEditorPage; virtual;
    procedure ClosePeeked(Page: TEditorPage); virtual;
    { completion: the names of the units on the paths Page's text does not use that begin with Prefix, each with its
      unit (TCIItem.UseUnit), into List (the default: none); UnitUsed - such a name put in at Pos: its unit added to
      the uses clause }
    procedure UnitNames(Page: TEditorPage; const Prefix: string; List: TCIItemList); virtual;
    procedure UnitUsed(Page: TEditorPage; const UnitName: string; Pos: Integer); virtual;
    procedure ShowPlaces(Page: TEditorPage; Places: TList; const ScreenPt: TPoint; Routine: Integer); virtual;
    { the Test Explorer's marks of the tests in the gutter (TEditorPage.ShowTestMarks): the menu of Page's mark at Line
      (1-based) at ScreenPt, what that mark stands for as a tip ('' none), and the marks found again after the lines
      moved (the defaults do nothing) }
    procedure TestMarkMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint); virtual;
    function TestMarkNote(Page: TEditorPage; Line: Integer): string; virtual;
    procedure TestMarksWanted; virtual;
    { Page was saved (the default does nothing) }
    procedure PageSaved(Page: TEditorPage); virtual;
    { the breakpoints of Page into the markers of its editors: its code's, and a C++ page's header's
      (the header's editor was not read when the breakpoints were marked before); the default does nothing }
    procedure RefreshBreakMarkers(Page: TEditorPage); virtual;
  end;

  TPageBridge = class(TSdSourceBridge)
  private
    FPage: TEditorPage;
{$IFDEF RAD6}
    { the .h beside a C++ page: its text, and it written again }
    function CppHeaderFile: string;
    function CppHeaderText: string;
    procedure SetCppHeaderText(const S: string);
{$ENDIF}
  public
    function GetUnitName: string; override;
    function GetUnitFileName: string; override;
    function GetFormFileName: string; override;
    function GetProjectExeBase: string; override;
    procedure DesignerModified; override;
    procedure ComponentAdded(C: TComponent); override;
    procedure ComponentRemoved(const AName: string); override;
    procedure ComponentsAdded(List: TList); override;
    procedure ComponentsRemoved(Names: TStrings); override;
    procedure ComponentRenamed(const OldName, NewName: string); override;
    procedure RootRenamed(const OldName, NewName, OldClass, NewClass: string); override;
    function MethodExists(const AName: string): Boolean; override;
    procedure GetCompatibleMethods(TypeData: PTypeData; Proc: TGetStrProc); override;
    function CreateMethod(const AName: string; TypeData: PTypeData): Boolean; override;
    procedure RenameMethod(const OldName, NewName: string); override;
    procedure ShowMethod(const AName: string); override;
    procedure ActivateDesigner; override;
    procedure SelectionChanged; override;
    function FrameDfms(const AClassName: string; Dfms: TStrings): Boolean; override;
    procedure ChainCall(const MethodName, InstancePath, InstanceMethod: string; TypeData: PTypeData); override;
{$IFDEF RAD6}
    { a C++Builder form without an Icon shows C++Builder 6's default icon }
    function DefaultFormIcon: HICON; override;
{$ENDIF}
    function ProgramIconKey: string; override;
    function ProgramIcon: string; override;
    function OldProgramHeader: Boolean; override;
  end;

  { the page's file and its form for the History tab (SdHistoryFrame) }
  TPageHistoryHost = class(THistoryHost)
  private
    FPage: TEditorPage;
  public
    function FileName(Form: Boolean): string; override;
    function HasForm: Boolean; override;
    function CurrentText(Form: Boolean): string; override;
    function CurrentBytes(Form: Boolean): string; override;
    function TextEncoding(Form: Boolean): TSdEncoding; override;
    function Modified(Form: Boolean): Boolean; override;
    function CanEdit(Form: Boolean): Boolean; override;
    procedure Restore(Form: Boolean; const Text: string); override;
    procedure GotoLine(Line: Integer); override;
  end;

  { the views of a page, under its tabs in this order }
  TPageViewKind = (pvCode, pvHeader, pvDesign, pvDiagram, pvPreview, pvHistory);

  { what entering a view did: it is to be shown; the code is to be shown in its place (the designer
    could not be made); nothing is to change (the form shows on another page) }
  TPageViewEntry = (veShow, veCode, veStay);

  { One view of a page under its tab: its caption, whether the page's file has it, the control that
    shows it (made when it is first shown), what is brought up to date when it is entered, the
    keyboard, its zoom, its bars on the page bar, and what it does when the page's text is replaced,
    the file renamed or Editor Options change. A page has one of each kind and shows one at a time
    (TEditorPage.ShowPageView): a new tab is a kind and a class of its own. The defaults: nothing to
    bring up to date, the keyboard to FocusControl, the editors' zoom, the zoom bar alone, and a
    view shown that the file no longer has gives way to the code }
  TPageView = class
  private
    FPage: TEditorPage;
  protected
    function IsShown: Boolean;
    function Kind: TPageViewKind;
    procedure Refresh;
    property Page: TEditorPage read FPage;
  public
    constructor Create(APage: TEditorPage); virtual;
    function Tab: string; virtual; abstract;
    function Available: Boolean; virtual; abstract;
    function Control: TControl; virtual; abstract;          // nil: not made yet
    function Enter: TPageViewEntry; virtual;
    { it is shown: the keyboard to it when TakeFocus and the page's form is Active }
    procedure Activate(TakeFocus, Active: Boolean); virtual;
    procedure Shown; virtual;                               // after the page reported the change
    function FocusControl: TWinControl; virtual;
    function ZoomView: ISdZoomView; virtual;
    procedure ArrangeBar; virtual;
    { what the view puts on the page's second bar, under the page bar (nil: nothing - the bar hidden) }
    function SecondBar: TControl; virtual;
    procedure TextReplaced(FromDisk: Boolean); virtual;     // FromDisk: the file was read again
    procedure Renamed; virtual;
    procedure OptionsChanged; virtual;
  end;
  TPageViewClass = class of TPageView;

  { the page of a file: a frame, reused - one per open file (SdEditorPage.dfm: the design panel,
    the timers and their events); the editor, the Code / Design / Diagram tabs and the diagram,
    D6 Studio's own controls, are made in code. The editor is the file's text without a window of
    its own: the file area's one window shows the editor of the page shown, over the page's slot
    (TSciWindow.Follow). Pages are unnamed (SetName): many share an owner }
  TEditorPage = class(TFrame)
    DesignPanel: TPanel;
    AutoTimer: TTimer;
    HintTimer: TTimer;           // the parameter hint follows a caret that stopped moving (100 ms)
    DocTimer: TTimer;            // the completion list's chosen item: its comment beside the list after a pause
    IdentTimer: TTimer;          // Identifier matching after the caret stopped in a word (250 ms)
    NameTimer: TTimer;           // names by kind after a pause of the text and the scrolling (250 ms), then in steps
    ErrorTimer: TTimer;          // Error Insight after a pause of the text (1 s)
    UnusedTimer: TTimer;         // ... its hints of code nothing uses, after a longer one (1.5 s more)
    LensTimer: TTimer;           // Code Lens after a text without errors (2 s more), then step by step
    OverrideTimer: TTimer;       // the override markers after a text without errors (2 s more)
    SpellTimer: TTimer;          // the spelling after a pause of the text (1 s)
    procedure HintTimerTick(Sender: TObject);
    procedure DocTimerTick(Sender: TObject);
    procedure IdentTimerTick(Sender: TObject);
    procedure NameTimerTick(Sender: TObject);
    procedure ErrorTimerTick(Sender: TObject);
    procedure UnusedTimerTick(Sender: TObject);
    procedure LensTimerTick(Sender: TObject);
    procedure OverrideTimerTick(Sender: TObject);
    procedure SpellTimerTick(Sender: TObject);
    procedure AutoTimerTick(Sender: TObject);
  private
    FFileName: string;
    FUntitled: Boolean;
    FEditor: TSciEdit;
    FViewFrame: TWinControl;         // the views' flat frame: the page bar on top, the view shown under it
    FPageBar: TSdPageBar;            // the page's tool bar (SdPageBar)
    FSecondBar: TSdPageBar;          // ... a second one under it: the view's SecondBar (the design view's palette bar)
    FCodeArea: TWinControl;          // the code view: the slot
    FSlot: TSciSlot;                 // where the editor is shown
    FHeaderEditor: TSciEdit;         // a C++Builder source's header, shown in the code's slot
    FHeaderLoaded: Boolean;          // the header was read (the tab may have been shown)
    FHeaderStamp: TSdFileStamp;      // the header as it was read or written (an outside change)
    FChangedFile: string;            // the file another program wrote (CheckFileChanged): '' none
    FChangedHeader: Boolean;         // ... and it is the header, not the source
    FViewTabs: TSdTabStrip;          // the tabs of the views (themed tabs, as the dock's)
    FViews: array[TPageViewKind] of TPageView;
    FView: TPageViewKind;            // the view shown
    FKeptVersion: Integer;          // the text's TextVersion its last Unsaved version was taken of
    FDesigner: TFormDesigner;
    FDesignZoom: Integer;         // SetDesignZoom's zoom for the designer not made yet (0: none) ...
    FDesignScroll: TPoint;        // ... and its scroll positions
    FBridge: TPageBridge;
    FHasForm: Boolean;
    FDfmText: string;
    FDfmBinary: Boolean;          // the form file is binary: it is saved binary again
    FFormClass: string;
    FFormModified: Boolean;
    FFormNew: Boolean;               // a new page's form: written at the first save, not modified (Delphi 6's form editor)
    { the units of the components placed on the form: Delphi 6's designer puts them into the uses clause
      when the module is saved or compiled (AddPlacedUnits), not as they are placed. Sorted by the
      component's name, each with its TPlacedUnit (the unit, the order it was placed in: FPlacedSeq) }
    FPlacedUnits: TStringList;
    FPlacedSeq: Integer;
    FEncodingChanged: Boolean;    // converted to another encoding, not saved yet
    FDesignFailed: Boolean;
    { ReleaseDesigner: the designer is out until RestoreDesigner, which shows the Design tab again
      when it was shown and selects what was selected }
    FReleased: Boolean;
    FReleasedDesign: Boolean;
    FReleasedSel: string;
    FFormTextPage: TEditorPage;  // View as Text: the page that shows this unit's form as text
    FFormOwner: TEditorPage;     // ... this page is it: the unit whose form it shows
    FSwallowChar: Boolean;
    { what an expert's inline completion is told of the caret besides the lines around it }
    FInline: TSdInlineContext;
    FIncSearch: Boolean;           // Search | Incremental Search is on
    FIncPending: string;           // the bytes of a character typed so far (TypedIdeChar)
    FIncText: string;
    FIncStart: Integer;
    FRootKind: THostKind;
    FRootModule: TComponentClass;  // a custom module's class (DetectRootKind), nil: none
    FRootExtra: TStringList;
    FHadColor: Boolean;
    FAutoDismissed: Integer;     // start of the word whose automatic list was closed with Esc
    FIdentAt, FIdentVersion: Integer;  // ... the word and the text they were found for (-1 none)
    FNames: TSciNames;                 // names by kind: the names of the last pass (NameTimerTick)
    FNamesPass: TViewPass;             // ... the text and the part of it coloured
    FParamsPass: TViewPass;            // the parameter names before the arguments: the text and the part of it done
    FErrors: TCIErrors;                // Error Insight: the errors of the last check (ErrorTimerTick)
    FQuickFixLine: Integer;            // the line of the quick fixes' light bulb (-1: none)
    FDocKey: string;                   // the declaration of the documentation last read (CachedDoc) ...
    FDoc: TDocComment;                 // ... and it
    FErrorCount: Integer;
    FWarningCount: Integer;             // C++: bcc32's warnings - the list shows them, the tab does not
    FWarnings: TCIErrors;               // ... the warnings of the last check
    FErrorsVersion: Integer;           // ... the text they were found in (-1: none)
    FErrorsGen: Integer;               // ... the declarations of every page then (PagesDeclGen)
    FErrorsStamp: Integer;             // a new number for every new list of errors (ErrorsStampGen)
    FUnused: TUnusedResult;            // Error Insight's hints: code nothing uses (SdUnused; nil none)
    FInspect: TInspectResult;          // Error Insight's warnings: the code inspections (SdInspect; nil none) ...
    FInspectOff: string;               // ... Editor Options' inspections off they were found with
    FInspectStamp: Integer;            // ... and the saved patterns' stamp (SdStructSearch.InspectStamp)
    FUnusedVersion: Integer;           // ... the text they were found in (-1: none)
    FLenses: TLensResult;              // Code Lens: the lenses shown (SdCodeLens; nil none)
    FLensVersion: Integer;             // ... the text they were found in (-1: none)
    FLensGen: Integer;                 // ... the texts of every page then (ErrorInsightGen)
    FLensPlace: Integer;               // ... Editor Options' Code Lens position they were shown with
    FValuesShown: Boolean;             // the values of a stop at the lines' ends (ShowDebugValues)
    FOverrideVersion: Integer;         // the override markers: the text they were found in (-1: none) ...
    FOverrideGen: Integer;             // ... the declarations of every page then (PagesDeclGen)
    FOverridesShown: Boolean;          // ... some are shown
    FCoverageGen: Integer;             // the Test Explorer's coverage shown: its run (ShowCoverage)
    FTestLines, FTestImages: array of Integer;   // the tests' marks (ShowTestMarks), 0-based lines ...
    FAppliedLines: array of Integer;   // ... and Edit and Continue's (ShowAppliedMarks): the gutter's images of lines
    FStaleCoverage: Integer;           // ... the run whose coverage went with an edit (0: none)
    FPeek: TSciPeek;                   // Peek Definition: the definition shown under a line of the code (nil: none)
    FPeekPage: TEditorPage;            // ... the page of its file when that is another one (nil: this file's)
    FPeekOpened: Boolean;              // ... that page was opened for it, not shown since
    FUnusedGen: Integer;               // ... the declarations of every page then (PagesDeclGen)
    FSpell: TCIErrors;                 // the misspelled words of the last check (SdSpell; SpellTimerTick) ...
    FSpellCount: Integer;
    FSpellVersion: Integer;            // ... the text they were found in (-1: none)
    FSpellGen: Integer;                // ... SdSpell.SpellGen then
    FSpellKey: string;                 // ... the Spelling page's switches then (SpellOptionsKey)
    FSpellCheck: TSpellCheck;          // the check under way (nil: none) ...
    FSpellCheckVersion: Integer;       // ... of this text
    FSpellCheckGen: Integer;           // ... SdSpell.SpellGen at its start
    FSpellCheckKey: string;            // ... the Spelling page's switches then
    FSpellViewShown: Boolean;          // ... the findings in view are shown
    FSnapshot: TCISnapshot;            // what the passes over the text share (Snapshot; nil none) ...
    FSnapshotVersion: Integer;         // ... the text it is of
    FSnapshotGen: Integer;             // ... the declarations of every page then (PagesDeclGen)
    FDeclHash: Cardinal;               // the text's declarations as PagesDeclGen took them last (TakeDeclHash) ...
    FDeclHashKnown: Boolean;           // ... taken
    FSerial: Integer;                  // the page's number, never another page's (PageSerials)
    { the text's changes are counted (SCN_MODIFIED): the completion list and the parameter hint
      are refreshed once for each change of the text or the caret, not again for the same state }
    FTextVersion: Integer;
    FListVersion, FListCaret: Integer;     // ... what the completion list saw last
    FUnitsWanted: Boolean;                 // ... it may take the names of the units not used (OfferUnitNames) ...
    FUnitsAdded: Boolean;                  // ... and has them
    FHintVersion, FHintCaret: Integer;     // ... what the parameter hint saw last
    FFileStamp: TSdFileStamp;    // the file as it was read or written (an outside change)
    FUndo: TDesignUndo;          // the designer's undo and redo
    FUndoBusy: Boolean;          // ... a step is being taken back or made again
    FStepPosted: Boolean;        // ... CM_SD_DESIGNSTEP is on its way (or FStepTimer waits)
    FStepTimer: TTimer;          // ... the step waits for an arrow key held in the designer to be let go
    FTabMarked: Boolean;         // its file tab shows the modified mark
    FMarked: Boolean;            // modified without a change (MarkModified) until it is saved
    FFileSystem: string;         // an expert's file system the file is read and written through ('' the disk)
    FFsAge: Integer;             // ... the file's age there when it was read or written
    FFsBinary: Boolean;          // ... a binary form file, shown as text: written binary again
    FBookmarkCols: array[0..9] of Integer;   // the column of each bookmark (bytes into its line)
    FBookmarkNames: array[0..9] of string;   // ... the name the Bookmarks view gave it ('' none)
    { the tests' marks and the applied routines' into the gutter, a line's test mark first }
    procedure ShowLineIcons;
    procedure ViewTabsChange(Sender: TObject);
    procedure ViewTabsPress(Sender: TObject);
    function GetBookmarkName(N: Integer): string;
    procedure SetBookmarkName(N: Integer; const Value: string);
    procedure UpdateViewTabs;
    procedure AddViewTabs(Tabs: TStrings);
    { a C++Builder source's header: read when its tab is first shown, saved with the page }
    function GetHeaderFile: string;
    procedure EnsureHeaderLoaded;
    procedure ResetHeader;
    procedure SaveHeader;
    function HeaderText: string;
    procedure SetHeaderText(const S: string);
    function HeaderModified: Boolean;
    function CheckHeaderChanged: Boolean;
    function GetHeaderView: Boolean;
    procedure HeaderEditorModified(Sender: TObject; ModType, Position, Len, LinesAdded: Integer);
    procedure HeaderEditorSavePoint(Sender: TObject);
    procedure HeaderEditorUpdateUI(Sender: TObject; Updated: Integer);
    procedure ShowView(TakeFocus: Boolean);
    { the form has changes not saved (its text, the designer's) }
    function FormChanged: Boolean;
    { a form's text as its file holds it: binary when the file is }
    function FormBytesOf(const Dfm: string): string;
    procedure DiagramGoto(Sender: TObject; const FileName: string; Line, Col: Integer);
    function GetDiagramUnits: Boolean;
    procedure SetDiagramUnits(Value: Boolean);
    procedure PreviewLink(Sender: TObject; const Target: WideString);
    procedure ShowViewOf(Kind: TPageViewKind; Value, TakeFocus: Boolean);
    { the designer goes (Reload, DropDesigner), its zoom and scroll positions kept for the one made next
      (EnsureDesigner); ToCode: the page shows its code, else only when it showed the design }
    procedure FreeDesigner(ToCode: Boolean);
    function GetDesignView: Boolean;
    function GetDiagramView: Boolean;
    function GetHistoryView: Boolean;
    function GetPreviewView: Boolean;
    function GetDiagram: TSdDiagramView;
    function GetHistory: TSdHistoryView;
    function GetPreview: TSdRichView;
    procedure EditorCharAdded(Sender: TObject; Ch: Integer);
    procedure EditorUpdateUI(Sender: TObject; Updated: Integer);
    procedure EditorViewApplied(Sender: TObject);
    procedure NamesChanged;
    function NamesWanted: Boolean;
    function FollowView(var Pass: TViewPass; Wanted: Boolean; Fill: TViewRangeProc; Clear: TViewClearProc;
      Deadline: Cardinal): Boolean;
    procedure TextLoaded(FromDisk: Boolean);
    function ParamNamesWanted: Boolean;
    function CodeInsightOn: Boolean;
    procedure ShowParamNames(FromPos, ToPos: Integer);
    procedure ClearParamNames;
    procedure ErrorsChanged;
    function ErrorsWanted: Boolean;
    { its text is one code insight reads (Pascal, or C++ when this product has the provider) }
    function CIWanted: Boolean;
    function Snapshot: TCISnapshot;
    function TakeDeclHash: Boolean;
    procedure TakeErrors(const Source: string);
    { C++: the warnings of the check out of FErrors, so that the errors alone count (ErrorCount,
      the Error List's tab) and the warnings follow them in the list }
    procedure SplitCppWarnings;
    procedure UnusedWanted(Notify: Boolean);
    procedure ProblemsChanged;
    procedure ClearUnused;
    procedure ShowUnused;
    function SpellOn: Boolean;
    procedure CheckSpelling;
    procedure ClearSpelling;
    procedure ShowSpelling;
    function KindProblems(K: TProblemKind; out List: TCIErrors): Integer;
    function KindCurrent(K: TProblemKind): Boolean;
    procedure LensWanted;
    procedure OverridesWanted;
    procedure ClearOverrideMarks;
    function OverrideNoteAt(Line: Integer): string;
    function TakeLenses: Boolean;
    function LensLine(I: Integer): Integer;
    function LensAtEnd(I: Integer): Boolean;
    procedure ShowLenses;
    procedure EditorLensClick(Sender: TObject; Line: Integer; AtEnd: Boolean; X, Y: Integer);
    procedure ColourNames(FromPos, ToPos: Integer);
    procedure EditorModified(Sender: TObject; ModType, Position, Len, LinesAdded: Integer);
    procedure EditorSavePoint(Sender: TObject);
    procedure EditorKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditorKeyPress(Sender: TObject; var Key: Char);
    function IncSearchFind(FromPos: Integer): Boolean;
    procedure EndIncSearch;
    procedure EditorMarginClick(Sender: TObject; Margin, Line: Integer; Shift: TShiftState);
    procedure EditorCommand(Sender: TObject; Cmd: TEdCmd; Arg: Integer);
    procedure EditorCtrlClick(Sender: TObject; Position: Integer);
    procedure EditorDwellStart(Sender: TObject; Position, X, Y: Integer);
    procedure EditorDwellEnd(Sender: TObject);
    { the editor that raised an event: the code's, or the one the page shows in its slot }
    function EditorOf(Sender: TObject): TSciEdit;
    { the hover tips shown for this page's editor go: the code tip, and with Value the value tip }
    procedure HideTips(Value: Boolean);
    procedure EditorFocusChange(Sender: TObject);
    procedure EditorMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure UpdateParamHint(Force: Boolean);
    { the documentation of the declaration on Line of FileName (TCodeInsight.DeclarationDoc), read again only for
      another declaration - or this page's text changed }
    function CachedDoc(const FileName: string; Line: Integer; Routine: Boolean): TDocComment;
    { the completion list's chosen item changed (or it closed): its tip follows after a pause (DocTimer) }
    procedure CompletionSelected(Sender: TObject);
    { a parameter hint's: of the first of its routines that has some (Index: its hint; -1 none) }
    procedure ParamHintDoc(const Hints: TCIParamHintArray; out Doc: TDocComment; out Index: Integer);
    procedure IdentCaretMoved;
    { an expert's inline completion: the ghost text and the request gone (the text or the caret changed), asked again
      after a pause when AskAgain; the ghost text put in at the caret }

    procedure EditorZoom(Sender: TObject);
    procedure CompletionTextChanged;
    { Editor Options | Code Insight | Complete names from all units: into List the names of the units on the paths the
      text does not use that begin with the prefix at PrefixStart, once it is two characters long (False: not yet) }
    function OfferUnitNames(PrefixStart: Integer; List: TCIItemList): Boolean;
    { the text before PrefixStart ends with a dot (blanks between): a member is completed }
    function AfterDot(PrefixStart: Integer): Boolean;
    { an item put in by the completion list: one of a unit not used adds the unit to the uses clause }
    procedure CompletionAccepted(const Item: TCIItem; PrefixStart: Integer);
    procedure ToggleDeclImpl;
    { Peek Definition: its close box, Esc, the line gone (OnClose); its file's name clicked (OnPromote); Esc in it
      closes it unless a list or hint of the code takes the key (OnEscape); the other file's page given up -
      closed when it was opened for the peek and not changed or shown since }
    procedure PeekClose(Sender: TObject);
    procedure PeekPromote(Sender: TObject);
    function PeekEscape(Sender: TObject): Boolean;
    procedure ReleasePeekPage;
    procedure OpenCompletion(Auto: Boolean);
    function AutoPrefixAtCaret(var StartPos: Integer): string;
    function ChosenEncoding(var E: TSdEncoding): Boolean;
    procedure SetFileSystem(const Value: string);
    procedure SaveToFileSystem;
    procedure TakeText(const AFileName, AFileSystem, Text: string; E: TSdEncoding; RO: Boolean;
      Age: Integer; Binary: Boolean);
    procedure DetectRootKind;
    procedure FormMessage(const Text: string);      // "Unit1.dfm: Text" in Messages
    function DfmToHost(const Dfm: string; Own: Boolean = True): string;
    function DfmFromHost(const Dfm: string): string;
    { Src in place of the source (Old: the source as it was); one undo step of the editor. The
      designer's own edits (ForDesigner) are part of the designer's undo step as well. }
    function SourceEdit(var Src: string; const Old: string; ForDesigner: Boolean = False): Boolean;
    function ReplaceSource(const NewSource: string; var Pos: Integer; var OldText, Removed, Inserted: string): Boolean;
    function LoadAncestors(const Dfm: string; Anc: TStrings): Boolean;
    function ReadAncestors(Anc: TStrings): Boolean;
    procedure ReadFormAgain(const Before, Text: string);
    procedure DesignChanged;
    procedure DesignSelectionChanged;
    procedure PostDesignStep;
    procedure CommitDesignStep;
    procedure TakeDesignStep(Back: Boolean);
    procedure CMDesignStep(var Message: TMessage); message CM_SD_DESIGNSTEP;
    procedure StepTimerTick(Sender: TObject);
    procedure CMCodeInsight(var Message: TMessage); message CM_SD_CODEINSIGHT;
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
    procedure WMWindowPosChanged(var Message: TWMWindowPosChanged); message WM_WINDOWPOSCHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure SetName(const NewName: TComponentName); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    { Delphi's bookmarks 0..9 (Toggle / Goto Bookmarks: the main form's actions, Shift+Ctrl+0..9 and Ctrl+0..9).
      A change tells the IDE (TIDEServices.BookmarksChanged); a bookmark set anew has no name }
    procedure ToggleBookmark(N: Integer);
    procedure SetBookmark(N: Integer);
    procedure DeleteBookmark(N: Integer);
    { the caret line's bookmarks taken away - or, when it has none, the first number not in use set
      there; False: all ten are in use elsewhere }
    function ToggleLineBookmark: Boolean;
    { bookmark N's line (0-based; -1: not set) and column (bytes into its line, no further than its end) }
    function BookmarkLine(N: Integer): Integer;
    function BookmarkCol(N: Integer): Integer;
    procedure GotoBookmark(N: Integer);
    { bookmark N's name ('' none: the Bookmarks view names it) }
    property BookmarkNames[N: Integer]: string read GetBookmarkName write SetBookmarkName;
    { Complete Class at Cursor (Shift+Ctrl+C): SdFormSrc.FSCompleteClass, one undo step, the caret
      in the first new body; False: nothing to complete }
    function CompleteClass(FinishProperties: Boolean): Boolean;
    { View as Text (Alt+F12, Delphi's): this page shows Owner's form as .dfm text - Owner's
      designer goes then (DropDesigner); View as Form: the text back into the form (False: it
      cannot be read, the page stays). Saving either page saves the unit and its form
      (TakeFormText) }
    procedure ShowFormText(Owner: TEditorPage);
    procedure DropDesigner;
    { a design package the form uses leaves the process and comes back (a rebuild of an installed
      package): ReleaseDesigner frees the designer and keeps the form's text with its unsaved changes,
      RestoreDesigner makes the designer again from that text, with its selection and the Design tab
      as they were. The form's undo steps go. }
    procedure ReleaseDesigner;
    procedure RestoreDesigner;
    function ApplyFormText: Boolean;
    procedure TakeFormText;
    { the units of the components placed since the last save that are on the form still, into the
      uses clause (one undo step): before the module is saved or compiled }
    procedure AddPlacedUnits;
    { ... those units, each once in the order their first component was placed, added to Units (code
      insight counts them in the unit's scope already) }
    procedure PlacedUnitNames(Units: TStrings);
    { the component named CompName placed, its class from unit UnitName; ... renamed; all forgotten
      (FPlacedUnits) }
    procedure PlaceUnit(const CompName, UnitName: string);
    procedure RenamePlacedUnit(const OldName, NewName: string);
    procedure ClearPlacedUnits;
    procedure DetachFormText;
    function FormFileName: string;                  // the unit's form file
    property FormOwner: TEditorPage read FFormOwner;
    property FormTextPage: TEditorPage read FFormTextPage;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadFromFile(const AFileName: string);
    { the file of an expert's file system (IOTAFileSystem): AFileName as the expert gives it (no
      path of the disk), read through it in the encoding its bytes tell - a binary form file of a
      file system of files as text -, read-only when the file system says so. Saved, the page
      writes through it; Save As writes to the disk and leaves it. An error raises. }
    procedure LoadFromFileSystem(const AFileName, AFileSystem: string);
    { an existing file shown with Text, not read: a creator's of an existing file (IOTACreator)
      gives it - not modified }
    procedure LoadWithText(const AFileName, AFileSystem, Text: string);
    { the file read again from the disk, written by another program meanwhile (the main form
      asks Delphi's question first): the text in its encoding and the form from its .dfm - the
      designer of the old form goes (the caller lets the Object Inspector and the Object TreeView
      go of it first) and is made again when the page shows the form }
    procedure Reload;
    { File | Reopen with Encoding: the file's bytes read again in AEncoding, remembered at once;
      Convert to Encoding: the text kept, written in AEncoding from now on - remembered when the
      file is saved (under the name it is saved as) and its bytes would not tell it
      (EncodingWritten), so that unsaved bytes are never read in it }
    procedure ReopenWithEncoding(const AEncoding: TSdEncoding);
    function ConvertToEncoding(const AEncoding: TSdEncoding): Boolean;
    function Encoding: TSdEncoding;
    procedure RememberEncoding(const AEncoding: TSdEncoding);
    { a new file in memory: untitled (Save asks for its name), or Named - AFileName, written
      when the page is saved }
    procedure NewFile(const AFileName, Source, DfmText: string; Named: Boolean = False);
    function Save: Boolean;
    function SaveAs(const NewFileName: string): Boolean;
    { under another name, nothing written - the page modified (Delphi 6's IOTAModule.FileName) }
    procedure Rename(const NewFileName: string);
    { Delphi drops event handlers that were never filled in when a unit is saved or compiled }
    procedure RemoveEmptyHandlers;
    { the form as Save writes it ('' without a form); the unit's bytes are Editor.FileBytes }
    function CurrentDfm: string;
    function Modified: Boolean;
    { the text needs saving - its changes, an expert's mark, a new encoding, no file yet: Modified
      without the form's changes (the Open Tools API's source editor) }
    function SourceModified: Boolean;
    { modified although nothing changed (the Open Tools API's MarkModified): Save asks for it, until
      it is saved }
    procedure MarkModified;
    function GetSource: string;
    function GetDfmText: Boolean;
    procedure SetDfmText(Value: Boolean);
    procedure SetSource(const NewSource: string);
    { ... as one undo step of the editor (the IDE's edits of a unit: Use Unit, To-Do comments ...) }
    procedure SetSourceUndoable(const NewSource: string);
    { the header's includes of a unit that has only a .h (CppFixIncludes): the tab's text
      changed and saved, or the file's - the include the build reads is right then }
    procedure HealCppHeader(Dirs: TStrings);
    function IsPascal: Boolean;
    { this page's text is one the C++ provider reads: the code of a C++ project, or its header
      (always False in a product without a C++ provider) }
    function IsCppInsight: Boolean;
    { the editor the user is looking at: the code, or the header shown in the code's slot }
    function CodeEditor: TSciEdit;
    { ... as the events see it (the code's when the sender is not an editor) }
    function ShownEditor: TSciEdit;
    { ... and its file, its text }
    function CodeFile: string;
    function CodeText: string;
    { the header's text when the header was read (False: not read yet - the caller reads the file) }
    function HeaderTextForInsight(out Text: string): Boolean;
    { Error Insight asked again (a C++ check finished in the background) }
    procedure RefreshErrors;
    function IsSql: Boolean;                        // a .sql file's (the Data Explorer runs it)
    function UnitName: string;
    { the title of its file tab (a modified file's tab shows a dot: SetTabModified) }
    function TabCaption: string;
    function TabCaptionW: WideString;
    { the mark its tab shows (the main form sets the tab's title and this together) }
    property TabMarked: Boolean read FTabMarked write FTabMarked;
    function IsUnitFile: Boolean;
{$IFDEF RAD6}
    { a C++Builder source: its form (if any) is designed from the .dfm beside it }
    function IsCpp: Boolean;
    { the page is a source the debugger sets breakpoints in: a Delphi unit, a C++ source or header }
    function CanBreakpoint: Boolean;
{$ENDIF}
    { 1-based; Col is the column of code insight and the parser (the bytes of the line before
      the place + 1: tabs and characters of several bytes as they count there). A column as the
      user sees it (tabs to their stops) is Editor.GotoLineCol's. }
    procedure GotoLine(Line, Col: Integer);
    { Delphi's TCustomEditControl.ShowText (the Code Explorer's Enter): TopLine the window's top line
      (0: the text's first), then the caret at Line, Col (code insight's columns), scrolled into view
      as little as needed }
    procedure ShowText(TopLine, Line, Col: Integer);
    function EnsureDesigner: Boolean;
    { DesignZoomText }
    function GetDesignZoomText: string;
    procedure SetDesignZoomText(const Value: string);
    { Edit | Undo and Redo in the design view: every change of the designer is one step, the
      unit's source goes back with the form (SdDesignUndo) }
    function CanDesignUndo: Boolean;
    function CanDesignRedo: Boolean;
    procedure DesignUndo;
    procedure DesignRedo;
    function DesignUndoState: string;        // test mode: undo steps/redo steps
    { the designer is shown: a frame placed on its form or an ancestor of its form that changed
      since the form was read (its open page's changes too) - the form is read again, its own
      changes and the selection kept }
    procedure FollowAncestors;
    { the form's text NewText (as CurrentDfm gives it) in place of the current one - a component
      renamed in a frame or an ancestor the form is built from renames its "inherited" entries:
      the designer reads it, or (none made yet) it is the form's text from now on }
    procedure TakeChangedForm(const NewText: string);
    { a rename changed the form's class (Refactor | Rename): the designer goes - it was made for
      the old class - and the page keeps the form's new text (NewDfm, as CurrentDfm gives it);
      the design view makes the designer again }
    procedure FormClassRenamed(const NewClass, NewDfm: string);
    { the view Kind shown (its tab chosen), when the file has it; False: it is not shown (the code
      may be in its place: the designer could not be made) }
    function ShowPageView(Kind: TPageViewKind; TakeFocus: Boolean = True): Boolean;
    { the keyboard to the view shown, as its tab gives it (the view's Activate): the editor, the
      designed form, the diagram ... - while the main window is active }
    procedure FocusView;
    { Value: the design view; else the code (also from the other views) }
    procedure ShowDesign(Value: Boolean; TakeFocus: Boolean = True);
{$IFDEF RAD6}
    { the header tab of a C++Builder source (its .h; False: the code) }
    procedure ShowHeader(Value: Boolean; TakeFocus: Boolean = True);
{$ENDIF}
    { the Diagram tab: Value - the unit's classes, made again from its text; else the code }
    procedure ShowDiagram(Value: Boolean; TakeFocus: Boolean = True);
    function CanDiagram: Boolean;          // a Pascal unit, program or package
    { the History tab: Value - the file's versions against its text now; else the code }
    procedure ShowHistory(Value: Boolean; TakeFocus: Boolean = True);
    { the file has a History tab: a file of the disk while Editor Options keep the files' history }
    function CanHistory: Boolean;
    { the Preview tab: Value - the Markdown file rendered from its text as it is now; else the code }
    procedure ShowPreview(Value: Boolean; TakeFocus: Boolean = True);
    function CanPreview: Boolean;          // a Markdown file
    { the code at the source's line Line (0-based; -1: as it is): the Code tab, the caret there }
    procedure ShowSourceLine(Line: Integer);
    { the versions of the page's file or its form file changed (SdHistory.OnHistoryChanged) }
    procedure HistoryChanged;
    { Editor Options changed: each view takes them (the History tab comes or goes, the Preview tab's
      code takes the editor's font and colours), the tabs follow }
    procedure ViewOptionsChanged;
    { the strip of the views' tabs takes the IDE's menu and side for it (IDE.ViewTabsMenu, ViewTabsAtRight) }
    procedure ViewTabsChanged;
    { the text in the editor kept as a version of Kind (hkUnsaved, hkClosed, hkReloaded) - the
      unit's and its form's, each when it has changes not saved; hkUnsaved only when the text
      changed since the last one }
    procedure KeepVersion(Kind: THistoryKind);
    { the unit and its form as the disk has them: a version of each that another program changed
      since its newest (SdHistory.HistoryCheckDisk) }
    procedure CheckHistoryDisk;
    function CodeView: Boolean;            // the editor is shown (neither design, diagram, history nor preview)
    { the tab of the view shown: Code, Design, Diagram, Preview or History }
    function ViewTab: string;
    { the navigation boxes over the code: on a Pascal file while Editor Options shows them }
    function NavigationWanted: Boolean;
    procedure ApplyNavigationBar;          // ... the bar of the page shown follows a change
    { the page bar holds the zoom bar first, then what the view shown puts there - the navigation
      boxes over a Pascal file's code, the Diagram tab's buttons, the History tab's bar: the main
      form's bars, lent to the page shown (TAppBuilder.ArrangePageBar, while nothing of the centre
      reaches the screen) }
    procedure ArrangePageBar;
    property PageBar: TSdPageBar read FPageBar;
    property SecondBar: TSdPageBar read FSecondBar;
    { the zoom of the view shown: the editors' (one for every editor), the designer's (each form's
      own), the diagram's (each page's own) }
    function ZoomView: ISdZoomView;
    procedure ToggleView;
    { code insight as Delphi's key mapping asks for it - Key #0 the list (Ctrl+Space), #1 the
      parameters (Shift+Ctrl+Space), '.' and '(' typed: an expert's manager for the file (the
      Open Tools API), else D6 Studio's own }
    procedure InvokeCodeInsight(Key: Char);
    procedure ShowCompletion;
    procedure ShowParamHint;
    function TemplateAccepted(const Item: TCIItem; PrefixStart: Integer): Boolean;
    { Ctrl+J: the code templates of the file type for the word at the caret - one that matches it
      exactly goes in at once, else the list (SdCodeTemplates) }
    procedure ShowCodeTemplates;
    { Edit | Format Source: the lines of the selection (Selection, with
      one), else the whole text, by the formatter options - one undo step; the caret, the
      selection and the lines in view stay with their text. '' or why it could not be done }
    function FormatSource(Selection: Boolean): string;
    { the formatter can format the text of this page (a Pascal source or a form file) }
    function CanFormat: Boolean;
    { Search | Incremental Search (Ctrl+E): typed characters search from the caret; Ctrl+E again
      finds the next match }
    procedure IncrementalSearch;
    procedure FindDeclarationAtCaret;
    { the declaration of the name at Pos of the text, as Find Declaration finds it (Item.FileName this file's when
      code insight leaves it empty); False: none, or no code insight }
    function DeclarationAt(Pos: Integer; out Item: TCIItem): Boolean;
    { Peek Definition (Alt+F12): the declaration of the name at the caret - at the peek's caret while it has the
      keyboard - shown under the caret's line in an editor laid into the code (SdSciPeek), where it is edited;
      a file that is not open is opened for it without being shown. ClosePeek: it goes (the keyboard back to the
      code when it had it) }
    procedure PeekDefinition;
    procedure ClosePeek;
    property Peek: TSciPeek read FPeek;
    procedure CloseCodePopups;
    function WordAtCaret: string;       // in the system code page (the IDE's strings)
    { the designator the word at the caret ends (P^.Field, Items[I].Name; no parentheses: the
      debugger's dialogs may call what they evaluate), in the system code page }
    function DesignatorAtCaret: string;
    function CheckFileChanged: Boolean;
    { the file CheckFileChanged found changed (ChangedFile) has changes not saved: the header's
      (reloading it discards those) or the source's (a header's reload keeps them) }
    function ChangedFileModified: Boolean;
    { the header another program wrote since it was read: it is read again, the source's text stays }
    procedure ReloadHeader;
    { the question about a file another program wrote was answered No: asked again only after its next change }
    procedure ClearFileChanged;
    procedure SimulateKey(Key: Word; Shift: TShiftState);    // automated tests
    property FileName: string read FFileName;
    { the ID of the expert's file system the file is read and written through ('' the disk):
      set, the next Save writes through it ('' the disk again) }
    property FileSystem: string read FFileSystem write SetFileSystem;
    property FileStamp: TSdFileStamp read FFileStamp;  // the file as it was read or last written
    { the file another program wrote since it was read or saved (CheckFileChanged): a C++Builder
      source's header when that is the one, else the source itself; '' when none }
    property ChangedFile: string read FChangedFile;
    property TextVersion: Integer read FTextVersion;   // goes up with every change of the text
    { a number of its own: no other page of the session has it (a stamp of its text with TextVersion) }
    property Serial: Integer read FSerial;
    { Error Insight: the errors of the text as last checked (code insight's Diagnose, in the text's
      order; their places then - the editor's marks move with the text: Editor.ErrorAt), their number,
      a number no other list of any page has had (0: none yet) }
    property Errors: TCIErrors read FErrors;
    property ErrorCount: Integer read FErrorCount;
    { Error Insight's error at the caret - the one the caret is in or at the end of, else the first of the
      caret's line -, only while the errors are the text's (no change since they were found) }
    function ErrorAtCaret(out E: TCIError): Boolean;
    { the errors (Errors) are of the text as it is: their places are its places }
    function ErrorsCurrent: Boolean;
    { Error Insight's hints - code nothing uses, faded (SdUnused) -, found when the text had no errors and
      still its own (none when Editor Options' Fade unused code is off) }
    function HintCount: Integer;
    { Error Insight's warnings - the code inspections (SdInspect) -, found with the hints (none when Editor Options'
      Code inspections is off) }
    function WarningCount: Integer;
    { the misspelled words (SdSpell) of the text's comments, strings and prose, checked after a pause in any
      language (none when Editor Options' Check spelling is off) }
    function SpellingCount: Integer;
    { the problems of every kind, in TProblemKind's order - the errors, the warnings, the misspelled words, the
      hints: Index 0 .. ProblemCount - 1 (the Error List's rows) }
    function ProblemCount: Integer;
    function Problem(Index: Integer): TCIError;
    function ProblemKind(Index: Integer): TProblemKind;
    function IsHint(Index: Integer): Boolean;
    function IsWarning(Index: Integer): Boolean;
    { problem E (a misspelling, else an error, warning or hint) is of the text as it is }
    function ProblemCurrent(const E: TCIError): Boolean;
    { the spelling checked again after a pause: the language, the dictionary or the Spelling page changed }
    procedure SpellingChanged;
    { the units the hints say the text does not use, into Units }
    procedure UnusedUnitNames(Units: TStrings);
    { Code Lens: the lenses shown (nil: none) }
    property Lenses: TLensResult read FLenses;
    { the values of a stop (Debugger Options | Show values inline): of the variables named on the lines of the routine
      around line StopLine (0-based), from its begin to StopLine, at the lines' ends - read in the frame shown
      (IDE.EvaluateForTip), each cut to MaxLen characters; a line where a value differs from Before's of the same
      routine and expression (the stops before this one) in the Changed inline values colour. Current takes the values
      (this stop's). They go when the text changes. }
    procedure ShowDebugValues(StopLine, MaxLen: Integer; Before, Current: TStrings);
    procedure ClearDebugValues;
    property DebugValuesShown: Boolean read FValuesShown;
    { a profile's heat of this file's lines in the code editor (Profiler heat colour): each sampled line's share at
      its end, a strip in the gutter by its level (P nil: none). It goes when the text changes }
    procedure ShowProfileHeat(P: TSdProfile);
    { the Test Explorer's: the marks of the tests in the gutter - Images[K] (indexes of the IDE's icons) at line
      Lines[K] (1-based); they go when lines are added or removed, and the IDE is asked for them again -, and the
      coverage of this file of the run Gen (C nil: none), which goes when the text changes and does not come back:
      only a later run's (another Gen) is shown }
    procedure ShowTestMarks(const Lines, Images: array of Integer; Count: Integer);
    procedure ShowCoverage(C: TSdFileCoverage; Gen: Integer);
    { an expert's inline completion may be asked for: the code is shown and can be edited, no incremental search,
      peek or completion list }
    function InlineAllowed: Boolean;
    { an expert's inline completion asked for at the caret now }
    procedure TriggerInlineCompletion;
    { a suggestion shown at the caret as an answer would be (the test channel; an IDE string) }
    procedure ShowSuggestion(const Text: string);
    { what an expert's inline completion is told at the caret besides the lines First .. Last around it (0-based; the
      editor's text) }
    function InlineContextAt(First, Last: Integer): string;
    { the ghost text shown as <line>: <text> (1-based, its line breaks as \n; 0 none), for the state dump }
    function GhostDump: string;
    { what an expert's inline completion would be told at the caret besides the lines around it (GhostContext), for
      the test channel }
    function InlineContext: string;
    { the tests' marks as <line>:<image index>; (1-based), for the state dump }
    function TestMarksDump: string;
    { Edit and Continue's: the routines applied to the running program, a mark at line Lines[K] (1-based) of each, under
      the tests' marks; they go when lines are added or removed, until the next Apply }
    procedure ShowAppliedMarks(const Lines: array of Integer; Count: Integer);
    { the applied routines' marks as <line>; (1-based), for the state dump }
    function AppliedMarksDump: string;
    { the override markers as <line>: <what it stands for>; (1-based), for the state dump }
    function OverrideMarksDump: string;
    { the quick fixes' light bulb (MK_QUICKFIX) on the caret's line while it has a problem that may have
      fixes (ProblemHasFixes) }
    procedure UpdateQuickFixMark;
    property ErrorsStamp: Integer read FErrorsStamp;
    property Untitled: Boolean read FUntitled;
    property Editor: TSciEdit read FEditor;
    property Slot: TSciSlot read FSlot;
    { a C++Builder source's header (.h) and the view that shows it }
    property HeaderEditor: TSciEdit read FHeaderEditor;
    property HeaderFile: string read GetHeaderFile;
    property HeaderLoaded: Boolean read FHeaderLoaded;
    property HeaderView: Boolean read GetHeaderView;
    property Designer: TFormDesigner read FDesigner;
    { the form designer's zoom and scroll positions (TFormDesigner.GetView) as 'zoom,x,y', the main form's
      memory of the forms' zooms and the project desktop's: '' at 100 % at 0, 0, and without a designer or a
      view to give it. Set: to the designer, or kept for the designer made next (EnsureDesigner) }
    property DesignZoomText: string read GetDesignZoomText write SetDesignZoomText;
    property HasForm: Boolean read FHasForm;
    property View: TPageViewKind read FView;
    property DesignView: Boolean read GetDesignView;
    property DiagramView: Boolean read GetDiagramView;
    property Diagram: TSdDiagramView read GetDiagram;    // nil until the tab was first shown
    { the Diagram tab shows the units' uses (Units mode), not the unit's classes; a change shows it again }
    property DiagramUnits: Boolean read GetDiagramUnits write SetDiagramUnits;
    property HistoryView: Boolean read GetHistoryView;
    property History: TSdHistoryView read GetHistory;    // nil until the tab was first shown
    property PreviewView: Boolean read GetPreviewView;
    property Preview: TSdRichView read GetPreview;       // nil until the tab was first shown
    property FormClass: string read FFormClass;
    property FormModified: Boolean read FFormModified;
    { the form file is text, else binary (the designer's Text DFM): a change is saved with the form }
    property DfmText: Boolean read GetDfmText write SetDfmText;
  end;

var
  IDE: TIDEServices;
  CompletionPopup: TCompletionPopup;
  ParamHint: TParamHintWindow;
  { the editors' hover tips: code - a declaration, an expert's hint -, the debugger's
    value }
  CodeTip: TSdCodeTip;
  ValueTip: TSdValueTip;

{ an event type's parameters as a declaration writes them ("Sender: TObject"); Names (nil: not
  wanted) gets their names }
function MethodParamsFromTypeData(TypeData: PTypeData; var ResultType: string; Names: TStrings = nil): string;

{ an inherited form's .dfm: "inherited Form2: TForm2" (visual form inheritance) }
function IsInheritedDfm(const Dfm: string): Boolean;

{ a number that goes up with every change of a page's text: what was made of the open files' texts is current while
  it stays }
function PagesTextGen: Integer;
{ ... that goes up only when an edit changed a page's declarations - its text outside its routines' bodies, or the
  lines of a body (DeclarationsHash) -, or a page changed since its file was read closed: what was made of the other
  units' interfaces and declarations (Error Insight, the override markers' model) is current while it stays. Skip: a
  page whose own edits are left for a later call (its own passes follow its text by its version) }
function PagesDeclGen(Skip: TEditorPage = nil): Integer;

{ Text below is editor text (the encoding of a file that is not open: SdSettings.FileEncoding).
  A file has been written as Bytes in E: E is remembered when the bytes alone would read as
  another encoding (ASCII text in UTF-8), or when another one was remembered }
procedure EncodingWritten(const FileName, Bytes: string; const E: TSdEncoding);
{ a file read as the editor opens it; E: its encoding }
function ReadSourceFile(const FileName: string; out E: TSdEncoding): string;
{ ... as editor text of E, to be put into a page of that encoding (converted when it can be) }
function ReadSourceFileAs(const FileName: string; const E: TSdEncoding): string;
{ Text written into a file in E (EncodingWritten); the bytes written }
function WriteSourceFile(const FileName, Text: string; const E: TSdEncoding): string;
{ ... a file the IDE rewrites without its editor (Format Project): its history's versions before and
  after the write (SdHistory), Writer named in it }
procedure RewriteSourceFile(const FileName, Text: string; const E: TSdEncoding; const Writer: string);
{ a form file's bytes as the IDE's text of it - a binary one converted, a text one's characters of
  the system code page as D6 Studio's }
function FormTextOfBytes(const Bytes: string): string;

{ the misspelled words of Editor's text - editor text of Encoding - into List, as Error Insight keeps its errors
  (Line, Col, the message in that encoding), the Spelling page's switches followed; their number }
function EditorSpelling(Editor: TSciEdit; const Encoding: TSdEncoding; out List: TCIErrors): Integer;
{ ... in two parts: the check of Editor's text, made in steps (its comments, strings and prose by its lexer's styles,
  the names its code uses left out), and its findings so far as Error Insight's errors }
function EditorSpellCheck(Editor: TSciEdit; const Encoding: TSdEncoding): TSpellCheck;
function SpellCheckErrors(Editor: TSciEdit; const Encoding: TSdEncoding; Check: TSpellCheck; out List: TCIErrors): Integer;
{ the fixes of a misspelled word E (SdSpell's message) of Source - editor text of code page CodePage - into Fixes
  (SdQuickFix.TQuickFix): Windows' suggestions in its place, or the second of a word written twice taken out with the
  blanks before it; the word into the user's dictionary (qfAddWord) and ignored (qfIgnoreWord) }
procedure SpellingFixes(const Source: string; const E: TCIError; CodePage: Integer; Fixes: TList);
{ problem E may have quick fixes: a misspelled word always (its dictionary), another by its message
  (SdQuickFix.HasQuickFixes) }
function ProblemHasFixes(const E: TCIError): Boolean;

var
  { True when this product has a C++ provider: SdCppInsight sets it in its initialization. d6studio
    and d7studio do not compile that unit, so it stays False there and every check below that reads
    it behaves exactly as before }
  CppInsightAvailable: Boolean = False;

{ the C++ files code insight can read: a source or a header (the header view of a C++ form too) }
function IsCppInsightFile(const AFileName: string): Boolean;

implementation

{$R *.dfm}

uses
  Proxies, Graphics, ShellAPI, SdUI, SdProject, SdSettings, SdDiag, SdPasParser, SdEditorThemes, SdEditorOptions,
  SdCodeTemplates, SdFormatter, SdFormatterOptions, SdPageFileSystem, SdRichDoc, SdMarkdown, SdQuickFix, SdDelphiDir,
  SdParamNames, SdPasBlocks, SdLineValues, SdTypeHierarchy, SdHash, SdDfmText, SdStructSearch, SdIcons, SdPasLex;

const
  MaxIdentText = 1024 * 1024;      // a larger text: the word's places by text, not by code insight
  { a larger text: no names by kind. A pass after an edit costs the parse - measured 10 .. 17 ms a
    MB on Delphi 6's largest units -, so up to ~150 ms here; the block structure's limit }
  MaxNamesText = 8 * 1024 * 1024;
  NameViewMargin = 40;             // the lines above and below the view whose names are coloured first
  NamePause = 250;                 // the names by kind after a pause of the text and the scrolling (ms) ...
  NameStepLines = 100;             // ... then the rest of the text in pieces of this many lines
  { a step of the work done in the background - the names by kind, the spelling - (ms) and the pause before the next:
    the keyboard and the painting between }
  StepBudget = 25;
  StepPause = 10;
  ParamHintTextPause = 200;        // the parameter hint asked again this long after the text's last change (ms) ...
  ParamHintCaretPause = 100;       // ... and after the caret's last move
  { a name's kind (code insight's) as the element of the editor's colours }
  KindElements: array[TCIKind] of TEditorElement = (
    eeIdentifier, eeIdentifier,                       // ckUnknown, ckKeyword
    eeUnitName, eeConstant, eeVariable,               // ckUnit, ckConst, ckVar
    eeType, eeType, eeType, eeType, eeType,           // ckType, ckClass, ckInterface, ckRecord, ckEnum
    eeConstant,                                       // ckEnumValue
    eeRoutine, eeRoutine, eeRoutine, eeRoutine,       // ckProcedure, ckFunction, ckConstructor, ckDestructor
    eeProperty, eeField, eeParameter, eeLocalVar,     // ckProperty, ckField, ckParam, ckLocalVar
    eeIdentifier, eeConstant, eeIdentifier);          // ckLabel, ckResourceString, ckTemplate
  { the tabs below a Pascal page }
  CodeTab = 'Code';
  DesignTab = 'Design';
  DiagramTab = 'Diagram';
  HistoryTab = 'History';
  PreviewTab = 'Preview';

type
  { the views of a page inside the views' flat 1 px frame: the page bar at the top, under it the
    view shown - the code view (the editor window lies over its slot), the design view, the
    diagram. They cover it but for the frame; the frame is in the client area, so that the slot's
    place adds up from the controls' bounds before there are windows (TSciWindow.Place) }
  TViewFrame = class(TSdControl)
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure Paint; override;
  end;

  { the code view of a page: its slot, which the editor window lies over }
  TCodeArea = class(TSdControl)
  private
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
  end;

  { the page's views (TPageView): the code, the form designer, the Diagram, Preview and History tabs }
  TCodePageView = class(TPageView)
  public
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    procedure Activate(TakeFocus, Active: Boolean); override;
    procedure ArrangeBar; override;
  end;

  { a C++Builder source's header (.h), beside the source under its own tab }
  THeaderPageView = class(TPageView)
  public
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    procedure Activate(TakeFocus, Active: Boolean); override;
    procedure TextReplaced(FromDisk: Boolean); override;
    procedure Renamed; override;
    procedure OptionsChanged; override;
  end;

  TDesignPageView = class(TPageView)
  public
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    function Enter: TPageViewEntry; override;
    procedure Activate(TakeFocus, Active: Boolean); override;
    function ZoomView: ISdZoomView; override;
    procedure ArrangeBar; override;
    function SecondBar: TControl; override;
  end;

  TDiagramPageView = class(TPageView)
  private
    FDiagram: TSdDiagramView;
    FWasShown: Boolean;          // shown before: its selection and place stay
    FUnits: Boolean;             // Units mode: the units' uses, not the unit's classes
    FShownUnits: Boolean;        // ... the mode it was shown in last
  public
    destructor Destroy; override;
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    function Enter: TPageViewEntry; override;
    function FocusControl: TWinControl; override;
    function ZoomView: ISdZoomView; override;
    procedure ArrangeBar; override;
    procedure TextReplaced(FromDisk: Boolean); override;
  end;

  TPreviewPageView = class(TPageView)
  private
    FPreview: TSdRichView;
    FWasShown: Boolean;          // shown before: its place stays
    FVersion: Integer;           // the page's TextVersion it shows (-1: to be read again)
  public
    constructor Create(APage: TEditorPage); override;
    destructor Destroy; override;
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    function Enter: TPageViewEntry; override;
    function FocusControl: TWinControl; override;
    function ZoomView: ISdZoomView; override;
    procedure TextReplaced(FromDisk: Boolean); override;
    procedure Renamed; override;
    procedure OptionsChanged; override;
  end;

  THistoryPageView = class(TPageView)
  private
    FHistory: TSdHistoryView;
    FHost: TPageHistoryHost;
  public
    destructor Destroy; override;
    function Tab: string; override;
    function Available: Boolean; override;
    function Control: TControl; override;
    function Enter: TPageViewEntry; override;
    procedure Shown; override;
    function FocusControl: TWinControl; override;
    procedure ArrangeBar; override;
    procedure TextReplaced(FromDisk: Boolean); override;
    procedure Renamed; override;
    procedure OptionsChanged; override;
  end;

const
  PageViewClasses: array[TPageViewKind] of TPageViewClass = (TCodePageView, THeaderPageView, TDesignPageView,
    TDiagramPageView, TPreviewPageView, THistoryPageView);
procedure TViewFrame.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

procedure TViewFrame.AdjustClientRect(var Rect: TRect);
begin
  inherited AdjustClientRect(Rect);
  InflateRect(Rect, -1, -1);
end;

procedure TViewFrame.Paint;
var
  R: TRect;
begin
  R := ClientRect;
  UIDrawBorder(Canvas.Handle, R);
  InflateRect(R, -1, -1);
  UIFill(Canvas.Handle, R, clWindow);
end;

procedure TCodeArea.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

procedure TCodeArea.Paint;
begin
  UIFill(Canvas.Handle, ClientRect, clWindow);
end;

{ shown or hidden with the code view: the window over the slot follows }
procedure TCodeArea.CMVisibleChanged(var Message: TMessage);
var
  I: Integer;
begin
  inherited;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TSciSlot then TSciSlot(Controls[I]).Changed;
end;

function MethodParamsFromTypeData(TypeData: PTypeData; var ResultType: string; Names: TStrings): string;
var
  P: PChar;
  I: Integer;
  Flags: TParamFlags;
  PName, PType, S: string;
begin
  Result := '';
  ResultType := '';
  P := @TypeData^.ParamList;
  for I := 1 to TypeData^.ParamCount do
  begin
    Flags := TParamFlags(Pointer(P)^);
    Inc(P, SizeOf(TParamFlags));
    PName := PShortString(P)^;
    if Names <> nil then Names.Add(PName);
    Inc(P, Length(PName) + 1);
    PType := PShortString(P)^;
    Inc(P, Length(PType) + 1);
    S := '';
    if pfVar in Flags then S := 'var '
    else if pfConst in Flags then S := 'const '
    else if pfOut in Flags then S := 'out ';
    S := S + PName;
    if PType <> '' then
    begin
      S := S + ': ';
      if pfArray in Flags then S := S + 'array of ';
      S := S + PType;
    end;
    if Result <> '' then Result := Result + '; ';
    Result := Result + S;
  end;
  if TypeData^.MethodKind = mkFunction then ResultType := PShortString(P)^;
end;

{ ---------------------------------------------------------------- TIDEServices }

procedure TIDEServices.RefreshBreakMarkers(Page: TEditorPage);
begin
end;

function TIDEServices.FormBase(Page: TEditorPage; const ClassName: string; Dfms: TStrings): string;
begin
  Result := '';
end;

function TIDEServices.FormUnitName(Page: TEditorPage; const ClassName: string): string;
begin
  Result := '';
end;

function TIDEServices.CppUnitHeader(const UnitName: string): string;
begin
  if UnitName = '' then Result := '' else Result := UnitName + '.hpp';
end;

function TIDEServices.ProgramIconKey(Page: TEditorPage): string;
begin
  Result := '';
end;

function TIDEServices.ProgramIcon(Page: TEditorPage): string;
begin
  Result := '';
end;

function TIDEServices.OldProgramHeader(Page: TEditorPage): Boolean;
begin
  Result := False;
end;

function TIDEServices.NavigationBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.ZoomBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.HistoryBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.DesignerBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.CodeBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.SqlBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.SqlCompletions(Page: TEditorPage; List: TCIItemList; var Start: Integer): Boolean;
begin
  Result := False;
end;

function TIDEServices.MinimapBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.ViewTabsMenu: TPopupMenu;
begin
  Result := nil;
end;

function TIDEServices.ViewTabsAtRight: Boolean;
begin
  Result := False;
end;

function TIDEServices.UndoBar: TWinControl;
begin
  Result := nil;
end;

function TIDEServices.PaletteBar: TWinControl;
begin
  Result := nil;
end;

procedure TIDEServices.HistoryViewMade(View: TSdHistoryView);
begin
end;

procedure TIDEServices.DiagramViewMade(View: TSdDiagramView);
begin
end;

function TIDEServices.UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph;
begin
  Focus := nil;
  Result := nil;
end;

function TIDEServices.DiagramForeignUnits: Boolean;
begin
  Result := True;
end;
procedure TIDEServices.PageBarChanged(Page: TEditorPage);
begin
end;

var
  { goes up with every change of a page's text: Error Insight checks a page again when it is shown
    after another page's text changed (code insight reads the open files' texts) }
  ErrorInsightGen: Integer = 0;
  { the last number given to a page's list of errors (ErrorsStamp): unique over every page, so that a
    page made where a closed one was is never taken for it }
  ErrorsStampGen: Integer = 0;

function PagesTextGen: Integer;
begin
  Result := ErrorInsightGen;
end;

var
  { PagesDeclGen's number, and the pages edited since it was worked out last }
  DeclsGen: Integer = 0;
  DeclPages: TList = nil;
  { the last page's serial number (TEditorPage.Serial) }
  PageSerials: Integer = 0;

function PagesDeclGen(Skip: TEditorPage = nil): Integer;
var
  I: Integer;
begin
  if DeclPages <> nil then
    for I := DeclPages.Count - 1 downto 0 do
      if DeclPages[I] <> Skip then
      begin
        if TEditorPage(DeclPages[I]).TakeDeclHash then Inc(DeclsGen);
        DeclPages.Delete(I);
      end;
  Result := DeclsGen;
end;

procedure TIDEServices.PageEdited(Page: TEditorPage; Position, LinesAdded: Integer);
begin
end;

procedure TIDEServices.BookmarksChanged(Page: TEditorPage);
begin
end;

procedure TIDEServices.ErrorsChanged(Page: TEditorPage);
begin
end;

procedure TIDEServices.ComponentRenamed(Page: TEditorPage; const OldName, NewName: string);
begin
end;

procedure TIDEServices.EditorZoomed(Page: TEditorPage);
begin
end;

function TIDEServices.CIInvoke(Page: TEditorPage; Key: Char; Pos: Integer): Boolean;
begin
  Result := False;
end;

function TIDEServices.CIOwnAllowed(Page: TEditorPage): Boolean;
begin
  Result := True;
end;

function TIDEServices.CIKeyDown(Page: TEditorPage; var Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
end;

function TIDEServices.CIKeyPress(Page: TEditorPage; var Key: Char): Boolean;
begin
  Result := False;
end;

procedure TIDEServices.CIChanged(Page: TEditorPage);
begin
end;

procedure TIDEServices.CICancel(Page: TEditorPage);
begin
end;

procedure TIDEServices.InlineChanged(Page: TEditorPage; Inserted: Boolean);
begin
end;

procedure TIDEServices.InlineTyped(Page: TEditorPage; Enter: Boolean);
begin
end;

procedure TIDEServices.InlinePlaced(Page: TEditorPage; Changed: Boolean);
begin
end;

function TIDEServices.InlineKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
end;

procedure TIDEServices.InlineTrigger(Page: TEditorPage);
begin
end;

procedure TIDEServices.InlineAnswer(Page: TEditorPage; const Text: string);
begin
end;

procedure TIDEServices.OpenLink(Page: TEditorPage; const FileName: string; const Anchor: WideString);
begin
end;

procedure TIDEServices.PreviewViewMade(View: TSdRichView);
begin
end;

procedure TIDEServices.QuickFixMenu(Page: TEditorPage; const ScreenPt: TPoint);
begin
end;

function TIDEServices.LensCache: TLensCache;
begin
  Result := nil;
end;

function TIDEServices.TypeModel(const FileName: string): TCIBrowseModel;
begin
  Result := nil;
end;

procedure TIDEServices.OverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
begin
end;

procedure TIDEServices.TestMarkMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
begin
end;

function TIDEServices.TestMarkNote(Page: TEditorPage; Line: Integer): string;
begin
  Result := '';
end;

procedure TIDEServices.TestMarksWanted;
begin
end;

procedure TIDEServices.PageSaved(Page: TEditorPage);
begin
end;

procedure TIDEServices.ShowPlaces(Page: TEditorPage; Places: TList; const ScreenPt: TPoint; Routine: Integer);
var
  I: Integer;
begin
  for I := 0 to Places.Count - 1 do TObject(Places[I]).Free;
  Places.Clear;
end;

function TIDEServices.PeekPage(const FileName: string; out Opened: Boolean): TEditorPage;
begin
  Opened := False;
  Result := nil;
end;

procedure TIDEServices.ClosePeeked(Page: TEditorPage);
begin
end;

procedure TIDEServices.UnitNames(Page: TEditorPage; const Prefix: string; List: TCIItemList);
begin
end;

procedure TIDEServices.UnitUsed(Page: TEditorPage; const UnitName: string; Pos: Integer);
begin
end;

{ ---------------------------------------------------------------- TPageBridge }

{$IFDEF RAD6}
function TPageBridge.CppHeaderFile: string;
begin
  Result := ChangeFileExt(FPage.FFileName, '.h');
end;

function TPageBridge.CppHeaderText: string;
var
  Bytes: string;
  E: TSdEncoding;
begin
  { the header tab's text, with its unsaved changes, when it is open }
  if FPage.FHeaderLoaded then
  begin
    Result := FPage.FHeaderEditor.GetText;
    Exit;
  end;
  Result := '';
  if not FileExistsU(CppHeaderFile) then Exit;
  Bytes := ReadFileU(CppHeaderFile);
  E := FileEncoding(CppHeaderFile, Bytes);
  Result := DecodeFile(Bytes, E, False);
end;

{ the header written again, in the encoding it had (a BOM or another code page
  stays); the IDE's text is UTF-8, the file's bytes as its encoding makes them.
  While the header tab is open the change goes into its editor and is saved with
  the page. }
procedure TPageBridge.SetCppHeaderText(const S: string);
var
  Raw, Data: string;
  E: TSdEncoding;
  Lost: Boolean;
  FS: TFileStream;
begin
  if FPage.FHeaderLoaded then
  begin
    FPage.SetHeaderText(S);
    Exit;
  end;
  if (S = '') or not FileExistsU(CppHeaderFile) then Exit;
  Raw := ReadFileU(CppHeaderFile);
  E := FileEncoding(CppHeaderFile, Raw);
  Data := EncodeFile(S, E, Lost);
  FS := TFileStream.Create(CppHeaderFile, fmCreate);
  try
    if Data <> '' then FS.WriteBuffer(Data[1], Length(Data));
  finally
    FS.Free;
  end;
end;
{$ENDIF}

function TPageBridge.GetUnitName: string;
begin
  Result := FPage.UnitName;
end;

function TPageBridge.GetUnitFileName: string;
begin
  Result := FPage.FFileName;
end;

function TPageBridge.GetFormFileName: string;
begin
  Result := FPage.FormFileName;
end;

function TPageBridge.GetProjectExeBase: string;
begin
  if IDE <> nil then Result := IDE.ProjectExeBase else Result := '';
end;

function TPageBridge.ProgramIconKey: string;
begin
  if IDE <> nil then Result := IDE.ProgramIconKey(FPage) else Result := '';
end;

function TPageBridge.ProgramIcon: string;
begin
  if IDE <> nil then Result := IDE.ProgramIcon(FPage) else Result := '';
end;

function TPageBridge.OldProgramHeader: Boolean;
begin
  Result := (IDE <> nil) and IDE.OldProgramHeader(FPage);
end;

procedure TPageBridge.DesignerModified;
begin
  FPage.FFormModified := True;
  FPage.DesignChanged;
  if IDE <> nil then IDE.PageChanged(FPage);
end;

procedure TPageBridge.SelectionChanged;
begin
  FPage.DesignSelectionChanged;
end;

procedure TPageBridge.ComponentAdded(C: TComponent);
var
  L: TList;
begin
  L := OnePointer(C);
  try
    ComponentsAdded(L);
  finally
    L.Free;
  end;
end;

procedure TPageBridge.ComponentRemoved(const AName: string);
var
  L: TStringList;
begin
  L := OneString(AName);
  try
    ComponentsRemoved(L);
  finally
    L.Free;
  end;
end;

{ their fields in one edit of the unit (one undo step of the code editor's), their units remembered }
procedure TPageBridge.ComponentsAdded(List: TList);
var
  Src, Old, U: string;
  Names, Types: TStringList;
  C: TComponent;
  I: Integer;
begin
{$IFDEF RAD6}
  { a C++Builder form unit: the components' fields go into the header's
    __published section, their classes' units into its includes }
  if FPage.IsCpp then
  begin
    { a C++ form with no header beside it - a C++ Android form, whose whole class is in the .cpp that the build
      makes anew from the .dfm: the components live in the .dfm only, so there are no fields here to add }
    if not FileExistsU(CppHeaderFile) then Exit;
    Src := CppHeaderText;
    for I := 0 to List.Count - 1 do
    begin
      C := TComponent(List[I]);
      if C = nil then Continue;
      U := ClassUnitName(C.ClassType);
      if U <> '' then
      begin
        if IDE <> nil then U := IDE.CppUnitHeader(U) else U := U + '.hpp';
        Src := CppAddInclude(Src, U);
      end;
      Src := CppAddField(Src, C.ClassName, C.Name);
    end;
    SetCppHeaderText(Src);
    Exit;
  end;
{$ENDIF}
  Names := TStringList.Create;
  Types := TStringList.Create;
  try
    for I := 0 to List.Count - 1 do
    begin
      C := TComponent(List[I]);
      if C = nil then Continue;      // gone meanwhile
      Names.Add(C.Name);
      Types.Add(C.ClassName);
      { a placed frame: the designer made its class (no unit of its own) - the unit is the project's
        that declares it }
      if csInline in C.ComponentState then
      begin
        if IDE <> nil then U := IDE.FormUnitName(FPage, C.ClassName) else U := '';
      end
      else
        U := ClassUnitName(C.ClassType);
      if U <> '' then FPage.PlaceUnit(C.Name, U);
    end;
    Src := FPage.GetSource;
    Old := Src;
    FSAddFields(Src, FPage.FFormClass, Names, Types);
    FPage.SourceEdit(Src, Old, True);
  finally
    Types.Free;
    Names.Free;
  end;
end;

procedure TPageBridge.ComponentsRemoved(Names: TStrings);
var
  Src, Old: string;
  I: Integer;
begin
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    { a C++ Android form has no header (its components live in the .dfm): nothing to remove there }
    if not FileExistsU(CppHeaderFile) then Exit;
    Src := CppHeaderText;
    for I := 0 to Names.Count - 1 do Src := CppRemoveField(Src, Names[I]);
    SetCppHeaderText(Src);
    Exit;
  end;
{$ENDIF}
  Src := FPage.GetSource;
  Old := Src;
  FSRemoveFields(Src, FPage.FFormClass, Names);
  FPage.SourceEdit(Src, Old, True);
end;

procedure TPageBridge.ComponentRenamed(const OldName, NewName: string);
var
  Src, Old: string;
begin
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    SetCppHeaderText(CppRenameField(CppHeaderText, OldName, NewName));
    if IDE <> nil then IDE.ComponentRenamed(FPage, OldName, NewName);
    Exit;
  end;
{$ENDIF}
  Src := FPage.GetSource;
  Old := Src;
  FSRenameField(Src, FPage.FFormClass, OldName, NewName);
  FPage.SourceEdit(Src, Old, True);
  FPage.RenamePlacedUnit(OldName, NewName);
  if IDE <> nil then IDE.ComponentRenamed(FPage, OldName, NewName);
end;

procedure TPageBridge.RootRenamed(const OldName, NewName, OldClass, NewClass: string);
var
  Src, Old: string;
begin
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    SetCppHeaderText(CppRenameClass(CppHeaderText, OldClass, NewClass));
    Src := FPage.GetSource;
    Old := Src;
    Src := CppRenameClass(Src, OldClass, NewClass);
    if Src <> Old then FPage.SourceEdit(Src, Old, True);
    FPage.FFormClass := NewClass;
    if IDE <> nil then IDE.FormRenamed(FPage, OldName, NewName, OldClass, NewClass);
    Exit;
  end;
{$ENDIF}
  Src := FPage.GetSource;
  Old := Src;
  FSRenameClass(Src, OldClass, NewClass);
  FSRenameFormVar(Src, NewClass, OldName, NewName);
  FPage.FFormClass := NewClass;
  FPage.SourceEdit(Src, Old, True);
  if IDE <> nil then IDE.FormRenamed(FPage, OldName, NewName, OldClass, NewClass);
end;

{ a frame of the project: its chain of form files ends at TFrame }
function TPageBridge.FrameDfms(const AClassName: string; Dfms: TStrings): Boolean;
begin
  Result := (IDE <> nil) and SameText(IDE.FormBase(FPage, AClassName, Dfms), 'TFrame');
end;

{$IFDEF RAD6}
function TPageBridge.DefaultFormIcon: HICON;
begin
  if FPage.IsCpp then Result := BcbDefaultFormIcon else Result := 0;
end;
{$ENDIF}

function TPageBridge.MethodExists(const AName: string): Boolean;
begin
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    Result := CppHasMethod(CppHeaderText, AName);
    Exit;
  end;
{$ENDIF}
  Result := FSMethodExists(FPage.GetSource, FPage.FFormClass, AName);
end;

procedure TPageBridge.GetCompatibleMethods(TypeData: PTypeData; Proc: TGetStrProc);
var
  Names, Sigs: TStringList;
  Params, ResType, Want: string;
  I: Integer;
begin
{$IFDEF RAD6}
  { a C++Builder unit: the header's methods with the event's parameters; the
    strings are offered by the Object Inspector's event editor }
  if FPage.IsCpp then
  begin
    Params := CppParamsFromDelphi(MethodParamsFromTypeData(TypeData, ResType));
    CppEnumMethods(CppHeaderText, Params, Proc);
    Exit;
  end;
{$ENDIF}
  Names := TStringList.Create;
  Sigs := TStringList.Create;
  try
    Params := MethodParamsFromTypeData(TypeData, ResType);
    Want := FSNormalizeSignature(TypeData^.MethodKind = mkFunction, Params, ResType);
    FSGetMethods(FPage.GetSource, FPage.FFormClass, Names, Sigs);
    for I := 0 to Names.Count - 1 do
      if (I < Sigs.Count) and SameText(Sigs[I], Want) then Proc(Names[I]);
  finally
    Names.Free;
    Sigs.Free;
  end;
end;

function TPageBridge.CreateMethod(const AName: string; TypeData: PTypeData): Boolean;
var
  Src, Old, Params, ResType: string;
  L, C: Integer;
begin
{$IFDEF RAD6}
  { a C++Builder event handler: its declaration in the header, its body in the
    .cpp; the parameters are the event's own (Sender, and whatever else the
    event passes), as C++ declares them }
  if FPage.IsCpp then
  begin
    Params := CppParamsFromDelphi(MethodParamsFromTypeData(TypeData, ResType));
    if Params = '' then Params := 'TObject *Sender';
    SetCppHeaderText(CppAddDecl(CppHeaderText, AName, Params));
    Src := FPage.GetSource;
    Old := Src;
    Src := CppAddBody(Src, FPage.FFormClass, AName, Params);
    if Src <> Old then FPage.SourceEdit(Src, Old, True);
    Result := True;
    Exit;
  end;
{$ENDIF}
  Src := FPage.GetSource;
  Old := Src;
  Params := MethodParamsFromTypeData(TypeData, ResType);
  Result := FSAddMethod(Src, FPage.FFormClass, AName, Params, ResType, L, C);
  if Result then FPage.SourceEdit(Src, Old, True);
end;

{ the position in Src where its line Line (1-based) starts; 0: Src has fewer lines }
function LineStartPos(const Src: string; Line: Integer): Integer;
var
  N: Integer;
begin
  Result := 1;
  N := 1;
  while (N < Line) and (Result <= Length(Src)) do
  begin
    if Src[Result] = #10 then Inc(N);
    Inc(Result);
  end;
  if N <> Line then Result := 0;
end;

{ the first statement of the new handler MethodName: the call of the placed frame's handler with
  the same parameters - Frame21.Button1Click(Sender); -, or for an ancestor's handler (InstancePath
  '') "inherited;", a line of its own at the body's indent }
procedure TPageBridge.ChainCall(const MethodName, InstancePath, InstanceMethod: string; TypeData: PTypeData);
var
  Src, Old, ResType, Call, EOL: string;
  Names: TStringList;
  L, C, I, P: Integer;
begin
  Src := FPage.GetSource;
  Old := Src;
  if not FSFindMethodBody(Src, FPage.FFormClass, MethodName, L, C) then Exit;
  if InstancePath = '' then
    Call := 'inherited'
  else
  begin
    Names := TStringList.Create;
    try
      MethodParamsFromTypeData(TypeData, ResType, Names);
      Call := InstancePath + '.' + InstanceMethod;
      if Names.Count > 0 then
      begin
        Call := Call + '(';
        for I := 0 to Names.Count - 1 do
        begin
          if I > 0 then Call := Call + ', ';
          Call := Call + Names[I];
        end;
        Call := Call + ')';
      end;
    finally
      Names.Free;
    end;
    if ResType <> '' then Call := 'Result := ' + Call;
  end;
  if Pos(#13#10, Src) > 0 then EOL := #13#10 else EOL := #10;
  P := LineStartPos(Src, L);         // the start of the body's line L
  if P = 0 then Exit;
  Insert(StringOfChar(' ', C - 1) + Call + ';' + EOL, Src, P);
  FPage.SourceEdit(Src, Old, True);
end;

procedure TPageBridge.RenameMethod(const OldName, NewName: string);
var
  Src, Old: string;
begin
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    SetCppHeaderText(CppRenameMethod(CppHeaderText, OldName, NewName));
    Src := FPage.GetSource;
    Old := Src;
    Src := CppRenameMethod(Src, OldName, NewName);
    if Src <> Old then FPage.SourceEdit(Src, Old, True);
    Exit;
  end;
{$ENDIF}
  Src := FPage.GetSource;
  Old := Src;
  if FSRenameMethod(Src, FPage.FFormClass, OldName, NewName) then FPage.SourceEdit(Src, Old, True);
end;

procedure TPageBridge.ShowMethod(const AName: string);
var
  Src, Old: string;
  L, C, P, E: Integer;
begin
  Src := FPage.GetSource;
  Old := Src;
{$IFDEF RAD6}
  if FPage.IsCpp then
  begin
    { into the body, as in a Delphi form: the first line between the braces; a body
      with nothing between them gets a blank line with a Tab }
    if CppGoToMethodBody(Src, FPage.FFormClass, AName, L, C) then
    begin
      if Src <> Old then FPage.SourceEdit(Src, Old, True);
      FPage.ShowDesign(False);
      { a place within the line by its bytes (a Tab is one, so the caret goes after it);
        past the line's end in the editor's virtual space (a blank line's indentation) }
      if (C - 1) > Length(FPage.FEditor.GetLineText(L - 1)) then
        FPage.FEditor.GotoLineColVirtual(L - 1, C - 1)
      else
        FPage.FEditor.GotoLineByte(L - 1, C - 1);
      if FPage.FEditor.CanFocus then FPage.FEditor.SetFocus;
    end
    else
    begin
      { no body (a handler declared inline, say): its signature's line }
      L := CppMethodLine(Src, FPage.FFormClass, AName);
      if L > 0 then
      begin
        FPage.ShowDesign(False);
        FPage.FEditor.GotoLineColVirtual(L - 1, 0);
        if FPage.FEditor.CanFocus then FPage.FEditor.SetFocus;
      end;
    end;
    Exit;
  end;
{$ENDIF}
  if FSFindMethodBody(Src, FPage.FFormClass, AName, L, C) then
  begin
    { a body that begins with "inherited;" (an ancestor's handler made the form's own): the caret on
      the line after it, as Delphi puts it }
    P := LineStartPos(Src, L);
    if P > 0 then
    begin
      E := P;
      while (E <= Length(Src)) and not (Src[E] in [#13, #10]) do Inc(E);
      if SameText(Trim(Copy(Src, P, E - P)), 'inherited;') and (LineStartPos(Src, L + 1) > 0) then Inc(L);
    end;
    FPage.ShowDesign(False);
    { like Delphi: in an empty body the caret waits at the statement indentation }
    FPage.FEditor.GotoLineColVirtual(L - 1, C - 1);
    if FPage.FEditor.CanFocus then FPage.FEditor.SetFocus;
  end;
end;

{ IDesigner.Activate. Borland's design windows (action list editor, menu designer ...) call it
  every time they become the active window: "my form is the current one". The form's page and
  its design view come up - but never the keyboard focus. Taking it deactivates the window that
  called: it lost the focus with every click and could not be closed, because the click on its
  close button activates it first. }
procedure TPageBridge.ActivateDesigner;
begin
  if IDE <> nil then IDE.ShowPage(FPage);
  if not FPage.DesignView then FPage.ShowDesign(True, False);
end;

{ ---------------------------------------------------------------- TPageHistoryHost }

function TPageHistoryHost.FileName(Form: Boolean): string;
begin
  if Form then Result := FPage.FormFileName else Result := FPage.FFileName;
end;

function TPageHistoryHost.HasForm: Boolean;
begin
  Result := FPage.FHasForm;
end;

function TPageHistoryHost.CurrentText(Form: Boolean): string;
begin
  if not Form then Result := FPage.GetSource
  else if FPage.FFormTextPage <> nil then Result := FPage.FFormTextPage.GetSource
  else Result := FPage.CurrentDfm;
end;

function TPageHistoryHost.CurrentBytes(Form: Boolean): string;
begin
  if Form then Result := FPage.FormBytesOf(CurrentText(True)) else Result := FPage.FEditor.FileBytes;
end;

function TPageHistoryHost.TextEncoding(Form: Boolean): TSdEncoding;
begin
  if Form then Result := IdeEncoding else Result := FPage.Encoding;
end;

function TPageHistoryHost.Modified(Form: Boolean): Boolean;
begin
  if Form then Result := FPage.FormChanged else Result := FPage.SourceModified;
end;

{ a form shown as text is changed in its page, not here }
function TPageHistoryHost.CanEdit(Form: Boolean): Boolean;
begin
  if Form then Result := FPage.FHasForm and (FPage.FFormTextPage = nil)
  else Result := not FPage.FEditor.ReadOnly;
end;

procedure TPageHistoryHost.Restore(Form: Boolean; const Text: string);
begin
  if Form then FPage.TakeChangedForm(Text) else FPage.SetSourceUndoable(Text);
  if IDE <> nil then IDE.PageChanged(FPage);
end;

procedure TPageHistoryHost.GotoLine(Line: Integer);
begin
  FPage.ShowDesign(False);
  FPage.GotoLine(Line + 1, 1);
  if FPage.FEditor.CanFocus then FPage.FEditor.SetFocus;
end;

{ ---------------------------------------------------------------- TEditorPage }

constructor TEditorPage.Create(AOwner: TComponent);
var
  K: TPageViewKind;
begin
  inherited Create(AOwner);
  Inc(PageSerials);
  FSerial := PageSerials;
  ControlStyle := ControlStyle - [csAcceptsControls] + [csOpaque];
  FBridge := TPageBridge.Create;
  FBridge.FPage := Self;
  FUndo := TDesignUndo.Create;
  FRootExtra := TStringList.Create;
  FAutoDismissed := -1;
  FIdentAt := -1;
  FNamesPass.Version := -1;
  FParamsPass.Version := -1;
  FErrorsVersion := -1;
  FUnusedVersion := -1;
  FSpellVersion := -1;
  FLensVersion := -1;
  FOverrideVersion := -1;
  FQuickFixLine := -1;
  for K := Low(TPageViewKind) to High(TPageViewKind) do FViews[K] := PageViewClasses[K].Create(Self);
  FViewTabs := TSdTabStrip.Create(Self);
  FViewTabs.Parent := Self;
  FViewTabs.Align := alBottom;
  FViewTabs.Tabs.Add(CodeTab);
  FViewTabs.TabIndex := 0;
  FViewTabs.OnChange := ViewTabsChange;
  FViewTabs.OnTabPress := ViewTabsPress;
  FViewTabs.Visible := False;
  FViewTabs.TabOrder := 0;            // before the design panel, as when both were made here
  ViewTabsChanged;
  FEditor := TSciEdit.Create(Self);
  { the views in one frame under the page bar; the design panel of the .dfm goes into it }
  FViewFrame := TViewFrame.Create(Self);
  FViewFrame.Parent := Self;
  FViewFrame.Align := alClient;
  FPageBar := TSdPageBar.Create(Self);
  FPageBar.Visible := False;
  FPageBar.Parent := FViewFrame;
  FPageBar.Align := alTop;
  FSecondBar := TSdPageBar.Create(Self);
  FSecondBar.Visible := False;
  FSecondBar.Parent := FViewFrame;
  FSecondBar.Top := FPageBar.Top + FPageBar.Height;    // under the page bar
  FSecondBar.Align := alTop;
  FSecondBar.Color := clMenu;                           // the palette bar's ground: the system's menu colour
  DesignPanel.Parent := FViewFrame;
  FCodeArea := TCodeArea.Create(Self);
  FCodeArea.Parent := FViewFrame;
  FCodeArea.Align := alClient;
  FSlot := TSciSlot.Create(Self);
  FSlot.Parent := FCodeArea;
  FSlot.Align := alClient;
  FSlot.Edit := FEditor;
  FInline := TSdInlineContext.Create(Self, FEditor);
  { the header of a C++Builder source: its own editor, shown in the code's slot under its tab;
    the same handlers as the code's, so that hinting works there too (the handlers read the
    editor they are given: CodeEditor) }
  FHeaderEditor := TSciEdit.Create(Self);
  FHeaderEditor.OnModified := HeaderEditorModified;
  FHeaderEditor.OnSavePointChange := HeaderEditorSavePoint;
  FHeaderEditor.OnUpdateUI := HeaderEditorUpdateUI;
  FHeaderEditor.OnCharAdded := EditorCharAdded;
  FHeaderEditor.OnKeyDown := EditorKeyDown;
  FHeaderEditor.OnKeyPress := EditorKeyPress;
  FHeaderEditor.OnCtrlClick := EditorCtrlClick;
  FHeaderEditor.OnMouseUp := EditorMouseUp;
  FHeaderEditor.OnDwellStart := EditorDwellStart;
  FHeaderEditor.OnDwellEnd := EditorDwellEnd;
  FHeaderEditor.OnFocusChange := EditorFocusChange;
  FHeaderEditor.OnMarginClick := EditorMarginClick;
  FEditor.OnCharAdded := EditorCharAdded;
  FEditor.OnUpdateUI := EditorUpdateUI;
  FEditor.OnViewApplied := EditorViewApplied;
  FEditor.OnModified := EditorModified;
  FEditor.OnSavePointChange := EditorSavePoint;
  FEditor.OnKeyDown := EditorKeyDown;
  FEditor.OnKeyPress := EditorKeyPress;
  FEditor.OnMarginClick := EditorMarginClick;
  FEditor.OnCommand := EditorCommand;
  FEditor.OnCtrlClick := EditorCtrlClick;
  FEditor.OnLensClick := EditorLensClick;
  FEditor.OnDwellStart := EditorDwellStart;
  FEditor.OnDwellEnd := EditorDwellEnd;
  FEditor.OnFocusChange := EditorFocusChange;
  FEditor.OnMouseUp := EditorMouseUp;
  FEditor.OnZoom := EditorZoom;
end;

destructor TEditorPage.Destroy;
var
  K: TPageViewKind;
begin
  DetachFormText;
  CloseCodePopups;
  FreeAndNil(FInline);
  if (CompletionPopup <> nil) and (TMethod(CompletionPopup.OnSelect).Data = Self) then CompletionPopup.OnSelect := nil;
  { the peek goes with its editor released; the other file's page stays (the IDE is closing it, or keeps it) }
  if FPeekPage <> nil then FPeekPage.RemoveFreeNotification(Self);
  FPeekPage := nil;
  if FPeek <> nil then
  begin
    FPeek.ReleaseEdit;
    FreeAndNil(FPeek);
  end;
  { the field is nil before the designer goes: what it notifies while it is freed must not
    reach it through the page (as in DropDesigner) }
  FreeAndNil(FDesigner);
  FBridge.Free;
  FUndo.Free;
  FRootExtra.Free;
  ClearPlacedUnits;
  FPlacedUnits.Free;
  FUnused.Free;
  FInspect.Free;
  FLenses.Free;
  FSpellCheck.Free;
  FreeAndNil(FSnapshot);
  { its declarations' change not taken yet, or a text code insight read in place of the file's: going, the other
    pages' passes are made again }
  if ((DeclPages <> nil) and (DeclPages.Remove(Self) >= 0)) or ((FEditor <> nil) and IsUnitFile and SourceModified) then
    Inc(DeclsGen);
  { the views first, each with its control: the History tab must ask its host nothing then }
  for K := Low(TPageViewKind) to High(TPageViewKind) do FreeAndNil(FViews[K]);
  inherited;
end;

{ The page paints around its children (the editor or the design view and the Code/Design
  tabs), never over them, and a resize repaints only what it uncovers: without that, every
  change of the page's size erased the page over the form being designed (flicker). }
{ the .dfm's root name is not taken while it is read: a page per open file, all owned by the main
  form, would clash (the reader makes the name unique among the global forms only) }
procedure TEditorPage.SetName(const NewName: TComponentName);
begin
  if csReading in ComponentState then inherited SetName('') else inherited SetName(NewName);
end;

procedure TEditorPage.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN;
  with Params.WindowClass do style := style and not (CS_HREDRAW or CS_VREDRAW);
end;

{ the window that shows the editor lies over the slot of the page shown: it follows the page }
procedure TEditorPage.CMVisibleChanged(var Message: TMessage);
begin
  inherited;
  if FSlot <> nil then FSlot.Changed;
  { a page not shown makes no passes: what they shared goes }
  if not Visible then FreeAndNil(FSnapshot);
end;

procedure TEditorPage.WMWindowPosChanged(var Message: TWMWindowPosChanged);
begin
  inherited;
  if (FSlot <> nil) and (Message.WindowPos^.flags and SWP_NOMOVE = 0) then FSlot.Changed;
end;

function TEditorPage.IsPascal: Boolean;
begin
  Result := FEditor.Language = slPascal;
end;

function IsCppInsightFile(const AFileName: string): Boolean;
var
  E: string;
begin
  Result := False;
  if not CppInsightAvailable or (AFileName = '') then Exit;
  E := LowerCase(ExtractFileExt(AFileName));
  Result := (E = '.cpp') or (E = '.c') or (E = '.cc') or (E = '.cxx') or
    (E = '.h') or (E = '.hpp') or (E = '.hh') or (E = '.hxx');
end;

function TEditorPage.IsCppInsight: Boolean;
begin
  Result := IsCppInsightFile(FFileName) or
    (FHeaderLoaded and IsCppInsightFile(HeaderFile));
end;

function TEditorPage.CodeEditor: TSciEdit;
begin
  if FHeaderLoaded and (FSlot.Edit = FHeaderEditor) then
    Result := FHeaderEditor
  else
    Result := FEditor;
end;

function TEditorPage.ShownEditor: TSciEdit;
begin
{$IFDEF RAD6}
  Result := CodeEditor;
{$ELSE}
  Result := FEditor;
{$ENDIF}
end;

function TEditorPage.EditorOf(Sender: TObject): TSciEdit;
begin
  if Sender is TSciEdit then
    Result := TSciEdit(Sender)
  else
    Result := FEditor;
end;

function TEditorPage.CodeFile: string;
begin
  if FHeaderLoaded and (FSlot.Edit = FHeaderEditor) then
    Result := HeaderFile
  else
    Result := FFileName;
end;

function TEditorPage.CodeText: string;
begin
  if FHeaderLoaded and (FSlot.Edit = FHeaderEditor) then
    Result := FHeaderEditor.GetText
  else
    Result := FEditor.GetText;
end;

function TEditorPage.HeaderTextForInsight(out Text: string): Boolean;
begin
  Result := FHeaderLoaded;
  if Result then
    Text := FHeaderEditor.GetText
  else
    Text := '';
end;

procedure TEditorPage.RefreshErrors;
begin
  { the check that just finished: ask for its result again (the text did not change, so the
    version test alone would keep the page from asking) }
  FErrorsVersion := -1;
  ErrorTimer.Enabled := False;
  ErrorTimer.Enabled := True;
end;

function TEditorPage.IsSql: Boolean;
begin
  Result := FEditor.Language = slSql;
end;

function TEditorPage.UnitName: string;
begin
  Result := ChangeFileExt(ExtractFileName(FFileName), '');
end;

{ the caption of the file's tab: a unit or program by its name, any other file by its file name }
function TEditorPage.TabCaption: string;
begin
  if IsUnitFile then Result := UnitName else Result := ExtractFileName(FFileName);
end;

{ ... with the real file name, also outside the code page (SdFileNames) }
function TEditorPage.TabCaptionW: WideString;
begin
  if IsUnitFile then Result := UnitName else Result := WideFileName(DisplayPath(FFileName));
end;

function TEditorPage.IsUnitFile: Boolean;
begin
  Result := SameText(ExtractFileExt(FFileName), '.pas') or IsProjectFile(FFileName) or
    (CppInsightAvailable and (LowerCase(ExtractFileExt(FFileName)) = '.cpp'));
end;

{$IFDEF RAD6}
function TEditorPage.IsCpp: Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(FFileName));
  Result := (E = '.cpp') or (E = '.c') or (E = '.cc') or (E = '.cxx');
end;

{ a Delphi unit, a C++ source or a C++ header (opened alone or a page's .h tab): the debugger has
  line information for them. A form's text page holds a .dfm's: not a source }
function TEditorPage.CanBreakpoint: Boolean;
var
  E: string;
begin
  Result := IsPascal;
  if Result then Exit;
  E := LowerCase(ExtractFileExt(FFileName));
  Result := (E = '.cpp') or (E = '.c') or (E = '.cc') or (E = '.cxx') or
    (E = '.h') or (E = '.hpp') or (E = '.hh') or (E = '.hxx');
end;
{$ENDIF}

function TEditorPage.FormFileName: string;
begin
  Result := ChangeFileExt(FFileName, '.dfm');
end;

procedure TEditorPage.FormMessage(const Text: string);
begin
  if IDE <> nil then IDE.ShowMessage(ExtractFileName(FormFileName) + ': ' + Text);
end;

function TEditorPage.GetSource: string;
begin
  Result := FEditor.GetText;
end;

{ Replaces only the changed middle part so that markers, folds and the caret survive: at Pos
  (0-based) Removed makes way for Inserted; OldText is the source before. False: no change. }
function TEditorPage.ReplaceSource(const NewSource: string; var Pos: Integer;
  var OldText, Removed, Inserted: string): Boolean;
var
  S, OL, NL: Integer;
begin
  OldText := FEditor.GetText;
  Result := OldText <> NewSource;
  if not Result then Exit;
  OL := Length(OldText);
  NL := Length(NewSource);
  Pos := 0;
  while (Pos < OL) and (Pos < NL) and (OldText[Pos + 1] = NewSource[Pos + 1]) do Inc(Pos);
  S := 0;
  while (S < OL - Pos) and (S < NL - Pos) and (OldText[OL - S] = NewSource[NL - S]) do Inc(S);
  Removed := Copy(OldText, Pos + 1, OL - Pos - S);
  Inserted := Copy(NewSource, Pos + 1, NL - Pos - S);
  FEditor.ReplaceRange(Pos, OL - S - Pos, Inserted);
end;

procedure TEditorPage.SetSource(const NewSource: string);
var
  P: Integer;
  OldText, Removed, Inserted: string;
begin
  ReplaceSource(NewSource, P, OldText, Removed, Inserted);
end;

procedure TEditorPage.SetSourceUndoable(const NewSource: string);
begin
  FEditor.BeginUndo;
  try
    SetSource(NewSource);
  finally
    FEditor.EndUndo;
  end;
end;

function TEditorPage.SourceEdit(var Src: string; const Old: string; ForDesigner: Boolean): Boolean;
var
  P: Integer;
  OldText, Removed, Inserted: string;
begin
  Result := Src <> Old;
  if not Result then Exit;
  FEditor.BeginUndo;
  try
    Result := ReplaceSource(Src, P, OldText, Removed, Inserted);
  finally
    FEditor.EndUndo;
  end;
  if Result and ForDesigner and not FUndoBusy then
  begin
    FUndo.SourceEdited(OldText, P, Removed, Inserted);
    PostDesignStep;
  end;
end;

{ ---------------------------------------------------------------- the designer's undo and redo }

{ an inherited form: the .dfm texts of its ancestors into Anc (False: one is not found) - of a
  frame or a data module as its design form reads them }
function TEditorPage.LoadAncestors(const Dfm: string; Anc: TStrings): Boolean;
begin
  Result := True;
  if IsInheritedDfm(Dfm) then Result := ReadAncestors(Anc);
end;

{ the forms of the form's ancestors as they are now (their open pages' with what is not saved),
  as the design form reads them }
function TEditorPage.ReadAncestors(Anc: TStrings): Boolean;
var
  I: Integer;
begin
  Result := (IDE <> nil) and IDE.AncestorDfms(Self, FSGetAncestorName(GetSource, FFormClass), Anc);
  if Result then
    for I := 0 to Anc.Count - 1 do Anc[I] := DfmToHost(Anc[I], False);
end;

{ the designer reads its form again from Text (its own form text) with the form files of its
  frames and ancestors as they are now: what they changed comes in, the form's own changes and
  the selection stay. Before: the form's text until now - when the form's text differs after it
  (a change of the form's that the frame now has itself, a rename taken over), that is a change
  of the form: modified, one undo step; else the form is as modified as it was }
procedure TEditorPage.ReadFormAgain(const Before, Text: string);
var
  Anc, Errs: TStringList;
  WasModified: Boolean;
  I: Integer;
begin
  if FDesigner = nil then Exit;
  Anc := TStringList.Create;
  Errs := TStringList.Create;
  try
    if not LoadAncestors(Text, Anc) then Exit;
    WasModified := FDesigner.IsModified;
    FUndoBusy := True;
    try
      try
        FDesigner.Reload(Text, Anc, FDesigner.SelectionNames, Errs);
      except
        { a frame's or an ancestor's form that cannot be read (being edited as text): the form
          stays as it was (Reload keeps it), Messages says why - not a box at every showing }
        on E: Exception do
        begin
          ReportCaughtError('form designer, ' + ExtractFileName(FormFileName) + ' read again', E);
          FormMessage(E.Message);
          Exit;
        end;
      end;
    finally
      FUndoBusy := False;
    end;
    if FDesigner.SaveToText <> Before then
    begin
      FFormModified := True;
      FUndo.Changed;
      CommitDesignStep;
      if IDE <> nil then IDE.PageChanged(Self);
    end
    else
      FDesigner.IsModified := WasModified;
    { what the reader skipped - a component the frame or the ancestor no longer has: in Messages }
    for I := 0 to Errs.Count - 1 do FormMessage(Errs[I]);
  finally
    Errs.Free;
    Anc.Free;
  end;
end;

procedure TEditorPage.FollowAncestors;
var
  Anc: TStringList;
  Changed: Boolean;
  Text: string;
begin
  if (FDesigner = nil) or FUndoBusy or (FDesigner.Root = nil) then Exit;
  Changed := FDesigner.FramesChanged;
  if not Changed and (FDesigner.AncestorTexts.Count > 0) then
  begin
    Anc := TStringList.Create;
    try
      Changed := ReadAncestors(Anc) and (Anc.Text <> FDesigner.AncestorTexts.Text);
    finally
      Anc.Free;
    end;
  end;
  if not Changed then Exit;
  CommitDesignStep;             // a change still under way is a step of its own
  Text := FDesigner.SaveToText;
  ReadFormAgain(Text, Text);
end;

procedure TEditorPage.FormClassRenamed(const NewClass, NewDfm: string);
begin
  DropDesigner;
  FFormClass := NewClass;
  FDfmText := NewDfm;
  FFormModified := True;
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.TakeChangedForm(const NewText: string);
begin
  if FDesigner <> nil then
  begin
    CommitDesignStep;
    ReadFormAgain(FDesigner.SaveToText, DfmToHost(NewText));
  end
  else
  begin
    FDfmText := NewText;
    FFormModified := True;
    if IDE <> nil then IDE.PageChanged(Self);
  end;
end;

{ the designer changed something: a step begins; it ends when the messages of the change are
  done (CM_SD_DESIGNSTEP) - the changes of one command are one step }
procedure TEditorPage.DesignChanged;
begin
  if FUndoBusy or (FDesigner = nil) then Exit;
  FUndo.Changed;
  PostDesignStep;
end;

procedure TEditorPage.DesignSelectionChanged;
begin
  if not FUndoBusy and (FDesigner <> nil) then FUndo.SelectionChanged(FDesigner.SelectionNames);
end;

procedure TEditorPage.PostDesignStep;
begin
  if FStepPosted or not HandleAllocated then Exit;
  FStepPosted := True;
  PostMessage(Handle, CM_SD_DESIGNSTEP, 0, 0);
end;

{ the step ends - unless an arrow key that moves or sizes the selection is held: its repeats are one
  step (and the form is written as text once, not at every repeat), which ends when it is let go }
procedure TEditorPage.CMDesignStep(var Message: TMessage);
begin
  if (FDesigner <> nil) and FDesigner.StepHeld then
  begin
    if FStepTimer = nil then
    begin
      FStepTimer := TTimer.Create(Self);
      FStepTimer.Interval := 100;
      FStepTimer.OnTimer := StepTimerTick;
    end;
    FStepTimer.Enabled := True;
    Exit;
  end;
  FStepPosted := False;
  CommitDesignStep;
end;

procedure TEditorPage.StepTimerTick(Sender: TObject);
begin
  if (FDesigner <> nil) and FDesigner.StepHeld then Exit;
  FStepTimer.Enabled := False;
  FStepPosted := False;
  CommitDesignStep;
end;

procedure TEditorPage.CommitDesignStep;
begin
  if (FDesigner <> nil) and FUndo.Pending then FUndo.Commit(FDesigner.SaveToText, FDesigner.SelectionNames);
end;

function TEditorPage.CanDesignUndo: Boolean;
begin
  Result := (FDesigner <> nil) and FUndo.CanUndo;
end;

function TEditorPage.CanDesignRedo: Boolean;
begin
  Result := (FDesigner <> nil) and FUndo.CanRedo;
end;

procedure TEditorPage.DesignUndo;
begin
  TakeDesignStep(True);
end;

procedure TEditorPage.DesignRedo;
begin
  TakeDesignStep(False);
end;

function TEditorPage.DesignUndoState: string;
begin
  Result := Format('%d/%d', [FUndo.UndoCount, FUndo.RedoCount]);
end;

{ Back: the latest step taken back - its source edits first (an event's method is there again
  before the form names it), then the form as it was; else the step taken back last made again }
procedure TEditorPage.TakeDesignStep(Back: Boolean);
var
  Step: TDesignStep;
  Src, What: string;
  Anc, Errs: TStringList;
  I: Integer;
begin
  if FDesigner = nil then Exit;
  CommitDesignStep;             // a change still under way is a step of its own
  if Back then Step := FUndo.NextUndo else Step := FUndo.NextRedo;
  if Step = nil then Exit;
  Src := GetSource;
  Errs := nil;
  Anc := TStringList.Create;
  try
    Errs := TStringList.Create;
    if not ApplyStep(Src, Step, Back) then
    begin
      if Back then What := 'undone' else What := 'redone';
      MessageBox(GetParentForm(Self).Handle, PChar('The unit was edited where the designer changed it: the ' +
        'change of the form cannot be ' + What + '.'), 'D6 Studio', MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    if Back then LoadAncestors(Step.FormBefore, Anc) else LoadAncestors(Step.FormAfter, Anc);
    FUndoBusy := True;
    try
      SetSourceUndoable(Src);
      if Back then
      begin
        FDesigner.Reload(Step.FormBefore, Anc, Step.SelBefore, Errs);
        FUndo.Undone;
      end
      else
      begin
        FDesigner.Reload(Step.FormAfter, Anc, Step.SelAfter, Errs);
        FUndo.Redone;
      end;
    finally
      FUndoBusy := False;
    end;
    { what the reader skipped while reading the step's form back: in Messages (and error.log) }
    for I := 0 to Errs.Count - 1 do FormMessage(Errs[I]);
  finally
    Errs.Free;
    Anc.Free;
  end;
  FFormModified := True;
  if IDE <> nil then IDE.PageChanged(Self);
end;

{$IFDEF RAD6}
{ a C/C++ source or header: bcc32 has no Unicode encodings - it reads a file's bytes in the system
  code page }
function IsCppSourceFile(const FileName: string): Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(FileName));
  Result := (E = '.cpp') or (E = '.c') or (E = '.cc') or (E = '.cxx') or (E = '.h') or
    (E = '.hpp') or (E = '.hh') or (E = '.hxx');
end;

{ how a C/C++ source is held: UTF-8 without a byte order mark - bcc32 copies a source's bytes into
  its string literals, and a Win32 C++Builder program runs in UTF-8 mode (its manifest); a source
  in another code page is converted to UTF-8 when opened. Stored: Text in that encoding }
function CppStoredText(const FileName, Text: string; const E: TSdEncoding; out Stored: string): TSdEncoding;
var
  Lost: Boolean;
begin
  Stored := Text;
  Result := E;
  if not IsCppSourceFile(FileName) then Exit;
  if IsUnicodeEncoding(E) then
  begin
    { the decoded text is UTF-8; saved without the byte order mark }
    Stored := Text;
    Result := MakeEncoding(CP_UTF8, False);
  end
  else if ConvertText(Text, E, MakeEncoding(CP_UTF8, False), Stored, Lost) and not Lost then
    Result := MakeEncoding(CP_UTF8, False)
  else
  begin
    Stored := Text;
    Result := E;
  end;
end;

{ Editor reads the C/C++ source FileName: the text as the file's encoding has it, held in
  CppStoredText's encoding - and the file written that way when that is not its encoding (so that
  bcc32 reads the characters the page shows) }
procedure LoadCppSource(Editor: TSciEdit; const FileName: string);
var
  Bytes, Text, Src: string;
  E, Held: TSdEncoding;
  Lost: Boolean;
begin
  Bytes := ReadFileU(FileName);
  E := DetectEncoding(Bytes);
  Src := DecodeFile(Bytes, E, False);
  Text := '';
  Held := CppStoredText(FileName, Src, E, Text);
  Editor.LoadFromStringAs(Text, Held);
  if SameEncoding(Held, E) then Exit;
  try
    Bytes := EncodeFile(Text, Held, Lost);
    WriteFileU(FileName, Bytes);
  except
    { a file that cannot be written keeps its encoding (the page shows it in the code page) }
  end;
end;
{$ENDIF}

procedure TEditorPage.LoadFromFile(const AFileName: string);
var
  Dfm, N, C: string;
  E: TSdEncoding;
begin
  ResetHeader;
  FFileName := ExpandPathU(AFileName);
  FUntitled := False;
  FFileSystem := '';
  FEditor.SetLanguageFromFile(FFileName);
  { an encoding the user chose for this file wins over the detection }
  if ChosenEncoding(E) then
    FEditor.LoadFromFileAs(FFileName, E)
  else
{$IFDEF RAD6}
  if IsCppSourceFile(FFileName) then
    LoadCppSource(FEditor, FFileName)
  else
{$ENDIF}
    FEditor.LoadFromFile(FFileName);
  FEncodingChanged := False;      // a conversion not saved is gone with the text
  FMarked := False;               // ... and an expert's mark (MarkModified)
  FFileStamp := FileStampU(FFileName);
{$IFDEF RAD6}
  { a C++Builder source's header, its other file: read when its tab is shown, watched from now on
    (another program may write it) }
  FillChar(FHeaderStamp, SizeOf(FHeaderStamp), 0);
  if IsCpp then FHeaderStamp := FileStampU(HeaderFile);
{$ENDIF}
  FHasForm := False;
  FDfmText := '';
  FDfmBinary := False;
  FFormClass := '';
  if SameText(ExtractFileExt(FFileName), '.pas')
{$IFDEF RAD6}
    { a C++Builder form unit: the .dfm beside the .cpp, as the Pascal units have it }
    or SameText(ExtractFileExt(FFileName), '.cpp')
    or SameText(ExtractFileExt(FFileName), '.c')
{$ENDIF}
  then
  begin
    Dfm := FormFileName;
    if FileExistsU(Dfm) then
      try
        FDfmText := ReadFileU(Dfm);
        FDfmBinary := DfmIsBinary(FDfmText);
        { a text form of Delphi 6 holds the characters of the system code page as their bytes:
          the form's text is D6 Studio's (UTF-8), as programs read such forms (DfmCodePage) }
        FDfmText := FormTextOfBytes(FDfmText);
        if DfmObjectHeader(FDfmText, N, C) then
        begin
          FHasForm := True;
          FFormClass := C;
        end;
      except
        FHasForm := False;
      end;
  end;
  CheckHistoryDisk;
  FKeptVersion := FTextVersion;
  UpdateViewTabs;
  FFormModified := False;
  TextLoaded(True);   // the file was read again
end;

{ the page's text was read: none of its names has a kind, the passes over it are whole again; its views are told }
procedure TEditorPage.TextLoaded(FromDisk: Boolean);
var
  K: TPageViewKind;
begin
  FNamesPass.Whole := False;
  FParamsPass.Whole := False;
  for K := Low(TPageViewKind) to High(TPageViewKind) do FViews[K].TextReplaced(FromDisk);
end;

{ a form file is text in the editor: a file system of files gives it as it is on the disk,
  binary perhaps (Delphi 6 converts only for such a file system) }
function IsFormFileName(const FileName: string): Boolean;
var
  Ext: string;
begin
  Ext := LowerCase(ExtractFileExt(FileName));
  Result := (Ext = '.dfm') or (Ext = '.xfm') or (Ext = '.nfm');
end;

{ the text of a version (SdHistory.HistoryTextOf): a form file's as the page reads it; any other
  file's bytes are decoded }
function HistoryText(const FileName, Bytes: string; out Text: string): Boolean;
begin
  Result := IsFormFileName(FileName);
  if Result then Text := FormTextOfBytes(Bytes);
end;

procedure TEditorPage.LoadFromFileSystem(const AFileName, AFileSystem: string);
var
  FS: TSdPageFileSystem;
  Bytes, Text: string;
  Age: Integer;
  Binary, RO: Boolean;
  E: TSdEncoding;
begin
  FS := NeedPageFileSystem(AFileSystem);
  try
    FS.Read(AFileName, Bytes, Age);
    Binary := FS.IsFileBased and IsFormFileName(AFileName) and DfmIsBinary(Bytes);
    RO := FS.IsReadOnly(AFileName);
  finally
    FS.Free;
  end;
  if Binary then Bytes := DfmBinaryToText(Bytes);
  E := SystemEncoding;
  Text := DecodeFile(Bytes, E, True);
  TakeText(AFileName, AFileSystem, Text, E, RO, Age, Binary);
end;

{ the page of a file - of a file system, or of the disk (AFileSystem '') -: Text (IDE text, E the
  file's encoding) as the file's, not modified }
procedure TEditorPage.TakeText(const AFileName, AFileSystem, Text: string; E: TSdEncoding;
  RO: Boolean; Age: Integer; Binary: Boolean);
begin
  ResetHeader;
  FFileName := AFileName;
  FUntitled := False;
  FFileSystem := AFileSystem;
  FFsAge := Age;
  FFsBinary := Binary;
  FEditor.SetLanguageFromFile(FFileName);
  FEditor.LoadFromStringAs(Text, E);
  FEditor.ReadOnly := RO;
  FEncodingChanged := False;
  FMarked := False;
  FHasForm := False;
  FDfmText := '';
  FDfmBinary := False;
  FFormClass := '';
  UpdateViewTabs;
  FFormModified := False;
  TextLoaded(False);
end;

{ an existing file shown with a text that is not read from it - a creator's of an existing file
  (Delphi 6's, measured: the creator's text, else an empty one), not modified. A disk file is
  opened as it is (its encoding, its form) and its text replaced; a file system's file is not
  read: its IsReadonly is asked }
procedure TEditorPage.LoadWithText(const AFileName, AFileSystem, Text: string);
var
  FS: TSdPageFileSystem;
  RO: Boolean;
begin
  ResetHeader;
  if AFileSystem <> '' then
  begin
    FS := NeedPageFileSystem(AFileSystem);
    try
      RO := FS.IsReadOnly(AFileName);
    finally
      FS.Free;
    end;
    TakeText(AFileName, AFileSystem, Text, SystemEncoding, RO, 0, False);
  end
  else if FileExistsU(AFileName) then
  begin
    LoadFromFile(AFileName);
    FEditor.LoadFromStringAs(Text, FEditor.Encoding);
  end
  else
  begin
    { a file that is not there yet (a type library's unit): written when it is saved }
    TakeText(ExpandPathU(AFileName), '', Text, SystemEncoding, False, 0, False);
    FFileStamp := FileStampU(FFileName);
  end;
end;

{ the text written through the page's file system (TSdPageFileSystem.Write: Delphi's order of
  calls), a form file that was binary binary again; its age there remembered }
procedure TEditorPage.SaveToFileSystem;
var
  FS: TSdPageFileSystem;
  Bytes: string;
begin
  Bytes := FEditor.FileBytes;
  if FFsBinary then Bytes := DfmTextToBinary(Bytes);
  FS := NeedPageFileSystem(FFileSystem);
  try
    FS.Write(FFileName, Bytes, EditorOptions.CreateBackup);
    FFsAge := FS.FileAge(FFileName);
  finally
    FS.Free;
  end;
  FEditor.SetSavePoint;
end;

procedure TEditorPage.SetFileSystem(const Value: string);
var
  FS: TSdPageFileSystem;
begin
  if Value = FFileSystem then Exit;
  FFsBinary := False;
  FFsAge := 0;
  if Value <> '' then
  begin
    FS := NeedPageFileSystem(Value);
    try
      if FS.FileExists(FFileName) then FFsAge := FS.FileAge(FFileName);
    finally
      FS.Free;
    end;
  end;
  FFileSystem := Value;
end;

procedure TEditorPage.Reload;
var
  Design: Boolean;
begin
  if FUntitled then Exit;
  { only the header another program wrote: it is read again, and the source's text stays }
  if FChangedHeader and (FChangedFile <> '') then
  begin
    ClearFileChanged;
    if HeaderModified then KeepVersion(hkReloaded);
    ReloadHeader;
    Exit;
  end;
  ClearFileChanged;
  { the changes the reload lets go are kept as a version }
  if Modified then KeepVersion(hkReloaded);
  Design := FView = pvDesign;
  if FDesigner <> nil then FreeDesigner(False);
  FDesignFailed := False;
  if FFileSystem <> '' then LoadFromFileSystem(FFileName, FFileSystem) else LoadFromFile(FFileName);
  if Design and FHasForm then ShowDesign(True, False);
  if IDE <> nil then IDE.PageChanged(Self);
end;

function TEditorPage.Encoding: TSdEncoding;
begin
  Result := FEditor.Encoding;
end;

procedure EncodingWritten(const FileName, Bytes: string; const E: TSdEncoding);
var
  Old: TSdEncoding;
begin
  if RememberedEncoding(FileName, Old) then
  begin
    if not SameEncoding(Old, E) then RememberFileEncoding(FileName, E);
  end
  else if not SameEncoding(DetectEncoding(Bytes), E) then
    RememberFileEncoding(FileName, E);
end;

function ReadSourceFile(const FileName: string; out E: TSdEncoding): string;
var
  Bytes: string;
begin
  Result := ReadSourceBytes(FileName, E, Bytes);
end;

function ReadSourceFileAs(const FileName: string; const E: TSdEncoding): string;
var
  FE: TSdEncoding;
  Res: string;
  Lost: Boolean;
begin
  Result := ReadSourceFile(FileName, FE);
  if ConvertText(Result, FE, E, Res, Lost) then Result := Res;
end;

function WriteSourceFile(const FileName, Text: string; const E: TSdEncoding): string;
var
  Lost: Boolean;
begin
  Result := EncodeFile(Text, E, Lost);
  WriteFileU(FileName, Result);
  EncodingWritten(FileName, Result, E);
end;

procedure RewriteSourceFile(const FileName, Text: string; const E: TSdEncoding; const Writer: string);
begin
  HistoryBeforeWrite(FileName, E);
  HistoryWritten(FileName, WriteSourceFile(FileName, Text, E), E, hkWritten, Writer);
end;

function FormTextOfBytes(const Bytes: string): string;
begin
  if DfmIsBinary(Bytes) then Result := DfmBinaryToText(Bytes) else Result := SystemFileToIde(Bytes);
end;

{ the encoding the user chose for this file (False: none, the file's bytes tell) }
function TEditorPage.ChosenEncoding(var E: TSdEncoding): Boolean;
begin
  Result := not FUntitled and RememberedEncoding(FFileName, E);
end;

{ the encoding the user chose for this file is used the next time it is opened }
procedure TEditorPage.RememberEncoding(const AEncoding: TSdEncoding);
begin
  if not FUntitled and (FFileSystem = '') then RememberFileEncoding(FFileName, AEncoding);
end;

procedure TEditorPage.ReopenWithEncoding(const AEncoding: TSdEncoding);
begin
  if FUntitled or (FFileSystem <> '') then Exit;
  FEditor.LoadFromFileAs(FFileName, AEncoding);     // a read that fails changes nothing
  RememberEncoding(AEncoding);       // the bytes on the disk are read in it from now on
  FEncodingChanged := False;
  FMarked := False;                  // read again: an expert's mark went with the text
  FFileStamp := FileStampU(FFileName);
  if IDE <> nil then IDE.PageChanged(Self);
end;

{ False when Windows cannot convert into that code page: text and encoding stay as they are.
  The file on the disk is still in the old encoding: Save remembers the new one when it has
  written it (FEncodingChanged) }
function TEditorPage.ConvertToEncoding(const AEncoding: TSdEncoding): Boolean;
begin
  Result := FEditor.ConvertTo(AEncoding);
  if not Result then Exit;
  FEncodingChanged := True;
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.NewFile(const AFileName, Source, DfmText: string; Named: Boolean);
var
  N, C: string;
begin
  ResetHeader;
  FFileName := AFileName;
  FUntitled := not Named;
  if Named then
  begin
    { a file of that name stays as it is until the page is saved }
    FFileStamp := FileStampU(FFileName);
    FMarked := True;
  end;
  FEditor.SetLanguageFromFile(FFileName);
  FEditor.LoadFromString(Source);
  FDfmText := DfmText;
  FHasForm := (DfmText <> '') and DfmObjectHeader(DfmText, N, C);
  if FHasForm then FFormClass := C;
  UpdateViewTabs;
  FFormNew := FHasForm;
end;

function TEditorPage.GetDfmText: Boolean;
begin
  Result := not FDfmBinary;
end;

procedure TEditorPage.SetDfmText(Value: Boolean);
begin
  if Value <> FDfmBinary then Exit;
  FDfmBinary := not Value;
  if FHasForm then FFormModified := True;
end;

function TEditorPage.Modified: Boolean;
begin
  Result := SourceModified or FFormModified;
end;

function TEditorPage.SourceModified: Boolean;
begin
  Result := FEditor.Modified or FEncodingChanged or FUntitled or FMarked or HeaderModified;
end;

procedure TEditorPage.MarkModified;
begin
  FMarked := True;
  if IDE <> nil then IDE.PageChanged(Self);
end;

{ ---------------------------------------------------------------- data modules and frames

  The designer works on a form. A data module or a frame is therefore hosted in the design form:
  on the way in, the root properties of the .dfm that a form does not have are set aside
  (FRootExtra); on the way out, the properties that only the host form has are dropped again.
  A custom module's own properties go to its designer, which holds them in an instance of its
  class and writes the root's properties as Delphi does (TFormDesigner.Module). }

function IsInheritedDfm(const Dfm: string): Boolean;
begin
  Result := SameText(Copy(TrimLeft(Dfm), 1, 10), 'inherited ');
end;

function DfmValue(const Entry: string): string;
var
  P: Integer;
begin
  P := Pos('=', Entry);
  Result := Trim(Copy(Entry, P + 1, MaxInt));
end;

procedure TEditorPage.DetectRootKind;
var
  Anc, Base: string;
  Cls: TComponentClass;
  Chain: TStringList;
begin
  FRootKind := hkForm;
  FRootModule := nil;
  if not FHasForm or (FFormClass = '') then Exit;
  Anc := FSGetAncestorName(GetSource, FFormClass);
  { an inherited form or frame: the kind of the class its project ancestors derive from }
  if not SameText(Anc, 'TForm') and not SameText(Anc, 'TFrame') and not SameText(Anc, 'TDataModule') and
    (IDE <> nil) then
  begin
    Chain := TStringList.Create;
    try
      Base := IDE.FormBase(Self, Anc, Chain);
    finally
      Chain.Free;
    end;
    if Base <> '' then Anc := Base;
  end;
  if SameText(Anc, 'TDataModule') then FRootKind := hkDataModule
  else if SameText(Anc, 'TFrame') then FRootKind := hkFrame
  else if DesignHost <> nil then
  begin
    { a custom module of a package (RegisterCustomModule: TService ...) that is a data module is
      designed as one; its own properties are its designer's, in an instance of its class
      (TFormDesigner.Module) }
    Cls := DesignHost.CustomModuleClass(Anc);
    if (Cls <> nil) and Cls.InheritsFrom(TDataModule) then
    begin
      FRootKind := hkDataModule;
      FRootModule := Cls;
    end;
  end;
end;

{ a frame's or data module's form text as its design form reads it - Own: the page's own (what the
  design form cannot hold is kept for DfmFromHost); else an ancestor's, whose such properties go:
  the ancestor alone is read the same way, so the differences written stay right }
function TEditorPage.DfmToHost(const Dfm: string; Own: Boolean): string;
var
  Header, Rest, N, C: string;
  Names, Texts: TStringList;
  I: Integer;
  HasParentFont: Boolean;
begin
  Result := Dfm;
  if Own then
  begin
    FRootExtra.Clear;
    FHadColor := False;
  end;
  if FRootKind = hkForm then Exit;
  Names := TStringList.Create;
  Texts := TStringList.Create;
  try
    SplitDfmRoot(Dfm, Header, Names, Texts, Rest);
    DfmObjectHeader(Dfm, N, C);
    Result := Header + #13#10;
    HasParentFont := False;
    for I := 0 to Names.Count - 1 do
    begin
      if SameText(Names[I], 'Color') and Own then FHadColor := True;
      if SameText(Names[I], 'ParentFont') or (Pos('font.', LowerCase(Names[I])) = 1) then HasParentFont := True;
      if (FRootKind = hkFrame) and SameText(Names[I], 'Width') then
        Result := Result + '  ClientWidth = ' + DfmValue(Texts[I]) + #13#10
      else if (FRootKind = hkFrame) and SameText(Names[I], 'Height') then
        Result := Result + '  ClientHeight = ' + DfmValue(Texts[I]) + #13#10
      { a custom module's own properties too: its designer takes them into its instance }
      else if HostRootProp(FRootKind, Names[I]) or (FRootModule <> nil) then
        Result := Result + Texts[I] + #13#10
      else if Own then
        FRootExtra.Add(Texts[I]);
    end;
    { the look of the host: the guest's name as caption; a data module is a white sheet;
      a frame takes its font from its parent unless the file says otherwise }
    Result := Result + '  Caption = ' + QuotedStr(N) + #13#10;
    if FRootKind = hkDataModule then Result := Result + '  Color = clWindow'#13#10;
    if (FRootKind = hkFrame) and not HasParentFont then Result := Result + '  ParentFont = True'#13#10;
    Result := Result + Rest + #13#10;
  finally
    Names.Free;
    Texts.Free;
  end;
end;

function TEditorPage.DfmFromHost(const Dfm: string): string;
var
  Header, Rest, V: string;
  Names, Texts: TStringList;
  I: Integer;
  Inh: Boolean;
begin
  Result := Dfm;
  if (FRootKind = hkForm) or (FDesigner = nil) then Exit;
  Names := TStringList.Create;
  Texts := TStringList.Create;
  try
    SplitDfmRoot(Dfm, Header, Names, Texts, Rest);
    { a custom module: the root's properties as Delphi writes a root of its class }
    if FDesigner.Module <> nil then
    begin
      Result := Header + #13#10 + FDesigner.ModuleRootText + Rest + #13#10;
      Exit;
    end;
    Result := Header + #13#10;
    for I := 0 to Names.Count - 1 do
    begin
      V := DfmValue(Texts[I]);
      if SameText(Names[I], 'Caption') then Continue;
      if FRootKind = hkDataModule then
      begin
        if SameText(Names[I], 'Color') then Continue;
      end
      else
      begin
        { the frame's size is the client area of its host; defaults of a frame are not stored }
        if SameText(Names[I], 'Width') or SameText(Names[I], 'Height') or
          SameText(Names[I], 'ClientWidth') or SameText(Names[I], 'ClientHeight') then Continue;
        if SameText(Names[I], 'ParentFont') and SameText(V, 'True') then Continue;
        if SameText(Names[I], 'Color') and SameText(V, 'clBtnFace') and not FHadColor then Continue;
      end;
      if HostRootProp(FRootKind, Names[I]) then Result := Result + Texts[I] + #13#10;
    end;
    { a frame's size as Width and Height; an inherited frame only the one that differs from its
      ancestors' (its host's text has it: TFormDesigner.InheritedFrameSize), so that a change of
      theirs reaches it }
    if FRootKind = hkFrame then
    begin
      Inh := IsInheritedDfm(Dfm);
      if not Inh or (Names.IndexOf('ClientWidth') >= 0) then
        Result := Result + Format('  Width = %d'#13#10, [FDesigner.Form.ClientWidth]);
      if not Inh or (Names.IndexOf('ClientHeight') >= 0) then
        Result := Result + Format('  Height = %d'#13#10, [FDesigner.Form.ClientHeight]);
    end;
    for I := 0 to FRootExtra.Count - 1 do Result := Result + FRootExtra[I] + #13#10;
    Result := Result + Rest + #13#10;
  finally
    Names.Free;
    Texts.Free;
  end;
end;

procedure TEditorPage.RemoveEmptyHandlers;
var
  Src, Old: string;
  Removed: TStringList;
  All: TList;
  I, J, K, Count: Integer;
  Code: Pointer;
  C: TComponent;
  Props: PPropList;
  M: TMethod;
begin
  { Delphi behaviour: event handlers that were never filled in disappear on save }
  if (FDesigner = nil) or (FDesigner.Root = nil) or (FFormClass = '') then Exit;
  Src := GetSource;
  Old := Src;
  Removed := TStringList.Create;
  All := TList.Create;
  try
    if FSRemoveEmptyMethods(Src, FFormClass, Removed) = 0 then Exit;
    { the root, the instance of a custom module's class (the root's own events), the components -
      a placed frame's too: the form's handler of one of them goes with the others }
    if FDesigner.Module <> nil then All.Add(FDesigner.Module);
    All.Add(FDesigner.Root);
    FDesigner.GetDesignedComponents(All);
    for I := 0 to Removed.Count - 1 do
    begin
      Code := FDesigner.Root.MethodAddress(Removed[I]);
      if Code = nil then Continue;
      for J := 0 to All.Count - 1 do
      begin
        C := TComponent(All[J]);
        Count := GetPropList(C.ClassInfo, [tkMethod], nil);
        if Count = 0 then Continue;
        GetMem(Props, Count * SizeOf(PPropInfo));
        try
          GetPropList(C.ClassInfo, [tkMethod], Props);
          for K := 0 to Count - 1 do
          begin
            M := GetMethodProp(C, Props^[K]);
            if M.Code = Code then
            begin
              M.Code := nil;
              M.Data := nil;
              SetMethodProp(C, Props^[K], M);
            end;
          end;
        finally
          FreeMem(Props);
        end;
      end;
      DestroySubClassMethod(FDesigner.Root, Code);
    end;
    SourceEdit(Src, Old);
  finally
    All.Free;
    Removed.Free;
  end;
end;

{ --- View as Text / View as Form --- }

{ the form of Owner as its text in this page; Owner's designer goes afterwards (DropDesigner),
  when this page covers it }
procedure TEditorPage.ShowFormText(Owner: TEditorPage);
var
  Dfm: string;
begin
  Dfm := Owner.CurrentDfm;
  FFileName := Owner.FormFileName;
  FUntitled := False;
  FEditor.SetLanguageFromFile(FFileName);
  FEditor.SetText(Dfm);
  FEditor.Sci(SCI_EMPTYUNDOBUFFER);
  FEditor.Sci(SCI_SETSAVEPOINT);
  FFormOwner := Owner;
  Owner.FFormTextPage := Self;
  Owner.FDfmText := Dfm;
end;

{ the form is shown as text: the designer goes, the page shows its code }
procedure TEditorPage.DropDesigner;
begin
  if FDesigner = nil then Exit;
  if FDesigner.IsModified then FFormModified := True;
  FreeDesigner(True);
end;

procedure TEditorPage.FreeDesigner(ToCode: Boolean);
var
  D: TFormDesigner;
begin
  { the designer leaves the page before the view changes: the page change that ShowDesign
    reports (IDE.PageChanged) would hand it to the Object Inspector and the Object TreeView
    again, and they would keep it after it is freed }
  D := FDesigner;
  FDesigner := nil;
  D.GetView(FDesignZoom, FDesignScroll);
  if ToCode then ShowDesign(False, False) else ShowViewOf(pvDesign, False, False);
  D.Free;
  FUndo.Clear;
end;

procedure TEditorPage.ReleaseDesigner;
begin
  if FDesigner = nil then Exit;
  CommitDesignStep;
  FReleasedSel := FDesigner.SelectionNames;
  FReleasedDesign := FView = pvDesign;
  FDfmText := CurrentDfm;
  FReleased := True;
  DropDesigner;
end;

procedure TEditorPage.RestoreDesigner;
begin
  if not FReleased then Exit;
  FReleased := False;
  FDesignFailed := False;
  if not EnsureDesigner then Exit;
  FDesigner.SelectNames(FReleasedSel);
  if FReleasedDesign then ShowDesign(True, False);
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.TakeFormText;
begin
  if FFormTextPage = nil then Exit;
  FDfmText := FFormTextPage.GetSource;
  if FFormTextPage.FEditor.Modified then FFormModified := True;
end;

type
  { a component placed on the form (FPlacedUnits): the unit its class comes from, and when it was placed }
  TPlacedUnit = class
  public
    Seq: Integer;
    UnitName: string;
  end;

function ComparePlacedSeq(Item1, Item2: Pointer): Integer;
begin
  Result := TPlacedUnit(Item1).Seq - TPlacedUnit(Item2).Seq;
end;

procedure TEditorPage.PlaceUnit(const CompName, UnitName: string);
var
  I: Integer;
  P: TPlacedUnit;
begin
  if FPlacedUnits = nil then
  begin
    FPlacedUnits := TStringList.Create;
    FPlacedUnits.Sorted := True;
  end;
  { a name placed before (its component went since) keeps its place in the order }
  if FPlacedUnits.Find(CompName, I) then
    TPlacedUnit(FPlacedUnits.Objects[I]).UnitName := UnitName
  else
  begin
    P := TPlacedUnit.Create;
    P.Seq := FPlacedSeq;
    Inc(FPlacedSeq);
    P.UnitName := UnitName;
    FPlacedUnits.AddObject(CompName, P);
  end;
end;

procedure TEditorPage.RenamePlacedUnit(const OldName, NewName: string);
var
  I, K: Integer;
  P: TPlacedUnit;
begin
  if (FPlacedUnits = nil) or not FPlacedUnits.Find(OldName, I) then Exit;
  P := TPlacedUnit(FPlacedUnits.Objects[I]);
  FPlacedUnits.Delete(I);
  { the entry of a component that had the new name before goes: the name is this one's now }
  if FPlacedUnits.Find(NewName, K) then
  begin
    FPlacedUnits.Objects[K].Free;
    FPlacedUnits.Delete(K);
  end;
  FPlacedUnits.AddObject(NewName, P);
end;

procedure TEditorPage.ClearPlacedUnits;
var
  I: Integer;
begin
  if FPlacedUnits = nil then Exit;
  for I := 0 to FPlacedUnits.Count - 1 do FPlacedUnits.Objects[I].Free;
  FPlacedUnits.Clear;
end;

{ the components on the form found by one pass over them (each looked up by name), their units in the
  order the components were placed, each once }
procedure TEditorPage.PlacedUnitNames(Units: TStrings);
var
  I, K: Integer;
  Root: TComponent;
  L: TList;
  Seen: TTextMap;
begin
  if (FPlacedUnits = nil) or (FPlacedUnits.Count = 0) then Exit;
  if FDesigner <> nil then Root := FDesigner.Root else Root := nil;
  L := TList.Create;
  Seen := TTextMap.Create;
  try
    if Root = nil then
      for I := 0 to FPlacedUnits.Count - 1 do L.Add(FPlacedUnits.Objects[I])
    else
      for I := 0 to Root.ComponentCount - 1 do
        if FPlacedUnits.Find(Root.Components[I].Name, K) then L.Add(FPlacedUnits.Objects[K]);
    L.Sort(ComparePlacedSeq);
    for I := 0 to L.Count - 1 do
      if Seen.Add(TPlacedUnit(L[I]).UnitName) then Units.Add(TPlacedUnit(L[I]).UnitName);
  finally
    Seen.Free;
    L.Free;
  end;
end;

procedure TEditorPage.AddPlacedUnits;
var
  Src, Old: string;
  I: Integer;
  Units: TStringList;
begin
  if (FPlacedUnits = nil) or (FPlacedUnits.Count = 0) then Exit;
  Units := TStringList.Create;
  try
    PlacedUnitNames(Units);
    Src := GetSource;
    Old := Src;
    for I := 0 to Units.Count - 1 do FSAddUses(Src, Units[I], True);
  finally
    Units.Free;
  end;
  ClearPlacedUnits;
  if Src <> Old then SourceEdit(Src, Old);
end;
function TEditorPage.ApplyFormText: Boolean;
var
  O: TEditorPage;
begin
  Result := True;
  O := FFormOwner;
  if O = nil then Exit;
  O.TakeFormText;
  DetachFormText;
  O.FDesignFailed := False;
  Result := O.EnsureDesigner;
  if not Result then
  begin
    FFormOwner := O;
    O.FFormTextPage := Self;
  end;
end;

procedure TEditorPage.DetachFormText;
begin
  if FFormOwner <> nil then FFormOwner.FFormTextPage := nil;
  FFormOwner := nil;
  if FFormTextPage <> nil then FFormTextPage.FFormOwner := nil;
  FFormTextPage := nil;
end;

function TEditorPage.CurrentDfm: string;
begin
  Result := '';
  if not FHasForm then Exit;
  if FDesigner <> nil then
  begin
    Result := FDesigner.SaveToText;
    if Result <> '' then Result := DfmFromHost(Result);
  end;
  if Result = '' then Result := FDfmText;
end;

function TEditorPage.Save: Boolean;
var
  Dfm, Bytes, FormBytes: string;
{$IFDEF RAD6}
  Lost: Boolean;
{$ENDIF}
begin
  Result := False;
  if FFormOwner <> nil then
  begin
    { the form's text: its unit is saved, the form from this text }
    Result := FFormOwner.Save;
    Exit;
  end;
  if FUntitled then Exit;      // the caller runs Save As for untitled files
  AddPlacedUnits;
  { Formatter Options | Format on save: the unit (and the form's text when it is shown as text) }
  if FormatterOptions.FormatOnSave then
  begin
    if IsPascal then FormatSource(False);
    if FFormTextPage <> nil then FFormTextPage.FormatSource(False);
  end;
  TakeFormText;
  { the versions of the unit and its form one moment of the history }
  HistoryBeginMoment;
  try
    if FHasForm then
    begin
      RemoveEmptyHandlers;
      if (FDesigner <> nil) or FFormModified or FFormNew then
      begin
        Dfm := CurrentDfm;
        if Dfm <> '' then
        begin
          FDfmText := Dfm;
          { a binary .dfm stays binary (Delphi: Text DFM off, or New forms as text off); the form's
            versions: the disk's before, the text written }
          FormBytes := FormBytesOf(Dfm);
{$IFDEF RAD6}
          { a C++Builder form's text: it holds the characters of the system code page, as bcc32's
            DFM reader reads them (the designer's text is D6 Studio's, UTF-8) }
          if IsCpp and not FDfmBinary and HasHighBytes(FormBytes) then
            FormBytes := FromWide(ToWide(FormBytes, CP_UTF8), SystemEncoding.CodePage, Lost);
{$ENDIF}
          HistoryBeforeWrite(FormFileName, IdeEncoding);
          WriteFileU(FormFileName, FormBytes);
          HistoryWritten(FormFileName, FormBytes, IdeEncoding, hkSaved);
        end;
      end;
      if FDesigner <> nil then FDesigner.IsModified := False;
    end;
    FEditor.PrepareSave;
    if FFileSystem <> '' then
      SaveToFileSystem
    else
    begin
      HistoryBeforeWrite(FFileName, Encoding);
      Bytes := FEditor.SaveToFile(FFileName);
      HistoryWritten(FFileName, Bytes, Encoding, hkSaved);
      FKeptVersion := FTextVersion;
    end;
    FEditor.SaveDone;
    SaveHeader;
    if FFileSystem = '' then FFileStamp := FileStampU(FFileName);
    FFormModified := False;
    FFormNew := False;
    FMarked := False;
    if FFormTextPage <> nil then FFormTextPage.FEditor.Sci(SCI_SETSAVEPOINT);
    { the file is read in its encoding from now on (a converted one, UTF-8 text in ASCII) }
    if FFileSystem = '' then EncodingWritten(FFileName, Bytes, Encoding);
    FEncodingChanged := False;
    if (IDE <> nil) and (IDE.CodeInsight <> nil) then IDE.CodeInsight.InvalidateFile(FFileName);
    Result := True;
  except
    on E: Exception do
    begin
      ReportCaughtError('file ' + ExtractFileName(FFileName) + ' saved', E);
      MessageBox(GetParentForm(Self).Handle, PChar('Cannot save ' + FFileName + #13#10 + E.Message),
        'Error', MB_OK or MB_ICONERROR);
    end;
  end;
  HistoryEndMoment;
  if IDE <> nil then IDE.PageChanged(Self);
  if Result and (IDE <> nil) then IDE.PageSaved(Self);
end;

{ The page under another name, nothing written (Delphi 6's IOTAModule.FileName): the unit's name in
  its text follows - in the file's encoding -, the form shown as text names the new .dfm, the page is
  modified, Save writes it there. A file of an expert's file system goes to the disk (Delphi's: a
  renamed module leaves the file system). Not the form's text of a unit (it is saved with its unit) }
procedure TEditorPage.Rename(const NewFileName: string);
var
  K: TPageViewKind;
  Src, Old, NewName: string;
begin
  if FFormOwner <> nil then Exit;
  NewName := ChangeFileExt(ExtractFileName(NewFileName), '');
  if IsPascal and not SameText(UnitName, NewName) then
  begin
    Src := GetSource;
    Old := Src;
    if IsProjectFile(NewFileName) then
      DprSetProgramName(Src, AnsiToEditor(NewName, Encoding))
    else
      FSRenameUnit(Src, AnsiToEditor(NewName, Encoding));
    SourceEdit(Src, Old);
  end;
  FFileSystem := '';
  FFileName := ExpandPathU(NewFileName);
  FUntitled := False;
  if FFormTextPage <> nil then FFormTextPage.FFileName := FormFileName;
  if FHasForm then FFormModified := True;
  FEditor.SetLanguageFromFile(FFileName);
  for K := Low(TPageViewKind) to High(TPageViewKind) do FViews[K].Renamed;
  UpdateViewTabs;
{$IFDEF RAD6}
  { the header of the new name, its stamp: the old one's says nothing about it }
  FillChar(FHeaderStamp, SizeOf(FHeaderStamp), 0);
  if IsCpp then FHeaderStamp := FileStampU(HeaderFile);
{$ENDIF}
  MarkModified;
end;

function TEditorPage.SaveAs(const NewFileName: string): Boolean;
var
  OldFile, OldFileSystem: string;
  OldUntitled, OldFormModified, OldMarked: Boolean;
begin
  Result := False;
  { View as Text: the page is saved with its unit and names the unit's form - a name of its own
    would save the unit and the form under the old names and leave the tab naming no file }
  if FFormOwner <> nil then
  begin
    MessageBox(GetParentForm(Self).Handle, PChar('The form of ' + ExtractFileName(FFormOwner.FFileName) +
      ' is shown as text and is saved with its unit: use Save As on the page of the unit.'), 'Save As',
      MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  { the page's encoding goes with it to the new name: Save remembers it there when needed }
  OldFile := FFileName;
  OldUntitled := FUntitled;
  OldFormModified := FFormModified;
  OldFileSystem := FFileSystem;
  OldMarked := FMarked;
  Rename(NewFileName);
  Result := Save;
  if not Result then
  begin
    { nothing was written: the page keeps its file (the unit's new name stays: an edit to undo) }
    FFileName := OldFile;
    FUntitled := OldUntitled;
    FFormModified := OldFormModified;
    FFileSystem := OldFileSystem;
    FMarked := OldMarked;
    if FFormTextPage <> nil then FFormTextPage.FFileName := FormFileName;
    FEditor.SetLanguageFromFile(FFileName);
    UpdateViewTabs;
  end;
end;

{ the file was written by someone else since it was read or saved: its last write time (to
  100 ns, not DOS's 2 seconds) or its size differ }
function TEditorPage.CheckFileChanged: Boolean;
var
  S: TSdFileStamp;
  FS: TSdPageFileSystem;
  Age: Integer;
begin
  Result := False;
  FChangedFile := '';
  FChangedHeader := False;
  if FUntitled then Exit;
  { a file of an expert's file system: its age there (Delphi's rule) }
  if FFileSystem <> '' then
  begin
    if not Assigned(PageFileSystemOf) then Exit;
    try
      FS := PageFileSystemOf(FFileSystem);
      if FS = nil then Exit;
      try
        if not FS.FileExists(FFileName) then Exit;
        Age := FS.FileAge(FFileName);
        Result := Age <> FFsAge;
        if Result then
        begin
          FFsAge := Age;
          FChangedFile := FFileName;
        end;
      finally
        FS.Free;
      end;
    except
      Result := False;
    end;
    Exit;
  end;
  S := FileStampU(FFileName);
  Result := S.Exists and not SameFileStamp(S, FFileStamp);
  if Result then
  begin
    FFileStamp := S;
    FChangedFile := FFileName;
  end
  { a C++Builder source's header, its other file: written by another program too }
  else if CheckHeaderChanged then
  begin
    Result := True;
    FChangedHeader := True;
    FChangedFile := HeaderFile;
  end;
end;

{ the C++Builder source's header was written by another program since it was read or saved -
  its stamp, taken when its text is read (its tab is shown) or when the page was, else the change
  is taken when its text is next read }
function TEditorPage.CheckHeaderChanged: Boolean;
var
  S: TSdFileStamp;
  H: string;
begin
  Result := False;
  if not IsCpp then Exit;
  H := HeaderFile;
  S := FileStampU(H);
  if not S.Exists then Exit;
  Result := not SameFileStamp(S, FHeaderStamp);
  if Result then FHeaderStamp := S;
end;

procedure TEditorPage.GotoLine(Line, Col: Integer);
begin
  if Line < 1 then Line := 1;
  if Col < 1 then Col := 1;
  FEditor.GotoLineByte(Line - 1, Col - 1, True);
end;

procedure TEditorPage.ShowText(TopLine, Line, Col: Integer);
begin
  if TopLine < 1 then TopLine := 1;
  if Line < 1 then Line := 1;
  if Col < 1 then Col := 1;
  FEditor.ShowLineAtTop(TopLine - 1);
  FEditor.GotoLineByte(Line - 1, Col - 1, False);
  FEditor.Sci(SCI_SCROLLCARET);
end;

function TEditorPage.EnsureDesigner: Boolean;
var
  Errs, Anc: TStringList;
  D: TFormDesigner;
  S, DfmName: string;
  I: Integer;
begin
  Result := FDesigner <> nil;
  if Result or not FHasForm or FDesignFailed then Exit;
  Errs := TStringList.Create;
  D := TFormDesigner.Create(DesignPanel, FBridge, False);     // the page's frame is around it
  try
    try
      DetectRootKind;
      D.HostKind := FRootKind;
      D.ModuleClass := FRootModule;
      { an inherited form: its ancestors' forms first }
      Anc := TStringList.Create;
      try
        if not LoadAncestors(FDfmText, Anc) then
          raise Exception.CreateFmt('the form of its ancestor %s is not found (it must be a form of the project)',
            [FSGetAncestorName(GetSource, FFormClass)]);
        D.LoadFromText(DfmToHost(FDfmText), Errs, Anc);
      finally
        Anc.Free;
      end;
      if Errs.Count > 0 then
      begin
        { Delphi's question: a class that is not installed or an unknown property means that
          saving the form would drop those parts of the .dfm - never do that silently }
        DfmName := ExtractFileName(FormFileName);
        S := Errs[0];
        if Errs.Count > 1 then S := S + Format(' (and %d more of this kind)', [Errs.Count - 1]);
        for I := 0 to Errs.Count - 1 do FormMessage(Errs[I]);
        if MessageBox(GetParentForm(Self).Handle, PChar('Error reading ' + DfmName + ': ' + S + '.'#13#10#13#10 +
          'Ignore the error and continue?'#13#10 +
          'NOTE: Ignoring the error may cause components to be deleted or property values to be lost.'),
          'Error', MB_YESNO or MB_ICONERROR or MB_DEFBUTTON2) <> IDYES then
          Exit;               // stay in the code view; the form file is left untouched
      end;
      FDesigner := D;
      D := nil;
      FUndo.Reset(FDesigner.SaveToText, FDesigner.SelectionNames);
      if FDesignZoom > 0 then
      begin
        FDesigner.RestoreView(FDesignZoom, FDesignScroll);
        FDesignZoom := 0;
      end;
      Result := True;
    except
      on E: Exception do
      begin
        FDesignFailed := True;
        ReportCaughtError('form designer, ' + ExtractFileName(FormFileName) + ' opened', E);
        if IDE <> nil then
          IDE.ShowMessage('Form ' + ExtractFileName(FormFileName) + ' cannot be opened in the designer: ' +
            E.Message);
      end;
    end;
  finally
    D.Free;
    Errs.Free;
  end;
end;

function TEditorPage.GetDesignZoomText: string;
var
  Z: Integer;
  S: TPoint;
begin
  Result := '';
  if FDesigner <> nil then
    FDesigner.GetView(Z, S)
  else if FDesignZoom > 0 then
  begin
    Z := FDesignZoom;
    S := FDesignScroll;
  end
  else
    Exit;
  if (Z <> 100) or (S.X <> 0) or (S.Y <> 0) then
    Result := Format('%d,%d,%d', [Z, S.X, S.Y]);
end;

procedure TEditorPage.SetDesignZoomText(const Value: string);
var
  F: array[0..2] of Integer;
begin
  if not FHasForm or not IntFields(Value, F) or (F[0] <= 0) then
    Exit;
  if FDesigner <> nil then
    FDesigner.RestoreView(F[0], Point(F[1], F[2]))
  else
  begin
    FDesignZoom := F[0];
    FDesignScroll := Point(F[1], F[2]);
  end;
end;

function TEditorPage.ShowPageView(Kind: TPageViewKind; TakeFocus: Boolean): Boolean;
var
  Shown: TPageViewKind;
begin
  Result := False;
  if not FViews[Kind].Available then Exit;
  Shown := Kind;
  case FViews[Kind].Enter of
    veStay: Exit;
    veCode: Shown := pvCode;
  end;
  CloseCodePopups;
  FView := Shown;
  ShowView(TakeFocus);
  FViews[Shown].Shown;
  Result := Shown = Kind;
end;

procedure TEditorPage.ShowDesign(Value: Boolean; TakeFocus: Boolean);
begin
  if Value then ShowPageView(pvDesign, TakeFocus) else ShowPageView(pvCode, TakeFocus);
end;

{$IFDEF RAD6}
procedure TEditorPage.ShowHeader(Value: Boolean; TakeFocus: Boolean);
begin
  ShowViewOf(pvHeader, Value, TakeFocus);
end;
{$ENDIF}

{ the view Kind shown (Value), or the code in its place while it is shown }
procedure TEditorPage.ShowViewOf(Kind: TPageViewKind; Value, TakeFocus: Boolean);
begin
  if Value then ShowPageView(Kind, TakeFocus)
  else if FView = Kind then ShowPageView(pvCode, TakeFocus);
end;

procedure TEditorPage.ShowDiagram(Value: Boolean; TakeFocus: Boolean);
begin
  ShowViewOf(pvDiagram, Value, TakeFocus);
end;

procedure TEditorPage.ShowHistory(Value: Boolean; TakeFocus: Boolean);
begin
  ShowViewOf(pvHistory, Value, TakeFocus);
end;

procedure TEditorPage.ShowPreview(Value: Boolean; TakeFocus: Boolean);
begin
  ShowViewOf(pvPreview, Value, TakeFocus);
end;

function TEditorPage.CanDiagram: Boolean;
begin
{$IFDEF RAD6}
  { the C++ structure view too: the classes of the file and of its header, with their members }
  Result := (IsPascal or IsCppInsight) and IsUnitFile;
{$ELSE}
  Result := IsPascal and IsUnitFile;
{$ENDIF}
end;

function TEditorPage.CanHistory: Boolean;
begin
  Result := HistoryEnabled and not FUntitled and (FFileSystem = '');
end;

function TEditorPage.CanPreview: Boolean;
begin
  Result := FEditor.Language = slMarkdown;
end;

function TEditorPage.CodeView: Boolean;
begin
  Result := FView = pvCode;
end;

function TEditorPage.GetDesignView: Boolean;
begin
  Result := FView = pvDesign;
end;

function TEditorPage.GetDiagramView: Boolean;
begin
  Result := FView = pvDiagram;
end;

function TEditorPage.GetHistoryView: Boolean;
begin
  Result := FView = pvHistory;
end;

function TEditorPage.GetPreviewView: Boolean;
begin
  Result := FView = pvPreview;
end;

function TEditorPage.GetDiagram: TSdDiagramView;
begin
  Result := TDiagramPageView(FViews[pvDiagram]).FDiagram;
end;

function TEditorPage.GetHistory: TSdHistoryView;
begin
  Result := THistoryPageView(FViews[pvHistory]).FHistory;
end;

function TEditorPage.GetPreview: TSdRichView;
begin
  Result := TPreviewPageView(FViews[pvPreview]).FPreview;
end;

procedure TEditorPage.ViewOptionsChanged;
var
  K: TPageViewKind;
begin
  for K := Low(TPageViewKind) to High(TPageViewKind) do FViews[K].OptionsChanged;
  UpdateViewTabs;
end;
procedure TEditorPage.ShowSourceLine(Line: Integer);
begin
  ShowDesign(False);
  if Line >= 0 then GotoLine(Line + 1, 1);
  if FEditor.CanFocus then FEditor.SetFocus;
end;

{ a link of the Preview tab (not one to a heading of its own, which it follows itself): an address
  of the web in the browser, a file beside the Markdown file in the IDE (another Markdown file in
  its Preview tab), a folder in Explorer }
procedure TEditorPage.PreviewLink(Sender: TObject; const Target: WideString);
var
  Path: string;
  Anchor: WideString;
begin
  if UIIsUrl(WideToIde(Target)) then
  begin
    UIOpenUrl(WideToIde(Target));
    Exit;
  end;
  if WideLowerCase(Copy(Target, 1, 7)) = 'mailto:' then
  begin
    ShellExecuteW(0, 'open', PWideChar(Target), nil, nil, SW_SHOWNORMAL);
    Exit;
  end;
  Path := RichLocalPath(ExtractFilePath(FFileName), Target, Anchor);
  if Path = '' then Exit;
  if SameText(Path, FFileName) then
  begin
    if Anchor <> '' then Preview.GotoAnchor(Anchor);
  end
  else if FileExistsU(Path) then
  begin
    if IDE <> nil then IDE.OpenLink(Self, Path, Anchor);
  end
  else if DirectoryExists(Path) then
    ShowInExplorer(Path)
  else if IDE <> nil then
    IDE.ShowStatus('Not found: ' + Path);
end;

procedure TEditorPage.HistoryChanged;
begin
  if History <> nil then History.HistoryChanged;
end;

procedure TEditorPage.KeepVersion(Kind: THistoryKind);
var
  Dfm: string;
begin
  if not CanHistory or (FFormOwner <> nil) then Exit;
  HistoryBeginMoment;
  try
    if SourceModified and ((Kind <> hkUnsaved) or (FTextVersion <> FKeptVersion)) then
    begin
      HistoryKeep(FFileName, FEditor.FileBytes, Encoding, Kind);
      FKeptVersion := FTextVersion;
    end;
    if FHasForm and FormChanged then
    begin
      TakeFormText;
      Dfm := CurrentDfm;
      if Dfm <> '' then HistoryKeep(FormFileName, FormBytesOf(Dfm), IdeEncoding, Kind);
    end;
{$IFDEF RAD6}
    { a C++Builder source's header, its other file, when it has changes not saved }
    if HeaderModified then
      HistoryKeep(HeaderFile, FHeaderEditor.FileBytes, FHeaderEditor.Encoding, Kind);
{$ENDIF}
  finally
    HistoryEndMoment;
  end;
end;

procedure TEditorPage.CheckHistoryDisk;
begin
  HistoryCheckDisk(FFileName, Encoding);
  if FHasForm then HistoryCheckDisk(FormFileName, IdeEncoding);
end;

function TEditorPage.FormChanged: Boolean;
begin
  Result := FFormModified or (FDesigner <> nil) and FDesigner.IsModified;
end;

function TEditorPage.FormBytesOf(const Dfm: string): string;
begin
  if FDfmBinary then Result := DfmTextToBinary(Dfm) else Result := Dfm;
end;

{ the control of the view chosen (FView), as a swap of the file area (UIBeginSwap): the control shown,
  the others hidden, the keyboard to it (the view's Activate), the IDE told - which arranges the page's
  bars -, all drawn in one paint afterwards: a bar that comes or goes (the design view's palette bar)
  moves no view that is on the screen }
procedure TEditorPage.ShowView(TakeFocus: Boolean);
var
  K: TPageViewKind;
  Shown: TControl;
  Swap: IInterface;
begin
  Swap := UISwapping(Parent);
  Shown := FViews[FView].Control;
  Shown.Visible := True;
  for K := Low(TPageViewKind) to High(TPageViewKind) do
    if (FViews[K].Control <> nil) and (FViews[K].Control <> Shown) then FViews[K].Control.Visible := False;
  FViews[FView].Activate(TakeFocus, (GetParentForm(Self) <> nil) and GetParentForm(Self).Active);
  FViewTabs.TabIndex := FViewTabs.Tabs.IndexOf(ViewTab);
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.FocusView;
begin
  FViews[FView].Activate(True, (GetParentForm(Self) <> nil) and GetParentForm(Self).Active);
end;

function TEditorPage.ViewTab: string;
begin
  Result := FViews[FView].Tab;
end;

function TEditorPage.NavigationWanted: Boolean;
begin
  { C++ too: SdCppNav answers with classes and routines, and GetNavigation is never nil }
  Result := (IsPascal or IsCppInsight) and EditorOptions.NavigationBar;
end;

function TEditorPage.ZoomView: ISdZoomView;
begin
  Result := FViews[FView].ZoomView;
end;

procedure TEditorPage.ArrangePageBar;
var
  Second: TControl;
begin
  if IDE = nil then Exit;
  FViews[FView].ArrangeBar;
  Second := FViews[FView].SecondBar;
  FSecondBar.Arrange([Second], Second);
end;

{ the tabs below the page: those of the views the file has (TPageView.Available), in PageViewTabOrder;
  none for one view alone. The navigation bar follows the file's kind too }
procedure TEditorPage.UpdateViewTabs;
var
  Tabs: TStringList;
begin
  Tabs := TStringList.Create;
  try
    AddViewTabs(Tabs);
    if not Tabs.Equals(FViewTabs.Tabs) then
    begin
      FViewTabs.Tabs.Assign(Tabs);
      FViewTabs.TabIndex := FViewTabs.Tabs.IndexOf(ViewTab);
      if FViewTabs.TabIndex < 0 then FViewTabs.TabIndex := 0;
    end;
    FViewTabs.Visible := Tabs.Count > 1;
  finally
    Tabs.Free;
  end;
  ApplyNavigationBar;
end;

{ the tabs below the page: a C++Builder source shows its .cpp, its .h and then Design; a
  Pascal unit Design first, as in Delphi }
procedure TEditorPage.AddViewTabs(Tabs: TStrings);

  procedure Add(Kind: TPageViewKind);
  begin
    if FViews[Kind].Available then Tabs.Add(FViews[Kind].Tab);
  end;

begin
  if IsCpp then
  begin
    Add(pvCode);
    Add(pvHeader);
    Add(pvDesign);
    Add(pvDiagram);
    Add(pvPreview);
    Add(pvHistory);
  end
  else
  begin
    Add(pvDesign);
    Add(pvCode);
    Add(pvDiagram);
    Add(pvPreview);
    Add(pvHistory);
  end;
end;

procedure TEditorPage.ViewTabsChanged;
begin
  if IDE = nil then Exit;
  FViewTabs.PopupMenu := IDE.ViewTabsMenu;
  FViewTabs.AtEnd := IDE.ViewTabsAtRight;
end;

procedure TEditorPage.ApplyNavigationBar;
begin
  if IDE <> nil then IDE.PageBarChanged(Self);
end;

{ a box or a member of the diagram: its declaration - in the page's code, or another file opened there }
procedure TEditorPage.DiagramGoto(Sender: TObject; const FileName: string; Line, Col: Integer);
begin
  if (FileName <> '') and not SameText(FileName, FFileName) then
  begin
    if IDE <> nil then IDE.OpenFileAt(FileName, Line, Col);
    Exit;
  end;
  ShowDesign(False);
  GotoLine(Line, Col);
  if FEditor.CanFocus then FEditor.SetFocus;
end;

function TEditorPage.GetDiagramUnits: Boolean;
begin
  Result := TDiagramPageView(FViews[pvDiagram]).FUnits;
end;

procedure TEditorPage.SetDiagramUnits(Value: Boolean);
begin
  if Value = DiagramUnits then Exit;
  TDiagramPageView(FViews[pvDiagram]).FUnits := Value;
  FViews[pvDiagram].Refresh;
end;

{ F12: from the code to the design view and back; from any other view to the code; from a Markdown
  file's code to its preview }
procedure TEditorPage.ToggleView;
begin
  if not (FView in [pvCode, pvDesign]) then ShowPageView(pvCode)
  else if FHasForm then ShowDesign(FView <> pvDesign)
  else ShowPageView(pvPreview);
end;

{ a click on a tab: its view (ShowPageView chooses the tab of the view it could show) }
procedure TEditorPage.ViewTabsChange(Sender: TObject);
var
  K: TPageViewKind;
begin
  if FViewTabs.TabIndex < 0 then Exit;
  for K := Low(TPageViewKind) to High(TPageViewKind) do
    if FViews[K].Tab = FViewTabs.Tabs[FViewTabs.TabIndex] then
    begin
      if K <> FView then ShowPageView(K);
      Exit;
    end;
end;

{ a press on a view tab - the one shown too, while another view of the IDE has the keyboard - gives the
  view shown the keyboard, as a press on the page's file tab does }
procedure TEditorPage.ViewTabsPress(Sender: TObject);
begin
  FocusView;
end;
{ --- code insight --- }

procedure TEditorPage.CloseCodePopups;
begin
  { an expert's list or hint of this page ends (no Done); it never touches the page again }
  if IDE <> nil then IDE.CICancel(Self);
  if AutoTimer <> nil then AutoTimer.Enabled := False;
  if HintTimer <> nil then HintTimer.Enabled := False;
  if (CompletionPopup <> nil) and CompletionPopup.Active and (CompletionPopup.Editor = FEditor) then
    CompletionPopup.CloseUp;
  if (ParamHint <> nil) and ParamHint.Showing then ParamHint.HideHints;
  HideTips(True);
end;

function TEditorPage.WordAtCaret: string;
var
  S, E: Integer;
begin
  Result := EditorToAnsi(FEditor.WordAt(FEditor.CaretPos, S, E), Encoding);
end;

function TEditorPage.DesignatorAtCaret: string;
var
  S, E: Integer;
begin
  Result := EditorToAnsi(FEditor.DesignatorAt(FEditor.CaretPos, False, S, E), Encoding);
end;

procedure TEditorPage.InvokeCodeInsight(Key: Char);
begin
  { a .sql page's list is the IDE's own (its connection's names): no code insight manager handles the file }
  if IsSql then
  begin
    if Key in [#0, '.'] then OpenCompletion(False);
    Exit;
  end;
  if (IDE <> nil) and IDE.CIInvoke(Self, Key, -1) then Exit;
  case Key of
    #0, '.': OpenCompletion(False);
    #1, '(': UpdateParamHint(True);
  end;
end;

procedure TEditorPage.CMCodeInsight(var Message: TMessage);
begin
  InvokeCodeInsight(Chr(Message.WParam));
end;

procedure TEditorPage.ShowCompletion;
begin
  InvokeCodeInsight(#0);
end;

{ the code of a template in place of the word it was chosen for: its lines after the first with
  the indentation of the caret's line, the line ends of the file, the caret where its '|' is.
  The .dci's code is ANSI: it goes in in the file's encoding (UTF-8 for a Unicode file) }
procedure InsertTemplate(Ed: TSciEdit; const Code: string; FromPos: Integer);
var
  L: TStringList;
  Indent, Eol, Text: string;
  I, Bar, P, ToPos: Integer;
  Line: string;
begin
  Line := Ed.GetLineText(Ed.LineFromPos(FromPos));
  I := 1;
  while (I <= Length(Line)) and (Line[I] in [' ', #9]) do Inc(I);
  Indent := Copy(Line, 1, I - 1);
  Eol := Ed.EolText;
  L := TStringList.Create;
  try
    L.Text := AnsiToEditor(Code, Ed.Encoding);
    Text := '';
    for I := 0 to L.Count - 1 do
    begin
      if I > 0 then Text := Text + Eol + Indent;
      Text := Text + L[I];
    end;
  finally
    L.Free;
  end;
  Bar := Pos('|', Text);
  if Bar > 0 then Delete(Text, Bar, 1);
  ToPos := Ed.CaretPos;
  while Ed.IsIdentChar(Ed.CharAt(ToPos)) do Inc(ToPos);
  Ed.Sci(SCI_BEGINUNDOACTION);
  try
    Ed.ReplaceRange(FromPos, ToPos - FromPos, Text);
  finally
    Ed.Sci(SCI_ENDUNDOACTION);
  end;
  if Bar > 0 then P := FromPos + Bar - 1 else P := FromPos + Length(Text);
  Ed.GotoPos(P);
end;

function TEditorPage.CanFormat: Boolean;
begin
  Result := IsPascal or (FEditor.Language = slDfm);
end;

function TEditorPage.FormatSource(Selection: Boolean): string;
var
  Src: string;
  R: TFmtResult;
  Kind: TFmtFileKind;
  SS, SE, K, Caret, Anchor, FirstPos, P: Integer;
begin
  Result := '';
  if not CanFormat then
  begin
    Result := 'The formatter formats Pascal sources and form files.';
    Exit;
  end;
  if FEditor.ReadOnly then
  begin
    Result := ExtractFileName(FFileName) + ' is read-only.';
    Exit;
  end;
  Src := FEditor.GetText;
  if IsPascal then Kind := ffPascal else Kind := ffForm;
  { a form file is ANSI text: one held as UTF-8 with other characters would be misread }
  if (Kind = ffForm) and IsUnicodeEncoding(FEditor.Encoding) then
    for P := 1 to Length(Src) do
      if Ord(Src[P]) > 127 then
      begin
        Result := ExtractFileName(FFileName) + ' holds characters outside ASCII in a Unicode file: ' +
          'it is not formatted.';
        Exit;
      end;
  SS := -1;
  SE := -1;
  if Selection and (FEditor.SelEnd > FEditor.SelStart) then
  begin
    SS := FEditor.SelStart;
    SE := FEditor.SelEnd;
  end;
  if not FormatText(Kind, Src, SS, SE, R, Result) then Exit;
  if Length(R.Edits) = 0 then Exit;
  Caret := FEditor.CaretPos;
  Anchor := FEditor.Sci(SCI_GETANCHOR);
  FirstPos := FEditor.PosFromLine(FEditor.Sci(SCI_DOCLINEFROMVISIBLE, FEditor.Sci(SCI_GETFIRSTVISIBLELINE)));
  FEditor.BeginUndo;
  try
    { the last first, so that the positions of the others stay; each part only where it differs
      (the lines that only changed inside keep their markers) }
    for K := High(R.Edits) downto 0 do
      FEditor.ReplaceRange(R.Edits[K].Start, R.Edits[K].Len, R.Edits[K].Text, True);
  finally
    FEditor.EndUndo;
  end;
  FEditor.SetSel(FmtMapPos(R, Anchor), FmtMapPos(R, Caret));
  FEditor.Sci(SCI_SETFIRSTVISIBLELINE, FEditor.Sci(SCI_VISIBLEFROMDOCLINE,
    FEditor.LineFromPos(FmtMapPos(R, FirstPos))));
  if IDE <> nil then IDE.PageChanged(Self);
end;

function TEditorPage.TemplateAccepted(const Item: TCIItem; PrefixStart: Integer): Boolean;
begin
  InsertTemplate(FEditor, Item.Decl, PrefixStart);
  Result := True;
end;

procedure TEditorPage.ShowCodeTemplates;
var
  List: TCIItemList;
  It: PCIItem;
  S, I, Exact, N: Integer;
  Word, ID: string;
begin
  if DesignView or (CompletionPopup = nil) then Exit;
  S := FEditor.CaretPos;
  while (S > 0) and FEditor.IsIdentChar(FEditor.CharAt(S - 1)) do Dec(S);
  Word := FEditor.GetRange(S, FEditor.CaretPos);
  ID := FEditor.FileType.ID;
  List := TCIItemList.Create;
  try
    Exact := -1;
    N := 0;
    for I := 0 to High(CodeTemplates) do
      if ((CodeTemplates[I].FileTypeID = '') or SameText(CodeTemplates[I].FileTypeID, ID)) and
        SameText(Copy(CodeTemplates[I].Name, 1, Length(Word)), Word) then
      begin
        It := List.Add;
        It^.Name := CodeTemplates[I].Name;
        It^.Kind := ckTemplate;
        It^.TypeName := CodeTemplates[I].Description;
        It^.Decl := CodeTemplates[I].Code;
        if SameText(CodeTemplates[I].Name, Word) then Exact := I;
        Inc(N);
      end;
    if N = 0 then
    begin
      MessageBeep(0);
      Exit;
    end;
    { the one whose name is the word: at once (Delphi's) }
    if (Exact >= 0) and (Word <> '') then
    begin
      InsertTemplate(FEditor, CodeTemplates[Exact].Code, S);
      Exit;
    end;
    List.Sort;
    CompletionPopup.OnSelect := CompletionSelected;
    CompletionPopup.Open(FEditor, List, S);
    CompletionPopup.OnAcceptItem := TemplateAccepted;
    List := nil;          // owned by the popup now
  finally
    List.Free;
  end;
end;

procedure TEditorPage.OpenCompletion(Auto: Boolean);
var
  List: TCIItemList;
  Start: Integer;
begin
  AutoTimer.Enabled := False;
  if IsSql and (IDE <> nil) and (CompletionPopup <> nil) then
  begin
    { a .sql page: its connection's tables and fields }
    List := TCIItemList.Create;
    try
      if IDE.SqlCompletions(Self, List, Start) and (List.Count > 0) then
      begin
        CompletionPopup.Open(FEditor, List, Start, Auto);
        List := nil;      // owned by the popup now
      end;
    finally
      List.Free;
    end;
    Exit;
  end;
  if not CIWanted or (IDE = nil) or (IDE.CodeInsight = nil) or (CompletionPopup = nil) then Exit;
  { completion while typing: only while D6 Studio's own code insight is the file's (the other
    ways here asked IDE.CIInvoke first) }
  if Auto and not IDE.CIOwnAllowed(Self) then Exit;
  List := TCIItemList.Create;
  try
    if IDE.CodeInsight.GetCompletions(CodeFile, CodeText, CodeEditor.CaretPos, List, Start) and
      (List.Count > 0) then
    begin
      { not after a dot (a member), not in a uses clause (its list is of units); a C++ list has
        no Pascal units to offer, and its items are case sensitive }
      FUnitsWanted := EditorOptions.CompleteAllUnits and (List[0]^.Kind <> ckUnit) and
        not AfterDot(Start) and not IsCppInsight;
      FUnitsAdded := FUnitsWanted and OfferUnitNames(Start, List);
      CompletionPopup.OnSelect := CompletionSelected;
      CompletionPopup.Open(CodeEditor, List, Start, Auto);
      CompletionPopup.OnAccepted := CompletionAccepted;
      List := nil;      // owned by the popup now
    end;
  finally
    List.Free;
  end;
end;

{ Completion while typing: once an identifier is two characters long the list is requested after
  a short pause, so that fast typing never waits for it. }
function TEditorPage.AutoPrefixAtCaret(var StartPos: Integer): string;
var
  P, S: Integer;
  Ed: TSciEdit;
begin
  Result := '';
  Ed := CodeEditor;
  P := Ed.CaretPos;
  S := P;
  while (S > 0) and Ed.IsIdentChar(Ed.CharAt(S - 1)) do Dec(S);
  StartPos := S;
  if (S = P) or (Ed.CharAt(S) in ['0'..'9']) then Exit;                 // nothing, or a number
  if (S > 0) and (Ed.CharAt(S - 1) in ['$', '#', '&']) then Exit;       // $FF, #13
  if Ed.IsIdentChar(Ed.CharAt(P)) then Exit;                            // inside a word
  if Ed.IsCommentOrString(P - 1) then Exit;
  Result := Ed.GetRange(S, P);
end;

procedure TEditorPage.AutoTimerTick(Sender: TObject);
var
  W, Before: string;
  S, P, LineStart: Integer;
begin
  AutoTimer.Enabled := False;
  if not EditorOptions.AutoComplete or DesignView or not Visible or not (CIWanted or IsSql) then Exit;
  if (CompletionPopup = nil) or CompletionPopup.Active then Exit;
  W := AutoPrefixAtCaret(S);
  if IsSql then
  begin
    if (Length(W) >= 2) and (S <> FAutoDismissed) then OpenCompletion(True);
    Exit;
  end;
  { C++: no Pascal keywords to keep out of a list that is case sensitive anyway }
  if IsCppInsight then
  begin
    if (Length(W) >= 2) and (S <> FAutoDismissed) then OpenCompletion(True);
    Exit;
  end;
  if (Length(W) < 2) or IsPascalKeyword(W) or (S = FAutoDismissed) then Exit;
  { a name that is being invented (procedure Foo, unit Bar, property Baz) needs no list }
  LineStart := FEditor.PosFromLine(FEditor.LineFromPos(S));
  Before := LowerCase(TrimRight(FEditor.GetRange(LineStart, S)));
  P := Length(Before);
  while (P > 0) and (Before[P] in ['a'..'z']) do Dec(P);
  Before := Copy(Before, P + 1, MaxInt);
  if (Before = 'procedure') or (Before = 'function') or (Before = 'constructor') or
    (Before = 'destructor') or (Before = 'unit') or (Before = 'program') or (Before = 'library') or
    (Before = 'property') or (Before = 'label') then Exit;
  OpenCompletion(True);
end;

{ Force: shown (after '(', Ctrl+Shift+Space), else refreshed while it shows - once for a state of
  the text and the caret: asking code insight copies the whole text and parses it again when it
  changed }
function TEditorPage.CachedDoc(const FileName: string; Line: Integer; Routine: Boolean): TDocComment;
var
  Key: string;
begin
  Key := FileName + '|' + IntToStr(Line);
  if SameText(FileName, FFileName) then Key := Key + '|' + IntToStr(FTextVersion);
  if Key <> FDocKey then
  begin
    FDoc := IDE.CodeInsight.DeclarationDoc(FileName, Line, Routine);
    FDocKey := Key;
  end;
  Result := FDoc;
end;

procedure TEditorPage.CompletionSelected(Sender: TObject);
begin
  DocTimer.Enabled := False;
  { the tip of the item chosen before goes at once }
  if (CodeTip <> nil) and CodeTip.TipShown and (CodeTip.Source = CompletionPopup) then CodeTip.HideTip;
  if CompletionPopup.Active and (CompletionPopup.Editor = FEditor) and EditorOptions.DocComments then
    DocTimer.Enabled := True;
end;

{ the chosen item's declaration and comment beside the list, when it has a comment (not a keyword or a code
  template: they have no declaration in a file) }
procedure TEditorPage.DocTimerTick(Sender: TObject);
var
  It: PCIItem;
  Doc: TDocComment;
begin
  DocTimer.Enabled := False;
  if (CodeTip = nil) or not CompletionPopup.Active or (CompletionPopup.Editor <> FEditor) then Exit;
  It := CompletionPopup.SelectedItem;
  if (It = nil) or (It^.FileName = '') then Exit;
  Doc := CachedDoc(It^.FileName, It^.Line, IsRoutineKind(It^.Kind));
  if DocEmpty(Doc) then Exit;
  CodeTip.ShowLinesBeside(DeclTipLines(EditorToAnsi(It^.Decl, Encoding), EditorToAnsi(DocCommentText(Doc), Encoding)),
    CompletionPopup.ScreenRect, CompletionPopup);
end;

procedure TEditorPage.ParamHintDoc(const Hints: TCIParamHintArray; out Doc: TDocComment; out Index: Integer);
var
  I: Integer;
begin
  Doc := NoDocComment;
  Index := -1;
  if not EditorOptions.DocComments then Exit;
  for I := 0 to High(Hints) do
    if Hints[I].FileName <> '' then
    begin
      Doc := CachedDoc(Hints[I].FileName, Hints[I].Line, True);
      if not DocEmpty(Doc) then
      begin
        Index := I;
        Exit;
      end;
    end;
end;

procedure TEditorPage.UpdateParamHint(Force: Boolean);
var
  Hints: TCIParamHintArray;
  Active, K: Integer;
  P: TPoint;
  Doc: TDocComment;
  Delimiter: string;
begin
  HintTimer.Enabled := False;
  if ParamHint = nil then Exit;
  if not Force and not ParamHint.Showing then Exit;
  if not CIWanted or (IDE = nil) or (IDE.CodeInsight = nil) then Exit;
  { C++ parameter lists separate their parameters with a comma, Pascal's with a semicolon }
  if IsCppInsight then Delimiter := ', ' else Delimiter := '; ';
  { a hint shown is followed only while D6 Studio's own code insight is the file's (an expert's
    hint is its own; Force came through IDE.CIInvoke) }
  if not Force and not IDE.CIOwnAllowed(Self) then Exit;
  if not Force and (FHintVersion = FTextVersion) and (FHintCaret = CodeEditor.CaretPos) then Exit;
  FHintVersion := FTextVersion;
  FHintCaret := CodeEditor.CaretPos;
  if IDE.CodeInsight.GetParamHints(CodeFile, CodeText, CodeEditor.CaretPos, Hints, Active) and
    (Length(Hints) > 0) then
  begin
    P := CodeEditor.ScreenPointBelow(CodeEditor.CaretPos);
    ParamHintDoc(Hints, Doc, K);
    ParamHint.SetDoc(Doc, K);
    ParamHint.ShowHints(P, Hints, Active, CodeEditor.TextHeight + 4, Delimiter);
  end
  else
    ParamHint.HideHints;
end;

procedure TEditorPage.ShowParamHint;
begin
  InvokeCodeInsight(#1);
end;

procedure TEditorPage.HintTimerTick(Sender: TObject);
begin
  UpdateParamHint(False);
end;

{ the completion list follows the text and the caret - once for each change: typing reports it
  twice (SCN_CHARADDED at once, SCN_UPDATEUI when the editor paints) }
procedure TEditorPage.CompletionTextChanged;
var
  L: TCIItemList;
begin
  if (CompletionPopup = nil) or not CompletionPopup.Active or
    (CompletionPopup.Editor <> CodeEditor) then Exit;
  if (FListVersion = FTextVersion) and (FListCaret = CodeEditor.CaretPos) then Exit;
  FListVersion := FTextVersion;
  FListCaret := CodeEditor.CaretPos;
  CompletionPopup.TextChanged;
  { the prefix grown to two characters: the names of the units not used join the list }
  if FUnitsWanted and not FUnitsAdded and CompletionPopup.Active and Assigned(CompletionPopup.OnAccepted) then
  begin
    L := TCIItemList.Create;
    try
      FUnitsAdded := OfferUnitNames(CompletionPopup.PrefixStart, L);
      CompletionPopup.AddItems(L);
    finally
      L.Free;
    end;
  end;
end;

function TEditorPage.AfterDot(PrefixStart: Integer): Boolean;
var
  P: Integer;
begin
  P := PrefixStart;
  while (P > 0) and (FEditor.CharAt(P - 1) in [' ', #9, #13, #10]) do Dec(P);
  Result := (P > 0) and (FEditor.CharAt(P - 1) = '.');
end;

function TEditorPage.OfferUnitNames(PrefixStart: Integer; List: TCIItemList): Boolean;
var
  Prefix: string;
begin
  Result := False;
  if (IDE = nil) or (FEditor.CaretPos - PrefixStart < 2) then Exit;
  Prefix := FEditor.GetRange(PrefixStart, FEditor.CaretPos);
  IDE.UnitNames(Self, Prefix, List);
  Result := True;
end;

procedure TEditorPage.CompletionAccepted(const Item: TCIItem; PrefixStart: Integer);
begin
  if (Item.UseUnit <> '') and (IDE <> nil) then IDE.UnitUsed(Self, Item.UseUnit, PrefixStart);
end;

procedure TEditorPage.FindDeclarationAtCaret;
begin
  EditorCtrlClick(FEditor, FEditor.CaretPos);
end;

procedure TEditorPage.EditorCtrlClick(Sender: TObject; Position: Integer);
var
  Item: TCIItem;
begin
  { an expert's code insight manager for the file browses itself (the Open Tools API) }
  if (IDE <> nil) and IDE.CIInvoke(Self, #2, Position) then Exit;
  if not CIWanted or (IDE = nil) or (IDE.CodeInsight = nil) then Exit;
  if DeclarationAt(Position, Item) then IDE.OpenFileAt(Item.FileName, Item.Line, Item.Col)
  else MessageBeep(MB_ICONASTERISK);
end;

function TEditorPage.DeclarationAt(Pos: Integer; out Item: TCIItem): Boolean;
begin
  Result := (IDE <> nil) and (IDE.CodeInsight <> nil) and
    IDE.CodeInsight.FindDeclaration(CodeFile, CodeText, Pos, Item) and (Item.Line > 0);
  if Result and (Item.FileName = '') then Item.FileName := CodeFile;
end;

{ ---------------------------------------------------------------- Peek Definition }

procedure TEditorPage.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then Exit;
  if AComponent = FPeek then
  begin
    FPeek := nil;
    ReleasePeekPage;
  end
  else if (AComponent = FPeekPage) and (FPeekPage <> nil) then
  begin
    { the other file's page closed: the peek of its text goes too }
    FPeekPage := nil;
    FPeekOpened := False;
    ClosePeek;
  end;
end;

procedure TEditorPage.PeekDefinition;
const
  PeekLines = 12;                    // the lines of code the peek shows at most
var
  Src, Target: TEditorPage;
  E: TSciEdit;
  Item: TCIItem;
  InPeek, Opened, Fresh: Boolean;
  Line, N, Col: Integer;
begin
  if (IDE = nil) or (IDE.CodeInsight = nil) or not CodeView or not FEditor.Shown then
  begin
    MessageBeep(MB_ICONASTERISK);
    Exit;
  end;
  { the name at the caret of the peek while it has the keyboard: the peek shows its definition instead }
  InPeek := (FPeek <> nil) and FPeek.View.Focused and (FPeek.ViewEdit <> nil);
  if InPeek then
  begin
    E := FPeek.ViewEdit;
    if FPeekPage <> nil then Src := FPeekPage else Src := Self;
  end
  else
  begin
    E := FEditor;
    Src := Self;
  end;
  if not Src.IsPascal or not IDE.CIOwnAllowed(Src) or not Src.DeclarationAt(E.CaretPos, Item) then
  begin
    MessageBeep(MB_ICONASTERISK);
    Exit;
  end;
  Target := IDE.PeekPage(Item.FileName, Opened);
  if Target = nil then
  begin
    MessageBeep(MB_ICONASTERISK);
    Exit;
  end;
  { the page shown before, given up when it is another one }
  if FPeek <> nil then FPeek.ReleaseEdit;
  Fresh := Target <> FPeekPage;
  if Fresh then ReleasePeekPage;
  if FPeek = nil then
  begin
    FPeek := TSciPeek.Create(Self);
    FPeek.OnClose := PeekClose;
    FPeek.OnPromote := PeekPromote;
    FPeek.OnEscape := PeekEscape;
    FPeek.Parent := FEditor.Window;        // its font, for its height, before it is laid in
  end;
  { under the caret's line - a peek opened from the peek keeps its line }
  if not InPeek or (FPeek.Edit <> FEditor) then
  begin
    Line := FEditor.CaretLine;
    { half the window's lines, 4 .. PeekLines }
    N := FEditor.Sci(SCI_LINESONSCREEN) div 2;
    if N > PeekLines then N := PeekLines;
    if N < 4 then N := 4;
    FPeek.Lines := N;
    FPeek.Insert(FEditor.Window, Line, 0);
  end;
  Col := Item.Col - 1;
  if Col < 0 then Col := 0;
  if Target <> Self then
  begin
    if Fresh then
    begin
      FPeekPage := Target;
      FPeekOpened := Opened;
      Target.FreeNotification(Self);
    end;
    FPeek.ShowEdit(Target.Editor, False, ExtractFileName(Item.FileName), Format('line %d', [Item.Line]),
      Item.Line - 1, Col);
  end
  else
    FPeek.ShowEdit(FEditor, True, ExtractFileName(Item.FileName), Format('line %d', [Item.Line]),
      Item.Line - 1, Col);
  FPeek.Reveal;
  if FPeek.View.CanFocus then FPeek.View.SetFocus;
end;

procedure TEditorPage.ClosePeek;
var
  P: TSciPeek;
  HadFocus: Boolean;
begin
  P := FPeek;
  if P = nil then Exit;
  FPeek := nil;
  HadFocus := P.View.Focused;
  P.ReleaseEdit;
  ReleasePeekPage;
  P.Discard;
  if HadFocus and FEditor.CanFocus then FEditor.SetFocus;
end;

procedure TEditorPage.ReleasePeekPage;
var
  T: TEditorPage;
begin
  T := FPeekPage;
  FPeekPage := nil;
  if T = nil then Exit;
  T.RemoveFreeNotification(Self);
  if FPeekOpened and not T.Visible and not T.Modified and (IDE <> nil) then IDE.ClosePeeked(T);
  FPeekOpened := False;
end;

procedure TEditorPage.PeekClose(Sender: TObject);
begin
  if Sender = FPeek then ClosePeek;
end;

{ the file of the peek in its page, at the peek's caret; a page opened for the peek stays open }
procedure TEditorPage.PeekPromote(Sender: TObject);
var
  E: TSciEdit;
  FileName: string;
  Line, Col: Integer;
begin
  if (Sender <> FPeek) or (FPeek.ViewEdit = nil) or (IDE = nil) then Exit;
  E := FPeek.ViewEdit;
  Line := E.CaretLine;
  Col := E.CaretPos - E.PosFromLine(Line);
  if FPeekPage <> nil then FileName := FPeekPage.FileName else FileName := FFileName;
  FPeekOpened := False;
  ClosePeek;
  IDE.OpenFileAt(FileName, Line + 1, Col + 1);
end;

{ Esc closes the peek unless the code's completion list or parameter hint takes it }
function TEditorPage.PeekEscape(Sender: TObject): Boolean;
begin
  Result := not ((CompletionPopup <> nil) and CompletionPopup.Active) and
    not ((ParamHint <> nil) and ParamHint.Showing);
end;

procedure TEditorPage.EditorCharAdded(Sender: TObject; Ch: Integer);
var
  S: Integer;
  Ed: TSciEdit;
begin
  { an expert's inline completion: asked after a pause of the typing }
  if IDE <> nil then IDE.InlineTyped(Self, (Ch = 10) or (Ch = 13));
  { the Open Tools API: an expert's list follows the text at once; '.' and '(' go to the file's
    code insight manager first, as Delphi's key mapping binds them to code completion }
  Ed := CodeEditor;
  if IDE <> nil then
  begin
    IDE.CIChanged(Self);
    if ((Ch = Ord('.')) or (Ch = Ord('('))) and not IsSql and IDE.CIInvoke(Self, Chr(Ch), -1) then Exit;
  end;
  if not (CIWanted or IsSql) then Exit;
  AutoTimer.Enabled := False;
  { an open list is filtered at once, not when the editor paints: a key typed ahead (Enter)
    must find it filtered for every character before it }
  if (CompletionPopup <> nil) and CompletionPopup.Active then
    CompletionTextChanged
  else if IsCppInsight and (Ch = Ord('>')) and
    (Ed.CharAt(Ed.CaretPos - 2) = '-') and
    not Ed.IsCommentOrString(Ed.CaretPos - 3) then
    OpenCompletion(False)                       // a-> (a C++ member)
  else if IsCppInsight and (Ch = Ord(':')) and
    (Ed.CharAt(Ed.CaretPos - 2) = ':') and
    not Ed.IsCommentOrString(Ed.CaretPos - 3) then
    OpenCompletion(False)                       // A:: (a C++ class member)
  else if (Ch = Ord('.')) and not Ed.IsCommentOrString(Ed.CaretPos - 2) then
    OpenCompletion(False)
  else if EditorOptions.AutoComplete and (Ch < 256) and Ed.IsIdentChar(Chr(Ch)) then
  begin
    { completion while typing: asked for after a short pause, from the second character on,
      unless the list was dismissed with Esc for this very word }
    if (Length(AutoPrefixAtCaret(S)) >= 2) and (S <> FAutoDismissed) then
    begin
      AutoTimer.Interval := EditorOptions.CodeDelay * 100;   // Code Insight | Delay
      AutoTimer.Enabled := True;
    end;
  end
  else
    FAutoDismissed := -1;
  if not CIWanted then Exit;           // a .sql page has no parameter hints
  if (Ch = Ord('(')) and EditorOptions.AutoParameters and not FEditor.IsCommentOrString(FEditor.CaretPos - 2) then
    UpdateParamHint(True)
  else if Ch in [Ord('('), Ord(','), Ord(')')] then
    UpdateParamHint(False);
end;

procedure TEditorPage.EditorUpdateUI(Sender: TObject; Updated: Integer);
begin
  if (Updated and (SC_UPDATE_SELECTION or SC_UPDATE_CONTENT)) <> 0 then
  begin
    { the value under the mouse was the text's before: a click, a moved caret, an edit end it }
    HideTips(True);
    CompletionTextChanged;
    if IDE <> nil then IDE.CIChanged(Self);
    if IDE <> nil then IDE.InlinePlaced(Self, (Updated and SC_UPDATE_CONTENT) <> 0);
    IdentCaretMoved;
    UpdateQuickFixMark;
    { the parameter hint: asked again after a pause of the text or of the caret (keys typed in a row or held down
      ask once; '(', ',' and ')' ask at once, EditorCharAdded) }
    if (ParamHint <> nil) and ParamHint.Showing and
      ((FHintVersion <> FTextVersion) or (FHintCaret <> FEditor.CaretPos)) then
    begin
      HintTimer.Enabled := False;
      if FHintVersion <> FTextVersion then HintTimer.Interval := ParamHintTextPause
      else HintTimer.Interval := ParamHintCaretPause;
      HintTimer.Enabled := True;
    end;
  end;
  if (Updated and (SC_UPDATE_V_SCROLL or SC_UPDATE_H_SCROLL)) <> 0 then CloseCodePopups;
  if (Updated and SC_UPDATE_V_SCROLL) <> 0 then NamesChanged;
  if IDE <> nil then IDE.PageChanged(Self);
end;

{ the editor came into a window or took new options: other lines in view, another language or
  other colours }
procedure TEditorPage.EditorViewApplied(Sender: TObject);
begin
  NamesChanged;
  ErrorsChanged;
end;

{ Names by kind: coloured again after a pause of the text and the scrolling }
procedure TEditorPage.NamesChanged;
begin
  NameTimer.Enabled := False;
  NameTimer.Interval := NamePause;
  NameTimer.Enabled := True;
end;

{ a Pascal text code insight reads, in a theme with a kind's colour or font style not Identifier's }
function TEditorPage.NamesWanted: Boolean;
var
  E: TEditorElement;
  Ident: TColor;
  C: TEditorColors;
begin
  Result := CodeInsightOn;
  if not Result then Exit;
  C := EditorOptions.Colors;
  Ident := ElementFore(C, eeIdentifier);
  for E := eeType to eeUnitName do
    if (ElementFore(C, E) <> Ident) or (ElementFontStyles(C[E]) <> ElementFontStyles(C[eeIdentifier])) then Exit;
  Result := False;
end;

{ the names of FromPos .. ToPos in their kinds' colours, as code insight resolves them (one pass
  for all of them); a name it does not know keeps Identifier's }
procedure TEditorPage.ColourNames(FromPos, ToPos: Integer);
var
  N, I: Integer;
  Ends: array of Integer;
  Kinds: array of TCIKind;
begin
  N := FEditor.NamesBetween(FromPos, ToPos, FNames);
  if N > 0 then
  begin
    SetLength(Ends, N);
    SetLength(Kinds, N);
    for I := 0 to N - 1 do Ends[I] := FNames[I].Start + FNames[I].Len;
    { the snapshot's text: one copy for every piece of a pass, which code insight finds parsed }
    if IDE.CodeInsight.NameKinds(FFileName, Snapshot.Source, Ends, Kinds) then
      for I := 0 to N - 1 do FNames[I].Element := KindElements[Kinds[I]];
  end;
  FEditor.ShowNameKinds(FromPos, ToPos, FNames, N);
end;

{ the names by kind and the parameter names: the lines in view and around them first, then the rest of the text in
  steps of StepBudget while the timer runs on }
procedure TEditorPage.NameTimerTick(Sender: TObject);
var
  Deadline: Cardinal;
  More: Boolean;
begin
  NameTimer.Enabled := False;
  NameTimer.Interval := NamePause;
  if not FEditor.Shown then Exit;
  Deadline := GetTickCount + StepBudget;
  More := FollowView(FNamesPass, NamesWanted, ColourNames, FEditor.ClearNameKinds, Deadline);
  if FollowView(FParamsPass, ParamNamesWanted, ShowParamNames, ClearParamNames, Deadline) then More := True;
  if More then
  begin
    NameTimer.Interval := StepPause;
    NameTimer.Enabled := True;
  end;
end;

{ a pass over the text: Fill of the lines in view and NameViewMargin lines around them - of the same text only the
  lines not done yet -; until the page's text was done whole once (Pass.Whole), then, until Deadline, of NameStepLines
  lines after what is done and before it in turn; True while some of that is left. After an edit only the lines in
  view and those that come into view: what an earlier text's pass did outside them stays, the names keep their kinds
  through an edit elsewhere. Not Wanted: Clear of what it did, and the next pass is whole again }
function TEditorPage.FollowView(var Pass: TViewPass; Wanted: Boolean; Fill: TViewRangeProc; Clear: TViewClearProc;
  Deadline: Cardinal): Boolean;
var
  A, B, Len, Line: Integer;

  { Fill of what A .. B adds before and after the part done, which then covers it }
  procedure Grow(A, B: Integer);
  begin
    if A < Pass.FromPos then
    begin
      Fill(A, Pass.FromPos);
      Pass.FromPos := A;
    end;
    if B > Pass.ToPos then
    begin
      Fill(Pass.ToPos, B);
      Pass.ToPos := B;
    end;
  end;

begin
  Result := False;
  if not Wanted then
  begin
    if Pass.Version >= 0 then Clear;
    Pass.Version := -1;
    Pass.Whole := False;
    Exit;
  end;
  if not FEditor.ViewRange(NameViewMargin, A, B) then Exit;
  if (Pass.Version <> FTextVersion) or (B < Pass.FromPos) or (A > Pass.ToPos) then
  begin
    { another text, or far from what was done: this part first }
    Fill(A, B);
    Pass.FromPos := A;
    Pass.ToPos := B;
    Pass.Version := FTextVersion;
    Pass.Up := False;
  end
  else
    Grow(A, B);         // next to it: the lines it adds
  if Pass.Whole then Exit;
  { then the rest, a piece after what is done and one before it in turn - from one step to the next too: the part
    done begins at a line's start and ends at a line's end }
  Len := FEditor.TextLength;
  while ((Pass.FromPos > 0) or (Pass.ToPos < Len)) and (Integer(GetTickCount - Deadline) < 0) do
  begin
    if (Pass.Up and (Pass.FromPos > 0)) or (Pass.ToPos >= Len) then
    begin
      Line := FEditor.LineFromPos(Pass.FromPos) - NameStepLines;
      if Line < 0 then Line := 0;
      Grow(FEditor.PosFromLine(Line), Pass.ToPos);
    end
    else
    begin
      Line := FEditor.LineFromPos(Pass.ToPos) + NameStepLines;
      if Line > FEditor.LineCount - 1 then Line := FEditor.LineCount - 1;
      Grow(Pass.FromPos, FEditor.LineEndPos(Line));
    end;
    Pass.Up := not Pass.Up;
  end;
  Pass.Whole := (Pass.FromPos <= 0) and (Pass.ToPos >= Len);
  Result := not Pass.Whole;
end;

{ Editor Options | Code Insight | Show parameter names, in a Pascal text code insight reads, with a Scintilla.dll that
  shows them }
function TEditorPage.ParamNamesWanted: Boolean;
begin
  Result := EditorOptions.ParamNames and CodeInsightOn and SciInlineHintsSupported;
end;

{ the names of the parameters that the arguments in FromPos .. ToPos are given (SdParamNames) }
procedure TEditorPage.ShowParamNames(FromPos, ToPos: Integer);
var
  H: TParamNameHints;
  S: TCISnapshot;
begin
  S := Snapshot;
  FindParamNames(IDE.CodeInsight, FFileName, S.Source, FromPos, ToPos, H, S.Tokens);
  FEditor.ShowParamNames(FromPos, ToPos, H.Positions, H.Names, H.Count);
end;

procedure TEditorPage.ClearParamNames;
var
  None: array of Integer;
  NoText: array of string;
begin
  None := nil;
  NoText := nil;
  FEditor.ShowParamNames(-1, 0, None, NoText, 0);
end;

{ Error Insight: checked again after a pause of the text (the text, the page shown, the options) }
procedure TEditorPage.ErrorsChanged;
begin
  UnusedTimer.Enabled := False;
  LensTimer.Enabled := False;
  OverrideTimer.Enabled := False;
  ErrorTimer.Enabled := False;
  ErrorTimer.Enabled := True;
  SpellingChanged;
end;

type
  { an editor's routine that puts problems' places under a wavy line (TSciEdit.ShowWarnings, ShowSpelling) }
  TProblemShow = procedure(const Starts, Lens: array of Integer; Count: Integer) of object;

{ the places of Count problems of List under their wavy line }
procedure ShowProblemList(Show: TProblemShow; const List: TCIErrors; Count: Integer);
var
  Starts, Lens: array of Integer;
  I: Integer;
begin
  SetLength(Starts, Count);
  SetLength(Lens, Count);
  for I := 0 to Count - 1 do
  begin
    Starts[I] := List[I].Start;
    Lens[I] := List[I].Len;
  end;
  Show(Starts, Lens, Count);
end;

{ --- the spelling (SdSpell) --- }

const
  SpellPause = 1000;                   // the spelling's pause after a change (ms)

{ the Spelling page's switches a check was made with: another set checks again }
function SpellOptionsKey: string;
begin
  Result := Format('%d%d%s|%s', [Ord(EditorOptions.SpellComments), Ord(EditorOptions.SpellStrings),
    EditorOptions.SpellLanguages, EditorOptions.SpellWords]);
end;

{ the Spelling page asks for the text's spelling (whether Windows has a spell checker is asked by the timer: not
  while a message another process sent is handled, when Windows' checkers cannot be reached) }
function TEditorPage.SpellOn: Boolean;
begin
  Result := EditorOptions.SpellCheck and (EditorOptions.SpellComments or EditorOptions.SpellStrings);
end;

{ checked after a pause (SpellTimer) when the text, the language, the dictionary or the switches changed since -
  a check under way for what changed goes; off, the marks go }
procedure TEditorPage.SpellingChanged;
begin
  if (FSpellCheck <> nil) and ((FSpellCheckVersion <> FTextVersion) or (FSpellCheckGen <> SpellGen) or
    (FSpellCheckKey <> SpellOptionsKey)) then FreeAndNil(FSpellCheck);
  if FSpellCheck <> nil then Exit;                 // still the text's: it goes on
  SpellTimer.Enabled := False;
  SpellTimer.Interval := SpellPause;
  if SpellOn then
  begin
    if (FSpellVersion <> FTextVersion) or (FSpellGen <> SpellGen) or (FSpellKey <> SpellOptionsKey) then
      SpellTimer.Enabled := True;
  end
  else if FSpellVersion >= 0 then
  begin
    ClearSpelling;
    ProblemsChanged;
  end;
end;

procedure TEditorPage.SpellTimerTick(Sender: TObject);
begin
  SpellTimer.Enabled := False;
  if SpellOn and FEditor.Shown and SpellAvailable then CheckSpelling else FreeAndNil(FSpellCheck);
end;

function EditorSpellCheck(Editor: TSciEdit; const Encoding: TSdEncoding): TSpellCheck;
begin
  Result := TSpellCheck.Create(Editor.GetText, EditorCodePage(Encoding));
  Editor.SpellRuns(EditorOptions.SpellComments, EditorOptions.SpellStrings, Result.Runs, Result.Names);
end;

{ the findings' messages in the text's encoding, as Error Insight's }
function SpellCheckErrors(Editor: TSciEdit; const Encoding: TSdEncoding; Check: TSpellCheck; out List: TCIErrors): Integer;
var
  I, CP, Line: Integer;
  Lost: Boolean;
begin
  CP := EditorCodePage(Encoding);
  Result := Length(Check.Issues);
  SetLength(List, Result);
  for I := 0 to Result - 1 do
  begin
    List[I].Start := Check.Issues[I].Start;
    List[I].Len := Check.Issues[I].Len;
    Line := Editor.LineFromPos(Check.Issues[I].Start);
    List[I].Line := Line + 1;
    List[I].Col := Check.Issues[I].Start - Editor.PosFromLine(Line) + 1;
    List[I].Msg := FromWide(SpellIssueMsg(Check.Issues[I]), CP, Lost);
  end;
end;

const
  MaxSpellFixes = 6;                   // Windows' suggestions offered for a misspelled word

procedure SpellingFixes(const Source: string; const E: TCIError; CodePage: Integer; Fixes: TList);
var
  W: WideString;
  Word, Text: string;
  L: TStringList;
  I, S: Integer;
  Lost: Boolean;
begin
  W := ToWide(Copy(Source, E.Start + 1, E.Len), CodePage);
  Word := WideToIde(W);
  if IsRepeatedMsg(E.Msg) then
  begin
    S := E.Start;
    while (S > 0) and (Source[S] in [' ', #9]) do Dec(S);
    AddText(Fixes, Format('Remove the repeated ''%s''', [Word]), S, E.Start + E.Len - S, '');
    Exit;
  end;
  L := TStringList.Create;
  try
    SpellSuggestions(W, L, MaxSpellFixes);
    { a suggestion the file's code page cannot hold is left out }
    for I := 0 to L.Count - 1 do
    begin
      Text := FromWide(IdeTextToWide(L[I]), CodePage, Lost);
      if not Lost then AddText(Fixes, Format('Change to ''%s''', [L[I]]), E.Start, E.Len, Text);
    end;
  finally
    L.Free;
  end;
  AddFix(Fixes, qfAddWord, Format('Add ''%s'' to the dictionary', [Word]), E.Start).Text := Word;
  AddFix(Fixes, qfIgnoreWord, Format('Ignore ''%s''', [Word]), E.Start).Text := Word;
end;

function ProblemHasFixes(const E: TCIError): Boolean;
begin
  Result := IsSpellMsg(E.Msg) or HasQuickFixes(E);
end;

function EditorSpelling(Editor: TSciEdit; const Encoding: TSdEncoding; out List: TCIErrors): Integer;
var
  Check: TSpellCheck;
begin
  Check := EditorSpellCheck(Editor, Encoding);
  try
    Check.Step(INFINITE);
    Result := SpellCheckErrors(Editor, Encoding, Check, List);
  finally
    Check.Free;
  end;
end;

{ a step of the check (StepBudget): begun with the lines in view and around them, whose findings show as soon as
  they are there, then the rest of the text while the timer runs on - the findings complete at the end }
procedure TEditorPage.CheckSpelling;
var
  A, B: Integer;
  Done: Boolean;
begin
  if FSpellCheck = nil then
  begin
    FSpellCheck := EditorSpellCheck(FEditor, Encoding);
    if FEditor.ViewRange(NameViewMargin, A, B) then FSpellCheck.InViewFirst(A, B);
    FSpellCheckVersion := FTextVersion;
    FSpellCheckGen := SpellGen;
    FSpellCheckKey := SpellOptionsKey;
    FSpellViewShown := False;
  end;
  Done := FSpellCheck.Step(StepBudget);
  if Done or (not FSpellViewShown and FSpellCheck.ViewDone) then
  begin
    FSpellCount := SpellCheckErrors(FEditor, Encoding, FSpellCheck, FSpell);
    FSpellVersion := FSpellCheckVersion;
    FSpellViewShown := True;
    ShowSpelling;
    ProblemsChanged;
  end;
  if Done then
  begin
    FSpellGen := FSpellCheckGen;
    FSpellKey := FSpellCheckKey;
    FreeAndNil(FSpellCheck);
    SpellTimer.Interval := SpellPause;
  end
  else
  begin
    SpellTimer.Interval := StepPause;
    SpellTimer.Enabled := True;
  end;
end;

procedure TEditorPage.ClearSpelling;
begin
  FreeAndNil(FSpellCheck);
  FSpell := nil;
  FSpellCount := 0;
  FSpellVersion := -1;
  ShowSpelling;
end;

procedure TEditorPage.ShowSpelling;
begin
  ShowProblemList(FEditor.ShowSpelling, FSpell, FSpellCount);
end;

{ a unit, program, library or package code insight reads (an include file is a piece of one: not
  checked alone), while Error Insight is on }
function TEditorPage.ErrorsWanted: Boolean;
begin
  Result := EditorOptions.ErrorInsight and IsUnitFile and CodeInsightOn;
end;

{ what the passes over the page's text share - its parse, tokens, block structure and names (TCISnapshot) -: made
  again when the text, or the declarations of another page's text that code insight reads with it (PagesDeclGen),
  changed }
function TEditorPage.Snapshot: TCISnapshot;
var
  Gen: Integer;
begin
  if (FSnapshot <> nil) and ((FSnapshotVersion <> FTextVersion) or (FSnapshot.FileName <> FFileName)) then
    FreeAndNil(FSnapshot);
  { the other pages' declarations: the page's own edits stay for a later call (nothing parsed for them here) }
  Gen := PagesDeclGen(Self);
  if FSnapshot = nil then
  begin
    FSnapshot := TCISnapshot.Create(IDE.CodeInsight, FFileName, GetSource);
    FSnapshotVersion := FTextVersion;
    FSnapshotGen := Gen;
  end
  else if FSnapshotGen <> Gen then
  begin
    { another page's declarations changed: the names are resolved again (the parse and the tokens are the text's) }
    FSnapshot.ForgetNames;
    FSnapshotGen := Gen;
  end;
  Result := FSnapshot;
end;

{ the hash of the text's declarations now (DeclarationsHash) taken in place of the one taken before: True when it
  differs, or none was taken - or the text is none code insight reads as a unit's, whose every change counts }
function TEditorPage.TakeDeclHash: Boolean;
var
  H: Cardinal;
  S: TCISnapshot;
begin
  Result := True;
  if not (IsUnitFile and CodeInsightOn) then
  begin
    FDeclHashKnown := False;
    Exit;
  end;
  { the snapshot of the text, else one made for it alone (a page not shown keeps none) }
  if (FSnapshot <> nil) and (FSnapshotVersion = FTextVersion) and (FSnapshot.FileName = FFileName) then
    H := FSnapshot.DeclHash
  else
  begin
    S := TCISnapshot.Create(IDE.CodeInsight, FFileName, GetSource);
    try
      H := S.DeclHash;
    finally
      S.Free;
    end;
  end;
  Result := not FDeclHashKnown or (H <> FDeclHash);
  FDeclHash := H;
  FDeclHashKnown := True;
end;

{ a text code insight reads: not larger than its passes over the text take (MaxNamesText) }
function TEditorPage.CodeInsightOn: Boolean;
begin
  Result := CIWanted and (FEditor.TextLength <= MaxNamesText) and (IDE <> nil) and
    (IDE.CodeInsight <> nil);
end;

{ this page's text is one code insight reads: Pascal, or a C++ file when this product has the
  C++ provider (always Pascal only in d6studio and d7studio) }
function TEditorPage.CIWanted: Boolean;
begin
  Result := IsPascal or IsCppInsight;
end;

{ the page shown: its errors, when its text or another page's declarations changed since its last check - code
  insight reads the open files' texts, of another unit what its routines' bodies do not hold (PagesDeclGen) }
procedure TEditorPage.ErrorTimerTick(Sender: TObject);
var
  Source: string;
begin
  ErrorTimer.Enabled := False;
  if ErrorsWanted then
  begin
    if not FEditor.Shown then Exit;
    if (FErrorsVersion = FTextVersion) and (FErrorsGen = PagesDeclGen(Self)) then
    begin
      { the passes below are Pascal's; a C++ page has its own check (Diagnose) }
      if not IsCppInsight then
      begin
        UnusedWanted(True);    // the options may have changed
        LensWanted;
        OverridesWanted;
      end;
      Exit;
    end;
    if IsCppInsight then
      Source := CodeText                       // C++: the editor's text, parsed by its own index
    else
      Source := Snapshot.Source;
    IDE.CodeInsight.Diagnose(CodeFile, Source, FErrors, FErrorCount);   // none when it cannot check
    SplitCppWarnings;
    FErrorsVersion := FTextVersion;
    FErrorsGen := PagesDeclGen(Self);
  end
  else
  begin
    if FErrorsVersion < 0 then Exit;     // none marked
    FErrors := nil;
    FErrorCount := 0;
    FWarnings := nil;
    FWarningCount := 0;
    FErrorsVersion := -1;
  end;
  TakeErrors(Source);
  if not IsCppInsight then
  begin
    UnusedWanted(False);
    LensWanted;
    OverridesWanted;
  end;
  ProblemsChanged;
end;

{ the errors or the hints changed: the light bulb, a new stamp (the Error List's), the IDE told }
procedure TEditorPage.ProblemsChanged;
begin
  UpdateQuickFixMark;
  Inc(ErrorsStampGen);
  FErrorsStamp := ErrorsStampGen;
  if IDE <> nil then IDE.ErrorsChanged(Self);
end;

{ Error Insight's hints: looked for after a longer pause (UnusedTimer) while the text has no errors and
  Fade unused code is on - not again for the same texts -, else they go (Notify: ProblemsChanged then;
  else the caller does it) }
procedure TEditorPage.UnusedWanted(Notify: Boolean);
begin
  UnusedTimer.Enabled := False;
  if ErrorsWanted and (EditorOptions.FadeUnused or EditorOptions.Inspections) and (FErrorsVersion = FTextVersion) and
    (FErrorCount = 0) then
  begin
    if (FUnusedVersion <> FTextVersion) or (FUnusedGen <> PagesDeclGen(Self)) or
      ((FUnused <> nil) <> EditorOptions.FadeUnused) or ((FInspect <> nil) <> EditorOptions.Inspections) or
      ((FInspect <> nil) and ((FInspectOff <> EditorOptions.InspectionsOff) or (FInspectStamp <> InspectStamp))) then
      UnusedTimer.Enabled := True;
  end
  else if (FUnused <> nil) or (FInspect <> nil) then
  begin
    ClearUnused;
    if Notify then ProblemsChanged;
  end;
end;

procedure TEditorPage.UnusedTimerTick(Sender: TObject);
var
  R: TUnusedResult;
begin
  UnusedTimer.Enabled := False;
  if not ErrorsWanted or not (EditorOptions.FadeUnused or EditorOptions.Inspections) or not FEditor.Shown or
    (FErrorsVersion <> FTextVersion) or (FErrorCount > 0) then Exit;
  { the platform's own units are left alone: nil when code insight cannot read it }
  R := nil;
  if EditorOptions.FadeUnused then R := FindUnusedIn(Snapshot, nil, Snapshot.CI.StdDir);
  FUnused.Free;
  FUnused := R;
  FInspect.Free;
  FInspect := nil;
  if EditorOptions.Inspections then
    FInspect := InspectIn(Snapshot, InspectionsFromText(EditorOptions.InspectionsOff));
  FInspectOff := EditorOptions.InspectionsOff;
  FInspectStamp := InspectStamp;
  FUnusedVersion := FTextVersion;
  FUnusedGen := PagesDeclGen(Self);
  ShowUnused;
  ProblemsChanged;
end;

procedure TEditorPage.ClearUnused;
begin
  FreeAndNil(FUnused);
  FreeAndNil(FInspect);
  FUnusedVersion := -1;
  ShowUnused;
end;

{ the hints' code faded in the editor (none: nothing faded), the warnings' under their wavy line }
procedure TEditorPage.ShowUnused;
var
  None: array of Integer;
begin
  None := nil;
  if FUnused <> nil then
    FEditor.ShowUnused(FUnused.FadeStarts, FUnused.FadeLens, FUnused.FadeHints, FUnused.FadeCount)
  else
    FEditor.ShowUnused(None, None, None, 0);
  if FInspect <> nil then ShowProblemList(FEditor.ShowWarnings, FInspect.Warnings, FInspect.Count)
  else ShowProblemList(FEditor.ShowWarnings, nil, 0);
end;

{ Code Lens: counted after a longer pause (LensTimer) while the text has no errors and Editor Options' Show
  references is on - not again for the same texts -; the lenses shown stay while the text has errors and go
  when the option is off }
procedure TEditorPage.LensWanted;
begin
  LensTimer.Enabled := False;
  if ErrorsWanted and EditorOptions.CodeLens and (IDE.LensCache <> nil) then
  begin
    { another position for them: the lenses shown again in it }
    if (FLenses <> nil) and (FLensPlace <> EditorOptions.CodeLensPlace) then ShowLenses;
    if (FErrorsVersion = FTextVersion) and (FErrorCount = 0) and
      ((FLensVersion <> FTextVersion) or (FLensGen <> ErrorInsightGen)) then
    begin
      LensTimer.Interval := 2000;
      LensTimer.Enabled := True;
    end;
  end
  else if FLenses <> nil then
  begin
    FreeAndNil(FLenses);
    FLensVersion := -1;
    ShowLenses;
  end;
end;

{ a step of the counts of the units that use the file (a few ms each, LensTimer again at once), then the
  lenses of its text }
procedure TEditorPage.LensTimerTick(Sender: TObject);
var
  C: TLensCache;
begin
  LensTimer.Enabled := False;
  if not ErrorsWanted or not EditorOptions.CodeLens or not FEditor.Shown or (FErrorsVersion <> FTextVersion) or
    (FErrorCount > 0) then Exit;
  C := IDE.LensCache;
  if C = nil then Exit;
  if not C.Step(FFileName, 50) then
  begin
    LensTimer.Interval := 20;
    LensTimer.Enabled := True;
    Exit;
  end;
  FLensGen := ErrorInsightGen;
  if not TakeLenses then FLensVersion := FTextVersion;   // not read: the lenses of before stay
end;

{ the lenses of the page's text now shown in place of those of before; False: it could not be read }
function TEditorPage.TakeLenses: Boolean;
var
  R: TLensResult;
begin
  R := IDE.LensCache.LensesIn(Snapshot);
  Result := R <> nil;
  if not Result then Exit;
  FLenses.Free;
  FLenses := R;
  FLensVersion := FTextVersion;
  ShowLenses;
end;

{ the override markers: found after a longer pause (OverrideTimer) while the text has no errors and Editor Options'
  Show override markers is on - not again for the same texts -; those shown stay while the text has errors (they move
  with it) and go when the option is off }
procedure TEditorPage.OverridesWanted;
begin
  OverrideTimer.Enabled := False;
  if ErrorsWanted and EditorOptions.OverrideMarks then
  begin
    if (FErrorsVersion = FTextVersion) and (FErrorCount = 0) and
      ((FOverrideVersion <> FTextVersion) or (FOverrideGen <> PagesDeclGen(Self))) then OverrideTimer.Enabled := True;
  end
  else
    ClearOverrideMarks;
end;

{ the markers of the file's methods that override an ancestor's or are overridden, in the model of the project
  group (IDE.TypeModel) }
procedure TEditorPage.OverrideTimerTick(Sender: TObject);
var
  Model: TCIBrowseModel;
  Nav: TCINavigation;
  Marks: TOverrideMarks;
  N, I: Integer;
  Source: string;
begin
  OverrideTimer.Enabled := False;
  if not ErrorsWanted or not EditorOptions.OverrideMarks or not FEditor.Shown or (FErrorsVersion <> FTextVersion) or
    (FErrorCount > 0) then Exit;
  Model := IDE.TypeModel(FFileName);
  if Model = nil then Exit;
  Source := GetSource;
  Nav := IDE.CodeInsight.GetNavigation(FFileName, Source);
  try
    OverrideMarks(Model, FFileName, Nav, Marks, N);
  finally
    Nav.Free;
  end;
  FEditor.MarkerDeleteAll(MK_OVERRIDE);
  for I := 0 to N - 1 do FEditor.MarkerAdd(Marks[I].Line - 1, MK_OVERRIDE);
  FOverridesShown := N > 0;
  FOverrideVersion := FTextVersion;
  FOverrideGen := PagesDeclGen(Self);
end;

procedure TEditorPage.ClearOverrideMarks;
begin
  FOverrideVersion := -1;
  if not FOverridesShown then Exit;
  FOverridesShown := False;
  FEditor.MarkerDeleteAll(MK_OVERRIDE);
end;

function TEditorPage.OverrideMarksDump: string;
var
  L: Integer;
begin
  Result := '';
  L := FEditor.MarkerNext(0, 1 shl MK_OVERRIDE);
  while L >= 0 do
  begin
    Result := Result + IntToStr(L + 1) + ': ' + StringReplace(OverrideNoteAt(L), #13#10, ' / ', [rfReplaceAll]) + ';';
    L := FEditor.MarkerNext(L + 1, 1 shl MK_OVERRIDE);
  end;
end;

{ what the override marker of Line (0-based) stands for, as its tip says it ('' none) }
function TEditorPage.OverrideNoteAt(Line: Integer): string;
var
  Model: TCIBrowseModel;
  Nav: TCINavigation;
begin
  Result := '';
  if (IDE = nil) or (IDE.CodeInsight = nil) or (FEditor.MarkerGet(Line) and (1 shl MK_OVERRIDE) = 0) then Exit;
  Model := IDE.TypeModel(FFileName);
  if Model = nil then Exit;
  Nav := IDE.CodeInsight.GetNavigation(FFileName, GetSource);
  try
    Result := MarkNote(Model, FFileName, Nav, Line + 1);
  finally
    Nav.Free;
  end;
end;

{ the editor's line of lens I: a member's or a value's its own, a routine's or a type's the line above it (the
  lens's line of its own is below that one) }
function TEditorPage.LensLine(I: Integer): Integer;
begin
  Result := FLenses.Lines[I];
  if not LensAtEnd(I) then Dec(Result);
end;

{ lens I goes at the end of its declaration's line, not on a line above it: its own place, or Editor Options' Code Lens
  position for every lens }
function TEditorPage.LensAtEnd(I: Integer): Boolean;
begin
  case EditorOptions.CodeLensPlace of
    CodeLensAbove: Result := False;
    CodeLensLineEnd: Result := True;
  else
    Result := FLenses.Kinds[I] = lkEnd;
  end;
end;

{ the lenses in the editor: a routine's or a type's on a line of its own above its first line, indented as
  it is; a member's or a value's at the end of its line - several of one line each with its name }
procedure TEditorPage.ShowLenses;
var
  Lines, First: array of Integer;
  Texts: array of string;
  AtEnd: array of Boolean;
  N, I, K, L: Integer;
  E: Boolean;
begin
  N := 0;
  FLensPlace := EditorOptions.CodeLensPlace;
  if FLenses <> nil then
  begin
    SetLength(Lines, FLenses.Count);
    SetLength(First, FLenses.Count);
    SetLength(Texts, FLenses.Count);
    SetLength(AtEnd, FLenses.Count);
    for I := 0 to FLenses.Count - 1 do
    begin
      E := LensAtEnd(I);
      L := LensLine(I);
      if L < 0 then Continue;
      { the lenses are in the text's order: one of the same line is among the last two }
      K := N - 1;
      while (K >= 0) and (K >= N - 2) and not ((Lines[K] = L) and (AtEnd[K] = E)) do Dec(K);
      if (K >= 0) and (K >= N - 2) then
      begin
        if First[K] >= 0 then
          Texts[K] := FLenses.Names[First[K]] + ': ' + LensText(FLenses.Refs[First[K]]);
        First[K] := -1;
        Texts[K] := Texts[K] + '   ' + FLenses.Names[I] + ': ' + LensText(FLenses.Refs[I]);
        Continue;
      end;
      Lines[N] := L;
      Texts[N] := LensText(FLenses.Refs[I]);
      AtEnd[N] := E;
      First[N] := I;
      Inc(N);
    end;
    { a line of its own indented as the line below it }
    for K := 0 to N - 1 do
      if not AtEnd[K] then
        Texts[K] := StringOfChar(' ', FEditor.Sci(SCI_GETLINEINDENTATION, Lines[K] + 1)) + Texts[K];
  end;
  FEditor.ShowLenses(Lines, Texts, AtEnd, N);
end;

const
  MaxValueLines = 100;      // the lines before a stop that get values, at most

{ a value's text on one line, cut to MaxLen characters (not inside a UTF-8 character) }
function ValueNote(const S: string; MaxLen: Integer): string;
var
  I, N: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if Result[I] < ' ' then Result[I] := ' ';
  if Length(Result) <= MaxLen then Exit;
  N := MaxLen - 3;
  while (N > 0) and (Byte(Result[N + 1]) and $C0 = $80) do Dec(N);
  Result := Copy(Result, 1, N) + '...';
end;

procedure TEditorPage.ShowDebugValues(StopLine, MaxLen: Integer; Before, Current: TStrings);
var
  Bl: TPasBlocks;
  I, BodyLine, FirstLine, K, N, M: Integer;
  Names: TLineValueNames;
  V: TDbgVar;
  Read, Values: TStringList;
  Lines: array of Integer;
  Texts: array of string;
  Changed: array of Boolean;
  Expr, Value, Key, Note: string;
  Diff: Boolean;
begin
  ClearDebugValues;
  if not CodeInsightOn or (StopLine < 0) or (StopLine >= FEditor.LineCount) then Exit;
  { the routine whose body holds the line; outside routines the line alone }
  BodyLine := StopLine;
  Bl := FEditor.Blocks;
  if Bl <> nil then
  begin
    I := Bl.RoutineBodyAt(StopLine);
    if I >= 0 then BodyLine := Bl.Words[Bl.Routines[I].Body].Line;
  end;
  FirstLine := BodyLine;
  if FirstLine < StopLine - MaxValueLines then FirstLine := StopLine - MaxValueLines;
  FindLineValueNames(IDE.CodeInsight, FFileName, GetSource, FEditor.PosFromLine(FirstLine),
    FEditor.LineEndPos(StopLine), Names);
  if Names.Count = 0 then Exit;
  SetLength(Lines, Names.Count);
  SetLength(Texts, Names.Count);
  SetLength(Changed, Names.Count);
  N := 0;
  { each expression read once: Read its text, Objects the index of its value in Values ('' none; #1 before a
    changed one) }
  Read := TStringList.Create;
  Values := TStringList.Create;
  try
    Read.Sorted := True;
    for K := 0 to Names.Count - 1 do
    begin
      Expr := EditorToAnsi(Names.Exprs[K], Encoding);
      I := Read.IndexOf(Expr);
      if I < 0 then
      begin
        if IDE.EvaluateForTip(Expr, V) then Value := V.Value else Value := '';
        if Value <> '' then
        begin
          { the value of before of the same routine and expression: changed }
          Key := FFileName + '|' + IntToStr(BodyLine) + '|' + UpperCase(Expr);
          M := Before.IndexOfName(Key);
          Diff := (M >= 0) and (Copy(Before[M], Length(Key) + 2, MaxInt) <> Value);
          M := Current.IndexOfName(Key);
          if M >= 0 then Current[M] := Key + '=' + Value else Current.Add(Key + '=' + Value);
          if Diff then Value := #1 + Value;
        end;
        I := Read.AddObject(Expr, TObject(Values.Add(Value)));
      end;
      Value := Values[Integer(Read.Objects[I])];
      if Value = '' then Continue;
      Diff := Value[1] = #1;
      if Diff then Delete(Value, 1, 1);
      { Scintilla measures and draws an end-of-line annotation as UTF-8 whatever the document's code page }
      Note := AnsiToEditor(Expr + ' = ' + ValueNote(Value, MaxLen), MakeEncoding(CP_UTF8, False));
      if (N > 0) and (Lines[N - 1] = Names.Lines[K]) then
      begin
        Texts[N - 1] := Texts[N - 1] + ', ' + Note;
        Changed[N - 1] := Changed[N - 1] or Diff;
      end
      else
      begin
        Lines[N] := Names.Lines[K];
        Texts[N] := Note;
        Changed[N] := Diff;
        Inc(N);
      end;
    end;
  finally
    Values.Free;
    Read.Free;
  end;
  if N = 0 then Exit;
  FEditor.ShowLineValues(Lines, Texts, Changed, N);
  FValuesShown := True;
end;

procedure TEditorPage.ShowProfileHeat(P: TSdProfile);
var
  L: TProfLineArray;
  Lines, Levels: array of Integer;
  Texts: array of string;
  I: Integer;
begin
  L := nil;
  if P <> nil then L := P.FileLines(FFileName);
  SetLength(Lines, Length(L));
  SetLength(Texts, Length(L));
  SetLength(Levels, Length(L));
  for I := 0 to High(L) do
  begin
    Lines[I] := L[I].Line - 1;
    Texts[I] := P.LineText(L[I]);
    Levels[I] := ProfileHeatLevel(P.Percent(L[I].Total));
  end;
  FEditor.ShowHeat(Lines, Texts, Levels, Length(L));
end;

procedure TEditorPage.ShowTestMarks(const Lines, Images: array of Integer; Count: Integer);
var
  I: Integer;
begin
  SetLength(FTestLines, Count);
  SetLength(FTestImages, Count);
  for I := 0 to Count - 1 do
  begin
    FTestLines[I] := Lines[I] - 1;
    FTestImages[I] := Images[I];
  end;
  ShowLineIcons;
end;

procedure TEditorPage.ShowAppliedMarks(const Lines: array of Integer; Count: Integer);
var
  I: Integer;
begin
  if (Count = 0) and (Length(FAppliedLines) = 0) then Exit;
  SetLength(FAppliedLines, Count);
  for I := 0 to Count - 1 do FAppliedLines[I] := Lines[I] - 1;
  ShowLineIcons;
end;

procedure TEditorPage.ShowLineIcons;
var
  L, Images: array of Integer;
  I, K, N: Integer;
  Taken: Boolean;
begin
  N := Length(FTestLines);
  SetLength(L, N + Length(FAppliedLines));
  SetLength(Images, Length(L));
  for I := 0 to N - 1 do
  begin
    L[I] := FTestLines[I];
    Images[I] := FTestImages[I];
  end;
  for I := 0 to High(FAppliedLines) do
  begin
    Taken := False;
    for K := 0 to High(FTestLines) do
      if FTestLines[K] = FAppliedLines[I] then Taken := True;
    if Taken then Continue;
    L[N] := FAppliedLines[I];
    Images[N] := IconIndex(iiApplyCodeChanges);
    Inc(N);
  end;
  FEditor.ShowLineIcons(L, Images, N);
end;

function TEditorPage.TestMarksDump: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FTestLines) do Result := Result + Format('%d:%d;', [FTestLines[I] + 1, FTestImages[I]]);
end;

function TEditorPage.AppliedMarksDump: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FAppliedLines) do Result := Result + Format('%d;', [FAppliedLines[I] + 1]);
end;

procedure TEditorPage.ShowCoverage(C: TSdFileCoverage; Gen: Integer);
var
  Lines: array of Integer;
  I, N: Integer;
begin
  if (C <> nil) and (Gen = FStaleCoverage) then C := nil;
  if C <> nil then FCoverageGen := Gen;
  if C = nil then N := 0 else N := Length(C.LineNos);
  SetLength(Lines, N);
  for I := 0 to N - 1 do Lines[I] := C.LineNos[I] - 1;
  if C = nil then FEditor.ShowCoverage(Lines, [False], 0)
  else FEditor.ShowCoverage(Lines, C.LineRun, N);
end;

procedure TEditorPage.ClearDebugValues;
var
  NoLines: array of Integer;
  NoTexts: array of string;
  NoChanges: array of Boolean;
begin
  if not FValuesShown then Exit;
  FValuesShown := False;
  NoLines := nil;
  NoTexts := nil;
  NoChanges := nil;
  FEditor.ShowLineValues(NoLines, NoTexts, NoChanges, 0);
end;

{ a lens clicked: the places that name its declarations, as a menu under it }
procedure TEditorPage.EditorLensClick(Sender: TObject; Line: Integer; AtEnd: Boolean; X, Y: Integer);
var
  C: TLensCache;
  Source: string;
  Files: TStringList;
  Places: TList;
  I, H, Routine: Integer;
begin
  C := IDE.LensCache;
  if (FLenses = nil) or (C = nil) or (IDE.CodeInsight = nil) then Exit;
  Source := GetSource;
  { the text changed since: its declarations' places now }
  if (FLensVersion <> FTextVersion) and not TakeLenses then Exit;
  Files := TStringList.Create;
  Places := TList.Create;
  Screen.Cursor := crHourGlass;
  try
    C.UserFiles(FFileName, Files);
    Routine := -1;
    for I := 0 to FLenses.Count - 1 do
    begin
      if (LensAtEnd(I) = AtEnd) and (LensLine(I) = Line) then
      begin
        LensPlaces(IDE.CodeInsight, FFileName, Source, FLenses.Offsets[I], Files, Places);
        if FLenses.Routines[I] then Routine := FLenses.Offsets[I];
      end;
    end;
  finally
    Screen.Cursor := crDefault;
    Files.Free;
  end;
  H := FEditor.TextHeight;
  if H <= 0 then H := 1;
  IDE.ShowPlaces(Self, Places, FEditor.ClientToScreen(Point(X, (Y div H + 1) * H)), Routine);   // takes them
  Places.Free;
end;

{ the errors marked in the editor: an error without a token of its own (the end of the text, an
  include directive) under the last character before it that is not blank, the directive's text }
procedure TEditorPage.TakeErrors(const Source: string);
var
  Starts, Lens, WStarts, WLens: array of Integer;
  I, S, E, N, W: Integer;

  { the text a diagnostic covers: its token, a directive's braces, else the end of the line }
  procedure Extent(const AError: TCIError; out StartPos, EndPos: Integer);
  begin
    StartPos := AError.Start;
    EndPos := StartPos + AError.Len;
    if EndPos <= StartPos then
      if (StartPos < Length(Source)) and (Source[StartPos + 1] = '{') then
      begin
        { a directive: to its closing brace on its line }
        EndPos := StartPos + 1;
        while (EndPos < Length(Source)) and not (Source[EndPos + 1] in ['}', #13, #10]) do Inc(EndPos);
        if (EndPos < Length(Source)) and (Source[EndPos + 1] = '}') then Inc(EndPos);
      end
      else
      begin
        if StartPos > Length(Source) then StartPos := Length(Source);
        while (StartPos > 0) and (Source[StartPos] in [#0..' ']) do Dec(StartPos);
        if StartPos > 0 then Dec(StartPos);
        EndPos := StartPos + 1;
      end;
  end;

begin
  SetLength(Starts, FErrorCount);
  SetLength(Lens, FErrorCount);
  for I := 0 to FErrorCount - 1 do
  begin
    Extent(FErrors[I], S, E);
    Starts[I] := S;
    Lens[I] := E - S;
  end;
  N := FErrorCount;
  W := 0;
  if IsCppInsight then
  begin
    { bcc32's warnings have a wavy line of their own }
    SetLength(WStarts, FWarningCount);
    SetLength(WLens, FWarningCount);
    for I := 0 to FWarningCount - 1 do
    begin
      Extent(FWarnings[I], S, E);
      WStarts[I] := S;
      WLens[I] := E - S;
    end;
    W := FWarningCount;
    FEditor.ShowWarnings(WStarts, WLens, W);
  end;
  FEditor.ShowErrors(Starts, Lens, N);
end;

{ C++: the check's warnings are not errors - the Error List's tab, the status bar and ErrorCount
  take the errors alone; the warnings follow the errors in the list and have their own lines }
procedure TEditorPage.SplitCppWarnings;
var
  I, N, W: Integer;
begin
  FWarnings := nil;
  FWarningCount := 0;
  if not IsCppInsight or (FErrorCount = 0) then Exit;
  N := 0;
  W := 0;
  for I := 0 to FErrorCount - 1 do
    if FErrors[I].Kind = ekWarning then
    begin
      SetLength(FWarnings, W + 1);
      FWarnings[W] := FErrors[I];
      Inc(W);
    end
    else
    begin
      if I <> N then FErrors[N] := FErrors[I];
      Inc(N);
    end;
  FErrorCount := N;
  SetLength(FErrors, N);
  FWarningCount := W;
end;

{ Identifier matching: the places of the symbol at the caret, found after a pause of the caret
  in a word; they stay while it is in the same word of the same text, and go when it leaves the
  words or text is selected }
procedure TEditorPage.IdentCaretMoved;
var
  S, E: Integer;
begin
  if not EditorOptions.HighlightIdentifiers then Exit;
  IdentTimer.Enabled := False;
  if (FEditor.SelEnd > FEditor.SelStart) or (FEditor.WordAt(FEditor.CaretPos, S, E) = '') then
  begin
    if FIdentAt >= 0 then FEditor.ShowIdentifiers(nil, nil, 0);
    FIdentAt := -1;
    Exit;
  end;
  if (S <> FIdentAt) or (FIdentVersion <> FTextVersion) then IdentTimer.Enabled := True;
end;

{ by code insight in a Pascal unit (the symbol, not the name: a local I of one routine is not
  another's), else - another file, a name it does not know - the word's places in the code;
  shown only when there are at least two }
procedure TEditorPage.IdentTimerTick(Sender: TObject);
var
  Places, Decls: TList;
  S, E: Integer;
  W: string;
begin
  IdentTimer.Enabled := False;
  if not EditorOptions.HighlightIdentifiers or (FEditor.SelEnd > FEditor.SelStart) then Exit;
  W := FEditor.WordAt(FEditor.CaretPos, S, E);
  FIdentAt := S;
  FIdentVersion := FTextVersion;
  if (W = '') or (W[1] in ['0'..'9']) or FEditor.IsCommentOrString(S) or (IsPascal and IsPascalKeyword(W)) then
  begin
    FEditor.ShowIdentifiers(nil, nil, 0);
    Exit;
  end;
  Places := TList.Create;
  Decls := TList.Create;
  try
    if not (IsPascal and (FEditor.TextLength <= MaxIdentText) and (IDE <> nil) and (IDE.CodeInsight <> nil) and
      IDE.CodeInsight.SymbolOccurrences(FFileName, Snapshot.Source, FEditor.CaretPos, Places, Decls, Snapshot)) then
      FEditor.WordPlaces(W, Places, True);
    { a name in one place only has nothing to match: no box }
    if Places.Count < 2 then FEditor.ShowIdentifiers(nil, nil, 0)
    else FEditor.ShowIdentifiers(Places, Decls, E - S);
  finally
    Decls.Free;
    Places.Free;
  end;
end;

procedure TEditorPage.EditorZoom(Sender: TObject);
begin
  if IDE <> nil then IDE.EditorZoomed(Self);
end;

procedure TEditorPage.EditorModified(Sender: TObject; ModType, Position, Len, LinesAdded: Integer);
begin
  Inc(FTextVersion);
  FreeAndNil(FSnapshot);                // of the text as it was
  { the values of a stop and a profile's heat were for the text as it was }
  if FValuesShown then ClearDebugValues;
  if FEditor.HeatShown then ShowProfileHeat(nil);
  if FEditor.CoverageShown then
  begin
    FStaleCoverage := FCoverageGen;
    ShowCoverage(nil, 0);
  end;
  { the tests' marks were for the lines as they were: found again }
  if (LinesAdded <> 0) and FEditor.LineIconsShown then
  begin
    FAppliedLines := nil;
    ShowTestMarks([0], [0], 0);
    if IDE <> nil then IDE.TestMarksWanted;
  end;
  Inc(ErrorInsightGen);
  if DeclPages.IndexOf(Self) < 0 then DeclPages.Add(Self);
  NamesChanged;
  ErrorsChanged;
  if FInline <> nil then FInline.Modified;
  if IDE <> nil then IDE.InlineChanged(Self, (ModType and (SC_MOD_INSERTTEXT or SC_MOD_DELETETEXT)) <> 0);
  if IDE <> nil then IDE.PageEdited(Self, Position, LinesAdded);
end;

{ --- an expert's inline completion (SdOtaStudio's IKitStudioEditor) --- }

function TEditorPage.InlineAllowed: Boolean;
begin
  Result := not IsCpp and CodeView and not FEditor.ReadOnly and not FIncSearch and (FPeek = nil) and
    not ((CompletionPopup <> nil) and CompletionPopup.Active);
end;

procedure TEditorPage.TriggerInlineCompletion;
begin
  if IDE <> nil then IDE.InlineTrigger(Self);
end;

procedure TEditorPage.ShowSuggestion(const Text: string);
begin
  if IDE <> nil then IDE.InlineAnswer(Self, Text);
end;

function TEditorPage.InlineContext: string;
begin
  Result := FInline.ContextAtCaret;
end;

function TEditorPage.InlineContextAt(First, Last: Integer): string;
begin
  Result := FInline.Context(FEditor.CaretPos, First, Last);
end;

function TEditorPage.GhostDump: string;
begin
  Result := IntToStr(FEditor.GhostLine + 1);
  if FEditor.GhostLine >= 0 then
    Result := Result + ': ' + StringReplace(StringReplace(FEditor.GhostText, #13#10, '\n', [rfReplaceAll]), #10, '\n',
      [rfReplaceAll]);
end;
procedure TEditorPage.EditorSavePoint(Sender: TObject);
begin
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.EditorKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  K: Word;
  S: Integer;
  WasAuto: Boolean;
begin
  { a key ends the hover tips - not Shift, Ctrl or Alt alone (Ctrl makes the word under the
    pointer a link) }
  if not (Key in [VK_SHIFT, VK_CONTROL, VK_MENU]) then HideTips(True);
  { a key the popups consume still produces a WM_CHAR (Enter, Tab, Esc): swallow that too }
  FSwallowChar := False;
  if FIncSearch then
  begin
    if Key in [VK_SHIFT, VK_CONTROL, VK_MENU] then Exit;
    if Key = VK_BACK then
    begin
      if FIncText <> '' then
      begin
        DeleteLastIdeChar(FIncText);
        if FIncText = '' then FEditor.GotoPos(FIncStart) else IncSearchFind(FIncStart);
        if IDE <> nil then IDE.ShowStatus('Searching for: ' + FIncText);
      end;
      Key := 0;
      FSwallowChar := True;
      Exit;
    end;
    { a character goes to EditorKeyPress; Enter and Esc end the search, any other key ends it
      and does its work }
    if (Key in [VK_RETURN, VK_ESCAPE]) then
    begin
      EndIncSearch;
      Key := 0;
      FSwallowChar := True;
      Exit;
    end;
    { Ctrl and Alt together are AltGr: a character of the keyboard ('@', the euro sign), which
      goes on searching }
    if (Key in [VK_TAB, VK_PRIOR..VK_DOWN, VK_INSERT, VK_DELETE, VK_F1..VK_F24]) or
      ((ssCtrl in Shift) <> (ssAlt in Shift)) then
      EndIncSearch;
  end;
  K := Key;
  { an expert's list or parameter hint (the Open Tools API): its keys first - a key it took
    produces no character either (Enter, Tab, Esc, Space) }
  if (IDE <> nil) and IDE.CIKeyDown(Self, Key, Shift) then
  begin
    FSwallowChar := K in [VK_RETURN, VK_TAB, VK_ESCAPE, VK_SPACE];
    Exit;
  end;
  WasAuto := (CompletionPopup <> nil) and CompletionPopup.Active and CompletionPopup.AutoInvoked;
  if (CompletionPopup <> nil) and CompletionPopup.Active and CompletionPopup.HandleKey(Key, Shift) then
  begin
    FSwallowChar := K in [VK_RETURN, VK_TAB, VK_ESCAPE];
    { Esc on a list that opened by itself: leave this word alone from now on }
    if (K = VK_ESCAPE) and WasAuto then
    begin
      AutoPrefixAtCaret(S);
      FAutoDismissed := S;
    end;
    Exit;
  end;
  if (Key = VK_ESCAPE) and (ParamHint <> nil) and ParamHint.Showing then
  begin
    ParamHint.HideHints;
    Key := 0;
    FSwallowChar := True;
    Exit;
  end;
  { an inline completion's keys: Tab, Ctrl+Right, Esc, Alt+] / Alt+[ / Alt+\ }
  if (IDE <> nil) and IDE.InlineKey(Self, Key, Shift) then
  begin
    Key := 0;
    FSwallowChar := True;
    Exit;
  end;
  { Esc in the code closes its peek, as in the peek }
  if (Key = VK_ESCAPE) and (Shift = []) and (FPeek <> nil) then
  begin
    ClosePeek;
    Key := 0;
    FSwallowChar := True;
    Exit;
  end;
  if (Key = VK_SPACE) and (ssCtrl in Shift) then
  begin
    if ssShift in Shift then
      ShowParamHint
    else
    begin
      ShowCompletion;
      { as in Delphi 6: a single candidate is completed at once (D6 Studio's own list) }
      if (CompletionPopup <> nil) and (CompletionPopup.FilteredCount = 1) and
        (AutoPrefixAtCaret(S) <> '') and not CompletionPopup.SelectionIsTyped then CompletionPopup.Accept;
    end;
    Key := 0;
    FSwallowChar := True;            // Ctrl+Space also produces a space character
  end
  else if (ssCtrl in Shift) and not (ssAlt in Shift) then
  begin
    { the Delphi 6 editor keys that Scintilla does not provide (the bookmarks are actions, Ctrl+Y
      and the block chords the key mapping's) }
    if (Key in [VK_UP, VK_DOWN]) and (ssShift in Shift) and IsPascal then
    begin
      ToggleDeclImpl;
      Key := 0;
    end;
    if Key = 0 then FSwallowChar := True;
  end;
end;

procedure TEditorPage.SimulateKey(Key: Word; Shift: TShiftState);
begin
  { as a real key: the key mapping first (CN_KEYDOWN), then the editor's handler }
  if not FEditor.KeymapKey(Key, Shift) then EditorKeyDown(FEditor, Key, Shift);
end;

{ the key mapping's commands that are not the editor's own: the bookmarks here, the menu
  commands in the IDE }
procedure TEditorPage.EditorCommand(Sender: TObject; Cmd: TEdCmd; Arg: Integer);
begin
  if Cmd = ecSetBookmark then ToggleBookmark(Arg)
  else if Cmd = ecGotoBookmark then GotoBookmark(Arg)
  else if IDE <> nil then IDE.EditorCommand(Self, Cmd, Arg);
end;

{ one line per bookmark: setting it elsewhere moves it, setting it again removes it }
procedure TEditorPage.ToggleBookmark(N: Integer);
begin
  if BookmarkLine(N) = FEditor.CaretLine then DeleteBookmark(N) else SetBookmark(N);
end;

{ bookmark N at the cursor - its line (the marker) and its column, which Delphi's bookmarks keep
  too (Go to Bookmark returns to it) }
procedure TEditorPage.SetBookmark(N: Integer);
var
  Line: Integer;
begin
  Line := FEditor.CaretLine;
  FEditor.MarkerDeleteAll(MK_BOOKMARK0 + N);
  FEditor.MarkerAdd(Line, MK_BOOKMARK0 + N);
  FBookmarkCols[N] := FEditor.CaretPos - FEditor.PosFromLine(Line);
  FBookmarkNames[N] := '';
  if IDE <> nil then IDE.BookmarksChanged(Self);
end;

procedure TEditorPage.DeleteBookmark(N: Integer);
begin
  FEditor.MarkerDeleteAll(MK_BOOKMARK0 + N);
  FBookmarkNames[N] := '';
  if IDE <> nil then IDE.BookmarksChanged(Self);
end;

function TEditorPage.ToggleLineBookmark: Boolean;
var
  N, Line: Integer;
  Had: Boolean;
begin
  Result := True;
  Line := FEditor.CaretLine;
  Had := False;
  for N := 0 to 9 do
    if BookmarkLine(N) = Line then
    begin
      DeleteBookmark(N);
      Had := True;
    end;
  if Had then Exit;
  for N := 0 to 9 do
    if BookmarkLine(N) < 0 then
    begin
      SetBookmark(N);
      Exit;
    end;
  Result := False;
end;

function TEditorPage.BookmarkLine(N: Integer): Integer;
begin
  if (N < 0) or (N > 9) then Result := -1 else Result := FEditor.MarkerNext(0, 1 shl (MK_BOOKMARK0 + N));
end;

function TEditorPage.GetBookmarkName(N: Integer): string;
begin
  Result := FBookmarkNames[N];
end;

procedure TEditorPage.SetBookmarkName(N: Integer; const Value: string);
begin
  if FBookmarkNames[N] = Value then Exit;
  FBookmarkNames[N] := Value;
  if IDE <> nil then IDE.BookmarksChanged(Self);
end;

function TEditorPage.BookmarkCol(N: Integer): Integer;
var
  Line: Integer;
begin
  Result := 0;
  Line := BookmarkLine(N);
  if Line < 0 then Exit;
  Result := FBookmarkCols[N];
  if Result > FEditor.LineEndPos(Line) - FEditor.PosFromLine(Line) then
    Result := FEditor.LineEndPos(Line) - FEditor.PosFromLine(Line);
end;

function TEditorPage.CompleteClass(FinishProperties: Boolean): Boolean;
var
  Src, Old: string;
  L, C: Integer;
begin
  Src := GetSource;
  Old := Src;
  Result := FSCompleteClass(Src, FEditor.CaretPos, FinishProperties, L, C) and SourceEdit(Src, Old);
  { like Delphi: in an empty body the caret waits at the statement indentation }
  if Result and (L > 0) then FEditor.GotoLineColVirtual(L - 1, C - 1);
end;

procedure TEditorPage.GotoBookmark(N: Integer);
var
  Line: Integer;
begin
  Line := BookmarkLine(N);
  if Line >= 0 then FEditor.GotoLineByte(Line, BookmarkCol(N), True);
end;

{ Ctrl+Shift+Up/Down: between a method's declaration in its class and its implementation - the
  parser's answer (TUnitInfo.FindCounterpart: comments, strings, headings over several lines,
  nested routines and overloads as the compiler sees them) }
procedure TEditorPage.ToggleDeclImpl;
var
  U: TUnitInfo;
  Line, Col: Integer;
begin
  U := TUnitInfo.Create;
  try
    ParseSource(U, GetSource, False, nil, nil);
    if U.FindCounterpart(FEditor.CaretLine + 1, Line, Col) then GotoLine(Line, Col);    // the parser's column
  finally
    U.Free;
  end;
end;

procedure TEditorPage.EditorKeyPress(Sender: TObject; var Key: Char);
var
  S: string;
begin
  { the character that belongs to a key the IDE has consumed (Enter, Tab, Esc on a popup;
    Ctrl+Space, which arrives as a space; Ctrl+Y ...) must not reach the popup or the text }
  if FSwallowChar or ((Key = ' ') and (GetKeyState(VK_CONTROL) < 0) and (GetKeyState(VK_MENU) >= 0)) then
  begin
    FSwallowChar := False;
    Key := #0;
    Exit;
  end;
  if FIncSearch then
  begin
    if Key >= ' ' then
    begin
      S := TypedIdeChar(Key, FIncPending);
      if S <> '' then
      begin
        FIncText := FIncText + S;
        if not IncSearchFind(FIncStart) then
        begin
          SetLength(FIncText, Length(FIncText) - Length(S));
          MessageBeep(MB_ICONASTERISK);
        end;
        if IDE <> nil then IDE.ShowStatus('Searching for: ' + FIncText);
      end;
    end;
    Key := #0;
    Exit;
  end;
  { an expert's list: the key to its manager first (OnEditorKey) }
  if (IDE <> nil) and IDE.CIKeyPress(Self, Key) then
  begin
    Key := #0;
    Exit;
  end;
  if (CompletionPopup <> nil) and CompletionPopup.Active then
    CompletionPopup.HandleChar(Key);
end;

procedure TEditorPage.IncrementalSearch;
begin
  if FIncSearch and (FIncText <> '') then
  begin
    { Ctrl+E again: the next match }
    if not IncSearchFind(FEditor.SelEnd) then MessageBeep(MB_ICONASTERISK);
    Exit;
  end;
  FIncSearch := True;
  FIncText := '';
  FIncPending := '';
  FIncStart := FEditor.SelStart;
  if IDE <> nil then IDE.ShowStatus('Searching for: ');
end;

{ the text searched for from FromPos on; the match is selected }
function TEditorPage.IncSearchFind(FromPos: Integer): Boolean;
var
  OldA, OldC: Integer;
begin
  OldA := FEditor.SelStart;
  OldC := FEditor.SelEnd;
  FEditor.GotoPos(FromPos);
  Result := FEditor.FindNext(FIncText, False, False, False, True, False);
  if not Result then FEditor.SetSel(OldA, OldC)
  else FEditor.MarkMatches(FIncText, False, False, False);
end;

procedure TEditorPage.EndIncSearch;
begin
  FIncSearch := False;
  FIncText := '';
  if IDE <> nil then IDE.ShowStatus('');
end;

{ a click in the gutter toggles a breakpoint; on the quick fixes' light bulb it opens their menu, on an override
  marker the menu of the methods it stands for, under the line }
procedure TEditorPage.EditorMarginClick(Sender: TObject; Margin, Line: Integer; Shift: TShiftState);
var
  E: TSciEdit;
begin
  if IDE = nil then Exit;
  { the code's gutter, or a C++ page's header's: its own editor's marks and place }
  E := EditorOf(Sender);
  if (Margin = MARGIN_SYMBOLS) and (E.MarkerGet(Line) and (1 shl MK_QUICKFIX) <> 0) then
    IDE.QuickFixMenu(Self, E.ScreenPointBelow(E.PosFromLine(Line)))
  else if (Margin = MARGIN_SYMBOLS) and (E.MarkerGet(Line) and (1 shl MK_OVERRIDE) <> 0) then
    IDE.OverrideMenu(Self, Line + 1, E.ScreenPointBelow(E.PosFromLine(Line)))
  else if (Margin = MARGIN_SYMBOLS) and (E.LineIconAt(Line) >= 0) and
    (E.MarkerGet(Line) and MK_SYMBOL_MASK = 0) then
    IDE.TestMarkMenu(Self, Line + 1, E.ScreenPointBelow(E.PosFromLine(Line)))
  else if Margin in [MARGIN_NUMBERS, MARGIN_SYMBOLS] then
    IDE.ToggleBreakpoint(Self, Line + 1);
end;

{ an error of List at the caret: the one the caret is in or at the end of, else the first of its line }
function ProblemAtCaret(Editor: TSciEdit; const List: TCIErrors; Count: Integer; LineToo: Boolean;
  out E: TCIError): Boolean;
var
  I, Caret, Line, Found: Integer;
begin
  Caret := Editor.CaretPos;
  Line := Editor.CaretLine + 1;
  Found := -1;
  for I := 0 to Count - 1 do
    if (Caret >= List[I].Start) and (Caret <= List[I].Start + List[I].Len) then
    begin
      Found := I;
      Break;
    end
    else if LineToo and (Found < 0) and (List[I].Line = Line) then
      Found := I;
  Result := Found >= 0;
  if Result then E := List[Found];
end;

{ the problems of kind K and their number }
function TEditorPage.KindProblems(K: TProblemKind; out List: TCIErrors): Integer;
begin
  List := nil;
  Result := 0;
  case K of
    pkError:
      begin
        List := FErrors;
        Result := FErrorCount;
      end;
    pkWarning:
      if IsCppInsight then
      begin
        { bcc32's warnings: its own check (SplitCppWarnings), not the code inspections }
        List := FWarnings;
        Result := FWarningCount;
      end
      else if FInspect <> nil then
      begin
        List := FInspect.Warnings;
        Result := FInspect.Count;
      end;
    pkSpelling:
      begin
        List := FSpell;
        Result := FSpellCount;
      end;
    pkHint:
      if FUnused <> nil then
      begin
        List := FUnused.Hints;
        Result := FUnused.Count;
      end;
  end;
end;

{ the problems of kind K are of the text as it is: the warnings and hints were found with the errors }
function TEditorPage.KindCurrent(K: TProblemKind): Boolean;
begin
  case K of
    pkSpelling: Result := FSpellVersion = FTextVersion;
    pkError: Result := ErrorsCurrent;
  else
    Result := ErrorsCurrent and (FUnusedVersion = FTextVersion);
  end;
end;

{ a problem the caret is in or at the end of, of the first kind that has one there, else the first problem of the
  caret's line (only while they are the text's) }
function TEditorPage.ErrorAtCaret(out E: TCIError): Boolean;
var
  K: TProblemKind;
  List: TCIErrors;
  N: Integer;
  LineToo: Boolean;
begin
  Result := True;
  for LineToo := False to True do
    for K := Low(TProblemKind) to High(TProblemKind) do
    begin
      N := KindProblems(K, List);
      if (N > 0) and KindCurrent(K) and ProblemAtCaret(FEditor, List, N, LineToo, E) then Exit;
    end;
  Result := False;
end;

function TEditorPage.ProblemCurrent(const E: TCIError): Boolean;
begin
  if IsSpellMsg(E.Msg) then Result := KindCurrent(pkSpelling) else Result := ErrorsCurrent;
end;

function TEditorPage.ErrorsCurrent: Boolean;
begin
  Result := FErrorsVersion = FTextVersion;
end;

function TEditorPage.HintCount: Integer;
var
  List: TCIErrors;
begin
  Result := KindProblems(pkHint, List);
end;

function TEditorPage.WarningCount: Integer;
var
  List: TCIErrors;
begin
  Result := KindProblems(pkWarning, List);
end;

function TEditorPage.SpellingCount: Integer;
begin
  Result := FSpellCount;
end;

function TEditorPage.ProblemCount: Integer;
var
  K: TProblemKind;
  List: TCIErrors;
begin
  Result := 0;
  for K := Low(TProblemKind) to High(TProblemKind) do Inc(Result, KindProblems(K, List));
end;

{ problem Index: its kind (Kind) and its place in that kind's list (Index on return) }
procedure FindProblem(Page: TEditorPage; var Index: Integer; out Kind: TProblemKind; out List: TCIErrors);
var
  K: TProblemKind;
  N: Integer;
begin
  for K := Low(TProblemKind) to High(TProblemKind) do
  begin
    Kind := K;
    N := Page.KindProblems(K, List);
    if Index < N then Exit;
    Dec(Index, N);
  end;
  List := nil;
end;

function TEditorPage.Problem(Index: Integer): TCIError;
var
  K: TProblemKind;
  List: TCIErrors;
begin
  FindProblem(Self, Index, K, List);
  Result := List[Index];
end;

function TEditorPage.ProblemKind(Index: Integer): TProblemKind;
var
  List: TCIErrors;
begin
  FindProblem(Self, Index, Result, List);
end;

function TEditorPage.IsHint(Index: Integer): Boolean;
begin
  Result := ProblemKind(Index) = pkHint;
end;

function TEditorPage.IsWarning(Index: Integer): Boolean;
begin
  Result := ProblemKind(Index) = pkWarning;
end;

procedure TEditorPage.UnusedUnitNames(Units: TStrings);
begin
  if FUnused <> nil then FUnused.UnitNames(Units);
end;

procedure TEditorPage.UpdateQuickFixMark;
var
  E: TCIError;
  Line: Integer;
begin
  Line := -1;
  if ErrorAtCaret(E) and ProblemHasFixes(E) then Line := FEditor.CaretLine;
  if Line = FQuickFixLine then Exit;
  { the markers move with the text: every bulb goes, wherever an edit took it }
  FEditor.MarkerDeleteAll(MK_QUICKFIX);
  if Line >= 0 then FEditor.MarkerAdd(Line, MK_QUICKFIX);
  FQuickFixLine := Line;
end;

procedure TEditorPage.EditorDwellStart(Sender: TObject; Position, X, Y: Integer);
var
  Ed: TSciEdit;
  HoverFile, HoverText: string;
  S, E, K, ES, EE: Integer;
  W, Expr, Hint: string;
  Doc: TDocComment;
  V: TDbgVar;
  Lines: TTipLines;
  R: TRect;
  Ground: TColor;
begin
  { the editor the pointer is over: the code's, or the header shown in its slot }
  Ed := EditorOf(Sender);
  if (IDE = nil) or not Ed.Shown then Exit;
  HoverFile := FFileName;
  HoverText := GetSource;
{$IFDEF RAD6}
  if Ed = FHeaderEditor then
  begin
    HoverFile := HeaderFile;
    HoverText := Ed.GetText;
  end;
{$ENDIF}
  if (CompletionPopup <> nil) and CompletionPopup.Active then Exit;
  if (ParamHint <> nil) and ParamHint.Showing then Exit;
  { the box at a folded line's end (past the line's end: no Position): the code it hides }
  if (CodeTip <> nil) and Ed.FoldPreview(X, Y, Lines, R, Ground) then
  begin
    HideTips(False);
    CodeTip.ShowLines(Lines, R, Ed, Ground);
    Exit;
  end;
  { the gutter's override marker or a test's mark: what it stands for, beside it }
  if (Position < 0) and (CodeTip <> nil) and (Ed.MarginAt(X) = MARGIN_SYMBOLS) then
  begin
    K := Ed.LineFromPos(Ed.Sci(SCI_POSITIONFROMPOINT, X, Y));
    Hint := OverrideNoteAt(K);
    if (Hint = '') and (Ed.LineIconAt(K) >= 0) and (IDE <> nil) then Hint := IDE.TestMarkNote(Self, K + 1);
    if Hint <> '' then
    begin
      HideTips(False);
      S := Ed.PosFromLine(K);
      CodeTip.ShowLines(TextTipLines(Hint), Ed.ScreenTextRect(S, S), Ed);
    end;
    Exit;
  end;
  if Position < 0 then Exit;
  W := '';
  S := Position;
  E := Position;
  { while debugging: value of the expression under the mouse - the selection, else the designator
    the word or the '^' under it ends (P^.Field, Items[I].Name, P^; TFoo(Sender).Caption: the
    tip's evaluation makes no calls, so parentheses are taken too). A C++ file has no debugger
    values yet: the word is only what the symbol insight tells about }
  if IsPascal then
  begin
    if not Ed.IsCommentOrString(Position) then W := Ed.DesignatorAt(Position, True, S, E);
  end
  else if not Ed.IsCommentOrString(Position) then W := Ed.WordAt(Position, S, E);
  if IsPascal and (W <> '') then
  begin
    if (Ed.SelEnd > Ed.SelStart) and (Position >= Ed.SelStart) and (Position <= Ed.SelEnd) then
      W := Ed.SelText;
    { Code Insight: Tooltip expression evaluation. The debugger reads and writes ANSI (the IDE's
      text); the tip shows the IDE's text too }
    Expr := EditorToAnsi(W, Encoding);
    { the value shown for this text already stays, with the items opened in it }
    if (ValueTip <> nil) and ValueTip.TipShown and (ValueTip.Source = Ed) and (ValueTip.Expr = Expr) then Exit;
    if EditorOptions.TooltipEval and (ValueTip <> nil) and IDE.EvaluateForTip(Expr, V) then
    begin
      HideTips(False);
      ValueTip.ShowValue(V, Ed.ScreenTextRect(S, E), Ed.ScreenTextRect(S, S), Ed,
        IDE.ChildrenForTip);
      Exit;
    end;
  end;
  { a value shown stays while the pointer is on it or on its text, also when it rests on the way
    between them - it goes by itself once the pointer has left them (TSdValueTip) }
  if (ValueTip <> nil) and ValueTip.TipShown and (ValueTip.Source = Ed) then Exit;
  HideTips(False);
  if CodeTip = nil then Exit;
  { Tooltip symbol insight: an expert's code insight manager for the file (the Open Tools API)
    shows its own hint }
  if EditorOptions.TooltipDecl and IDE.CIInvoke(Self, #3, Position) then Exit;
  { Error Insight: the message of the error under the pointer, at the error }
  Lines := nil;
  K := -1;
  if EditorOptions.ErrorInsight then K := Ed.ErrorAt(Position, ES, EE);
  if (K >= 0) and (K < FErrorCount) then
  begin
    Lines := ErrorTipLines([EditorToAnsi(FErrors[K].Msg, Encoding)]);
    S := ES;
  end
  else
  begin
    { ... or of the warning under it, or of the hint of the faded code under it }
    if IsCppInsight then
    begin
      K := Ed.WarningAt(Position, ES, EE);
      if (K >= 0) and (K < FWarningCount) then
      begin
        Lines := HintTipLines([EditorToAnsi(FWarnings[K].Msg, Encoding)]);
        S := ES;
      end;
    end
    else
    begin
      if FInspect <> nil then K := Ed.WarningAt(Position, ES, EE) else K := -1;
      if (K >= 0) and (K < FInspect.Count) then
      begin
        Lines := HintTipLines([EditorToAnsi(FInspect.Warnings[K].Msg, Encoding)]);
        S := ES;
      end;
    end;
    if Lines = nil then
    begin
      { ... or of the misspelled word under it }
      if FSpellCount > 0 then K := Ed.SpellingAt(Position, ES, EE) else K := -1;
      if (K >= 0) and (K < FSpellCount) then
      begin
        Lines := HintTipLines([EditorToAnsi(FSpell[K].Msg, Encoding)]);
        S := ES;
      end
      else if FUnused <> nil then
      begin
        K := Ed.UnusedAt(Position);
        if (K >= 0) and (K < FUnused.Count) then Lines := HintTipLines([EditorToAnsi(FUnused.Hints[K].Msg, Encoding)]);
      end;
    end;
  end;
  { ... and D6 Studio's own symbol insight: the declaration and its place (below the error's) }
  if EditorOptions.TooltipDecl and (W <> '') and (IDE.CodeInsight <> nil) and
    IDE.CodeInsight.GetHintDoc(HoverFile, HoverText, Position, Hint, Doc, EditorOptions.DocComments) and (Hint <> '') then
    AppendTipLines(Lines, DeclTipLines(EditorToAnsi(Hint, Encoding), EditorToAnsi(DocCommentText(Doc), Encoding)));
  if Lines <> nil then CodeTip.ShowLines(Lines, Ed.ScreenTextRect(S, S), Ed);
end;

{ the mouse moved, or a key was pressed: the code tip goes. The value tip stays while the pointer is
  on it or on its text (it watches that itself) and goes with a key (EditorKeyDown) }
procedure TEditorPage.EditorDwellEnd(Sender: TObject);
begin
  HideTips(False);
end;

procedure TEditorPage.HideTips(Value: Boolean);
begin
  { the tips of the code's editor and, in a C++Builder build, of the header shown in its slot }
  if (CodeTip <> nil) and CodeTip.TipShown and (CodeTip.Source = FEditor) then CodeTip.HideTip;
{$IFDEF RAD6}
  if (CodeTip <> nil) and CodeTip.TipShown and (CodeTip.Source = FHeaderEditor) then CodeTip.HideTip;
{$ENDIF}
  if Value and (ValueTip <> nil) and ValueTip.TipShown and (ValueTip.Source = FEditor) then ValueTip.HideTip;
{$IFDEF RAD6}
  if Value and (ValueTip <> nil) and ValueTip.TipShown and (ValueTip.Source = FHeaderEditor) then ValueTip.HideTip;
{$ENDIF}
end;

procedure TEditorPage.EditorFocusChange(Sender: TObject);
begin
  if not EditorOf(Sender).Focused then CloseCodePopups;
end;

procedure TEditorPage.EditorMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbRight) and (IDE <> nil) then
    IDE.EditorContextMenu(Self, EditorOf(Sender).ClientToScreen(Point(X, Y)));
end;

{ ---------------------------------------------------------------- the page's views }

constructor TPageView.Create(APage: TEditorPage);
begin
  inherited Create;
  FPage := APage;
end;

function TPageView.IsShown: Boolean;
begin
  Result := FPage.FViews[FPage.FView] = Self;
end;

function TPageView.Kind: TPageViewKind;
var
  K: TPageViewKind;
begin
  Result := pvCode;
  for K := Low(TPageViewKind) to High(TPageViewKind) do
    if FPage.FViews[K] = Self then Result := K;
end;

{ shown, made again from the page's text as it is now - or the code in its place when the file no
  longer has it }
procedure TPageView.Refresh;
begin
  if not IsShown then Exit;
  if Available then FPage.ShowPageView(Kind, False) else FPage.ShowPageView(pvCode, False);
end;

function TPageView.Enter: TPageViewEntry;
begin
  Result := veShow;
end;

procedure TPageView.Activate(TakeFocus, Active: Boolean);
var
  F: TWinControl;
begin
  F := FocusControl;
  if TakeFocus and Active and (F <> nil) and F.CanFocus then F.SetFocus;
end;

procedure TPageView.Shown;
begin
end;

function TPageView.FocusControl: TWinControl;
begin
  Result := nil;
end;

function TPageView.ZoomView: ISdZoomView;
begin
  Result := SdZoom.EditorZoom;
end;

procedure TPageView.ArrangeBar;
begin
  FPage.FPageBar.Arrange([IDE.ZoomBar], nil);
end;

function TPageView.SecondBar: TControl;
begin
  Result := nil;
end;

procedure TPageView.TextReplaced(FromDisk: Boolean);
begin
  if IsShown and not Available then FPage.ShowPageView(pvCode, False);
end;

procedure TPageView.Renamed;
begin
  if IsShown and not Available then FPage.ShowPageView(pvCode);
end;

procedure TPageView.OptionsChanged;
begin
  if IsShown and not Available then FPage.ShowPageView(pvCode, False);
end;

{ the code: the editor over the page's slot, the navigation boxes over a Pascal file's code }

function TCodePageView.Tab: string;
begin
  { a C++Builder source's tab names its file (Unit1.cpp), as C++Builder does }
  if FPage.IsCpp then Result := ExtractFileName(FPage.FFileName)
  else Result := CodeTab;
end;

function TCodePageView.Available: Boolean;
begin
  Result := True;
end;

function TCodePageView.Control: TControl;
begin
  Result := FPage.FCodeArea;
end;

{ the editor takes the keyboard whenever the page's form is active }
procedure TCodePageView.Activate(TakeFocus, Active: Boolean);
begin
  { the code's slot: the source, not a header that was shown before }
  if FPage.FSlot.Edit <> FPage.FEditor then FPage.FSlot.Edit := FPage.FEditor;
  if FPage.FEditor.CanFocus and Active then FPage.FEditor.SetFocus;
end;

procedure TCodePageView.ArrangeBar;
var
  Nav: TWinControl;
begin
  if FPage.NavigationWanted then Nav := IDE.NavigationBar
  else if FPage.IsSql then Nav := IDE.SqlBar
  else Nav := nil;
  FPage.FPageBar.Arrange([IDE.ZoomBar, IDE.UndoBar, IDE.CodeBar, Nav, IDE.MinimapBar], Nav);
end;

{ a C++Builder source's header: the file name under the tab, the editor in its own slot }

function THeaderPageView.Tab: string;
begin
  Result := ExtractFileName(FPage.HeaderFile);
  if Result = '' then Result := 'Header';
end;

function THeaderPageView.Available: Boolean;
begin
  Result := FPage.IsCpp and FileExistsU(FPage.HeaderFile);
end;

function THeaderPageView.Control: TControl;
begin
  { the header shows in the code's slot, under the same area }
  Result := FPage.FCodeArea;
end;

procedure THeaderPageView.Activate(TakeFocus, Active: Boolean);
begin
  FPage.EnsureHeaderLoaded;
  if FPage.FHeaderLoaded then FPage.FSlot.Edit := FPage.FHeaderEditor;
  if FPage.FHeaderEditor.CanFocus and Active then FPage.FHeaderEditor.SetFocus;
end;

procedure THeaderPageView.TextReplaced(FromDisk: Boolean);
begin
  if FromDisk then FPage.ResetHeader;
end;

procedure THeaderPageView.Renamed;
begin
  FPage.ResetHeader;
end;

procedure THeaderPageView.OptionsChanged;
begin
  if not Available then
  begin
    if IsShown then FPage.ShowPageView(pvCode, False);
    Exit;
  end;
  if FPage.FHeaderLoaded then FPage.FHeaderEditor.ApplyOptions;
end;

{ ---------------------------------------------------------------- the header }

function TEditorPage.GetHeaderFile: string;
begin
  Result := ChangeFileExt(FFileName, '.h');
end;

function TEditorPage.GetHeaderView: Boolean;
begin
  Result := FView = pvHeader;
end;

procedure TEditorPage.EnsureHeaderLoaded;
var
  H: string;
begin
  if FHeaderLoaded then Exit;
  H := HeaderFile;
  if not FileExistsU(H) then Exit;
  FHeaderEditor.SetLanguageFromFile(H);
  FHeaderEditor.ApplyOptions;
{$IFDEF RAD6}
  LoadCppSource(FHeaderEditor, H);
{$ELSE}
  FHeaderEditor.LoadFromFile(H);
{$ENDIF}
  FHeaderLoaded := True;
  FHeaderStamp := FileStampU(H);
  FHeaderEditor.Sci(SCI_SETSAVEPOINT);
  { the breakpoints of the header into its markers: they could not be shown before it was read }
  if IDE <> nil then IDE.RefreshBreakMarkers(Self);
end;

procedure TEditorPage.ResetHeader;
begin
  if FHeaderEditor = nil then Exit;
  FHeaderLoaded := False;
  FHeaderEditor.LoadFromString('');
  { the slot was showing it: the source comes back }
  if FView = pvHeader then
  begin
    FSlot.Edit := FEditor;
    ShowPageView(pvCode, False);
  end;
end;

function TEditorPage.HeaderText: string;
begin
  if FHeaderLoaded then Result := FHeaderEditor.GetText else Result := '';
end;

procedure TEditorPage.SetHeaderText(const S: string);
begin
  EnsureHeaderLoaded;
  if not FHeaderLoaded then Exit;
  if FHeaderEditor.GetText <> S then
  begin
    FHeaderEditor.SetText(S);
    if IDE <> nil then IDE.PageChanged(Self);
  end;
end;

procedure TEditorPage.HealCppHeader(Dirs: TStrings);
var
  S, N, Raw, Data: string;
  E: TSdEncoding;
  Lost: Boolean;
  FS: TFileStream;
begin
  if not IsCpp then Exit;
  { the tab's text: it is the build's when it is open }
  if FHeaderLoaded then
  begin
    S := FHeaderEditor.GetText;
    N := CppFixIncludes(S, Dirs);
    if N <> S then
    begin
      FHeaderEditor.SetText(N);
      SaveHeader;
    end;
    Exit;
  end;
  if not FileExistsU(HeaderFile) then Exit;
  Raw := ReadFileU(HeaderFile);
  E := FileEncoding(HeaderFile, Raw);
  S := DecodeFile(Raw, E, False);
  N := CppFixIncludes(S, Dirs);
  if N = S then Exit;
  Data := EncodeFile(N, E, Lost);
  FS := TFileStream.Create(HeaderFile, fmCreate);
  try
    if Data <> '' then FS.WriteBuffer(Data[1], Length(Data));
  finally
    FS.Free;
  end;
end;

function TEditorPage.HeaderModified: Boolean;
begin
  Result := FHeaderLoaded and FHeaderEditor.Modified;
end;

procedure TEditorPage.SaveHeader;
var
  Bytes: string;
begin
  if not HeaderModified then Exit;
  if FFileSystem <> '' then Exit;
  HistoryBeforeWrite(HeaderFile, FHeaderEditor.Encoding);
  Bytes := FHeaderEditor.SaveToFile(HeaderFile);
  HistoryWritten(HeaderFile, Bytes, FHeaderEditor.Encoding, hkSaved);
  FHeaderEditor.SaveDone;
  FHeaderStamp := FileStampU(HeaderFile);
  FHeaderEditor.Sci(SCI_SETSAVEPOINT);
end;

{ the header read again from disk, another program having written it: its tab may be showing, the
  source keeps its text (and its changes, if the source was not the file reloaded) }
procedure TEditorPage.ReloadHeader;
var
  H: string;
begin
  if not FHeaderLoaded then Exit;
  H := HeaderFile;
  if not FileExistsU(H) then Exit;
  LoadCppSource(FHeaderEditor, H);
  FHeaderStamp := FileStampU(H);
  FHeaderEditor.Sci(SCI_SETSAVEPOINT);
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.ClearFileChanged;
begin
  FChangedFile := '';
  FChangedHeader := False;
end;

function TEditorPage.ChangedFileModified: Boolean;
begin
  if FChangedHeader then Result := HeaderModified
  else Result := Modified;
end;

procedure TEditorPage.HeaderEditorModified(Sender: TObject; ModType, Position, Len, LinesAdded: Integer);
begin
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.HeaderEditorSavePoint(Sender: TObject);
begin
  if IDE <> nil then IDE.PageChanged(Self);
end;

procedure TEditorPage.HeaderEditorUpdateUI(Sender: TObject; Updated: Integer);
begin
  { the header's text changed (a key deleted, a paste): the list there follows it, as the code's }
  if (Updated and (SC_UPDATE_SELECTION or SC_UPDATE_CONTENT)) <> 0 then
  begin
    HideTips(True);
    CompletionTextChanged;
    if IDE <> nil then IDE.CIChanged(Self);
  end;
  if (Updated and (SC_UPDATE_V_SCROLL or SC_UPDATE_H_SCROLL)) <> 0 then
    CloseCodePopups;
  if IDE <> nil then IDE.PageChanged(Self);
end;

{ the form designer of a unit with a form; the form shown as text on another page is shown there }

function TDesignPageView.Tab: string;
begin
  Result := DesignTab;
end;

function TDesignPageView.Available: Boolean;
begin
  Result := FPage.FHasForm;
end;

function TDesignPageView.Control: TControl;
begin
  Result := FPage.DesignPanel;
end;

function TDesignPageView.Enter: TPageViewEntry;
begin
  if FPage.FFormTextPage <> nil then
  begin
    if IDE <> nil then IDE.ShowPage(FPage.FFormTextPage);
    Result := veStay;
  end
  else if not FPage.EnsureDesigner then
    Result := veCode
  else
  begin
    FPage.FollowAncestors;
    Result := veShow;
  end;
end;

procedure TDesignPageView.Activate(TakeFocus, Active: Boolean);
begin
  if FPage.FDesigner = nil then Exit;
  FPage.FDesigner.UpdateProgramIcon;
  FPage.FDesigner.UpdateHelpers;
  if TakeFocus then FPage.FDesigner.FocusSurface;
end;

function TDesignPageView.ZoomView: ISdZoomView;
begin
  Result := FPage.FDesigner;
end;

procedure TDesignPageView.ArrangeBar;
begin
  FPage.FPageBar.Arrange([IDE.ZoomBar, IDE.UndoBar, IDE.DesignerBar], nil);
end;

{ the components of a palette category to drop on the form (SdPaletteBar) }
function TDesignPageView.SecondBar: TControl;
begin
  Result := IDE.PaletteBar;
end;

{ the Diagram tab: the unit's classes - in Units mode the units' uses -, made again from the texts
  whenever it is shown }

destructor TDiagramPageView.Destroy;
begin
  FreeAndNil(FDiagram);
  inherited Destroy;
end;

function TDiagramPageView.Tab: string;
begin
  Result := DiagramTab;
end;

function TDiagramPageView.Available: Boolean;
begin
  Result := FPage.CanDiagram;
end;

function TDiagramPageView.Control: TControl;
begin
  Result := FDiagram;
end;

function TDiagramPageView.Enter: TPageViewEntry;
var
  Root: TCIStructNode;
  Graph: TUnitGraph;
  Focus: TUnitNode;
  Keep: Boolean;
begin
  if FDiagram = nil then
  begin
    FDiagram := TSdDiagramView.Create(FPage);
    FDiagram.Visible := False;
    FDiagram.Parent := FPage.FViewFrame;
    FDiagram.Align := alClient;
    FDiagram.OnGoto := FPage.DiagramGoto;
    if IDE <> nil then IDE.DiagramViewMade(FDiagram);
  end;
  Keep := FWasShown and (FShownUnits = FUnits);
  if FUnits then
  begin
    Graph := nil;
    Focus := nil;
    if IDE <> nil then Graph := IDE.UnitGraph(FPage.FFileName, Focus);
    FDiagram.ShowUnits(Graph, Focus, (IDE = nil) or IDE.DiagramForeignUnits, Keep);
  end
  else
  begin
    { the classes of the text as it is now - it may have changed since the tab was last shown }
    Root := nil;
    if (IDE <> nil) and (IDE.CodeInsight <> nil) then Root := IDE.CodeInsight.GetStructure(FPage.FFileName, FPage.GetSource);
    try
      FDiagram.ShowStructure(Root, FPage.UnitName, Keep);
    finally
      Root.Free;
    end;
  end;
  FWasShown := True;
  FShownUnits := FUnits;
  Result := veShow;
end;

function TDiagramPageView.FocusControl: TWinControl;
begin
  Result := FDiagram;
end;

function TDiagramPageView.ZoomView: ISdZoomView;
begin
  Result := FDiagram;
end;

procedure TDiagramPageView.ArrangeBar;
begin
  FPage.FPageBar.Arrange([IDE.ZoomBar, IDE.DiagramBar], nil);
end;

procedure TDiagramPageView.TextReplaced(FromDisk: Boolean);
begin
  Refresh;
end;

{ the Preview tab of a Markdown file: the editor's text read again only when it changed (or the file
  was read again or moved) }

constructor TPreviewPageView.Create(APage: TEditorPage);
begin
  inherited Create(APage);
  FVersion := -1;
end;

destructor TPreviewPageView.Destroy;
begin
  FreeAndNil(FPreview);
  inherited Destroy;
end;

function TPreviewPageView.Tab: string;
begin
  Result := PreviewTab;
end;

function TPreviewPageView.Available: Boolean;
begin
  Result := FPage.CanPreview;
end;

function TPreviewPageView.Control: TControl;
begin
  Result := FPreview;
end;

function TPreviewPageView.Enter: TPageViewEntry;
begin
  if FPreview = nil then
  begin
    FPreview := TSdRichView.Create(FPage);
    FPreview.Visible := False;
    FPreview.Parent := FPage.FViewFrame;
    FPreview.Align := alClient;
    FPreview.OnLink := FPage.PreviewLink;
    if IDE <> nil then IDE.PreviewViewMade(FPreview);
  end;
  if (FPreview.Document = nil) or (FVersion <> FPage.FTextVersion) or
    (FPreview.BaseFolder <> ExtractFilePath(FPage.FFileName)) then
  begin
    FPreview.BaseFolder := ExtractFilePath(FPage.FFileName);
    FPreview.SetDocument(ParseMarkdown(EditorToWide(FPage.GetSource, FPage.Encoding)), FWasShown);
    FVersion := FPage.FTextVersion;
  end;
  FWasShown := True;
  Result := veShow;
end;

function TPreviewPageView.FocusControl: TWinControl;
begin
  Result := FPreview;
end;

function TPreviewPageView.ZoomView: ISdZoomView;
begin
  Result := FPreview;
end;

procedure TPreviewPageView.TextReplaced(FromDisk: Boolean);
begin
  FVersion := -1;
  Refresh;
end;

{ its pictures and links from the new folder }
procedure TPreviewPageView.Renamed;
begin
  Refresh;
end;

{ its code takes the editor's font and colours }
procedure TPreviewPageView.OptionsChanged;
begin
  if FPreview <> nil then FPreview.OptionsChanged;
  inherited OptionsChanged;
end;

{ the History tab: the file's versions against its text now }

destructor THistoryPageView.Destroy;
begin
  { the view first: it must ask its host nothing then }
  FreeAndNil(FHistory);
  FHost.Free;
  inherited Destroy;
end;

function THistoryPageView.Tab: string;
begin
  Result := HistoryTab;
end;

function THistoryPageView.Available: Boolean;
begin
  Result := FPage.CanHistory;
end;

function THistoryPageView.Control: TControl;
begin
  Result := FHistory;
end;

function THistoryPageView.Enter: TPageViewEntry;
begin
  if FHistory = nil then
  begin
    FHost := TPageHistoryHost.Create;
    FHost.FPage := FPage;
    FHistory := TSdHistoryView.Create(FPage);
    FHistory.Visible := False;
    FHistory.Host := FHost;
    FHistory.Parent := FPage.FViewFrame;
    FHistory.Align := alClient;
    if IDE <> nil then IDE.HistoryViewMade(FHistory);
  end;
  Result := veShow;
end;

{ the versions and the text now as they are (both may have changed since it was last shown) }
procedure THistoryPageView.Shown;
begin
  FHistory.Shown;
end;

function THistoryPageView.FocusControl: TWinControl;
begin
  Result := FHistory.Timeline;
end;

procedure THistoryPageView.ArrangeBar;
begin
  FPage.FPageBar.Arrange([IDE.ZoomBar, IDE.HistoryBar, FHistory.FilterBar], FHistory.FilterBar);
end;

procedure THistoryPageView.TextReplaced(FromDisk: Boolean);
begin
  if not IsShown then Exit;
  if not Available then FPage.ShowPageView(pvCode, False)
  else if FromDisk then FHistory.HistoryChanged;
end;

{ the versions of the file of the new name }
procedure THistoryPageView.Renamed;
begin
  if IsShown then FHistory.HistoryChanged;
end;

{ its windows take the options; the tab goes when the files' history is no longer kept }
procedure THistoryPageView.OptionsChanged;
begin
  if FHistory <> nil then FHistory.OptionsChanged;
  inherited OptionsChanged;
end;
initialization
  HistoryTextOf := HistoryText;
  DeclPages := TList.Create;
finalization
  FreeAndNil(DeclPages);
end.





