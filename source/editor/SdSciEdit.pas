{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdSciEdit;

{ D6 Studio - VCL wrapper around the Scintilla editing component (Scintilla.dll + Lexilla.dll).
  The control subclasses the "Scintilla" window class, so the VCL control handle IS the
  Scintilla window and all messages flow through the normal VCL WndProc.

  Appearance: every colour is the editor theme's (Editor Options |
  Color, SdEditorThemes). Pascal sources and form text are highlighted; other files are plain
  text, unless an expert's highlighter styles them. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Menus, SdSciDefs, SdSciLexDefs,
  SdEncoding, SdFileNames, SdEditorThemes, SdEditorOptions, SdKeymaps, SdSciScroll, SdSciMinimap,
  SdSciSticky, SdHints, SdPasBlocks, SdUI, SdSpell;

const
  WM_SCITRIMUNDO = WM_USER + 401;    // Editor Options | Undo limit: the history is trimmed after the edit
  WM_SCIINSETDISMISS = WM_USER + 402;  // a control laid into the text is dismissed after the notification
  { margins }
  MARGIN_NUMBERS = 0;
  MARGIN_SYMBOLS = 1;
  MARGIN_HISTORY = 2;
  MARGIN_FOLD = 3;
  MARGIN_HEAT = 4;           // a strip the window paints (PaintMargins): the profile's heat (ShowHeat), a coverage (ShowCoverage)
  HeatMarginWidth = 5;
  { symbol markers (higher numbers are drawn on top) }
  MK_BOOKMARK0 = 0;          // 0..9
  MK_OVERRIDE = 10;          // a method that overrides an ancestor's or is overridden (TEditorPage.ShowOverrideMarks)
  MK_BREAK_INVALID = 11;
  MK_BREAK_DISABLED = 12;
  MK_BREAK = 13;
  MK_QUICKFIX = 14;          // the light bulb of quick fixes, on the caret's line (TEditorPage.UpdateQuickFixMark)
  MK_EXEC = 15;
  MK_SYMBOL_MASK = $0000FFFF;
  { line background markers (the highest one present wins) }
  MK_BREAK_INVALID_LINE = 16;
  MK_BREAK_DISABLED_LINE = 17;
  MK_BREAK_LINE = 18;
  MK_ERROR_LINE = 19;
  MK_EXEC_LINE = 20;
  MK_LINE_MASK = (1 shl 16) or (1 shl 17) or (1 shl 18) or (1 shl 19) or (1 shl 20);
  { indicators. Of those that colour the text (INDIC_TEXTFORE) the one with the higher number wins:
    the names by kind lie below the unused code, the link, the line colours and the find matches }
  IND_NAMES = 0;             // 0 .. 8: the names by kind, Type .. Unit (ShowNameKinds); Pascal's lexer uses none.
                             // They also keep where the names' styles (STYLE_NAMES) go while the text changes
  IND_LINK = 9;
  IND_FIND = 10;
  IND_ERROR = 11;
  IND_UNUSED = 12;           // code nothing uses, faded (ShowUnused; Unused code of the Color page)
  IND_LINKTEXT = 13;         // blue text of the Ctrl+hover link (IND_LINK is its underline)
  IND_WARNING = 14;          // Error Insight's warnings, the code inspections (ShowWarnings): a wavy line
  IND_SPELL = 15;            // the misspelled words (ShowSpelling): a wavy line
                             // 16: free
  IND_LINEFORE = 17;         // the text colour of a marked line - the execution point's, a breakpoint's, the
                             // error line's (Color page): the colour its value (SC_INDICFLAG_VALUEFORE)
  IND_BLOCK = 18;           // the block kept by Persistent blocks (WordStar's Ctrl+K B / K)
  IND_IDENT = 19;            // the places of the symbol at the caret (Identifier matching)
  IND_IDENTDECL = 20;        // ... its declarations
  IND_BLOCKMATCH = 21;       // the words of the block at the caret: begin ... end (Begin/end matching)
  IND_BRACE = 22;            // the bracket at the caret and its partner
  IND_BRACEBAD = 23;         // ... a bracket without partner
  IND_RAINBOW = 24;          // 24 .. 26: the brackets by their depth (Rainbow brackets)
                             // 27: free
  IND_AUTOCLOSE = 28;        // hidden: a closing character put in by Auto-close pairs
  IND_FINDTEXT = 29;         // the text colour of the find matches (Search match: IND_FIND is its ground)
  IND_OCCURRENCE = 30;       // the selected word's other places (Word occurrences)
  IND_SYNC = 31;             // Sync Edit: the places of the names it links, the value a name's number + 1
  { a comparison of two texts (DiffView, the History tab): the grounds of its lines, the first line
    of a change (no mark: where Previous / Next Change go), the changed words - numbers a comparison
    shows no bookmark, breakpoint or name by kind with }
  MK_DIFF_REMOVED = 0;
  MK_DIFF_ADDED = 1;
  MK_DIFF_FILLER = 2;        // side by side: no line here, the other side has lines
  MK_DIFF_FOLD = 3;          // unchanged lines folded away: its note at the line's end says how many
  MK_DIFF_CHANGE = 4;
  IND_DIFF_REMOVED = 0;
  IND_DIFF_ADDED = 1;
  { ... the styles of its margin text (SetDiffMargin: a style per character) and of a fold's note,
    above every lexer's }
  STYLE_DIFF_NUMBERS = 200;
  STYLE_DIFF_REMOVED = 201;  // a removed line's numbers, on its ground
  STYLE_DIFF_ADDED = 202;
  STYLE_DIFF_REMOVED_SIGN = 203;   // ... its sign
  STYLE_DIFF_ADDED_SIGN = 204;
  STYLE_DIFF_NOTE = 205;
  { the caret line's number in the line numbers' margin of every 5th line (UpdateLineMarks): the
    plain text's colour on the gutter's ground }
  STYLE_CARET_NUMBER = 206;
  { Code Lens: the lines above declarations and the notes at their lines' ends (ShowLenses) }
  STYLE_CODE_LENS = 207;
  { the parameter names before a call's arguments (ShowParamNames): texts inside the lines, D6 Studio's own
    messages of the Scintilla.dll it ships (inline hints; a stock one answers SCI_INLINEHINTSUPPORTED with 0) }
  STYLE_PARAM_NAMES = 208;
  { the profile's share of a line's samples at its end (ShowHeat): the Profiler heat colour }
  STYLE_PROFILE_HEAT = 209;
  SCI_INLINEHINTADD = 2990;          // wParam: the position the text goes before, lParam: the text
  SCI_INLINEHINTCLEARRANGE = 2991;   // wParam .. lParam (excluded)
  SCI_INLINEHINTCLEARALL = 2992;
  SCI_SETINLINEHINTSTYLE = 2993;     // the view's style of them (0: not shown)
  SCI_INLINEHINTSUPPORTED = 2994;    // 1: inline hints; 2: ghost texts too
  SCI_GHOSTADD = 2995;               // wParam: the position the text goes before (the caret before it), lParam: the text
  SCI_GHOSTCLEARALL = 2996;
  SCI_SETGHOSTSTYLE = 2997;          // the view's style of them (0: not shown)
  { the styles of the names by kind, Type .. Unit (ShowNameKinds): their kinds' colours and font
    styles; above every lexer's and a comparison's. StyleAt gives them as SCE_PAS_IDENTIFIER }
  STYLE_NAMES = 210;
  { Highlighting | Flow control: Exit, Break, Continue, Halt, Abort (identifiers for the lexer),
    raise and goto (reserved words); Custom identifiers: the user's list. Their elements' colours and
    font styles, above the names' (OwnWordStyle); StyleAt gives the lexer's style }
  STYLE_FLOW_WORD = 220;
  STYLE_FLOW_IDENT = 221;
  STYLE_CUSTOM = 222;
  { the values of the variables at the ends of the lines while the program is stopped (ShowLineValues): the Inline
    values colour, the Changed inline values colour on a line where a value changed since the last stop }
  STYLE_LINE_VALUES = 223;
  STYLE_LINE_VALUES_CHANGED = 224;
  { ... on a line with a band (LineBands: the execution point, an error line, a breakpoint) in the band's text colour,
    a changed one bold: STYLE_LINE_VALUES_BAND + 2 * band (+ 1 changed) }
  STYLE_LINE_VALUES_BAND = 225;
  { an inline completion's ghost text (ShowGhost): the text's font in the Code lens colour; after the bands' styles
    (STYLE_LINE_VALUES_BAND + 2 * band + 1) }
  STYLE_GHOST = 240;
  RainbowColours = 3;
  SampleScrollBar = -2;      // TSciSampleClickEvent's Margin of a scroll bar
  SampleLens = -3;           // ... of a lens (its line: the lens's)
  SampleValues = -4;         // ... of the values at a line's end (its line)
  HeatLevels = 4;            // the profile's heat of a line, 1 .. HeatLevels (ShowHeat)

type
  { a match of a search (TSciEdit.FindMatches): its place in the text as it was, its replacement }
  TSciMatch = class
  public
    Start, Len: Integer;
    Text: string;
  end;

  PSCNotification = ^TSCNotification;
  TSCNotification = record
    hwndFrom: HWND;
    idFrom: Cardinal;
    code: Cardinal;
    position: Integer;
    ch: Integer;
    modifiers: Integer;
    modificationType: Integer;
    text: PAnsiChar;
    length: Integer;
    linesAdded: Integer;
    message: Integer;
    wParam: Cardinal;
    lParam: Integer;
    line: Integer;
    foldLevelNow: Integer;
    foldLevelPrev: Integer;
    margin: Integer;
    listType: Integer;
    x: Integer;
    y: Integer;
    token: Integer;
    annotationLinesAdded: Integer;
    updated: Integer;
    listCompletionMethod: Integer;
    characterSource: Integer;
  end;

  TSciDirectFunc = function(Ptr: Pointer; Msg: Cardinal; W: Cardinal; L: Integer): Integer; cdecl;

  { slNone: plain text (a file no language claims); slExpert: the lines are styled by an
    expert's highlighter of the file's source file type - Delphi 6's Open Tools API has that,
    Delphi 6's does not, so this build never produces it (the member stays so that the other
    members keep their values); the others a lexer of Lexilla's (SciLanguages in the
    implementation: the lexer, the extensions, the words, the line comment). Code insight, the
    block structure and smart indent are Pascal's only; the others are highlighted and folded. }
  TSciLanguage = (slNone, slPascal, slDfm, slExpert, slCpp, slCSharp, slResource, slIdl, slXml,
    slHtml, slIni, slSql, slBatch, slMake, slMarkdown);

  { a syntax highlighter of the Open Tools API: one line at a time - its bytes without the line
    break, at most 1024 of them -, and the class the line before it ended in (0 for the first
    line). Tokenize gives each byte a code: ToolsAPI's atWhiteSpace .. atScripts, the elements of
    the Color page; LineClass the class the line ends in. Neither raises. (Delphi 6's Open Tools
    API has no highlighter service, so this build has no expert highlighters: the editor styles
    through Lexilla's lexers.) }
  TSciTokenizer = class
  public
    procedure Tokenize(StartClass: Byte; Line: PChar; Len: Word; Codes: PByte); virtual; abstract;
    function LineClass(StartClass: Byte; Line: PChar; Len: Word): Byte; virtual; abstract;
  end;

  TSciCharEvent = procedure(Sender: TObject; Ch: Integer) of object;
  TSciMarginClickEvent = procedure(Sender: TObject; Margin, Line: Integer; Shift: TShiftState) of object;
  TSciDwellEvent = procedure(Sender: TObject; Position, X, Y: Integer) of object;
  TSciModifiedEvent = procedure(Sender: TObject; ModType, Position, Len, LinesAdded: Integer) of object;
  { a command of the key mapping that is not the editor's (bookmarks, the IDE's menu commands) }
  TSciCommandEvent = procedure(Sender: TObject; Cmd: TEdCmd; Arg: Integer) of object;
  TSciUpdateUIEvent = procedure(Sender: TObject; Updated: Integer) of object;
  TSciPosEvent = procedure(Sender: TObject; Position: Integer) of object;
  { a lens clicked: the line it belongs to (AtEnd: its note at the line's end, else the line below
    it), where (client) }
  TSciLensEvent = procedure(Sender: TObject; Line: Integer; AtEnd: Boolean; X, Y: Integer) of object;
  { a press of the mouse on a sample (TSciEdit.Sample): Pos the character under it (-1: none),
    Line the line, Margin the margin (MARGIN_NUMBERS ...; -1 the text, SampleScrollBar a scroll
    bar) }
  TSciSampleClickEvent = procedure(Sender: TObject; Pos, Line, Margin: Integer) of object;
  { a name of the text (an identifier by the lexer's styles) and the element of its kind -
    eeType .. eeUnitName; any other element: no kind (Identifier's colour) }
  TSciName = record
    Start, Len: Integer;
    Element: TEditorElement;
  end;
  TSciNames = array of TSciName;
  { the folding commands: everything, the fold at the caret, and a Pascal text's folds of a kind -
    the routines, the types, the unit's sections, the top level, the nested routines, the regions }
  TSciFoldAction = (sfFoldAll, sfUnfoldAll, sfFold, sfUnfold, sfToggle, sfFoldMethods,
    sfFoldClasses, sfFoldSections, sfFoldUnit, sfFoldNested, sfFoldRegions);
  { Edit | Line | Surround With: begin ... end, try ... finally ... end, try ... except ... end }
  TSciSurround = (ssBeginEnd, ssTryFinally, ssTryExcept);

  { the kinds of the buffer's block, in the order of ToolsAPI's TOTABlockType (the Open Tools API
    converts with Ord) }
  TSciBlockMode = (sbInclusive, sbLine, sbColumn, sbNonInclusive);

  { the buffer's block as the Open Tools API sees it - Delphi 6's editor keeps one per buffer.
    sbInclusive, sbLine, sbNonInclusive: A and B are its ends (offsets, -1: none), in no order; an
    inclusive block takes the character at its larger end too, a line block the whole lines of its
    ends. sbColumn: Rows' Left / Top are its first corner, Right / Bottom its second (display
    columns and lines, 0-based, -1: none), in no order; the rectangle lies between the two
    columns, the larger one its edge (outside it, as in Scintilla's rectangular selection). }
  TSciBlock = record
    Mode: TSciBlockMode;
    A, B: Integer;
    Rows: TRect;
    Hidden: Boolean;
  end;

  { the main selection as the block calls left it: Scintilla's selection mode, the anchor and the
    caret (a rectangle's own) with their virtual space }
  TSciSelImage = record
    Mode, Anchor, Caret, AnchorV, CaretV: Integer;
  end;

  TSciLineArray = array of Integer;

  { an indentation guide of a Pascal block (TSciEdit.BuildGuides): at column Col, along the lines between Line, its
    opening word's, and LastLine, its closing word's; Word: its opening word in the block structure }
  TSciGuide = record
    Line, LastLine, Col, Word: Integer;
    Start, Stop: Integer;      // the offsets of its opening and closing words (MoveGuides)
  end;
  TSciGuides = array of TSciGuide;

  { the notes of lines - annotations' texts and styles - as they come, then in the order of the lines (Sort; notes of
    one line in the order they came: the last one is the line's) }
  TSciLineNotes = class
  private
    FOrder: array of Integer;
    function Compare(I, J: Integer): Integer;
    procedure Swap(I, J: Integer);
  public
    Lines, Styles: array of Integer;
    Texts: array of string;
    Count: Integer;
    procedure Add(Line: Integer; const Text: string; Style: Integer);
    procedure Sort;
  end;


  TSciWindow = class;
  TSciInset = class;

  { an editor's view while no window shows its document: the selections (Scintilla's serialized
    form), the first document line in view, the horizontal offset and scroll width, the folded
    lines (their fold headers) }
  TSciViewState = record
    Saved: Boolean;
    Sel: string;
    TopLine, XOffset, ScrollWidth: Integer;
    Folds: array of Integer;
  end;

  { The editor of a text: its Scintilla document, what D6 Studio keeps for it and every command on
    it. It has no window of its own: a TSciWindow shows it - its home window (a dialog's, a view's)
    or the one window of the file area, which shows the file of the page that is shown -, and
    while no window shows it, its document is worked on in a hidden window, the worker. Scintilla
    keeps the text, the undo history, the styles, the markers and the indicators per document,
    the view (the selections, the scrolling, the folded lines) per window: the view is saved when
    the document leaves a window and given back when it comes into one (TSciViewState). }
  TSciEdit = class(TComponent)
  private
    FWindow: TSciWindow;         // the window the document is in (nil: none)
    FHome: TSciWindow;           // its own window (Sci then makes that window); nil: the worker's
    FDoc: Integer;               // the Scintilla document (0: not made yet)
    FFresh: Boolean;             // ... made, Scintilla's settings of a document not applied yet
    FLexerPending: Boolean;      // the language changed while no window had the document
    FNameLexer: Pointer;         // the Pascal lexer's hook that keeps the names' styles (nil: none)
    FOptionsPending: Boolean;    // ... the options did (ApplyOptions)
    FView: TSciViewState;        // the view while no window has the document
    FModifiedCache: Boolean;     // Modified and ReadOnly while no window has the document (it
    FReadOnlyCache: Boolean;     // cannot change then)
    FText: string;               // the text as GetText read it last ...
    FTextValid: Boolean;         // ... and the document has not changed since
    FSavedText: string;          // the text at the save point (loaded or saved) ...
    FAtSaved: Boolean;           // ... and the document holds it again, though Scintilla's save
                                 // point is behind (typed back): Modified is False
    FDirectFn: TSciDirectFunc;   // the window's
    FDirectPtr: Pointer;
    FLanguage: TSciLanguage;
    FOnCharAdded: TSciCharEvent;
    FOnMarginClick: TSciMarginClickEvent;
    FOnDwellStart: TSciDwellEvent;
    FOnDwellEnd: TNotifyEvent;
    FOnModified: TSciModifiedEvent;
    FOnUpdateUI: TSciUpdateUIEvent;
    FOnSavePointChange: TNotifyEvent;
    FOnCtrlClick: TSciPosEvent;
    FOnLensClick: TSciLensEvent;
    FLensHover: Boolean;         // the mouse is over a lens (the link hand)
    FOnFocusChange: TNotifyEvent;
    FOnKeyDown, FOnKeyUp: TKeyEvent;
    FOnKeyPress: TKeyPressEvent;
    FOnMouseDown, FOnMouseUp: TMouseEvent;
    FOnDblClick: TNotifyEvent;
    FLinkStart, FLinkEnd: Integer;
    FHandCursor: Boolean;        // the last WM_SETCURSOR chose the link hand
    FLastOccurrenceWord: string;
    FEolMode: Integer;
    FHasTabs: Boolean;
    FEncoding: TSdEncoding;      // the file's encoding (SdEncoding): how the bytes are shown and written
    FLineForeDirty: Boolean;
    FLineMarks: Boolean;         // a line may carry a line marker (MK_LINE_MASK): edits repaint their text colour
    FNumFirst, FNumLast, FNumRows, FNumCaret, FNumCount: Integer;   // what UpdateLineMarks wrote the margin for (FNumFirst -1: nothing)
    FTypeFile: string;          // the file name its source file type comes from (Source Options)
    FFileType: TEditorFileType;
    FSwallowTab: Boolean;        // a smart tab was done: the WM_CHAR of the key goes
    FByFile: Boolean;            // the language follows the file (SetLanguageFromFile), not SetLanguage
    FTrimPending: Boolean;       // WM_SCITRIMUNDO is on its way
    FKeyPrefix: TShortCut;       // the first key of a chord of the key mapping (0: none)
    FBlockA, FBlockB: Integer;   // the block (Ctrl+K B / K; Persistent blocks keeps it): -1 none
    FBlockShown: Boolean;        // ... drawn (IND_BLOCK): Persistent blocks, not hidden (Ctrl+K H)
    FBlockMode: TSciBlockMode;   // ... its kind (the Open Tools API's; the block commands make sbNonInclusive)
    FBlockRows: TRect;           // ... a column block's corners (TSciBlock.Rows)
    FBlockHidden: Boolean;       // ... hidden (IOTAEditBlock.Visible; with Persistent blocks Ctrl+K H too)
    FBlockShownLeft: Boolean;    // ... FBlockShown as the block calls left it (Ctrl+K H changes it)
    FBlockPaint: Boolean;        // ... an edit moved it while drawn: drawn again at the next update
    FBlockSel: TSciSelImage;     // the main selection as the block calls left it (Caret -1: none yet)
    { the writes of the Open Tools API's undoable writers (WriterStep): the undo history's current
      action after the last one (-1: none), the caret then, the undo steps of the writes in a row that
      end there, and Delphi 6's step after them that takes back no text, not taken yet }
    FWriterCur: Integer;
    FWriterCaret: Integer;
    FWriterSteps: Integer;
    FWriterPending: Boolean;
    FOnCommand: TSciCommandEvent;
    FBlocks: TPasBlocks;         // the Pascal text's block structure (nil: none yet, or no Pascal)
    FBlocksStale: Boolean;       // ... the text changed since it was made
    FChangedAt: Cardinal;        // ... the tick of the text's last change (IdleWork: BlocksDelay after it)
    { Highlighting | Indentation guides of a Pascal text: its blocks' (BuildGuides), their lines kept in step with
      the text until the block structure is made again (MoveGuides); the opening word of the block at the caret,
      whose guide is highlighted (-1 none) }
    FGuides: TSciGuides;
    FGuideFocus: Integer;
    FGuideSought: Integer;       // GuideOf's word (GuideCompare)
    FGuidePos: Integer;          // a sample's highlighted guide: its block's place (HighlightGuide; -1 none)
    FFindText: string;           // Find matches: what the last search looked for ('' none)
    FFindCase, FFindWord, FFindRegExp, FFindStale: Boolean;
    FMarksDirty: Boolean;        // the scroll bar's markers are gathered again at its next paint
    FMarks: TSciScrollMarks;     // ... gathered: their Pos a document line
    FMarkCount: Integer;
    FSelHistory: array of TPoint; // Expand Selection: the selections before (X anchor, Y caret)
    FExpanded: TPoint;           // ... the selection it made last
    FCaretColumn: Integer;       // Add Caret Above / Below: the column of the first caret
    FAddedCaret: Integer;        // ... where it put the last one (-1 none)
    FSyncOn: Boolean;            // Sync Edit is on (IND_SYNC) ...
    FSyncGroup: Integer;         // ... the name whose places are selected (0-based)
    FSyncCount: Integer;         // ... the names it links
    FPendingOpen, FPendingClose: Char;   // Auto-close pairs: the partner of the character being typed
    FAutoCloseLine: Integer;     // ... the line of the partners put in (-1 none): forgotten when the caret leaves it
    FSwallowBack: Boolean;       // a Backspace took a pair: its WM_CHAR goes
    FOnZoom: TNotifyEvent;
    FSample: Boolean;            // a sample of the colours (Sample)
    FOnSampleClick: TSciSampleClickEvent;
    FOnViewApplied: TNotifyEvent;
    FDiffView: Boolean;          // a comparison of two texts (DiffView)
    FDiffMarginChars: Integer;   // ... the characters of its margin text
    FInset: TSciInset;           // the control laid into the text under one of its lines (nil: none)
    FHideAnnotations: Boolean;   // its window shows no annotation lines (HideAnnotations)
    { the notes at the lines' ends: Code Lens's (ShowLenses) and the values of a stop (ShowLineValues), one note a
      line - the values first (WriteLineNotes) }
    FLensEndLines: array of Integer;
    FLensEndTexts: array of string;
    FValueLines: array of Integer;
    FValueTexts: array of string;
    FValueChanged: array of Boolean;
    { the profile's heat (ShowHeat): its lines, their notes, their levels 1 .. HeatLevels }
    FHeatLines: array of Integer;
    FHeatTexts: array of string;
    FHeatLevels: array of Integer;
    { a test run's coverage (ShowCoverage): its lines with code, and whether each ran }
    FCoverLines: array of Integer;
    FCoverRun: array of Boolean;
    { the images of the lines in the symbol margin (ShowLineIcons): the lines, their images' indexes in IconList }
    FIconLines: array of Integer;
    FIconImages: array of Integer;
    { the lines given an annotation of a kind by SyncAnnotations (EndOfLine: at their ends), sorted, while they are
      known (FAnnoKnown) and have not moved since (FAnnoMoved: lines inserted or deleted) }
    FAnnoLines: array[Boolean] of TSciLineArray;
    FAnnoKnown, FAnnoMoved: array[Boolean] of Boolean;
    { Code Lens's notes on rows below their lines (ShowLenses) }
    FLensRowLines: array of Integer;
    FLensRowTexts: array of string;
    { an inline completion's ghost text (ShowGhost): its place and line (-1: none), its lines #10 apart }
    FGhostPos, FGhostLine: Integer;
    FGhostText: string;
    function GhostAtLineEnd: Boolean;
    procedure WriteNotes;
    function GhostPart(Rows: Boolean): string;
    procedure WriteLineNotes;
    procedure SyncAnnotations(EndOfLine: Boolean; Notes: TSciLineNotes; ForceLine: Integer);
    { the strip of MARGIN_HEAT: as wide as HeatMarginWidth while it shows heat or coverage, else none }
    procedure ApplyStripMargin;
    procedure MarginsChanged;
    { what the window paints after Scintilla, into DC (0: the window's own): PaintGuides over the text, PaintMargins
      over the margins }
    procedure PaintOver(DC: HDC);
    procedure PaintMargins(DC: HDC);
    procedure PaintGuides(DC: HDC);
    { PaintOver has something to draw: PaintGuides (GuidesShown), PaintMargins (MarginsPainted) }
    function PaintsOver: Boolean;
    function GuidesShown: Boolean;
    function MarginsPainted: Boolean;
    function LensEndText(Line: Integer): string;
    function LineValueIndex(Line: Integer): Integer;
    function LineRowAt(X, Y: Integer; out Line, Sub, Wraps: Integer): Boolean;
    function LineNoteLeft(Line: Integer; out Style: Integer): Integer;
    { where the part of line Line's note after Before (its parts before it, '' none) begins }
    function NotePartLeft(Line: Integer; const Before: array of string; out Style: Integer): Integer;
    function NoteWidth(Style: Integer; const S: string): Integer;
    function LineHeat(Line: Integer): string;
    function AnnotationOf(Msg: Cardinal; Line: Integer): string;
    { the control laid into the text, while it lies in the window that shows the editor: placed again /
      dismissed, as it lies in window W }
    procedure PlaceInset;
    procedure DismissInset(W: TSciWindow);
    { the window's side (TSciWindow): the document in a window and out of it }
    function Attach: Boolean;
    procedure Attached;
    procedure Detached(KeepView: Boolean);
    procedure SaveView;
    procedure RestoreView;
    function ViewKey: string;
    procedure ApplyView;
    { the names by kind's styles. RestyleNames: the text of FromPos .. ToPos a kind's indicator
      covers gets the kind's style where it has an identifier's (Revert: an identifier's again
      where it has the kind's); RestyleRun: NewStyle for OldStyle in a range; NamesLexed: after
      the lexer styled a range; ClearNameIndicators: the kinds' indicators off a range;
      NextStyleRun: the next run of a style (Names: a name's style counts as an identifier's);
      SetStyling: a style set by hand, the lexer going on from where it had styled to }
    procedure RestyleNames(FromPos, ToPos: Integer; Revert: Boolean);
    procedure RestyleRun(FromPos, ToPos, OldStyle, NewStyle: Integer);
    procedure NamesLexed(FromPos, ToPos: Integer);
    { the style of D6 Studio's own a word in the lexer's style Lex takes - STYLE_FLOW_WORD,
      STYLE_FLOW_IDENT, STYLE_CUSTOM -, -1: none; StyleWords: those of a range in them }
    function OwnWordStyle(const Word: string; Lex: Integer): Integer;
    procedure StyleWords(FromPos, ToPos: Integer);
    procedure ClearNameIndicators(FromPos, ToPos: Integer);
    function NextStyleRun(var P: Integer; ToPos, Style: Integer; Names: Boolean; out S: Integer): Boolean;
    procedure SetStyling(Pos, Len, Style: Integer);
    function Bars: TSciScrollBars;
    function Map: TSciMinimap;
    procedure MarksChanged;
    procedure MapPreview(Line: Integer; var Lines: TTipLines);
    function StyledRuns(Line, MaxChars: Integer): TTipRuns;
    function StickyScopes(Line: Integer): TSciStickyLines;
    function StickyLines(Max: Integer): TSciStickyLines;
    function SciStr(Msg: Cardinal; W: Cardinal): string;
    { ... and what the window gets: its messages for the editor shown }
    procedure IdleWork;
    procedure TrimUndo;
    function CharArrives(Ch: Word): Boolean;
    procedure KeyArrives(Key: Word);
    procedure KeyDown(var Key: Word; Shift: TShiftState);
    procedure KeyPress(var Key: Char);
    function MouseDownArrives(Keys, X, Y: Integer): Boolean;
    function MouseMoved(Keys, X, Y: Integer): Boolean;
    function LinkCursor(HitTest: Integer): Boolean;
    procedure HandCursor;
    procedure Notify(N: PSCNotification);
    procedure ScheduleIdle;
    procedure RebuildBlocks;
    procedure BuildGuides;
    procedure MoveGuides(Position, Len, LinesAdded: Integer; Inserted: Boolean);
    procedure InvalidateText;
    function GuideOf(Word: Integer): Integer;
    function GuideCompare(Index: Integer): Integer;
    procedure ApplyFoldLevels;
    function FoldHeader(Line: Integer): Boolean;
    procedure ContractLine(Line: Integer);
    procedure PaintRainbow;
    procedure UpdateMatching;
    procedure PaintMatches;
    procedure SampleClicked(X, Y: Integer);
    procedure GetMarks(var Marks: TSciScrollMarks; out Count, Caret: Integer);
    procedure GatherMarks;
    procedure MarkerChanged(Marker: Integer);
    function AutoCloseChar(var Ch: Char): Boolean;
    function AutoCloseBack: Boolean;
    procedure TypedLineEnd;
    function LineEndOpener(Prev: Integer; const Last: string; WS: Integer; out Bl: TPasBlocks): Integer;
    function SmartIndentAfter(Prev: Integer; const Last: string; Opener: Integer): Integer;
    procedure TypedWordEnd(EndPos: Integer);
    procedure InsertCloser(Bl: TPasBlocks; Opener, Line: Integer);
    function LineIndent(Line: Integer): Integer;
    function LineBlank(Line: Integer): Boolean;
    function PrevTextLine(Line: Integer): Integer;
    function TextAreaLeft: Integer;
    { the width of a blank in the text's default style, as it is shown (zoomed) }
    function SpaceWidth: Integer;
    function LinkWordAt(P: Integer; out S, E: Integer): Boolean;
    procedure PlaceCell(P, V: Integer; out Line, Col: Integer);
    function LastCodeWord(Line: Integer; out WordStart: Integer): string;
    function NextCodeWord(Pos: Integer): string;
    function NextIndicatorRun(Ind: Integer; var P, E: Integer): Boolean;
    function InCommentOrString(Pos: Integer): Boolean;
    procedure SearchFlagsForWords;
    procedure BarInfo(Bar: TSciBar; var Info: TSciScrollInfo);
    procedure BarScroll(Bar: TSciBar; Action: TSciScrollAction; Pos: Integer);
    function SmartTab: Boolean;
    procedure UndoBoundary;
    procedure PaintBlock;
    procedure SetBlock(A, B: Integer);
    procedure KeepBlock;
    procedure AdjustBlock(Pos, Len: Integer; Inserted: Boolean);
    { the buffer's block of the Open Tools API (see its section) }
    function SelImage: TSciSelImage;
    procedure AdjustBlockImage(Pos, Len: Integer; Inserted: Boolean);
    procedure SyncBlock;
    procedure AdoptSelection(const Img: TSciSelImage);
    procedure NoteUserBlock;
    procedure PublishBlock;
    procedure PaintBlockShape;
    procedure CollapseBlock;
    procedure CollapseBlockAt(P, V: Integer);
    function BlockValid: Boolean;
    function BlockIsMarked: Boolean;
    function CaretAtBlock: Boolean;
    function CaretVirt: Integer;
    procedure SetCaretAt(P, V: Integer);
    procedure PlaceCaret(P, V: Integer);
    function BlockSpan(out S, E: Integer): Boolean;
    function BlockRowRange(out First, Last: Integer): Boolean;
    function BlockRow(Line: Integer; out S, E: Integer): Boolean;
    procedure CaseRange(S, E, Kind: Integer);
    procedure RangeCase(A, B: Integer; Upper: Boolean);
    { the lines of the text from A to B: a range that ends at a line's start leaves that line out }
    procedure LinesOf(A, B: Integer; out L1, L2: Integer);
    procedure IndentLines(A, B, Delta: Integer);
    function SearchPattern(const Text: string; RegExp: Boolean): string;
    function SearchSpan(const S: string; From, Bound, Skip: Integer): Integer;
    procedure UpdateOccurrences;
    procedure ClearLink;
    procedure ShowLink(S, E: Integer);
    procedure LinkAtPoint(X, Y: Integer);
    procedure RefreshCursor;
    procedure DoAutoIndent;
    function GetModified: Boolean;
    function IsSavedText: Boolean;
    function GetReadOnly: Boolean;
    procedure SetReadOnly(Value: Boolean);
    procedure SetupLexer;
    procedure LanguageChanged;
    function FileLanguage: TSciLanguage;
    procedure StyleNeeded(EndPos: Integer);
    procedure KeyDispatched(Key: Word; Shift: TShiftState; Handled: Boolean);
    procedure ApplyCodePage;
    procedure PutText(const S: string);
    procedure LoadFile(const FileName: string; Detect: Boolean; E: TSdEncoding);
    procedure SetupMargins;
    procedure SetupLineNumbers(Force: Boolean);
    procedure UpdateLineMarks(Force: Boolean);
    procedure SetupMarkers;
    procedure SetupDiffMargins;
    procedure DiffStyle(Style: Integer; Fore, Back: TColor; Italic: Boolean = False);
    procedure ShowProblems(Ind: Integer; const Starts, Lens: array of Integer; Count: Integer);
    function ProblemAt(Ind, Pos: Integer; out S, E: Integer): Integer;
    procedure ElementNoteStyle(Style: Integer; E: TEditorElement; Fore: TColor; Bold: Boolean);
    function LineValuesStyle(K: Integer): Integer;
    procedure SetDiffView(Value: Boolean);
    procedure SetDiffMarginChars(Value: Integer);
    procedure StyleSet(Style: Integer; Fore, Back: TColor; Bold: Boolean = False; Italic: Boolean = False;
      Underline: Boolean = False);
    procedure SetProp(const Key, Value: string);
    procedure DefineImageMarker(Marker: Integer; const RGBA: string);
    function ValidLine(Line: Integer): Integer;
    procedure GotoLinePos(Line, P: Integer; CenterView: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function LinkRange: string;           // 'start-end' of the Ctrl+hover link, '' when none (tests)
    function ScrollPos: TPoint;           // X: the horizontal offset in pixels, Y: the first line in view (display line)
    { raw access. Ready: Scintilla can be used (its library is there); the document comes into a
      window with the first message (Sci) }
    function Ready: Boolean;
    function Sci(Msg: Cardinal; W: Cardinal = 0; L: Integer = 0): Integer;
    function SciS(Msg: Cardinal; W: Cardinal; const S: string): Integer;
    { the window that shows the editor (nil: none - the worker's does not count): its keyboard
      focus, its place on the screen }
    function Shown: Boolean;
    function Focused: Boolean;
    function CanFocus: Boolean;
    procedure SetFocus;
    function Handle: HWND;                // the window's (0: none)
    function ClientToScreen(const P: TPoint): TPoint;
    function ClientWidth: Integer;
    procedure Invalidate;
    property Window: TSciWindow read FWindow;
    { text }
    function GetText: string;
    procedure SetText(const S: string);
    function TextLength: Integer;
    function LineCount: Integer;
    function GetLineText(Line: Integer): string;
    function GetRange(StartPos, EndPos: Integer): string;
    function CharAt(Pos: Integer): Char;
    function StyleAt(Pos: Integer): Integer;
    { the lexer's styles up to ToPos (-1: the end of the text), as Scintilla styles: from the start
      of the line where they end. Every lexing of the editor's own goes through it }
    procedure StyleTo(ToPos: Integer);
    function CaretPos: Integer;
    function CaretLine: Integer;
    function CaretCol: Integer;
    function SelStart: Integer;
    function SelEnd: Integer;
    function SelText: string;
    procedure SetSel(AnchorPos, CaretPosition: Integer);
    procedure ReplaceSel(const S: string);
    procedure InsertText(Pos: Integer; const S: string);
    procedure DeleteRange(Pos, Len: Integer);
    { Len bytes at Pos replaced with S as one change of the text; Minimal: only the part of it that
      differs (the lines that only change inside keep their markers) }
    procedure ReplaceRange(Pos, Len: Integer; const S: string; Minimal: Boolean = False);
    function PosFromLine(Line: Integer): Integer;
    function LineFromPos(Pos: Integer): Integer;
    function LineEndPos(Line: Integer): Integer;
    function PointFromPos(Pos: Integer): TPoint;
    { the screen point under the line of Pos, at Pos: where a pop-up for it goes (a hint, a menu) without covering the line }
    function ScreenPointBelow(Pos: Integer): TPoint;
    function PosFromPoint(X, Y: Integer): Integer;       // -1 when not over text
    function TextHeight: Integer;
    function WordAt(Pos: Integer; out StartPos, EndPos: Integer): string;
    { the designator whose last name is the word at Pos, as the debugger evaluates it: the word
      with the names before it on its line, joined by '.', '^' and '[...]' (P^.Field,
      Items[I].Name). Hover - for the mouse's hint, whose evaluation makes no calls: '(...)' too
      (TFoo(Sender).Caption, but also a call), and Pos on a '^' ends the designator (P^, the
      record). '' where there is none }
    function DesignatorAt(Pos: Integer; Hover: Boolean; out StartPos, EndPos: Integer): string;
    function IsIdentChar(C: Char): Boolean;
    procedure GotoPos(Pos: Integer);
    { Col: a display column (tabs to their stops, a character one column) - what the user sees }
    procedure GotoLineCol(Line, Col: Integer; CenterView: Boolean = True);   // 0-based
    procedure GotoLineColVirtual(Line, Col: Integer);                        // 0-based, may end past the line end
    { ByteCol: the bytes of the line before the place (0-based) - the column of the code insight
      lexer and parser (SdPasLex: its column - 1), right also on lines with tabs and characters of
      several bytes }
    procedure GotoLineByte(Line, ByteCol: Integer; CenterView: Boolean = True);
    { the document line Line (0-based) shown, the folds that hide it opened, as the view's first line }
    procedure ShowLineAtTop(Line: Integer);
    procedure BeginUndo;
    procedure EndUndo;
    { an undoable writer of the Open Tools API wrote (an undo step of its own): as in Delphi 6's editor
      the next Undo takes back no text, and writes in a row - nothing else changed the text or its
      undo history, the caret did not move (Before*: the history's current action and the caret
      before the write) - are taken back together, with Group undo }
    procedure WriterStep(BeforeCur, BeforeCaret: Integer);
    function UndoCurrent: Integer;
    procedure Undo;
    procedure Redo;
    function CanUndo: Boolean;
    function CanRedo: Boolean;
    procedure Cut;
    procedure Copy;
    procedure Paste;
    function CanPaste: Boolean;
    procedure SelectAll;
    function IsCommentOrString(Pos: Integer): Boolean;
    function Overwrite: Boolean;
    { files }
    procedure LoadFromFile(const FileName: string);                         // detects the encoding
    procedure LoadFromFileAs(const FileName: string; const AEncoding: TSdEncoding);
    { the editor's text in another encoding (it becomes modified); characters that the new
      encoding cannot hold become '?' - the caller asks before, with ConversionLoss. False:
      Windows cannot convert into that encoding; the text and its encoding stay as they are }
    function ConvertTo(const AEncoding: TSdEncoding): Boolean;
    { False: Windows cannot convert the text into that encoding at all; else Lost says whether
      characters would become '?' }
    function ConversionLoss(const AEncoding: TSdEncoding; out Lost: Boolean): Boolean;
    property Encoding: TSdEncoding read FEncoding;
    procedure LoadFromString(const S: string);
    { S as text of AEncoding (a resource's UTF-8 bytes): the editor's encoding becomes it }
    procedure LoadFromStringAs(const S: string; const AEncoding: TSdEncoding);
    function SaveToFile(const FileName: string): string;                    // the bytes written
    function FileBytes: string;     // the text as SaveToFile writes it (in the file's encoding)
    { the text as it is now counts as saved (Modified False until the text differs from it) }
    procedure SetSavePoint;
    { markers }
    procedure MarkerAdd(Line, Marker: Integer);
    procedure MarkerDelete(Line, Marker: Integer);
    procedure MarkerDeleteAll(Marker: Integer);
    function MarkerGet(Line: Integer): Integer;
    function MarkerNext(FromLine, Mask: Integer): Integer;
    procedure RefreshLineColours;       // white text on lines that carry a coloured background
    procedure FillRanges(Ind: Integer; const Starts, Lens, Values: array of Integer; Count: Integer);
    { searching (Text: typed in the system code page) }
    function FindNext(const Text: string; MatchCase, WholeWord, RegExp, Forward, Wrap: Boolean): Boolean;
    { the next match from the selection within Lo..Hi (Hi < 0: the end), selected; Wrap: then
      from the range's other end; Skip: the place of an empty match found last (-1 none) - it
      is passed over, so that a pattern that matches empty text moves on }
    function FindInRange(const Text: string; MatchCase, WholeWord, RegExp, Forward, Wrap: Boolean;
      Lo, Hi, Skip: Integer): Boolean;
    { a match from From towards Bound (Bound < From: backward), the selection untouched: its start
      and end }
    function FindSpan(const Text: string; MatchCase, WholeWord, RegExp: Boolean; From, Bound: Integer;
      out MatchStart, MatchEnd: Integer): Boolean;
    { the selection, when it is a match (an empty one too), replaced; the caret after it }
    function ReplaceCurrent(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp: Boolean): Boolean;
    { every match within Lo..Hi (Hi < 0: the end) replaced as one undo step; Hi comes back as the
      range's end after the replacements }
    function ReplaceAll(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp: Boolean;
      Lo: Integer; var Hi: Integer): Integer;
    { every match within Lo..Hi (Hi < 0: the end): with Matches, a TSciMatch each - its place in the text as it was,
      and, Replace, its replacement - the caller frees them; Replace: each one replaced (not one undo step), Hi the
      range's end after them. The count of the matches }
    function FindMatches(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp, Replace: Boolean;
      Lo: Integer; var Hi: Integer; Matches: TList): Integer;
    { editing commands }
    procedure IndentSelection(Outdent: Boolean);
    procedure ToggleComment;
    procedure DeleteLine;
    { Edit's line commands: the selected lines (else the caret's) once more below them, moved a
      line up or down, joined into one }
    procedure DuplicateSelection;
    procedure MoveLines(Up: Boolean);
    procedure JoinLines;
    { Edit | Line's case commands: Kind 0 upper, 1 lower, 2 toggled - every selection, else the word at
      each caret; the selected lines (two at least) sorted, or the other way round when they are
      sorted already; the selected lines (else the caret's) in a block of Pascal's (CanSurround) }
    procedure ChangeCase(Kind: Integer);
    procedure SortLines;
    procedure Surround(Kind: TSciSurround);
    function CanSurround: Boolean;
    { multiple carets: the next place of the selected text (or the word at the caret) selected as
      well, every place, a caret on the line above or below }
    procedure SelectNextOccurrence;
    procedure SelectAllOccurrences;
    procedure AddCaret(Below: Boolean);
    function CaretCount: Integer;           // the selections (carets) there are
    { Sync Edit: the names that occur more than once in the selection (in a Pascal text its names
      outside comments and strings, in any case: NoCase) are boxed, the places of the first selected
      together - typing changes them all -; Tab / Shift+Tab select the next / previous name's,
      a click on another name its; Esc ends it, as does the caret leaving them. False: no name
      occurs twice there }
    function SyncEditStart(Pascal: Boolean): Boolean;
    procedure SyncEditEnd;
    function SyncEditing: Boolean;
    { the selection grown to the next larger part of the text (a Pascal text's syntax; else the
      word, the line, everything) and back }
    procedure ExpandSelection;
    procedure ShrinkSelection;
    function CanShrinkSelection: Boolean;
    procedure Fold(Action: TSciFoldAction);
    { the folding command can run: folding is on for the language, a Pascal text's kinds (Fold
      Methods ...) in a Pascal text only }
    function CanFold(Action: TSciFoldAction = sfFoldAll): Boolean;
    { Editor Options | Fold preview: the box at the end of a folded line under X, Y (client): the
      lines it hides as a tip's (without the blank ones at their start and end, their common
      indentation left out; the first FoldPreviewLines of them) and where the tip shows them - the
      folded line on the screen, from the column the lines start at (TSdCodeTip.ShowLines) - and the
      tip's ground, the plain text's: the lines have the editor's colours. False: no box there, or
      the option is off }
    function FoldPreview(X, Y: Integer; out Lines: TTipLines; out At: TRect; out Ground: TColor): Boolean;
    { Editor Options | Zoom: every editor's, Ctrl+wheel or the zoom commands }
    procedure ApplyZoom;
    property OnZoom: TNotifyEvent read FOnZoom write FOnZoom;
    { Highlighting | Identifier matching: the places of the symbol at the caret (offsets, Len
      their length; those in Decls declarations); nil clears them }
    procedure ShowIdentifiers(Places, Decls: TList; Len: Integer);
    { The names by kind: the document lines a window shows, with
      Margin lines above and below, as positions - False when no window shows the editor; the
      names between two positions by the lexer's styles (not in comments, strings, directives or
      asm), in text order, their Element eeIdentifier; their kinds' colours and font styles
      (STYLE_NAMES), the earlier ones of FromPos .. ToPos taken off first; all of them taken off }
    function ViewRange(Margin: Integer; out FromPos, ToPos: Integer): Boolean;
    function NamesBetween(FromPos, ToPos: Integer; var Names: TSciNames): Integer;
    procedure ShowNameKinds(FromPos, ToPos: Integer; const Names: TSciNames; Count: Integer);
    procedure ClearNameKinds;
    { ... taken off outside FromPos .. ToPos and the lines the minimap shows: what the lexer restyles keeps no names of
      texts before }
    procedure ClearNameKindsOutside(FromPos, ToPos: Integer);
    { Highlighting | Find matches: every place of what a search looked for, until Esc or another
      search ('' clears them) }
    procedure MarkMatches(const Text: string; MatchCase, WholeWord, RegExp: Boolean);
    { one find match: the Search match element's ground and text colour }
    procedure MarkMatch(Pos, Len: Integer);
    { the places of a whole word (Code: not in comments and strings) }
    procedure WordPlaces(const W: string; Places: TList; Code: Boolean);
    { the Pascal text's block structure, up to date (nil: no Pascal, or a text too large) }
    function Blocks: TPasBlocks;
    { the ranges of an indicator, 'start-end start-end ...' (tests) }
    function IndicatorRanges(Ind: Integer): string;
    { an indicator (IND_...) on a range of the text with a value, off a range, and off the whole text }
    procedure FillIndicator(Ind, Pos, Len: Integer; Value: Integer = 1);
    procedure ClearIndicatorRange(Ind, Pos, Len: Integer);
    procedure ClearIndicator(Ind: Integer);
    { a sample (no caret's highlights): the indentation guide of the Pascal block around Pos highlighted, as the
      caret's block's is in an editor }
    procedure HighlightGuide(Pos: Integer);
    { Error Insight: the errors' places under the wavy line (IND_ERROR) and in the scroll bar's
      markers - error K's range carries the value K + 1, so that it is found under the pointer
      while the text around it changes (ErrorAt); Count 0 takes them away }
    procedure ShowErrors(const Starts, Lens: array of Integer; Count: Integer);
    { the error whose range Pos is in: its index in ShowErrors' order (-1: none) and its range }
    function ErrorAt(Pos: Integer; out S, E: Integer): Integer;
    { Error Insight's warnings (the code inspections) as its errors are, under a wavy line of their own (IND_WARNING) }
    procedure ShowWarnings(const Starts, Lens: array of Integer; Count: Integer);
    function WarningAt(Pos: Integer; out S, E: Integer): Integer;
    { the misspelled words as the errors are, under a wavy line of their own (IND_SPELL) }
    procedure ShowSpelling(const Starts, Lens: array of Integer; Count: Integer);
    function SpellingAt(Pos: Integer; out S, E: Integer): Integer;
    { the runs of the text whose words are checked for spelling, by the lexer's styles - its comments
      (Comments; prose too: Markdown's, a plain text's) and string literals (Strings) - into Runs, and
      the names its code uses into Names (lower case; a sorted list, nil: not wanted). None for a text
      larger than MaxSpellText }
    procedure SpellRuns(Comments, Strings: Boolean; var Runs: TSpellRuns; Names: TStringList);
    { the code nothing uses (Error Insight's hints) drawn faded (IND_UNUSED), range K that of hint
      Hints[K] (UnusedAt); Count 0 takes it away }
    procedure ShowUnused(const Starts, Lens, Hints: array of Integer; Count: Integer);
    { the hint whose faded range Pos is in (ShowUnused's Hints[K]; -1: none) }
    function UnusedAt(Pos: Integer): Integer;
    { Code Lens: Texts[K] on line Lines[K] - AtEnd[K]: at its end, else on a line of its own below it -
      in the Code lens colour (STYLE_CODE_LENS), those of before gone; the lines shown stay where they are }
    procedure ShowLenses(const Lines: array of Integer; const Texts: array of string; const AtEnd: array of Boolean;
      Count: Integer);
    { an inline completion's text shown, not put in, at Pos: its first line inside the line before Pos, the caret
      before it (SciGhostSupported; else the line's note at its end, in place of the note there), its other lines
      (#10 or CR LF apart) on rows below the line before a lens there - in the text's font in the Code lens colour
      (STYLE_GHOST); the ghost there was gone. HideGhost: none }
    procedure ShowGhost(Pos: Integer; const Text: string);
    procedure HideGhost;
    { the indentation Smart indent gives a new line after line Line (Pascal: a Block indent in after a word that opens a
      block, back after the one statement of then / do / else; else Line's own), whatever the option says; Last: Line's
      last code word (a reserved word in lower case, 'x' another word, else its last character; '' none) }
    function NewLineIndent(Line: Integer; out Last: string): Integer;
    { the text's line break (its EOL mode) }
    function EolText: string;
    { the ghost text's place and line (-1: none) and its text, its lines #10 apart }
    property GhostPos: Integer read FGhostPos;
    property GhostLine: Integer read FGhostLine;
    property GhostText: string read FGhostText;
    { the lens at client X, Y (its text, not the blanks before it): its line, whether at the line's end }
    function LensAt(X, Y: Integer; out Line: Integer; out AtEnd: Boolean): Boolean;
    { the values of a stop: Texts[K] at the end of line Lines[K], in the Changed inline values colour where
      Changed[K], else the Inline values colour, before a lens at the same line's end; in place of those there were
      (Count 0: none) }
    procedure ShowLineValues(const Lines: array of Integer; const Texts: array of string;
      const Changed: array of Boolean; Count: Integer);
    { the text of the values at line Line's end ('' none) }
    function LineValues(Line: Integer): string;
    { a profile's heat: Texts[K] at the end of line Lines[K] (0-based) in the Profiler heat colour, before the
      values of a stop and a lens at the same line's end, and a strip in the gutter next to the text in that colour,
      the stronger the higher Levels[K] (1 .. HeatLevels); in place of the heat there was (Count 0: none) }
    procedure ShowHeat(const Lines: array of Integer; const Texts: array of string; const Levels: array of Integer;
      Count: Integer);
    function HeatShown: Boolean;
    { the heat's notes as <line>: <text>; (1-based), for the state dump }
    function HeatDump: string;
    { a test run's coverage: in the strip next to the text, the lines Lines[K] (0-based) in the colour of the lines
      run when Run[K], else of the lines not run - over a profile's heat; in place of the coverage there was (Count
      0: none) }
    procedure ShowCoverage(const Lines: array of Integer; const Run: array of Boolean; Count: Integer);
    function CoverageShown: Boolean;
    { the coverage as <line><+ run, - not run>; (1-based), for the state dump }
    function CoverageDump: string;
    { the image Images[K] (an index into SdIcons' IconList) in the symbol margin at line Lines[K] (0-based), under a
      marker of the line; in place of the images there were (Count 0: none) }
    procedure ShowLineIcons(const Lines, Images: array of Integer; Count: Integer);
    { the image at line Line (0-based) of ShowLineIcons: its index, -1 none }
    function LineIconAt(Line: Integer): Integer;
    function LineIconsShown: Boolean;
    { the values at client X, Y (their text): their line }
    function LineValuesAt(X, Y: Integer; out Line: Integer): Boolean;
    { the margin at client X (MARGIN_NUMBERS ... MARGIN_FOLD; -1: the text) }
    function MarginAt(X: Integer): Integer;
    { the values' notes as <line>: <text>; (1-based, '*' after a changed one's line), for the state dump }
    function LineValuesDump: string;
    { the control laid into the text under one of its lines (TSciInset.Insert; nil: none) }
    property Inset: TSciInset read FInset;
    { a second view of Source's document: the text, its undo history, styles, markers and indicators are
      Source's, the selection and the scrolling this editor's own; its language, file type and encoding
      Source's. Its document of before goes. The window that shows it makes only its view settings
      (Source's lexer stays the document's). }
    procedure ShareDocument(Source: TSciEdit);
    { its window shows none of the document's annotation lines - a second view, in which the room of a control
      laid into the first view's text would be blank rows; the notes at the lines' ends stay. Set before a window
      shows it }
    property HideAnnotations: Boolean read FHideAnnotations write FHideAnnotations;
    { the parameter names of A .. B (B excluded; A < 0: of the whole text): Texts[K] inside the line before
      Positions[K], in place of those there were (none when the Scintilla.dll cannot show them) }
    procedure ShowParamNames(A, B: Integer; const Positions: array of Integer; const Texts: array of string;
      Count: Integer);
    { A sample of the colours (Editor Options | Color): none of the highlights that follow the
      caret is made - matching brackets and words, the highlighted indentation guide, the
      selected word's occurrences; the owner puts them (FillIndicator) -, and a press of a mouse
      button only tells OnSampleClick where it was (a scroll bar's scrolls as well): the caret and
      the selection stay where the owner put them. }
    property Sample: Boolean read FSample write FSample;
    property OnSampleClick: TSciSampleClickEvent read FOnSampleClick write FOnSampleClick;
    { A comparison of two texts (the History tab): one margin, of text - a line's numbers and sign
      as SetDiffMargin gives them, DiffMarginChars characters wide -, no gutter, fold margin or
      change bars, no word wrap (side by side, two windows' lines stay in line); the lines' grounds
      are the markers MK_DIFF_*, the changed words the indicators IND_DIFF_* - the removed ones in
      Error Insight's colour, the added ones in Saved lines', each a tint of the text's ground }
    property DiffView: Boolean read FDiffView write SetDiffView;
    property DiffMarginChars: Integer read FDiffMarginChars write SetDiffMarginChars;
    { line Line's margin text, a style (STYLE_DIFF_*) per character in Styles; its note at its end
      ('' none: a fold's "... n unchanged lines") }
    procedure SetDiffMargin(Line: Integer; const Text, Styles: string);
    procedure SetDiffNote(Line: Integer; const Note: string);
    { Editor Options | Key Mappings: a key the mapping names is run here (True) before the menus'
      shortcuts see it; the commands of SdKeymaps }
    function KeymapKey(Key: Word; Shift: TShiftState): Boolean;
    { a clipboard message of the editor's window ('ClipCut', 'ClipCopy' ...): an expert's procedure for
      it (SciMenuCommandHook); True: it handled the command }
    function MenuCommand(const Command: string): Boolean;
    procedure ExecCommand(Cmd: TEdCmd; Arg: Integer);
    { the block the block commands act on: the selection, else the block Persistent blocks keeps }
    function BlockRange(out A, B: Integer): Boolean;
    { the buffer's block of the Open Tools API, Delphi 6's: its kind, two ends or
      corners, hidden. Each call first takes a selection made since the last one as the block -
      and without Persistent blocks a caret moved meanwhile collapses it. Lines and columns
      0-based, columns display columns. }
    function GetBufferBlock(out Blk: TSciBlock): Boolean;    // True: a valid block
    procedure SetBufferBlock(const Blk: TSciBlock);          // kept as given and shown; the caret stays
    { valid, not hidden, and Persistent blocks or the caret at an end (a column block's corner) }
    function BlockMarked: Boolean;
    { the marked block's span, offsets - a column block's from its first row's left column to its
      last row's edge; False when no block is marked }
    function BlockMarkedSpan(out S, E: Integer): Boolean;
    function InBlock(Line, Col: Integer): Boolean;           // a place inside the marked block
    procedure BlockSetEnd(First: Boolean);                   // BeginBlock / EndBlock: at the caret
    procedure BlockReset;                                    // both ends and corners at the caret, shown
    { the kind: a marked block keeps its place (a stream block's ends become the corners and back);
      ResetUnmarked: a block that is not marked is reset first }
    procedure BlockSetMode(Mode: TSciBlockMode; ResetUnmarked: Boolean);
    procedure BlockSetHidden(Value: Boolean);
    procedure BlockCollapse;                                 // hidden, both ends (corners) at the caret
    { Delphi's Extend: the caret to Line, Col, the block from its anchor to there, ordered; True when
      the caret got there (Line within the text) }
    function BlockExtend(Line, Col: Integer): Boolean;
    { the marked block's text ('' when none), editor text; a column block's rows end with CR LF }
    function BlockText: string;
    function BlockDelete: Boolean;                           // the marked block deleted, then hidden
    procedure BlockCase(Kind: Integer);                      // 0 upper, 1 lower, 2 toggled
    procedure BlockIndent(Magnitude: Integer);
    procedure BlockToClipboard(Append: Boolean);
    { Delphi's rule before text goes in at the caret: without Persistent blocks a marked block is
      deleted (Overwrite blocks: True) or collapsed - hidden, as by a key, unless Shown (an
      expert's text written at the cursor: Delphi 6's BlockVisible is True then, measured); the
      selection is empty afterwards }
    function BlockBeforeTyping(Shown: Boolean = False): Boolean;
    { the caret moved for the Open Tools API: a move of Delphi's editor commands (Kernel: without
      Persistent blocks the block collapses) or IOTAEditView.CursorPos (the block stays); Virt: the
      columns of virtual space past the line's end. BlockMoveBegin / BlockMoveEnd bracket a move
      made by other means. }
    procedure MoveCaretKernel(P, Virt: Integer);
    procedure MoveCaretRaw(P, Virt: Integer);
    procedure BlockMoveBegin(Kernel: Boolean);
    procedure BlockMoveEnd;
    { the place of a line's display column: P its position, V the columns of virtual space past
      the line's end when the line is shorter }
    procedure ColumnPlace(Line, Col: Integer; out P, V: Integer);
    property OnCommand: TSciCommandEvent read FOnCommand write FOnCommand;
    { a keystroke macro played (Delphi's: key by key, the IDE's Shift+Ctrl+P and the Open Tools
      API's records - SdOtaServices): a key as the keyboard gives it - Shift, Ctrl and Alt in the
      thread's key state meanwhile; the key mapping, the experts' bindings and the menus'
      shortcuts first, else the editor -, a typed character; between Begin and End the edits
      are one undo step }
    procedure PlayKey(Key: Word; Shift: TShiftState);
    procedure PlayChar(Ch: Char);
    procedure BeginKeyPlayback;
    procedure EndKeyPlayback;
    { where a tip is shown for the text from Pos to EndPos (SdHints): on the screen, its line's top
      and bottom, from Pos's x to EndPos's - at least one pixel wide, Pos's alone when EndPos is
      on another line }
    function ScreenTextRect(Pos, EndPos: Integer): TRect;
    { setup }
    procedure SetLanguage(Lang: TSciLanguage);
    procedure SetLanguageFromFile(const FileName: string);   // also the file type of Source Options
    property FileType: TEditorFileType read FFileType;
    { before a save (Editor Options): trailing blanks go (unless the file type keeps them), the
      line ends become CRLF (unless Preserve line ends) }
    procedure PrepareSave;
    procedure SaveDone;                                       // ... and after it: Undo after save
    { re-reads EditorOptions and the system colours - when no window has the document, once one
      takes it }
    procedure ApplyOptions;
    { the view was made again - the document came into a window, the options were applied: the
      lines in view, the language or the colours may be others }
    property OnViewApplied: TNotifyEvent read FOnViewApplied write FOnViewApplied;
    property Language: TSciLanguage read FLanguage;
    property Modified: Boolean read GetModified;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
    property OnCharAdded: TSciCharEvent read FOnCharAdded write FOnCharAdded;
    property OnMarginClick: TSciMarginClickEvent read FOnMarginClick write FOnMarginClick;
    property OnDwellStart: TSciDwellEvent read FOnDwellStart write FOnDwellStart;
    property OnDwellEnd: TNotifyEvent read FOnDwellEnd write FOnDwellEnd;
    property OnModified: TSciModifiedEvent read FOnModified write FOnModified;
    property OnUpdateUI: TSciUpdateUIEvent read FOnUpdateUI write FOnUpdateUI;
    property OnSavePointChange: TNotifyEvent read FOnSavePointChange write FOnSavePointChange;
    property OnCtrlClick: TSciPosEvent read FOnCtrlClick write FOnCtrlClick;
    property OnLensClick: TSciLensEvent read FOnLensClick write FOnLensClick;
    property OnFocusChange: TNotifyEvent read FOnFocusChange write FOnFocusChange;
    { the window's keyboard and mouse while it shows the editor }
    property OnKeyDown: TKeyEvent read FOnKeyDown write FOnKeyDown;
    property OnKeyPress: TKeyPressEvent read FOnKeyPress write FOnKeyPress;
    property OnKeyUp: TKeyEvent read FOnKeyUp write FOnKeyUp;
    property OnMouseDown: TMouseEvent read FOnMouseDown write FOnMouseDown;
    property OnMouseUp: TMouseEvent read FOnMouseUp write FOnMouseUp;
    property OnDblClick: TNotifyEvent read FOnDblClick write FOnDblClick;
  end;

  TSciSlot = class;

  { A Scintilla window. It shows one editor at a time (Edit) and its messages go to that editor.
    Create makes a window with an editor of its own (a dialog's, a view's: Edit is that editor);
    CreateShared one that shows the editors it is given - the file area's window, which shows
    the file of the page shown and lies over that page's slot (Follow), and the hidden worker. }
  TSciWindow = class(TCustomControl)
  private
    FEdit: TSciEdit;            // the editor shown (nil: none - an empty document)
    FOwnEdit: TSciEdit;         // its own editor (Create), shown whenever the window is there
    FPending: TSciEdit;         // ... shown again once the window is made again
    FSlot: TSciSlot;            // the slot it lies over (Follow)
    FTopBar: TWinControl;       // ... with this bar over the slot's top, while the slot asks for it
    FDirectFn: TSciDirectFunc;
    FDirectPtr: Pointer;
    FBorderless: Boolean;
    FWorker: Boolean;           // the hidden window of the editors no window shows
    FBars: TSciScrollBars;      // the scroll bars, drawn by D6 Studio (SdSciScroll)
    FMap: TSciMinimap;          // the minimap (SdSciMinimap): the file area's window and the worker; nil: none
    FViewKey: string;           // the editors its view settings are for (TSciEdit.ViewKey; '' none)
    FNumberDigits: Integer;     // the digits the line numbers' margin was measured for
    FBarCaret: Integer;         // the caret's display line in the scroll bar's markers
    FWheelZoom: Integer;        // parts of wheel notches with the zoom key (UIWheelSteps)
    FSelButton: TControl;       // Editor Options | Selection button (TSciSelButton; nil until needed)
    FSelectionMenu: TPopupMenu; // ... the menu it opens (nil: no button)
    FSticky: TSciSticky;        // Editor Options | Sticky scroll (SdSciSticky): the file area's window; nil: none
    FStickyBusy: Boolean;       // ... the view scrolled for it (UpdateSticky): its notification not taken again
    FOnStickyJump: TNotifyEvent;
    FClientWidth: Integer;      // the client's width at the last WM_SIZE (FillUncovered)
    FFollowed: TWinControl;     // the parent whose new sizes it takes at once (UIFollowParentSize)
    function GetEdit: TSciEdit;
    procedure FillUncovered;
    function StickyRuns(Line, MaxChars: Integer): TTipRuns;
    procedure StickyClick(Line: Integer);
    function WheelZoom(var Message: TWMMouseWheel): Boolean;
    procedure SetEdit(Value: TSciEdit);
    procedure SetTopBar(Value: TWinControl);
    procedure Let(E: TSciEdit; KeepView: Boolean);
    procedure BarInfo(Bar: TSciBar; var Info: TSciScrollInfo);
    procedure BarScroll(Bar: TSciBar; Action: TSciScrollAction; Pos: Integer);
    procedure BarPress(Sender: TObject);
    procedure GetMarks(var Marks: TSciScrollMarks; out Count, Caret: Integer);
    procedure MapStyleTo(ToPos: Integer);
    procedure MapPreview(Line: Integer; var Lines: TTipLines);
    procedure CNNotify(var Message: TWMNotify); message CN_NOTIFY;
    procedure KeyCommand(var Message: TWMKeyDown);
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure CMWantSpecialKey(var Message: TCMWantSpecialKey); message CM_WANTSPECIALKEY;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMPaint(var Message: TWMPaint); message WM_PAINT;
    procedure WMPrintClient(var Message: TMessage); message WM_PRINTCLIENT;
    procedure PaintInto(DC: HDC);
    procedure WMNCPaint(var Message: TWMNCPaint); message WM_NCPAINT;
    procedure WMChar(var Message: TWMChar); message WM_CHAR;
    procedure WMKeyDown(var Message: TWMKeyDown); message WM_KEYDOWN;
    procedure WMKeyUp(var Message: TWMKeyUp); message WM_KEYUP;
    procedure WMLButtonDown(var Message: TWMLButtonDown); message WM_LBUTTONDOWN;
    procedure WMMouseMove(var Message: TWMMouseMove); message WM_MOUSEMOVE;
    procedure WMSetCursor(var Message: TWMSetCursor); message WM_SETCURSOR;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure WMTimer(var Message: TWMTimer); message WM_TIMER;
    procedure WMTrimUndo(var Message: TMessage); message WM_SCITRIMUNDO;
    procedure WMDestroy(var Message: TWMDestroy); message WM_DESTROY;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure WndProc(var Message: TMessage); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure KeyPress(var Key: Char); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateShared(AOwner: TComponent);
    destructor Destroy; override;
    { the window's own Scintilla messages (0 without a window) }
    function Sci(Msg: Cardinal; W: Cardinal = 0; L: Integer = 0): Integer;
    { Slot's editor shown over Slot - where it lies in its view, while it is visible (nil: none,
      the window hidden) }
    procedure Follow(Slot: TSciSlot);
    { ... over the slot again: it moved, was shown or hidden }
    procedure Place;
    { Editor Options | Zoom: the window's zoom, for a file's editor }
    procedure ApplyZoom;
    { Editor Options | Display | Minimap: the map on the file area's window (SciFileWindow), at its
      DPI, and its room on the worker too, which measures what that window would; made at its first
      need }
    procedure SyncMap;
    { Editor Options | Display | Sticky scroll: the strip on the file area's window (SciFileWindow),
      made at its first need, gone when the option is off }
    procedure SyncSticky;
    { ... the lines it shows after the editor's notification Updated (SC_UPDATE_*; 0: the view
      again, SC_UPDATE_CONTENT: what its lines show may have changed); a caret moved under it is
      scrolled out from under it }
    procedure UpdateSticky(Updated: Integer);
    { Editor Options | Selection button: shown by the end of the selection while there is one (one
      selection, the mouse button up) and SelectionMenu is set, in view; a press opens the menu }
    procedure UpdateSelButton;
    property SelectionMenu: TPopupMenu read FSelectionMenu write FSelectionMenu;
    property Map: TSciMinimap read FMap;
    property Sticky: TSciSticky read FSticky;
    { a click on a sticky line is about to go there (the browse history marks the jump) }
    property OnStickyJump: TNotifyEvent read FOnStickyJump write FOnStickyJump;
    { the editor shown; a window with an editor of its own gives that one also before its window
      is made. Set: that editor shown (its document leaves the window it was in) }
    property Edit: TSciEdit read GetEdit write SetEdit;
    property Slot: TSciSlot read FSlot;
    { a control of the window's parent that lies over the top of the slot, the window under it, while
      the slot shows it (TSciSlot.ShowBar); both move in one batch. The file area's window has none:
      its page has a page bar of its own above the slot (SdPageBar) }
    property TopBar: TWinControl read FTopBar write SetTopBar;
    property Worker: Boolean read FWorker;
    { no border of its own (it lies inside a view's frame): set before the window is made }
    property Borderless: Boolean read FBorderless write FBorderless;
    property PopupMenu;
    property TabStop;
    property Align;
  end;

  { The place of an editor in its view - a page of the file area: aligned there as a control, it
    shows nothing itself; the window that shows the files lies over the slot of the page shown
    (TSciWindow.Follow) and moves with it }
  TSciSlot = class(TGraphicControl)
  private
    FEdit: TSciEdit;
    FWindow: TSciWindow;        // the window that lies over it (nil: none now)
    FShowBar: Boolean;
    procedure SetEdit(Value: TSciEdit);
    procedure SetShowBar(Value: Boolean);
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    destructor Destroy; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    { its view moved, or was shown or hidden: the window over it follows }
    procedure Changed;
    property Edit: TSciEdit read FEdit write SetEdit;
    property Window: TSciWindow read FWindow;
    { the window's TopBar lies over the slot's top while this slot is shown }
    property ShowBar: Boolean read FShowBar write SetShowBar;
  end;

  { A control laid into the text of a window's editor, under one of its document lines: the text makes
    room for it there - blank rows at the start of the line's annotation, before the Code Lens line of
    the next line -, so the lines after it move down. A child of the window (which clips it): it moves
    with the text at each of the editor's updates (Place), is hidden while its line is folded away or
    out of view, and keeps its line while lines come and go above it. The editor leaving the window, or
    the line going, dismisses it (Dismissed, after the notification). One for an editor at a time. }
  TSciInset = class(TSdControl)
  private
    FHost: TSciWindow;          // the window it lies in (nil: none)
    FEdit: TSciEdit;            // ... the editor shown there, whose line it lies under
    FLine: Integer;             // the document line (-1: none)
    FWant: Integer;             // the height it asks for, in pixels
    FRows: Integer;             // the annotation rows it takes (0: none written)
    FRowHeight: Integer;        // ... the editor's line height they were counted for
    FPlacing: Boolean;          // Place runs (a room written anew lays the lines out again)
    FDismissPosted: Boolean;
    procedure WriteRoom;
    procedure EraseRoom;
    procedure LinesChanged(Position, LinesAdded: Integer; Inserted: Boolean);
    procedure Dismiss;
    procedure SetWant(Value: Integer);
    procedure WMDismiss(var Message: TMessage); message WM_SCIINSETDISMISS;
  protected
    { the editor left the window or the line went: the inset is no longer placed (the default
      takes its room back) }
    procedure Dismissed; virtual;
    { the height it takes at the editor's LineHeight (the default: Want) }
    function Wanted(LineHeight: Integer): Integer; virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { under ALine of the editor AHost shows, AHeight pixels high (whole rows of its lines; the room
      written, the inset placed and shown) - from another line or window too }
    procedure Insert(AHost: TSciWindow; ALine, AHeight: Integer);
    { the room taken back, hidden }
    procedure Remove;
    { where its line is now in the window (the scrolling, the zoom, the window's size) }
    procedure Place;
    { the window scrolled as little as needed to show its line and its rows whole (the line at the top when they
      do not fit) }
    procedure Reveal;
    property Host: TSciWindow read FHost;
    property Edit: TSciEdit read FEdit;
    property Line: Integer read FLine;
    { the height it asks for (pixels): its rows counted again }
    property Want: Integer read FWant write SetWant;
  end;

type
  { what a hook did with a key: nothing (it goes on to the key mapping, then the menus), all of it,
    or its part - the key mapping takes it as well, but no menu shortcut (an expert's krNextProc) -,
    or the key mapping does not run but the menus may take it (khMenu: an expert's krUnhandled) }
  TSciKeyHookResult = (khNone, khHandled, khPassOn, khMenu);

var
  { a key of the editor before the key mapping sees it (the Open Tools API's key bindings,
    SdOtaServices); InChord: a chord of the key mapping is pending (its first key came) }
  SciKeyHook: function(Ed: TSciEdit; Key: Word; Shift: TShiftState; InChord: Boolean): TSciKeyHookResult = nil;
  { a clipboard message of the editor's window - WM_CUT, WM_COPY, WM_PASTE, WM_CLEAR - before it runs
    (SdOtaServices: an expert's AddMenuCommand); True: handled }
  SciMenuCommandHook: function(Ed: TSciEdit; const Command: string): Boolean = nil;
  { the keystroke macro being recorded (SdOtaServices, Delphi's rule): MacroKeyStart - a key comes
    to the editor (True: a macro records - MacroKeyEnd follows when the key was handled, Add: it
    goes into the macro: the editor handled it - the key mapping, an expert's binding, a menu's
    shortcut - or it types no character); MacroChar - a character typed, as the window got it }
  SciMacroKeyStart: function(Ed: TSciEdit): Boolean = nil;
  SciMacroKeyEnd: procedure(Ed: TSciEdit; Key: Word; Shift: TShiftState; Add: Boolean) = nil;
  SciMacroChar: procedure(Ed: TSciEdit; Ch: Char) = nil;
  { the file area's window (made by the main window): the worker takes its size, so that what an
    editor measures on its view (lines in view, columns) is the same in both }
  SciFileWindow: TSciWindow = nil;
  { how often an editor's document came into the worker (the test mode's state dump) }
  SciWorkerAttaches: Integer = 0;

function ScintillaAvailable: Boolean;
function ScintillaLoadError: string;
{ the Scintilla.dll shows texts inside lines (D6 Studio's own build: the parameter names), ghost texts too (inline
  completion: SCI_GHOSTADD) }
function SciInlineHintsSupported: Boolean;
function SciGhostSupported: Boolean;
{ a name by kind's number, Type 0 .. Unit 8: its indicator IND_NAMES + it, its style STYLE_NAMES + it }
function NameKind(E: TEditorElement): Integer;
function LanguageFromFileName(const FileName: string): TSciLanguage;
{ the file name whose extension gives the language Name stands for: a language's usual name
  ('pascal', 'delphi', 'c++', 'csharp', 'xml', 'sql', 'batch' ...) or an extension with or
  without its dot ('pas', '.ini'); 'code.txt' - plain text - for one the editor has no lexer of }
function CodeFileNameFor(const Name: string): string;
{ Code (IDE text) coloured as the editor colours a file of the language Language (CodeFileNameFor):
  its lexer's styles in the colours and font styles of the editor's theme, a line of runs for each
  of its lines, its tabs as blanks - the runs' text IDE text, Code True. Plain text in the theme's
  plain text colour for a language without a lexer, and when Scintilla is not to be had }
function HighlightCode(const Code, Language: string): TTipLines;
function IsPascalKeyword(const S: string): Boolean;
{ Editor Options | Zoom on every editor that takes the editors' zoom (OnZoom: a file's page, a text
  resource's) }
procedure SciApplyZoom;
{ S with its tabs as spaces to their stops, every byte one column (Delphi 6's editor control gives its lines so; an
  expert's ghost text is laid out so). Experts read lines while the editor paints: the length is counted first, and
  the result made in one piece }
function TabsToSpaces(const S: string; TabWidth: Integer): string;

const
  PascalKeywords =
    'absolute abstract and array as asm assembler automated begin case cdecl class const ' +
    'constructor contains default deprecated destructor dispid dispinterface div do downto ' +
    'dynamic else end except export exports external far file finalization finally for forward ' +
    'function goto if implementation implements in index inherited initialization inline interface ' +
    'is label library local message mod name near nil nodefault not object of on or out overload ' +
    'override package packed pascal platform private procedure program property protected public ' +
    'published raise read readonly record register reintroduce repeat requires resident ' +
    'resourcestring safecall set shl shr stdcall stored string then threadvar to try type unit ' +
    'until uses var varargs virtual while with write writeonly xor';
  DfmKeywords = 'object inherited inline end item true false nil';

implementation

uses
  Math, CommCtrl, SdIcons, SdPasLex, SdZoom, SdHash;

{ Sync Edit's (after CaretCount) }
procedure SyncEditUpdate(E: TSciEdit); forward;
procedure SyncSelect(E: TSciEdit; Group: Integer); forward;

type
  TCreateLexer = function(Name: PAnsiChar): Pointer; stdcall;

var
  SciModule: HMODULE;
  LexModule: HMODULE;
  LexCreate: TCreateLexer;
  SciLoadTried: Boolean;
  SciError: string;

procedure LoadScintilla;
var
  Dir: string;
begin
  if SciLoadTried then Exit;
  SciLoadTried := True;
  Dir := ExtractFilePath(ParamStr(0));
  SciModule := LoadLibrary(PChar(Dir + 'Scintilla.dll'));
  if SciModule = 0 then
  begin
    SciError := 'Scintilla.dll could not be loaded from ' + Dir + ' (' + SysErrorMessage(GetLastError) + ')';
    Exit;
  end;
  LexModule := LoadLibrary(PChar(Dir + 'Lexilla.dll'));
  if LexModule <> 0 then
    @LexCreate := GetProcAddress(LexModule, 'CreateLexer');
end;

function ScintillaAvailable: Boolean;
begin
  LoadScintilla;
  Result := SciModule <> 0;
end;

function ScintillaLoadError: string;
begin
  Result := SciError;
end;

var
  SciInlineHints: Integer = -1;    // what Scintilla.dll shows: -1 not asked yet, 0 none, 1 inline hints, 2 ghost texts too

function SciInlineHintsSupported: Boolean;
var
  H: HWND;
begin
  if SciInlineHints < 0 then
  begin
    SciInlineHints := 0;
    if ScintillaAvailable then
    begin
      H := CreateWindowEx(0, 'Scintilla', '', WS_POPUP, 0, 0, 1, 1, 0, 0, HInstance, nil);
      if H <> 0 then
      begin
        SciInlineHints := SendMessage(H, SCI_INLINEHINTSUPPORTED, 0, 0);
        DestroyWindow(H);
      end;
    end;
  end;
  Result := SciInlineHints >= 1;
end;

function SciGhostSupported: Boolean;
begin
  Result := SciInlineHintsSupported and (SciInlineHints >= 2);
end;

{ --- the names by kind in their styles ---
  The Pascal lexer gives every name SCE_PAS_IDENTIFIER. A name of a kind gets its kind's style
  (STYLE_NAMES + kind: the element's colour, bold, italic, underline), and its kind's indicator
  (IND_NAMES + kind) keeps where it is while the text changes. The lexer restyles what an edit
  touches with its own styles: its object (Lexilla's, ILexer5 with __stdcall methods, this on the
  stack) gets a copy of its table of virtual methods with Lex and Release replaced, and every Lex
  is followed by the names' styles in the range it styled (TSciEdit.NamesLexed). }

const
  LexerSlots = 29;           // ILexer5's 28 methods, then the lexer's virtual destructor
  SlotRelease = 1;
  SlotLex = 8;
  NameKindCount = Ord(eeUnitName) - Ord(eeType) + 1;   // NameKind's

type
  TLexerSlots = array[0..LexerSlots - 1] of Pointer;
  PLexerSlots = ^TLexerSlots;
  TLexerRelease = procedure(This: Pointer); stdcall;
  TLexerLex = procedure(This: Pointer; StartPos, Length, InitStyle: Integer; Access: Pointer); stdcall;
  PNameLexer = ^TNameLexer;
  TNameLexer = record
    Slots: TLexerSlots;      // the lexer object's table: its first field points here
    Original: PLexerSlots;   // Lexilla's table
    Edit: TSciEdit;          // the editor of the lexer's document (nil: gone)
  end;

function NameKind(E: TEditorElement): Integer;
begin
  Result := Ord(E) - Ord(eeType);
end;

function IsNameStyle(Style: Integer): Boolean;
begin
  Result := (Style >= STYLE_NAMES) and (Style < STYLE_NAMES + NameKindCount);
end;

{ the lexer's style of a style of D6 Studio's own: a name's, a flow-control word's, a user's
  identifier's }
function LexStyle(Style: Integer): Integer;
begin
  if IsNameStyle(Style) or (Style = STYLE_FLOW_IDENT) or (Style = STYLE_CUSTOM) then Result := SCE_PAS_IDENTIFIER
  else if Style = STYLE_FLOW_WORD then Result := SCE_PAS_WORD
  else Result := Style;
end;

const
  { the flow-control words, in lower case, each between blanks: identifiers, reserved words }
  FlowIdents = ' exit break continue halt abort ';
  FlowReserved = ' raise goto ';

var
  CustomSource: string;            // Editor Options' Custom identifiers as CustomWords was made from
  CustomWords: string = ' ';       // ... its names in lower case, each between blanks

{ Highlighting | Custom identifiers in lower case, each between blanks (' ': none) }
function CustomIdentWords: string;
var
  I: Integer;
  S: string;
begin
  if EditorOptions.CustomIdentifiers <> CustomSource then
  begin
    CustomSource := EditorOptions.CustomIdentifiers;
    S := LowerCase(CustomSource);
    for I := 1 to Length(S) do
      if not IdentTab[S[I]] then S[I] := ' ';
    CustomWords := ' ';
    while Trim(S) <> '' do
    begin
      S := TrimLeft(S);
      I := Pos(' ', S + ' ');
      CustomWords := CustomWords + Copy(S, 1, I - 1) + ' ';
      Delete(S, 1, I);
    end;
  end;
  Result := CustomWords;
end;

var
  WordSetKey: string = #0;         // the words StyleWords looks for, as WordSet was made from them ...
  WordSet: TInterner = nil;        // ... each once
  WordFirst: set of Char;          // ... their first letters, in both cases
  WordMin, WordMax: Integer;       // ... their shortest and longest length

{ the words of Words (lower case, each between blanks) as StyleWords looks them up: a name that cannot be one of
  them (its length, its first letter) is not copied }
procedure MakeWordSet(const Words: string);
var
  I, J: Integer;
  W: string;
begin
  if Words = WordSetKey then Exit;
  WordSetKey := Words;
  FreeAndNil(WordSet);
  WordSet := TInterner.Create(64);
  WordFirst := [];
  WordMin := MaxInt;
  WordMax := 0;
  I := 1;
  while I <= Length(Words) do
  begin
    if Words[I] = ' ' then
    begin
      Inc(I);
      Continue;
    end;
    J := I;
    while (J <= Length(Words)) and (Words[J] <> ' ') do Inc(J);
    W := System.Copy(Words, I, J - I);
    WordSet.Id(W);
    Include(WordFirst, W[1]);
    Include(WordFirst, UpCase(W[1]));
    if Length(W) < WordMin then WordMin := Length(W);
    if Length(W) > WordMax then WordMax := Length(W);
    I := J;
  end;
end;

procedure NameLexerLex(This: Pointer; StartPos, Length, InitStyle: Integer; Access: Pointer); stdcall;
var
  H: PNameLexer;
begin
  H := PPointer(This)^;
  { the lexer knows its own styles: a name's is an identifier }
  InitStyle := LexStyle(InitStyle);
  TLexerLex(H^.Original^[SlotLex])(This, StartPos, Length, InitStyle, Access);
  if H^.Edit <> nil then
    try
      H^.Edit.NamesLexed(StartPos, StartPos + Length);
    except
      { no exception may reach Scintilla's code: the names keep an identifier's style }
    end;
end;

procedure NameLexerRelease(This: Pointer); stdcall;
var
  H: PNameLexer;
begin
  H := PPointer(This)^;
  PPointer(This)^ := H^.Original;
  if (H^.Edit <> nil) and (H^.Edit.FNameLexer = H) then H^.Edit.FNameLexer := nil;
  Dispose(H);
  TLexerRelease(PLexerSlots(PPointer(This)^)^[SlotRelease])(This);
end;

{ Lexer (a Pascal lexer of Lexilla's, for Edit's document) keeps the names' styles }
procedure HookNameLexer(Lexer: Pointer; Edit: TSciEdit);
var
  H: PNameLexer;
begin
  New(H);
  H^.Original := PPointer(Lexer)^;
  H^.Slots := H^.Original^;
  H^.Slots[SlotLex] := @NameLexerLex;
  H^.Slots[SlotRelease] := @NameLexerRelease;
  H^.Edit := Edit;
  PPointer(Lexer)^ := H;
  Edit.FNameLexer := H;
end;

function SciColor(C: TColor): Integer;
begin
  Result := Integer(ColorToRGB(C));
end;

function SciColorA(C: TColor): Integer;
begin
  Result := Integer($FF000000 or Cardinal(ColorToRGB(C)));
end;

{ a colour with its opacity (0 .. 255), for Scintilla's translucent elements }
function SciColorAlpha(C: TColor; Alpha: Byte): Integer;
begin
  Result := Integer((Cardinal(Alpha) shl 24) or Cardinal(ColorToRGB(C)));
end;

function SearchFlags(MatchCase, WholeWord, RegExp: Boolean): Integer;
begin
  Result := 0;
  if MatchCase then Result := Result or SCFIND_MATCHCASE;
  if WholeWord then Result := Result or SCFIND_WHOLEWORD;
  if RegExp then Result := Result or SCFIND_REGEXP or SCFIND_CXX11REGEX;
end;

{ the theme's colours of an element (SdEditorOptions: its own, else its Default) }
function ThemeFore(E: TEditorElement): TColor;
begin
  Result := ElementFore(EditorOptions.Colors, E);
end;

function ThemeBack(E: TEditorElement): TColor;
begin
  Result := ElementBack(EditorOptions.Colors, E);
end;

{ Rainbow brackets: the colour of a depth }
function RainbowColour(Depth: Integer): TColor;
begin
  Result := ThemeFore(TEditorElement(Ord(eeRainbow1) + Depth mod RainbowColours));
end;

{ A colour Want over the ground Ground through a translucent layer (the current line, under the
  text: the debugger's and the error lines keep their colours under it): the layer's colour and
  opacity that give Want exactly on Ground, as translucent as that allows }
function TranslucentOver(Want, Ground: TColor; out Alpha: Byte): TColor;
var
  W, G: COLORREF;
  WC, GC: array[0..2] of Integer;
  A, Need: Double;
  I, V: Integer;
begin
  W := ColorToRGB(Want);
  G := ColorToRGB(Ground);
  WC[0] := GetRValue(W);
  WC[1] := GetGValue(W);
  WC[2] := GetBValue(W);
  GC[0] := GetRValue(G);
  GC[1] := GetGValue(G);
  GC[2] := GetBValue(G);
  A := 0;
  for I := 0 to 2 do
  begin
    if WC[I] > GC[I] then Need := (WC[I] - GC[I]) / (255 - GC[I])
    else if WC[I] < GC[I] then Need := (GC[I] - WC[I]) / GC[I]
    else Need := 0;
    if Need > A then A := Need;
  end;
  V := Trunc(A * 255 + 0.999);
  if V < 1 then V := 1;
  if V > 255 then V := 255;
  Alpha := V;
  A := V / 255;
  for I := 0 to 2 do
  begin
    V := Round(GC[I] + (WC[I] - GC[I]) / A);
    if V < 0 then V := 0;
    if V > 255 then V := 255;
    WC[I] := V;
  end;
  Result := RGB(WC[0], WC[1], WC[2]);
end;

function IsPascalKeyword(const S: string): Boolean;
begin
  Result := (S <> '') and (Pos(' ' + LowerCase(S) + ' ', ' ' + PascalKeywords + ' ') > 0);
end;

type
  TSciLanguages = set of TSciLanguage;

  { a language of Lexilla's lexers: Lexer its name in Lexilla ('': none), Exts the extensions of
    its files (each with its dot, between blanks), Words the lexer's word lists (list 0, '|' list
    1 ...; lower case where NoCase), Comment the mark of a line comment (Toggle Comment; '': none),
    NoCase its words in any letter case (Select Next / All Occurrences, the identifier's places),
    Folds the lexer folds }
  TSciLexLanguage = record
    Lexer, Exts, Words, Comment: string;
    NoCase, Folds: Boolean;
  end;

  { a style of the lexer of the languages Langs and the theme's element that colours it; a
    style no row names is plain text (STYLE_DEFAULT) }
  TSciLexStyle = record
    Langs: TSciLanguages;
    Style: Byte;
    Element: TEditorElement;
  end;

const
  CppWords =
    'alignas alignof asm auto bool break case catch char char16_t char32_t class const const_cast ' +
    'constexpr continue decltype default delete do double dynamic_cast else enum explicit export ' +
    'extern false float for friend goto if inline int long mutable namespace new noexcept nullptr ' +
    'operator private protected public register reinterpret_cast return short signed sizeof static ' +
    'static_assert static_cast struct switch template this thread_local throw true try typedef ' +
    'typeid typename union unsigned using virtual void volatile wchar_t while __cdecl __closure ' +
    '__declspec __fastcall __property __published __stdcall';
  CSharpWords =
    'abstract as async await base bool break byte case catch char checked class const continue ' +
    'decimal default delegate do double else enum event explicit extern false finally fixed float ' +
    'for foreach get goto if implicit in int interface internal is lock long namespace new null ' +
    'object operator out override params partial private protected public readonly ref return ' +
    'sbyte sealed set short sizeof stackalloc static string struct switch this throw true try ' +
    'typeof uint ulong unchecked unsafe ushort using value var virtual void volatile where while yield';
  ResourceWords =
    'accelerators auto3state autocheckbox autoradiobutton begin bitmap block caption ' +
    'characteristics checkbox class combobox control ctext cursor defpushbutton dialog dialogex ' +
    'discardable dlginit edittext end exstyle fileflags fileflagsmask fileos filesubtype filetype ' +
    'fileversion fixed font groupbox html icon impure language listbox loadoncall ltext menu ' +
    'menuex menuitem messagetable moveable not popup preload productversion pure pushbutton ' +
    'radiobutton rcdata rtext scrollbar separator state3 stringtable style toolbar value version ' +
    'versioninfo';
  IdlWords =
    'aggregatable appobject bindable boolean byte char coclass const control cpp_quote default ' +
    'defaultbind dispinterface displaybind double dual enum float helpcontext helpfile helpstring ' +
    'hidden hyper id import importlib in int interface lcid library licensed long midl_pragma ' +
    'module noncreatable object odl oleautomation optional out pointer_default propget propput ' +
    'propputref ptr readonly ref requestedit restricted retval short signed source string struct ' +
    'typedef union unique unsigned uuid version void wchar_t';
  JavaScriptWords =
    'async await break case catch class const continue debugger default delete do else export ' +
    'extends false finally for function if import in instanceof let new null return super switch ' +
    'this throw true try typeof undefined var void while with yield';
  SqlWords =
    'add all alter and as asc begin between by case check column commit constraint create cross ' +
    'declare default delete desc distinct drop else end exists foreign from full function grant ' +
    'group having if in index inner insert into is join key left like not null on or order outer ' +
    'primary procedure references revoke right rollback select set table then top transaction ' +
    'trigger truncate union unique update values view when where with';
  BatchWords =
    'assoc break call cd chdir cls color copy date del dir do echo else endlocal erase errorlevel ' +
    'exist exit for ftype goto if in md mkdir move not path pause popd prompt pushd rd rem ren ' +
    'rename rmdir set setlocal shift start time title type ver verify vol';

  SciLanguages: array[TSciLanguage] of TSciLexLanguage = (
    { slNone }
    (Lexer: ''; Exts: ''; Words: ''; Comment: ''; NoCase: False; Folds: False),
    (Lexer: 'pascal'; Exts: ' .pas .dpr .dpk .inc .pp .lpr '; Words: PascalKeywords; Comment: '//';
      NoCase: True; Folds: True),
    { form text: the VCL's reader knows no comments }
    (Lexer: 'pascal'; Exts: ' .dfm .xfm .lfm '; Words: DfmKeywords; Comment: ''; NoCase: True;
      Folds: True),
    { slExpert: by the source file type's highlighter, not by an extension }
    (Lexer: ''; Exts: ''; Words: ''; Comment: ''; NoCase: False; Folds: False),
    (Lexer: 'cpp'; Exts: ' .c .cpp .cc .cxx .h .hpp .hh .hxx '; Words: CppWords; Comment: '//';
      NoCase: False; Folds: True),
    (Lexer: 'cpp'; Exts: ' .cs '; Words: CSharpWords; Comment: '//'; NoCase: False; Folds: True),
    { resource scripts: their words in any letter case, as rc and brcc32 read them }
    (Lexer: 'cppnocase'; Exts: ' .rc .rc2 .dlg '; Words: ResourceWords; Comment: '//'; NoCase: True;
      Folds: True),
    (Lexer: 'cpp'; Exts: ' .idl .odl .ridl '; Words: IdlWords; Comment: '//'; NoCase: False;
      Folds: True),
    (Lexer: 'xml'; Exts: ' .xml .xsl .xslt .xsd .dtd .manifest .config .wml '; Words: '';
      Comment: ''; NoCase: False; Folds: True),
    { HTML: its tags and attributes all as unknown ones (the same colours), scripts' words list 1 }
    (Lexer: 'hypertext'; Exts: ' .html .htm .xhtml .hta .asp .aspx '; Words: '|' + JavaScriptWords;
      Comment: ''; NoCase: True; Folds: True),
    (Lexer: 'props'; Exts: ' .ini .dof .dsk .cfg .dro .inf .reg .conf .properties .d6theme ';
      Words: ''; Comment: ';'; NoCase: True; Folds: True),
    (Lexer: 'sql'; Exts: ' .sql '; Words: SqlWords; Comment: '--'; NoCase: True; Folds: True),
    (Lexer: 'batch'; Exts: ' .bat .cmd '; Words: BatchWords; Comment: 'rem '; NoCase: True;
      Folds: False),
    { project groups are make files }
    (Lexer: 'makefile'; Exts: ' .bpg .mak .mk '; Words: ''; Comment: '#'; NoCase: False;
      Folds: False),
    { Markdown has no line comment; its lexer folds nothing }
    (Lexer: 'markdown'; Exts: ' .md .markdown .mdown .mkd '; Words: ''; Comment: ''; NoCase: False;
      Folds: False));

  SciPascal = [slPascal, slDfm];
  SciCFamily = [slCpp, slCSharp, slResource, slIdl];
  SciMarkup = [slXml, slHtml];

  SciLexStyles: array[0..127] of TSciLexStyle = (
    (Langs: SciPascal; Style: SCE_PAS_DEFAULT; Element: eePlainText),
    (Langs: SciPascal; Style: SCE_PAS_IDENTIFIER; Element: eeIdentifier),
    (Langs: SciPascal; Style: SCE_PAS_COMMENT; Element: eeComment),
    (Langs: SciPascal; Style: SCE_PAS_COMMENT2; Element: eeComment),
    (Langs: SciPascal; Style: SCE_PAS_COMMENTLINE; Element: eeComment),
    (Langs: SciPascal; Style: SCE_PAS_PREPROCESSOR; Element: eeDirective),
    (Langs: SciPascal; Style: SCE_PAS_PREPROCESSOR2; Element: eeDirective),
    (Langs: SciPascal; Style: SCE_PAS_NUMBER; Element: eeNumber),
    (Langs: SciPascal; Style: SCE_PAS_HEXNUMBER; Element: eeHex),
    (Langs: SciPascal; Style: SCE_PAS_WORD; Element: eeReservedWord),
    (Langs: SciPascal; Style: SCE_PAS_STRING; Element: eeString),
    (Langs: SciPascal; Style: SCE_PAS_STRINGEOL; Element: eeString),
    (Langs: SciPascal; Style: SCE_PAS_MULTILINESTRING; Element: eeString),
    (Langs: SciPascal; Style: SCE_PAS_CHARACTER; Element: eeCharacter),
    (Langs: SciPascal; Style: SCE_PAS_OPERATOR; Element: eeSymbol),
    (Langs: SciPascal; Style: SCE_PAS_ASM; Element: eeAssembler),
    (Langs: SciCFamily; Style: SCE_C_IDENTIFIER; Element: eeIdentifier),
    (Langs: SciCFamily; Style: SCE_C_COMMENT; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_COMMENTLINE; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_COMMENTDOC; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_COMMENTLINEDOC; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_COMMENTDOCKEYWORD; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_COMMENTDOCKEYWORDERROR; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_PREPROCESSORCOMMENT; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_PREPROCESSORCOMMENTDOC; Element: eeComment),
    (Langs: SciCFamily; Style: SCE_C_PREPROCESSOR; Element: eeDirective),
    (Langs: SciCFamily; Style: SCE_C_NUMBER; Element: eeNumber),
    (Langs: SciCFamily; Style: SCE_C_UUID; Element: eeHex),
    (Langs: SciCFamily; Style: SCE_C_WORD; Element: eeReservedWord),
    (Langs: SciCFamily; Style: SCE_C_WORD2; Element: eeReservedWord),
    (Langs: SciCFamily; Style: SCE_C_STRING; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_STRINGEOL; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_VERBATIM; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_STRINGRAW; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_TRIPLEVERBATIM; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_HASHQUOTEDSTRING; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_REGEX; Element: eeString),
    (Langs: SciCFamily; Style: SCE_C_CHARACTER; Element: eeCharacter),
    (Langs: SciCFamily; Style: SCE_C_OPERATOR; Element: eeSymbol),
    { markup: tags as reserved words, attributes' names identifiers, their values strings }
    (Langs: SciMarkup; Style: SCE_H_TAG; Element: eeReservedWord),
    (Langs: SciMarkup; Style: SCE_H_TAGUNKNOWN; Element: eeReservedWord),
    (Langs: SciMarkup; Style: SCE_H_TAGEND; Element: eeReservedWord),
    (Langs: SciMarkup; Style: SCE_H_ATTRIBUTE; Element: eeIdentifier),
    (Langs: SciMarkup; Style: SCE_H_ATTRIBUTEUNKNOWN; Element: eeIdentifier),
    (Langs: SciMarkup; Style: SCE_H_NUMBER; Element: eeNumber),
    (Langs: SciMarkup; Style: SCE_H_DOUBLESTRING; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_SINGLESTRING; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_VALUE; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_CDATA; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_SGML_DOUBLESTRING; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_SGML_SIMPLESTRING; Element: eeString),
    (Langs: SciMarkup; Style: SCE_H_OTHER; Element: eeSymbol),
    (Langs: SciMarkup; Style: SCE_H_COMMENT; Element: eeComment),
    (Langs: SciMarkup; Style: SCE_H_XCCOMMENT; Element: eeComment),
    (Langs: SciMarkup; Style: SCE_H_SGML_COMMENT; Element: eeComment),
    (Langs: SciMarkup; Style: SCE_H_SGML_1ST_PARAM_COMMENT; Element: eeComment),
    (Langs: SciMarkup; Style: SCE_H_ENTITY; Element: eeCharacter),
    (Langs: SciMarkup; Style: SCE_H_SGML_ENTITY; Element: eeCharacter),
    (Langs: SciMarkup; Style: SCE_H_XMLSTART; Element: eeDirective),
    (Langs: SciMarkup; Style: SCE_H_XMLEND; Element: eeDirective),
    (Langs: SciMarkup; Style: SCE_H_QUESTION; Element: eeDirective),
    (Langs: SciMarkup; Style: SCE_H_SGML_DEFAULT; Element: eeDirective),
    (Langs: SciMarkup; Style: SCE_H_SGML_COMMAND; Element: eeDirective),
    (Langs: SciMarkup; Style: SCE_H_SGML_1ST_PARAM; Element: eeDirective),
    { HTML's scripts }
    (Langs: [slHtml]; Style: SCE_HJ_WORD; Element: eeIdentifier),
    (Langs: [slHtml]; Style: SCE_HJ_KEYWORD; Element: eeReservedWord),
    (Langs: [slHtml]; Style: SCE_HJ_COMMENT; Element: eeComment),
    (Langs: [slHtml]; Style: SCE_HJ_COMMENTLINE; Element: eeComment),
    (Langs: [slHtml]; Style: SCE_HJ_COMMENTDOC; Element: eeComment),
    (Langs: [slHtml]; Style: SCE_HJ_NUMBER; Element: eeNumber),
    (Langs: [slHtml]; Style: SCE_HJ_DOUBLESTRING; Element: eeString),
    (Langs: [slHtml]; Style: SCE_HJ_SINGLESTRING; Element: eeString),
    (Langs: [slHtml]; Style: SCE_HJ_STRINGEOL; Element: eeString),
    (Langs: [slHtml]; Style: SCE_HJ_TEMPLATELITERAL; Element: eeString),
    (Langs: [slHtml]; Style: SCE_HJ_REGEX; Element: eeString),
    (Langs: [slHtml]; Style: SCE_HJ_SYMBOLS; Element: eeSymbol),
    (Langs: [slIni]; Style: SCE_PROPS_COMMENT; Element: eeComment),
    (Langs: [slIni]; Style: SCE_PROPS_SECTION; Element: eeReservedWord),
    (Langs: [slIni]; Style: SCE_PROPS_KEY; Element: eeIdentifier),
    (Langs: [slIni]; Style: SCE_PROPS_ASSIGNMENT; Element: eeSymbol),
    (Langs: [slIni]; Style: SCE_PROPS_DEFVAL; Element: eeDirective),
    (Langs: [slSql]; Style: SCE_SQL_IDENTIFIER; Element: eeIdentifier),
    (Langs: [slSql]; Style: SCE_SQL_QUOTEDIDENTIFIER; Element: eeIdentifier),
    (Langs: [slSql]; Style: SCE_SQL_COMMENT; Element: eeComment),
    (Langs: [slSql]; Style: SCE_SQL_COMMENTLINE; Element: eeComment),
    (Langs: [slSql]; Style: SCE_SQL_COMMENTDOC; Element: eeComment),
    (Langs: [slSql]; Style: SCE_SQL_COMMENTLINEDOC; Element: eeComment),
    (Langs: [slSql]; Style: SCE_SQL_NUMBER; Element: eeNumber),
    (Langs: [slSql]; Style: SCE_SQL_WORD; Element: eeReservedWord),
    (Langs: [slSql]; Style: SCE_SQL_WORD2; Element: eeReservedWord),
    (Langs: [slSql]; Style: SCE_SQL_STRING; Element: eeString),
    (Langs: [slSql]; Style: SCE_SQL_CHARACTER; Element: eeString),
    (Langs: [slSql]; Style: SCE_SQL_OPERATOR; Element: eeSymbol),
    { batch files: labels as directives, the text after a label is ignored as a comment is }
    (Langs: [slBatch]; Style: SCE_BAT_COMMENT; Element: eeComment),
    (Langs: [slBatch]; Style: SCE_BAT_AFTER_LABEL; Element: eeComment),
    (Langs: [slBatch]; Style: SCE_BAT_WORD; Element: eeReservedWord),
    (Langs: [slBatch]; Style: SCE_BAT_LABEL; Element: eeDirective),
    (Langs: [slBatch]; Style: SCE_BAT_IDENTIFIER; Element: eeVariable),
    (Langs: [slBatch]; Style: SCE_BAT_HIDE; Element: eeSymbol),
    (Langs: [slBatch]; Style: SCE_BAT_OPERATOR; Element: eeSymbol),
    (Langs: [slMake]; Style: SCE_MAKE_COMMENT; Element: eeComment),
    (Langs: [slMake]; Style: SCE_MAKE_PREPROCESSOR; Element: eeDirective),
    (Langs: [slMake]; Style: SCE_MAKE_IDENTIFIER; Element: eeVariable),
    (Langs: [slMake]; Style: SCE_MAKE_TARGET; Element: eeReservedWord),
    (Langs: [slMake]; Style: SCE_MAKE_OPERATOR; Element: eeSymbol),
    { Markdown: headings as reserved words, strong text as numbers, emphasis as characters, the
      marks of lists, quotes and rules as symbols, code as strings, links as directives }
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_STRONG1; Element: eeNumber),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_STRONG2; Element: eeNumber),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_EM1; Element: eeCharacter),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_EM2; Element: eeCharacter),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER1; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER2; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER3; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER4; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER5; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HEADER6; Element: eeReservedWord),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_PRECHAR; Element: eeSymbol),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_ULIST_ITEM; Element: eeSymbol),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_OLIST_ITEM; Element: eeSymbol),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_BLOCKQUOTE; Element: eeComment),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_STRIKEOUT; Element: eeComment),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_HRULE; Element: eeSymbol),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_LINK; Element: eeDirective),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_CODE; Element: eeString),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_CODE2; Element: eeString),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_CODEBK; Element: eeString),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_FRONT_MARK; Element: eeSymbol),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_FRONT; Element: eeComment),
    (Langs: [slMarkdown]; Style: SCE_MARKDOWN_FRONT_KEY; Element: eeDirective));

function LanguageFromFileName(const FileName: string): TSciLanguage;
var
  Ext: string;
  L: TSciLanguage;
begin
  Result := slNone;
  Ext := LowerCase(ExtractFileExt(FileName));
  if Ext = '' then Exit;
  for L := Low(TSciLanguage) to High(TSciLanguage) do
    if Pos(' ' + Ext + ' ', SciLanguages[L].Exts) > 0 then
    begin
      Result := L;
      Exit;
    end;
end;

const
  { the languages' names that are no extension of theirs: name=extension }
  CodeNameExts: array[0..19] of string = (
    'pascal=.pas', 'delphi=.pas', 'objectpascal=.pas', 'object-pascal=.pas', 'freepascal=.pas',
    'c++=.cpp', 'csharp=.cs', 'c#=.cs', 'xhtml=.html', 'svg=.xml', 'batch=.bat', 'dosbatch=.bat',
    'make=.mak', 'makefile=.mak', 'markdown=.md', 'properties=.properties', 'dosini=.ini',
    'resource=.rc', 'midl=.idl', 'tsql=.sql');

function CodeFileNameFor(const Name: string): string;
var
  N: string;
  I: Integer;
begin
  N := LowerCase(Trim(Name));
  if (N <> '') and (N[1] = '.') then Delete(N, 1, 1);
  Result := 'code.txt';
  if N = '' then Exit;
  for I := Low(CodeNameExts) to High(CodeNameExts) do
    if System.Copy(CodeNameExts[I], 1, Pos('=', CodeNameExts[I]) - 1) = N then
    begin
      Result := 'code' + System.Copy(CodeNameExts[I], Pos('=', CodeNameExts[I]) + 1, MaxInt);
      Exit;
    end;
  if LanguageFromFileName('code.' + N) <> slNone then Result := 'code.' + N;
end;

var
  { the editor HighlightCode colours its code in: no window of its own, the worker shows it }
  SciHighlighter: TSciEdit = nil;

function HighlightCode(const Code, Language: string): TTipLines;
var
  L: Integer;
  Plain: TStringList;
  Runs: TTipRuns;
begin
  Result := nil;
  if not ScintillaAvailable then
  begin
    { no lexer to be had: the lines in the plain text's colour (an empty one a blank, as StyledRuns) }
    Plain := TStringList.Create;
    try
      Plain.Text := Code;
      for L := 0 to Plain.Count - 1 do
      begin
        Runs := nil;
        if Plain[L] = '' then AddTipRun(Runs, ' ', ElementFore(EditorOptions.Colors, eePlainText), [], True)
        else AddTipRun(Runs, Plain[L], ElementFore(EditorOptions.Colors, eePlainText), [], True);
        AddTipLine(Result, Runs);
      end;
    finally
      Plain.Free;
    end;
    Exit;
  end;
  if SciHighlighter = nil then SciHighlighter := TSciEdit.Create(nil);
  SciHighlighter.SetLanguageFromFile(CodeFileNameFor(Language));
  SciHighlighter.LoadFromStringAs(Code, IdeEncoding);
  SciHighlighter.StyleTo(-1);
  for L := 0 to SciHighlighter.LineCount - 1 do
    AddTipLine(Result, SciHighlighter.StyledRuns(L, MaxInt div 8));
  { the text goes: the next code needs no undo of it, and nothing keeps a copy }
  SciHighlighter.LoadFromStringAs('', IdeEncoding);
end;

type
  TSciStyles = set of Byte;

var
  { the styles of each language's comments, strings and characters (IsCommentOrString): made once
    from SciLexStyles - Pascal's directives among them ($I ...) -; an expert's highlighter's are
    the codes of ToolsAPI's atComment, atString, atCharacter and atPreproc }
  SciQuotedStyles: array[TSciLanguage] of TSciStyles;

procedure InitQuotedStyles;
var
  I: Integer;
  L: TSciLanguage;
begin
  SciQuotedStyles[slExpert] := [1, 5, 10, 11];
  for I := Low(SciLexStyles) to High(SciLexStyles) do
    for L := Low(TSciLanguage) to High(TSciLanguage) do
      if (L in SciLexStyles[I].Langs) and ((SciLexStyles[I].Element in [eeComment, eeString, eeCharacter]) or
        (SciLexStyles[I].Element = eeDirective) and (L in SciPascal)) then
        Include(SciQuotedStyles[L], SciLexStyles[I].Style);
end;

const
  { what a style's text is to the spelling (SciSpellStyles) }
  SpellNone = 0;
  SpellComment = 1;
  SpellString = 2;
  SpellProse = 3;
  SpellName = 4;
  { the largest text whose spelling is checked }
  MaxSpellText = 8 * 1024 * 1024;

var
  { each language's styles as the spelling reads them, from SciLexStyles: comments, strings (not
    characters, not Markdown's code), names (identifiers, variables); Markdown's text and a plain text
    prose but for their code, links and marks; an expert's highlighter's ToolsAPI's atComment, atString,
    atIdentifier }
  SciSpellStyles: array[TSciLanguage] of array[Byte] of Byte;

procedure InitSpellStyles;
var
  I: Integer;
  L: TSciLanguage;
  K: Byte;
begin
  FillChar(SciSpellStyles, SizeOf(SciSpellStyles), SpellNone);
  FillChar(SciSpellStyles[slNone], SizeOf(SciSpellStyles[slNone]), SpellProse);
  FillChar(SciSpellStyles[slMarkdown], SizeOf(SciSpellStyles[slMarkdown]), SpellProse);
  SciSpellStyles[slExpert][1] := SpellComment;
  SciSpellStyles[slExpert][5] := SpellString;
  SciSpellStyles[slExpert][3] := SpellName;
  for I := Low(SciLexStyles) to High(SciLexStyles) do
    for L := Low(TSciLanguage) to High(TSciLanguage) do
      if L in SciLexStyles[I].Langs then
      begin
        if L = slMarkdown then
        begin
          if SciLexStyles[I].Element in [eeString, eeDirective, eeSymbol] then K := SpellNone else K := SpellProse;
        end
        else
          case SciLexStyles[I].Element of
            eeComment: K := SpellComment;
            eeString: K := SpellString;
            eeIdentifier, eeVariable: K := SpellName;
          else
            K := SpellNone;
          end;
        SciSpellStyles[L][SciLexStyles[I].Style] := K;
      end;
end;

{ --- the worker: the hidden window an editor's document is in while no window shows it --- }

type
  { the worker's parent: a window of its own that is never shown }
  TSciWorkHost = class(TWinControl)
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  end;

procedure TSciWorkHost.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := WS_POPUP or WS_CLIPCHILDREN;
  Params.ExStyle := WS_EX_TOOLWINDOW;
  Params.WndParent := 0;
end;

var
  SciWorkHost: TSciWorkHost;
  SciWorker: TSciWindow;
  SciEnding: Boolean;            // the unit's finalization: no worker is made any more
  SciEdits: TList;               // every editor there is
  { goes up with each ApplyOptions: a window's view settings are made again for the next editor
    it takes (TSciEdit.ViewKey) }
  SciViewGen: Integer;

{ the worker (nil: Scintilla is not there) }
function Worker: TSciWindow;
begin
  if (SciWorker = nil) and not SciEnding and ScintillaAvailable then
  begin
    SciWorkHost := TSciWorkHost.Create(nil);
    SciWorkHost.Visible := False;
    SciWorker := TSciWindow.CreateShared(SciWorkHost);
    SciWorker.FWorker := True;
    SciWorker.FBorderless := True;    // as the file area's window: its size gives the same client
    SciWorker.Visible := False;
    SciWorker.Parent := SciWorkHost;
    SciWorker.HandleNeeded;
  end;
  Result := SciWorker;
end;

{ a new document (0: none). Scintilla makes the folding state of the window it asks anew
  (Message::CreateDocument): the worker is asked, with no editor's document in it }
function NewDocument: Integer;
var
  W: TSciWindow;
begin
  Result := 0;
  W := Worker;
  if (W = nil) or not W.HandleAllocated then Exit;
  if W.FEdit <> nil then W.Let(W.FEdit, True);
  Result := W.Sci(SCI_CREATEDOCUMENT, 0, SC_DOCUMENTOPTION_DEFAULT);
end;

{ an editor's reference to its document given up, through a window that is there (at the end of
  the program there may be none: the process ends with it) }
procedure ReleaseDocument(Doc: Integer);
begin
  if (SciWorker <> nil) and SciWorker.HandleAllocated then SciWorker.Sci(SCI_RELEASEDOCUMENT, 0, Doc)
  else if (SciFileWindow <> nil) and SciFileWindow.HandleAllocated then SciFileWindow.Sci(SCI_RELEASEDOCUMENT, 0, Doc);
end;

{ the editor is still there (a command of a key may close the page whose editor had the key) }
function EditAlive(E: TSciEdit): Boolean;
begin
  Result := (E <> nil) and (SciEdits <> nil) and (SciEdits.IndexOf(E) >= 0);
end;

function TabsToSpaces(const S: string; TabWidth: Integer): string;
var
  I, Col, N: Integer;
  P: PChar;
begin
  if System.Pos(#9, S) = 0 then
  begin
    Result := S;
    Exit;
  end;
  if TabWidth < 1 then TabWidth := 8;
  Col := 0;
  for I := 1 to Length(S) do
    if S[I] = #9 then Inc(Col, TabWidth - Col mod TabWidth) else Inc(Col);
  SetLength(Result, Col);
  P := PChar(Result);
  Col := 0;
  for I := 1 to Length(S) do
    if S[I] = #9 then
    begin
      N := TabWidth - Col mod TabWidth;
      FillChar(P[Col], N, ' ');
      Inc(Col, N);
    end
    else
    begin
      P[Col] := S[I];
      Inc(Col);
    end;
end;

procedure SciApplyZoom;
var
  I: Integer;
begin
  if SciEdits <> nil then
    for I := 0 to SciEdits.Count - 1 do TSciEdit(SciEdits[I]).ApplyZoom;
end;

{ TSciEdit }

constructor TSciEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  if SciEdits = nil then SciEdits := TList.Create;
  SciEdits.Add(Self);
  FBlockA := -1;
  FBlockB := -1;
  FBlockMode := sbNonInclusive;
  FBlockRows := Rect(-1, -1, -1, -1);
  FBlockSel.Caret := -1;
  FWriterCur := -1;
  FLinkStart := -1;
  FLinkEnd := -1;
  FEolMode := SC_EOL_CRLF;
  FEncoding := SystemEncoding;
  { a unit until it is told otherwise }
  FTypeFile := 'Unit.pas';
  FFileType := EditorFileType(FTypeFile);
  FMarksDirty := True;
  FAddedCaret := -1;
  FAutoCloseLine := -1;
  FGuideFocus := -1;
  FGuidePos := -1;
  FGhostLine := -1;
  FGhostPos := -1;
end;

destructor TSciEdit.Destroy;
begin
  if FNameLexer <> nil then PNameLexer(FNameLexer)^.Edit := nil;
  if FWindow <> nil then FWindow.Let(Self, False);
  if FDoc <> 0 then ReleaseDocument(FDoc);
  FDoc := 0;
  if SciEdits <> nil then SciEdits.Remove(Self);
  FBlocks.Free;
  inherited Destroy;
end;

function TSciEdit.Ready: Boolean;
begin
  Result := (FDirectPtr <> nil) or (not (csDestroying in ComponentState) and ScintillaAvailable);
end;

{ the document into a window: its own window when it can be made (it has a parent), else the
  worker. True: it is in one }
function TSciEdit.Attach: Boolean;
var
  W: TSciWindow;
begin
  if (FDirectPtr = nil) and not (csDestroying in ComponentState) then
  begin
    W := FHome;
    if (W <> nil) and not W.HandleAllocated and (W.Parent = nil) and (W.ParentWindow = 0) then W := nil;
    if W = nil then
    begin
      W := Worker;
      if W <> nil then Inc(SciWorkerAttaches);
    end;
    if W <> nil then W.SetEdit(Self);
  end;
  Result := FDirectPtr <> nil;
end;

procedure TSciEdit.ShareDocument(Source: TSciEdit);
var
  Doc: Integer;
begin
  if (Source = nil) or (Source = Self) then Exit;
  { Source's document made, and referenced once more for this editor }
  Source.Sci(SCI_GETLENGTH);
  Doc := Source.FDoc;
  if Doc = 0 then Exit;
  Source.Sci(SCI_ADDREFDOCUMENT, 0, Doc);
  if FWindow <> nil then FWindow.Let(Self, False);
  if FDoc <> 0 then ReleaseDocument(FDoc);
  FDoc := Doc;
  FFresh := False;
  FLexerPending := False;
  FOptionsPending := False;
  FLanguage := Source.FLanguage;
  FTypeFile := Source.FTypeFile;
  FFileType := Source.FFileType;
  FByFile := Source.FByFile;
  FEncoding := Source.FEncoding;
  FEolMode := Source.FEolMode;
  FView.Saved := False;
  FTextValid := False;
  FText := '';
  FBlocksStale := True;
  FMarksDirty := True;
end;

{ a window took the document: a new one gets Scintilla's settings of a document; then the
  language and the options changed meanwhile, the window's view settings when they were made for
  another kind of editor, and the view the document had }
procedure TSciEdit.Attached;
begin
  if FFresh then
  begin
    FFresh := False;
    ApplyCodePage;
    Sci(SCI_SETEOLMODE, FEolMode);
    Sci(SCI_SETTABINDENTS, 1);
    Sci(SCI_SETWORDCHARS, 0, Integer(PChar('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_')));
    FLexerPending := True;
    FOptionsPending := True;
  end;
  if FLexerPending then SetupLexer;
  if FOptionsPending then ApplyOptions
  else if FWindow.FViewKey <> ViewKey then ApplyView
  else SetupLineNumbers(False);
  RestoreView;
  ApplyStripMargin;
  UpdateLineMarks(True);
  if FTrimPending and FWindow.HandleAllocated then PostMessage(FWindow.Handle, WM_SCITRIMUNDO, 0, 0);
  if FBlocksStale or FFindStale or FMarksDirty then ScheduleIdle;
  if Bars <> nil then Bars.Update;
  if Shown and Assigned(FOnViewApplied) then FOnViewApplied(Self);
end;

{ the document leaves its window (still in it): the link goes, the view is kept for the next
  window (KeepView), what is asked without a window is noted }
procedure TSciEdit.Detached(KeepView: Boolean);
begin
  ClearLink;
  if KeepView then SaveView;
  FModifiedCache := GetModified;
  FReadOnlyCache := Sci(SCI_GETREADONLY) <> 0;
  FWindow := nil;
  FDirectFn := nil;
  FDirectPtr := nil;
end;

procedure TSciEdit.SaveView;
var
  L, N: Integer;
begin
  FView.Saved := True;
  FView.Sel := SciStr(SCI_GETSELECTIONSERIALIZED, 0);
  FView.TopLine := Sci(SCI_DOCLINEFROMVISIBLE, Sci(SCI_GETFIRSTVISIBLELINE));
  FView.XOffset := Sci(SCI_GETXOFFSET);
  FView.ScrollWidth := Sci(SCI_GETSCROLLWIDTH);
  N := 0;
  L := Sci(SCI_CONTRACTEDFOLDNEXT, 0);
  while L >= 0 do
  begin
    if N = Length(FView.Folds) then SetLength(FView.Folds, 2 * N + 8);
    FView.Folds[N] := L;
    Inc(N);
    L := Sci(SCI_CONTRACTEDFOLDNEXT, Cardinal(L + 1));
  end;
  SetLength(FView.Folds, N);
end;

{ the view the document had: its folds (on the fold levels of the block structure, a Pascal text's,
  else on those styled up to them), the selections, the scrolling }
procedure TSciEdit.RestoreView;
var
  I, Last: Integer;
begin
  if not FView.Saved then Exit;
  if Length(FView.Folds) > 0 then
  begin
    if FLanguage = slPascal then
      Blocks
    else
    begin
      Last := FView.Folds[High(FView.Folds)] + 1;
      if Last < LineCount then StyleTo(PosFromLine(Last + 1)) else StyleTo(-1);
    end;
    for I := 0 to High(FView.Folds) do ContractLine(FView.Folds[I]);
  end;
  if FView.Sel <> '' then SciS(SCI_SETSELECTIONSERIALIZED, 0, FView.Sel);
  Sci(SCI_SETSCROLLWIDTH, Max(1, FView.ScrollWidth));
  Sci(SCI_SETFIRSTVISIBLELINE, Sci(SCI_VISIBLEFROMDOCLINE, FView.TopLine));
  Sci(SCI_SETXOFFSET, FView.XOffset);
end;

{ what a window's view settings depend on (ApplyView): another key, they are made again }
function TSciEdit.ViewKey: string;
begin
  Result := Format('%d|%d|%s|%s|%d|%d|%d|%d', [SciViewGen, Ord(FLanguage), FFileType.ID, FFileType.Name,
    FEncoding.CodePage, Ord(IsUnicodeEncoding(FEncoding)), Ord(Assigned(FOnZoom)), EditorOptions.Zoom]);
end;

function TSciEdit.Bars: TSciScrollBars;
begin
  if FWindow <> nil then Result := FWindow.FBars else Result := nil;
end;

function TSciEdit.Map: TSciMinimap;
begin
  if FWindow <> nil then Result := FWindow.FMap else Result := nil;
end;

const
  MapPreviewAround = 6;      // the minimap's tip: the lines above and below the one under the pointer
  MapPreviewChars = 120;     // ... the columns of a line it shows

{ the minimap's tip for the document line Line (TSciMinimap.OnPreview): the lines shown around it,
  folded ones left out }
procedure TSciEdit.MapPreview(Line: Integer; var Lines: TTipLines);
var
  Count, D: Integer;

  { the line MapPreviewAround shown lines from Line in the direction Step, or the text's end
    before them }
  function Around(Step: Integer): Integer;
  var
    N: Integer;
  begin
    Result := Line;
    N := 0;
    while (N < MapPreviewAround) and (Result + Step >= 0) and (Result + Step < Count) do
    begin
      Inc(Result, Step);
      if Sci(SCI_GETLINEVISIBLE, Result) <> 0 then Inc(N);
    end;
  end;

begin
  Lines := nil;
  Count := LineCount;
  if not Ready or (Line < 0) or (Line >= Count) then Exit;
  for D := Around(-1) to Around(1) do
    if Sci(SCI_GETLINEVISIBLE, D) <> 0 then AddTipLine(Lines, StyledRuns(D, MapPreviewChars));
end;

{ a tip's runs of the document line Line, its first MaxChars columns: its styles' colours and bold
  / italic, in the code font, its tabs as blanks, its text as the IDE's; an empty line a blank (the
  code font's height). It is cut between characters: never inside a character of UTF-8 or a
  double-byte code page's }
function TSciEdit.StyledRuns(Line, MaxChars: Integer): TTipRuns;
var
  S, Len, K, Col, Next, TabW, St, RunStyle, CodePage: Integer;
  Buf, Run: string;
  Utf8, Cont, Trail, Lead: Boolean;
  Ch: Char;

  procedure Flush;
  var
    F: TFontStyles;
  begin
    if Run = '' then Exit;
    F := [];
    if Sci(SCI_STYLEGETBOLD, RunStyle) <> 0 then Include(F, fsBold);
    if Sci(SCI_STYLEGETITALIC, RunStyle) <> 0 then Include(F, fsItalic);
    AddTipRun(Result, EditorToAnsi(Run, FEncoding), TColor(Sci(SCI_STYLEGETFORE, RunStyle)), F, True);
    Run := '';
  end;

begin
  Result := nil;
  S := PosFromLine(Line);
  Len := LineEndPos(Line) - S;
  if Len > 4 * MaxChars then Len := 4 * MaxChars;   // a character of UTF-8 takes up to 4 bytes
  CodePage := Sci(SCI_GETCODEPAGE);                 // SC_CP_UTF8, a double-byte code page or 0
  Utf8 := CodePage = SC_CP_UTF8;
  TabW := SciTabWidth(Sci);
  Run := '';
  RunStyle := -1;
  Col := 0;
  Trail := False;
  SciStyledText(Sci, S, Len, Buf);
  for K := 0 to Len - 1 do
  begin
    Ch := Buf[2 * K + 1];
    Cont := Utf8 and (Byte(Ch) and $C0 = $80);
    Lead := not Cont and not Trail;
    { a double-byte character's second byte (a column of its own: it is drawn two wide) }
    Trail := Lead and (CodePage <> 0) and not Utf8 and IsDBCSLeadByteEx(CodePage, Byte(Ch));
    { a character's first byte: a run ends where its style changes (the bytes after it stay with it) }
    if Lead then
    begin
      if Col >= MaxChars then Break;
      St := Byte(Buf[2 * K + 2]);
      if St <> RunStyle then
      begin
        Flush;
        RunStyle := St;
      end;
    end;
    Next := SciColumnAfter(Ch, Col, TabW, Cont);
    if Ch = #9 then Run := Run + StringOfChar(' ', Next - Col) else Run := Run + Ch;
    Col := Next;
  end;
  Flush;
  if Result = nil then AddTipRun(Result, ' ', ElementFore(EditorOptions.Colors, eePlainText), [], True);
end;

const
  StickyFoldKinds = [fkSection, fkType, fkRoutine, fkStatement, fkRegion];
  StickyMaxDepth = 200;      // the scopes followed outwards at most (a guard)

{ the first lines of the scopes around the document line Line that begin above it and go on after it,
  the outer one first, a line once. A Pascal text's from its block structure: the sections, types,
  routines, statement blocks and regions - a routine's body not as a scope of its own (it ends with
  the routine), a block whose first line is a bare begin by the line before it that opens it (if ...
  then, for ... do, else). Another language's from its lexer's folding. }
function TSciEdit.StickyScopes(Line: Integer): TSciStickyLines;
type
  TScope = record
    Head, Last: Integer;
    Kind: TPasFoldKind;
  end;
var
  Scopes: array of TScope;
  N, I, K, P, Head, Count: Integer;
  T: TScope;
  F: TPasFold;
  S: string;

  procedure Add(AHead, ALast: Integer; AKind: TPasFoldKind);
  begin
    if N = Length(Scopes) then SetLength(Scopes, 2 * N + 8);
    Scopes[N].Head := AHead;
    Scopes[N].Last := ALast;
    Scopes[N].Kind := AKind;
    Inc(N);
  end;

begin
  Result := nil;
  if not Ready or (Line <= 0) then Exit;
  N := 0;
  if FLanguage = slPascal then
  begin
    if FBlocks = nil then Exit;
    for I := 0 to FBlocks.FoldCount - 1 do
    begin
      F := FBlocks.Folds[I];
      if not (F.Kind in StickyFoldKinds) or (F.Line >= Line) or (F.LastLine <= Line) then Continue;
      Head := F.Line;
      { a bare begin: the line that opens it, when that one does not end a statement }
      if (F.Kind = fkStatement) and SameText(Trim(GetLineText(Head)), 'begin') then
      begin
        P := Head - 1;
        while (P >= 0) and (Trim(GetLineText(P)) = '') do Dec(P);
        if P >= 0 then
        begin
          S := Trim(GetLineText(P));
          if (S <> '') and (S[Length(S)] <> ';') then Head := P;
        end;
      end;
      Add(Head, F.LastLine, F.Kind);
    end;
    { outer first: by the first line, then the longer one }
    for I := 1 to N - 1 do
    begin
      T := Scopes[I];
      K := I - 1;
      while (K >= 0) and ((Scopes[K].Head > T.Head) or ((Scopes[K].Head = T.Head) and (Scopes[K].Last < T.Last))) do
      begin
        Scopes[K + 1] := Scopes[K];
        Dec(K);
      end;
      Scopes[K + 1] := T;
    end;
  end
  else
  begin
    { the lexer's folds: the headers around the line, inside out }
    Count := 0;
    P := Sci(SCI_GETFOLDPARENT, Line);
    while (P >= 0) and (Count < StickyMaxDepth) do
    begin
      K := Sci(SCI_GETLASTCHILD, P, -1);
      if K > Line then Add(P, K, fkStatement);
      P := Sci(SCI_GETFOLDPARENT, P);
      Inc(Count);
    end;
    for I := 0 to N div 2 - 1 do
    begin
      T := Scopes[I];
      Scopes[I] := Scopes[N - 1 - I];
      Scopes[N - 1 - I] := T;
    end;
  end;
  { a line once; a routine's body (a statement block that ends where the routine does) is no scope }
  SetLength(Result, N);
  K := 0;
  for I := 0 to N - 1 do
  begin
    if (K > 0) and (Result[K - 1] = Scopes[I].Head) then Continue;
    if (I > 0) and (Scopes[I].Kind = fkStatement) and (Scopes[I - 1].Kind = fkRoutine) and
      (Scopes[I].Last = Scopes[I - 1].Last) then
      Continue;
    Result[K] := Scopes[I].Head;
    Inc(K);
  end;
  SetLength(Result, K);
end;

{ the sticky lines over the view: the scopes of the first line the strip leaves in view, as many as
  cover the lines above it - with Max at most, the inner ones then }
function TSciEdit.StickyLines(Max: Integer): TSciStickyLines;
var
  First, Count, N, L: Integer;
  C: TSciStickyLines;
begin
  Result := nil;
  if not Ready or (Max <= 0) then Exit;
  First := Sci(SCI_GETFIRSTVISIBLELINE);
  Count := LineCount;
  N := 0;
  while True do
  begin
    L := Sci(SCI_DOCLINEFROMVISIBLE, First + N);
    if (L < 0) or (L >= Count) then Exit;
    C := StickyScopes(L);
    if Length(C) <= N then
    begin
      Result := C;
      Exit;
    end;
    if N = Max then
    begin
      Result := System.Copy(C, Length(C) - Max, Max);
      Exit;
    end;
    Inc(N);
  end;
end;

{ a string Scintilla gives (its length first, then its bytes) }
function TSciEdit.SciStr(Msg: Cardinal; W: Cardinal): string;
var
  N: Integer;
begin
  N := Sci(Msg, W, 0);
  SetLength(Result, Max(N, 0));
  if N > 0 then Sci(Msg, W, Integer(PChar(Result)));
end;

function TSciEdit.Sci(Msg: Cardinal; W: Cardinal; L: Integer): Integer;
begin
  if (FDirectPtr <> nil) or Attach then
    Result := FDirectFn(FDirectPtr, Msg, W, L)
  else
    Result := 0;
end;

function TSciEdit.SciS(Msg: Cardinal; W: Cardinal; const S: string): Integer;
begin
  Result := Sci(Msg, W, Integer(PChar(S)));
end;

{ the window that shows it: not the worker }
function TSciEdit.Shown: Boolean;
begin
  Result := (FWindow <> nil) and not FWindow.FWorker;
end;

function TSciEdit.Focused: Boolean;
begin
  Result := Shown and FWindow.Focused;
end;

function TSciEdit.CanFocus: Boolean;
begin
  Result := Shown and FWindow.CanFocus;
end;

procedure TSciEdit.SetFocus;
begin
  if CanFocus then FWindow.SetFocus;
end;

function TSciEdit.Handle: HWND;
begin
  if (FWindow <> nil) and FWindow.HandleAllocated then Result := FWindow.Handle else Result := 0;
end;

function TSciEdit.ClientToScreen(const P: TPoint): TPoint;
begin
  if FWindow <> nil then Result := FWindow.ClientToScreen(P) else Result := P;
end;

function TSciEdit.ClientWidth: Integer;
begin
  if FWindow <> nil then Result := FWindow.ClientWidth else Result := 0;
end;

procedure TSciEdit.Invalidate;
begin
  if Shown then FWindow.Invalidate;
end;

procedure TSciEdit.SetProp(const Key, Value: string);
begin
  { PChar('1') on a one-character literal would cast the ordinal: always go through strings }
  Sci(SCI_SETPROPERTY, Cardinal(PChar(Key)), Integer(PChar(Value)));
end;

{ the x where the text area starts in the window: the margins' widths and the padding after them }
function TSciEdit.TextAreaLeft: Integer;
var
  I: Integer;
begin
  Result := Sci(SCI_GETMARGINLEFT);
  for I := 0 to Sci(SCI_GETMARGINS) - 1 do Inc(Result, Sci(SCI_GETMARGINWIDTHN, I));
end;

function TSciEdit.SpaceWidth: Integer;
begin
  Result := SciS(SCI_TEXTWIDTH, STYLE_DEFAULT, ' ');
end;

{ --- the scroll bars (SdSciScroll) --- }

{ as Scintilla's own: the vertical bar always, its last position as Cursor beyond EOF says; the
  horizontal one while the widest line shown does not fit (no wrapping). Scintilla tracks the
  widest line only while its own horizontal bar is on: the scroll width grows here, from the
  lines in view (their ends, and room for the caret after them) }
procedure TSciEdit.BarInfo(Bar: TSciBar; var Info: TSciScrollInfo);
var
  Text, D, Line, Lines, W, Widest, X0: Integer;
begin
  if not Assigned(FDirectFn) then Exit;
  if Bar = sbVert then
  begin
    Info.Visible := True;
    Info.Page := Sci(SCI_LINESONSCREEN);
    Info.Pos := Sci(SCI_GETFIRSTVISIBLELINE);
    Info.Max := Sci(SCI_VISIBLEFROMDOCLINE, Sci(SCI_GETLINECOUNT));
    if Sci(SCI_GETENDATLASTLINE) <> 0 then Dec(Info.Max, Info.Page) else Dec(Info.Max);
    if Info.Max < 0 then Info.Max := 0;
  end
  else
  begin
    if Sci(SCI_GETWRAPMODE) = SC_WRAP_NONE then
    begin
      { unwrapped, every line starts at the same x: one line's start measures all }
      Widest := 0;
      X0 := MaxInt;
      Lines := Sci(SCI_GETLINECOUNT);
      for D := Sci(SCI_GETFIRSTVISIBLELINE) to Sci(SCI_GETFIRSTVISIBLELINE) + Sci(SCI_LINESONSCREEN) do
      begin
        Line := Sci(SCI_DOCLINEFROMVISIBLE, D);
        if Line >= Lines then Break;
        if X0 = MaxInt then X0 := Sci(SCI_POINTXFROMPOSITION, 0, Sci(SCI_POSITIONFROMLINE, Line));
        W := Sci(SCI_POINTXFROMPOSITION, 0, Sci(SCI_GETLINEENDPOSITION, Line)) - X0;
        if W > Widest then Widest := W;
      end;
      Inc(Widest, Sci(SCI_TEXTWIDTH, STYLE_DEFAULT, Integer(PChar('  '))));
      if Widest > Sci(SCI_GETSCROLLWIDTH) then Sci(SCI_SETSCROLLWIDTH, Widest);
    end;
    Text := ClientWidth - TextAreaLeft - Sci(SCI_GETMARGINRIGHT);
    if Text < 1 then Text := 1;
    Info.Page := Text;
    Info.Pos := Sci(SCI_GETXOFFSET);
    Info.Max := Sci(SCI_GETSCROLLWIDTH) - Text;
    if Info.Max < Info.Pos then Info.Max := Info.Pos;
    Info.Visible := (Info.Max > 0) and (Sci(SCI_GETWRAPMODE) = SC_WRAP_NONE);
    if Info.Max < 0 then Info.Max := 0;
  end;
end;

function TSciEdit.ScrollPos: TPoint;
begin
  Result := Point(Sci(SCI_GETXOFFSET), Sci(SCI_GETFIRSTVISIBLELINE));
end;

procedure TSciEdit.BarScroll(Bar: TSciBar; Action: TSciScrollAction; Pos: Integer);
var
  Page: Integer;
begin
  if Bar = sbVert then
  begin
    Page := Sci(SCI_LINESONSCREEN) - 1;
    if Page < 1 then Page := 1;
    case Action of
      saLineBack: Sci(SCI_LINESCROLL, 0, -1);
      saLineOn: Sci(SCI_LINESCROLL, 0, 1);
      saPageBack: Sci(SCI_LINESCROLL, 0, -Page);
      saPageOn: Sci(SCI_LINESCROLL, 0, Page);
      saTo: Sci(SCI_SETFIRSTVISIBLELINE, Pos);
    end;
  end
  else
  begin
    Page := ClientWidth div 2;
    case Action of
      saLineBack: Sci(SCI_LINESCROLL, Cardinal(-1), 0);
      saLineOn: Sci(SCI_LINESCROLL, 1, 0);
      saPageBack: Sci(SCI_SETXOFFSET, Cardinal(Max(0, Sci(SCI_GETXOFFSET) - Page)));
      saPageOn: Sci(SCI_SETXOFFSET, Cardinal(Sci(SCI_GETXOFFSET) + Page));
      saTo: Sci(SCI_SETXOFFSET, Cardinal(Pos));
    end;
  end;
end;

{ --- the window's messages for the editor it shows (TSciWindow) --- }

{ WM_CHAR: False - the character goes (a key the editor took typed it) }
function TSciEdit.CharArrives(Ch: Word): Boolean;
begin
  Result := False;
  if (FSwallowTab and (Ch = VK_TAB)) or (FSwallowBack and (Ch = VK_BACK)) then
  begin
    FSwallowTab := False;
    FSwallowBack := False;
    Exit;
  end;
  FSwallowTab := False;
  FSwallowBack := False;
  { swallow control characters produced by unassigned Ctrl+key combinations }
  if (Ch < 32) and not (Ch in [VK_TAB, VK_RETURN, 10, VK_BACK, VK_ESCAPE]) then
    Exit;
  { a keystroke macro being recorded: the character as the window got it (the key that typed it
    is not in the macro - KeyDispatched) }
  if (Ch >= 32) and Assigned(SciMacroChar) then SciMacroChar(Self, Char(Ch));
  UndoBoundary;
  Result := True;     // the window's KeyPress: OnKeyPress, then Auto-close pairs and Overwrite blocks
end;

{ after the page's key handler (its pop-ups and Incremental Search take characters first) }
procedure TSciEdit.KeyPress(var Key: Char);
var
  P: Integer;
begin
  if Assigned(FOnKeyPress) then FOnKeyPress(Self, Key);
  FPendingClose := #0;
  if (Key < ' ') or not Assigned(FDirectFn) then Exit;
  if AutoCloseChar(Key) then Exit;
  { Editor Options | Overwrite blocks off: what is typed goes in at the caret, the block stays }
  if not EditorOptions.OverwriteBlocks and (Sci(SCI_GETSELECTIONEMPTY) = 0) and (Sci(SCI_GETSELECTIONS) = 1) then
  begin
    P := Sci(SCI_GETCURRENTPOS);
    Sci(SCI_SETEMPTYSELECTION, P);
  end;
end;

{ Editor Options | Undo limit (Delphi's: the number of undo steps). Scintilla keeps everything:
  when the history has a good deal more steps than the limit, its oldest steps go - the history
  is read out (SCI_GETUNDOACTION*) and pushed again without them (SCI_PUSHUNDOACTIONTYPE), with
  the save, detach, tentative and current points moved along. A step ends at an action without
  the coalesce flag (). The message (WM_SCITRIMUNDO) goes to the window: it may show another
  editor by then, whose history has nothing to trim (FTrimPending) }
procedure TSciEdit.TrimUndo;
const
  Coalesce = $100;
type
  TAct = record
    Kind, Pos: Integer;
    Text: string;
  end;
var
  Count, Limit, Steps, I, Cut, Len, SavePt, Detach, Tentative, Current: Integer;
  Acts: array of TAct;

  function Moved(P: Integer): Integer;
  begin
    if P < 0 then Result := P
    else if P < Cut then Result := -1
    else Result := P - Cut;
  end;

begin
  if not FTrimPending then Exit;
  FTrimPending := False;
  if not Ready then Exit;
  Limit := EditorOptions.UndoLimit;
  Count := Sci(SCI_GETUNDOACTIONS);
  if (Limit <= 0) or (Count <= Limit) or (Sci(SCI_GETUNDOCURRENT) < Count) then Exit;
  { the steps, counted from the newest; trimmed only well past the limit (it is work) }
  Steps := 0;
  Cut := -1;
  for I := Count - 1 downto 0 do
    if (I = 0) or (Sci(SCI_GETUNDOACTIONTYPE, I - 1) and Coalesce = 0) then
    begin
      Inc(Steps);
      if Steps = Limit then Cut := I;
    end;
  if (Cut <= 0) or (Steps <= Limit + Max(16, Limit div 8)) then Exit;
  SetLength(Acts, Count - Cut);
  for I := Cut to Count - 1 do
    with Acts[I - Cut] do
    begin
      Kind := Sci(SCI_GETUNDOACTIONTYPE, I);
      Pos := Sci(SCI_GETUNDOACTIONPOSITION, I);
      Len := Sci(SCI_GETUNDOACTIONTEXT, I, 0);
      SetLength(Text, Len);
      if Len > 0 then Sci(SCI_GETUNDOACTIONTEXT, I, Integer(PChar(Text)));
    end;
  SavePt := Moved(Sci(SCI_GETUNDOSAVEPOINT));
  Detach := Moved(Sci(SCI_GETUNDODETACH));
  Tentative := Moved(Sci(SCI_GETUNDOTENTATIVE));
  Current := Count - Cut;
  Sci(SCI_EMPTYUNDOBUFFER);
  for I := 0 to High(Acts) do
  begin
    Sci(SCI_PUSHUNDOACTIONTYPE, Acts[I].Kind, Acts[I].Pos);
    SciS(SCI_CHANGELASTUNDOACTIONTEXT, Length(Acts[I].Text), Acts[I].Text);
  end;
  Sci(SCI_SETUNDOSAVEPOINT, Cardinal(SavePt));
  Sci(SCI_SETUNDODETACH, Cardinal(Detach));
  Sci(SCI_SETUNDOTENTATIVE, Cardinal(Tentative));
  Sci(SCI_SETUNDOCURRENT, Current);
end;

{ Editor Options | Group undo off: every keystroke is an undo step of its own (Scintilla joins
  what is typed in a row; an empty undo action between two keys ends that) }
procedure TSciEdit.UndoBoundary;
begin
  if not EditorOptions.GroupUndo and Assigned(FDirectFn) then
  begin
    Sci(SCI_BEGINUNDOACTION);
    Sci(SCI_ENDUNDOACTION);
  end;
end;

{ WM_KEYDOWN, before the window handles it }
procedure TSciEdit.KeyArrives(Key: Word);
begin
  if Key in [VK_BACK, VK_DELETE] then UndoBoundary;
  if (Key in [VK_PRIOR..VK_DOWN]) and (GetKeyState(VK_SHIFT) >= 0) and
    (Sci(SCI_GETMOVEEXTENDSSELECTION) = 0) then KeepBlock;
end;

{ Delphi's smart tab: the caret goes to the column where the next word of the nearest non-blank
  line above starts (blanks or tabs are inserted up to it); False when there is none (a plain tab
  then) or a block is selected }
function TSciEdit.SmartTab: Boolean;
var
  Line, Col, L, P, LineEnd, Target, Tab, Next: Integer;
  S: string;
begin
  Result := False;
  if not Assigned(FDirectFn) or (Sci(SCI_GETSELECTIONEMPTY) = 0) then Exit;
  P := Sci(SCI_GETCURRENTPOS);
  Line := Sci(SCI_LINEFROMPOSITION, P);
  Col := Sci(SCI_GETCOLUMN, P);           // display columns: tabs to their stops, a character one
  L := Line - 1;
  while (L >= 0) and LineBlank(L) do Dec(L);
  if L < 0 then Exit;
  { the first word of that line that starts right of the caret's column: a character that is
    no blank after a blank (blanks are single bytes in every encoding) }
  Target := -1;
  P := Sci(SCI_FINDCOLUMN, L, Col);
  LineEnd := LineEndPos(L);
  while P < LineEnd do
  begin
    Next := Sci(SCI_POSITIONAFTER, P);
    if (Next >= LineEnd) or (Next <= P) then Break;
    if (CharAt(P) in [' ', #9]) and not (CharAt(Next) in [' ', #9]) and
      (Sci(SCI_GETCOLUMN, Next) > Col) then
    begin
      Target := Sci(SCI_GETCOLUMN, Next);
      Break;
    end;
    P := Next;
  end;
  if Target <= Col then Exit;
  { blanks up to it; Optimal fill (and Use tab character) fill with tabs first }
  S := '';
  if FFileType.UseTabChar or FFileType.OptimalFill then
  begin
    Tab := Sci(SCI_GETTABWIDTH);
    if Tab > 0 then
      while (Col div Tab + 1) * Tab <= Target do
      begin
        S := S + #9;
        Col := (Col div Tab + 1) * Tab;
      end;
  end;
  SciS(SCI_REPLACESEL, 0, S + StringOfChar(' ', Target - Col));
  Result := True;
end;

{ WM_LBUTTONDOWN: True - the editor took the press (the window passes it on to Scintilla else) }
function TSciEdit.MouseDownArrives(Keys, X, Y: Integer): Boolean;
var
  P, S, E, Line: Integer;
  AtEnd: Boolean;
begin
  Result := True;
  { a lens clicked: its places }
  if (Keys and (MK_CONTROL or MK_SHIFT) = 0) and Assigned(FOnLensClick) and LensAt(X, Y, Line, AtEnd) then
  begin
    FOnLensClick(Self, Line, AtEnd, X, Y);
    Exit;
  end;
  { Typing | Ctrl+Alt+click: one more caret where the text is clicked }
  if (Keys and MK_CONTROL <> 0) and (GetKeyState(VK_MENU) < 0) and EditorOptions.CaretClick and Ready then
  begin
    if X >= TextAreaLeft then
    begin
      if not Focused and CanFocus then SetFocus;
      P := Sci(SCI_POSITIONFROMPOINT, X, Y);
      Sci(SCI_ADDSELECTION, P, P);
      Exit;
    end;
  end;
  { Persistent blocks: a click elsewhere keeps the selection as the block }
  if Keys and MK_SHIFT = 0 then KeepBlock;
  if (Keys and MK_CONTROL <> 0) and (Keys and MK_SHIFT = 0) and
    (GetKeyState(VK_MENU) >= 0) and Assigned(FOnCtrlClick) then
  begin
    P := PosFromPoint(X, Y);
    if LinkWordAt(P, S, E) then
    begin
      ClearLink;
      if not Focused and CanFocus then SetFocus;
      FOnCtrlClick(Self, P);
      Exit;
    end;
  end;
  Result := False;
end;

{ --- Ctrl+click navigation: while Ctrl is held, the identifier under the mouse is a link
      (blue underline) and the pointer is the link hand, as in the Delphi editor --- }

procedure TSciEdit.RefreshCursor;
var
  P: TPoint;
begin
  { the pointer follows the link state at once, not at the next mouse move }
  if not Shown or not FWindow.HandleAllocated then Exit;
  GetCursorPos(P);
  if WindowFromPoint(P) = FWindow.Handle then
    FWindow.Perform(WM_SETCURSOR, FWindow.Handle, MakeLong(Word(FWindow.Perform(WM_NCHITTEST, 0,
      MakeLong(P.X, P.Y))), WM_MOUSEMOVE));
end;

procedure TSciEdit.ShowLink(S, E: Integer);
begin
  { blue and underlined, like a hyperlink; S < 0 removes it }
  ClearIndicator(IND_LINK);
  if S >= 0 then FillIndicator(IND_LINK, S, E - S);
  ClearIndicator(IND_LINKTEXT);
  if S >= 0 then FillIndicator(IND_LINKTEXT, S, E - S);
  FLinkStart := S;
  FLinkEnd := E;
  RefreshCursor;
end;

procedure TSciEdit.ClearLink;
begin
  if FLinkStart >= 0 then ShowLink(-1, -1);
end;

{ a word of code at P (S..E) that Ctrl makes a link: not in a comment or a string }
function TSciEdit.LinkWordAt(P: Integer; out S, E: Integer): Boolean;
begin
  Result := (P >= 0) and (WordAt(P, S, E) <> '') and not IsCommentOrString(P);
end;

procedure TSciEdit.LinkAtPoint(X, Y: Integer);
var
  P, S, E: Integer;
begin
  P := PosFromPoint(X, Y);
  if LinkWordAt(P, S, E) then
  begin
    if (S <> FLinkStart) or (E <> FLinkEnd) then ShowLink(S, E);
  end
  else
    ClearLink;
end;

{ WM_SETCURSOR: True - over the text while a link is showing, the link hand instead of
  Scintilla's I-beam (set here) }
function TSciEdit.LinkCursor(HitTest: Integer): Boolean;
begin
  FHandCursor := ((FLinkStart >= 0) or FLensHover) and (HitTest = HTCLIENT);
  Result := FHandCursor;
  if Result then HandCursor;
end;

{ the pointer is the link hand }
procedure TSciEdit.HandCursor;
begin
  Windows.SetCursor(Screen.Cursors[crHandPoint]);
end;

{ a press of the left button on a sample, for OnSampleClick: its margin by the margins' widths
  (left to right in their order), else the text's character under it (none beyond a line's
  end), and its line }
function TSciEdit.MarginAt(X: Integer): Integer;
var
  M, Right: Integer;
begin
  Result := -1;
  Right := 0;
  for M := MARGIN_NUMBERS to MARGIN_FOLD do
  begin
    Inc(Right, Sci(SCI_GETMARGINWIDTHN, M));
    if (Result < 0) and (X < Right) then Result := M;
  end;
end;

procedure TSciEdit.SampleClicked(X, Y: Integer);
var
  Margin, P, Line: Integer;
  AtEnd: Boolean;
begin
  if not Assigned(FOnSampleClick) then Exit;
  if LensAt(X, Y, Line, AtEnd) then
  begin
    FOnSampleClick(Self, -1, Line, SampleLens);
    Exit;
  end;
  if LineValuesAt(X, Y, Line) then
  begin
    FOnSampleClick(Self, -1, Line, SampleValues);
    Exit;
  end;
  Margin := MarginAt(X);
  Line := LineFromPos(Sci(SCI_POSITIONFROMPOINT, X, Y));
  if Margin < 0 then P := Sci(SCI_POSITIONFROMPOINTCLOSE, X, Y) else P := -1;
  FOnSampleClick(Self, P, Line, Margin);
end;

{ WM_MOUSEMOVE, before the window handles it: the link of Ctrl+click and the lens under the pointer. True: one is -
  the pointer is the hand, and Scintilla does not get the move (it would show its own pointer first) }
function TSciEdit.MouseMoved(Keys, X, Y: Integer): Boolean;
var
  Line: Integer;
  AtEnd, Hover: Boolean;
begin
  Hover := (Keys and (MK_LBUTTON or MK_CONTROL or MK_SHIFT) = 0) and Assigned(FOnLensClick) and LensAt(X, Y, Line, AtEnd);
  if Hover <> FLensHover then
  begin
    FLensHover := Hover;
    RefreshCursor;
  end;
  if (Keys and MK_CONTROL <> 0) and (Keys and (MK_LBUTTON or MK_SHIFT) = 0) and
    (GetKeyState(VK_MENU) >= 0) and Assigned(FOnCtrlClick) then
    LinkAtPoint(X, Y)
  else
    ClearLink;
  Result := (FLinkStart >= 0) or FLensHover;
  if Result then HandCursor;
end;

procedure TSciEdit.KeyDown(var Key: Word; Shift: TShiftState);
var
  P: TPoint;
begin
  if Assigned(FOnKeyDown) then FOnKeyDown(Self, Key, Shift);
  { Tab with Smart tab (Source Options): to the start of the next word of the line above - after
    the key handler (OnKeyDown), which may take the key: the completion list's Tab accepts }
  if (Key = VK_TAB) and (Shift * [ssShift, ssCtrl] = []) and FFileType.SmartTab and SmartTab then
  begin
    FSwallowTab := True;              // its WM_CHAR goes
    Key := 0;                         // Scintilla does not get it
  end;
  { Auto-close pairs: Backspace between a bracket and the partner put in for it takes both }
  if (Key = VK_BACK) and (Shift * [ssCtrl, ssAlt] = []) and AutoCloseBack then
  begin
    FSwallowBack := True;
    Key := 0;
  end;
  { Esc: the find matches go (Scintilla's Esc drops the other carets) }
  if (Key = VK_ESCAPE) and (FFindText <> '') then MarkMatches('', False, False, False);
  { Ctrl pressed while the mouse rests on an identifier: the link appears without a mouse move }
  if (Key = VK_CONTROL) and (Shift * [ssShift, ssAlt, ssLeft] = []) and Assigned(FOnCtrlClick) and
    (Handle <> 0) then
  begin
    GetCursorPos(P);
    if WindowFromPoint(P) = Handle then
    begin
      Windows.ScreenToClient(Handle, P);
      LinkAtPoint(P.X, P.Y);
    end;
  end;
end;

function TSciEdit.LinkRange: string;
begin
  if FLinkStart >= 0 then Result := Format('%d-%d %s', [FLinkStart, FLinkEnd, GetRange(FLinkStart, FLinkEnd)])
  else Result := '';
  if FHandCursor then Result := Result + ' [hand]';
end;

{ a notification of the window while it shows the editor }
procedure TSciEdit.Notify(N: PSCNotification);
var
  Shift: TShiftState;
  L: Integer;
  Was: Boolean;
begin
  case N^.code of
    { no lexer (Scintilla's container lexing): an expert's highlighter styles the lines }
    SCN_STYLENEEDED:
      if FLanguage = slExpert then StyleNeeded(N^.position);
    SCN_CHARADDED:
      begin
        { Auto-close pairs: the partner of the bracket or quote just typed, after the caret }
        if (FPendingClose <> #0) and (N^.ch = Ord(FPendingOpen)) then
        begin
          L := CaretPos;
          InsertText(L, FPendingClose);
          FillIndicator(IND_AUTOCLOSE, L, 1);
          FAutoCloseLine := LineFromPos(L);
        end;
        FPendingClose := #0;
        if (N^.ch = 10) or ((N^.ch = 13) and (FEolMode = SC_EOL_CR)) then
        begin
          { the line just ended may end with a word to put under its block's opener }
          L := CaretLine - 1;
          if L >= 0 then
          begin
            L := LineEndPos(L);
            while (L > 0) and (CharAt(L - 1) in [' ', #9]) do Dec(L);
            TypedWordEnd(L);
          end;
          if FFileType.AutoIndent then
          begin
            DoAutoIndent;
            TypedLineEnd;
          end;
        end
        else if (N^.ch < 128) and not IdentTab[Chr(N^.ch)] then
          TypedWordEnd(CaretPos - 1);
        if Assigned(FOnCharAdded) then FOnCharAdded(Self, N^.ch);
      end;
    SCN_UPDATEUI:
      begin
        if FSyncOn then SyncEditUpdate(Self);
        if FLineForeDirty then RefreshLineColours;
        if FBlockShown and (Sci(SCI_GETSELECTIONEMPTY) = 0) then
        begin
          FBlockShown := False;
          PaintBlock;
        end;
        { a line block drawn without Persistent blocks is marked only while the caret is at one of
          its ends; a block an edit moved is drawn again (its ends follow Delphi's rule, the
          indicator Scintilla's) }
        if FBlockShown and not EditorOptions.PersistentBlocks and (FBlockMode = sbLine) and
          not CaretAtBlock then
        begin
          FBlockShown := False;
          PaintBlock;
        end;
        if FBlockPaint then
        begin
          FBlockPaint := False;
          if FBlockShown then PaintBlock;
        end;
        { the partners Auto-close pairs put in are forgotten when the caret leaves their line }
        if (FAutoCloseLine >= 0) and (CaretLine <> FAutoCloseLine) then
        begin
          ClearIndicator(IND_AUTOCLOSE);
          FAutoCloseLine := -1;
        end;
        UpdateLineMarks(False);
        if N^.updated and (SC_UPDATE_SELECTION or SC_UPDATE_CONTENT) <> 0 then UpdateMatching;
        if EditorOptions.HighlightOccurrences and not FSample and (N^.updated and SC_UPDATE_SELECTION <> 0) then
          UpdateOccurrences;
        if Assigned(FOnUpdateUI) then FOnUpdateUI(Self, N^.updated);
        { (the handler may have shown another editor in the window) }
        if Bars = nil then Exit;
        Bars.Update;
        { the caret's marker in the scroll bar }
        if EditorOptions.ScrollBarMarkers and (Sci(SCI_VISIBLEFROMDOCLINE, CaretLine) <> FWindow.FBarCaret) then
          Bars.Paint;
        { the minimap: the scrolling, the caret's line, the selections }
        if Map <> nil then Map.Update;
        { the sticky lines: the scopes of the lines now in view }
        FWindow.UpdateSticky(N^.updated);
        FWindow.UpdateSelButton;
        { a control laid into the text moves with it }
        PlaceInset;
      end;
    SCN_PAINTED:
      begin
        if Bars <> nil then Bars.Update;    // the lines, the widest line, the size: the bars follow
        if Map <> nil then Map.Update;
      end;
    SCN_MODIFIED:
      begin
        FTextValid := False;
        FText := '';
        { the text typed back to the saved one is not modified, nor one that leaves it again; the
          save point itself (undo, redo) is SCN_SAVEPOINTREACHED's }
        if Sci(SCI_GETMODIFY) <> 0 then
        begin
          Was := FAtSaved;
          FAtSaved := IsSavedText;
          if (FAtSaved <> Was) and Assigned(FOnSavePointChange) then FOnSavePointChange(Self);
        end;
        if Map <> nil then Map.Changed;
        if N^.linesAdded <> 0 then
        begin
          SetupLineNumbers(False);    // the other margins stay as they are
          { the annotations moved with their lines: the next SyncAnnotations looks at every line }
          FAnnoMoved[False] := True;
          FAnnoMoved[True] := True;
          { the lines' margin texts moved with them, new lines have none: written again at
            SCN_UPDATEUI (not here: margin text is the document's, changed in its notification) }
          FNumFirst := -1;
        end;
        if N^.modificationType and SC_MOD_INSERTTEXT <> 0 then
        begin
          AdjustBlock(N^.position, N^.length, True);
          MoveGuides(N^.position, N^.length, N^.linesAdded, True);
        end
        else if N^.modificationType and SC_MOD_DELETETEXT <> 0 then
        begin
          AdjustBlock(N^.position, N^.length, False);
          MoveGuides(N^.position, N^.length, N^.linesAdded, False);
        end;
        { Editor Options | Undo limit: after a change made by typing (not in this notification) }
        if (N^.modificationType and SC_PERFORMED_USER <> 0) and (EditorOptions.UndoLimit > 0) and
          not FTrimPending and (Handle <> 0) then
        begin
          FTrimPending := True;
          PostMessage(Handle, WM_SCITRIMUNDO, 0, 0);
        end;
        { (not SCI_MARKERNEXT here: once a line had any marker it walks every line, at each
          keystroke) }
        if FLineMarks then FLineForeDirty := True;
        { the highlights that follow the text are made again after a pause }
        FBlocksStale := True;
        FChangedAt := GetTickCount;
        FMarksDirty := True;
        if FFindText <> '' then FFindStale := True;
        ScheduleIdle;
        if (FInset <> nil) and (N^.linesAdded <> 0) then
          FInset.LinesChanged(N^.position, N^.linesAdded, N^.modificationType and SC_MOD_INSERTTEXT <> 0);
        if Assigned(FOnModified) then
          FOnModified(Self, N^.modificationType, N^.position, N^.length, N^.linesAdded);
      end;
    SCN_SAVEPOINTREACHED, SCN_SAVEPOINTLEFT:
      begin
        { an edit that leaves the save point says so after the text changed and before its
          SCN_MODIFIED: the text read last is no longer the document's }
        if N^.code = SCN_SAVEPOINTLEFT then
        begin
          FTextValid := False;
          FText := '';
          FAtSaved := IsSavedText;
        end
        else
          FAtSaved := False;           // Scintilla's own save point: not modified by itself
        if Assigned(FOnSavePointChange) then FOnSavePointChange(Self);
      end;
    { Editor Options | Double click line: the line, not the word }
    SCN_DOUBLECLICK:
      if EditorOptions.DoubleClickLine and (N^.line >= 0) then
        Sci(SCI_SETSEL, PosFromLine(N^.line), LineEndPos(N^.line));
    SCN_MARGINCLICK:
      begin
        Shift := [];
        if N^.modifiers and SCMOD_SHIFT <> 0 then Include(Shift, ssShift);
        if N^.modifiers and SCMOD_CTRL <> 0 then Include(Shift, ssCtrl);
        if N^.modifiers and SCMOD_ALT <> 0 then Include(Shift, ssAlt);
        if Assigned(FOnMarginClick) then
          FOnMarginClick(Self, N^.margin, Sci(SCI_LINEFROMPOSITION, N^.position), Shift);
      end;
    SCN_DWELLSTART:
      if Assigned(FOnDwellStart) then FOnDwellStart(Self, N^.position, N^.x, N^.y);
    SCN_DWELLEND:
      if Assigned(FOnDwellEnd) then FOnDwellEnd(Self);
    SCN_ZOOM:
      begin
        SetupMargins;
        { Ctrl+wheel on a file's editor: every file's editor takes the zoom (not a sample's) }
        L := Sci(SCI_GETZOOM);
        if Assigned(FOnZoom) and (L <> EditorOptions.Zoom) then
        begin
          EditorOptions.Zoom := L;
          FOnZoom(Self);
        end;
        PlaceInset;
      end;
  end;
end;

const
  MaxTokenLine = 1024;     // Delphi 6's editor kernel tokenizes this much of a line, the rest is plain
  CodePlainText = 14;      // ToolsAPI's SyntaxOff: the Color page's Plain text
  { the theme's element of each code of an expert's highlighter (ToolsAPI's atWhiteSpace ..
    atScripts): the Pascal element nearest to it - floats and octals are numbers, HTML's tags
    reserved words, its attributes' names identifiers and their values strings; an illegal
    character, a script, 18, 19 and 24 .. 31 plain text }
  ExpertElements: array[0..31] of TEditorElement = (eePlainText, eeComment, eeReservedWord,
    eeIdentifier, eeSymbol, eeString, eeNumber, eeNumber, eeNumber, eeHex, eeCharacter,
    eeDirective, eePlainText, eeAssembler, eePlainText, eeSelection, eeSearchMatch,
    eeHotLink, eePlainText, eePlainText, eeReservedWord, eeIdentifier, eeString, eePlainText,
    eePlainText, eePlainText, eePlainText, eePlainText, eePlainText, eePlainText, eePlainText,
    eePlainText);

{ The lines from the first one not styled yet to the one of EndPos, as Delphi 6's editor kernel
  asks an expert's highlighter for them. Delphi 6's Open Tools API has no highlighter service and
  this build never reports slExpert, so the text is styled plain here - kept, because the file
  type's language may name one of Delphi's own highlighters. }
procedure TSciEdit.StyleNeeded(EndPos: Integer);
var
  L, First, Last, Lines, S, E, N, Next: Integer;
begin
  Lines := LineCount;
  First := LineFromPos(Sci(SCI_GETENDSTYLED));
  Last := LineFromPos(EndPos);
  for L := First to Last do
  begin
    S := PosFromLine(L);
    E := LineEndPos(L);
    if L + 1 < Lines then Next := PosFromLine(L + 1) else Next := TextLength;
    N := E - S;
    if N > MaxTokenLine then N := MaxTokenLine;
    Sci(SCI_STARTSTYLING, S);
    if N > 0 then Sci(SCI_SETSTYLING, N, CodePlainText);
    if Next - S - N > 0 then Sci(SCI_SETSTYLING, Next - S - N, CodePlainText);
    Sci(SCI_SETLINESTATE, L, 0);
  end;
end;

{ --- the key mapping (SdKeymaps) and the block --- }

{ the key types a character the editor takes as text (TranslateMessage makes a WM_CHAR of 32 or
  more): no Ctrl and no Alt, or both (AltGr), on a key of the layout that has a character }
function TypesChar(Key: Word; Shift: TShiftState): Boolean;
const
  MAPVK_VK_TO_CHAR = 2;
begin
  Result := ((Shift * [ssCtrl, ssAlt] = []) or (Shift * [ssCtrl, ssAlt] = [ssCtrl, ssAlt])) and
    (MapVirtualKey(Key, MAPVK_VK_TO_CHAR) >= 32);
end;

{ A key handled while a keystroke macro records (Delphi 6's rule): it goes into the macro when the
  editor handled it (the key mapping, an expert's binding, a menu's shortcut) or it types no
  character - a key that types one is recorded as that character (WMChar); the services add it
  only when the macro was recording before the key and still is, so the key that starts or stops
  the recording is not in it. }
procedure TSciEdit.KeyDispatched(Key: Word; Shift: TShiftState; Handled: Boolean);
begin
  if Assigned(SciMacroKeyEnd) then
    SciMacroKeyEnd(Self, Key, Shift, not (Key in [VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN, VK_CAPITAL]) and
      (Handled or not TypesChar(Key, Shift)));
end;

{ the keys and characters go to the window the document is in (the worker's too: a macro played
  on a file that is not shown) }
procedure TSciEdit.PlayKey(Key: Word; Shift: TShiftState);
var
  Old, KS: TKeyboardState;
  Data: Integer;
  W: TSciWindow;
begin
  if not Attach then Exit;
  W := FWindow;
  GetKeyboardState(Old);
  KS := Old;
  if ssShift in Shift then KS[VK_SHIFT] := $80 else KS[VK_SHIFT] := 0;
  if ssCtrl in Shift then KS[VK_CONTROL] := $80 else KS[VK_CONTROL] := 0;
  if ssAlt in Shift then KS[VK_MENU] := $80 else KS[VK_MENU] := 0;
  SetKeyboardState(KS);
  try
    Data := 1;
    if ssAlt in Shift then
    begin
      Data := Data or $20000000;
      if W.Perform(CN_SYSKEYDOWN, Key, Data) = 0 then W.Perform(WM_SYSKEYDOWN, Key, Data);
    end
    else if W.Perform(CN_KEYDOWN, Key, Data) = 0 then
    begin
      W.Perform(WM_KEYDOWN, Key, Data);
      { the control character the key types besides (TranslateMessage), as the editor gets it }
      if (Shift * [ssCtrl] = []) and ((Key = VK_RETURN) or (Key = VK_TAB) or (Key = VK_BACK) or (Key = VK_ESCAPE)) then
        W.Perform(WM_CHAR, MapVirtualKey(Key, 2), 1);
    end;
  finally
    SetKeyboardState(Old);
  end;
end;

procedure TSciEdit.PlayChar(Ch: Char);
begin
  if Attach then FWindow.Perform(WM_CHAR, Ord(Ch), 1);
end;

procedure TSciEdit.BeginKeyPlayback;
begin
  if Ready then Sci(SCI_BEGINUNDOACTION);
end;

procedure TSciEdit.EndKeyPlayback;
begin
  if Ready then Sci(SCI_ENDUNDOACTION);
end;

function TSciEdit.MenuCommand(const Command: string): Boolean;
begin
  Result := Assigned(SciMenuCommandHook) and SciMenuCommandHook(Self, Command);
end;

function TSciEdit.KeymapKey(Key: Word; Shift: TShiftState): Boolean;
var
  Cmd: TEdCmd;
  Arg: Integer;
  Hook: TSciKeyHookResult;
begin
  Result := False;
  if (Key in [VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN, VK_CAPITAL]) or not Ready then Exit;
  { Sync Edit: Tab / Shift+Tab go from name to name, Esc ends it }
  if FSyncOn and ((Shift = []) or (Shift = [ssShift])) and ((Key = VK_TAB) or (Key = VK_ESCAPE) and (Shift = [])) then
  begin
    if Key = VK_ESCAPE then
      SyncEditEnd
    else
    begin
      if Shift = [] then FSyncGroup := (FSyncGroup + 1) mod FSyncCount
      else FSyncGroup := (FSyncGroup + FSyncCount - 1) mod FSyncCount;
      SyncSelect(Self, FSyncGroup);
    end;
    Result := True;
    Exit;
  end;
  { the hook first - inside a chord too: an expert's sequence may begin with the chord's first key;
    a key it took ends the chord }
  Hook := khNone;
  if Assigned(SciKeyHook) then Hook := SciKeyHook(Self, Key, Shift, FKeyPrefix <> 0);
  if Hook = khHandled then
  begin
    FKeyPrefix := 0;
    Result := True;
    Exit;
  end;
  if Hook = khMenu then
  begin
    FKeyPrefix := 0;
    Exit;
  end;
  case KeymapLookup(Keymap(EditorOptions.Keymapping), FKeyPrefix, ShortCut(Key, Shift), Cmd, Arg) of
    kmPrefix: Result := True;
    kmCancel:
      begin
        MessageBeep(0);
        Result := True;
      end;
    kmCommand:
      begin
        ExecCommand(Cmd, Arg);
        Result := True;
      end;
  end;
  { handled in part: the key mapping had its turn, no menu shortcut follows }
  if Hook = khPassOn then Result := True;
end;

function TSciEdit.BlockRange(out A, B: Integer): Boolean;
begin
  A := SelStart;
  B := SelEnd;
  Result := B > A;
  if Result then Exit;
  Result := FBlockShown and (FBlockA >= 0) and (FBlockB > FBlockA);
  if Result then
  begin
    A := FBlockA;
    B := FBlockB;
  end;
end;

procedure TSciEdit.PaintBlock;
begin
  if not Ready then Exit;
  ClearIndicator(IND_BLOCK);
  if FBlockShown and (FBlockA >= 0) and (FBlockB > FBlockA) then
    FillIndicator(IND_BLOCK, FBlockA, FBlockB - FBlockA);
  PaintBlockShape;
end;

{ the block from A to B: with Persistent blocks drawn and kept, else the selection }
procedure TSciEdit.SetBlock(A, B: Integer);
begin
  NoteUserBlock;
  FBlockA := A;
  FBlockB := B;
  if (A < 0) or (B <= A) then Exit;
  if EditorOptions.PersistentBlocks then
  begin
    FBlockShown := True;
    Sci(SCI_SETEMPTYSELECTION, CaretPos);
    PaintBlock;
  end
  else
    Sci(SCI_SETSEL, A, B);
end;

{ Persistent blocks: the caret leaves a selection - it stays as the block }
procedure TSciEdit.KeepBlock;
var
  A, B: Integer;
begin
  if not EditorOptions.PersistentBlocks or not Ready or (Sci(SCI_GETSELECTIONEMPTY) <> 0) then Exit;
  A := SelStart;
  B := SelEnd;
  FBlockA := A;
  FBlockB := B;
  FBlockShown := True;
  Sci(SCI_SETEMPTYSELECTION, CaretPos);
  NoteUserBlock;
  PaintBlock;
end;

{ the block's ends follow the edits as Delphi 6's do (measured): text that goes in exactly at the
  block's start lands before it, at its end after it - an empty block's ends both go on -, a
  deletion takes an end inside it to its start. Scintilla moves the indicator by a rule of its own
  (text at the end of a range stays outside it; a line or column block covers other text): a
  drawn block is drawn again at the next update. }
procedure TSciEdit.AdjustBlock(Pos, Len: Integer; Inserted: Boolean);

  { AtEnd: the block's end - the larger of its ends }
  function Moved(P: Integer; AtEnd: Boolean): Integer;
  begin
    Result := P;
    if P < 0 then Exit;
    if Inserted then
    begin
      if (Pos < P) or ((Pos = P) and not AtEnd) then Inc(Result, Len);
    end
    else if Pos < P then
      Result := Max(Pos, P - Len);
  end;

var
  OldA, OldB: Integer;
begin
  OldA := FBlockA;
  OldB := FBlockB;
  FBlockA := Moved(OldA, OldA > OldB);
  FBlockB := Moved(OldB, OldB > OldA);
  if FBlockShown and ((FBlockMode <> sbNonInclusive) or (Inserted and (Pos = OldB))) then
    FBlockPaint := True;
  AdjustBlockImage(Pos, Len, Inserted);
end;

{ the case of A..B (CaseRange's: Windows' case mapping in the editor's encoding), the selection kept }
procedure TSciEdit.RangeCase(A, B: Integer; Upper: Boolean);
var
  S, E: Integer;
begin
  S := Sci(SCI_GETANCHOR);
  E := CaretPos;
  CaseRange(A, B, Ord(not Upper));
  Sci(SCI_SETSEL, S, E);
end;

procedure TSciEdit.LinesOf(A, B: Integer; out L1, L2: Integer);
begin
  L1 := LineFromPos(A);
  L2 := LineFromPos(B);
  if (L2 > L1) and (B = PosFromLine(L2)) then Dec(L2);
end;

{ the lines from A to B in by Delta columns (out: negative) - the file type's Block indent }
procedure TSciEdit.IndentLines(A, B, Delta: Integer);
var
  L, L1, L2: Integer;
begin
  LinesOf(A, B, L1, L2);
  BeginUndo;
  try
    for L := L1 to L2 do
      Sci(SCI_SETLINEINDENTATION, L, Max(0, Sci(SCI_GETLINEINDENTATION, L) + Delta));
  finally
    EndUndo;
  end;
end;

{ --- the buffer's block of the Open Tools API ---

  Delphi 6's editor keeps one block per buffer, apart from its cursor: a kind (TSciBlockMode), two
  ends - characters, which follow the edits - or a column block's two corners on the screen, which
  do not, and a hidden flag. The block Persistent blocks keeps (FBlockA / FBlockB, IND_BLOCK) is
  that block. Shown (PublishBlock): with Persistent blocks it is drawn; without them a marked
  block is the main selection - a line block is drawn (a line selection takes the caret to a
  line's end) -, one that is not marked is not shown.
  Scintilla's main selection is either the image the block calls left (FBlockSel, moved with the
  edits as Scintilla moves its selection) or newer: a selection then becomes the block (SyncBlock,
  at the next call), and without Persistent blocks a caret moved meanwhile collapses it, as
  Delphi's cursor keys do at once. }

function SameSelImage(const A, B: TSciSelImage): Boolean;
begin
  Result := (A.Mode = B.Mode) and (A.Anchor = B.Anchor) and (A.Caret = B.Caret) and
    (A.AnchorV = B.AnchorV) and (A.CaretV = B.CaretV);
end;

{ a column block's corners as its top-left and its bottom-right one }
function NormRows(const R: TRect): TRect;
begin
  Result.Left := Min(R.Left, R.Right);
  Result.Top := Min(R.Top, R.Bottom);
  Result.Right := Max(R.Left, R.Right);
  Result.Bottom := Max(R.Top, R.Bottom);
end;

function TSciEdit.SelImage: TSciSelImage;
var
  M: Integer;
begin
  Result.Mode := Sci(SCI_GETSELECTIONMODE);
  if Sci(SCI_SELECTIONISRECTANGLE) <> 0 then
  begin
    Result.Anchor := Sci(SCI_GETRECTANGULARSELECTIONANCHOR);
    Result.Caret := Sci(SCI_GETRECTANGULARSELECTIONCARET);
    Result.AnchorV := Sci(SCI_GETRECTANGULARSELECTIONANCHORVIRTUALSPACE);
    Result.CaretV := Sci(SCI_GETRECTANGULARSELECTIONCARETVIRTUALSPACE);
  end
  else
  begin
    M := Sci(SCI_GETMAINSELECTION);
    Result.Anchor := Sci(SCI_GETSELECTIONNANCHOR, M);
    Result.Caret := Sci(SCI_GETSELECTIONNCARET, M);
    Result.AnchorV := Sci(SCI_GETSELECTIONNANCHORVIRTUALSPACE, M);
    Result.CaretV := Sci(SCI_GETSELECTIONNCARETVIRTUALSPACE, M);
  end;
end;

{ FBlockSel moved by an edit as Scintilla moves its selection (SelectionRange.MoveForInsertDelete,
  before it sends SCN_MODIFIED): what a writer, the formatter or a completion changes is no move
  of the user's }
procedure TSciEdit.AdjustBlockImage(Pos, Len: Integer; Inserted: Boolean);

  procedure MoveEnd(var P, V: Integer; ForEqual: Boolean);
  var
    R: Integer;
  begin
    if Inserted then
    begin
      if P = Pos then
      begin
        { text that goes in at the place fills its virtual space first }
        R := Min(Len, V);
        Dec(V, R);
        Inc(P, R);
        if ForEqual then Inc(P, Len - R);
      end
      else if P > Pos then
        Inc(P, Len);
    end
    else
    begin
      if P = Pos then V := 0;
      if P > Pos then
        if P > Pos + Len then
          Dec(P, Len)
        else
        begin
          P := Pos;
          V := 0;
        end;
    end;
  end;

var
  CaretFirst, AnchorFirst: Boolean;
begin
  if FBlockSel.Caret < 0 then Exit;
  CaretFirst := FBlockSel.Caret < FBlockSel.Anchor;
  AnchorFirst := FBlockSel.Anchor < FBlockSel.Caret;
  MoveEnd(FBlockSel.Caret, FBlockSel.CaretV, CaretFirst);
  MoveEnd(FBlockSel.Anchor, FBlockSel.AnchorV, AnchorFirst);
end;

function TSciEdit.CaretVirt: Integer;
begin
  Result := Sci(SCI_GETSELECTIONNCARETVIRTUALSPACE, Sci(SCI_GETMAINSELECTION));
end;

{ the caret at P and V columns past it (virtual space at a line's end), the selection empty }
procedure TSciEdit.SetCaretAt(P, V: Integer);
begin
  Sci(SCI_SETEMPTYSELECTION, P);
  if V > 0 then
  begin
    Sci(SCI_SETSELECTIONNANCHORVIRTUALSPACE, 0, V);
    Sci(SCI_SETSELECTIONNCARETVIRTUALSPACE, 0, V);
  end;
end;

{ ... and the column it stands at chosen for the moves up and down }
procedure TSciEdit.PlaceCaret(P, V: Integer);
begin
  if P < 0 then P := 0;
  if P > TextLength then P := TextLength;
  SetCaretAt(P, V);
  Sci(SCI_CHOOSECARETX);
end;

procedure TSciEdit.ColumnPlace(Line, Col: Integer; out P, V: Integer);
var
  E: Integer;
begin
  P := Sci(SCI_FINDCOLUMN, Line, Col);
  V := 0;
  E := LineEndPos(Line);
  if P >= E then
  begin
    P := E;
    V := Max(0, Col - Sci(SCI_GETCOLUMN, E));
  end;
end;

{ Delphi's rule: a stream block needs its ends, a non-inclusive one the first before the second;
  a column block its corners (in any order: their rows and columns are sorted) }
function TSciEdit.BlockValid: Boolean;
begin
  case FBlockMode of
    sbColumn:
      Result := (FBlockRows.Left >= 0) and (FBlockRows.Top >= 0) and (FBlockRows.Right >= 0) and
        (FBlockRows.Bottom >= 0);
    sbNonInclusive:
      Result := (FBlockA >= 0) and (FBlockB > FBlockA);
  else
    Result := (FBlockA >= 0) and (FBlockB >= FBlockA);
  end;
end;

{ a column block's cell of position P with V virtual spaces after it: its line and display column }
procedure TSciEdit.PlaceCell(P, V: Integer; out Line, Col: Integer);
begin
  Line := LineFromPos(P);
  Col := Sci(SCI_GETCOLUMN, P) + V;
end;

{ the caret at one of the block's ends - a column block's: at one of its four corners (a stream
  block's end at a line's end takes a caret in the virtual space after it as well) }
function TSciEdit.CaretAtBlock: Boolean;
var
  P, L, C: Integer;
begin
  P := CaretPos;
  if FBlockMode = sbColumn then
  begin
    PlaceCell(P, CaretVirt, L, C);
    Result := ((L = FBlockRows.Top) or (L = FBlockRows.Bottom)) and
      ((C = FBlockRows.Left) or (C = FBlockRows.Right));
  end
  else
    Result := (P = FBlockA) or (P = FBlockB);
end;

{ Delphi's marked block: valid, not hidden, and Persistent blocks or the caret at the block }
function TSciEdit.BlockIsMarked: Boolean;
begin
  Result := not FBlockHidden and BlockValid and (EditorOptions.PersistentBlocks or CaretAtBlock);
end;

{ what a stream block takes (Delphi's adjustment by its kind): from the smaller end to the larger,
  an inclusive block with the character there (at a line's end its line break), a line block from
  the start of its first line to the start of the line after its last }
function TSciEdit.BlockSpan(out S, E: Integer): Boolean;
var
  L: Integer;
begin
  S := Min(FBlockA, FBlockB);
  E := Max(FBlockA, FBlockB);
  Result := S >= 0;
  if not Result then Exit;
  case FBlockMode of
    sbInclusive:
      E := Sci(SCI_POSITIONAFTER, E);
    sbLine:
      begin
        S := PosFromLine(LineFromPos(S));
        L := LineFromPos(E) + 1;
        if L < LineCount then E := PosFromLine(L) else E := TextLength;
      end;
  end;
end;

{ the lines of a column block that the text has }
function TSciEdit.BlockRowRange(out First, Last: Integer): Boolean;
var
  R: TRect;
begin
  R := NormRows(FBlockRows);
  First := R.Top;
  Last := Min(R.Bottom, LineCount - 1);
  Result := (First >= 0) and (First <= Last);
end;

{ a column block's part of a line: from its left column up to its right one (the edge, outside);
  False when the line has nothing there }
function TSciEdit.BlockRow(Line: Integer; out S, E: Integer): Boolean;
var
  R: TRect;
begin
  R := NormRows(FBlockRows);
  S := Sci(SCI_FINDCOLUMN, Line, R.Left);
  E := Sci(SCI_FINDCOLUMN, Line, R.Right);
  Result := E > S;
end;

{ Delphi's collapse: the block hidden, both its ends - a column block's corners - at P, V columns
  of virtual space past it }
procedure TSciEdit.CollapseBlockAt(P, V: Integer);
var
  L, C: Integer;
begin
  FBlockHidden := True;
  if FBlockMode = sbColumn then
  begin
    PlaceCell(P, V, L, C);
    FBlockRows := Rect(C, L, C, L);
  end
  else
  begin
    FBlockA := P;
    FBlockB := P;
  end;
  if FBlockShown then
  begin
    FBlockShown := False;
    PaintBlock;
  end;
end;

procedure TSciEdit.CollapseBlock;
begin
  CollapseBlockAt(CaretPos, CaretVirt);
end;

{ the main selection (Img) as the block: a rectangle a column block (its corners top-left and
  bottom-right), a line selection a line block, any other a non-inclusive block }
procedure TSciEdit.AdoptSelection(const Img: TSciSelImage);
var
  R: TRect;
begin
  case Img.Mode of
    SC_SEL_RECTANGLE, SC_SEL_THIN:
      begin
        R.Left := Sci(SCI_GETCOLUMN, Img.Anchor) + Img.AnchorV;
        R.Top := LineFromPos(Img.Anchor);
        if Img.Mode = SC_SEL_THIN then
          R.Right := R.Left
        else
          R.Right := Sci(SCI_GETCOLUMN, Img.Caret) + Img.CaretV;
        R.Bottom := LineFromPos(Img.Caret);
        FBlockMode := sbColumn;
        FBlockRows := NormRows(R);
        FBlockA := -1;
        FBlockB := -1;
      end;
    SC_SEL_LINES:
      begin
        FBlockMode := sbLine;
        FBlockA := Min(Img.Anchor, Img.Caret);
        FBlockB := Max(Img.Anchor, Img.Caret);
      end;
  else
    FBlockMode := sbNonInclusive;
    FBlockA := Min(Img.Anchor, Img.Caret);
    FBlockB := Max(Img.Anchor, Img.Caret);
  end;
  FBlockHidden := False;
  { the selection shows it (as at SCN_UPDATEUI) }
  if FBlockShown then
  begin
    FBlockShown := False;
    PaintBlock;
  end;
end;

{ the user's work since the last block call: a selection is the block, with its shape; without
  Persistent blocks a caret moved collapses the block at the caret the block calls left (Delphi
  collapses it at the cursor before the move); with them Ctrl+K H hides and shows it }
procedure TSciEdit.SyncBlock;
var
  Cur: TSciSelImage;
  Empty: Boolean;
begin
  Cur := SelImage;
  Empty := Sci(SCI_GETSELECTIONEMPTY) <> 0;
  if not SameSelImage(Cur, FBlockSel) then
  begin
    if not Empty then
      AdoptSelection(Cur)
    else if not EditorOptions.PersistentBlocks and not FBlockHidden and BlockValid then
    begin
      if FBlockSel.Caret >= 0 then CollapseBlockAt(FBlockSel.Caret, FBlockSel.CaretV)
      else CollapseBlock;
    end;
  end;
  if EditorOptions.PersistentBlocks and Empty and (FBlockShown <> FBlockShownLeft) then
    FBlockHidden := not FBlockShown;
  FBlockShownLeft := FBlockShown;
  FBlockSel := Cur;
end;

{ a block of the block commands (Ctrl+K, a selection Persistent blocks keeps): a stream block }
procedure TSciEdit.NoteUserBlock;
begin
  FBlockMode := sbNonInclusive;
  FBlockHidden := False;
  FBlockRows := Rect(-1, -1, -1, -1);
end;

{ the block shown as its state says, the caret where it is: with Persistent blocks drawn (unless
  hidden), the selection empty; without them a marked block is the selection - from its end
  (corner) opposite the caret -, a marked line block drawn, any other not shown }
procedure TSciEdit.PublishBlock;
var
  P, V, L, C, OL, OC, Other, OtherV: Integer;
  Shown, WasShown: Boolean;
begin
  P := CaretPos;
  V := CaretVirt;
  WasShown := FBlockShown;
  Shown := False;
  if EditorOptions.PersistentBlocks then
  begin
    Shown := not FBlockHidden;
    SetCaretAt(P, V);
  end
  else if not BlockIsMarked then
    SetCaretAt(P, V)
  else
    case FBlockMode of
      sbLine:
        begin
          Shown := True;
          SetCaretAt(P, V);
        end;
      sbColumn:
        begin
          PlaceCell(P, V, L, C);
          if L = FBlockRows.Top then OL := FBlockRows.Bottom else OL := FBlockRows.Top;
          if C = FBlockRows.Left then OC := FBlockRows.Right else OC := FBlockRows.Left;
          ColumnPlace(OL, OC, Other, OtherV);
          { a stream selection first: the rectangle takes its anchor and caret }
          Sci(SCI_SETEMPTYSELECTION, P);
          Sci(SCI_SETSELECTION, P, Other);
          Sci(SCI_CHANGESELECTIONMODE, SC_SEL_RECTANGLE);
          Sci(SCI_SETRECTANGULARSELECTIONANCHORVIRTUALSPACE, OtherV);
          Sci(SCI_SETRECTANGULARSELECTIONCARETVIRTUALSPACE, V);
        end;
    else
      if P = FBlockA then Other := FBlockB else Other := FBlockA;
      Sci(SCI_SETEMPTYSELECTION, P);
      Sci(SCI_SETSELECTION, P, Other);
      if V > 0 then Sci(SCI_SETSELECTIONNCARETVIRTUALSPACE, 0, V);
    end;
  FBlockShown := Shown;
  if Shown or WasShown then PaintBlock;
  FBlockShownLeft := FBlockShown;
  FBlockSel := SelImage;
end;

{ what a line, an inclusive or a column block adds to PaintBlock's FBlockA .. FBlockB: its lines,
  its last character, its rows (no virtual space: an indicator lies on text) }
procedure TSciEdit.PaintBlockShape;
var
  L, First, Last, S, E: Integer;
begin
  FBlockPaint := False;
  if not FBlockShown or not BlockValid then Exit;
  case FBlockMode of
    sbInclusive, sbLine:
      if BlockSpan(S, E) and (E > S) then FillIndicator(IND_BLOCK, S, E - S);
    sbColumn:
      if BlockRowRange(First, Last) then
        for L := First to Last do
          if BlockRow(L, S, E) then FillIndicator(IND_BLOCK, S, E - S);
  end;
end;

function TSciEdit.GetBufferBlock(out Blk: TSciBlock): Boolean;
begin
  Blk.Mode := sbNonInclusive;
  Blk.A := -1;
  Blk.B := -1;
  Blk.Rows := Rect(-1, -1, -1, -1);
  Blk.Hidden := True;
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  Blk.Mode := FBlockMode;
  Blk.A := FBlockA;
  Blk.B := FBlockB;
  Blk.Rows := FBlockRows;
  Blk.Hidden := FBlockHidden;
  Result := BlockValid;
end;

procedure TSciEdit.SetBufferBlock(const Blk: TSciBlock);
begin
  if not Ready then Exit;
  SyncBlock;
  FBlockMode := Blk.Mode;
  FBlockA := Max(-1, Blk.A);
  FBlockB := Max(-1, Blk.B);
  FBlockRows := Blk.Rows;
  FBlockHidden := Blk.Hidden;
  { a column block has no stream ends the drawing or the block commands could take }
  if (FBlockMode = sbColumn) and (FBlockA <> FBlockB) then
  begin
    FBlockA := -1;
    FBlockB := -1;
  end;
  PublishBlock;
end;

function TSciEdit.BlockMarked: Boolean;
begin
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  Result := BlockIsMarked;
end;

function TSciEdit.BlockMarkedSpan(out S, E: Integer): Boolean;
var
  R: TRect;
  First, Last: Integer;
begin
  S := 0;
  E := 0;
  Result := BlockMarked;
  if not Result then Exit;
  if FBlockMode = sbColumn then
  begin
    R := NormRows(FBlockRows);
    Result := BlockRowRange(First, Last);
    if not Result then Exit;
    S := Sci(SCI_FINDCOLUMN, First, R.Left);
    E := Sci(SCI_FINDCOLUMN, Last, R.Right);
  end
  else
    Result := BlockSpan(S, E);
  Result := Result and (E > S);
end;

function TSciEdit.InBlock(Line, Col: Integer): Boolean;
var
  S, E, P, V: Integer;
  R: TRect;
begin
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  if not BlockIsMarked then Exit;
  if FBlockMode = sbColumn then
  begin
    R := NormRows(FBlockRows);
    Result := (Line >= R.Top) and (Line <= R.Bottom) and (Col >= R.Left) and (Col < R.Right);
  end
  else if BlockSpan(S, E) then
  begin
    ColumnPlace(Line, Col, P, V);
    Result := (P >= S) and (P < E);
  end;
end;

{ Delphi's BeginBlock / EndBlock: the first or the second end (corner) at the caret, in no order;
  the block shown }
procedure TSciEdit.BlockSetEnd(First: Boolean);
var
  P, L, C: Integer;
begin
  if not Ready then Exit;
  SyncBlock;
  P := CaretPos;
  if FBlockMode = sbColumn then
  begin
    PlaceCell(P, CaretVirt, L, C);
    if First then
    begin
      FBlockRows.Left := C;
      FBlockRows.Top := L;
    end
    else
    begin
      FBlockRows.Right := C;
      FBlockRows.Bottom := L;
    end;
  end
  else if First then
    FBlockA := P
  else
    FBlockB := P;
  FBlockHidden := False;
  PublishBlock;
end;

{ Delphi's Reset: both ends of both kinds - the stream ends and the corners - at the caret, shown
  (valid when inclusive, line or column: the caret's character, line, column) }
procedure TSciEdit.BlockReset;
var
  P, L, C: Integer;
begin
  if not Ready then Exit;
  SyncBlock;
  P := CaretPos;
  PlaceCell(P, CaretVirt, L, C);
  FBlockA := P;
  FBlockB := P;
  FBlockRows := Rect(C, L, C, L);
  FBlockHidden := False;
  PublishBlock;
end;

procedure TSciEdit.BlockSetMode(Mode: TSciBlockMode; ResetUnmarked: Boolean);
var
  R: TRect;
begin
  if not Ready then Exit;
  SyncBlock;
  if Mode = FBlockMode then Exit;
  if ResetUnmarked and not BlockIsMarked then BlockReset;
  if BlockIsMarked then
    if Mode = sbColumn then
    begin
      R.Left := Sci(SCI_GETCOLUMN, FBlockA);
      R.Top := LineFromPos(FBlockA);
      R.Right := Sci(SCI_GETCOLUMN, FBlockB);
      R.Bottom := LineFromPos(FBlockB);
      FBlockRows := NormRows(R);
      FBlockA := -1;
      FBlockB := -1;
    end
    else if FBlockMode = sbColumn then
    begin
      R := NormRows(FBlockRows);
      FBlockA := Sci(SCI_FINDCOLUMN, R.Top, R.Left);
      FBlockB := Sci(SCI_FINDCOLUMN, R.Bottom, R.Right);
    end;
  FBlockMode := Mode;
  PublishBlock;
end;

procedure TSciEdit.BlockSetHidden(Value: Boolean);
begin
  if not Ready then Exit;
  SyncBlock;
  FBlockHidden := Value;
  PublishBlock;
end;

procedure TSciEdit.BlockCollapse;
begin
  if not Ready then Exit;
  SyncBlock;
  CollapseBlock;
  PublishBlock;
end;

function TSciEdit.BlockExtend(Line, Col: Integer): Boolean;
var
  P, V, L, C, AP, AL, AC: Integer;
begin
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  if Line > LineCount - 1 then Line := LineCount - 1;
  if Line < 0 then Line := 0;
  if Col < 0 then Col := 0;
  P := CaretPos;
  PlaceCell(P, CaretVirt, L, C);
  AP := P;
  AL := L;
  AC := C;
  { the anchor: the end (corner) opposite the caret when the block is marked and the caret at it,
    else the caret - the block collapses there }
  if BlockIsMarked and CaretAtBlock then
  begin
    if FBlockMode = sbColumn then
    begin
      if L = FBlockRows.Top then AL := FBlockRows.Bottom else AL := FBlockRows.Top;
      if C = FBlockRows.Left then AC := FBlockRows.Right else AC := FBlockRows.Left;
    end
    else if P = FBlockA then
      AP := FBlockB
    else
      AP := FBlockA;
  end
  else
    CollapseBlock;
  { the caret there - past a line's end through virtual space -, the block from the anchor }
  ColumnPlace(Line, Col, P, V);
  PlaceCaret(P, V);
  if FBlockMode = sbColumn then
    FBlockRows := NormRows(Rect(AC, AL, Sci(SCI_GETCOLUMN, P) + V, Line))
  else
  begin
    FBlockA := Min(AP, P);
    FBlockB := Max(AP, P);
  end;
  FBlockHidden := False;
  PublishBlock;
  Result := (CaretLine = Line) and (CaretCol + CaretVirt = Col);
end;

function TSciEdit.BlockText: string;
var
  L, First, Last, S, E, N: Integer;
  T: string;
begin
  Result := '';
  if not Ready then Exit;
  SyncBlock;
  if not BlockIsMarked then Exit;
  if FBlockMode <> sbColumn then
  begin
    if BlockSpan(S, E) then Result := GetRange(S, E);
    Exit;
  end;
  { Delphi's column text: each row's part and a line break after it, the last one's too }
  if not BlockRowRange(First, Last) then Exit;
  N := 0;
  for L := First to Last do
  begin
    if BlockRow(L, S, E) then Inc(N, E - S);
    Inc(N, 2);
  end;
  SetLength(Result, N);
  N := 0;
  for L := First to Last do
  begin
    if BlockRow(L, S, E) then
    begin
      T := GetRange(S, E);
      if T <> '' then System.Move(T[1], Result[N + 1], Length(T));
      Inc(N, Length(T));
    end;
    Result[N + 1] := #13;
    Result[N + 2] := #10;
    Inc(N, 2);
  end;
  SetLength(Result, N);
end;

function TSciEdit.BlockDelete: Boolean;
var
  L, First, Last, S, E: Integer;
begin
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  if not BlockIsMarked or ReadOnly then Exit;
  BeginUndo;
  try
    if FBlockMode = sbColumn then
    begin
      if BlockRowRange(First, Last) then
        for L := Last downto First do
          if BlockRow(L, S, E) then DeleteRange(S, E - S);
    end
    else if BlockSpan(S, E) and (E > S) then
      DeleteRange(S, E - S);
  finally
    EndUndo;
  end;
  FBlockHidden := True;
  PublishBlock;
  Result := True;
end;

{ the case of the text S..E: 0 upper, 1 lower, 2 each letter to its other case - Windows' case
  mapping of the characters in the editor's encoding (UTF-8, a code page); a character whose
  other case the code page lacks stays. One replacement, when anything changes. }
procedure TSciEdit.CaseRange(S, E, Kind: Integer);
var
  T, N: string;
  W, W0, C: WideString;
  I, CP: Integer;
  OK, Lost: Boolean;
begin
  T := GetRange(S, E);
  if T = '' then Exit;
  CP := EditorCodePage(FEncoding);
  W := ToWide(T, CP, OK);
  if not OK or (W = '') then Exit;
  W0 := W;
  case Kind of
    0: CharUpperBuffW(PWideChar(W), Length(W));
    1: CharLowerBuffW(PWideChar(W), Length(W));
  else
    for I := 1 to Length(W) do
      if IsCharUpperW(W[I]) then CharLowerBuffW(@W[I], 1)
      else if IsCharLowerW(W[I]) then CharUpperBuffW(@W[I], 1);
  end;
  N := FromWide(W, CP, Lost);
  if Lost then
  begin
    for I := 1 to Length(W) do
      if W[I] <> W0[I] then
      begin
        C := W[I];
        FromWide(C, CP, Lost);
        if Lost then W[I] := W0[I];
      end;
    N := FromWide(W, CP, Lost);
  end;
  if N = T then Exit;
  ReplaceRange(S, E - S, N);
end;

{ Delphi's case commands of the block: only the column block's rectangle, the stream block's span.
  The replacements pushed the block's ends along (AdjustBlock): the block and the caret go back -
  what lay after the text moved by the bytes its new case took more or less (UTF-8) }
procedure TSciEdit.BlockCase(Kind: Integer);
var
  L, First, Last, S, E, P, V, Line, Col, A, B, Len0, D, SpanEnd: Integer;
begin
  if not Ready then Exit;
  SyncBlock;
  if not BlockIsMarked or ReadOnly then Exit;
  P := CaretPos;
  V := CaretVirt;
  PlaceCell(P, V, Line, Col);
  A := FBlockA;
  B := FBlockB;
  Len0 := TextLength;
  SpanEnd := -1;
  BeginUndo;
  try
    if FBlockMode = sbColumn then
    begin
      if BlockRowRange(First, Last) then
        for L := First to Last do
          if BlockRow(L, S, E) then CaseRange(S, E, Kind);
    end
    else if BlockSpan(S, E) then
    begin
      CaseRange(S, E, Kind);
      SpanEnd := E;
    end;
  finally
    EndUndo;
  end;
  if FBlockMode = sbColumn then
  begin
    { a corner is a place on the screen: the caret back at its line and column }
    ColumnPlace(Line, Col, P, V);
    SetCaretAt(P, V);
  end
  else
  begin
    D := TextLength - Len0;
    if (SpanEnd >= 0) and (D <> 0) then
    begin
      if A >= SpanEnd then Inc(A, D);
      if B >= SpanEnd then Inc(B, D);
      if P >= SpanEnd then Inc(P, D);
    end;
    FBlockA := A;
    FBlockB := B;
    SetCaretAt(P, V);
  end;
  PublishBlock;
end;

{ Delphi's Indent of the block: a column block's rows at its left column (rows shorter than it
  are left alone) by Magnitude blanks, in or out; a stream block's lines (IndentLines) }
procedure TSciEdit.BlockIndent(Magnitude: Integer);
var
  L, First, Last, P, N, S, E: Integer;
  R: TRect;
begin
  if not Ready or (Magnitude = 0) then Exit;
  SyncBlock;
  if not BlockIsMarked or ReadOnly then Exit;
  if FBlockMode = sbColumn then
  begin
    R := NormRows(FBlockRows);
    if BlockRowRange(First, Last) then
    begin
      BeginUndo;
      try
        for L := First to Last do
        begin
          if Sci(SCI_GETCOLUMN, LineEndPos(L)) <= R.Left then Continue;
          P := Sci(SCI_FINDCOLUMN, L, R.Left);
          if Magnitude > 0 then
            InsertText(P, StringOfChar(' ', Magnitude))
          else
          begin
            N := 0;
            while (N < -Magnitude) and (P + N < LineEndPos(L)) and (CharAt(P + N) = ' ') do Inc(N);
            if N > 0 then DeleteRange(P, N);
          end;
        end;
      finally
        EndUndo;
      end;
    end;
  end
  else if BlockSpan(S, E) then
    IndentLines(S, E, Magnitude);
  PublishBlock;
end;

{ the marked block on the clipboard: its text, and - as Delphi 6's editor writes them -
  "Borland IDE Block Type" (one byte: the kind) and for a column block "MSDEVColumnSelect"
  (Delphi, Scintilla and Visual Studio paste it as a rectangle). Append: the clipboard's text with
  the block's after it, text only. }
procedure TSciEdit.BlockToClipboard(Append: Boolean);
var
  T, Old: string;
  W: WideString;
  Kind: Byte;
begin
  T := BlockText;
  if T = '' then Exit;
  W := EditorToWide(T, FEncoding);
  if not UIOpenClipboard(Handle) then Exit;
  try
    if Append and UIClipboardGet(CF_UNICODETEXT, Old) then
    begin
      { the clipboard's text ends at its first #0 character, also in a block without one }
      Old := Old + #0#0;
      W := PWideChar(Pointer(Old)) + W;
    end;
    EmptyClipboard;
    UIClipboardSetText(W);
    if not Append then
    begin
      Kind := Ord(FBlockMode);
      UIClipboardSet(RegisterClipboardFormat('Borland IDE Block Type'), @Kind, 1);
      if FBlockMode = sbColumn then
      begin
        Kind := 0;
        UIClipboardSet(RegisterClipboardFormat('MSDEVColumnSelect'), @Kind, 1);
      end;
    end;
  finally
    CloseClipboard;
  end;
end;

function TSciEdit.BlockBeforeTyping(Shown: Boolean): Boolean;
begin
  Result := False;
  if not Ready then Exit;
  SyncBlock;
  if not EditorOptions.PersistentBlocks and BlockIsMarked then
    if EditorOptions.OverwriteBlocks then
      Result := BlockDelete
    else
    begin
      CollapseBlock;
      FBlockHidden := not Shown;
    end;
  PublishBlock;
end;

{ Delphi's cursor commands collapse a block that is not hidden before they move the cursor
  (without Persistent blocks) }
procedure TSciEdit.BlockMoveBegin(Kernel: Boolean);
begin
  if not Ready then Exit;
  SyncBlock;
  if Kernel and not EditorOptions.PersistentBlocks and not FBlockHidden and BlockValid then
    CollapseBlock;
end;

procedure TSciEdit.BlockMoveEnd;
begin
  if Ready then PublishBlock;
end;

procedure TSciEdit.MoveCaretKernel(P, Virt: Integer);
begin
  if not Ready then Exit;
  BlockMoveBegin(True);
  PlaceCaret(P, Virt);
  BlockMoveEnd;
end;

procedure TSciEdit.MoveCaretRaw(P, Virt: Integer);
begin
  if not Ready then Exit;
  BlockMoveBegin(False);
  PlaceCaret(P, Virt);
  BlockMoveEnd;
end;

const
  { the folding commands of the key mappings }
  FoldCommands: array[ecFoldAll..ecFoldRegions] of TSciFoldAction = (sfFoldAll, sfUnfoldAll, sfFold,
    sfUnfold, sfToggle, sfFoldMethods, sfFoldClasses, sfFoldSections, sfFoldUnit, sfFoldNested, sfFoldRegions);

procedure TSciEdit.ExecCommand(Cmd: TEdCmd; Arg: Integer);
var
  A, B, P, Len: Integer;
  T: string;
begin
  if not Ready then Exit;
  case Cmd of
    ecCharLeft: Sci(SCI_CHARLEFT);
    ecCharRight: Sci(SCI_CHARRIGHT);
    ecLineUp: Sci(SCI_LINEUP);
    ecLineDown: Sci(SCI_LINEDOWN);
    ecWordLeft: Sci(SCI_WORDLEFT);
    ecWordRight: Sci(SCI_WORDRIGHT);
    ecLineStart: Sci(SCI_VCHOME);
    ecLineEnd: Sci(SCI_LINEEND);
    ecPageUp: Sci(SCI_PAGEUP);
    ecPageDown: Sci(SCI_PAGEDOWN);
    ecDocStart: Sci(SCI_DOCUMENTSTART);
    ecDocEnd: Sci(SCI_DOCUMENTEND);
    ecWindowTop: Sci(SCI_STUTTEREDPAGEUP);
    ecWindowBottom: Sci(SCI_STUTTEREDPAGEDOWN);
    ecScrollUp: Sci(SCI_LINESCROLLUP);
    ecScrollDown: Sci(SCI_LINESCROLLDOWN);
    ecMatchBrace:
      begin
        P := CaretPos;
        A := Sci(SCI_BRACEMATCH, P, 0);
        if (A < 0) and (P > 0) then A := Sci(SCI_BRACEMATCH, P - 1, 0);
        { else a word of a block: from its opener to its closing word, from the others to its opener }
        if (A < 0) and (Blocks <> nil) then
        begin
          B := FBlocks.WordAt(P);
          if (B >= 0) and (FBlocks.Words[B].Opener >= 0) and (FBlocks.Words[FBlocks.Words[B].Opener].Closer >= 0) then
            if FBlocks.Words[B].Role = wrOpen then A := FBlocks.Words[FBlocks.Words[B].Closer].Start
            else A := FBlocks.Words[FBlocks.Words[B].Opener].Start;
        end;
        if A >= 0 then GotoPos(A) else MessageBeep(0);
      end;
    ecDeleteChar: Sci(SCI_CLEAR);
    ecDeleteCharLeft: Sci(SCI_DELETEBACK);
    ecDeleteWordRight: Sci(SCI_DELWORDRIGHT);
    ecDeleteWordLeft: Sci(SCI_DELWORDLEFT);
    ecDeleteLine: DeleteLine;
    ecDeleteToLineEnd: Sci(SCI_DELLINERIGHT);
    ecDeleteToLineStart: Sci(SCI_DELLINELEFT);
    ecCutLine: Sci(SCI_LINECUT);
    ecInsertLine: InsertText(CaretPos, EolText);
    ecToggleInsert: Sci(SCI_EDITTOGGLEOVERTYPE);
    ecUndo: Undo;
    ecRedo: Redo;
    ecCut: Cut;
    ecCopy:
      begin
        Copy;
        if Sci(SCI_GETMOVEEXTENDSSELECTION) <> 0 then ExecCommand(ecCancel, 0);   // Emacs' Alt+W ends the region
      end;
    ecPaste: Paste;
    ecUpperCase: Sci(SCI_UPPERCASE);
    ecLowerCase: Sci(SCI_LOWERCASE);
    ecUpperWord, ecLowerWord:
      begin
        if WordAt(CaretPos, A, B) <> '' then RangeCase(A, B, Cmd = ecUpperWord);
      end;
    ecBlockBegin:
      begin
        FBlockA := CaretPos;
        if FBlockB > FBlockA then SetBlock(FBlockA, FBlockB) else FBlockB := -1;
      end;
    ecBlockEnd:
      begin
        FBlockB := CaretPos;
        if (FBlockA >= 0) and (FBlockB > FBlockA) then SetBlock(FBlockA, FBlockB);
      end;
    ecBlockLine:
      begin
        P := LineFromPos(CaretPos);
        SetBlock(PosFromLine(P), PosFromLine(P + 1));
        if PosFromLine(P + 1) <= PosFromLine(P) then SetBlock(PosFromLine(P), TextLength);
      end;
    ecBlockWord:
      if WordAt(CaretPos, A, B) <> '' then SetBlock(A, B);
    ecBlockCopy, ecBlockMove:
      if BlockRange(A, B) then
      begin
        P := CaretPos;
        if (Cmd = ecBlockMove) and (P >= A) and (P <= B) then Exit;
        T := GetRange(A, B);
        Len := B - A;
        BeginUndo;
        try
          if Cmd = ecBlockMove then
          begin
            Sci(SCI_DELETERANGE, A, Len);
            if P > B then Dec(P, Len);
          end;
          Sci(SCI_SETEMPTYSELECTION, P);
          InsertText(P, T);
        finally
          EndUndo;
        end;
        SetBlock(P, P + Len);
      end;
    ecBlockDelete:
      if BlockRange(A, B) then
      begin
        Sci(SCI_DELETERANGE, A, B - A);
        FBlockA := -1;
        FBlockB := -1;
        FBlockShown := False;
        PaintBlock;
      end;
    ecBlockHide:
      if Sci(SCI_GETSELECTIONEMPTY) = 0 then
        Sci(SCI_SETEMPTYSELECTION, CaretPos)
      else if (FBlockA >= 0) and (FBlockB > FBlockA) and EditorOptions.PersistentBlocks then
      begin
        FBlockShown := not FBlockShown;
        PaintBlock;
      end;
    ecBlockIndent, ecBlockUnindent:
      begin
        if not BlockRange(A, B) then
        begin
          A := CaretPos;
          B := A;
        end;
        if Cmd = ecBlockIndent then IndentLines(A, B, FFileType.BlockIndent)
        else IndentLines(A, B, -FFileType.BlockIndent);
        if FBlockShown then PaintBlock;
      end;
    ecBlockUpper, ecBlockLower:
      if BlockRange(A, B) then RangeCase(A, B, Cmd = ecBlockUpper);
    ecBlockGotoBegin, ecBlockGotoEnd:
      if BlockRange(A, B) or ((FBlockA >= 0) and (FBlockB > FBlockA)) then
      begin
        if not BlockRange(A, B) then
        begin
          A := FBlockA;
          B := FBlockB;
        end;
        if Cmd = ecBlockGotoBegin then P := A else P := B;
        Sci(SCI_SETEMPTYSELECTION, P);
        Sci(SCI_SCROLLCARET);
      end;
    { BRIEF's Alt+M and Emacs' mark: the caret's moves extend the selection until it ends }
    ecMarkToggle, ecSetMark:
      if (Cmd = ecMarkToggle) and (Sci(SCI_GETMOVEEXTENDSSELECTION) <> 0) then
        Sci(SCI_SETMOVEEXTENDSSELECTION, 0)
      else
      begin
        Sci(SCI_SETEMPTYSELECTION, CaretPos);
        Sci(SCI_SETSELECTIONMODE, SC_SEL_STREAM);
      end;
    ecExchangeMark: Sci(SCI_SWAPMAINANCHORCARET);
    ecKillLine:
      begin
        P := CaretPos;
        B := LineEndPos(LineFromPos(P));
        if B = P then B := PosFromLine(LineFromPos(P) + 1);
        if B > P then
        begin
          Sci(SCI_COPYRANGE, P, B);
          Sci(SCI_DELETERANGE, P, B - P);
        end;
      end;
    ecCancel:
      begin
        Sci(SCI_SETMOVEEXTENDSSELECTION, 0);
        Sci(SCI_SETEMPTYSELECTION, CaretPos);
      end;
    ecFoldAll..ecFoldRegions: Fold(FoldCommands[Cmd]);
  else
    { the page's (bookmarks) and the IDE's (its menu commands, Code folding on or off) }
    if Assigned(FOnCommand) then FOnCommand(Self, Cmd, Arg);
  end;
end;

procedure TSciEdit.DoAutoIndent;
var
  Line, Indent: Integer;
begin
  { Delphi 6 behaviour: a new line starts under the first non-blank of the previous text line }
  Line := CaretLine;
  if Line <= 0 then Exit;
  Indent := Sci(SCI_GETLINEINDENTATION, PrevTextLine(Line));
  if LineBlank(Line) then
  begin
    Sci(SCI_SETLINEINDENTATION, Line, Indent);
    GotoPos(Sci(SCI_GETLINEINDENTPOSITION, Line));
  end;
end;

{ --- the highlights of the text's structure --- }

const
  IdleTimerId = $5D52;             // not one of Scintilla's timers, nor SdSciScroll's
  IdleDelay = 120;                 // ms after the last change of the text
  BlocksDelay = 400;               // ... the block structure's: longer than the pauses between keys, so that it is
                                   // not made again for every key typed
  MaxBlocksText = 8 * 1024 * 1024; // a larger text gets no block structure
  MaxMarks = 20000;                // the scroll bar's markers gathered at most

{ the value after the indicator: choosing the current indicator sets Scintilla's fill value back to 1 }
procedure TSciEdit.FillIndicator(Ind, Pos, Len, Value: Integer);
begin
  Sci(SCI_SETINDICATORCURRENT, Ind);
  Sci(SCI_SETINDICATORVALUE, Value);
  Sci(SCI_INDICATORFILLRANGE, Pos, Len);
end;

procedure TSciEdit.ClearIndicatorRange(Ind, Pos, Len: Integer);
begin
  Sci(SCI_SETINDICATORCURRENT, Ind);
  Sci(SCI_INDICATORCLEARRANGE, Pos, Len);
end;

procedure TSciEdit.ClearIndicator(Ind: Integer);
begin
  ClearIndicatorRange(Ind, 0, TextLength);
end;

{ indicator Ind on the ranges Starts / Lens (Count of them; those past the text's end cut to it) and nowhere
  else, range K's value Values[K] + 1 - K + 1 when Values is empty }
procedure TSciEdit.FillRanges(Ind: Integer; const Starts, Lens, Values: array of Integer; Count: Integer);
var
  K, P, L, N: Integer;
begin
  ClearIndicator(Ind);
  N := TextLength;
  for K := 0 to Count - 1 do
  begin
    P := Starts[K];
    L := Lens[K];
    if P > N then P := N;
    if P + L > N then L := N - P;
    if (P < 0) or (L <= 0) then Continue;
    if Length(Values) > 0 then FillIndicator(Ind, P, L, Values[K] + 1) else FillIndicator(Ind, P, L, K + 1);
  end;
end;

procedure TSciEdit.ShowErrors(const Starts, Lens: array of Integer; Count: Integer);
begin
  ShowProblems(IND_ERROR, Starts, Lens, Count);
end;

procedure TSciEdit.ShowWarnings(const Starts, Lens: array of Integer; Count: Integer);
begin
  ShowProblems(IND_WARNING, Starts, Lens, Count);
end;

procedure TSciEdit.ShowSpelling(const Starts, Lens: array of Integer; Count: Integer);
begin
  ShowProblems(IND_SPELL, Starts, Lens, Count);
end;

{ the ranges of errors or warnings (Ind) under their wavy line, range K's value K + 1; the scroll bar's markers }
procedure TSciEdit.ShowProblems(Ind: Integer; const Starts, Lens: array of Integer; Count: Integer);
var
  None: array of Integer;
begin
  if not Ready then Exit;
  None := nil;
  FillRanges(Ind, Starts, Lens, None, Count);
  FMarksDirty := True;
  MarksChanged;
end;

{ the find matches or Error Insight's errors changed: the scroll bar's markers and the minimap,
  which both show them, painted again }
procedure TSciEdit.MarksChanged;
begin
  if EditorOptions.ScrollBarMarkers and (Bars <> nil) then Bars.Paint;
  if Map <> nil then Map.Changed;
end;

function TSciEdit.ErrorAt(Pos: Integer; out S, E: Integer): Integer;
begin
  Result := ProblemAt(IND_ERROR, Pos, S, E);
end;

function TSciEdit.WarningAt(Pos: Integer; out S, E: Integer): Integer;
begin
  Result := ProblemAt(IND_WARNING, Pos, S, E);
end;

function TSciEdit.SpellingAt(Pos: Integer; out S, E: Integer): Integer;
begin
  Result := ProblemAt(IND_SPELL, Pos, S, E);
end;

{ the whole text styled, then read once with its styles: a run of one kind goes on while the style's
  kind does (a name by kind, a flow-control word or a user's identifier is its lexer's style). The names are
  gathered each once (a hash), then put into Names in one sort }
procedure TSciEdit.SpellRuns(Comments, Strings: Boolean; var Runs: TSpellRuns; Names: TStringList);
const
  RunKinds: array[SpellComment..SpellProse] of TSpellRunKind = (srComment, srString, srProse);
var
  Len, I, S: Integer;
  Buf, Txt, Name: string;
  K, Cur: Byte;
  Kinds: array[Byte] of Byte;
  Seen: TInterner;

  procedure Flush(E: Integer);
  begin
    case Cur of
      SpellComment, SpellProse: if Comments then AddSpellRun(Runs, S, E - S, RunKinds[Cur]);
      SpellString: if Strings then AddSpellRun(Runs, S, E - S, srString);
      SpellName:
        if Names <> nil then
        begin
          Name := LowerCase(System.Copy(Txt, S + 1, E - S));
          if (Name <> '') and not HasHighBytes(Name) then Seen.Id(Name);
        end;
    end;
  end;

begin
  Runs := nil;
  Len := TextLength;
  if not Ready or (Len = 0) or (Len > MaxSpellText) then Exit;
  StyleTo(-1);
  for I := 0 to 255 do Kinds[I] := SciSpellStyles[FLanguage][Byte(LexStyle(I))];
  SciStyledText(Sci, 0, Len, Buf);
  Txt := GetText;
  Seen := TInterner.Create(1024);
  try
    Cur := SpellNone;
    S := 0;
    for I := 0 to Len - 1 do
    begin
      K := Kinds[Byte(Buf[2 * I + 2])];
      if K <> Cur then
      begin
        Flush(I);
        Cur := K;
        S := I;
      end;
    end;
    Flush(Len);
    if Names <> nil then
      if Names.Sorted and (Names.Count = 0) then
      begin
        { the list sorted once, as Sorted sorts it }
        Names.Sorted := False;
        for I := 0 to Seen.Count - 1 do Names.Add(Seen.Key(I));
        Names.Sorted := True;
      end
      else
        for I := 0 to Seen.Count - 1 do Names.Add(Seen.Key(I));
  finally
    Seen.Free;
  end;
end;

{ the error or warning (Ind) under Pos: its index (-1: none), its range }
function TSciEdit.ProblemAt(Ind, Pos: Integer; out S, E: Integer): Integer;
begin
  S := Pos;
  E := Pos;
  Result := -1;
  if not Ready or (Pos < 0) or (Pos >= TextLength) then Exit;
  Result := Sci(SCI_INDICATORVALUEAT, Ind, Pos) - 1;
  if Result < 0 then Exit;
  S := Sci(SCI_INDICATORSTART, Ind, Pos);
  E := Sci(SCI_INDICATOREND, Ind, Pos);
end;

{ the next range of an indicator from P on: P its start, E its end; False when there is none
  (SCI_INDICATOREND answers 0 for an indicator never filled) }
function TSciEdit.NextIndicatorRun(Ind: Integer; var P, E: Integer): Boolean;
var
  Len: Integer;
begin
  Result := False;
  Len := TextLength;
  if (P < 0) or (P >= Len) then Exit;
  if Sci(SCI_INDICATORVALUEAT, Ind, P) = 0 then
  begin
    E := Sci(SCI_INDICATOREND, Ind, P);
    if (E <= P) or (E >= Len) then Exit;
    P := E;
  end;
  E := Sci(SCI_INDICATOREND, Ind, P);
  Result := E > P;
end;

function TSciEdit.IndicatorRanges(Ind: Integer): string;
var
  P, E: Integer;
begin
  Result := '';
  if not Ready then Exit;
  P := 0;
  while NextIndicatorRun(Ind, P, E) do
  begin
    if Result <> '' then Result := Result + ' ';
    Result := Result + IntToStr(P) + '-' + IntToStr(E);
    P := E;
  end;
end;

{ the highlights that follow the text are made again IdleDelay after its last change (a new
  call restarts the timer), the block structure and what it gives BlocksDelay after it (IdleWork) - in a window that
  shows the editor; the worker's documents get them when a window shows them (Attached) }
procedure TSciEdit.ScheduleIdle;
begin
  if Shown and FWindow.HandleAllocated then SetTimer(FWindow.Handle, IdleTimerId, IdleDelay, nil);
end;

{ the idle timer of the window that shows the editor. A sample has none of this work: what it
  shows is made by ApplyOptions under the options it is shown with, not the editor options of
  now }
procedure TSciEdit.IdleWork;
var
  Wait: Integer;
begin
  if (FDirectPtr = nil) or FSample then Exit;
  if FBlocksStale and (FLanguage = slPascal) and
    (EditorOptions.HighlightBlocks or EditorOptions.RainbowBrackets or EditorOptions.IndentGuides or CanFold or
    EditorOptions.StickyScroll) then
  begin
    { the block structure (the folds, the rainbow brackets, the blocks' words, the sticky lines) not before
      BlocksDelay after the text's last change: the timer again for the rest of it }
    Wait := BlocksDelay - Integer(GetTickCount - FChangedAt);
    if (Wait > 0) and (Wait <= BlocksDelay) then
    begin
      if Shown and FWindow.HandleAllocated then SetTimer(FWindow.Handle, IdleTimerId, Wait, nil);
    end
    else
    begin
      RebuildBlocks;
      if FWindow <> nil then FWindow.UpdateSticky(SC_UPDATE_CONTENT);
    end;
  end;
  UpdateMatching;
  if FFindStale then PaintMatches;
  if FMarksDirty and EditorOptions.ScrollBarMarkers and (Bars <> nil) then Bars.Paint;
end;

function TSciEdit.Blocks: TPasBlocks;
begin
  Result := nil;
  if (FLanguage <> slPascal) or not Ready then Exit;
  if (FBlocks = nil) or FBlocksStale then RebuildBlocks;
  Result := FBlocks;
end;

procedure TSciEdit.RebuildBlocks;
begin
  FreeAndNil(FBlocks);
  FBlocksStale := False;
  if (FLanguage = slPascal) and (TextLength <= MaxBlocksText) then FBlocks := TPasBlocks.Create(GetText);
  PaintRainbow;
  ApplyFoldLevels;
  BuildGuides;
end;

{ Highlighting | Indentation guides of a Pascal text (Scintilla's own are off for it, ApplyView): a guide for each
  block of the block structure with lines between its opening and closing words - begin, try, case, repeat, asm, a
  record's, class's, object's, interface's body -, at the indentation of its opening word's line (none at column 0,
  where the fold margin's line runs). PaintGuides draws them; a window shows them again when they changed }
procedure TSciEdit.BuildGuides;
var
  K, N, C: Integer;
  Old: TSciGuides;
  Same: Boolean;
begin
  Old := FGuides;
  FGuides := nil;
  N := 0;
  if EditorOptions.IndentGuides and (FBlocks <> nil) then
    for K := 0 to FBlocks.WordCount - 1 do
      if (FBlocks.Words[K].Role = wrOpen) and (FBlocks.Words[K].Closer >= 0) and
        (FBlocks.Words[FBlocks.Words[K].Closer].Line > FBlocks.Words[K].Line + 1) then
      begin
        C := LineIndent(FBlocks.Words[K].Line);
        if C <= 0 then Continue;
        if N = Length(FGuides) then SetLength(FGuides, 2 * N + 64);
        FGuides[N].Line := FBlocks.Words[K].Line;
        FGuides[N].LastLine := FBlocks.Words[FBlocks.Words[K].Closer].Line;
        FGuides[N].Col := C;
        FGuides[N].Word := K;
        FGuides[N].Start := FBlocks.Words[K].Start;
        FGuides[N].Stop := FBlocks.Words[FBlocks.Words[K].Closer].Start;
        Inc(N);
      end;
  SetLength(FGuides, N);
  { the block at the caret is found again (UpdateMatching), a sample's at its place }
  FGuideFocus := -1;
  if (FGuidePos >= 0) and (FBlocks <> nil) then FGuideFocus := FBlocks.EnclosingBlock(FGuidePos);
  Same := Length(Old) = N;
  K := 0;
  while Same and (K < N) do
  begin
    Same := (Old[K].Line = FGuides[K].Line) and (Old[K].LastLine = FGuides[K].LastLine) and (Old[K].Col = FGuides[K].Col);
    Inc(K);
  end;
  if not Same then InvalidateText;
end;

{ text came (Inserted) or went at Position, Len characters, LinesAdded lines: until the block structure is made again
  the guides follow their words - a word at or after an insertion, or after a deletion, moves with the text after it
  (LinesAdded lines), one inside a deletion goes to its place (Position's line) }
procedure TSciEdit.MoveGuides(Position, Len, LinesAdded: Integer; Inserted: Boolean);
var
  K, At: Integer;

  procedure Follow(var P, Line: Integer);
  begin
    if P < Position then Exit;
    if Inserted or (P >= Position + Len) then
    begin
      if Inserted then Inc(P, Len) else Dec(P, Len);
      Inc(Line, LinesAdded);
    end
    else
    begin
      P := Position;
      if At < 0 then At := LineFromPos(Position);
      Line := At;
    end;
  end;

begin
  At := -1;
  for K := 0 to High(FGuides) do
  begin
    Follow(FGuides[K].Start, FGuides[K].Line);
    Follow(FGuides[K].Stop, FGuides[K].LastLine);
  end;
end;

procedure TSciEdit.HighlightGuide(Pos: Integer);
begin
  FGuidePos := Pos;
  if (FBlocks <> nil) and not FBlocksStale then FGuideFocus := FBlocks.EnclosingBlock(Pos);
  InvalidateText;
end;

{ the window that shows the editor paints its text again (Scintilla's drawing, then PaintOver's) }
procedure TSciEdit.InvalidateText;
begin
  if Shown and FWindow.HandleAllocated then InvalidateRect(FWindow.Handle, nil, False);
end;

{ a Pascal text's fold levels, made by D6 Studio from the block structure (Lexilla's Pascal lexer
  folds nothing here, SetupLexer): a line's level counts the folds that hold it below their first
  line, a fold's first line is a header. Without folding or a block structure the levels are
  flat (Scintilla then shows what was folded). Only the lines whose level changes are set }
procedure TSciEdit.ApplyFoldLevels;
var
  N, I, D, Lv, Last: Integer;
  Delta: array of Integer;
  Head: array of Boolean;
begin
  if (FLanguage <> slPascal) or not Ready then Exit;
  N := LineCount;
  SetLength(Delta, N + 1);
  SetLength(Head, N + 1);
  if CanFold and (FBlocks <> nil) then
    for I := 0 to FBlocks.FoldCount - 1 do
      with FBlocks.Folds[I] do
      begin
        Last := Min(LastLine, N - 1);
        if Last <= Line then Continue;
        Head[Line] := True;
        Inc(Delta[Line + 1]);
        Dec(Delta[Last + 1]);
      end;
  D := 0;
  for I := 0 to N - 1 do
  begin
    Inc(D, Delta[I]);
    Lv := SC_FOLDLEVELBASE + Min(D, SC_FOLDLEVELNUMBERMASK - SC_FOLDLEVELBASE);
    if Head[I] then Lv := Lv or SC_FOLDLEVELHEADERFLAG;
    if Sci(SCI_GETFOLDLEVEL, I) <> Lv then Sci(SCI_SETFOLDLEVEL, I, Lv);
  end;
end;

{ Line begins a fold }
function TSciEdit.FoldHeader(Line: Integer): Boolean;
begin
  Result := Sci(SCI_GETFOLDLEVEL, Line) and SC_FOLDLEVELHEADERFLAG <> 0;
end;

{ Line folded when it begins a fold that is open }
procedure TSciEdit.ContractLine(Line: Integer);
begin
  if FoldHeader(Line) and (Sci(SCI_GETFOLDEXPANDED, Line) <> 0) then Sci(SCI_FOLDLINE, Line, SC_FOLDACTION_CONTRACT);
end;

const
  FoldPreviewLines = 20;     // a folded block's tip: the lines it shows at most ("..." after them)
  FoldPreviewChars = 120;    // ... the columns of a line

{ Runs without their first N characters - blanks, the indentation a tip leaves out; a line left
  without text keeps a blank, for its height }
procedure DropTipColumns(var Runs: TTipRuns; N: Integer);
var
  K, D: Integer;
begin
  K := 0;
  while (N > 0) and (K < Length(Runs)) do
  begin
    D := Min(N, Length(Runs[K].Text));
    Delete(Runs[K].Text, 1, D);
    Dec(N, D);
    Inc(K);
  end;
  for K := 0 to High(Runs) do
    if Runs[K].Text <> '' then Exit;
  if Runs <> nil then Runs[0].Text := ' ';
end;

function TSciEdit.FoldPreview(X, Y: Integer; out Lines: TTipLines; out At: TRect; out Ground: TColor): Boolean;
var
  Line, First, Last, Shown, E, Left, Top, Blank, Indent, D: Integer;
  Runs: TTipRuns;
begin
  Result := False;
  Lines := nil;
  if not Ready or not CanFold or not EditorOptions.FoldPreview then Exit;
  Line := LineFromPos(Sci(SCI_POSITIONFROMPOINT, X, Y));
  if not FoldHeader(Line) or (Sci(SCI_GETFOLDEXPANDED, Line) <> 0) then Exit;
  { the box: a character after the line's end, its "..." framed (Scintilla's EditView) }
  E := LineEndPos(Line);
  Left := Sci(SCI_POINTXFROMPOSITION, 0, E);
  Top := Sci(SCI_POINTYFROMPOSITION, 0, E);
  Blank := SpaceWidth;
  if (X <= Left) or (Y < Top) or (Y >= Top + TextHeight) or
    (X > Left + 2 * Blank + SciS(SCI_TEXTWIDTH, STYLE_FOLDDISPLAYTEXT, '...') + 2) then
    Exit;
  { the hidden lines without the blank ones at their start and end }
  First := Line + 1;
  Last := Sci(SCI_GETLASTCHILD, Line, -1);
  while (First <= Last) and LineBlank(First) do Inc(First);
  while (Last >= First) and LineBlank(Last) do Dec(Last);
  Shown := Min(Last, First + FoldPreviewLines - 1);
  { the indentation of the lines with text that is common to them }
  Indent := MaxInt;
  for D := First to Shown do
    if not LineBlank(D) then Indent := Min(Indent, LineIndent(D));
  if Indent = MaxInt then Indent := 0;
  for D := First to Shown do
  begin
    Runs := StyledRuns(D, FoldPreviewChars + Indent);
    DropTipColumns(Runs, Indent);
    AddTipLine(Lines, Runs);
  end;
  if Shown < Last then
  begin
    Runs := nil;
    AddTipRun(Runs, '...', ThemeFore(eeFolding), [], True);
    AddTipLine(Lines, Runs);
  end;
  At := ScreenTextRect(PosFromLine(Line), PosFromLine(Line));
  Inc(At.Left, Indent * Blank);
  Ground := ThemeBack(eePlainText);
  Result := Lines <> nil;
end;

{ Highlighting | Rainbow brackets: every pair in the colour of its depth }
procedure TSciEdit.PaintRainbow;
var
  I, K: Integer;
begin
  for I := 0 to RainbowColours - 1 do ClearIndicator(IND_RAINBOW + I);
  if not EditorOptions.RainbowBrackets or (FBlocks = nil) then Exit;
  for K := 0 to FBlocks.BracketCount - 1 do
    with FBlocks.Brackets[K] do
      if Partner >= 0 then FillIndicator(IND_RAINBOW + Depth mod RainbowColours, Start, 1);
end;

{ the bracket at the caret and its partner (a box; red without partner), the words of the block
  at the caret (begin ... except ... end), the indentation guide of the block around it }
procedure TSciEdit.UpdateMatching;
var
  P, M, W, O, K: Integer;
  Bl: TPasBlocks;

  function IsBrace(Ch: Char): Boolean;
  begin
    Result := (Ch in ['(', ')', '[', ']']) or ((Ch in ['{', '}']) and not (FLanguage in [slPascal, slDfm]));
  end;

begin
  if not Assigned(FDirectFn) or FSample then Exit;
  ClearIndicator(IND_BRACE);
  ClearIndicator(IND_BRACEBAD);
  if EditorOptions.HighlightBraces and (Sci(SCI_GETSELECTIONS) = 1) then
  begin
    P := CaretPos;
    if (P > 0) and IsBrace(CharAt(P - 1)) and not IsCommentOrString(P - 1) then Dec(P)
    else if not IsBrace(CharAt(P)) or IsCommentOrString(P) then P := -1;
    if P >= 0 then
    begin
      M := Sci(SCI_BRACEMATCH, P, 0);
      if M >= 0 then
      begin
        FillIndicator(IND_BRACE, P, 1);
        FillIndicator(IND_BRACE, M, 1);
      end
      else
        FillIndicator(IND_BRACEBAD, P, 1);
    end;
  end;
  { the block structure is made again after a pause while the text changes: what is shown
    stays until then (Scintilla moves the indicators with the text) }
  if (FLanguage = slPascal) and FBlocksStale and
    (EditorOptions.HighlightBlocks or EditorOptions.IndentGuides) then
  begin
    ScheduleIdle;
    Exit;
  end;
  Bl := nil;
  if FLanguage = slPascal then Bl := FBlocks;
  P := CaretPos;
  ClearIndicator(IND_BLOCKMATCH);
  if (Bl <> nil) and EditorOptions.HighlightBlocks and (Sci(SCI_GETSELECTIONEMPTY) <> 0) and
    (Sci(SCI_GETSELECTIONS) = 1) then
  begin
    W := Bl.WordAt(P);
    if (W >= 0) and (Bl.Words[W].Opener >= 0) and (Bl.Words[Bl.Words[W].Opener].Closer >= 0) then
    begin
      O := Bl.Words[W].Opener;
      for K := O to Bl.Words[O].Closer do
        if Bl.Words[K].Opener = O then FillIndicator(IND_BLOCKMATCH, Bl.Words[K].Start, Bl.Words[K].Len);
    end;
  end;
  { the guide of the block around the caret highlighted (PaintGuides): the window paints again when
    the guide that was or is highlighted is one of the guides }
  O := -1;
  if (Bl <> nil) and EditorOptions.IndentGuides then O := Bl.EnclosingBlock(P);
  if O <> FGuideFocus then
  begin
    W := FGuideFocus;
    FGuideFocus := O;
    if (GuideOf(W) >= 0) or (GuideOf(O) >= 0) then InvalidateText;
  end;
end;

{ the guide of the block whose opening word is Word (-1 none): FGuides are in the order of their words }
function TSciEdit.GuideOf(Word: Integer): Integer;
begin
  Result := -1;
  if Word < 0 then Exit;
  FGuideSought := Word;
  Result := BinaryLast(Length(FGuides), GuideCompare);
  if (Result >= 0) and (FGuides[Result].Word <> Word) then Result := -1;
end;

function TSciEdit.GuideCompare(Index: Integer): Integer;
begin
  Result := FGuides[Index].Word - FGuideSought;
end;

procedure TSciEdit.ShowIdentifiers(Places, Decls: TList; Len: Integer);
var
  K, P: Integer;
begin
  if not Ready then Exit;
  ClearIndicator(IND_IDENT);
  ClearIndicator(IND_IDENTDECL);
  FMarksDirty := True;
  if Places <> nil then
    for K := 0 to Places.Count - 1 do
    begin
      P := Integer(Places[K]);
      if (Decls <> nil) and (Decls.IndexOf(Places[K]) >= 0) then FillIndicator(IND_IDENTDECL, P, Len)
      else FillIndicator(IND_IDENT, P, Len);
    end;
  if EditorOptions.ScrollBarMarkers and (Bars <> nil) then Bars.Paint;
end;

function TSciEdit.ViewRange(Margin: Integer; out FromPos, ToPos: Integer): Boolean;
var
  Top, First, Last: Integer;
begin
  FromPos := 0;
  ToPos := 0;
  Result := Shown and Ready;
  if not Result then Exit;
  { display lines to document lines: folded lines are skipped, a wrapped line counts once }
  Top := Sci(SCI_GETFIRSTVISIBLELINE);
  First := Sci(SCI_DOCLINEFROMVISIBLE, Top) - Margin;
  Last := Sci(SCI_DOCLINEFROMVISIBLE, Top + Sci(SCI_LINESONSCREEN)) + Margin;
  if First < 0 then First := 0;
  if Last > LineCount - 1 then Last := LineCount - 1;
  FromPos := PosFromLine(First);
  ToPos := LineEndPos(Last);
end;

function TSciEdit.NamesBetween(FromPos, ToPos: Integer; var Names: TSciNames): Integer;
var
  P, S: Integer;
begin
  Result := 0;
  if not Ready then Exit;
  if FromPos < 0 then FromPos := 0;
  if ToPos > TextLength then ToPos := TextLength;
  { the lexer styles lazily: up to ToPos now }
  StyleTo(ToPos);
  P := FromPos;
  { a name the range begins inside is not one of its names }
  if P > 0 then
    while (P < ToPos) and (StyleAt(P - 1) = SCE_PAS_IDENTIFIER) and (StyleAt(P) = SCE_PAS_IDENTIFIER) do Inc(P);
  while NextStyleRun(P, ToPos, SCE_PAS_IDENTIFIER, True, S) do
  begin
    if Result = Length(Names) then SetLength(Names, 2 * Result + 64);
    Names[Result].Start := S;
    Names[Result].Len := P - S;
    Names[Result].Element := eeIdentifier;
    Inc(Result);
  end;
end;

procedure TSciEdit.ShowNameKinds(FromPos, ToPos: Integer; const Names: TSciNames; Count: Integer);
var
  K, Style, Own: Integer;
begin
  if not Ready or (ToPos <= FromPos) then Exit;
  ClearNameIndicators(FromPos, ToPos);
  { every name of the range in its kind's style, the others in an identifier's; a flow-control word
    and an identifier of the user's list in theirs - without the kind's indicator, which would colour
    the text over the style (StyleWords gives them their style again after the lexer) }
  for K := 0 to Count - 1 do
  begin
    Own := OwnWordStyle(GetRange(Names[K].Start, Names[K].Start + Names[K].Len), SCE_PAS_IDENTIFIER);
    if Own >= 0 then
      Style := Own
    else if Names[K].Element in [eeType..eeUnitName] then
    begin
      FillIndicator(IND_NAMES + NameKind(Names[K].Element), Names[K].Start, Names[K].Len);
      Style := STYLE_NAMES + NameKind(Names[K].Element);
    end
    else
      Style := SCE_PAS_IDENTIFIER;
    if Sci(SCI_GETSTYLEINDEXAT, Names[K].Start) <> Style then SetStyling(Names[K].Start, Names[K].Len, Style);
  end;
  { (a change of styles is no SCN_MODIFIED of the text) }
  if Map <> nil then Map.Changed;
end;

procedure TSciEdit.ClearNameKinds;
begin
  if not Ready then Exit;
  RestyleNames(0, TextLength, True);
  ClearNameIndicators(0, TextLength);
end;

procedure TSciEdit.ClearNameKindsOutside(FromPos, ToPos: Integer);
var
  Len, First, Last: Integer;
begin
  if not Ready then Exit;
  Len := TextLength;
  { the lines the minimap shows keep theirs (it draws a name in its kind's colour): all of them in the whole text }
  if (Map <> nil) and Map.ShownLines(First, Last) then
  begin
    FromPos := Min(FromPos, PosFromLine(First));
    ToPos := Max(ToPos, LineEndPos(Last));
  end;
  if FromPos > 0 then
  begin
    RestyleNames(0, FromPos, True);
    ClearNameIndicators(0, FromPos);
  end;
  if ToPos < Len then
  begin
    RestyleNames(ToPos, Len, True);
    ClearNameIndicators(ToPos, Len);
  end;
end;

procedure TSciEdit.ClearNameIndicators(FromPos, ToPos: Integer);
var
  K: Integer;
begin
  for K := 0 to NameKindCount - 1 do ClearIndicatorRange(IND_NAMES + K, FromPos, ToPos - FromPos);
end;

procedure TSciEdit.SetStyling(Pos, Len, Style: Integer);
var
  EndStyled: Integer;
begin
  EndStyled := Sci(SCI_GETENDSTYLED);
  Sci(SCI_STARTSTYLING, Pos);
  Sci(SCI_SETSTYLING, Len, Style);
  Sci(SCI_STARTSTYLING, EndStyled);
end;

function TSciEdit.NextStyleRun(var P: Integer; ToPos, Style: Integer; Names: Boolean; out S: Integer): Boolean;

  function Has(Q: Integer): Boolean;
  begin
    if Names then Result := StyleAt(Q) = Style else Result := Sci(SCI_GETSTYLEINDEXAT, Q) = Style;
  end;

begin
  while (P < ToPos) and not Has(P) do Inc(P);
  S := P;
  while (P < ToPos) and Has(P) do Inc(P);
  Result := P > S;
end;

procedure TSciEdit.RestyleNames(FromPos, ToPos: Integer; Revert: Boolean);
var
  K, P, E: Integer;
begin
  for K := 0 to NameKindCount - 1 do
  begin
    P := FromPos;
    while (P < ToPos) and NextIndicatorRun(IND_NAMES + K, P, E) and (P < ToPos) do
    begin
      if E > ToPos then E := ToPos;
      if Revert then RestyleRun(P, E, STYLE_NAMES + K, SCE_PAS_IDENTIFIER)
      else RestyleRun(P, E, SCE_PAS_IDENTIFIER, STYLE_NAMES + K);
      P := E;
    end;
  end;
end;

procedure TSciEdit.RestyleRun(FromPos, ToPos, OldStyle, NewStyle: Integer);
var
  P, S: Integer;
begin
  P := FromPos;
  while NextStyleRun(P, ToPos, OldStyle, False, S) do SetStyling(S, P - S, NewStyle);
end;

{ the lexer styled FromPos .. ToPos (TNameLexer): its names in their kinds' styles again - only
  while the document is in a window, whose messages reach the indicators; any other way to Sci
  would move the document while Scintilla styles it }
procedure TSciEdit.NamesLexed(FromPos, ToPos: Integer);
begin
  if FDirectPtr = nil then Exit;
  RestyleNames(FromPos, ToPos, False);
  StyleWords(FromPos, ToPos);
end;

function TSciEdit.OwnWordStyle(const Word: string; Lex: Integer): Integer;
var
  W: string;
begin
  Result := -1;
  if FLanguage <> slPascal then Exit;
  W := ' ' + LowerCase(Word) + ' ';
  if Lex = SCE_PAS_IDENTIFIER then
  begin
    if System.Pos(W, CustomIdentWords) > 0 then Result := STYLE_CUSTOM
    else if EditorOptions.HighlightFlowControl and (System.Pos(W, FlowIdents) > 0) then Result := STYLE_FLOW_IDENT;
  end
  else if (Lex = SCE_PAS_WORD) and EditorOptions.HighlightFlowControl and (System.Pos(W, FlowReserved) > 0) then
    Result := STYLE_FLOW_WORD;
end;

{ only the words of the lists are looked at: their style once each }
procedure TSciEdit.StyleWords(FromPos, ToPos: Integer);
var
  T, Words: string;
  I, J, Own: Integer;
begin
  if FLanguage <> slPascal then Exit;
  Words := CustomIdentWords;
  if EditorOptions.HighlightFlowControl then Words := Words + FlowIdents + FlowReserved;
  if Trim(Words) = '' then Exit;
  MakeWordSet(Words);
  T := GetRange(FromPos, ToPos);
  I := 1;
  while I <= Length(T) do
  begin
    if not IdentTab[T[I]] then
    begin
      Inc(I);
      Continue;
    end;
    J := I;
    while (J <= Length(T)) and IdentTab[T[J]] do Inc(J);
    if (J - I >= WordMin) and (J - I <= WordMax) and (T[I] in WordFirst) and
      (WordSet.Find(LowerCase(System.Copy(T, I, J - I))) >= 0) then
    begin
      Own := OwnWordStyle(System.Copy(T, I, J - I), StyleAt(FromPos + I - 1));
      if (Own >= 0) and (Sci(SCI_GETSTYLEINDEXAT, FromPos + I - 1) <> Own) then
        SetStyling(FromPos + I - 1, J - I, Own);
    end;
    I := J;
  end;
end;

procedure TSciEdit.MarkMatches(const Text: string; MatchCase, WholeWord, RegExp: Boolean);
begin
  { Search Again with the same search: the marks are there }
  if (Text = FFindText) and (MatchCase = FFindCase) and (WholeWord = FFindWord) and (RegExp = FFindRegExp) and
    not FFindStale then Exit;
  FFindText := Text;
  FFindCase := MatchCase;
  FFindWord := WholeWord;
  FFindRegExp := RegExp;
  if Ready then PaintMatches;
end;

procedure TSciEdit.MarkMatch(Pos, Len: Integer);
begin
  FillIndicator(IND_FIND, Pos, Len);
  FillIndicator(IND_FINDTEXT, Pos, Len);
end;

{ every match of the search, in the Search match colours (Highlighting | Find matches) }
procedure TSciEdit.PaintMatches;
var
  S: string;
  P, E, Len, Count: Integer;
begin
  FFindStale := False;
  FMarksDirty := True;
  ClearIndicator(IND_FIND);
  ClearIndicator(IND_FINDTEXT);
  if (FFindText <> '') and EditorOptions.HighlightFindMatches then
  begin
    S := SearchPattern(FFindText, FFindRegExp);
    Sci(SCI_SETSEARCHFLAGS, SearchFlags(FFindCase, FFindWord, FFindRegExp));
    Len := TextLength;
    P := 0;
    Count := 0;
    while (P <= Len) and (Count < MaxMarks) do
    begin
      Sci(SCI_SETTARGETSTART, P);
      Sci(SCI_SETTARGETEND, Len);
      P := SciS(SCI_SEARCHINTARGET, Length(S), S);
      if P < 0 then Break;
      E := Sci(SCI_GETTARGETEND);
      if E > P then MarkMatch(P, E - P);
      Inc(Count);
      if E > P then P := E
      else
      begin
        E := Sci(SCI_POSITIONAFTER, P);   // an empty match: on by a character
        if E <= P then Break;
        P := E;
      end;
    end;
  end;
  MarksChanged;
end;

{ the colour of the find matches' marks - in the scroll bar, in the minimap: the search match's
  ground a third towards the text (it is pale on the thumb and the map) }
function FindMarkColor(const C: TEditorColors): TColor;
begin
  Result := UIBlend(ElementFore(C, eePlainText), ElementBack(C, eeSearchMatch), 30);
end;

{ the scroll bar's markers (Display | Scroll bar markers): the changed lines at the left, the
  find and identifier matches in the middle, breakpoints, bookmarks, the execution point, the
  error line and Error Insight's errors at the right - gathered again only after a change (FMarksDirty), by document line }
procedure TSciEdit.GatherMarks;
const
  HistoryMask = (1 shl SC_MARKNUM_HISTORY_REVERTED_TO_ORIGIN) or (1 shl SC_MARKNUM_HISTORY_SAVED) or
    (1 shl SC_MARKNUM_HISTORY_MODIFIED) or (1 shl SC_MARKNUM_HISTORY_REVERTED_TO_MODIFIED);
  BookmarkMask = $3FF;
  RightMask = BookmarkMask or (1 shl MK_BREAK) or (1 shl MK_BREAK_DISABLED) or (1 shl MK_BREAK_INVALID) or
    (1 shl MK_EXEC) or (1 shl MK_ERROR_LINE);
var
  C: TEditorColors;
  P, E, L, Last: Integer;
  Modified, Saved: TColor;

  procedure Add(Line: Integer; Color: TColor; Lane: TSciMarkLane);
  begin
    if FMarkCount >= MaxMarks then Exit;
    if FMarkCount = Length(FMarks) then SetLength(FMarks, FMarkCount * 2 + 64);
    FMarks[FMarkCount].Pos := Line;
    FMarks[FMarkCount].Color := Color;
    FMarks[FMarkCount].Lane := Lane;
    Inc(FMarkCount);
  end;

  { an indicator's ranges, a marker per line }
  procedure Ranges(Ind: Integer; Color: TColor; Lane: TSciMarkLane = mlCenter);
  begin
    Last := -1;
    P := 0;
    while (FMarkCount < MaxMarks) and NextIndicatorRun(Ind, P, E) do
    begin
      L := LineFromPos(P);
      if L <> Last then Add(L, Color, Lane);
      Last := L;
      P := E;
    end;
  end;

  procedure Markers(Mask: Integer; Lane: TSciMarkLane);
  var
    M: Integer;
    Color: TColor;
    At: TSciMarkLane;
  begin
    L := MarkerNext(0, Mask);
    while (L >= 0) and (FMarkCount < MaxMarks) do
    begin
      M := MarkerGet(L) and Mask;
      At := Lane;
      if FDiffView then
      begin
        { a comparison's removed lines in Lane, its added ones on the right }
        if M and (1 shl MK_DIFF_REMOVED) <> 0 then Color := ErrorMarkColor(C)
        else
        begin
          Color := Saved;
          At := mlRight;
        end;
      end
      else if M and (1 shl MK_EXEC) <> 0 then Color := ElementBack(C, eeExecutionPoint)
      else if M and (1 shl MK_ERROR_LINE) <> 0 then Color := ElementBack(C, eeErrorLine)
      else if M and (1 shl MK_BREAK) <> 0 then Color := ElementBack(C, eeEnabledBreak)
      else if M and ((1 shl MK_BREAK_DISABLED) or (1 shl MK_BREAK_INVALID)) <> 0 then Color := ElementBack(C, eeDisabledBreak)
      else if M and BookmarkMask <> 0 then Color := ElementFore(C, eeHotLink)
      else if M and (1 shl SC_MARKNUM_HISTORY_SAVED) <> 0 then Color := Saved
      else Color := Modified;
      Add(L, Color, At);
      L := MarkerNext(L + 1, Mask);
    end;
  end;

begin
  FMarkCount := 0;
  FMarksDirty := False;
  C := EditorOptions.Colors;
  { the change bars' colours; their Defaults (the gutter's yellow and lime) are pale on the
    track: amber and green there }
  if IsDefaultColor(C[eeModifiedLine].Fore) then Modified := $0000B4F0 else Modified := C[eeModifiedLine].Fore;
  if IsDefaultColor(C[eeSavedLine].Fore) then Saved := $00009A00 else Saved := C[eeSavedLine].Fore;
  { a comparison: its removed lines on the left, its added ones on the right, the find matches }
  if FDiffView then
  begin
    Markers((1 shl MK_DIFF_REMOVED) or (1 shl MK_DIFF_ADDED), mlLeft);
    Ranges(IND_FIND, FindMarkColor(C));
    Exit;
  end;
  if EditorOptions.ShowChangeBars then Markers(HistoryMask, mlLeft);
  { the find matches (FindMarkColor), the identifiers in the matching bracket's colour }
  Ranges(IND_FIND, FindMarkColor(C));
  Ranges(IND_IDENT, ElementFore(C, eeBraceMatch));
  Ranges(IND_IDENTDECL, ElementFore(C, eeBraceMatch));
  Markers(RightMask, mlRight);
  Ranges(IND_SPELL, ElementFore(C, eeSpelling), mlRight);
  Ranges(IND_WARNING, ElementFore(C, eeWarning), mlRight);
  Ranges(IND_ERROR, ErrorMarkColor(C), mlRight);
end;

{ the markers for a paint of the bar, in display lines (folds and wrapping counted), and the
  caret's line }
procedure TSciEdit.GetMarks(var Marks: TSciScrollMarks; out Count, Caret: Integer);
var
  K: Integer;
  Same: Boolean;
begin
  Count := 0;
  Caret := -1;
  if not (EditorOptions.ScrollBarMarkers or FSample) or not Ready then Exit;
  if FMarksDirty then GatherMarks;
  if Length(Marks) < FMarkCount then SetLength(Marks, FMarkCount);
  { without wrapping and folded lines a document line is its display line }
  Same := (Sci(SCI_GETWRAPMODE) = SC_WRAP_NONE) and (Sci(SCI_GETALLLINESVISIBLE) <> 0);
  for K := 0 to FMarkCount - 1 do
  begin
    Marks[K] := FMarks[K];
    if not Same then Marks[K].Pos := Sci(SCI_VISIBLEFROMDOCLINE, FMarks[K].Pos);
  end;
  Count := FMarkCount;
  Caret := Sci(SCI_VISIBLEFROMDOCLINE, CaretLine);
  if FWindow <> nil then FWindow.FBarCaret := Caret;
end;

{ --- typing aids (Typing page) --- }

function PairOf(Ch: Char; Lang: TSciLanguage): Char;
begin
  case Ch of
    '(': Result := ')';
    '[': Result := ']';
    '''': Result := '''';
    '{': if Lang in [slPascal, slDfm] then Result := #0 else Result := '}';
    '"': if Lang in [slPascal, slDfm] then Result := #0 else Result := '"';
  else
    Result := #0;
  end;
end;

function TSciEdit.LineIndent(Line: Integer): Integer;
begin
  Result := Sci(SCI_GETLINEINDENTATION, Line);
end;

{ the line has nothing but blanks and control characters (Trim leaves nothing of it); a line
  outside the text is blank. Reads the document's bytes in place, without a copy. }
function TSciEdit.LineBlank(Line: Integer): Boolean;
var
  S, L: Integer;
  P: PChar;
begin
  Result := True;
  if (Line < 0) or (Line >= LineCount) then Exit;
  S := PosFromLine(Line);
  L := LineEndPos(Line) - S;
  if L <= 0 then Exit;
  P := PChar(Sci(SCI_GETRANGEPOINTER, S, L));
  while L > 0 do
  begin
    if P^ > ' ' then
    begin
      Result := False;
      Exit;
    end;
    Inc(P);
    Dec(L);
  end;
end;

{ the nearest line above Line that is not blank; line 0 when all above are blank, -1 for line 0 }
function TSciEdit.PrevTextLine(Line: Integer): Integer;
begin
  Result := Line - 1;
  while (Result > 0) and LineBlank(Result) do Dec(Result);
end;

{ a line end in the document's mode }
function TSciEdit.EolText: string;
begin
  if FEolMode = SC_EOL_LF then Result := #10
  else if FEolMode = SC_EOL_CR then Result := #13
  else Result := #13#10;
end;

{ Pos lies in a comment or a string: the character before it and the one after it (or the line's
  end) are styled so }
function TSciEdit.InCommentOrString(Pos: Integer): Boolean;
var
  Line: Integer;
begin
  Line := LineFromPos(Pos);
  StyleTo(LineEndPos(Line));
  Result := (Pos > PosFromLine(Line)) and IsCommentOrString(Pos - 1) and
    ((Pos >= LineEndPos(Line)) or IsCommentOrString(Pos));
end;

{ Auto-close pairs: an opening bracket or quote gets its partner after the caret - put in once
  Scintilla has the typed character (SCN_CHARADDED), marked as put in (IND_AUTOCLOSE) -; that
  partner typed is stepped over; a selection gets wrapped. True: the character was handled. }
function TSciEdit.AutoCloseChar(var Ch: Char): Boolean;
var
  P, A, LineEnd: Integer;
  Close, Next, Before: Char;
  S: string;
begin
  Result := False;
  { not in overwrite mode: the typed character takes the place of the next one }
  if not EditorOptions.AutoClosePairs or ReadOnly or Overwrite or (Sci(SCI_GETSELECTIONS) <> 1) then Exit;
  P := CaretPos;
  { the partner put in before, typed: over it }
  if (Sci(SCI_GETSELECTIONEMPTY) <> 0) and (CharAt(P) = Ch) and (Ch in [')', ']', '}', '''', '"']) and
    (Sci(SCI_INDICATORVALUEAT, IND_AUTOCLOSE, P) <> 0) then
  begin
    ClearIndicatorRange(IND_AUTOCLOSE, P, 1);
    GotoPos(P + 1);
    if Assigned(FOnCharAdded) then FOnCharAdded(Self, Ord(Ch));
    Ch := #0;
    Result := True;
    Exit;
  end;
  { (* begins a comment: the partner put in for ( goes again }
  if (Ch = '*') and (FLanguage in [slPascal, slDfm]) and (P > 0) and (CharAt(P - 1) = '(') and
    (CharAt(P) = ')') and (Sci(SCI_INDICATORVALUEAT, IND_AUTOCLOSE, P) <> 0) then
  begin
    DeleteRange(P, 1);
    Exit;
  end;
  Close := PairOf(Ch, FLanguage);
  if Close = #0 then Exit;
  { a selection: wrapped, the inside selected }
  if Sci(SCI_GETSELECTIONEMPTY) = 0 then
  begin
    if Sci(SCI_GETSELECTIONMODE) <> SC_SEL_STREAM then Exit;
    S := SelText;
    A := SelStart;
    BeginUndo;
    try
      ReplaceSel(Ch + S + Close);
    finally
      EndUndo;
    end;
    SetSel(A + 1, A + 1 + Length(S));
    Ch := #0;
    Result := True;
    Exit;
  end;
  { not in a comment or a string, only before a blank, a line's end or a closing character, a
    quote not after a word or another quote }
  if InCommentOrString(P) then Exit;
  LineEnd := LineEndPos(LineFromPos(P));
  if P < LineEnd then Next := CharAt(P) else Next := ' ';
  if not (Next in [' ', #9, ')', ']', '}', ';', ',']) then Exit;
  if Close = Ch then
  begin
    if P > PosFromLine(LineFromPos(P)) then Before := CharAt(P - 1) else Before := ' ';
    if IdentTab[Before] or (Before = Ch) then Exit;
  end;
  FPendingOpen := Ch;
  FPendingClose := Close;
end;

{ Backspace between a bracket and the partner put in for it: both go }
function TSciEdit.AutoCloseBack: Boolean;
var
  P: Integer;
begin
  Result := False;
  if not EditorOptions.AutoClosePairs or not Ready or ReadOnly or (Sci(SCI_GETSELECTIONS) <> 1) or
    (Sci(SCI_GETSELECTIONEMPTY) = 0) then Exit;
  P := CaretPos;
  if (P <= 0) or (Sci(SCI_INDICATORVALUEAT, IND_AUTOCLOSE, P) = 0) or (PairOf(CharAt(P - 1), FLanguage) <> CharAt(P)) then Exit;
  DeleteRange(P - 1, 2);
  Result := True;
end;

const
  { the Pascal lexer's styles that are no code: comments and directives }
  PasCommentStyles = [SCE_PAS_COMMENT, SCE_PAS_COMMENT2, SCE_PAS_COMMENTLINE, SCE_PAS_PREPROCESSOR,
    SCE_PAS_PREPROCESSOR2];

{ the last word of a line's code - a reserved word in lower case, 'x' for another word, else
  its last character ('' an empty line); WordStart: where it starts }
function TSciEdit.LastCodeWord(Line: Integer; out WordStart: Integer): string;
var
  S, P: Integer;
begin
  Result := '';
  S := PosFromLine(Line);
  P := LineEndPos(Line);
  WordStart := P;
  StyleTo(P);
  while (P > S) and ((CharAt(P - 1) in [' ', #9]) or (StyleAt(P - 1) in PasCommentStyles)) do Dec(P);
  if P <= S then Exit;
  WordStart := P - 1;
  if not IdentTab[CharAt(P - 1)] then
  begin
    Result := CharAt(P - 1);
    Exit;
  end;
  WordStart := P;
  while (WordStart > S) and IdentTab[CharAt(WordStart - 1)] do Dec(WordStart);
  if StyleAt(WordStart) = SCE_PAS_WORD then Result := LowerCase(GetRange(WordStart, P)) else Result := 'x';
end;

{ the first word of code at Pos or after it, in lower case ('' none) }
function TSciEdit.NextCodeWord(Pos: Integer): string;
var
  Len, E: Integer;
begin
  Result := '';
  Len := TextLength;
  StyleTo(Min(Len, Pos + 4096));
  while (Pos < Len) and ((CharAt(Pos) in [' ', #9, #13, #10]) or (StyleAt(Pos) in PasCommentStyles)) do Inc(Pos);
  E := Pos;
  while (E < Len) and IdentTab[CharAt(E)] do Inc(E);
  Result := LowerCase(GetRange(Pos, E));
end;

{ Smart indent: a closing word typed as the first word of its line (end, until, except,
  finally) goes back to the indentation of its block's opening line; begin after a line that
  ends with then, do or else goes back to that line's (Delphi's layout). EndPos: the word's end. }
procedure TSciEdit.TypedWordEnd(EndPos: Integer);
var
  S, Line, W, O, Target, Prev, WS: Integer;
  Wd, Last: string;
  Bl: TPasBlocks;
begin
  if not EditorOptions.SmartIndent or (FLanguage <> slPascal) or (EndPos <= 0) or
    (Sci(SCI_GETSELECTIONS) > 1) then Exit;
  S := EndPos;
  while (S > 0) and IdentTab[CharAt(S - 1)] do Dec(S);
  if (S = EndPos) or (EndPos - S > 7) then Exit;
  Wd := LowerCase(GetRange(S, EndPos));
  if (Wd <> 'end') and (Wd <> 'until') and (Wd <> 'except') and (Wd <> 'finally') and (Wd <> 'begin') then Exit;
  Line := LineFromPos(S);
  if S <> Sci(SCI_GETLINEINDENTPOSITION, Line) then Exit;      // not the line's first word
  StyleTo(EndPos + 1);
  if StyleAt(S) <> SCE_PAS_WORD then Exit;
  Target := -1;
  if Wd = 'begin' then
  begin
    Prev := PrevTextLine(Line);
    if Prev < 0 then Exit;
    Last := LastCodeWord(Prev, WS);
    if (Last = 'then') or (Last = 'do') or (Last = 'else') then Target := LineIndent(Prev);
  end
  else
  begin
    Bl := Blocks;
    if Bl = nil then Exit;
    W := Bl.WordAt(S);
    if (W < 0) or (Bl.Words[W].Start <> S) then Exit;
    O := Bl.Words[W].Opener;
    if O < 0 then Exit;
    Target := LineIndent(Bl.Words[O].Line);
  end;
  if (Target >= 0) and (LineIndent(Line) > Target) then Sci(SCI_SETLINEINDENTATION, Line, Target);
end;

{ a new line (Enter, after Auto indent): Smart indent - one Block indent in after a line that
  opens a block or ends with then / do / else / of / a section's word, back after the one
  statement of then / do / else -; Block completion - the closing words of a block opened on
  the line before and not closed yet }
procedure TSciEdit.TypedLineEnd;
var
  Line, Prev, Indent, NewIndent, WS, C: Integer;
  Last: string;
  Bl: TPasBlocks;
  Opener: Integer;
begin
  if (FLanguage <> slPascal) or not (EditorOptions.SmartIndent or EditorOptions.BlockCompletion) or
    (Sci(SCI_GETSELECTIONS) > 1) then Exit;
  Line := CaretLine;
  if not LineBlank(Line) then Exit;           // Enter inside a line: Auto indent's alone
  Prev := PrevTextLine(Line);
  if LineBlank(Prev) then Exit;               // no line above, or only blank ones
  Last := LastCodeWord(Prev, WS);
  Indent := LineIndent(Prev);
  Opener := LineEndOpener(Prev, Last, WS, Bl);
  if EditorOptions.SmartIndent then
  begin
    NewIndent := SmartIndentAfter(Prev, Last, Opener);
    if NewIndent >= 0 then
    begin
      Sci(SCI_SETLINEINDENTATION, Line, NewIndent);
      GotoPos(Sci(SCI_GETLINEINDENTPOSITION, Line));
    end;
  end;
  { Block completion: a block whose closing word is missing - none, or one that lies at another
    indentation than its opener's line (it closes an outer block) }
  if EditorOptions.BlockCompletion and (Opener >= 0) then
  begin
    C := Bl.Words[Opener].Closer;
    if (C < 0) or (LineIndent(Bl.Words[C].Line) <> Indent) then InsertCloser(Bl, Opener, Line);
  end;
end;

{ the block opened at the end of line Prev, whose last code word Last starts at WS - its word last, or case ... of,
  class(TBase): its opening word's index in Bl, the text's block structure (-1 none); the structure is made only for a
  line that can end so (Bl nil otherwise) }
function TSciEdit.LineEndOpener(Prev: Integer; const Last: string; WS: Integer; out Bl: TPasBlocks): Integer;
var
  K: Integer;
begin
  Result := -1;
  Bl := nil;
  if (Last = 'begin') or (Last = 'try') or (Last = 'repeat') or (Last = 'asm') or (Last = 'record') or
    (Last = 'class') or (Last = 'object') or (Last = 'interface') or (Last = 'dispinterface') or
    (Last = 'of') or (Last = ')') then
    Bl := Blocks;
  if Bl = nil then Exit;
  K := Bl.LastWordBefore(LineEndPos(Prev));
  while (K >= 0) and (Bl.Words[K].Line = Prev) and (Bl.Words[K].Role <> wrOpen) do Dec(K);
  if (K >= 0) and (Bl.Words[K].Line = Prev) and ((Bl.Words[K].Start = WS) or
    ((Bl.Words[K].Kind = bkCase) and (Last = 'of')) or
    ((Bl.Words[K].Kind in [bkClass, bkObject, bkInterface]) and (Last = ')'))) then Result := K;
end;

{ Smart indent's indentation of a new line after line Prev (Last its last code word, Opener the block opened at its
  end, LineEndOpener's): one Block indent in after a line that opens a block or ends with then / do / else / of / a
  section's word, back after the one statement of then / do / else; -1 none of these }
function TSciEdit.SmartIndentAfter(Prev: Integer; const Last: string; Opener: Integer): Integer;
var
  Prev2, WS2, Indent: Integer;
  Last2: string;
begin
  Result := -1;
  Indent := LineIndent(Prev);
  if (Opener >= 0) or (Last = 'then') or (Last = 'do') or (Last = 'else') or (Last = 'of') or
    (Last = 'except') or (Last = 'finally') or (Last = 'var') or (Last = 'const') or (Last = 'type') or
    (Last = 'label') or (Last = 'resourcestring') or (Last = 'threadvar') or (Last = 'uses') or
    (Last = 'private') or (Last = 'protected') or (Last = 'public') or (Last = 'published') then
    Result := Indent + FFileType.BlockIndent
  else if Last = ';' then
  begin
    { the one statement after then / do / else: the line after it goes back }
    Prev2 := PrevTextLine(Prev);
    if (Prev2 >= 0) and (LineIndent(Prev2) < Indent) then
    begin
      Last2 := LastCodeWord(Prev2, WS2);
      if (Last2 = 'then') or (Last2 = 'do') or (Last2 = 'else') then Result := LineIndent(Prev2);
    end;
  end;
end;

function TSciEdit.NewLineIndent(Line: Integer; out Last: string): Integer;
var
  WS: Integer;
  Bl: TPasBlocks;
begin
  Last := LastCodeWord(Line, WS);
  Result := -1;
  if FLanguage = slPascal then Result := SmartIndentAfter(Line, Last, LineEndOpener(Line, Last, WS, Bl));
  if Result < 0 then Result := LineIndent(Line);
end;

{ the closing lines of a block, after the caret's line at its opener's indentation: end; (end
  before else, end. after a program's last begin), try: finally and end;, repeat: until ; }
procedure TSciEdit.InsertCloser(Bl: TPasBlocks; Opener, Line: Integer);
var
  Lines: array of string;
  Indent, I, P, L: Integer;
  Next: string;
begin
  Indent := LineIndent(Bl.Words[Opener].Line);
  case Bl.Words[Opener].Kind of
    bkTry:
      begin
        SetLength(Lines, 2);
        Lines[0] := 'finally';
        Lines[1] := 'end;';
      end;
    bkRepeat:
      begin
        SetLength(Lines, 1);
        Lines[0] := 'until ;';
      end;
  else
    SetLength(Lines, 1);
    Lines[0] := 'end;';
    Next := NextCodeWord(LineEndPos(Line));
    if Bl.Words[Opener].Kind = bkBegin then
      if Next = 'else' then Lines[0] := 'end'
      else if (Next = '') and ((NextCodeWord(0) = 'program') or (NextCodeWord(0) = 'library')) then Lines[0] := 'end.';
  end;
  BeginUndo;
  try
    P := LineEndPos(Line);
    L := Line;
    for I := 0 to High(Lines) do
    begin
      InsertText(P, EolText + Lines[I]);
      Inc(L);
      Sci(SCI_SETLINEINDENTATION, L, Indent);
      P := LineEndPos(L);
    end;
  finally
    EndUndo;
  end;
end;

{ --- the commands of Edit and of the editor's menu --- }

procedure TSciEdit.DuplicateSelection;
begin
  if Ready and not ReadOnly then Sci(SCI_SELECTIONDUPLICATE);
end;

procedure TSciEdit.MoveLines(Up: Boolean);
var
  Ofs: Integer;
begin
  if not Ready or ReadOnly then Exit;
  { Scintilla selects the line it moves: a caret goes back to its place in the line }
  Ofs := -1;
  if Sci(SCI_GETSELECTIONEMPTY) <> 0 then Ofs := CaretPos - PosFromLine(CaretLine);
  if Up then Sci(SCI_MOVESELECTEDLINESUP) else Sci(SCI_MOVESELECTEDLINESDOWN);
  if Ofs >= 0 then GotoPos(PosFromLine(LineFromPos(SelStart)) + Ofs);
  Sci(SCI_SCROLLCARET);
end;

{ the selected lines (else the caret's and the next) as one: each line's end and the next one's
  indentation become one blank }
procedure TSciEdit.JoinLines;
var
  L1, L2, L, A, B: Integer;
begin
  if not Ready or ReadOnly then Exit;
  LinesOf(SelStart, SelEnd, L1, L2);
  if L2 = L1 then Inc(L2);
  if L2 >= LineCount then
  begin
    MessageBeep(0);
    Exit;
  end;
  BeginUndo;
  try
    for L := L2 downto L1 + 1 do
    begin
      A := LineEndPos(L - 1);
      while (A > PosFromLine(L - 1)) and (CharAt(A - 1) in [' ', #9]) do Dec(A);
      B := Sci(SCI_GETLINEINDENTPOSITION, L);
      Sci(SCI_SETTARGETRANGE, A, B);
      if (A > PosFromLine(L - 1)) and (B < LineEndPos(L)) then SciS(SCI_REPLACETARGET, 1, ' ')
      else SciS(SCI_REPLACETARGET, 0, '');
    end;
  finally
    EndUndo;
  end;
  GotoPos(LineEndPos(L1));
end;

{ the selections from the last: a replacement leaves the earlier ones where they are. One selection
  stays selected over its new text (a case may take more or fewer bytes in UTF-8) }
procedure TSciEdit.ChangeCase(Kind: Integer);
var
  N, I, S, E, Before: Integer;
begin
  if not Ready or ReadOnly then Exit;
  N := Sci(SCI_GETSELECTIONS);
  BeginUndo;
  try
    for I := N - 1 downto 0 do
    begin
      S := Sci(SCI_GETSELECTIONNSTART, I);
      E := Sci(SCI_GETSELECTIONNEND, I);
      if S = E then WordAt(Sci(SCI_GETSELECTIONNCARET, I), S, E);
      if E <= S then Continue;
      Before := TextLength;
      CaseRange(S, E, Kind);
      if N = 1 then SetSel(S, E + TextLength - Before);
    end;
  finally
    EndUndo;
  end;
end;

{ by Windows' comparison of the text, without letter case in a language whose words have none
  (Pascal, SQL ...) }
procedure TSciEdit.SortLines;
var
  L1, L2, L, A: Integer;
  Lines: TStringList;
  Old, New: string;
begin
  if not Ready or ReadOnly then Exit;
  LinesOf(SelStart, SelEnd, L1, L2);
  if L2 <= L1 then
  begin
    MessageBeep(0);
    Exit;
  end;
  Lines := TStringList.Create;
  try
    for L := L1 to L2 do Lines.Add(GetLineText(L));
    Old := Lines.Text;
    Lines.CaseSensitive := not SciLanguages[FLanguage].NoCase;
    Lines.Sort;
    if Lines.Text = Old then
      for L := 0 to Lines.Count div 2 - 1 do Lines.Exchange(L, Lines.Count - 1 - L);
    New := '';
    for L := 0 to Lines.Count - 1 do
    begin
      if L > 0 then New := New + EolText;
      New := New + Lines[L];
    end;
  finally
    Lines.Free;
  end;
  A := PosFromLine(L1);
  BeginUndo;
  try
    ReplaceRange(A, LineEndPos(L2) - A, New);
  finally
    EndUndo;
  end;
  SetSel(A, A + Length(New));
end;

function TSciEdit.CanSurround: Boolean;
begin
  Result := Ready and (FLanguage = slPascal);
end;

{ the new lines at the first line's indentation, the lines a block indent further in (blank ones
  stay as they are); the caret where the code of the new part goes - after finally / except -, else
  at the end of the begin }
procedure TSciEdit.Surround(Kind: TSciSurround);
const
  Middles: array[TSciSurround] of string = ('', 'finally', 'except');
var
  L1, L2, L, Ind, Step: Integer;
  Tail: string;
begin
  if not CanSurround or ReadOnly then Exit;
  LinesOf(SelStart, SelEnd, L1, L2);
  Ind := Sci(SCI_GETLINEINDENTATION, L1);
  Step := FFileType.BlockIndent;
  if Kind = ssBeginEnd then Tail := EolText + 'end;'
  else Tail := EolText + Middles[Kind] + EolText + EolText + 'end;';
  BeginUndo;
  try
    InsertText(LineEndPos(L2), Tail);
    if Kind = ssBeginEnd then InsertText(PosFromLine(L1), 'begin' + EolText)
    else InsertText(PosFromLine(L1), 'try' + EolText);
    { the new lines: the head at L1, the lines L1 + 1 .. L2 + 1, then the tail }
    Sci(SCI_SETLINEINDENTATION, L1, Ind);
    for L := L1 + 1 to L2 + 1 do
      if LineEndPos(L) > PosFromLine(L) then
        Sci(SCI_SETLINEINDENTATION, L, Sci(SCI_GETLINEINDENTATION, L) + Step);
    Sci(SCI_SETLINEINDENTATION, L2 + 2, Ind);
    if Kind <> ssBeginEnd then
    begin
      Sci(SCI_SETLINEINDENTATION, L2 + 3, Ind + Step);
      Sci(SCI_SETLINEINDENTATION, L2 + 4, Ind);
    end;
  finally
    EndUndo;
  end;
  if Kind = ssBeginEnd then GotoPos(LineEndPos(L1)) else GotoPos(LineEndPos(L2 + 3));
  Sci(SCI_SCROLLCARET);
end;

{ the search of Select Next / All Occurrences: without letter case in a language whose words have  none (Pascal, SQL ...) }
procedure TSciEdit.SearchFlagsForWords;
begin
  if SciLanguages[FLanguage].NoCase then Sci(SCI_SETSEARCHFLAGS, 0)
  else Sci(SCI_SETSEARCHFLAGS, SCFIND_MATCHCASE);
  Sci(SCI_TARGETWHOLEDOCUMENT);
end;

procedure TSciEdit.SelectNextOccurrence;
begin
  if not Ready then Exit;
  SearchFlagsForWords;
  Sci(SCI_MULTIPLESELECTADDNEXT);
  Sci(SCI_SCROLLCARET);
end;

procedure TSciEdit.SelectAllOccurrences;
begin
  if not Ready then Exit;
  SearchFlagsForWords;
  Sci(SCI_MULTIPLESELECTADDEACH);
end;

{ a caret on the line above or below the main one, at the column of the first caret of the row }
procedure TSciEdit.AddCaret(Below: Boolean);
var
  P, L: Integer;
begin
  if not Ready then Exit;
  P := Sci(SCI_GETSELECTIONNCARET, Sci(SCI_GETMAINSELECTION));
  if P <> FAddedCaret then FCaretColumn := Sci(SCI_GETCOLUMN, P);
  L := LineFromPos(P);
  if Below then Inc(L) else Dec(L);
  if (L < 0) or (L >= LineCount) then
  begin
    MessageBeep(0);
    Exit;
  end;
  P := Sci(SCI_FINDCOLUMN, L, FCaretColumn);
  Sci(SCI_ADDSELECTION, P, P);
  FAddedCaret := P;
  Sci(SCI_SCROLLCARET);
end;

function TSciEdit.CaretCount: Integer;
begin
  Result := Sci(SCI_GETSELECTIONS);
end;

function TSciEdit.SyncEditing: Boolean;
begin
  Result := FSyncOn;
end;

type
  TSyncInts = array of Integer;

{ the runs of IND_SYNC: their starts, ends and values in the arrays (Count runs) }
procedure SyncRuns(E: TSciEdit; var Starts, Ends, Values: TSyncInts; out Count: Integer);
var
  P, Q, N, V: Integer;
begin
  Count := 0;
  N := E.TextLength;
  P := 0;
  while P < N do
  begin
    V := E.Sci(SCI_INDICATORVALUEAT, IND_SYNC, P);
    Q := E.Sci(SCI_INDICATOREND, IND_SYNC, P);
    if Q <= P then Break;
    if V > 0 then
    begin
      if Count = Length(Starts) then
      begin
        SetLength(Starts, Count * 2 + 16);
        SetLength(Ends, Count * 2 + 16);
        SetLength(Values, Count * 2 + 16);
      end;
      Starts[Count] := P;
      Ends[Count] := Q;
      Values[Count] := V;
      Inc(Count);
    end;
    P := Q;
  end;
end;

{ the places of the name Group selected together, the first the main selection }
procedure SyncSelect(E: TSciEdit; Group: Integer);
var
  S, En, V: TSyncInts;
  N, K: Integer;
  First: Boolean;
begin
  SyncRuns(E, S, En, V, N);
  First := True;
  for K := 0 to N - 1 do
    if V[K] = Group + 1 then
    begin
      if First then E.Sci(SCI_SETSELECTION, En[K], S[K]) else E.Sci(SCI_ADDSELECTION, En[K], S[K]);
      First := False;
    end;
  E.Sci(SCI_SETMAINSELECTION, 0);
  E.Sci(SCI_SCROLLCARET);
end;

function TSciEdit.SyncEditStart(Pascal: Boolean): Boolean;
var
  A, B, K, I, P, Q: Integer;
  Text, W: string;
  Names: TStringList;
  RT: TRawToks;
  Starts, Lens: array of Integer;
  N: Integer;

  procedure Add(Start, Len: Integer);
  begin
    if N = Length(Starts) then
    begin
      SetLength(Starts, N * 2 + 16);
      SetLength(Lens, N * 2 + 16);
    end;
    Starts[N] := Start;
    Lens[N] := Len;
    Inc(N);
  end;

begin
  Result := False;
  if not Ready or FSyncOn then Exit;
  A := SelStart;
  B := SelEnd;
  if A >= B then Exit;
  Text := GetRange(A, B);
  N := 0;
  { the names of the selection: a Pascal text's identifiers (no reserved word, comment or string),
    else its words }
  if Pascal then
  begin
    RT := TRawToks.Create(Text, False);
    try
      for K := 0 to RT.N - 1 do
        if RT.T[K].Kind = tkIdent then Add(RT.T[K].Start, RT.T[K].Len);
    finally
      RT.Free;
    end;
  end
  else
  begin
    P := 1;
    while P <= Length(Text) do
      if IdentTab[Text[P]] and not (Text[P] in ['0'..'9']) then
      begin
        Q := P;
        while (Q <= Length(Text)) and IdentTab[Text[Q]] do Inc(Q);
        Add(P - 1, Q - P);
        P := Q;
      end
      else
        Inc(P);
  end;
  Names := TStringList.Create;
  try
    { the names by their count: Objects the count, then the number of each name kept }
    for K := 0 to N - 1 do
    begin
      W := System.Copy(Text, Starts[K] + 1, Lens[K]);
      if Pascal then W := UpperCase(W);
      I := Names.IndexOf(W);
      if I < 0 then Names.AddObject(W, TObject(1)) else Names.Objects[I] := TObject(Integer(Names.Objects[I]) + 1);
    end;
    FSyncCount := 0;
    for I := 0 to Names.Count - 1 do
      if Integer(Names.Objects[I]) > 1 then
      begin
        Inc(FSyncCount);
        Names.Objects[I] := TObject(-FSyncCount);
      end;
    if FSyncCount = 0 then Exit;
    ClearIndicator(IND_SYNC);
    for K := 0 to N - 1 do
    begin
      W := System.Copy(Text, Starts[K] + 1, Lens[K]);
      if Pascal then W := UpperCase(W);
      I := Integer(Names.Objects[Names.IndexOf(W)]);
      if I >= 0 then Continue;
      FillIndicator(IND_SYNC, A + Starts[K], Lens[K], -I);
    end;
  finally
    Names.Free;
  end;
  FSyncOn := True;
  FSyncGroup := 0;
  SyncSelect(Self, 0);
  Result := True;
end;

procedure TSciEdit.SyncEditEnd;
var
  P: Integer;
begin
  if not FSyncOn then Exit;
  FSyncOn := False;
  ClearIndicator(IND_SYNC);
  P := CaretPos;
  Sci(SCI_SETEMPTYSELECTION, P);
end;

{ after a change or a move: the places of the name being edited boxed again (typing over a place
  takes its box), a click on another name selects its places, the caret away from them ends it }
procedure SyncEditUpdate(E: TSciEdit);
var
  S, En, V: TSyncInts;
  N, K, P, A, B, Lo, Hi: Integer;
begin
  for K := 0 to E.Sci(SCI_GETSELECTIONS) - 1 do
  begin
    A := E.Sci(SCI_GETSELECTIONNSTART, K);
    B := E.Sci(SCI_GETSELECTIONNEND, K);
    while (A > 0) and IdentTab[E.CharAt(A - 1)] do Dec(A);
    while (B < E.TextLength) and IdentTab[E.CharAt(B)] do Inc(B);
    if B > A then
    begin
      E.FillIndicator(IND_SYNC, A, B - A, E.FSyncGroup + 1);
    end;
  end;
  SyncRuns(E, S, En, V, N);
  if N = 0 then
  begin
    E.SyncEditEnd;
    Exit;
  end;
  Lo := S[0];
  Hi := En[N - 1];
  P := E.CaretPos;
  if (P < Lo) or (P > Hi) then
  begin
    E.SyncEditEnd;
    Exit;
  end;
  if E.Sci(SCI_GETSELECTIONS) = 1 then
    for K := 0 to N - 1 do
      if (P >= S[K]) and (P <= En[K]) and (V[K] <> E.FSyncGroup + 1) then
      begin
        E.FSyncGroup := V[K] - 1;
        SyncSelect(E, E.FSyncGroup);
        E.Sci(SCI_SETSELECTION, P, P);
        SyncSelect(E, E.FSyncGroup);
        Break;
      end;
end;

procedure TSciEdit.ExpandSelection;
var
  A, B, S, E, L1, L2, N: Integer;
  OK: Boolean;
  Bl: TPasBlocks;
begin
  if not Ready then Exit;
  A := SelStart;
  B := SelEnd;
  { another selection than the one made last: the history begins again }
  if (A <> FExpanded.X) or (B <> FExpanded.Y) then SetLength(FSelHistory, 0);
  S := A;
  E := B;
  OK := False;
  if (FLanguage = slPascal) and (TextLength <= MaxBlocksText) then
  begin
    Bl := TPasBlocks.Create(GetText, True);
    try
      OK := Bl.ExpandRange(S, E);
    finally
      Bl.Free;
    end;
  end
  else
  begin
    { the word, the lines, the whole text }
    if (A = B) and (WordAt(A, S, E) <> '') then OK := True;
    if not OK then
    begin
      L1 := LineFromPos(A);
      L2 := LineFromPos(B);
      S := PosFromLine(L1);
      E := LineEndPos(L2);
      OK := (S < A) or (E > B);
    end;
    if not OK then
    begin
      S := 0;
      E := TextLength;
      OK := (S < A) or (E > B);
    end;
  end;
  if not OK then
  begin
    MessageBeep(0);
    Exit;
  end;
  N := Length(FSelHistory);
  SetLength(FSelHistory, N + 1);
  FSelHistory[N] := Point(Sci(SCI_GETANCHOR), CaretPos);
  SetSel(S, E);
  FExpanded := Point(S, E);
end;

function TSciEdit.CanShrinkSelection: Boolean;
begin
  Result := (Length(FSelHistory) > 0) and Ready and (SelStart = FExpanded.X) and (SelEnd = FExpanded.Y);
end;

procedure TSciEdit.ShrinkSelection;
var
  N: Integer;
begin
  if not CanShrinkSelection then
  begin
    MessageBeep(0);
    Exit;
  end;
  N := High(FSelHistory);
  SetSel(FSelHistory[N].X, FSelHistory[N].Y);
  SetLength(FSelHistory, N);
  FExpanded := Point(SelStart, SelEnd);
end;

const
  PascalFoldActions = [sfFoldMethods, sfFoldClasses, sfFoldSections, sfFoldNested, sfFoldRegions];

function TSciEdit.CanFold(Action: TSciFoldAction): Boolean;
begin
  Result := EditorOptions.ShowFolding and SciLanguages[FLanguage].Folds and
    (not (Action in PascalFoldActions) or (FLanguage = slPascal));
end;

{ the folding commands: every fold, the fold at the caret, the top level, and a Pascal text's folds
  of a kind }
procedure TSciEdit.Fold(Action: TSciFoldAction);
var
  Line, Lv: Integer;
  Bl: TPasBlocks;

  procedure FoldKind(Kind: TPasFoldKind; NestedOnly: Boolean);
  var
    K: Integer;
  begin
    for K := 0 to Bl.FoldCount - 1 do
      if (Bl.Folds[K].Kind = Kind) and (not NestedOnly or Bl.Folds[K].Nested) then ContractLine(Bl.Folds[K].Line);
  end;

begin
  if not Ready then Exit;
  { a Pascal text's fold levels made now if the text changed since; nil: another language, a text
    too long for a block structure }
  Bl := Blocks;
  if not CanFold(Action) or (Action in PascalFoldActions) and (Bl = nil) then
  begin
    MessageBeep(0);
    Exit;
  end;
  case Action of
    { every level: a fold unfolded shows the ones inside it folded }
    sfFoldAll:
      for Line := LineCount - 1 downto 0 do ContractLine(Line);
    sfUnfoldAll: Sci(SCI_FOLDALL, SC_FOLDACTION_EXPAND);
    sfFold, sfUnfold, sfToggle:
      begin
        Line := CaretLine;
        { the caret's line when it begins a fold, else the fold it lies in }
        if not FoldHeader(Line) or (Action = sfFold) and (Sci(SCI_GETFOLDEXPANDED, Line) = 0) then
          Line := Sci(SCI_GETFOLDPARENT, Line);
        if Line < 0 then
        begin
          MessageBeep(0);
          Exit;
        end;
        if (Action = sfUnfold) or (Action = sfToggle) and (Sci(SCI_GETFOLDEXPANDED, Line) = 0) then
          Sci(SCI_FOLDLINE, Line, SC_FOLDACTION_EXPAND)
        else
          ContractLine(Line);
      end;
    { the folds no other fold holds - a unit's sections -, the ones inside keeping their state }
    sfFoldUnit:
      for Line := 0 to LineCount - 1 do
      begin
        Lv := Sci(SCI_GETFOLDLEVEL, Line);
        if (Lv and SC_FOLDLEVELHEADERFLAG <> 0) and (Lv and SC_FOLDLEVELNUMBERMASK = SC_FOLDLEVELBASE) then
          ContractLine(Line);
      end;
    sfFoldMethods: FoldKind(fkRoutine, False);
    sfFoldClasses: FoldKind(fkType, False);
    sfFoldSections: FoldKind(fkSection, False);
    sfFoldNested: FoldKind(fkRoutine, True);
    sfFoldRegions: FoldKind(fkRegion, False);
  end;
  { a caret in what was folded goes to the first line of the outermost fold that hides it }
  Line := CaretLine;
  while (Line >= 0) and (Sci(SCI_GETLINEVISIBLE, Line) = 0) do Line := Sci(SCI_GETFOLDPARENT, Line);
  if (Line >= 0) and (Line <> CaretLine) then GotoPos(PosFromLine(Line));
  Sci(SCI_SCROLLCARET);
  FMarksDirty := True;
  if Bars <> nil then
  begin
    Bars.Update;
    Bars.Paint;
  end;
end;

{ the zoom is the window's: an editor no window has takes it when one takes it (ApplyView) }
procedure TSciEdit.ApplyZoom;
begin
  if (FWindow <> nil) and Assigned(FOnZoom) then FWindow.ApplyZoom;
end;

{ the selected word's other places (Highlight occurrences of the selected word) }
procedure TSciEdit.UpdateOccurrences;
var
  S, E, WS, WE, K: Integer;
  W: string;
  Places: TList;
begin
  S := SelStart;
  E := SelEnd;
  W := '';
  if (E > S) and (E - S < 100) and (Sci(SCI_GETSELECTIONS) = 1) then
  begin
    WS := Sci(SCI_WORDSTARTPOSITION, S, 1);
    WE := Sci(SCI_WORDENDPOSITION, S, 1);
    if (WS = S) and (WE = E) then W := GetRange(S, E);
  end;
  if W = FLastOccurrenceWord then Exit;
  FLastOccurrenceWord := W;
  ClearIndicator(IND_OCCURRENCE);
  if W = '' then Exit;
  Places := TList.Create;
  try
    WordPlaces(W, Places, False);
    for K := 0 to Places.Count - 1 do
      if Integer(Places[K]) <> S then FillIndicator(IND_OCCURRENCE, Integer(Places[K]), Length(W));
  finally
    Places.Free;
  end;
end;

{ the places of the word W as a whole word (in any letter case where the language's words have
  none); Code: not in comments and strings. At most 5000, none in a text above 4 MB. }
procedure TSciEdit.WordPlaces(const W: string; Places: TList; Code: Boolean);
var
  Len, P, DocLen, Flags: Integer;
begin
  Places.Clear;
  DocLen := TextLength;
  if (W = '') or (DocLen > 4000000) or not Ready then Exit;
  Len := Length(W);
  Flags := SCFIND_WHOLEWORD;
  if not SciLanguages[FLanguage].NoCase then Flags := Flags or SCFIND_MATCHCASE;
  Sci(SCI_SETSEARCHFLAGS, Flags);
  P := 0;
  while (P < DocLen) and (Places.Count < 5000) do
  begin
    Sci(SCI_SETTARGETSTART, P);
    Sci(SCI_SETTARGETEND, DocLen);
    P := SciS(SCI_SEARCHINTARGET, Len, W);
    if P < 0 then Break;
    { styled as far as the place (the lines before keep theirs): not to the end of a large text when the last place
      comes before it }
    if Code then StyleTo(P + Len);
    if not Code or not IsCommentOrString(P) then Places.Add(Pointer(P));
    Inc(P, Len);
  end;
end;

{ --- text access --- }

{ the text read last while the document has not changed since: SCN_MODIFIED drops it, and
  SCN_SAVEPOINTLEFT, which an edit sends before its SCN_MODIFIED. A document no window has cannot
  change - the pages that are not shown are read by code insight, the To-Do List, a compile -,
  one in a window is read once between two changes, not at every call. }
function TSciEdit.GetText: string;
var
  L: Integer;
begin
  if FTextValid then
  begin
    Result := FText;
    Exit;
  end;
  L := TextLength;
  SetLength(Result, L);
  if L > 0 then
    Sci(SCI_GETTEXT, L + 1, Integer(PChar(Result)));
  FText := Result;
  FTextValid := FDirectPtr <> nil;
end;

procedure TSciEdit.SetText(const S: string);
begin
  Sci(SCI_SETTEXT, 0, Integer(PChar(S)));
end;

function TSciEdit.TextLength: Integer;
begin
  if FTextValid then Result := Length(FText)
  else Result := Sci(SCI_GETLENGTH);
end;

function TSciEdit.LineCount: Integer;
begin
  Result := Sci(SCI_GETLINECOUNT);
end;

function TSciEdit.GetLineText(Line: Integer): string;
begin
  if (Line < 0) or (Line >= LineCount) then
    Result := ''
  else
    Result := GetRange(PosFromLine(Line), LineEndPos(Line));
end;

function TSciEdit.GetRange(StartPos, EndPos: Integer): string;
var
  L, DocLen: Integer;
begin
  Result := '';
  DocLen := TextLength;
  if StartPos < 0 then StartPos := 0;
  if EndPos > DocLen then EndPos := DocLen;
  L := EndPos - StartPos;
  if L <= 0 then Exit;
  SetLength(Result, L);
  Move(PChar(Sci(SCI_GETRANGEPOINTER, StartPos, L))^, Result[1], L);
end;

function TSciEdit.CharAt(Pos: Integer): Char;
begin
  if (Pos < 0) or (Pos >= TextLength) then
    Result := #0
  else
    Result := Char(Sci(SCI_GETCHARAT, Pos) and $FF);
end;

function TSciEdit.StyleAt(Pos: Integer): Integer;
begin
  Result := Sci(SCI_GETSTYLEINDEXAT, Pos);
  { a name by kind, a flow-control word, a user's identifier: the lexer's own style }
  Result := LexStyle(Result);
end;

{ A lexer begins in the state of the style before its first character. Begun inside a line, it
  takes the style of the word there for a state: Lexilla's Pascal lexer, begun right after a
  reserved word, stays in the reserved word's style to the end of its run - and the text after it
  counts as styled. Begun on a line after the styled ones, it would leave the lines between
  unstyled. So it begins where Scintilla begins: at the start of the line the styles end in }
procedure TSciEdit.StyleTo(ToPos: Integer);
var
  E: Integer;
begin
  E := Sci(SCI_GETENDSTYLED);
  if (ToPos >= 0) and (ToPos <= E) then Exit;
  Sci(SCI_COLOURISE, PosFromLine(LineFromPos(E)), ToPos);
end;

function TSciEdit.CaretPos: Integer;
begin
  Result := Sci(SCI_GETCURRENTPOS);
end;

function TSciEdit.CaretLine: Integer;
begin
  Result := Sci(SCI_LINEFROMPOSITION, CaretPos);
end;

function TSciEdit.CaretCol: Integer;
begin
  Result := Sci(SCI_GETCOLUMN, CaretPos);
end;

function TSciEdit.SelStart: Integer;
begin
  Result := Sci(SCI_GETSELECTIONSTART);
end;

function TSciEdit.SelEnd: Integer;
begin
  Result := Sci(SCI_GETSELECTIONEND);
end;

function TSciEdit.SelText: string;
begin
  Result := GetRange(SelStart, SelEnd);
end;

procedure TSciEdit.SetSel(AnchorPos, CaretPosition: Integer);
begin
  Sci(SCI_SETSEL, AnchorPos, CaretPosition);
end;

procedure TSciEdit.ReplaceSel(const S: string);
begin
  SciS(SCI_REPLACESEL, 0, S);
end;

procedure TSciEdit.InsertText(Pos: Integer; const S: string);
begin
  SciS(SCI_INSERTTEXT, Pos, S);
end;

procedure TSciEdit.ReplaceRange(Pos, Len: Integer; const S: string; Minimal: Boolean);
begin
  Sci(SCI_SETTARGETRANGE, Pos, Pos + Len);
  if Minimal then SciS(SCI_REPLACETARGETMINIMAL, Length(S), S)
  else SciS(SCI_REPLACETARGET, Length(S), S);
end;

procedure TSciEdit.DeleteRange(Pos, Len: Integer);
begin
  Sci(SCI_DELETERANGE, Pos, Len);
end;

function TSciEdit.PosFromLine(Line: Integer): Integer;
begin
  Result := Sci(SCI_POSITIONFROMLINE, Line);
end;

function TSciEdit.LineFromPos(Pos: Integer): Integer;
begin
  Result := Sci(SCI_LINEFROMPOSITION, Pos);
end;

function TSciEdit.LineEndPos(Line: Integer): Integer;
begin
  Result := Sci(SCI_GETLINEENDPOSITION, Line);
end;

function TSciEdit.PointFromPos(Pos: Integer): TPoint;
begin
  Result.X := Sci(SCI_POINTXFROMPOSITION, 0, Pos);
  Result.Y := Sci(SCI_POINTYFROMPOSITION, 0, Pos);
end;

function TSciEdit.ScreenPointBelow(Pos: Integer): TPoint;
begin
  Result := PointFromPos(Pos);
  Result := ClientToScreen(Point(Result.X, Result.Y + TextHeight + 2));
end;

function TSciEdit.PosFromPoint(X, Y: Integer): Integer;
begin
  Result := Sci(SCI_POSITIONFROMPOINTCLOSE, X, Y);
end;

function TSciEdit.TextHeight: Integer;
begin
  Result := Sci(SCI_TEXTHEIGHT, 0);
end;

function TSciEdit.IsIdentChar(C: Char): Boolean;
begin
  Result := IdentTab[C];   // the Pascal lexer's table
end;

function TSciEdit.WordAt(Pos: Integer; out StartPos, EndPos: Integer): string;
begin
  StartPos := Sci(SCI_WORDSTARTPOSITION, Pos, 1);
  EndPos := Sci(SCI_WORDENDPOSITION, Pos, 1);
  if EndPos > StartPos then
    Result := GetRange(StartPos, EndPos)
  else
    Result := '';
end;

function TSciEdit.DesignatorAt(Pos: Integer; Hover: Boolean; out StartPos, EndPos: Integer): string;

  { the start of the name whose qualifiers end with the character at P: back past the '^' and the
    bracket pairs to the name; -1 when there is none. A pair ends at its line: brackets in comments
    and strings do not count }
  function NameEndingAt(P: Integer): Integer;
  var
    Depth: Integer;
    C, Open, Close: Char;
  begin
    Result := -1;
    while True do
    begin
      C := CharAt(P);
      if C = '^' then
        Dec(P)
      else if ((C = ']') or Hover and (C = ')')) and not IsCommentOrString(P) then
      begin
        Close := C;
        if C = ']' then Open := '[' else Open := '(';
        Depth := 0;
        repeat
          C := CharAt(P);
          if C in [#0, #10, #13] then Exit;
          if not IsCommentOrString(P) then
            if C = Close then Inc(Depth)
            else if C = Open then Dec(Depth);
          Dec(P);
        until Depth = 0;
      end
      else
        Break;
    end;
    if not IsIdentChar(CharAt(P)) then Exit;
    while IsIdentChar(CharAt(P - 1)) do Dec(P);
    Result := P;
  end;

var
  P: Integer;
begin
  if Hover and (CharAt(Pos) = '^') then
  begin
    { the mouse on a '^' (a character, where the caret is between two): the designator it ends -
      not the word before it, which WordAt gives for a place right after a word }
    Result := '';
    StartPos := Pos;
    EndPos := Pos;
    P := NameEndingAt(Pos);
    if P < 0 then Exit;
    StartPos := P;
    EndPos := Pos + 1;
  end
  else
  begin
    Result := WordAt(Pos, StartPos, EndPos);
    if Result = '' then Exit;
  end;
  { the names before it, each with its '.' }
  while CharAt(StartPos - 1) = '.' do
  begin
    P := NameEndingAt(StartPos - 2);
    if P < 0 then Break;
    StartPos := P;
  end;
  Result := GetRange(StartPos, EndPos);
end;

function TSciEdit.IsCommentOrString(Pos: Integer): Boolean;
begin
  Result := Byte(StyleAt(Pos)) in SciQuotedStyles[FLanguage];
end;

function TSciEdit.Overwrite: Boolean;
begin
  Result := Sci(SCI_GETOVERTYPE) <> 0;
end;

procedure TSciEdit.GotoPos(Pos: Integer);
begin
  Sci(SCI_GOTOPOS, Pos);
end;

function TSciEdit.ValidLine(Line: Integer): Integer;
begin
  Result := Line;
  if Result >= LineCount then Result := LineCount - 1;
  if Result < 0 then Result := 0;
end;

procedure TSciEdit.GotoLineCol(Line, Col: Integer; CenterView: Boolean);
begin
  Line := ValidLine(Line);
  GotoLinePos(Line, Sci(SCI_FINDCOLUMN, Line, Col), CenterView);
end;

procedure TSciEdit.GotoLineByte(Line, ByteCol: Integer; CenterView: Boolean);
var
  P, E: Integer;
begin
  Line := ValidLine(Line);
  P := PosFromLine(Line);
  E := LineEndPos(Line);
  if ByteCol > 0 then Inc(P, ByteCol);
  if P > E then P := E;
  { inside a character of several bytes: its start }
  if P < E then P := Sci(SCI_POSITIONBEFORE, Sci(SCI_POSITIONAFTER, P));
  GotoLinePos(Line, P, CenterView);
end;

procedure TSciEdit.GotoLinePos(Line, P: Integer; CenterView: Boolean);
var
  Visible, First, VisLine: Integer;
begin
  Sci(SCI_ENSUREVISIBLE, Line);
  if CenterView then
  begin
    Visible := Sci(SCI_LINESONSCREEN);
    First := Sci(SCI_GETFIRSTVISIBLELINE);
    VisLine := Sci(SCI_VISIBLEFROMDOCLINE, Line);
    if (VisLine < First + 2) or (VisLine > First + Visible - 3) then
      Sci(SCI_SETFIRSTVISIBLELINE, VisLine - Visible div 3);
  end;
  Sci(SCI_GOTOPOS, P);
  Sci(SCI_CHOOSECARETX);
end;

procedure TSciEdit.ShowLineAtTop(Line: Integer);
begin
  Sci(SCI_ENSUREVISIBLE, Line);
  Sci(SCI_SETFIRSTVISIBLELINE, Sci(SCI_VISIBLEFROMDOCLINE, Line));
end;

procedure TSciEdit.GotoLineColVirtual(Line, Col: Integer);
var
  Len: Integer;
begin
  { a column past the end of the line is reached through virtual space: the blanks are only
    inserted when something is typed there }
  GotoLineCol(Line, Col, True);
  Len := Sci(SCI_GETCOLUMN, LineEndPos(Line));
  if (Col > Len) and (CaretPos = LineEndPos(Line)) then
  begin
    Sci(SCI_SETSELECTIONNANCHORVIRTUALSPACE, 0, Col - Len);
    Sci(SCI_SETSELECTIONNCARETVIRTUALSPACE, 0, Col - Len);
    Sci(SCI_CHOOSECARETX);
  end;
end;

procedure TSciEdit.BeginUndo;
begin
  Sci(SCI_BEGINUNDOACTION);
end;

procedure TSciEdit.EndUndo;
begin
  Sci(SCI_ENDUNDOACTION);
end;

function TSciEdit.UndoCurrent: Integer;
begin
  if Ready then Result := Sci(SCI_GETUNDOCURRENT) else Result := -1;
end;

procedure TSciEdit.WriterStep(BeforeCur, BeforeCaret: Integer);
begin
  if not Ready then Exit;
  if EditorOptions.GroupUndo and (FWriterCur >= 0) and (BeforeCur = FWriterCur) and (BeforeCaret = FWriterCaret) then
    Inc(FWriterSteps)
  else
    FWriterSteps := 1;
  FWriterCur := Sci(SCI_GETUNDOCURRENT);
  FWriterCaret := CaretPos;
  FWriterPending := True;
end;

{ after the writes of undoable writers (WriterStep), while nothing else changed the undo history:
  first the step that takes back no text, then the writes in a row at once }
procedure TSciEdit.Undo;
var
  I, N: Integer;
begin
  if (FWriterCur >= 0) and (Sci(SCI_GETUNDOCURRENT) = FWriterCur) then
  begin
    if FWriterPending then
    begin
      FWriterPending := False;
      Exit;
    end;
    N := FWriterSteps;
    FWriterCur := -1;
    for I := 1 to N do Sci(SCI_UNDO);
    Exit;
  end;
  FWriterCur := -1;
  Sci(SCI_UNDO);
end;

procedure TSciEdit.Redo;
begin
  Sci(SCI_REDO);
end;

function TSciEdit.CanUndo: Boolean;
begin
  Result := Sci(SCI_CANUNDO) <> 0;
end;

function TSciEdit.CanRedo: Boolean;
begin
  Result := Sci(SCI_CANREDO) <> 0;
end;

{ the selection, else the block Persistent blocks keeps }
procedure TSciEdit.Cut;
var
  A, B: Integer;
begin
  if (Sci(SCI_GETSELECTIONEMPTY) <> 0) and BlockRange(A, B) then
  begin
    Sci(SCI_COPYRANGE, A, B);
    Sci(SCI_DELETERANGE, A, B - A);
  end
  else
    Sci(SCI_CUT);
end;

procedure TSciEdit.Copy;
var
  A, B: Integer;
begin
  if (Sci(SCI_GETSELECTIONEMPTY) <> 0) and BlockRange(A, B) then Sci(SCI_COPYRANGE, A, B)
  else Sci(SCI_COPY);
end;

procedure TSciEdit.Paste;
begin
  Sci(SCI_PASTE);
end;

function TSciEdit.CanPaste: Boolean;
begin
  Result := Sci(SCI_CANPASTE) <> 0;
end;

procedure TSciEdit.SelectAll;
begin
  Sci(SCI_SELECTALL);
end;

{ asked of every page at each update of the actions: a document no window has answers from what
  was noted when it left its window (it has not changed since) }
function TSciEdit.GetModified: Boolean;
begin
  if FDirectPtr = nil then Result := FModifiedCache
  else Result := (Sci(SCI_GETMODIFY) <> 0) and not FAtSaved;
end;

{ the document holds the text of the save point: compared only when the lengths agree, the two
  parts on either side of Scintilla's gap apart, so that the comparison does not move the gap }
function TSciEdit.IsSavedText: Boolean;
var
  L, G: Integer;
begin
  L := Sci(SCI_GETLENGTH);
  Result := L = Length(FSavedText);
  if not Result or (L = 0) then Exit;
  G := Sci(SCI_GETGAPPOSITION);
  if (G < 0) or (G > L) then G := L;
  if G > 0 then
    Result := CompareMem(PChar(Sci(SCI_GETRANGEPOINTER, 0, G)), Pointer(FSavedText), G);
  if Result and (G < L) then
    Result := CompareMem(PChar(Sci(SCI_GETRANGEPOINTER, G, L - G)), @FSavedText[G + 1], L - G);
end;

function TSciEdit.GetReadOnly: Boolean;
begin
  if FDirectPtr = nil then Result := FReadOnlyCache
  else Result := Sci(SCI_GETREADONLY) <> 0;
end;

procedure TSciEdit.SetReadOnly(Value: Boolean);
begin
  Sci(SCI_SETREADONLY, Ord(Value));
end;

{ --- files --- }

procedure TSciEdit.LoadFromString(const S: string);
var
  I, CrLf, Lf, Cr: Integer;
  WasRO: Boolean;
begin
  { detect the line-ending style and literal tabs }
  CrLf := 0; Lf := 0; Cr := 0;
  FHasTabs := False;
  I := 1;
  while I <= Length(S) do
  begin
    case S[I] of
      #13:
        if (I < Length(S)) and (S[I + 1] = #10) then
        begin
          Inc(CrLf);
          Inc(I);
        end
        else
          Inc(Cr);
      #10: Inc(Lf);
      #9: FHasTabs := True;
    end;
    Inc(I);
    if CrLf + Lf + Cr > 2000 then Break;
  end;
  if (Lf > CrLf) and (Lf >= Cr) then FEolMode := SC_EOL_LF
  else if (Cr > CrLf) and (Cr > Lf) then FEolMode := SC_EOL_CR
  else FEolMode := SC_EOL_CRLF;
  WasRO := ReadOnly;
  ReadOnly := False;
  Sci(SCI_SETUNDOCOLLECTION, 0);
  Sci(SCI_SETCHANGEHISTORY, SC_CHANGE_HISTORY_DISABLED);
  Sci(SCI_SETEOLMODE, FEolMode);
  PutText(S);
  Sci(SCI_SETUNDOCOLLECTION, 1);
  Sci(SCI_EMPTYUNDOBUFFER);
  SetSavePoint;
  Sci(SCI_GOTOPOS, 0);
  ReadOnly := WasRO;
  Sci(SCI_SETSCROLLWIDTH, 1);        // the widest line of the old text is no measure any more
  ApplyOptions;
end;


{ Scintilla's code page for the encoding: UTF-8 for the Unicode encodings, the code page for
  the double-byte ones, 0 (single bytes, shown in the character set of the code page - see
  ApplyOptions) for the others }
procedure TSciEdit.ApplyCodePage;
begin
  if not Ready then Exit;
  if IsUnicodeEncoding(FEncoding) then
    Sci(SCI_SETCODEPAGE, SC_CP_UTF8)
  else
    case FEncoding.CodePage of
      932, 936, 949, 950: Sci(SCI_SETCODEPAGE, FEncoding.CodePage);
    else
      Sci(SCI_SETCODEPAGE, 0);
    end;
end;

{ the whole text by its length: SCI_SETTEXT would end it at the first NUL byte }
procedure TSciEdit.PutText(const S: string);
begin
  Sci(SCI_CLEARALL);
  Sci(SCI_ADDTEXT, Length(S), Integer(PChar(S)));
end;

{ the file's bytes as editor text of FEncoding (Detect: FEncoding is found from the bytes);
  LoadFromString applies the options (character set) for it }
procedure TSciEdit.LoadFile(const FileName: string; Detect: Boolean; E: TSdEncoding);
var
  S: string;
begin
  { the file first: a read that fails leaves the text and its encoding as they were }
  S := DecodeFile(ReadFileU(FileName), E, Detect);
  FEncoding := E;
  ApplyCodePage;
  LoadFromString(S);
end;

procedure TSciEdit.LoadFromFile(const FileName: string);
begin
  LoadFile(FileName, True, FEncoding);
end;

procedure TSciEdit.LoadFromStringAs(const S: string; const AEncoding: TSdEncoding);
begin
  Ready;
  FEncoding := AEncoding;
  ApplyCodePage;
  LoadFromString(S);
end;

procedure TSciEdit.LoadFromFileAs(const FileName: string; const AEncoding: TSdEncoding);
begin
  LoadFile(FileName, False, AEncoding);
end;

function TSciEdit.ConversionLoss(const AEncoding: TSdEncoding; out Lost: Boolean): Boolean;
var
  S: string;
begin
  Result := ConvertText(GetText, FEncoding, AEncoding, S, Lost);
end;

function TSciEdit.ConvertTo(const AEncoding: TSdEncoding): Boolean;
var
  S: string;
  Lost, WasRO: Boolean;
  Line, L, N: Integer;
  Lines, Marks: array of Integer;
begin
  Result := ConvertText(GetText, FEncoding, AEncoding, S, Lost);
  if not Result then Exit;
  Line := CaretLine;
  { the lines stay, the document is made again (PutText) and its markers would go with it - the
    breakpoints, the bookmarks: kept line by line }
  N := 0;
  L := MarkerNext(0, -1);
  while L >= 0 do
  begin
    if N = Length(Lines) then
    begin
      SetLength(Lines, 2 * N + 16);
      SetLength(Marks, 2 * N + 16);
    end;
    Lines[N] := L;
    Marks[N] := MarkerGet(L);
    Inc(N);
    L := MarkerNext(L + 1, -1);
  end;
  FEncoding := AEncoding;
  ApplyCodePage;
  ApplyOptions;
  { a read-only document takes no text: the conversion is no edit of the user's }
  WasRO := ReadOnly;
  ReadOnly := False;
  try
    PutText(S);
  finally
    ReadOnly := WasRO;
  end;
  Sci(SCI_EMPTYUNDOBUFFER);          // the undo history holds the bytes of the old encoding
  for L := 0 to N - 1 do Sci(SCI_MARKERADDSET, Lines[L], Marks[L]);
  if N > 0 then RefreshLineColours;
  GotoLineCol(Line, 0);
end;

function TSciEdit.FileBytes: string;
var
  Lost: Boolean;
begin
  Result := EncodeFile(GetText, FEncoding, Lost);
end;

function TSciEdit.SaveToFile(const FileName: string): string;
begin
  Result := FileBytes;
  WriteFileU(FileName, Result);
  SetSavePoint;
end;

procedure TSciEdit.SetSavePoint;
begin
  Sci(SCI_SETSAVEPOINT);
  FSavedText := GetText;               // what an edit is compared with (typed back: not modified)
  FAtSaved := False;
end;
{ --- markers --- }

{ a marker added or deleted: the text colour of the marked lines, the scroll bar's markers }
procedure TSciEdit.MarkerChanged(Marker: Integer);
begin
  if Marker >= MK_BREAK_INVALID_LINE then RefreshLineColours;   // (it sets FLineMarks)
  if Marker <> MK_OVERRIDE then
  begin
    FMarksDirty := True;
    ScheduleIdle;
  end;
end;

procedure TSciEdit.MarkerAdd(Line, Marker: Integer);
begin
  if (MarkerGet(Line) and (1 shl Marker)) = 0 then
  begin
    Sci(SCI_MARKERADD, Line, Marker);
    MarkerChanged(Marker);
  end;
end;

procedure TSciEdit.MarkerDelete(Line, Marker: Integer);
begin
  Sci(SCI_MARKERDELETE, Line, Marker);
  MarkerChanged(Marker);
end;

procedure TSciEdit.MarkerDeleteAll(Marker: Integer);
begin
  Sci(SCI_MARKERDELETEALL, Cardinal(Marker));
  MarkerChanged(Marker);
end;

function TSciEdit.MarkerGet(Line: Integer): Integer;
begin
  Result := Sci(SCI_MARKERGET, Line);
end;

function TSciEdit.MarkerNext(FromLine, Mask: Integer): Integer;
begin
  { -1 (not 0) without a window, so that marker loops end }
  if Ready then Result := Sci(SCI_MARKERNEXT, FromLine, Mask) else Result := -1;
end;

const
  { the lines with a band, by the marker that draws it - the execution point before the error line before the
    breakpoints, as the line's background (the last marker drawn) -, and the elements of their colours }
  LineBandElements: array[0..4] of TEditorElement = (eeExecutionPoint, eeErrorLine, eeEnabledBreak,
    eeDisabledBreak, eeInvalidBreak);
  LineBandMarks: array[0..4] of Integer = (MK_EXEC_LINE, MK_ERROR_LINE, MK_BREAK_LINE,
    MK_BREAK_DISABLED_LINE, MK_BREAK_INVALID_LINE);

{ the band of a line's markers M (LineBandMarks' index; -1: none) }
function LineBand(M: Integer): Integer;
begin
  Result := 0;
  while (Result <= High(LineBandMarks)) and (M and (1 shl LineBandMarks[Result]) = 0) do Inc(Result);
  if Result > High(LineBandMarks) then Result := -1;
end;

{ The text of a marked line in its band's colour (the Color page); the values at its end too }
procedure TSciEdit.RefreshLineColours;
var
  L, S, E, K: Integer;
begin
  FLineForeDirty := False;
  ClearIndicator(IND_LINEFORE);
  L := MarkerNext(0, MK_LINE_MASK);
  FLineMarks := L >= 0;      // the lines' markers as they are now (deleted lines take theirs along)
  while L >= 0 do
  begin
    K := LineBand(Sci(SCI_MARKERGET, L));
    S := PosFromLine(L);
    E := LineEndPos(L);
    if (K >= 0) and (E > S) then
    begin
      { one indicator for every kind of line: the colour is the range's value }
      FillIndicator(IND_LINEFORE, S, E - S,
        SC_INDICVALUEBIT or SciColor(ElementFore(EditorOptions.Colors, LineBandElements[K])));
    end;
    L := MarkerNext(L + 1, MK_LINE_MASK);
  end;
  if Length(FValueLines) > 0 then WriteLineNotes;
end;

procedure TSciEdit.ShowUnused(const Starts, Lens, Hints: array of Integer; Count: Integer);
begin
  if Ready then FillRanges(IND_UNUSED, Starts, Lens, Hints, Count);
end;

function TSciEdit.UnusedAt(Pos: Integer): Integer;
begin
  Result := -1;
  if not Ready or (Pos < 0) or (Pos >= TextLength) then Exit;
  Result := Sci(SCI_INDICATORVALUEAT, IND_UNUSED, Pos) - 1;
end;

procedure TSciEdit.ShowParamNames(A, B: Integer; const Positions: array of Integer; const Texts: array of string;
  Count: Integer);
var
  I: Integer;
begin
  if not Ready or not SciInlineHintsSupported then Exit;
  if A < 0 then Sci(SCI_INLINEHINTCLEARALL) else Sci(SCI_INLINEHINTCLEARRANGE, A, B);
  for I := 0 to Count - 1 do SciS(SCI_INLINEHINTADD, Positions[I], Texts[I]);
end;

{ --- TSciLineNotes --- }

procedure TSciLineNotes.Add(Line: Integer; const Text: string; Style: Integer);
begin
  if Count = Length(Lines) then
  begin
    SetLength(Lines, Count * 2 + 16);
    SetLength(Texts, Length(Lines));
    SetLength(Styles, Length(Lines));
    SetLength(FOrder, Length(Lines));
  end;
  Lines[Count] := Line;
  Texts[Count] := Text;
  Styles[Count] := Style;
  FOrder[Count] := Count;
  Inc(Count);
end;

function TSciLineNotes.Compare(I, J: Integer): Integer;
begin
  Result := Lines[I] - Lines[J];
  if Result = 0 then Result := FOrder[I] - FOrder[J];
end;

procedure TSciLineNotes.Swap(I, J: Integer);
var
  N: Integer;
  T: string;
begin
  N := Lines[I]; Lines[I] := Lines[J]; Lines[J] := N;
  N := Styles[I]; Styles[I] := Styles[J]; Styles[J] := N;
  N := FOrder[I]; FOrder[I] := FOrder[J]; FOrder[J] := N;
  T := Texts[I]; Texts[I] := Texts[J]; Texts[J] := T;
end;

procedure TSciLineNotes.Sort;
begin
  QuickSort(0, Count - 1, Compare, Swap);
end;

{ the annotations of a kind (EndOfLine: at the lines' ends, else on rows below them) made those of Notes (sorted: of
  one line the last one), the others taken off: only a line whose text or style changes is written - and ForceLine
  (-1: none) whatever it holds. While no line has moved since the last call, only the lines it gave one and those of
  Notes are looked at, else every line (taking all off and writing all again laid every line with one out anew) }
procedure TSciEdit.SyncAnnotations(EndOfLine: Boolean; Notes: TSciLineNotes; ForceLine: Integer);
var
  GetText, SetText, GetStyle, SetStyle: Cardinal;
  Old, Kept: TSciLineArray;
  L, J, K, Total, Last, KeptCount: Integer;
  All: Boolean;

  { line L made the note of Notes[J] (J < 0: none) }
  procedure Write(L, J: Integer);
  var
    N: Integer;
  begin
    N := Sci(GetText, L, 0);
    if (J >= 0) and (Notes.Texts[J] <> '') then
    begin
      if (L = ForceLine) or (N <> Length(Notes.Texts[J])) or (Sci(GetStyle, L) <> Notes.Styles[J]) or
        (AnnotationOf(GetText, L) <> Notes.Texts[J]) then
      begin
        SciS(SetText, L, Notes.Texts[J]);
        Sci(SetStyle, L, Notes.Styles[J]);
      end;
      Kept[KeptCount] := L;
      Inc(KeptCount);
    end
    else if N > 0 then
      Sci(SetText, L, 0);
  end;

  { the last note of Notes' line at J, J moved past that line's notes }
  function LastOfLine(var J: Integer): Integer;
  begin
    Result := J;
    while (J < Notes.Count) and (Notes.Lines[J] = Notes.Lines[Result]) do
    begin
      Result := J;
      Inc(J);
    end;
  end;

begin
  if EndOfLine then
  begin
    GetText := SCI_EOLANNOTATIONGETTEXT;
    SetText := SCI_EOLANNOTATIONSETTEXT;
    GetStyle := SCI_EOLANNOTATIONGETSTYLE;
    SetStyle := SCI_EOLANNOTATIONSETSTYLE;
  end
  else
  begin
    GetText := SCI_ANNOTATIONGETTEXT;
    SetText := SCI_ANNOTATIONSETTEXT;
    GetStyle := SCI_ANNOTATIONGETSTYLE;
    SetStyle := SCI_ANNOTATIONSETSTYLE;
  end;
  All := not FAnnoKnown[EndOfLine] or FAnnoMoved[EndOfLine];
  Old := System.Copy(FAnnoLines[EndOfLine], 0, MaxInt);
  { the force line among the old ones: looked at in either case }
  if (ForceLine >= 0) and not All then
  begin
    K := Length(Old);
    SetLength(Old, K + 1);
    while (K > 0) and (Old[K - 1] > ForceLine) do
    begin
      Old[K] := Old[K - 1];
      Dec(K);
    end;
    Old[K] := ForceLine;
  end;
  SetLength(Kept, Notes.Count + 1);
  KeptCount := 0;
  J := 0;
  Total := LineCount;
  if All then
    for L := 0 to Total - 1 do
    begin
      while (J < Notes.Count) and (Notes.Lines[J] < L) do Inc(J);
      if (J < Notes.Count) and (Notes.Lines[J] = L) then Write(L, LastOfLine(J)) else Write(L, -1);
    end
  else
  begin
    { the old lines and the notes' lines in their order, each once }
    K := 0;
    while (K <= High(Old)) or (J < Notes.Count) do
    begin
      while (J < Notes.Count) and (Notes.Lines[J] < 0) do Inc(J);
      if (J < Notes.Count) and ((K > High(Old)) or (Notes.Lines[J] <= Old[K])) then
      begin
        L := Notes.Lines[J];
        Last := LastOfLine(J);
        while (K <= High(Old)) and (Old[K] = L) do Inc(K);
        if L < Total then Write(L, Last);
      end
      else if K <= High(Old) then
      begin
        L := Old[K];
        while (K <= High(Old)) and (Old[K] = L) do Inc(K);
        if (L >= 0) and (L < Total) then Write(L, -1);
      end;
    end;
  end;
  SetLength(Kept, KeptCount);
  FAnnoLines[EndOfLine] := Kept;
  FAnnoKnown[EndOfLine] := True;
  FAnnoMoved[EndOfLine] := False;
end;

procedure TSciEdit.ShowLenses(const Lines: array of Integer; const Texts: array of string;
  const AtEnd: array of Boolean; Count: Integer);
var
  I, E, R, Top, TopDoc, TopSub: Integer;
begin
  if not Ready then Exit;
  { the line at the window's top and how far into it: the lines above it get or lose lens lines }
  Top := Sci(SCI_GETFIRSTVISIBLELINE);
  TopDoc := Sci(SCI_DOCLINEFROMVISIBLE, Top);
  TopSub := Top - Sci(SCI_VISIBLEFROMDOCLINE, TopDoc);
  SetLength(FLensEndLines, Count);
  SetLength(FLensEndTexts, Count);
  SetLength(FLensRowLines, Count);
  SetLength(FLensRowTexts, Count);
  E := 0;
  R := 0;
  for I := 0 to Count - 1 do
    if AtEnd[I] then
    begin
      FLensEndLines[E] := Lines[I];
      FLensEndTexts[E] := Texts[I];
      Inc(E);
    end
    else
    begin
      FLensRowLines[R] := Lines[I];
      FLensRowTexts[R] := Texts[I];
      Inc(R);
    end;
  SetLength(FLensEndLines, E);
  SetLength(FLensEndTexts, E);
  SetLength(FLensRowLines, R);
  SetLength(FLensRowTexts, R);
  WriteNotes;
  if TopSub >=Sci(SCI_WRAPCOUNT, TopDoc) + Sci(SCI_ANNOTATIONGETLINES, TopDoc) then TopSub := 0;
  I := Sci(SCI_VISIBLEFROMDOCLINE, TopDoc) + TopSub;
  if I <> Sci(SCI_GETFIRSTVISIBLELINE) then Sci(SCI_SETFIRSTVISIBLELINE, I);
end;

{ the notes on rows below the lines - the lenses', and the ghost text's other lines before the lens on its line -,
  then those at the lines' ends, then the room of a control laid into the text }
procedure TSciEdit.WriteNotes;
var
  I, Force: Integer;
  Rows, Lens: string;
  Notes: TSciLineNotes;
begin
  Notes := TSciLineNotes.Create;
  try
    Lens := '';
    for I := 0 to High(FLensRowLines) do
    begin
      Notes.Add(FLensRowLines[I], FLensRowTexts[I], STYLE_CODE_LENS);
      if FLensRowLines[I] = FGhostLine then Lens := FLensRowTexts[I];
    end;
    Rows := GhostPart(True);
    if (Rows <> '') and ((FInset = nil) or (FInset.FLine <> FGhostLine)) then
    begin
      if Lens <> '' then Rows := Rows + #10 + Lens;
      Notes.Add(FGhostLine, Rows, STYLE_GHOST);
    end;
    Notes.Sort;
    { the line of a control laid into the text holds its room before its lens: written again, then the room }
    Force := -1;
    if FInset <> nil then Force := FInset.FLine;
    SyncAnnotations(False, Notes, Force);
  finally
    Notes.Free;
  end;
  WriteLineNotes;
  if FInset <> nil then FInset.WriteRoom;
end;

{ the ghost text's first line (Rows False) or its other lines (True; '' none) }
function TSciEdit.GhostPart(Rows: Boolean): string;
var
  P: Integer;
begin
  P := System.Pos(#10, FGhostText);
  if P = 0 then
  begin
    if Rows then Result := '' else Result := FGhostText;
  end
  else if Rows then Result := System.Copy(FGhostText, P + 1, MaxInt)
  else Result := System.Copy(FGhostText, 1, P - 1);
end;

{ the ghost text's first line is the note at its line's end (a Scintilla.dll without ghost texts) }
function TSciEdit.GhostAtLineEnd: Boolean;
begin
  Result := (FGhostLine >= 0) and not SciGhostSupported;
end;

procedure TSciEdit.ShowGhost(Pos: Integer; const Text: string);
var
  T, First: string;
begin
  if not Ready then Exit;
  T := StringReplace(StringReplace(Text, #13#10, #10, [rfReplaceAll]), #13, #10, [rfReplaceAll]);
  if (Pos < 0) or (Pos > TextLength) or (T = '') then
  begin
    HideGhost;
    Exit;
  end;
  if (Pos = FGhostPos) and (FGhostLine >= 0) and (T = FGhostText) then Exit;
  FGhostPos := Pos;
  FGhostLine := LineFromPos(Pos);
  FGhostText := T;
  if SciGhostSupported then
  begin
    Sci(SCI_GHOSTCLEARALL);
    First := GhostPart(False);
    if First <> '' then Sci(SCI_GHOSTADD, Pos, Integer(PChar(First)));
  end;
  WriteNotes;
end;

procedure TSciEdit.HideGhost;
begin
  if FGhostLine < 0 then Exit;
  FGhostLine := -1;
  FGhostPos := -1;
  FGhostText := '';
  if not Ready then Exit;
  if SciGhostSupported then Sci(SCI_GHOSTCLEARALL);
  WriteNotes;
end;

procedure TSciEdit.ShowLineValues(const Lines: array of Integer; const Texts: array of string;
  const Changed: array of Boolean; Count: Integer);
var
  I: Integer;
begin
  if not Ready or ((Count = 0) and (Length(FValueLines) = 0)) then Exit;
  SetLength(FValueLines, Count);
  SetLength(FValueTexts, Count);
  SetLength(FValueChanged, Count);
  for I := 0 to Count - 1 do
  begin
    FValueLines[I] := Lines[I];
    FValueTexts[I] := Texts[I];
    FValueChanged[I] := Changed[I];
  end;
  WriteLineNotes;
end;

{ the index of Line in Lines (-1: none) }
function IndexOfLine(const Lines: array of Integer; Line: Integer): Integer;
begin
  Result := High(Lines);
  while (Result >= 0) and (Lines[Result] <> Line) do Dec(Result);
end;

{ the index of the values of line Line (-1: none) }
function TSciEdit.LineValueIndex(Line: Integer): Integer;
begin
  Result := IndexOfLine(FValueLines, Line);
end;

function TSciEdit.LineValues(Line: Integer): string;
var
  I: Integer;
begin
  I := LineValueIndex(Line);
  if I >= 0 then Result := FValueTexts[I] else Result := '';
end;

procedure TSciEdit.ShowHeat(const Lines: array of Integer; const Texts: array of string; const Levels: array of Integer;
  Count: Integer);
var
  I: Integer;
begin
  if not Ready or ((Count = 0) and (Length(FHeatLines) = 0)) then Exit;
  SetLength(FHeatLines, Count);
  SetLength(FHeatTexts, Count);
  SetLength(FHeatLevels, Count);
  for I := 0 to Count - 1 do
  begin
    FHeatLines[I] := Lines[I];
    FHeatTexts[I] := Texts[I];
    FHeatLevels[I] := Levels[I];
  end;
  WriteLineNotes;
  MarginsChanged;
end;

function TSciEdit.HeatShown: Boolean;
begin
  Result := Length(FHeatLines) > 0;
end;

function TSciEdit.HeatDump: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FHeatLines) do Result := Result + Format('%d: %s;', [FHeatLines[I] + 1, FHeatTexts[I]]);
end;

{ the strip's width, and the window painted again: after the heat, the coverage or the lines' images changed }
procedure TSciEdit.MarginsChanged;
begin
  if FWindow = nil then Exit;
  ApplyStripMargin;
  FWindow.Invalidate;
end;

procedure TSciEdit.ApplyStripMargin;
var
  W: Integer;
begin
  if FDiffView or ((Length(FHeatLines) = 0) and (Length(FCoverLines) = 0)) then W := 0 else W := HeatMarginWidth;
  if Sci(SCI_GETMARGINWIDTHN, MARGIN_HEAT) <> W then Sci(SCI_SETMARGINWIDTHN, MARGIN_HEAT, W);
end;

procedure TSciEdit.ShowCoverage(const Lines: array of Integer; const Run: array of Boolean; Count: Integer);
var
  I: Integer;
begin
  if not Ready or ((Count = 0) and (Length(FCoverLines) = 0)) then Exit;
  SetLength(FCoverLines, Count);
  SetLength(FCoverRun, Count);
  for I := 0 to Count - 1 do
  begin
    FCoverLines[I] := Lines[I];
    FCoverRun[I] := Run[I];
  end;
  MarginsChanged;
end;

function TSciEdit.CoverageShown: Boolean;
begin
  Result := Length(FCoverLines) > 0;
end;

function TSciEdit.CoverageDump: string;
const
  Mark: array[Boolean] of string = ('-', '+');
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FCoverLines) do Result := Result + Format('%d%s;', [FCoverLines[I] + 1, Mark[FCoverRun[I]]]);
end;

procedure TSciEdit.ShowLineIcons(const Lines, Images: array of Integer; Count: Integer);
var
  I: Integer;
begin
  if (Count = 0) and (Length(FIconLines) = 0) then Exit;
  SetLength(FIconLines, Count);
  SetLength(FIconImages, Count);
  for I := 0 to Count - 1 do
  begin
    FIconLines[I] := Lines[I];
    FIconImages[I] := Images[I];
  end;
  if FWindow <> nil then FWindow.Invalidate;
end;

function TSciEdit.LineIconsShown: Boolean;
begin
  Result := Length(FIconLines) > 0;
end;

function TSciEdit.LineIconAt(Line: Integer): Integer;
var
  I: Integer;
begin
  I := IndexOfLine(FIconLines, Line);
  if I >= 0 then Result := FIconImages[I] else Result := -1;
end;

function TSciEdit.GuidesShown: Boolean;
begin
  Result := (FLanguage = slPascal) and EditorOptions.IndentGuides and (FGuides <> nil);
end;

function TSciEdit.MarginsPainted: Boolean;
begin
  Result := (FHeatLines <> nil) or (FCoverLines <> nil) or (FIconLines <> nil);
end;

function TSciEdit.PaintsOver: Boolean;
begin
  Result := GuidesShown or MarginsPainted;
end;

procedure TSciEdit.PaintOver(DC: HDC);
var
  Own: Boolean;
begin
  if (FWindow = nil) or not PaintsOver then Exit;
  Own := DC = 0;
  if Own then DC := GetDCEx(FWindow.Handle, 0, DCX_CACHE or DCX_CLIPCHILDREN or DCX_CLIPSIBLINGS);
  try
    PaintGuides(DC);
    PaintMargins(DC);
  finally
    if Own then ReleaseDC(FWindow.Handle, DC);
  end;
end;

{ After Scintilla painted the window: the guides of the lines in view (BuildGuides). A guide runs on the lines
  between its block's words whose text begins right of its column, and on the lines without text, each from its top
  to the next line's (its annotations between); it breaks at a line at its column or left of it (except, finally, a
  class's visibility, a directive at the margin). Dotted as Scintilla draws its own - every other pixel, by the
  text's display rows, so that the dots run on from line to line -, in the theme's Indentation guides colour; the block at
  the caret's (FGuideFocus) in the colour of a matching bracket, over the others }
procedure TSciEdit.PaintGuides(DC: HDC);
type
  TViewRow = record
    Line, Top, Bottom, Indent: Integer;   // Indent: -1 a line without text
  end;
var
  Rows: array of TViewRow;
  N, D, Last, L, Prev, Left, X0, Blank, K, Focus, Phase: Integer;
  Pens: array[Boolean] of HPEN;
  Brush: TLogBrush;
  OldPen: HGDIOBJ;
  Hot: Boolean;

  procedure Draw(const G: TSciGuide);
  var
    I, X, Y: Integer;
  begin
    if (G.LastLine <= G.Line + 1) or (G.Line >= Rows[N - 1].Line) or (G.LastLine <= Rows[0].Line) then Exit;
    X := X0 + G.Col * Blank + 1;
    if (X < Left) or (X >= FWindow.ClientWidth) then Exit;
    for I := 0 to N - 1 do
      if (Rows[I].Line > G.Line) and (Rows[I].Line < G.LastLine) and
        ((Rows[I].Indent < 0) or (Rows[I].Indent > G.Col)) then
      begin
        Y := Rows[I].Top;
        if Odd(Y + Phase) then Inc(Y);
        MoveToEx(DC, X, Y, nil);
        LineTo(DC, X, Rows[I].Bottom);
      end;
  end;

begin
  if (FWindow = nil) or not GuidesShown then Exit;
  { the lines in view, a row each: from the first display line to one past the window's last }
  D := Sci(SCI_GETFIRSTVISIBLELINE);
  Last := D + Sci(SCI_LINESONSCREEN) + 1;
  { the dots on the even rows of the whole text's display lines, not of the window: they stay in place as it scrolls }
  Phase := (D * TextHeight) and 1;
  N := 0;
  Prev := -1;
  SetLength(Rows, Last - D + 1);
  while D <= Last do
  begin
    L := Sci(SCI_DOCLINEFROMVISIBLE, D);
    if L >= LineCount then Break;
    if L <> Prev then
    begin
      Rows[N].Line := L;
      Rows[N].Top := Sci(SCI_POINTYFROMPOSITION, 0, PosFromLine(L));
      Rows[N].Bottom := FWindow.ClientHeight;
      if N > 0 then Rows[N - 1].Bottom := Rows[N].Top;
      if LineBlank(L) then Rows[N].Indent := -1
      else Rows[N].Indent := LineIndent(L);
      Inc(N);
      Prev := L;
    end;
    Inc(D);
  end;
  if N = 0 then Exit;
  { the text's left edge and its column 0 there (scrolled sideways) }
  Left := TextAreaLeft;
  X0 := Sci(SCI_POINTXFROMPOSITION, 0, PosFromLine(Rows[0].Line));
  Blank := SpaceWidth;
  Brush.lbStyle := BS_SOLID;
  Brush.lbHatch := 0;
  for Hot := False to True do
  begin
    if Hot then Brush.lbColor := ColorToRGB(ThemeFore(eeBraceMatch))
    else Brush.lbColor := ColorToRGB(ThemeFore(eeIndentGuide));
    Pens[Hot] := ExtCreatePen(PS_COSMETIC or PS_ALTERNATE, 1, Brush, 0, nil);
  end;
  OldPen := SelectObject(DC, Pens[False]);
  try
    Focus := GuideOf(FGuideFocus);
    for K := 0 to High(FGuides) do
      if K <> Focus then Draw(FGuides[K]);
    if Focus >= 0 then
    begin
      SelectObject(DC, Pens[True]);
      Draw(FGuides[Focus]);
    end;
  finally
    SelectObject(DC, OldPen);
    for Hot := False to True do DeleteObject(Pens[Hot]);
  end;
end;

{ After Scintilla painted the window: in the strip of MARGIN_HEAT each line with heat in the Profiler heat colour, the
  lower its level the nearer the gutter's colour, and over it the lines of a coverage in the colours of the lines run
  and not run; in the symbol margin the lines' images, where the line has no marker of its own. A folded line gets
  none of them }
procedure TSciEdit.PaintMargins(DC: HDC);
const
  LevelShare: array[1..HeatLevels] of Integer = (30, 55, 80, 100);
var
  M, X, W, I, Y, H, Bottom, SymX, SymW: Integer;
  Heat, Gutter: TColor;
  Brushes: array[1..HeatLevels] of HBRUSH;
  CoverBrushes: array[Boolean] of HBRUSH;
  B: Boolean;

  { line L's rows in the window: False when the line is hidden or out of sight }
  function LineRows(L: Integer): Boolean;
  begin
    Result := False;
    if (L < 0) or (L >= LineCount) or (Sci(SCI_GETLINEVISIBLE, L) = 0) then Exit;
    Y := Sci(SCI_POINTYFROMPOSITION, 0, PosFromLine(L));
    H := Sci(SCI_TEXTHEIGHT, L) * Max(1, Sci(SCI_WRAPCOUNT, L));
    Result := (Y + H > 0) and (Y < Bottom);
  end;

  procedure Strip(L: Integer; Brush: HBRUSH);
  var
    R: TRect;
  begin
    if not LineRows(L) then Exit;
    R := Rect(X, Y, X + W, Y + H);
    FillRect(DC, R, Brush);
  end;

begin
  if (FWindow = nil) or not MarginsPainted then Exit;
  W := Sci(SCI_GETMARGINWIDTHN, MARGIN_HEAT);
  X := 0;
  for M := MARGIN_NUMBERS to MARGIN_FOLD do Inc(X, Sci(SCI_GETMARGINWIDTHN, M));
  SymX := Sci(SCI_GETMARGINWIDTHN, MARGIN_NUMBERS);
  SymW := Sci(SCI_GETMARGINWIDTHN, MARGIN_SYMBOLS);
  Bottom := FWindow.ClientHeight;
  Heat := ColorToRGB(ThemeFore(eeProfileHeat));
  Gutter := ColorToRGB(ThemeBack(eeGutter));
  for I := 1 to HeatLevels do Brushes[I] := CreateSolidBrush(ColorToRGB(UIBlend(Heat, Gutter, LevelShare[I])));
  CoverBrushes[True] := CreateSolidBrush(ColorToRGB(ThemeFore(eeCoverageHit)));
  CoverBrushes[False] := CreateSolidBrush(ColorToRGB(ThemeFore(eeCoverageMiss)));
  try
    if W > 0 then
    begin
      for I := 0 to High(FHeatLines) do Strip(FHeatLines[I], Brushes[Max(1, Min(HeatLevels, FHeatLevels[I]))]);
      for I := 0 to High(FCoverLines) do Strip(FCoverLines[I], CoverBrushes[FCoverRun[I]]);
    end;
    if (SymW >= 16) and (IconList <> nil) then
      for I := 0 to High(FIconLines) do
        if LineRows(FIconLines[I]) and (MarkerGet(FIconLines[I]) and MK_SYMBOL_MASK = 0) then
          ImageList_Draw(IconList.Handle, FIconImages[I], DC, SymX + (SymW - 16) div 2, Y + (H - 16) div 2,
            ILD_TRANSPARENT);
  finally
    for I := 1 to HeatLevels do DeleteObject(Brushes[I]);
    for B := False to True do DeleteObject(CoverBrushes[B]);
  end;
end;

function TSciEdit.LineValuesDump: string;
const
  Mark: array[Boolean] of string = ('', '*');
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(FValueLines) do
    Result := Result + Format('%d%s: %s;', [FValueLines[I] + 1, Mark[FValueChanged[I]], FValueTexts[I]]);
end;

{ the text of the lens at line Line's end ('' none) }
function TSciEdit.LensEndText(Line: Integer): string;
var
  I: Integer;
begin
  I := IndexOfLine(FLensEndLines, Line);
  if I >= 0 then Result := FLensEndTexts[I] else Result := '';
end;

const
  LineNoteGap = '   ';   // between the parts of a line's note: the heat, the values, a lens

{ the notes at the lines' ends, one a line: a profile's heat, then the values of a stop, then a lens's - in the colour
  of the first of them; on the ghost text's line its first line alone }
procedure TSciEdit.WriteLineNotes;
var
  I, K, H: Integer;
  Text: string;
  Notes: TSciLineNotes;

  procedure Join(const S: string);
  begin
    if S = '' then Exit;
    if Text <> '' then Text := Text + LineNoteGap;
    Text := Text + S;
  end;

begin
  Notes := TSciLineNotes.Create;
  try
    for I := 0 to High(FLensEndLines) do
      if (LineValueIndex(FLensEndLines[I]) < 0) and (IndexOfLine(FHeatLines, FLensEndLines[I]) < 0) then
        Notes.Add(FLensEndLines[I], FLensEndTexts[I], STYLE_CODE_LENS);
    for K := 0 to High(FValueLines) do
    begin
      if (FValueLines[K] < 0) or (FValueLines[K] >= LineCount) or (IndexOfLine(FHeatLines, FValueLines[K]) >= 0) then
        Continue;
      Text := '';
      Join(FValueTexts[K]);
      Join(LensEndText(FValueLines[K]));
      Notes.Add(FValueLines[K], Text, LineValuesStyle(K));
    end;
    for H := 0 to High(FHeatLines) do
    begin
      if (FHeatLines[H] < 0) or (FHeatLines[H] >= LineCount) then Continue;
      Text := '';
      Join(FHeatTexts[H]);
      Join(LineValues(FHeatLines[H]));
      Join(LensEndText(FHeatLines[H]));
      Notes.Add(FHeatLines[H], Text, STYLE_PROFILE_HEAT);
    end;
    { the ghost text's first line last: the line's note in place of the others }
    if GhostAtLineEnd then Notes.Add(FGhostLine, GhostPart(False), STYLE_GHOST);
    Notes.Sort;
    SyncAnnotations(True, Notes, -1);
  finally
    Notes.Free;
  end;
end;

{ the style of the values K: on a line with a band in the band's text colour }
function TSciEdit.LineValuesStyle(K: Integer): Integer;
var
  B: Integer;
begin
  B := LineBand(MarkerGet(FValueLines[K]));
  if B >= 0 then Result := STYLE_LINE_VALUES_BAND + 2 * B + Ord(FValueChanged[K])
  else if FValueChanged[K] then Result := STYLE_LINE_VALUES_CHANGED
  else Result := STYLE_LINE_VALUES;
end;

{ S without its first N lines (lines end in #10, an annotation's); '' when it has no more }
function DropLines(const S: string; N: Integer): string;
var
  P: Integer;
begin
  Result := S;
  while (N > 0) and (Result <> '') do
  begin
    P := System.Pos(#10, Result);
    if P = 0 then Result := '' else Delete(Result, 1, P);
    Dec(N);
  end;
end;

procedure TSciEdit.PlaceInset;
begin
  if (FInset <> nil) and (FWindow <> nil) and (FInset.FHost = FWindow) then FInset.Place;
end;

procedure TSciEdit.DismissInset(W: TSciWindow);
begin
  if (FInset <> nil) and (W <> nil) and (FInset.FHost = W) then FInset.Dismiss;
end;

{ the text of a line's annotation (SCI_ANNOTATIONGETTEXT) or end-of-line annotation (SCI_EOLANNOTATIONGETTEXT) }
function TSciEdit.AnnotationOf(Msg: Cardinal; Line: Integer): string;
var
  N: Integer;
begin
  N := Sci(Msg, Line, 0);
  SetLength(Result, Max(N, 0));
  if N > 0 then Sci(Msg, Line, Integer(PChar(Result)));
end;

{ the line of the display row at client Y (False: none, or left of the text): the row's place in it - Sub of its
  Wraps rows, rows of annotations after them }
function TSciEdit.LineRowAt(X, Y: Integer; out Line, Sub, Wraps: Integer): Boolean;
var
  H, Disp: Integer;
begin
  Result := False;
  Line := -1;
  H := TextHeight;
  if not Ready or (H <= 0) or (Y < 0) or (X < TextAreaLeft) then Exit;
  Disp := Sci(SCI_GETFIRSTVISIBLELINE) + Y div H;
  Line := Sci(SCI_DOCLINEFROMVISIBLE, Disp);
  if (Line < 0) or (Line >= LineCount) then Exit;
  Sub := Disp - Sci(SCI_VISIBLEFROMDOCLINE, Line);
  Wraps := Sci(SCI_WRAPCOUNT, Line);
  Result := True;
end;

{ where the text of line Line's note at its end begins (a blank or two after the line), and its style }
function TSciEdit.LineNoteLeft(Line: Integer; out Style: Integer): Integer;
var
  I: Integer;
begin
  I := LineValueIndex(Line);
  if I < 0 then Style := STYLE_CODE_LENS else Style := LineValuesStyle(I);
  Result := Sci(SCI_POINTXFROMPOSITION, 0, LineEndPos(Line)) + 2 * SciS(SCI_TEXTWIDTH, Style, ' ');
end;

function TSciEdit.LineValuesAt(X, Y: Integer; out Line: Integer): Boolean;
var
  Sub, Wraps, XA, Style: Integer;
  V: string;
begin
  Result := False;
  if not LineRowAt(X, Y, Line, Sub, Wraps) or (Sub <> Wraps - 1) or (GhostAtLineEnd and (Line = FGhostLine)) then Exit;
  V := LineValues(Line);
  if V = '' then Exit;
  XA := NotePartLeft(Line, [LineHeat(Line)], Style);
  Result := (X >= XA) and (X < XA + NoteWidth(Style, V));
end;

function TSciEdit.LineHeat(Line: Integer): string;
var
  I: Integer;
begin
  I := IndexOfLine(FHeatLines, Line);
  if I >= 0 then Result := FHeatTexts[I] else Result := '';
end;

function TSciEdit.NotePartLeft(Line: Integer; const Before: array of string; out Style: Integer): Integer;
var
  I: Integer;
begin
  Result := LineNoteLeft(Line, Style);
  for I := 0 to High(Before) do
    if Before[I] <> '' then Inc(Result, NoteWidth(Style, Before[I] + LineNoteGap));
end;

{ the width of the text S of a note at a line's end in the style Style: Scintilla draws such a note as UTF-8,
  SCI_TEXTWIDTH measures in the document's code page - S is measured converted to it, a character it lacks as
  the '?' it becomes }
function TSciEdit.NoteWidth(Style: Integer; const S: string): Integer;
var
  T: string;
  Lost: Boolean;
begin
  if IsUnicodeEncoding(FEncoding) or not ConvertText(S, MakeEncoding(CP_UTF8, False), FEncoding, T, Lost) then
    T := S;
  Result := SciS(SCI_TEXTWIDTH, Style, T);
end;

function TSciEdit.LensAt(X, Y: Integer; out Line: Integer; out AtEnd: Boolean): Boolean;
var
  Sub, Wraps, Lead, XA, XB, P, Style: Integer;
  T: string;
begin
  Result := False;
  AtEnd := False;
  if not LineRowAt(X, Y, Line, Sub, Wraps) or (GhostAtLineEnd and (Line = FGhostLine)) then Exit;
  if Sub >= Wraps then
  begin
    { a line of its own below the line - the annotation's row under the pointer (rows of a control laid
      into the text come before it) -: its text after its blanks }
    T := DropLines(AnnotationOf(SCI_ANNOTATIONGETTEXT, Line), Sub - Wraps);
    P := System.Pos(#10, T);
    if P > 0 then T := System.Copy(T, 1, P - 1);
    Lead := 0;
    while (Lead < Length(T)) and (T[Lead + 1] = ' ') do Inc(Lead);
    if Lead >= Length(T) then Exit;
    XA := Sci(SCI_POINTXFROMPOSITION, 0, PosFromLine(Line)) + SciS(SCI_TEXTWIDTH, STYLE_CODE_LENS, System.Copy(T, 1, Lead));
    XB := XA + SciS(SCI_TEXTWIDTH, STYLE_CODE_LENS, System.Copy(T, Lead + 1, MaxInt));
  end
  else if Sub = Wraps - 1 then
  begin
    { a note after the line's end, a blank or two away from it: the lens after the values there are }
    T := LensEndText(Line);
    if T = '' then Exit;
    AtEnd := True;
    XA := NotePartLeft(Line, [LineHeat(Line), LineValues(Line)], Style);
    XB := XA + NoteWidth(Style, T);
  end
  else
    Exit;
  Result := (X >= XA) and (X < XB);
end;

{ --- searching --- }

{ Editor Options | BRIEF regular expressions: the pattern in BRIEF's syntax, translated for
  Scintilla's (ECMAScript): ? any character, * any characters, @ zero or more and + one or more
  of what precedes, % or < the start and > the end of a line, braces a group, [~ ] a set that
  is not, \ takes the next character as it is; . ( ) ^ are plain characters there }
function BriefToRegExp(const S: string): string;
var
  I: Integer;
  InSet: Boolean;
begin
  Result := '';
  InSet := False;
  I := 1;
  while I <= Length(S) do
  begin
    if S[I] = '\' then
    begin
      Result := Result + Copy(S, I, 2);
      Inc(I, 2);
      Continue;
    end;
    if InSet then
    begin
      if S[I] = ']' then InSet := False;
      Result := Result + S[I];
    end
    else
      case S[I] of
        '?': Result := Result + '.';
        '*': Result := Result + '.*';
        '@': Result := Result + '*';
        '%', '<': Result := Result + '^';
        '>': Result := Result + '$';
        '{': Result := Result + '(';
        '}': Result := Result + ')';
        '.', '(', ')', '^': Result := Result + '\' + S[I];
        '[':
          begin
            InSet := True;
            Result := Result + '[';
            if (I < Length(S)) and (S[I + 1] = '~') then
            begin
              Result := Result + '^';
              Inc(I);
            end;
          end;
      else
        Result := Result + S[I];
      end;
    Inc(I);
  end;
end;

{ what is searched for, in the editor's encoding (typed in the system code page) }
function TSciEdit.SearchPattern(const Text: string; RegExp: Boolean): string;
begin
  if RegExp and EditorOptions.BriefRegExp then Result := AnsiToEditor(BriefToRegExp(Text), FEncoding)
  else Result := AnsiToEditor(Text, FEncoding);
end;

{ the first match of the pattern S (the search flags set) from From towards Bound - backwards
  when Bound < From; an empty match at Skip is passed over by one character. Its start, -1
  none; the target holds the match }
function TSciEdit.SearchSpan(const S: string; From, Bound, Skip: Integer): Integer;
begin
  Sci(SCI_SETTARGETSTART, From);
  Sci(SCI_SETTARGETEND, Bound);
  Result := SciS(SCI_SEARCHINTARGET, Length(S), S);
  if (Result < 0) or (Result <> Skip) or (Sci(SCI_GETTARGETEND) <> Result) then Exit;
  if Bound >= From then
  begin
    if Result >= Bound then
    begin
      Result := -1;
      Exit;
    end;
    From := Sci(SCI_POSITIONAFTER, Result);
  end
  else
  begin
    if Result <= Bound then
    begin
      Result := -1;
      Exit;
    end;
    From := Sci(SCI_POSITIONBEFORE, Result);
  end;
  Sci(SCI_SETTARGETSTART, From);
  Sci(SCI_SETTARGETEND, Bound);
  Result := SciS(SCI_SEARCHINTARGET, Length(S), S);
end;

function TSciEdit.FindNext(const Text: string; MatchCase, WholeWord, RegExp, Forward, Wrap: Boolean): Boolean;
begin
  Result := FindInRange(Text, MatchCase, WholeWord, RegExp, Forward, Wrap, 0, -1, -1);
end;

function TSciEdit.FindInRange(const Text: string; MatchCase, WholeWord, RegExp, Forward, Wrap: Boolean;
  Lo, Hi, Skip: Integer): Boolean;
var
  From, P: Integer;
  S: string;
begin
  Result := False;
  { without Scintilla's window every SCI_SEARCHINTARGET answers 0: found at 0 }
  if (Text = '') or not Ready then Exit;
  S := SearchPattern(Text, RegExp);
  if (Hi < 0) or (Hi > TextLength) then Hi := TextLength;
  if Lo < 0 then Lo := 0;
  if Lo > Hi then Lo := Hi;
  { from the selection, into the range }
  if Forward then From := SelEnd else From := SelStart;
  if From < Lo then From := Lo;
  if From > Hi then From := Hi;
  Sci(SCI_SETSEARCHFLAGS, SearchFlags(MatchCase, WholeWord, RegExp));
  if Forward then P := SearchSpan(S, From, Hi, Skip) else P := SearchSpan(S, From, Lo, Skip);
  if (P < 0) and Wrap then
    if Forward then P := SearchSpan(S, Lo, Hi, Skip) else P := SearchSpan(S, Hi, Lo, Skip);
  if P >= 0 then
  begin
    Sci(SCI_ENSUREVISIBLE, LineFromPos(P));
    SetSel(Sci(SCI_GETTARGETSTART), Sci(SCI_GETTARGETEND));
    Sci(SCI_SCROLLRANGE, Sci(SCI_GETTARGETEND), Sci(SCI_GETTARGETSTART));
    Result := True;
  end;
end;

function TSciEdit.FindSpan(const Text: string; MatchCase, WholeWord, RegExp: Boolean; From, Bound: Integer;
  out MatchStart, MatchEnd: Integer): Boolean;
var
  P: Integer;
begin
  Result := False;
  MatchStart := -1;
  MatchEnd := -1;
  if (Text = '') or not Ready then Exit;
  Sci(SCI_SETSEARCHFLAGS, SearchFlags(MatchCase, WholeWord, RegExp));
  P := SearchSpan(SearchPattern(Text, RegExp), From, Bound, -1);
  if P < 0 then Exit;
  MatchStart := Sci(SCI_GETTARGETSTART);
  MatchEnd := Sci(SCI_GETTARGETEND);
  Result := True;
end;

function TSciEdit.ReplaceCurrent(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp: Boolean): Boolean;
var
  S, E, P: Integer;
  FW, RW: string;
begin
  Result := False;
  if not Ready then Exit;
  FW := SearchPattern(FindWhat, RegExp);
  RW := AnsiToEditor(ReplaceWith, FEncoding);
  S := SelStart;
  E := SelEnd;
  { only a regular expression matches empty text (^, x*) }
  if (E < S) or ((E = S) and not RegExp) then Exit;
  Sci(SCI_SETSEARCHFLAGS, SearchFlags(MatchCase, WholeWord, RegExp));
  Sci(SCI_SETTARGETSTART, S);
  { an empty match is looked for in its line: the expression sees what follows it }
  if E = S then Sci(SCI_SETTARGETEND, LineEndPos(LineFromPos(S))) else Sci(SCI_SETTARGETEND, E);
  P := SciS(SCI_SEARCHINTARGET, Length(FW), FW);
  if (P = S) and (Sci(SCI_GETTARGETEND) = E) then
  begin
    if RegExp then
      SciS(SCI_REPLACETARGETRE, Length(RW), RW)
    else
      SciS(SCI_REPLACETARGET, Length(RW), RW);
    SetSel(Sci(SCI_GETTARGETEND), Sci(SCI_GETTARGETEND));
    Result := True;
  end;
end;

function TSciEdit.ReplaceAll(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp: Boolean;
  Lo: Integer; var Hi: Integer): Integer;
begin
  BeginUndo;
  try
    Result := FindMatches(FindWhat, ReplaceWith, MatchCase, WholeWord, RegExp, True, Lo, Hi, nil);
  finally
    EndUndo;
  end;
end;

function TSciEdit.FindMatches(const FindWhat, ReplaceWith: string; MatchCase, WholeWord, RegExp, Replace: Boolean;
  Lo: Integer; var Hi: Integer; Matches: TList): Integer;
var
  StartP, P, RLen, MLen, Next, Shift: Integer;
  FW, RW: string;
  M: TSciMatch;
begin
  Result := 0;
  if (Hi < 0) or (Hi > TextLength) then Hi := TextLength;
  if (FindWhat = '') or not Ready then Exit;
  FW := SearchPattern(FindWhat, RegExp);
  RW := AnsiToEditor(ReplaceWith, FEncoding);
  StartP := Lo;
  if StartP < 0 then StartP := 0;
  Shift := 0;                                  // how far the replacements so far moved the text
  Sci(SCI_SETSEARCHFLAGS, SearchFlags(MatchCase, WholeWord, RegExp));
  while StartP <= Hi do
  begin
    Sci(SCI_SETTARGETSTART, StartP);
    Sci(SCI_SETTARGETEND, Hi);
    P := SciS(SCI_SEARCHINTARGET, Length(FW), FW);
    if P < 0 then Break;
    MLen := Sci(SCI_GETTARGETEND) - P;
    RLen := MLen;
    if Replace then
      if RegExp then
        RLen := SciS(SCI_REPLACETARGETRE, Length(RW), RW)
      else
        RLen := SciS(SCI_REPLACETARGET, Length(RW), RW);
    if Matches <> nil then
    begin
      M := TSciMatch.Create;
      M.Start := P - Shift;
      M.Len := MLen;
      if Replace then M.Text := GetRange(P, P + RLen);
      Matches.Add(M);
    end;
    Inc(Shift, RLen - MLen);
    Inc(Hi, RLen - MLen);
    Inc(Result);
    StartP := P + RLen;
    { after an empty match the next one starts a character further (UTF-8: a whole one) }
    if MLen = 0 then
    begin
      Next := Sci(SCI_POSITIONAFTER, StartP);
      if Next <= StartP then Break;          // the end of the text
      StartP := Next;
    end;
  end;
end;

{ --- editing commands --- }

procedure TSciEdit.IndentSelection(Outdent: Boolean);
var
  L1, L2, L, Ind: Integer;
begin
  LinesOf(SelStart, SelEnd, L1, L2);
  BeginUndo;
  try
    for L := L1 to L2 do
    begin
      Ind := Sci(SCI_GETLINEINDENTATION, L);
      if Outdent then
      begin
        Dec(Ind, FFileType.BlockIndent);
        if Ind < 0 then Ind := 0;
      end
      else if LineEndPos(L) > PosFromLine(L) then
        Inc(Ind, FFileType.BlockIndent);
      Sci(SCI_SETLINEINDENTATION, L, Ind);
    end;
  finally
    EndUndo;
  end;
  if L2 > L1 then
    SetSel(PosFromLine(L1), LineEndPos(L2));
end;

procedure TSciEdit.ToggleComment;
var
  L1, L2, L, P: Integer;
  AllCommented: Boolean;
  T, Mark: string;
begin
  { the mark in any letter case: a batch file's REM is rem (the marks are in lower case) }
  Mark := SciLanguages[FLanguage].Comment;
  if Mark = '' then Exit;
  LinesOf(SelStart, SelEnd, L1, L2);
  AllCommented := True;
  for L := L1 to L2 do
  begin
    T := TrimLeft(GetLineText(L));
    if (T <> '') and not SameText(System.Copy(T, 1, Length(Mark)), Mark) then
    begin
      AllCommented := False;
      Break;
    end;
  end;
  BeginUndo;
  try
    for L := L1 to L2 do
    begin
      T := GetLineText(L);
      if Trim(T) = '' then Continue;
      if AllCommented then
      begin
        P := Pos(Mark, LowerCase(T));
        if P > 0 then DeleteRange(PosFromLine(L) + P - 1, Length(Mark));
      end
      else
        InsertText(PosFromLine(L), Mark);
    end;
  finally
    EndUndo;
  end;
  if L2 > L1 then
    SetSel(PosFromLine(L1), LineEndPos(L2))
  else if L1 + 1 < LineCount then
    GotoLineCol(L1 + 1, CaretCol, False);
end;

procedure TSciEdit.DeleteLine;
begin
  Sci(SCI_LINEDELETE);
end;

{ --- tips --- }

function TSciEdit.ScreenTextRect(Pos, EndPos: Integer): TRect;
var
  P, Q: TPoint;
begin
  P := ClientToScreen(PointFromPos(Pos));
  Q := P;
  if (EndPos > Pos) and (LineFromPos(EndPos) = LineFromPos(Pos)) then Q := ClientToScreen(PointFromPos(EndPos));
  Result := Rect(P.X, P.Y, Max(Q.X, P.X + 1), P.Y + TextHeight);
end;

{ --- setup --- }

{ the line numbers' margin as wide as the number of lines needs (3 digits at least) - measured
  again only when its number of digits changes (Force: always: the font or the zoom changed);
  each margin call of Scintilla redraws the whole view and makes its fonts again }
procedure TSciEdit.SetupLineNumbers(Force: Boolean);
var
  Digits, N: Integer;
begin
  if (FWindow = nil) or FDiffView then Exit;
  if not EditorOptions.ShowLineNumbers then
  begin
    FWindow.FNumberDigits := 0;
    Sci(SCI_SETMARGINWIDTHN, MARGIN_NUMBERS, 0);
    Exit;
  end;
  N := LineCount;
  Digits := 1;
  while N >= 10 do
  begin
    N := N div 10;
    Inc(Digits);
  end;
  if Digits < 3 then Digits := 3;
  if not Force and (Digits = FWindow.FNumberDigits) then Exit;
  FWindow.FNumberDigits := Digits;
  Sci(SCI_SETMARGINWIDTHN, MARGIN_NUMBERS, SciS(SCI_TEXTWIDTH, STYLE_LINENUMBER, '_' + StringOfChar('9', Digits)) + 2);
end;

{ Line numbers: Every 5th line - the margin is a text margin: line 1, every 5th line and the caret's
  line show their number (the caret's in STYLE_CARET_NUMBER), the others a centred dot. Only the lines
  in view get their text, written again when the view scrolls, the caret changes line, lines come or go
  or a fold opens or closes (Force: always); Scintilla keeps a margin text with its line in the
  document, so a line out of view may keep a stale one until it comes into view }
procedure TSciEdit.UpdateLineMarks(Force: Boolean);
var
  First, Rows, Last, Caret, Count, R, L, Prev: Integer;
  Dot: string;
begin
  if (FWindow = nil) or FDiffView or not EditorOptions.ShowLineNumbers or
    not EditorOptions.SparseLineNumbers then Exit;
  First := Sci(SCI_GETFIRSTVISIBLELINE);
  Rows := Sci(SCI_LINESONSCREEN) + 1;
  Count := LineCount;
  Caret := CaretLine;
  Last := Min(Sci(SCI_DOCLINEFROMVISIBLE, First + Rows), Count - 1);
  R := Sci(SCI_VISIBLEFROMDOCLINE, Last);
  L := Sci(SCI_DOCLINEFROMVISIBLE, First);
  if not Force and (FNumFirst = L) and (FNumLast = Last) and (FNumRows = R) and
    (FNumCaret = Caret) and (FNumCount = Count) then Exit;
  FNumFirst := L;
  FNumLast := Last;
  FNumRows := R;
  FNumCaret := Caret;
  FNumCount := Count;
  { U+00B7 in the document's code page; a double-byte code page has no single-byte one }
  case Sci(SCI_GETCODEPAGE) of
    SC_CP_UTF8: Dot := #$C2#$B7;
    0: Dot := #$B7;
  else
    Dot := '.';
  end;
  Prev := -1;
  for R := First to First + Rows do
  begin
    L := Sci(SCI_DOCLINEFROMVISIBLE, R);
    if L >= Count then Break;
    if L = Prev then Continue;       // the next row of a wrapped line
    Prev := L;
    if (L = Caret) or (L = 0) or ((L + 1) mod 5 = 0) then SciS(SCI_MARGINSETTEXT, L, IntToStr(L + 1))
    else SciS(SCI_MARGINSETTEXT, L, Dot);
    if L = Caret then Sci(SCI_MARGINSETSTYLE, L, STYLE_CARET_NUMBER)
    else Sci(SCI_MARGINSETSTYLE, L, STYLE_LINENUMBER);
  end;
end;

procedure TSciEdit.SetupMargins;
begin
  if not Assigned(FDirectFn) then Exit;
  Sci(SCI_SETMARGINS, MARGIN_HEAT + 1);
  Sci(SCI_SETMARGINLEFT, 0, 2);
  Sci(SCI_SETMARGINRIGHT, 0, 2);
  if FDiffView then
  begin
    SetupDiffMargins;
    Exit;
  end;
  { line numbers: Scintilla's on every line, else a text margin that UpdateLineMarks writes }
  if EditorOptions.SparseLineNumbers then
    Sci(SCI_SETMARGINTYPEN, MARGIN_NUMBERS, SC_MARGIN_RTEXT)
  else
  begin
    Sci(SCI_SETMARGINTYPEN, MARGIN_NUMBERS, SC_MARGIN_NUMBER);
    Sci(SCI_MARGINTEXTCLEARALL);
  end;
  SetupLineNumbers(True);
  UpdateLineMarks(True);
  { symbols: breakpoints, execution point, bookmarks }
  Sci(SCI_SETMARGINTYPEN, MARGIN_SYMBOLS, SC_MARGIN_COLOUR);
  Sci(SCI_SETMARGINBACKN, MARGIN_SYMBOLS, SciColor(ThemeBack(eeGutter)));
  { Delphi's gutter (Display: Visible gutter, Gutter width) }
  if EditorOptions.VisibleGutter then
    Sci(SCI_SETMARGINWIDTHN, MARGIN_SYMBOLS, Max(18, EditorOptions.GutterWidth))
  else
    Sci(SCI_SETMARGINWIDTHN, MARGIN_SYMBOLS, 0);
  Sci(SCI_SETMARGINMASKN, MARGIN_SYMBOLS, MK_SYMBOL_MASK);
  Sci(SCI_SETMARGINSENSITIVEN, MARGIN_SYMBOLS, 1);
  Sci(SCI_SETMARGINSENSITIVEN, MARGIN_NUMBERS, 1);
  Sci(SCI_SETMARGINCURSORN, MARGIN_SYMBOLS, SC_CURSORARROW);
  Sci(SCI_SETMARGINCURSORN, MARGIN_NUMBERS, SC_CURSORARROW);
  { change bars }
  Sci(SCI_SETMARGINTYPEN, MARGIN_HISTORY, SC_MARGIN_COLOUR);
  Sci(SCI_SETMARGINBACKN, MARGIN_HISTORY, SciColor(ThemeBack(eeGutter)));
  Sci(SCI_SETMARGINMASKN, MARGIN_HISTORY,
    (1 shl SC_MARKNUM_HISTORY_REVERTED_TO_ORIGIN) or (1 shl SC_MARKNUM_HISTORY_SAVED) or
    (1 shl SC_MARKNUM_HISTORY_MODIFIED) or (1 shl SC_MARKNUM_HISTORY_REVERTED_TO_MODIFIED));
  if EditorOptions.ShowChangeBars then
    Sci(SCI_SETMARGINWIDTHN, MARGIN_HISTORY, 4)
  else
    Sci(SCI_SETMARGINWIDTHN, MARGIN_HISTORY, 0);
  { the strip of the heat and the coverage: the gutter's colour, PaintMargins draws on it }
  Sci(SCI_SETMARGINTYPEN, MARGIN_HEAT, SC_MARGIN_COLOUR);
  Sci(SCI_SETMARGINBACKN, MARGIN_HEAT, SciColor(ThemeBack(eeGutter)));
  Sci(SCI_SETMARGINMASKN, MARGIN_HEAT, 0);
  ApplyStripMargin;
  { folding }
  Sci(SCI_SETMARGINTYPEN, MARGIN_FOLD, SC_MARGIN_COLOUR);
  Sci(SCI_SETMARGINBACKN, MARGIN_FOLD, SciColor(ThemeBack(eeGutter)));
  Sci(SCI_SETMARGINMASKN, MARGIN_FOLD, Integer(SC_MASK_FOLDERS));
  Sci(SCI_SETMARGINSENSITIVEN, MARGIN_FOLD, 1);
  if CanFold then
    Sci(SCI_SETMARGINWIDTHN, MARGIN_FOLD, 13)
  else
  begin
    Sci(SCI_SETMARGINWIDTHN, MARGIN_FOLD, 0);
    { without the fold margin nothing stays folded }
    if Sci(SCI_GETALLLINESVISIBLE) = 0 then Sci(SCI_FOLDALL, SC_FOLDACTION_EXPAND);
  end;
end;

procedure TSciEdit.DefineImageMarker(Marker: Integer; const RGBA: string);
begin
  Sci(SCI_RGBAIMAGESETWIDTH, 16);
  Sci(SCI_RGBAIMAGESETHEIGHT, 16);
  Sci(SCI_MARKERDEFINERGBAIMAGE, Marker, Integer(PChar(RGBA)));
end;

procedure TSciEdit.SetupMarkers;
var
  I: Integer;
  E: TEditorElement;
  Gutter, Fold, Modified: TColor;

  { a box under the text: its ground and its frame in C, each with its opacity }
  procedure Box(Ind: Integer; C: TColor; Fill, Outline: Integer);
  begin
    Sci(SCI_INDICSETSTYLE, Ind, INDIC_STRAIGHTBOX);
    Sci(SCI_INDICSETUNDER, Ind, 1);
    Sci(SCI_INDICSETFORE, Ind, SciColor(C));
    Sci(SCI_INDICSETALPHA, Ind, Fill);
    Sci(SCI_INDICSETOUTLINEALPHA, Ind, Outline);
  end;

  procedure LineMarker(M: Integer; Back: TColor);
  begin
    Sci(SCI_MARKERDEFINE, M, SC_MARK_BACKGROUND);
    Sci(SCI_MARKERSETBACK, M, SciColor(Back));
  end;

  { the text in an element's colour: a marked line's, a name's kind's }
  procedure LineFore(Ind: Integer; E: TEditorElement);
  begin
    Sci(SCI_INDICSETSTYLE, Ind, INDIC_TEXTFORE);
    Sci(SCI_INDICSETFORE, Ind, SciColor(ElementFore(EditorOptions.Colors, E)));
  end;

  procedure FoldMarker(M, Symbol: Integer);
  begin
    Sci(SCI_MARKERDEFINE, M, Symbol);
    Sci(SCI_MARKERSETFORE, M, SciColor(Gutter));
    Sci(SCI_MARKERSETBACK, M, SciColor(Fold));
  end;

  procedure HistoryMarker(M: Integer; C: TColor);
  begin
    Sci(SCI_MARKERSETFORE, M, SciColor(C));
    Sci(SCI_MARKERSETBACK, M, SciColor(C));
  end;

  { DiffView's lines, changed words and margin styles - over the markers and indicators above (the
    same numbers) }
  procedure DiffMarkers;
  var
    Bg, GutterFg, Removed, Added: TColor;
    Step: Integer;

    { Color over Ground as far as makes the mix about Step (a word's twice) brighter or darker than
      Ground - whatever Color's own brightness (lime is far brighter than red), within bounds }
    function Tint(Color, Ground: TColor; Words: Boolean): TColor;
    var
      D, P, Lo, Hi: Integer;
    begin
      D := Abs(UILuma(Color) - UILuma(Ground));
      if D < 1 then D := 1;
      P := Step * 100 div D;
      Lo := 10;
      Hi := 25;
      if Words then
      begin
        P := 2 * P;
        Lo := 20;
        Hi := 45;
      end;
      if P < Lo then P := Lo;
      if P > Hi then P := Hi;
      Result := UIBlend(Color, Ground, P);
    end;

  begin
    Bg := ThemeBack(eePlainText);
    GutterFg := ThemeFore(eeGutter);
    Removed := ErrorMarkColor(EditorOptions.Colors);
    Added := ThemeFore(eeSavedLine);
    { a dark ground: a little more of the colour for the same contrast }
    if EditorIsDark(EditorOptions.Colors) then Step := 20 else Step := 14;
    LineMarker(MK_DIFF_REMOVED, Tint(Removed, Bg, False));
    LineMarker(MK_DIFF_ADDED, Tint(Added, Bg, False));
    LineMarker(MK_DIFF_FILLER, UIBlend(GutterFg, Bg, 7));
    LineMarker(MK_DIFF_FOLD, Gutter);
    Sci(SCI_MARKERDEFINE, MK_DIFF_CHANGE, SC_MARK_EMPTY);
    Box(IND_DIFF_REMOVED, Tint(Removed, Bg, True), 255, 0);
    Box(IND_DIFF_ADDED, Tint(Added, Bg, True), 255, 0);
    DiffStyle(STYLE_DIFF_NUMBERS, GutterFg, Gutter);
    DiffStyle(STYLE_DIFF_REMOVED, GutterFg, Tint(Removed, Gutter, False));
    DiffStyle(STYLE_DIFF_ADDED, GutterFg, Tint(Added, Gutter, False));
    DiffStyle(STYLE_DIFF_REMOVED_SIGN, Removed, Tint(Removed, Gutter, False));
    DiffStyle(STYLE_DIFF_ADDED_SIGN, Added, Tint(Added, Gutter, False));
    DiffStyle(STYLE_DIFF_NOTE, GutterFg, Gutter, True);
    Sci(SCI_EOLANNOTATIONSETVISIBLE, EOLANNOTATION_STANDARD);
  end;

begin
  Gutter := ThemeBack(eeGutter);
  Fold := ThemeFore(eeFolding);
  Modified := ThemeFore(eeModifiedLine);
  for I := 0 to 9 do
    DefineImageMarker(MK_BOOKMARK0 + I, IconRGBA(TSdIcon(Ord(iiBookmark0) + I)));
  DefineImageMarker(MK_OVERRIDE, IconRGBA(iiOverriding));
  DefineImageMarker(MK_BREAK_INVALID, IconRGBA(iiBreakInvalid));
  DefineImageMarker(MK_BREAK_DISABLED, IconRGBA(iiBreakDisabled));
  DefineImageMarker(MK_BREAK, IconRGBA(iiBreakpoint));
  DefineImageMarker(MK_EXEC, IconRGBA(iiExecArrow));
  DefineImageMarker(MK_QUICKFIX, IconRGBA(iiQuickFix));
  { the line colours of the Color page }
  LineMarker(MK_BREAK_INVALID_LINE, ThemeBack(eeInvalidBreak));
  LineMarker(MK_BREAK_DISABLED_LINE, ThemeBack(eeDisabledBreak));
  LineMarker(MK_BREAK_LINE, ThemeBack(eeEnabledBreak));
  LineMarker(MK_ERROR_LINE, ThemeBack(eeErrorLine));
  LineMarker(MK_EXEC_LINE, ThemeBack(eeExecutionPoint));
  { fold column: boxed plus/minus with connecting lines }
  FoldMarker(SC_MARKNUM_FOLDEROPEN, SC_MARK_BOXMINUS);
  FoldMarker(SC_MARKNUM_FOLDER, SC_MARK_BOXPLUS);
  FoldMarker(SC_MARKNUM_FOLDERSUB, SC_MARK_VLINE);
  FoldMarker(SC_MARKNUM_FOLDERTAIL, SC_MARK_LCORNER);
  FoldMarker(SC_MARKNUM_FOLDEREND, SC_MARK_BOXPLUSCONNECTED);
  FoldMarker(SC_MARKNUM_FOLDEROPENMID, SC_MARK_BOXMINUSCONNECTED);
  FoldMarker(SC_MARKNUM_FOLDERMIDTAIL, SC_MARK_TCORNER);
  Sci(SCI_SETAUTOMATICFOLD, SC_AUTOMATICFOLD_SHOW or SC_AUTOMATICFOLD_CLICK or SC_AUTOMATICFOLD_CHANGE);
  { a folded line ends in a box with "..." }
  Sci(SCI_SETFOLDFLAGS, SC_FOLDFLAG_NONE);
  Sci(SCI_FOLDDISPLAYTEXTSETSTYLE, SC_FOLDDISPLAYTEXT_BOXED);
  SciS(SCI_SETDEFAULTFOLDDISPLAYTEXT, 0, '...');
  { change bars: an edit reverted to the original is no bar }
  HistoryMarker(SC_MARKNUM_HISTORY_MODIFIED, Modified);
  HistoryMarker(SC_MARKNUM_HISTORY_SAVED, ThemeFore(eeSavedLine));
  HistoryMarker(SC_MARKNUM_HISTORY_REVERTED_TO_ORIGIN, Gutter);
  HistoryMarker(SC_MARKNUM_HISTORY_REVERTED_TO_MODIFIED, Modified);
  { indicators }
  Box(IND_OCCURRENCE, ThemeBack(eeOccurrence), 255, 255);
  Box(IND_SYNC, ThemeFore(eeIdentDecl), 40, 255);
  Sci(SCI_INDICSETSTYLE, IND_LINK, INDIC_PLAIN);
  Sci(SCI_INDICSETFORE, IND_LINK, SciColor(ThemeFore(eeHotLink)));
  Sci(SCI_INDICSETHOVERSTYLE, IND_LINK, INDIC_PLAIN);
  Sci(SCI_INDICSETHOVERFORE, IND_LINK, SciColor(ThemeFore(eeHotLink)));
  Box(IND_FIND, ThemeBack(eeSearchMatch), 255, 255);
  LineFore(IND_FINDTEXT, eeSearchMatch);
  Sci(SCI_INDICSETSTYLE, IND_ERROR, INDIC_SQUIGGLE);
  Sci(SCI_INDICSETFORE, IND_ERROR, SciColor(ErrorMarkColor(EditorOptions.Colors)));
  Sci(SCI_INDICSETSTYLE, IND_WARNING, INDIC_SQUIGGLE);
  Sci(SCI_INDICSETFORE, IND_WARNING, SciColor(ThemeFore(eeWarning)));
  Sci(SCI_INDICSETSTYLE, IND_SPELL, INDIC_SQUIGGLE);
  Sci(SCI_INDICSETFORE, IND_SPELL, SciColor(ThemeFore(eeSpelling)));
  Sci(SCI_INDICSETSTYLE, IND_LINEFORE, INDIC_TEXTFORE);
  Sci(SCI_INDICSETFLAGS, IND_LINEFORE, SC_INDICFLAG_VALUEFORE);
  LineFore(IND_UNUSED, eeUnused);
  Sci(SCI_INDICSETSTYLE, IND_LINKTEXT, INDIC_TEXTFORE);
  Sci(SCI_INDICSETFORE, IND_LINKTEXT, SciColor(ThemeFore(eeHotLink)));
  for E := eeType to eeUnitName do LineFore(IND_NAMES + NameKind(E), E);
  { the kept block: the selection's colour under the text }
  Sci(SCI_INDICSETSTYLE, IND_BLOCK, INDIC_FULLBOX);
  Sci(SCI_INDICSETUNDER, IND_BLOCK, 1);
  Sci(SCI_INDICSETFORE, IND_BLOCK, SciColor(ThemeBack(eeSelection)));
  Sci(SCI_INDICSETALPHA, IND_BLOCK, 110);
  Sci(SCI_INDICSETOUTLINEALPHA, IND_BLOCK, 0);
  { Highlighting: the symbol's places filled, its declarations framed; the block's words and the
    brackets in a box of their colours }
  Box(IND_IDENT, ThemeBack(eeIdentMatch), 255, 255);
  Box(IND_IDENTDECL, ThemeFore(eeIdentDecl), 60, 255);
  Box(IND_BLOCKMATCH, ThemeFore(eeWordMatch), 40, 150);
  Box(IND_BRACE, ThemeFore(eeBraceMatch), 40, 150);
  Box(IND_BRACEBAD, ThemeFore(eeBraceBad), 50, 200);
  for I := 0 to RainbowColours - 1 do
  begin
    Sci(SCI_INDICSETSTYLE, IND_RAINBOW + I, INDIC_TEXTFORE);
    Sci(SCI_INDICSETFORE, IND_RAINBOW + I, SciColor(RainbowColour(I)));
  end;
  Sci(SCI_INDICSETSTYLE, IND_AUTOCLOSE, INDIC_HIDDEN);
  { Code Lens: the editor's font in the Code lens colour on the text's ground; the values of a stop in theirs }
  DiffStyle(STYLE_CODE_LENS, ThemeFore(eeCodeLens), ThemeBack(eePlainText));
  DiffStyle(STYLE_GHOST, ThemeFore(eeCodeLens), ThemeBack(eePlainText));
  ElementNoteStyle(STYLE_LINE_VALUES, eeInlineValue, ThemeFore(eeInlineValue), False);
  ElementNoteStyle(STYLE_LINE_VALUES_CHANGED, eeInlineValueChanged, ThemeFore(eeInlineValueChanged), False);
  ElementNoteStyle(STYLE_PROFILE_HEAT, eeProfileHeat, ThemeFore(eeProfileHeat), False);
  for I := 0 to High(LineBandElements) do
  begin
    ElementNoteStyle(STYLE_LINE_VALUES_BAND + 2 * I, eeInlineValue, ThemeFore(LineBandElements[I]), False);
    ElementNoteStyle(STYLE_LINE_VALUES_BAND + 2 * I + 1, eeInlineValueChanged, ThemeFore(LineBandElements[I]), True);
  end;
  if FHideAnnotations then Sci(SCI_ANNOTATIONSETVISIBLE, ANNOTATION_HIDDEN)
  else Sci(SCI_ANNOTATIONSETVISIBLE, ANNOTATION_STANDARD);
  Sci(SCI_EOLANNOTATIONSETVISIBLE, EOLANNOTATION_STANDARD);
  { the parameter names: the Code lens colour on a box a little off the text's ground, a point smaller than the text
    (the box inside the line) }
  if SciInlineHintsSupported then
  begin
    DiffStyle(STYLE_PARAM_NAMES, ThemeFore(eeCodeLens), UIBlend(ThemeFore(eeCodeLens), ThemeBack(eePlainText), 12));
    Sci(SCI_STYLESETSIZE, STYLE_PARAM_NAMES, Max(6, EditorOptions.FontSize - 1));
    if EditorOptions.ParamNames and not FDiffView then Sci(SCI_SETINLINEHINTSTYLE, STYLE_PARAM_NAMES)
    else Sci(SCI_SETINLINEHINTSTYLE, 0);
    if SciGhostSupported then Sci(SCI_SETGHOSTSTYLE, STYLE_GHOST);
  end;
  if FDiffView then DiffMarkers;
end;

{ a style of text the editor adds - a comparison's margin or note, a lens -: the editor's font, its colours }
procedure TSciEdit.DiffStyle(Style: Integer; Fore, Back: TColor; Italic: Boolean);
begin
  SciS(SCI_STYLESETFONT, Style, EditorOptions.FontName);
  Sci(SCI_STYLESETSIZE, Style, EditorOptions.FontSize);
  Sci(SCI_STYLESETCHARACTERSET, Style, Sci(SCI_STYLEGETCHARACTERSET, STYLE_DEFAULT));
  StyleSet(Style, Fore, Back, False, Italic);
end;

{ a note's style: the colour Fore on the text's ground, element E's font styles (Bold: bold in any case) }
procedure TSciEdit.ElementNoteStyle(Style: Integer; E: TEditorElement; Fore: TColor; Bold: Boolean);
var
  C: TEditorColor;
begin
  C := EditorOptions.Colors[E];
  DiffStyle(Style, Fore, ThemeBack(eePlainText), C.Italic);
  Sci(SCI_STYLESETBOLD, Style, Ord(C.Bold or Bold));
  Sci(SCI_STYLESETUNDERLINE, Style, Ord(C.Underline));
end;

{ DiffView's one margin: text, as wide as DiffMarginChars digits in its style and a little room }
procedure TSciEdit.SetupDiffMargins;
var
  M: Integer;
begin
  for M := MARGIN_NUMBERS to MARGIN_FOLD do
  begin
    Sci(SCI_SETMARGINWIDTHN, M, 0);
    Sci(SCI_SETMARGINMASKN, M, 0);
    Sci(SCI_SETMARGINSENSITIVEN, M, 0);
  end;
  Sci(SCI_SETMARGINTYPEN, MARGIN_NUMBERS, SC_MARGIN_TEXT);
  Sci(SCI_SETMARGINCURSORN, MARGIN_NUMBERS, SC_CURSORARROW);
  if FDiffMarginChars > 0 then
    Sci(SCI_SETMARGINWIDTHN, MARGIN_NUMBERS,
      SciS(SCI_TEXTWIDTH, STYLE_DIFF_NUMBERS, StringOfChar('9', FDiffMarginChars)) + 6);
end;

procedure TSciEdit.SetDiffView(Value: Boolean);
begin
  if Value = FDiffView then Exit;
  FDiffView := Value;
  if FDirectPtr <> nil then ApplyOptions else FOptionsPending := True;
end;

procedure TSciEdit.SetDiffMarginChars(Value: Integer);
begin
  if Value = FDiffMarginChars then Exit;
  FDiffMarginChars := Value;
  if FDiffView and (FDirectPtr <> nil) then SetupMargins;
end;

procedure TSciEdit.SetDiffMargin(Line: Integer; const Text, Styles: string);
begin
  SciS(SCI_MARGINSETTEXT, Line, Text);
  SciS(SCI_MARGINSETSTYLES, Line, Styles);
end;

procedure TSciEdit.SetDiffNote(Line: Integer; const Note: string);
begin
  SciS(SCI_EOLANNOTATIONSETTEXT, Line, Note);
  if Note <> '' then Sci(SCI_EOLANNOTATIONSETSTYLE, Line, STYLE_DIFF_NOTE);
end;

procedure TSciEdit.SetLanguage(Lang: TSciLanguage);
begin
  FByFile := False;
  FLanguage := Lang;
  LanguageChanged;
end;

procedure TSciEdit.SetLanguageFromFile(const FileName: string);
begin
  FTypeFile := FileName;
  FFileType := EditorFileType(FileName);
  FByFile := True;
  FLanguage := FileLanguage;
  LanguageChanged;
end;

{ the lexer and the options for the language now - when no window has the document, once one
  takes it }
procedure TSciEdit.LanguageChanged;
begin
  if FDirectPtr = nil then
  begin
    FLexerPending := True;
    FOptionsPending := True;
    Exit;
  end;
  SetupLexer;
  ApplyOptions;
end;

{ the language of the file: the one of its extension - also when the type names one of
  Delphi's own highlighters. (Delphi 6 could take it from an expert's highlighter of the source
  file type; Delphi 6's Open Tools API has none.) }
function TSciEdit.FileLanguage: TSciLanguage;
begin
  Result := LanguageFromFileName(FTypeFile);
end;

procedure TSciEdit.SetupLexer;
var
  Lang: TSciLexLanguage;
  Words: string;
  Lex: Pointer;
  List, P: Integer;
begin
  if FDirectPtr = nil then Exit;
  FLexerPending := False;
  { the language's lexer of Lexilla; plain text has none, and an expert's highlighter none
    either: Scintilla asks for the styles (SCN_STYLENEEDED) }
  Lang := SciLanguages[FLanguage];
  Lex := nil;
  if (Lang.Lexer <> '') and Assigned(LexCreate) then
    Lex := LexCreate(PAnsiChar(Lang.Lexer));
  if (Lex <> nil) and (FLanguage in SciPascal) then HookNameLexer(Lex, Self);
  Sci(SCI_SETILEXER, 0, Integer(Lex));
  { the word lists, '|' between them }
  Words := Lang.Words;
  List := 0;
  while Words <> '' do
  begin
    P := Pos('|', Words);
    if P = 0 then P := Length(Words) + 1;
    SciS(SCI_SETKEYWORDS, List, System.Copy(Words, 1, P - 1));
    Delete(Words, 1, P);
    Inc(List);
  end;
  if FLanguage in SciPascal then
    SetProp('lexer.pascal.smart.highlighting', IntToStr(Ord(FLanguage = slPascal)));
  { a Markdown heading coloured to its line's end, not its marks alone }
  if FLanguage = slMarkdown then SetProp('lexer.markdown.header.eolfill', '1');
  { a Pascal text's folds are D6 Studio's, from its block structure (ApplyFoldLevels) }
  SetProp('fold', IntToStr(Ord(FLanguage <> slPascal)));
  SetProp('fold.compact', '0');
  SetProp('fold.comment', '1');
  SetProp('fold.preprocessor', '1');
  SetProp('fold.html', '1');
  { C's code that #if leaves out keeps its colours: the inactive styles (64 + style) have none }
  SetProp('lexer.cpp.track.preprocessor', '0');
  { no SCI_COLOURISE here: both callers apply the options next, which ends with it }
end;

procedure TSciEdit.StyleSet(Style: Integer; Fore, Back: TColor; Bold, Italic, Underline: Boolean);
begin
  Sci(SCI_STYLESETFORE, Style, SciColor(Fore));
  Sci(SCI_STYLESETBACK, Style, SciColor(Back));
  Sci(SCI_STYLESETBOLD, Style, Ord(Bold));
  Sci(SCI_STYLESETITALIC, Style, Ord(Italic));
  Sci(SCI_STYLESETUNDERLINE, Style, Ord(Underline));
end;

{ Every option of Tools | Editor Options that the editor shows: the font, the
  colours of the Color page per lexer style (all plain text when the file type has no syntax
  highlight), selection, caret (BRIEF cursor shapes), right margin, the file type's tabs,
  indent and visible blanks, the gutter and D6 Studio's margins, the highlights of its
  Highlighting page, word wrap, the zoom. Scintilla keeps the tabs and the indent with the
  document, the rest with the window: ApplyView. }
procedure TSciEdit.ApplyOptions;
var
  I: Integer;
begin
  FFileType := EditorFileType(FTypeFile);
  Inc(SciViewGen);
  { the file type's highlighter may be another now (Source Options, an expert's): the language
    follows it }
  if FByFile and (FileLanguage <> FLanguage) then
  begin
    FLanguage := FileLanguage;
    FLexerPending := True;
  end;
  if FDirectPtr = nil then
  begin
    FOptionsPending := True;
    Exit;
  end;
  FOptionsPending := False;
  if FLexerPending then SetupLexer;
  ApplyView;
  { the file type (Source Options): tabs, indent }
  Sci(SCI_SETUSETABS, Ord(FFileType.UseTabChar or FFileType.OptimalFill));
  Sci(SCI_SETINDENT, FFileType.BlockIndent);
  Sci(SCI_SETTABWIDTH, TabWidthOf(FFileType.TabStops));
  Sci(SCI_SETBACKSPACEUNINDENTS, Ord(FFileType.BackspaceUnindents));
  RefreshLineColours;
  Sci(SCI_COLOURISE, 0, -1);
  { the highlights of the text as the options now say: made again at once (Find matches, a
    switched-off highlight) or after the pause (the block structure) }
  if not EditorOptions.HighlightBlocks then ClearIndicator(IND_BLOCKMATCH);
  if not EditorOptions.RainbowBrackets then
    for I := 0 to RainbowColours - 1 do ClearIndicator(IND_RAINBOW + I);
  if not EditorOptions.HighlightIdentifiers then ShowIdentifiers(nil, nil, 0);
  PaintMatches;
  FBlocksStale := True;
  FMarksDirty := True;
  UpdateMatching;
  ScheduleIdle;
  { a sample makes at once what an editor makes when idle - the block structure with its rainbow,
    the scroll bar's markers -: with the options it is given now (its owner's, for a while) }
  if FSample then
  begin
    Blocks;
    GatherMarks;
  end;
  if Shown and Assigned(FOnViewApplied) then FOnViewApplied(Self);
  if (FWindow <> nil) and (FWindow.FEdit = Self) then FWindow.UpdateSelButton;   // Selection button
end;

{ the minimap's colours: its ground the scroll bars' track, the box of the lines in view the thumb's
  colours (under the pointer, dragged: theirs too), the line at its left the bars' line, the tip on
  the plain text's ground; the caret's
  line in the colour of its scroll bar marker; the selection's ground and text, as the editor draws
  it; the find matches and Error Insight's warnings and errors in the colours of their scroll bar markers, the
  rows of the warnings and errors in a band of it too (the errors' over the warnings') }
function MapColors(const C: TEditorColors; Bg: TColor; const SC: TSciScrollColors): TSciMapColors;
begin
  Result.Ground := SC.Track;
  Result.View := SC.Thumb;
  Result.ViewHot := SC.ThumbHot;
  Result.ViewDown := SC.ThumbDown;
  Result.Line := SC.Line;
  Result.Tip := Bg;
  Result.Caret := SC.ArrowHot;
  Result.Selection := ElementBack(C, eeSelection);
  Result.SelectionText := ElementFore(C, eeSelection);
  SetLength(Result.Tints, 3);
  Result.Tints[0].Indicator := IND_FIND;
  Result.Tints[0].Color := FindMarkColor(C);
  Result.Tints[0].Lines := False;
  Result.Tints[1].Indicator := IND_WARNING;
  Result.Tints[1].Color := ElementFore(C, eeWarning);
  Result.Tints[1].Lines := True;
  Result.Tints[2].Indicator := IND_ERROR;
  Result.Tints[2].Color := ErrorMarkColor(C);
  Result.Tints[2].Lines := True;
end;

{ the window's part of the options for this editor - its language's styles, the encoding's
  character set, its file type's blanks: made again when the window takes an editor they were not
  made for (ViewKey) }
procedure TSciEdit.ApplyView;
var
  Bg, Fg, Toward: TColor;
  C: TEditorColors;
  SC: TSciScrollColors;
  Syntax: Boolean;
  Caret, I, Band: Integer;
  Alpha: Byte;
  Kind: TEditorElement;

  procedure El(Style: Integer; E: TEditorElement);
  begin
    if Syntax then
      StyleSet(Style, ElementFore(C, E), ElementBack(C, E), C[E].Bold, C[E].Italic, C[E].Underline)
    else
      StyleSet(Style, Fg, Bg);
  end;

begin
  if FWindow = nil then Exit;
  C := EditorOptions.Colors;
  { the file type's Use syntax highlight; a file of a language no type of Delphi's names (.ini,
    .rc, .bat, .bpg ...) is Default's, whose highlight Delphi 6 ships off: its lexer colours it }
  Syntax := FFileType.UseSyntaxHighlight or
    not (FLanguage in SciPascal + [slNone, slExpert]) and SameText(FFileType.ID, DefaultTypeID);
  Bg := ElementBack(C, eePlainText);
  Fg := ElementFore(C, eePlainText);
  { base style }
  SciS(SCI_STYLESETFONT, STYLE_DEFAULT, EditorOptions.FontName);
  Sci(SCI_STYLESETSIZE, STYLE_DEFAULT, EditorOptions.FontSize);
  if IsUnicodeEncoding(FEncoding) then
    Sci(SCI_STYLESETCHARACTERSET, STYLE_DEFAULT, CharsetForCodePage(SystemEncoding.CodePage, DEFAULT_CHARSET))
  else
    Sci(SCI_STYLESETCHARACTERSET, STYLE_DEFAULT, CharsetForCodePage(FEncoding.CodePage));
  StyleSet(STYLE_DEFAULT, Fg, Bg);
  Sci(SCI_STYLECLEARALL);
  { gutter }
  StyleSet(STYLE_LINENUMBER, ElementFore(C, eeGutter), ElementBack(C, eeGutter));
  StyleSet(STYLE_CARET_NUMBER, Fg, ElementBack(C, eeGutter));
  { the brackets have boxes (IND_BRACE): Scintilla's brace style colours only the highlighted
    indentation guide }
  StyleSet(STYLE_BRACELIGHT, ElementFore(C, eeBraceMatch), Bg, True);
  StyleSet(STYLE_BRACEBAD, ElementFore(C, eeBraceBad), Bg, True);
  StyleSet(STYLE_INDENTGUIDE, ElementFore(C, eeIndentGuide), Bg);
  { the elements of the Color page: the lexer's styles (SciLexStyles), an expert's highlighter's
    codes (the style is the code); plain text has none but STYLE_DEFAULT }
  if FLanguage = slExpert then
    for I := 0 to 31 do El(I, ExpertElements[I])
  else
    for I := Low(SciLexStyles) to High(SciLexStyles) do
      if FLanguage in SciLexStyles[I].Langs then El(SciLexStyles[I].Style, SciLexStyles[I].Element);
  { the names by kind (ShowNameKinds), the flow-control words and the user's identifiers (StyleWords):
    an identifier's ground, their elements' colours and font styles }
  if FLanguage in SciPascal then
  begin
    for Kind := eeType to eeUnitName do El(STYLE_NAMES + NameKind(Kind), Kind);
    El(STYLE_FLOW_WORD, eeFlowControl);
    El(STYLE_FLOW_IDENT, eeFlowControl);
    El(STYLE_CUSTOM, eeCustomIdent);
  end;
  { the selection; the caret }
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_BACK, SciColorA(ElementBack(C, eeSelection)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_TEXT, SciColorA(ElementFore(C, eeSelection)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_ADDITIONAL_BACK, SciColorA(ElementBack(C, eeSelection)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_ADDITIONAL_TEXT, SciColorA(ElementFore(C, eeSelection)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_INACTIVE_BACK, SciColorA(ElementBack(C, eeSelection)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_SELECTION_INACTIVE_TEXT, SciColorA(ElementFore(C, eeSelection)));
  Sci(SCI_SETSELECTIONLAYER, SC_LAYER_BASE);
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_CARET, SciColorA(ElementFore(C, eeCaret)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_CARET_ADDITIONAL, SciColorA(ElementFore(C, eeCaret)));
  { BRIEF cursor shapes: a block while inserting; else Delphi's bar, a block in overwrite mode }
  if EditorOptions.BriefCursors then Caret := CARETSTYLE_BLOCK or CARETSTYLE_OVERSTRIKE_BLOCK
  else Caret := CARETSTYLE_LINE or CARETSTYLE_OVERSTRIKE_BLOCK;
  Sci(SCI_SETCARETSTYLE, Caret);
  { the scroll bars: on the ground of the plain text, the thumb the theme's (Default: a shade of
    the ground); the minimap beside them }
  SC := SciScrollColors(Bg, ElementFore(C, eeScrollBar));
  if Bars <> nil then
  begin
    Bars.SetColors(SC);
    Bars.Update;
  end;
  FWindow.SyncMap;
  if Map <> nil then Map.SetColors(MapColors(C, Bg, SC));
  FWindow.SyncSticky;
  { Highlighting | Current line: a band translucent under the text - the debugger's and the
    error lines keep their colours under it (an opaque one would take their place). Default: the
    text's colour, 14 / 255 opaque; a colour of the theme is that colour on the plain text's
    ground (TranslucentOver) }
  if EditorOptions.HighlightCurrentLine then
  begin
    if IsDefaultColor(C[eeCurrentLine].Back) then
    begin
      if EditorIsDark(C) then Toward := clWhite else Toward := clBlack;
      Band := SciColorAlpha(Toward, 14);
    end
    else
    begin
      Toward := TranslucentOver(ElementBack(C, eeCurrentLine), Bg, Alpha);
      Band := SciColorAlpha(Toward, Alpha);
    end;
    Sci(SCI_SETCARETLINELAYER, SC_LAYER_UNDER_TEXT);
    Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_CARET_LINE_BACK, Band);
    Sci(SCI_SETCARETLINEVISIBLEALWAYS, 1);
  end
  else
  begin
    Sci(SCI_RESETELEMENTCOLOUR, SC_ELEMENT_CARET_LINE_BACK);
    Sci(SCI_SETCARETLINEVISIBLEALWAYS, 0);
  end;
  { Highlighting | Indentation guides: Scintilla's, at every indent's step, for the other languages; a Pascal text's
    are its blocks', D6 Studio's (BuildGuides, PaintGuides) }
  if EditorOptions.IndentGuides and (FLanguage <> slPascal) then Sci(SCI_SETINDENTATIONGUIDES, SC_IV_LOOKBOTH)
  else Sci(SCI_SETINDENTATIONGUIDES, SC_IV_NONE);
  { Display | Word wrap: at the window's edge, a glyph at the line's end, the rest a level in - not in
    a comparison, whose two sides keep their lines in line }
  if EditorOptions.WordWrap and not FDiffView then
  begin
    Sci(SCI_SETWRAPMODE, SC_WRAP_WORD);
    Sci(SCI_SETWRAPVISUALFLAGS, SC_WRAPVISUALFLAG_END);
    Sci(SCI_SETWRAPINDENTMODE, SC_WRAPINDENT_INDENT);
  end
  else
    Sci(SCI_SETWRAPMODE, SC_WRAP_NONE);
  if Assigned(FOnZoom) then ApplyZoom;          // a file's editor (OnZoom), not a sample
  Sci(SCI_SETFOLDMARGINCOLOUR, 1, SciColor(ElementBack(C, eeGutter)));
  Sci(SCI_SETFOLDMARGINHICOLOUR, 1, SciColor(ElementBack(C, eeGutter)));
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_FOLD_LINE, SciColorA(ElementFore(C, eeFolding)));
  { the box at a folded line's end: its text and frame in the folding marks' colour }
  StyleSet(STYLE_FOLDDISPLAYTEXT, ElementFore(C, eeFolding), Bg);
  { right margin }
  if EditorOptions.ShowRightMargin and (FLanguage = slPascal) then
  begin
    Sci(SCI_SETEDGEMODE, EDGE_LINE);
    Sci(SCI_SETEDGECOLUMN, EditorOptions.RightMargin);
    Sci(SCI_SETEDGECOLOUR, SciColor(ElementFore(C, eeRightMargin)));
  end
  else
    Sci(SCI_SETEDGEMODE, EDGE_NONE);
  { the file type (Source Options): visible blanks }
  Sci(SCI_SETELEMENTCOLOUR, SC_ELEMENT_WHITE_SPACE, SciColorA(ElementFore(C, eeBlanks)));
  if FFileType.ShowTabChar or FFileType.ShowSpaceChar then
  begin
    Sci(SCI_SETVIEWWS, SCWS_VISIBLEALWAYS);
    { the dots of the blanks only with Show space character (tabs keep their arrows) }
    Sci(SCI_SETWHITESPACESIZE, Ord(FFileType.ShowSpaceChar));
  end
  else
    Sci(SCI_SETVIEWWS, SCWS_INVISIBLE);
  { Cursor beyond EOF: the text scrolls on past its last line }
  Sci(SCI_SETENDATLASTLINE, Ord(not EditorOptions.CursorBeyondEOF));
  { change bars: the window draws them while the option is on (SCI_GETCHANGEHISTORY is the
    window's). Switched on, Scintilla begins a document's history only while it has nothing to
    undo (CellBuffer::ChangeHistorySet); switched off, the history goes }
  if EditorOptions.ShowChangeBars and not FDiffView then
  begin
    if Sci(SCI_GETCHANGEHISTORY) = SC_CHANGE_HISTORY_DISABLED then
      Sci(SCI_SETCHANGEHISTORY, SC_CHANGE_HISTORY_ENABLED or SC_CHANGE_HISTORY_MARKERS);
  end
  else if Sci(SCI_GETCHANGEHISTORY) <> SC_CHANGE_HISTORY_DISABLED then
    Sci(SCI_SETCHANGEHISTORY, SC_CHANGE_HISTORY_DISABLED);
  SetupMarkers;
  SetupMargins;
  FWindow.FViewKey := ViewKey;
  { another font or other margins: the rows and the place of a control laid into the text follow }
  PlaceInset;
end;

{ Before a save: trailing blanks go unless the file type keeps them (Delphi takes them off the
  lines it edits; here the whole text, one undo step), the line ends become CRLF unless Preserve
  line ends }
procedure TSciEdit.PrepareSave;
var
  L, S, E, B: Integer;
begin
  if not Ready then Exit;
  Sci(SCI_BEGINUNDOACTION);
  try
    if not FFileType.KeepTrailingBlanks then
      for L := 0 to LineCount - 1 do
      begin
        S := PosFromLine(L);
        E := LineEndPos(L);
        B := E;
        while (B > S) and (Sci(SCI_GETCHARAT, B - 1) in [9, 32]) do Dec(B);
        if B < E then
        begin
          Sci(SCI_SETTARGETRANGE, B, E);
          SciS(SCI_REPLACETARGET, 0, '');
        end;
      end;
    if not EditorOptions.PreserveLineEnds and (FEolMode <> SC_EOL_CRLF) then
    begin
      FEolMode := SC_EOL_CRLF;
      Sci(SCI_SETEOLMODE, FEolMode);
      Sci(SCI_CONVERTEOLS, SC_EOL_CRLF);
    end;
  finally
    Sci(SCI_ENDUNDOACTION);
  end;
end;

{ ... after it: without Undo after save the history begins again }
procedure TSciEdit.SaveDone;
begin
  if Ready and not EditorOptions.UndoAfterSave then Sci(SCI_EMPTYUNDOBUFFER);
end;

{ ---------------------------------------------------------------- TSciWindow }

constructor TSciWindow.CreateShared(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csDoubleClicks] - [csSetCaption, csAcceptsControls];
  Width := 300;
  Height := 200;
  TabStop := True;
  FBarCaret := -1;
  FBars := TSciScrollBars.Create(Self);
  FBars.OnGetInfo := BarInfo;
  FBars.OnScroll := BarScroll;
  FBars.OnGetMarks := GetMarks;
  FBars.OnPress := BarPress;
  UIRepaintOnWidth(Self);              // no CS_HREDRAW: its right margin, its lines' grounds
end;

constructor TSciWindow.Create(AOwner: TComponent);
begin
  CreateShared(AOwner);
  FOwnEdit := TSciEdit.Create(Self);
  FOwnEdit.FHome := Self;
end;

destructor TSciWindow.Destroy;
begin
  if FSlot <> nil then FSlot.FWindow := nil;
  FSlot := nil;
  FPending := nil;
  { its own editor goes while the window is there: its document is given up through it }
  FreeAndNil(FOwnEdit);
  if FEdit <> nil then Let(FEdit, False);
  if SciWorker = Self then SciWorker := nil;
  if SciFileWindow = Self then SciFileWindow := nil;
  inherited Destroy;
end;

procedure TSciWindow.CreateParams(var Params: TCreateParams);
begin
  LoadScintilla;
  inherited CreateParams(Params);
  if SciModule <> 0 then
    CreateSubClass(Params, 'Scintilla');
  { a flat 1 px border (WMNCPaint), no classic sunken edge }
  Params.Style := Params.Style or WS_CLIPCHILDREN;
  if not FBorderless then Params.Style := Params.Style or WS_BORDER;
  Params.WindowClass.style := Params.WindowClass.style and not (CS_HREDRAW or CS_VREDRAW);
end;

{ the window's own settings, the same for every editor it shows; then the editor it showed before
  it was made again, else its own }
procedure TSciWindow.CreateWnd;
var
  E: TSciEdit;
begin
  inherited CreateWnd;
  FDirectFn := nil;
  FDirectPtr := nil;
  if SciModule = 0 then Exit;
  @FDirectFn := Pointer(SendMessage(Handle, SCI_GETDIRECTFUNCTION, 0, 0));
  FDirectPtr := Pointer(SendMessage(Handle, SCI_GETDIRECTPOINTER, 0, 0));
  FViewKey := '';
  FNumberDigits := 0;
  FBarCaret := -1;
  Sci(SCI_SETBUFFEREDDRAW, 1);
  { the layouts of the lines in view are kept between paints and the scroll bars' measures
    (BarInfo, at every SCN_PAINTED): Scintilla's default keeps only the caret's line }
  Sci(SCI_SETLAYOUTCACHE, SC_CACHE_PAGE);
  { the scroll bars are D6 Studio's (SdSciScroll), not Scintilla's: Windows draws its own ones in
    the theme's light or dark look only }
  Sci(SCI_SETVSCROLLBAR, 0);
  Sci(SCI_SETHSCROLLBAR, 0);
  Sci(SCI_SETSCROLLWIDTHTRACKING, 1);
  Sci(SCI_SETSCROLLWIDTH, 1);
  { Editor Options | Insert mode: how a new editor starts (the Insert key switches it) }
  Sci(SCI_SETOVERTYPE, Ord(not EditorOptions.InsertMode));
  Sci(SCI_SETMULTIPLESELECTION, 1);
  Sci(SCI_SETADDITIONALSELECTIONTYPING, 1);
  Sci(SCI_SETMULTIPASTE, SC_MULTIPASTE_EACH);
  Sci(SCI_SETVIRTUALSPACEOPTIONS, SCVS_RECTANGULARSELECTION);
  Sci(SCI_SETMOUSEDWELLTIME, 500);
  Sci(SCI_USEPOPUP, SC_POPUP_NEVER);
  Sci(SCI_SETCARETWIDTH, 2);
  Sci(SCI_SETCARETSTYLE, CARETSTYLE_LINE or CARETSTYLE_OVERSTRIKE_BLOCK);
  Sci(SCI_SETCARETPERIOD, GetCaretBlinkTime);
  Sci(SCI_SETMODEVENTMASK, SC_MOD_INSERTTEXT or SC_MOD_DELETETEXT);
  Sci(SCI_SETXCARETPOLICY, CARET_SLOP or CARET_EVEN, 40);
  Sci(SCI_SETYCARETPOLICY, CARET_SLOP or CARET_STRICT or CARET_EVEN, 1);
  Sci(SCI_SETVISIBLEPOLICY, VISIBLE_SLOP, 3);
  { key combinations the IDE handles itself }
  Sci(SCI_CLEARCMDKEY, Ord('L') or (SCMOD_CTRL shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('T') or (SCMOD_CTRL shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('D') or (SCMOD_CTRL shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('U') or (SCMOD_CTRL shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('U') or ((SCMOD_CTRL or SCMOD_SHIFT) shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('L') or ((SCMOD_CTRL or SCMOD_SHIFT) shl 16));
  Sci(SCI_CLEARCMDKEY, Ord('T') or ((SCMOD_CTRL or SCMOD_SHIFT) shl 16));
  E := FPending;
  FPending := nil;
  if E = nil then E := FOwnEdit;
  if E <> nil then SetEdit(E);
end;

{ the window goes - with DestroyWnd, or with its parent's window: the editor it shows keeps its
  view, and comes back when the window is made again }
procedure TSciWindow.WMDestroy(var Message: TWMDestroy);
var
  E: TSciEdit;
begin
  E := FEdit;
  if E <> nil then
  begin
    if Assigned(FDirectFn) then E.Detached(True);
    FEdit := nil;
    if not (csDestroying in ComponentState) then FPending := E;
  end;
  FDirectFn := nil;
  FDirectPtr := nil;
  inherited;
end;

function TSciWindow.Sci(Msg: Cardinal; W: Cardinal; L: Integer): Integer;
begin
  if Assigned(FDirectFn) then Result := FDirectFn(FDirectPtr, Msg, W, L) else Result := 0;
end;

function TSciWindow.GetEdit: TSciEdit;
begin
  if FEdit <> nil then Result := FEdit else Result := FOwnEdit;
end;

{ Value's document into the window, with its view (it leaves the window it was in); the editor
  shown before keeps its view for the next window that takes it. While the window has the
  keyboard, both editors hear of it as of a change of the focus. }
procedure TSciWindow.SetEdit(Value: TSciEdit);
var
  Old: TSciEdit;
  HadFocus: Boolean;
begin
  if (Value <> nil) and (csDestroying in Value.ComponentState) then Value := nil;
  if Value = FEdit then Exit;
  if not HandleAllocated then
  begin
    { the window is made first; it takes Value as it is made }
    FPending := Value;
    if Value <> nil then Value.FreeNotification(Self);
    if (Parent <> nil) or (ParentWindow <> 0) then HandleNeeded;
    Exit;
  end;
  HadFocus := Focused;
  Old := FEdit;
  { a control laid into the text of the editor leaving goes with it }
  if Old <> nil then Old.DismissInset(Self);
  if Old <> nil then
  begin
    KillTimer(Handle, IdleTimerId);
    Old.Detached(True);
    FEdit := nil;
  end;
  if Value <> nil then
  begin
    if Value.FWindow <> nil then Value.FWindow.Let(Value, True);
    if Value.FDoc = 0 then
    begin
      Value.FDoc := NewDocument;
      Value.FFresh := Value.FDoc <> 0;
    end;
    if Value.FDoc = 0 then Value := nil;
  end;
  if Value = nil then
    Sci(SCI_SETDOCPOINTER, 0, 0)
  else
  begin
    FEdit := Value;
    Value.FreeNotification(Self);
    Value.FWindow := Self;
    Value.FDirectFn := FDirectFn;
    Value.FDirectPtr := FDirectPtr;
    { the worker measures what the file area's window would (lines in view, columns) }
    if FWorker then SyncMap;
    if FWorker and (SciFileWindow <> nil) and ((Width <> SciFileWindow.Width) or (Height <> SciFileWindow.Height)) then
      SetBounds(0, 0, SciFileWindow.Width, SciFileWindow.Height);
    Sci(SCI_SETDOCPOINTER, 0, Value.FDoc);
    Value.Attached;
  end;
  if FMap <> nil then FMap.Reset;
  UpdateSticky(SC_UPDATE_CONTENT);
  if HadFocus then
  begin
    if EditAlive(Old) and Assigned(Old.FOnFocusChange) then Old.FOnFocusChange(Old);
    if (FEdit <> nil) and Assigned(FEdit.FOnFocusChange) then FEdit.FOnFocusChange(FEdit);
  end;
end;

{ E's document leaves the window (an empty one takes its place); E keeps its view for the next
  window (KeepView) }
procedure TSciWindow.Let(E: TSciEdit; KeepView: Boolean);
var
  HadFocus: Boolean;
begin
  if (E = nil) or (E <> FEdit) then Exit;
  E.DismissInset(Self);
  HadFocus := HandleAllocated and Focused;
  if HandleAllocated then KillTimer(Handle, IdleTimerId);
  if FSelButton <> nil then FSelButton.Visible := False;
  if Assigned(FDirectFn) then E.Detached(KeepView);
  FEdit := nil;
  if Assigned(FDirectFn) then Sci(SCI_SETDOCPOINTER, 0, 0);
  if FMap <> nil then FMap.Reset;
  UpdateSticky(SC_UPDATE_CONTENT);
  if HadFocus and KeepView and Assigned(E.FOnFocusChange) then E.FOnFocusChange(E);
end;

procedure TSciWindow.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then Exit;
  if AComponent = FEdit then FEdit := nil;
  if AComponent = FPending then FPending := nil;
  if AComponent = FOwnEdit then FOwnEdit := nil;
  if AComponent = FSlot then FSlot := nil;
  if AComponent = FTopBar then FTopBar := nil;
  if AComponent = FSticky then FSticky := nil;
end;

procedure TSciWindow.SetTopBar(Value: TWinControl);
begin
  if FTopBar = Value then Exit;
  FTopBar := Value;
  if Value <> nil then Value.FreeNotification(Self);
  Place;
end;

procedure TSciWindow.Follow(Slot: TSciSlot);
begin
  if FSlot <> Slot then
  begin
    if FSlot <> nil then FSlot.FWindow := nil;
    FSlot := Slot;
    if Slot <> nil then
    begin
      Slot.FWindow := Self;
      Slot.FreeNotification(Self);
    end;
  end;
  if (Slot <> nil) and (Slot.Edit <> nil) then SetEdit(Slot.Edit);
  Place;
  if Visible then BringToFront;
  if (FTopBar <> nil) and FTopBar.Visible then FTopBar.BringToFront;
  if (FSticky <> nil) and FSticky.Visible then FSticky.BringToFront;
end;

procedure TSciWindow.Place;
var
  P: TPoint;
  C: TWinControl;
  Show, Bar: Boolean;
  H: Integer;
begin
  { shown while the slot is and every control between it and the window's parent: the slot lies
    in a view of a page }
  Show := (FSlot <> nil) and FSlot.Visible and (Parent <> nil);
  if Show then
  begin
    C := FSlot.Parent;
    while Show and (C <> nil) and (C <> Parent) do
    begin
      Show := C.Visible;
      C := C.Parent;
    end;
    Show := Show and (C = Parent);
  end;
  Bar := Show and (FTopBar <> nil) and FSlot.ShowBar and (FTopBar.Parent = Parent);
  if Show then
  begin
    { the slot's place in the window's parent }
    if FSlot.Parent.HandleAllocated and Parent.HandleAllocated then
      P := Parent.ScreenToClient(FSlot.Parent.ClientToScreen(Point(FSlot.Left, FSlot.Top)))
    else
    begin
      P := Point(FSlot.Left, FSlot.Top);
      C := FSlot.Parent;
      while C <> Parent do
      begin
        Inc(P.X, C.Left);
        Inc(P.Y, C.Top);
        C := C.Parent;
      end;
    end;
    if Bar then
    begin
      H := Min(FTopBar.Height, FSlot.Height);
      UIMoveControls([FTopBar, Self], [Bounds(P.X, P.Y, FSlot.Width, H),
        Bounds(P.X, P.Y + H, FSlot.Width, FSlot.Height - H)]);
    end
    else
      SetBounds(P.X, P.Y, FSlot.Width, FSlot.Height);
  end;
  { shown again: above the views it lies over }
  if FTopBar <> nil then
  begin
    if Bar and not FTopBar.Visible then FTopBar.BringToFront;
    FTopBar.Visible := Bar;
  end;
  if Show and not Visible then BringToFront;
  Visible := Show;
  { the file area's window takes a new size of its parent at once, before the page lays out its bars }
  if Show and (Self = SciFileWindow) and (Parent <> FFollowed) then
  begin
    UIFollowParentSize(Self);
    FFollowed := Parent;
  end;
  { the sticky lines over its top, where it is now (hidden with it) }
  UpdateSticky(SC_UPDATE_CONTENT);
end;

procedure TSciWindow.ApplyZoom;
begin
  if HandleAllocated and (Sci(SCI_GETZOOM) <> EditorOptions.Zoom) then
  begin
    Sci(SCI_SETZOOM, Cardinal(EditorOptions.Zoom));
    UpdateSticky(SC_UPDATE_CONTENT);
  end;
end;

procedure TSciWindow.SyncMap;
var
  Room: Integer;
begin
  Room := 0;
  if FWorker then
  begin
    if (SciFileWindow <> nil) and (SciFileWindow.FMap <> nil) then Room := SciFileWindow.FMap.Room;
  end
  else if (Self = SciFileWindow) and (EditorOptions.Minimap <> MinimapNone) then
    Room := SciMapWidth(GetControlDpi(Self), EditorOptions.MinimapLarge);
  if (FMap = nil) and (Room > 0) then
  begin
    FMap := TSciMinimap.Create(Self);
    FMap.SciCall := Sci;
    FMap.OnStyleTo := MapStyleTo;
    FMap.OnPreview := MapPreview;
  end;
  { the whole text in the map, or the strip that scrolls with the view (Show Entire Code) }
  if FMap <> nil then
  begin
    FMap.Entire := EditorOptions.MinimapEntire;
    FMap.Large := EditorOptions.MinimapLarge;
    FMap.FontName := EditorOptions.FontName;
  end;
  if (FMap = nil) or (FMap.Room = Room) then Exit;
  FMap.Room := Room;
  { the worker takes the same room }
  if (Self = SciFileWindow) and (SciWorker <> nil) then SciWorker.SyncMap;
end;

procedure TSciWindow.SyncSticky;
begin
  if (Self = SciFileWindow) and EditorOptions.StickyScroll then
  begin
    if FSticky = nil then
    begin
      FSticky := TSciSticky.Create(Self);
      FSticky.Editor := Self;
      FSticky.SciCall := Sci;
      FSticky.OnRuns := StickyRuns;
      FSticky.OnLineClick := StickyClick;
    end;
    UpdateSticky(SC_UPDATE_CONTENT);
  end
  else
    FreeAndNil(FSticky);
end;

procedure TSciWindow.UpdateSticky(Updated: Integer);
var
  L: TSciStickyLines;
  N, First, CaretVis, Max: Integer;
begin
  if (FSticky = nil) or FStickyBusy then Exit;
  Max := EnsureRange(EditorOptions.StickyLines, StickyLinesMin, StickyLinesMax);
  if (FEdit = nil) or FEdit.FSample or not Visible or not HandleAllocated then L := nil
  else L := FEdit.StickyLines(Max);
  { a caret moved under the strip - the keys, a search - goes out from under it: the view scrolls
    back as many lines as the strip covers }
  N := Length(L);
  if (N > 0) and (Updated and SC_UPDATE_SELECTION <> 0) then
  begin
    First := Sci(SCI_GETFIRSTVISIBLELINE);
    CaretVis := Sci(SCI_VISIBLEFROMDOCLINE, FEdit.CaretLine);
    if (CaretVis >= First) and (CaretVis < First + N) then
    begin
      FStickyBusy := True;
      try
        Sci(SCI_SETFIRSTVISIBLELINE, Math.Max(0, CaretVis - N));
      finally
        FStickyBusy := False;
      end;
      L := FEdit.StickyLines(Max);
    end;
  end;
  FSticky.Show(L, Updated and (SC_UPDATE_CONTENT or SC_UPDATE_H_SCROLL) <> 0);
end;

function TSciWindow.StickyRuns(Line, MaxChars: Integer): TTipRuns;
begin
  if FEdit <> nil then Result := FEdit.StyledRuns(Line, MaxChars) else Result := nil;
end;

{ a sticky line clicked: it becomes the view's first line, the caret at its text; the scopes around it
  then move it below the strip (UpdateSticky) }
procedure TSciWindow.StickyClick(Line: Integer);
begin
  if FEdit = nil then Exit;
  if Assigned(FOnStickyJump) then FOnStickyJump(Self);
  FEdit.ShowLineAtTop(Line);
  FEdit.GotoLinePos(Line, Sci(SCI_GETLINEINDENTPOSITION, Line), False);
  if CanFocus then SetFocus;
end;

{ --- the window's messages: for the editor it shows --- }

procedure TSciWindow.BarInfo(Bar: TSciBar; var Info: TSciScrollInfo);
begin
  if FEdit <> nil then
    FEdit.BarInfo(Bar, Info)
  else
  begin
    Info.Visible := Bar = sbVert;
    Info.Pos := 0;
    Info.Max := 0;
    Info.Page := 1;
  end;
end;

procedure TSciWindow.BarScroll(Bar: TSciBar; Action: TSciScrollAction; Pos: Integer);
begin
  if FEdit <> nil then FEdit.BarScroll(Bar, Action, Pos);
end;

procedure TSciWindow.GetMarks(var Marks: TSciScrollMarks; out Count, Caret: Integer);
begin
  Count := 0;
  Caret := -1;
  if FEdit <> nil then FEdit.GetMarks(Marks, Count, Caret);
end;

procedure TSciWindow.MapStyleTo(ToPos: Integer);
begin
  if FEdit <> nil then FEdit.StyleTo(ToPos);
end;

{ the tip's lines - none unless the minimap is Enabled + preview: no tip }
procedure TSciWindow.MapPreview(Line: Integer; var Lines: TTipLines);
begin
  Lines := nil;
  if (FEdit <> nil) and (EditorOptions.Minimap = MinimapPreview) then FEdit.MapPreview(Line, Lines);
end;

procedure TSciWindow.CNNotify(var Message: TWMNotify);
begin
  if FEdit <> nil then FEdit.Notify(PSCNotification(Message.NMHdr));
  Message.Result := 0;
end;

{ a sample's scroll bar pressed: it says so, and the bar scrolls as well }
procedure TSciWindow.BarPress(Sender: TObject);
begin
  if (FEdit <> nil) and FEdit.FSample and Assigned(FEdit.FOnSampleClick) then
    FEdit.FOnSampleClick(FEdit, -1, -1, SampleScrollBar);
end;

{ a wider window: the strip it gains, still to be painted, takes the text's ground at once. It showed the pixels of
  the frame of before (the minimap, the scroll bars), and the paint comes only after the window has handled its new size
  - Scintilla's notifications lay the page out again first. Scintilla cannot paint it before: its buffer still has the
  width of before, and the rest came out black }
procedure TSciWindow.FillUncovered;
var
  C: TRect;
  Rgn, Strip: HRGN;
  DC: HDC;
  Brush: HBRUSH;
begin
  Windows.GetClientRect(Handle, C);
  if (C.Right <= FClientWidth) or (FClientWidth <= 0) then Exit;
  Rgn := CreateRectRgn(0, 0, 0, 0);
  Strip := CreateRectRgn(FClientWidth, 0, C.Right, C.Bottom);
  try
    if (GetUpdateRgn(Handle, Rgn, False) > NULLREGION) and
      (CombineRgn(Rgn, Rgn, Strip, RGN_AND) > NULLREGION) then
    begin
      DC := GetDC(Handle);
      Brush := CreateSolidBrush(Sci(SCI_STYLEGETBACK, STYLE_DEFAULT));
      FillRgn(DC, Rgn, Brush);
      DeleteObject(Brush);
      ReleaseDC(Handle, DC);
    end;
  finally
    DeleteObject(Strip);
    DeleteObject(Rgn);
  end;
end;

procedure TSciWindow.WndProc(var Message: TMessage);
begin
  if (Message.Msg = WM_WINDOWPOSCHANGED) and HandleAllocated and
    (TWMWindowPosChanged(Message).WindowPos^.flags and SWP_NOSIZE = 0) then FillUncovered;
  { a sample: a press of a mouse button only says where it was, the pointer is the arrow (a
    scroll bar's press: BarPress) }
  if (FEdit <> nil) and FEdit.FSample then
    case Message.Msg of
      WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_LBUTTONUP, WM_RBUTTONDOWN, WM_RBUTTONDBLCLK, WM_RBUTTONUP,
      WM_MBUTTONDOWN, WM_MBUTTONDBLCLK, WM_MBUTTONUP, WM_CONTEXTMENU:
        begin
          if Message.Msg = WM_LBUTTONDOWN then
            FEdit.SampleClicked(SmallInt(Message.LParamLo), SmallInt(Message.LParamHi));
          Message.Result := 0;
          Exit;
        end;
      WM_SETCURSOR:
        if Message.LParamLo = HTCLIENT then
        begin
          Windows.SetCursor(LoadCursor(0, IDC_ARROW));
          Message.Result := 1;
          Exit;
        end;
    end;
  { the window's clipboard messages are the editor's own commands: an expert's procedure first }
  if (FEdit <> nil) and ((Message.Msg = WM_CUT) or (Message.Msg = WM_COPY) or (Message.Msg = WM_PASTE) or
    (Message.Msg = WM_CLEAR)) then
    case Message.Msg of
      WM_CUT: if FEdit.MenuCommand('ClipCut') then Exit;
      WM_COPY: if FEdit.MenuCommand('ClipCopy') then Exit;
      WM_PASTE: if FEdit.MenuCommand('ClipPaste') then Exit;
    else
      if FEdit.MenuCommand('ClipClear') then Exit;
    end;
  { the wheel straight to Scintilla: TControl.WMMouseWheel writes the shift state over the message's
    keys before it passes the message on - ssLeft has MK_CONTROL's bit, so a turn with the left
    button down zoomed, and ssShift MK_LBUTTON's, so Shift did not scroll sideways }
  if Message.Msg = WM_MOUSEWHEEL then
  begin
    if not WheelZoom(TWMMouseWheel(Message)) then DefaultHandler(Message);
    Exit;
  end;
  if (Message.Msg = CN_KEYDOWN) or (Message.Msg = CN_SYSKEYDOWN) then
    KeyCommand(TWMKeyDown(Message))
  else
    inherited WndProc(Message);
  { the form moved to a monitor of another scale: the minimap takes the room of its DPI }
  if (Message.Msg = WM_DPICHANGED_AFTERPARENT) and (FMap <> nil) then SyncMap;
  { another width: a control laid into the text takes it }
  if (Message.Msg = WM_SIZE) and (FEdit <> nil) then FEdit.PlaceInset;
  if Message.Msg = WM_SIZE then FClientWidth := LoWord(Message.LParam);
end;

{ The wheel with the zoom key (SdZoom): an editor that takes the editors' zoom (OnZoom) zooms all
  of them, a point a notch (True: done); a sample keeps Scintilla's own zoom - its Ctrl+wheel. Without
  the key the wheel scrolls: Ctrl is taken off the message, for which Scintilla would zoom }
function TSciWindow.WheelZoom(var Message: TWMMouseWheel): Boolean;
begin
  Result := False;
  if not WheelZoomsKeys(Message.Keys) then
    Message.Keys := Message.Keys and not MK_CONTROL
  else if (FEdit <> nil) and Assigned(FEdit.FOnZoom) then
  begin
    ZoomByWheel(EditorZoom, FWheelZoom, True, Message.WheelDelta, Point(Message.XPos, Message.YPos));
    Message.Result := 0;
    Result := True;
  end
  else
    Message.Keys := (Message.Keys and not MK_SHIFT) or MK_CONTROL;
end;

{ CN_KEYDOWN, CN_SYSKEYDOWN: the editor's key mapping first, else the VCL (the menus' shortcuts);
  a keystroke macro that records hears of the key (the command may have closed the editor's page) }
procedure TSciWindow.KeyCommand(var Message: TWMKeyDown);
var
  E: TSciEdit;
  Shift: TShiftState;
  Rec: Boolean;
begin
  E := FEdit;
  Shift := KeyDataToShiftState(Message.KeyData);
  Rec := (E <> nil) and Assigned(SciMacroKeyStart) and SciMacroKeyStart(E);
  try
    if (E <> nil) and E.KeymapKey(Message.CharCode, Shift) then Message.Result := 1
    else inherited WndProc(TMessage(Message));
  finally
    if Rec and EditAlive(E) then E.KeyDispatched(Message.CharCode, Shift, Message.Result <> 0);
  end;
end;

procedure TSciWindow.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTALLKEYS or DLGC_WANTARROWS or DLGC_WANTTAB or DLGC_WANTCHARS or DLGC_HASSETSEL;
end;

procedure TSciWindow.CMWantSpecialKey(var Message: TCMWantSpecialKey);
begin
  Message.Result := 1;
end;

procedure TSciWindow.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

{ Scintilla paints the window (TCustomControl would paint it with its canvas). When D6 Studio draws over its picture
  (PaintOver) that goes onto it before it is shown: Scintilla paints the whole window into a bitmap of the part to
  paint (PaintInto), PaintOver draws on it, and the bitmap is copied in one piece. Drawn on the screen
  after Scintilla's own paint, which puts its lines there one by one, the guides were missing for a moment whenever
  lines were painted again - a flicker at each move of the caret that changed a highlight. Without anything to draw
  over it Scintilla paints as it does, only the part to paint }
procedure TSciWindow.WMPaint(var Message: TWMPaint);
var
  PS: TPaintStruct;
  DC: HDC;
  B: TUIBuffer;
begin
  if (FEdit = nil) or (Message.DC <> 0) or not FEdit.PaintsOver then
  begin
    DefaultHandler(Message);
    if FEdit <> nil then FEdit.PaintOver(0);
    Exit;
  end;
  DC := BeginPaint(Handle, PS);
  try
    { without the bitmap (a window too large for one) straight onto the window }
    if UIBufferBegin(DC, PS.rcPaint, B) and (B.Bmp <> 0) then
    begin
      PaintInto(B.MemDC);
      UIBufferCopy(B);
    end
    else
      PaintInto(DC);
  finally
    UIBufferFree(B);
    EndPaint(Handle, PS);
  end;
  Message.Result := 0;
end;

{ the window drawn into DC: Scintilla's drawing of the whole window (WM_PRINTCLIENT, a paint it never abandons),
  then what PaintOver adds }
procedure TSciWindow.PaintInto(DC: HDC);
var
  M: TMessage;
begin
  M.Msg := WM_PRINTCLIENT;
  M.WParam := Integer(DC);
  M.LParam := PRF_CLIENT;
  M.Result := 0;
  DefaultHandler(M);
  if FEdit <> nil then FEdit.PaintOver(DC);
end;

{ the window drawn into another DC (PrintWindow) }
procedure TSciWindow.WMPrintClient(var Message: TMessage);
begin
  PaintInto(HDC(Message.WParam));
end;

procedure TSciWindow.WMNCPaint(var Message: TWMNCPaint);
begin
  inherited;
  if not FBorderless then UIPaintFrameBorder(Handle);
end;

procedure TSciWindow.WMChar(var Message: TWMChar);
begin
  if (FEdit <> nil) and not FEdit.CharArrives(Message.CharCode) then Exit;
  inherited;          // KeyPress: the editor's OnKeyPress, then Auto-close pairs and Overwrite blocks
end;

procedure TSciWindow.KeyPress(var Key: Char);
begin
  inherited KeyPress(Key);
  if FEdit <> nil then FEdit.KeyPress(Key);
end;

procedure TSciWindow.WMKeyDown(var Message: TWMKeyDown);
begin
  if FEdit <> nil then FEdit.KeyArrives(Message.CharCode);
  inherited;
end;

procedure TSciWindow.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if FEdit <> nil then FEdit.KeyDown(Key, Shift);
end;

procedure TSciWindow.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited KeyUp(Key, Shift);
  if (FEdit <> nil) and Assigned(FEdit.FOnKeyUp) then FEdit.FOnKeyUp(FEdit, Key, Shift);
end;

procedure TSciWindow.WMKeyUp(var Message: TWMKeyUp);
begin
  if (Message.CharCode = VK_CONTROL) and (FEdit <> nil) then FEdit.ClearLink;
  inherited;
end;

procedure TSciWindow.WMLButtonDown(var Message: TWMLButtonDown);
begin
  if (FEdit <> nil) and FEdit.MouseDownArrives(Message.Keys, Message.XPos, Message.YPos) then Exit;
  inherited;
end;

procedure TSciWindow.WMMouseMove(var Message: TWMMouseMove);
begin
  { over a link or a lens the move is the window's own: Scintilla would set its pointer before the hand came back.
    No button is down then (no selection, no drag), and the first move off it goes to Scintilla again }
  if (FEdit <> nil) and FEdit.MouseMoved(Message.Keys, Message.XPos, Message.YPos) then
  begin
    MouseMove(KeysToShiftState(Message.Keys), Message.XPos, Message.YPos);
    Message.Result := 0;
    Exit;
  end;
  inherited;
end;

procedure TSciWindow.WMSetCursor(var Message: TWMSetCursor);
begin
  if (FEdit <> nil) and FEdit.LinkCursor(Message.HitTest) then Message.Result := 1
  else inherited;
end;

procedure TSciWindow.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (FEdit <> nil) and Assigned(FEdit.FOnMouseDown) then FEdit.FOnMouseDown(FEdit, Button, Shift, X, Y);
end;

{ --- Editor Options | Selection button ---
  A small button over the text by the end of the selection: the menu of the commands on a selection
  (TSciWindow.SelectionMenu) under it at a press. It takes neither the keyboard nor the mouse's
  capture: the editor keeps both. }

type
  TSciSelButton = class(TSdControl)
  private
    FHot: Boolean;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure PaintBuffer(C: TCanvas); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TSciSelButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Buffered := True;
  Cursor := crArrow;
  Hint := 'Commands on the selection';
  ShowHint := True;
end;

procedure TSciSelButton.PaintBuffer(C: TCanvas);
var
  Ground: TColor;
  State: TUIButtonState;
begin
  Ground := ElementBack(EditorOptions.Colors, eePlainText);
  UIFill(C.Handle, ClientRect, Ground);
  if FHot then State := bsHot else State := bsNormal;
  UIDrawFlatButton(C.Handle, ClientRect, State, Ground);
  UIFrame(C.Handle, ClientRect, ElementFore(EditorOptions.Colors, eeGutter));
  if IconList <> nil then
    IconList.Draw(C, (Width - IconList.Width) div 2, (Height - IconList.Height) div 2,
      IconIndex(iiSelectionMenu));
end;

procedure TSciSelButton.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHot := True;
  Invalidate;
end;

procedure TSciSelButton.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHot := False;
  Invalidate;
end;

procedure TSciSelButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  P: TPoint;
  Menu: TPopupMenu;
begin
  inherited MouseDown(Button, Shift, X, Y);
  Menu := (Parent as TSciWindow).SelectionMenu;
  if (Button <> mbLeft) or (Menu = nil) then Exit;
  P := ClientToScreen(Point(0, Height));
  Menu.Popup(P.X, P.Y);
end;

procedure TSciWindow.UpdateSelButton;
var
  E: TSciEdit;
  P, Size: Integer;
  At: TPoint;
  Show: Boolean;
begin
  E := FEdit;
  Show := (FSelectionMenu <> nil) and EditorOptions.SelectionButton and (E <> nil) and E.Ready and
    HandleAllocated and Visible and (GetKeyState(VK_LBUTTON) >= 0) and (Sci(SCI_GETSELECTIONS) = 1) and
    (Sci(SCI_GETSELECTIONEMPTY) = 0);
  Size := 0;
  if Show then
  begin
    { after the text of the selection's last line - the line before when it ends at a line's start -,
      over no code; at the window's right edge when the line goes on beyond it }
    P := E.SelEnd;
    if (P > E.SelStart) and (P = E.PosFromLine(E.LineFromPos(P))) then Dec(P);
    At := E.PointFromPos(E.LineEndPos(E.LineFromPos(P)));
    Size := E.TextHeight;
    if IconList <> nil then Size := Max(Size, IconList.Height + 4);
    Inc(At.X, 8);
    if At.X + Size > ClientWidth then At.X := ClientWidth - Size;
    Show := (At.X >= 0) and (At.Y >= 0) and (At.Y + Size <= ClientHeight);
  end;
  if not Show then
  begin
    if FSelButton <> nil then FSelButton.Visible := False;
    Exit;
  end;
  if FSelButton = nil then
  begin
    FSelButton := TSciSelButton.Create(Self);
    FSelButton.Visible := False;
    FSelButton.Parent := Self;
  end;
  FSelButton.SetBounds(At.X, At.Y, Size, Size);
  if not FSelButton.Visible then FSelButton.Visible := True;
end;
procedure TSciWindow.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (FEdit <> nil) and Assigned(FEdit.FOnMouseUp) then FEdit.FOnMouseUp(FEdit, Button, Shift, X, Y);
  UpdateSelButton;                  // a selection made with the mouse is done
end;

procedure TSciWindow.DblClick;
begin
  inherited DblClick;
  if (FEdit <> nil) and Assigned(FEdit.FOnDblClick) then FEdit.FOnDblClick(FEdit);
end;

procedure TSciWindow.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  if (FEdit <> nil) and Assigned(FEdit.FOnFocusChange) then FEdit.FOnFocusChange(FEdit);
end;

procedure TSciWindow.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  if FEdit <> nil then
  begin
    FEdit.ClearLink;
    if Assigned(FEdit.FOnFocusChange) then FEdit.FOnFocusChange(FEdit);
  end;
end;

procedure TSciWindow.WMTimer(var Message: TWMTimer);
begin
  if Message.TimerID <> IdleTimerId then
  begin
    inherited;
    Exit;
  end;
  KillTimer(Handle, IdleTimerId);
  if FEdit <> nil then FEdit.IdleWork;
end;

procedure TSciWindow.WMTrimUndo(var Message: TMessage);
begin
  if FEdit <> nil then FEdit.TrimUndo;
end;

{ ---------------------------------------------------------------- TSciSlot }

destructor TSciSlot.Destroy;
begin
  if FWindow <> nil then FWindow.Follow(nil);
  inherited Destroy;
end;

procedure TSciSlot.SetEdit(Value: TSciEdit);
begin
  if FEdit = Value then Exit;
  FEdit := Value;
  if Value <> nil then Value.FreeNotification(Self);
  if FWindow <> nil then FWindow.Follow(Self);
end;

procedure TSciSlot.SetShowBar(Value: Boolean);
begin
  if FShowBar = Value then Exit;
  FShowBar := Value;
  Changed;
end;

procedure TSciSlot.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FEdit) then FEdit := nil;
end;

procedure TSciSlot.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  Changed;
end;

procedure TSciSlot.CMVisibleChanged(var Message: TMessage);
begin
  inherited;
  Changed;
end;

procedure TSciSlot.Changed;
begin
  if FWindow <> nil then FWindow.Place;
end;

{ ---------------------------------------------------------------- TSciInset }

constructor TSciInset.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLine := -1;
  Visible := False;
  ControlStyle := ControlStyle + [csOpaque];
end;

destructor TSciInset.Destroy;
begin
  Remove;
  inherited Destroy;
end;

procedure TSciInset.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then Exit;
  if AComponent = FEdit then
  begin
    FEdit := nil;
    FLine := -1;
    FRows := 0;
  end;
  if AComponent = FHost then FHost := nil;
end;

procedure TSciInset.Insert(AHost: TSciWindow; ALine, AHeight: Integer);
var
  E: TSciEdit;
begin
  Remove;
  E := AHost.FEdit;
  if (E = nil) or not AHost.HandleAllocated or (ALine < 0) or (ALine >= E.LineCount) then Exit;
  if (E.FInset <> nil) and (E.FInset <> Self) then E.FInset.Remove;
  FHost := AHost;
  FEdit := E;
  FLine := ALine;
  FWant := AHeight;
  FRows := 0;
  FRowHeight := 0;
  FDismissPosted := False;
  AHost.FreeNotification(Self);
  E.FreeNotification(Self);
  E.FInset := Self;
  if Parent <> AHost then Parent := AHost;
  Place;
end;

procedure TSciInset.Remove;
begin
  EraseRoom;
  if FEdit <> nil then
  begin
    if FEdit.FInset = Self then FEdit.FInset := nil;
    FEdit.RemoveFreeNotification(Self);
    FEdit := nil;
  end;
  FLine := -1;
  FDismissPosted := False;
  if not (csDestroying in ComponentState) then Visible := False;
end;

procedure TSciInset.SetWant(Value: Integer);
begin
  if Value = FWant then Exit;
  FWant := Value;
  Place;
end;

{ the rows at the start of the line's annotation, before what it holds (the next line's lens) }
procedure TSciInset.WriteRoom;
var
  T, Room: string;
  I: Integer;
begin
  if (FRows <= 0) or (FEdit = nil) or (FLine < 0) or (FLine >= FEdit.LineCount) then Exit;
  T := FEdit.AnnotationOf(SCI_ANNOTATIONGETTEXT, FLine);
  Room := ' ';
  for I := 2 to FRows do Room := Room + #10' ';
  if T <> '' then Room := Room + #10 + T;
  FEdit.SciS(SCI_ANNOTATIONSETTEXT, FLine, Room);
  FEdit.Sci(SCI_ANNOTATIONSETSTYLE, FLine, STYLE_CODE_LENS);
end;

{ ... taken off it again (an annotation of fewer rows has lost them with its line already); what is left of it
  stays, nothing left is no annotation (an empty text would still be a row) }
procedure TSciInset.EraseRoom;
var
  T: string;
begin
  if (FRows > 0) and (FEdit <> nil) and (FLine >= 0) and not (csDestroying in FEdit.ComponentState) and
    (FLine < FEdit.LineCount) and (FEdit.Sci(SCI_ANNOTATIONGETLINES, FLine) >= FRows) then
  begin
    T := DropLines(FEdit.AnnotationOf(SCI_ANNOTATIONGETTEXT, FLine), FRows);
    if T = '' then FEdit.Sci(SCI_ANNOTATIONSETTEXT, FLine, 0)
    else FEdit.SciS(SCI_ANNOTATIONSETTEXT, FLine, T);
  end;
  FRows := 0;
end;

{ the rows for the height asked at the editor's line height (written again when either changed), then
  the place of the first of them in the window: from the text area's left to the window's right }
procedure TSciInset.Place;
var
  E: TSciEdit;
  H, Rows, X, Y: Integer;
  Show: Boolean;
begin
  E := FEdit;
  if FPlacing or (E = nil) or (FHost = nil) or (FLine < 0) or (E.FWindow <> FHost) or not FHost.HandleAllocated then
    Exit;
  FPlacing := True;
  try
    H := E.TextHeight;
    if H <= 0 then Exit;
    Rows := Max(1, (Wanted(H) + H - 1) div H);
    if (Rows <> FRows) or (H <> FRowHeight) then
    begin
      EraseRoom;
      FRows := Rows;
      FRowHeight := H;
      WriteRoom;
    end;
    Show := E.Sci(SCI_GETLINEVISIBLE, FLine) <> 0;
    if Show then
    begin
      Y := (E.Sci(SCI_VISIBLEFROMDOCLINE, FLine) + E.Sci(SCI_WRAPCOUNT, FLine) - E.Sci(SCI_GETFIRSTVISIBLELINE)) * H;
      X := E.TextAreaLeft;
      Show := (Y < FHost.ClientHeight) and (Y + FRows * H > 0) and (X < FHost.ClientWidth);
      if Show then SetBounds(X, Y, FHost.ClientWidth - X, FRows * H);
    end;
    if Show <> Visible then Visible := Show;
  finally
    FPlacing := False;
  end;
end;

procedure TSciInset.Reveal;
var
  E: TSciEdit;
  Vis, First, OnScreen, Need: Integer;
begin
  E := FEdit;
  if (E = nil) or (FLine < 0) or (E.FWindow <> FHost) then Exit;
  E.Sci(SCI_ENSUREVISIBLE, FLine);
  Vis := E.Sci(SCI_VISIBLEFROMDOCLINE, FLine);
  First := E.Sci(SCI_GETFIRSTVISIBLELINE);
  OnScreen := E.Sci(SCI_LINESONSCREEN);
  Need := E.Sci(SCI_WRAPCOUNT, FLine) + FRows;
  if Vis < First then E.Sci(SCI_SETFIRSTVISIBLELINE, Vis)
  else if Vis + Need > First + OnScreen then E.Sci(SCI_SETFIRSTVISIBLELINE, Min(Vis, Vis + Need - OnScreen));
  Place;
end;

{ lines came or went (Position, LinesAdded; Inserted: text was put in): its line follows its text as Scintilla
  moves the annotations - an insertion at the line's start pushes it down, a deletion from above that takes its
  start pulls it up -; the room gone with the line (the line's end joined to the next) dismisses it }
procedure TSciInset.LinesChanged(Position, LinesAdded: Integer; Inserted: Boolean);
var
  L: Integer;
begin
  if (FEdit = nil) or (FLine < 0) or (FRows <= 0) then Exit;
  L := FEdit.LineFromPos(Position);
  if Inserted then
  begin
    if (L < FLine) or ((L = FLine) and (Position = FEdit.PosFromLine(FLine))) then Inc(FLine, LinesAdded);
  end
  else if L < FLine then
    FLine := Max(L, FLine + LinesAdded);
  if (FLine >= FEdit.LineCount) or (FEdit.Sci(SCI_ANNOTATIONGETLINES, FLine) < FRows) then
  begin
    FRows := 0;
    Dismiss;
  end;
end;

{ hidden at once; Dismissed after the notification that dismissed it (a window's change of editor, the text's
  change: no annotation is written inside them) }
procedure TSciInset.Dismiss;
begin
  if FDismissPosted then Exit;
  if csDestroying in ComponentState then Exit;
  Visible := False;
  if not HandleAllocated and (Parent <> nil) and Parent.HandleAllocated then HandleNeeded;
  if HandleAllocated then
  begin
    FDismissPosted := True;
    PostMessage(Handle, WM_SCIINSETDISMISS, 0, 0);
  end;
end;

procedure TSciInset.WMDismiss(var Message: TMessage);
begin
  if not FDismissPosted then Exit;
  FDismissPosted := False;
  Dismissed;
end;

procedure TSciInset.Dismissed;
begin
  Remove;
end;

function TSciInset.Wanted(LineHeight: Integer): Integer;
begin
  Result := FWant;
end;

initialization
  InitQuotedStyles;
  InitSpellStyles;

finalization
  SciEnding := True;
  FreeAndNil(WordSet);
  FreeAndNil(SciHighlighter);
  { the worker goes with its parent; an editor it showed keeps no window }
  FreeAndNil(SciWorkHost);
  FreeAndNil(SciEdits);
end.