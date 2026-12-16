{ ********************************************************** }
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{ ********************************************************** }

unit SdMain;

{ D6 Studio - main window: the menu bar and tool bars on the control bar,
  the dock with the tool views (Code Explorer, Project Manager, Object TreeView, Object Inspector, Components,
  Messages and the debugger views), the file pages with their code and design views and the
  status bar. }

interface

uses
  SdCompat,
  DesignIntf, Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls,
  Menus, ActnList, AppEvnts, ShellAPI, IniFiles, Clipbrd, SdDock, SdFileNames,
  SdUI, SdIcons, SdSettings, SdCrashLog, SdCompBar, SdTabStrip, SdSciEdit, SdEncoding, SdCodeInsight, SdFormSrc,
  SdCompletion, SdDesignHost, SdDelphiDir, SdDesignEnv, SdFormDesigner, SdDfmConvert, SdObjInsp, SdCodeExplorer, SdObjTreeView, SdExplorerEdit,
  SdProject, SdBuildRun, SdProjectManager, SdTodoView, SdSearchResults, SdBreakpointsView, SdCpp64,
  SdEditorPage, SdDialogs, SdDebugUI, SdDbgEngine, SdDesignWin, ComponentDesigner, SdEnvOptions,
  SdRepository, SdAddRepositoryDlg, SdProjectGroup, SdMsgInfo, SdBrowserFrame, SdTypeLib, SdImportTypeLibDlg, SdTypeLibViewFrame, ActiveX,
  SdRunParamsDlg, SdProjOptionsFrame, ImgList, SdEditorOptions, SdDebuggerOptions, SdCodeTemplates,
  SdCustomizeDlg, SdKeymaps, SdCpuView, SdDebugInspector, SdWatchViewFrame, SdTodo, SdAddTodoDlg, SdNewCompDlg, SdPackageViewFrame,
  SdPackageAddDlg, SdNavHistory, SdOptionsDlg, SdOtaCore, SdMessageView, SdResourceViewFrame, SdResources,
  SdResImage, SdResPage, SdOtaPalette, SdPaletteEngine, SdPaletteBar, SdOtaViews, SdOtaToDo, SdNavBar, SdPageBar, SdZoom, SdHistory,
  SdHistoryFrame, SdUpdate, SdRefactor, SdRefactorGen, SdRefactorClean, SdRefactorMove, SdRefactorView, SdMetrics, SdMetricsView, SdProfile, SdProfSampler, SdProfilerView, SdTests, SdTestView, SdTestExplorer, SdDataTools, SdUpdater, SdDesktops, SdResTools, SdPackageTools, SdRefactorTools, SdFormTools, SdStructTools, SdRunTools, SdEncTools, SdFormReload, SdNewTestDlg, SdCoverage, SdDbgLeaks, SdLeaksView, SdProcStats, SdDiagView, SdCallHierarchyFrame, SdTypeHierarchyFrame, SdTypeHierarchy,
  SdRefactorDlg, SdRefactorListDlg, SdChangeParamsDlg, SdMacros, SdMacrosView, SdBookmarksView, SdLogcatView, SdMacroPlayDlg, SdFileExplorer, SdDataExplorer, SdDataDrivers, SdDataDrop, SdQueryResults, SdSqlScript, SdRichView, SdInsight, SdCodeLens, SdUnitIndex, SdQuickFix, SdSpell,
  SdUnitGraph, SdDiagram, SdCaptionBar, SdHash, SdPanels;

const
  WM_SDTESTKEY = WM_APP + 76;          // test mode: the postkey command's key, from the message loop (CMTestKey)
  WM_SDNAVRECORD = WM_APP + 79;        // a jump is over: the browse history records it (NavMark)
  WM_SDTODOREFRESH = WM_APP + 87;      // the To-Do List made anew after a call of the view to an expert (TodoRefreshLater)
  WM_SDTODOPROJECT = WM_APP + 88;      // the active project changed: the experts' To-Do managers are told (TodoProjectLater)
  WM_SDINHERITRENAME = WM_APP + 89;    // a component of a form or frame was renamed: the forms built from it follow (WMInheritRename)
  WM_SDCLOSEBESIDE = WM_APP + 90;      // the editor of a package open beside the group was closed: the package closes (WMCloseBeside)
  WM_SDSWAPFORM = WM_APP + 91;         // an expert's View as Text / View as Form of a page, posted (WMSwapForm)
  WM_SDBROWSERREBUILD = WM_APP + 92;   // a unit of the active project was saved: the Browser made again (WMBrowserRebuild)
  WM_SDTESTNEXT = WM_APP + 97;        // a test host's run ended: it is freed, the next run waiting starts (WMTestNext)
  WM_SDENCRUN = WM_APP + 98;           // Apply Code Changes' Program Reset and Run: the session has ended, Run (WMEncRun)
  WM_SDSHOWUPDATE = WM_APP + 93;       // a check for updates found a newer release: its dialog, out of the idle handler (WMShowUpdate)
  WM_SDRESRECREATED = WM_APP + 94;     // a project's missing .res was written at its open: Delphi 6's message, once the open is over (WMResRecreated)
{$IFDEF RAD6}
  { the product this build is: the C++Builder 6 port of D6 Studio }
  AppTitle = 'RAD Studio';
{$ELSE}
  AppTitle = 'D6 Studio';
{$ENDIF}
  { the bottom views (TAppBuilder.ShowBottom) }
  BT_MESSAGES = 0;
  BT_SEARCH = 1;
  BT_BREAKS = 2;
  BT_STACK = 3;
  BT_WATCHES = 4;
  BT_LOCALS = 5;
  BT_LOG = 6;
  BT_TODO = 7;
  BT_ERRORS = 8;
  PaneSection = 'Panes'; // TSdDock.Save / Load: the layout saved last

type
  TAppBuilder = class;

  { the projects of one file that New makes (TAppBuilder.NewProjectOfKind) }
  TNewProjectKind = (npConsole, npPackage, npDll, npTests, npAndroidLibrary);

  { how a project opens (TAppBuilder.OpenProject): a group of its own - the group before is closed
    (an expert's OpenProject with NewProjGroup True) -, into the open group, which keeps its
    projects and files (Add Existing / New Project, an expert's OpenProject with NewProjGroup
    False, a project creator owned by the group, Install Component), or as Delphi's File | Open,
    Open Project, File | New, Reopen and Install Packages' Edit open it (Delphi's package create
    mode 1): a package beside the open group, which stays as it is, anything else in a group of
    its own }
  TOpenMode = (omNewGroup, omAddToGroup, omOpen);

  { an action of a menu that shows a command under Delphi's other name there (the designer's
    "Align To Grid", the editor's "Close Page"), and the command: it does what the command does
    and takes its state }
  TTwinActions = array[0 .. 1] of TAction;

  { an entry of a menu list that comes from data (Window, Tools, Reopen, the build configurations), as
    its action shows it (TAppBuilder.SyncDataItems): a caption of '-' is a line, no OnExecute a note }
  TDataItem = record
    Caption, Hint: string;
    Tag: Integer;
    Checked, Enabled: Boolean;
    OnExecute: TNotifyEvent;
  end;
  TDataItems = array of TDataItem;

  { What Borland's design-time windows (action list editor, collection editor, menu designer
    ...) get from the shell; see SdDesignEnv. }
  TDesignWindowHost = class(TInterfacedObject, ISdDesignHost)
  private
    FMain: TAppBuilder;
  public
    function MainWindowRect: TRect;
    function WorkspaceOrigin: TPoint;
    procedure FocusInspector(Key: Char; const PropName: string);
    procedure SelectionChanged;
    procedure ComponentsChanged;
    function FindGlobalComponent(const Name: string): TComponent;
    procedure OpenRootByName(const RootName: string; Show: Boolean);
    procedure DesignDialog(Dialog: TDesignDialog);
    function FormDesigner: IDesigner;
  end;

  TMainServices = class(TIDEServices)
  private
    FMain: TAppBuilder;
    function PageProject(Page: TEditorPage): TSdProject;
  public
    function CodeInsight: TCodeInsight; override;
    procedure CppIndexDirs(Dirs: TStrings); override;
    procedure CppIndexDefines(Defines: TStrings); override;
    function CppToolRoot: string; override;
    function ProjectExeBase: string; override;
    procedure OpenFileAt(const FileName: string; Line, Col: Integer); override;
    procedure PageChanged(Page: TEditorPage); override;
    procedure FormRenamed(Page: TEditorPage; const OldName, NewName, OldClass, NewClass: string); override;
    function EvaluateForTip(const Expr: string; out V: TDbgVar): Boolean; override;
    function ChildrenForTip(const Expr: string; out Vars: TDbgVarArray): Boolean; override;
    procedure ToggleBreakpoint(Page: TEditorPage; Line: Integer); override;
    procedure RefreshBreakMarkers(Page: TEditorPage); override;
    procedure ShowMessage(const Text: string); override;
    procedure ShowStatus(const Text: string); override;
    procedure EditorContextMenu(Page: TEditorPage; const ScreenPt: TPoint); override;
    procedure ShowPage(Page: TEditorPage); override;
    procedure EditorCommand(Page: TEditorPage; Cmd: TEdCmd; Arg: Integer); override;
    function AncestorDfms(Page: TEditorPage; const ClassName: string; Dfms: TStrings): Boolean; override;
    function FormBase(Page: TEditorPage; const ClassName: string; Dfms: TStrings): string; override;
    function FormUnitName(Page: TEditorPage; const ClassName: string): string; override;
    function CppUnitHeader(const UnitName: string): string; override;
    function ProgramIconKey(Page: TEditorPage): string; override;
    function ProgramIcon(Page: TEditorPage): string; override;
    function OldProgramHeader(Page: TEditorPage): Boolean; override;
    function DiagramBar: TWinControl; override;
    function NavigationBar: TWinControl; override;
    function ZoomBar: TWinControl; override;
    function HistoryBar: TWinControl; override;
    function DesignerBar: TWinControl; override;
    function CodeBar: TWinControl; override;
    function SqlBar: TWinControl; override;
    function SqlCompletions(Page: TEditorPage; List: TCIItemList; var Start: Integer): Boolean; override;
    function MinimapBar: TWinControl; override;
    function UndoBar: TWinControl; override;
    function PaletteBar: TWinControl; override;
    function ViewTabsMenu: TPopupMenu; override;
    function ViewTabsAtRight: Boolean; override;
    procedure HistoryViewMade(View: TSdHistoryView); override;
    procedure PageBarChanged(Page: TEditorPage); override;
    procedure PageEdited(Page: TEditorPage; Position, LinesAdded: Integer); override;
    procedure BookmarksChanged(Page: TEditorPage); override;
    procedure ErrorsChanged(Page: TEditorPage); override;
    procedure ComponentRenamed(Page: TEditorPage; const OldName, NewName: string); override;
    procedure EditorZoomed(Page: TEditorPage); override;
    function CIInvoke(Page: TEditorPage; Key: Char; Pos: Integer): Boolean; override;
    function CIOwnAllowed(Page: TEditorPage): Boolean; override;
    function CIKeyDown(Page: TEditorPage; var Key: Word; Shift: TShiftState): Boolean; override;
    function CIKeyPress(Page: TEditorPage; var Key: Char): Boolean; override;
    procedure CIChanged(Page: TEditorPage); override;
    procedure CICancel(Page: TEditorPage); override;
    procedure InlineChanged(Page: TEditorPage; Inserted: Boolean); override;
    procedure InlineTyped(Page: TEditorPage; Enter: Boolean); override;
    procedure InlinePlaced(Page: TEditorPage; Changed: Boolean); override;
    function InlineKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean; override;
    procedure InlineTrigger(Page: TEditorPage); override;
    procedure InlineAnswer(Page: TEditorPage; const Text: string); override;
    procedure OpenLink(Page: TEditorPage; const FileName: string; const Anchor: WideString); override;
    procedure PreviewViewMade(View: TSdRichView); override;
    procedure QuickFixMenu(Page: TEditorPage; const ScreenPt: TPoint); override;
    function LensCache: TLensCache; override;
    function TypeModel(const FileName: string): TCIBrowseModel; override;
    procedure DiagramViewMade(View: TSdDiagramView); override;
    function UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph; override;
    function DiagramForeignUnits: Boolean; override;
    procedure OverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint); override;
    procedure TestMarkMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint); override;
    function TestMarkNote(Page: TEditorPage; Line: Integer): string; override;
    procedure TestMarksWanted; override;
    procedure PageSaved(Page: TEditorPage); override;
    function PeekPage(const FileName: string; out Opened: Boolean): TEditorPage; override;
    procedure ClosePeeked(Page: TEditorPage); override;
    procedure UnitNames(Page: TEditorPage; const Prefix: string; List: TCIItemList); override;
    procedure UnitUsed(Page: TEditorPage; const UnitName: string; Pos: Integer); override;
    procedure ShowPlaces(Page: TEditorPage; Places: TList; const ScreenPt: TPoint; Routine: Integer); override;
  end;

  TAppBuilder = class(TForm)
    ToolRow: TPanel;
    MainBar: TToolBar;
    tbNewOther: TToolButton;
    tbOpen: TToolButton;
    tbSave: TToolButton;
    tbSep1: TToolButton;
    tbSaveAll: TToolButton;
    tbOpenProject: TToolButton;
    tbSep2: TToolButton;
    tbAddToProject: TToolButton;
    tbRemoveFromProject: TToolButton;
    tbViewUnits: TToolButton;
    tbViewForms: TToolButton;
    tbToggleForm: TToolButton;
    tbNewForm: TToolButton;
    tbRun: TToolButton;
    tbPause: TToolButton;
    tbSep3: TToolButton;
    tbTraceInto: TToolButton;
    tbStepOver: TToolButton;
    tbProjOptions: TToolButton;
    tbSep4: TToolButton;
    tbSep5: TToolButton;
    tbSep6: TToolButton;
    tbBuild: TToolButton;
    tbCompile: TToolButton;
    tbReset: TToolButton;
    DockSite: TPanel;
    CenterPanel: TPanel;
    MessageList: TListBox;
    CallStackList: TListBox;
    LocalsTree: TTreeView;
    FpuList: TListBox;
    MsgHintsList: TListBox;
    ErrorList: TListBox;
    DiagramBar: TToolBar;
    tbDiagClasses: TToolButton;
    tbDiagUnits: TToolButton;
    tbDiagForeign: TToolButton;
    tbDiagSep1: TToolButton;
    tbDiagExpandAll: TToolButton;
    tbDiagCollapseAll: TToolButton;
    tbDiagReset: TToolButton;
    ZoomBar: TToolBar;
    tbZoomOut: TToolButton;
    tbZoomIn: TToolButton;
    tbZoomSep: TToolButton;
    tbZoomReset: TToolButton;
    tbZoomFit: TToolButton;
    FileHistoryBar: TToolBar;
    tbHistPrevChange: TToolButton;
    tbHistNextChange: TToolButton;
    tbHistSep1: TToolButton;
    tbHistSideBySide: TToolButton;
    tbHistIgnoreBlanks: TToolButton;
    tbHistComparePrev: TToolButton;
    tbHistSep2: TToolButton;
    tbHistRestore: TToolButton;
    tbHistRestoreChange: TToolButton;
    tbHistSep3: TToolButton;
    tbHistLabel: TToolButton;
    HistoryBar: TToolBar;
    tbBrowseBack: TToolButton;
    tbBrowseForward: TToolButton;
    EventLogList: TListBox;
    StatusBar: TStatusBar;
    Icons: TImageList;
    ActionList: TActionList;
    FileNewVclApplicationCommand: TAction;
{$IFDEF RAD6}
    FileNewCppApplicationCommand: TAction;
{$ENDIF}
    aNewConsole: TAction;
    aNewPackage: TAction;
    aNewAndroidApp: TAction;
    FileNewUnitCommand: TAction;
    FileNewVclFormCommand: TAction;
    FileNewVclDataModuleCommand: TAction;
    FileNewVclFrameCommand: TAction;
    FileOpenCommand: TAction;
    FileOpenProjectCommand: TAction;
    FileSaveCommand: TAction;
    FileSaveAsCommand: TAction;
    FileSaveAllCommand: TAction;
    aReopenEncoding: TAction;
    aConvertEncoding: TAction;
    FileCloseCommand: TAction;
    FileCloseAllCommand: TAction;
    FileExitCommand: TAction;
    EditUndoCommand: TAction;
    EditRedoCommand: TAction;
    EditCutCommand: TAction;
    EditCopyCommand: TAction;
    EditPasteCommand: TAction;
    EditDeleteCommand: TAction;
    EditSelectAllCommand: TAction;
    aToggleComment: TAction;
    aIndent: TAction;
    aUnindent: TAction;
    aDuplicateLine: TAction;
    aMoveLinesUp: TAction;
    aMoveLinesDown: TAction;
    aJoinLines: TAction;
    aUpperCase: TAction;
    aLowerCase: TAction;
    aToggleCase: TAction;
    aSortLines: TAction;
    aSurroundBegin: TAction;
    aSurroundFinally: TAction;
    aSurroundExcept: TAction;
    aSelectNextOccurrence: TAction;
    aSelectAllOccurrences: TAction;
    aAddCaretAbove: TAction;
    aAddCaretBelow: TAction;
    aExpandSelection: TAction;
    aShrinkSelection: TAction;
    aFoldAll: TAction;
    aUnfoldAll: TAction;
    aFold: TAction;
    aUnfold: TAction;
    aFoldToggle: TAction;
    aFoldMethods: TAction;
    aFoldClasses: TAction;
    aFoldSections: TAction;
    aFoldUnit: TAction;
    aFoldNested: TAction;
    aFoldRegions: TAction;
    aCodeFolding: TAction;
    aStickyScroll: TAction;
    aInlineSuggestions: TAction;
    aInlineSuggest: TAction;
    aMinimapMenu: TAction;
    aMinimapShow: TAction;
    aMinimapPreview: TAction;
    aMinimapEntire: TAction;
    aMinimapLarge: TAction;
    aZoomIn: TAction;
    aZoomOut: TAction;
    aZoomReset: TAction;
    aZoomFit: TAction;
    EditAlignGridCommand: TAction;
    EditFrontCommand: TAction;
    EditBackCommand: TAction;
    EditLockControlsCommand: TAction;
    aHideNonVisual: TAction;
    aPaletteAdd: TAction;
    aPaletteFavourite: TAction;
    aPaletteHide: TAction;
    aPaletteList: TAction;
    aPaletteTabs: TAction;
    aPaletteProperties: TAction;
    SearchFindCommand: TAction;
    SearchFileFindCommand: TAction;
    aReplaceInFiles: TAction;
    aFindInForms: TAction;
    aReplaceInForms: TAction;
    aStructSearch: TAction;
    aStructReplace: TAction;
    SearchReplaceCommand: TAction;
    SearchAgainCommand: TAction;
    SearchGoToCommand: TAction;
    aGotoSymbol: TAction;
    aFindDecl: TAction;
    aPeekDecl: TAction;
    aCallHierarchy: TAction;
    aTypeHierarchy: TAction;
    aComplete: TAction;
    aTemplates: TAction;
    aParams: TAction;
    ViewPrjMgrCommand: TAction;
    aViewPackage: TAction;
    ViewObjInspCommand: TAction;
    ViewObjTreeViewCommand: TAction;
    aViewMessages: TAction;
    aViewErrorList: TAction;
    ViewToggleFormCommand: TAction;
    aViewDiagram: TAction;
    aDiagExpandAll: TAction;
    aDiagCollapseAll: TAction;
    aDiagReset: TAction;
    aDiagClasses: TAction;
    aDiagUnits: TAction;
    aDiagForeign: TAction;
    aDiagWhyUses: TAction;
    aViewHistory: TAction;
    aHistPrevChange: TAction;
    aHistNextChange: TAction;
    aHistSideBySide: TAction;
    aHistIgnoreBlanks: TAction;
    aHistComparePrev: TAction;
    aHistRestore: TAction;
    aHistRestoreChange: TAction;
    aHistLabel: TAction;
    aHistRemoveLabel: TAction;
    aHistGotoCode: TAction;
    aHistCopy: TAction;
    aHistRoutine: TAction;
    aPreviewOpenLink: TAction;
    aPreviewCopyLink: TAction;
    aPreviewShowCode: TAction;
    aBrowseBack: TAction;
    aBrowseForward: TAction;
    ViewUnitCommand: TAction;
    ViewFormCommand: TAction;
    DebugBreakPointsCommand: TAction;
    DebugCallStackCommand: TAction;
    DebugWatchesCommand: TAction;
    DebugLocalVariablesCommand: TAction;
    DebugEventLogCommand: TAction;
    ProjectAddCommand: TAction;
    ProjectRemoveCommand: TAction;
    ProjectViewSourceCommand: TAction;
    ProjectCompileCommand: TAction;
    ProjectBuildCommand: TAction;
    ProjectSyntaxCommand: TAction;
    aInstallPackage: TAction;
    aUninstallPackage: TAction;
    aViewResources: TAction;
    aResAdd: TAction;
    ProjectOptionsCommand: TAction;
    RunRunCommand: TAction;
    RunRunNoDebugCommand: TAction;
    aRunProfile: TAction;
    RunParametersCommand: TAction;
    RunStepOverCommand: TAction;
    RunTraceIntoCommand: TAction;
    RunGotoCursorCommand: TAction;
    RunUntilReturnCommand: TAction;
    RunPauseCommand: TAction;
    RunResetCommand: TAction;
    aApplyCodeChanges: TAction;
    aApplyFormChanges: TAction;
    aRestartRoutine: TAction;
    RunEvalModCommand: TAction;
    RunAddWatchCommand: TAction;
    aToggleBreak: TAction;
    ComponentAddtoPackageCommand: TAction;
    ComponentInstallPackagesCommand: TAction;
    ToolsOptionsCommand: TAction;
    HelpAboutCommand: TAction;
    aCheckUpdates: TAction;
    aBugReport: TAction;
    aReleaseNotes: TAction;
    aFeatures: TAction;
    aAndroidGuide: TAction;
    aPaneLeft: TAction;
    aPaneFloat: TAction;
    aPaneRight: TAction;
    aPaneBottom: TAction;
    aPaneBottomFull: TAction;
    aPaneCenterLeft: TAction;
    aPaneCenterTop: TAction;
    aPaneCenterRight: TAction;
    aPaneCenterBottom: TAction;
    aTabsTop: TAction;
    aTabsBottom: TAction;
    aTabsLeft: TAction;
    aTabsRight: TAction;
    aViewTabsLeft: TAction;
    aViewTabsRight: TAction;
    aMultiLineTabs: TAction;
    aAutoHide: TAction;
    aBarCaptions: TAction;
    aPaneClose: TAction;
    aDsnRevert: TAction;
    aDsnAddToRepository: TAction;
    ViewSwapSourceFormCommand: TAction;
    aDsnTextDFM: TAction;
    aPaneHide: TAction;
    aViewHelp: TAction;
    aMsgViewSource: TAction;
    aMsgEditSource: TAction;
    aMsgClear: TAction;
    aMsgSave: TAction;
    aMsgCloseTab: TAction;
    aMsgClearAll: TAction;
    aMsgSaveAll: TAction;
    aMsgViewEditor: TAction;
    aStackViewSource: TAction;
    aStackEditSource: TAction;
    aMhClear: TAction;
    aMhCopy: TAction;
    aMhCopyAll: TAction;
    aMhEdit: TAction;
    aLogClear: TAction;
    aLogSave: TAction;
    aLogComment: TAction;
    aLogProperties: TAction;
    FileNewCommand: TAction;
    FileSaveProjectAsCommand: TAction;
    FileUseUnitCommand: TAction;
    FilePrintCommand: TAction;
    EditAlignCommand: TAction;
    EditSizeCommand: TAction;
    EditScaleCommand: TAction;
    EditTabOrderCommand: TAction;
    EditCreationOrderCommand: TAction;
    EditFlipChildrenAllCommand: TAction;
    EditFlipChildrenSelectedCommand: TAction;
    SearchIncrementalCommand: TAction;
    SearchFindErrCommand: TAction;
    SearchSymbolCommand: TAction;
    ViewToDoListCommand: TAction;
    ViewBrowserCommand: TAction;
    ViewCodeExplorerCommand: TAction;
    ecViewExplorer: TAction;
    ViewCompListCommand: TAction;
    aViewInsight: TAction;
    aViewComponents: TAction;
    ViewWindowListCommand: TAction;
    ViewAddlMsgInfoCommand: TAction;
    DebugThreadsCommand: TAction;
    DebugModulesCommand: TAction;
    DebugCPUCommand: TAction;
    DebugFPUCommand: TAction;
    aDesktops: TAction;
    ViewSaveDesktopCommand: TAction;
    aSaveCurrentDesktop: TAction;
    ViewDeleteDesktopCommand: TAction;
    ViewRuntimeDesktopCommand: TAction;
    aResetLayout: TAction;
    ViewTypeLibraryCommand: TAction;
    ViewCustomizeCommand: TAction;
    aTbReset: TAction;
    ViewNextWindow: TAction;
    aPreviousTab: TAction;
    ProjectImportTypeLibraryCommand: TAction;
    ProjectAddRepositoryCommand: TAction;
    ProjectAddNewProjectCommand: TAction;
    ProjectAddExistingProjectCommand: TAction;
    ProjectInformationCommand: TAction;
    ProjectCompileAllCommand: TAction;
    ProjectBuildAllCommand: TAction;
    aBuildConfigManager: TAction;
    aBuildAllConfigs: TAction;
    RunAttachCommand: TAction;
    RunRegisterComCommand: TAction;
    RunUnregisterComCommand: TAction;
    RunTraceToSourceCommand: TAction;
    RunShowCSIPCommand: TAction;
    RunDetachCommand: TAction;
    RunInspectCommand: TAction;
    RunAddSourceBreakpointCommand: TAction;
    RunAddAddressBreakpointCommand: TAction;
    RunAddDataBreakpointCommand: TAction;
    RunAddModuleLoadBreakpointCommand: TAction;
    ComponentNewCommand: TAction;
    ComponentImportAXCCommand: TAction;
    ComponentInstallCompositeCommand: TAction;
    ComponentPaletteCommand: TAction;
    ToolsEditorOptionsCommand: TAction;
    ToolsDebuggerOptionsCommand: TAction;
    aFormatterOptions: TAction;
    aImportDelphiSettings: TAction;
    aFormatSource: TAction;
    aFormatProject: TAction;
    ToolsGalleryCommand: TAction;
    ToolsToolsCommand: TAction;
    HelpContentsCommand: TAction;
    HelpVclRefCommand: TAction;
    HelpDelphiToolsCommand: TAction;
    HelpWinSDKCommand: TAction;
    aStudioHelp: TAction;
    aHelpLanguage: TAction;
    aHelpCompilerMsgs: TAction;
    aHelpCompilerOpts: TAction;
    aHelpObjectRef: TAction;
    aHelpProgramming: TAction;
    aHelpDatabase: TAction;
    aHelpInternet: TAction;
    aHelpComponents: TAction;
    aHelpCOM: TAction;
    aProcess: TAction;
    AppEvents: TApplicationEvents;
    ReopenActions: TActionList;
    VerbActions: TActionList;
    WindowActions: TActionList;
    DeviceActions: TActionList;
    ToolActions: TActionList;
    WatchGroupActions: TActionList;
    InspCategoryActions: TActionList;
    HistoryActions: TActionList;
    BuildConfigActions: TActionList;
    DesktopActions: TActionList;
    WizardActions: TActionList;
    QuickFixActions: TActionList;
    QuickFixPopup: TPopupMenu;
    LensActions: TActionList;
    LensPopup: TPopupMenu;
    DiagramPopup: TPopupMenu;
    pmDiagWhyUses: TMenuItem;
    pmDiagSep1: TMenuItem;
    pmDiagClasses: TMenuItem;
    pmDiagUnits: TMenuItem;
    pmDiagForeign: TMenuItem;
    pmDiagSep2: TMenuItem;
    pmDiagExpandAll: TMenuItem;
    pmDiagCollapseAll: TMenuItem;
    pmDiagReset: TMenuItem;
    MainMenu: TMainMenu;
    FileMenu: TMenuItem;
    New1: TMenuItem;
    FileNewVCLApplicationItem: TMenuItem;
{$IFDEF RAD6}
  FileNewCppApplicationItem: TMenuItem;
{$ENDIF}
    miNewAndroidApp: TMenuItem;
    miNewProjectsSep: TMenuItem;
    FileNewVclDataModule: TMenuItem;
    FileNewVclFormItem: TMenuItem;
    FileNewVclFrameItem: TMenuItem;
    FileNewUnitItem: TMenuItem;
    N3: TMenuItem;
    FileNewItem: TMenuItem;
    FileOpenItem: TMenuItem;
    FileOpenProjectItem: TMenuItem;
    FileClosedFilesItem: TMenuItem;
    FileSaveSeparater: TMenuItem;
    FileSaveItem: TMenuItem;
    FileSaveAsItem: TMenuItem;
    FileSaveProjectAs: TMenuItem;
    FileSaveAllItem: TMenuItem;
    FileCloseItem: TMenuItem;
    FileCloseAllItem: TMenuItem;
    FileMenuSeparator: TMenuItem;
    FileUseUnitItem: TMenuItem;
    N4: TMenuItem;
    miReopenEncoding: TMenuItem;
    miConvertEncoding: TMenuItem;
    N5: TMenuItem;
    FilePrintItem: TMenuItem;
    N6: TMenuItem;
    FileExitItem: TMenuItem;
    EditMenu: TMenuItem;
    EditUndoItem: TMenuItem;
    EditRedoItem: TMenuItem;
    N7: TMenuItem;
    EditCutItem: TMenuItem;
    EditCopyItem: TMenuItem;
    EditPasteItem: TMenuItem;
    EditDeleteItem: TMenuItem;
    EditSelectAll: TMenuItem;
    N8: TMenuItem;
    miDesignerMenu: TMenuItem;
    EditAlignGridItem: TMenuItem;
    EditFrontItem: TMenuItem;
    EditBackItem: TMenuItem;
    EditAlignItem: TMenuItem;
    EditSizeItem: TMenuItem;
    EditScaleItem: TMenuItem;
    EditTabOrderItem: TMenuItem;
    EditCreationOrderItem: TMenuItem;
    EditFlipChildrenItem: TMenuItem;
    EditFlipChildrenAllItem: TMenuItem;
    EditFlipChildrenSelectedItem: TMenuItem;
    EditLockControlsItem: TMenuItem;
    miHideNonVisual: TMenuItem;
    N9: TMenuItem;
    miToggleComment: TMenuItem;
    miFormatSource: TMenuItem;
    miEditLineSep: TMenuItem;
    miLineMenu: TMenuItem;
    miDuplicateLine: TMenuItem;
    miMoveLinesUp: TMenuItem;
    miMoveLinesDown: TMenuItem;
    miJoinLines: TMenuItem;
    miLineIndentSep: TMenuItem;
    miIndent: TMenuItem;
    miUnindent: TMenuItem;
    miLineCaseSep: TMenuItem;
    miUpperCase: TMenuItem;
    miLowerCase: TMenuItem;
    miToggleCase: TMenuItem;
    miLineSortSep: TMenuItem;
    miSortLines: TMenuItem;
    miSurroundMenu: TMenuItem;
    miSurroundBegin: TMenuItem;
    miSurroundFinally: TMenuItem;
    miSurroundExcept: TMenuItem;
    miSelectionMenu: TMenuItem;
    miExpandSelection: TMenuItem;
    miShrinkSelection: TMenuItem;
    miSelectionSep: TMenuItem;
    miSelectNextOccurrence: TMenuItem;
    miSelectAllOccurrences: TMenuItem;
    miAddCaretAbove: TMenuItem;
    miAddCaretBelow: TMenuItem;
    miFoldMenu: TMenuItem;
    miFoldAll: TMenuItem;
    miUnfoldAll: TMenuItem;
    miFold: TMenuItem;
    miUnfold: TMenuItem;
    miFoldToggle: TMenuItem;
    miFoldMethods: TMenuItem;
    miFoldClasses: TMenuItem;
    miFoldSections: TMenuItem;
    miFoldUnit: TMenuItem;
    miFoldNested: TMenuItem;
    miFoldRegions: TMenuItem;
    miFoldSep: TMenuItem;
    miCodeFolding: TMenuItem;
    SearchMenu: TMenuItem;
    SearchFindItem: TMenuItem;
    SearchFileFindItem: TMenuItem;
    miReplaceInFiles: TMenuItem;
    miFindInForms: TMenuItem;
    miReplaceInForms: TMenuItem;
    miStructSearch: TMenuItem;
    miStructReplace: TMenuItem;
    N28: TMenuItem;
    N29: TMenuItem;
    N30: TMenuItem;
    SearchReplaceItem: TMenuItem;
    SearchAgainItem: TMenuItem;
    SearchIncrementalItem: TMenuItem;
    N11: TMenuItem;
    SearchGoToItem: TMenuItem;
    miGotoSymbol: TMenuItem;
    N12: TMenuItem;
    SearchFindErrItem: TMenuItem;
    SearchSymbolItem: TMenuItem;
    N13: TMenuItem;
    miFindDecl: TMenuItem;
    miPeekDecl: TMenuItem;
    miCallHierarchy: TMenuItem;
    miTypeHierarchy: TMenuItem;
    miComplete: TMenuItem;
    miTemplates: TMenuItem;
    miParams: TMenuItem;
    ViewsMenu: TMenuItem;
    ViewPrjMgrItem: TMenuItem;
    miViewPackage: TMenuItem;
    miViewResources: TMenuItem;
    miViewProjectSep: TMenuItem;
    ViewObjInspItem: TMenuItem;
    ViewObjTreeViewItem: TMenuItem;
    miViewDesignSep: TMenuItem;
    ViewToDoListItem: TMenuItem;
    ViewBrowserItem: TMenuItem;
    CodeExplorer: TMenuItem;
    miViewProjectMenu: TMenuItem;
    miViewCodeMenu: TMenuItem;
    miViewOutputMenu: TMenuItem;
    miViewOutputSep: TMenuItem;
    miViewCodeSep: TMenuItem;
    ViewCompListItem: TMenuItem;
    miViewInsight: TMenuItem;
    miViewComponents: TMenuItem;
    ViewWindowListItem: TMenuItem;
    ViewAddlMsgInfoItem: TMenuItem;
    miViewMessages: TMenuItem;
    miViewErrorList: TMenuItem;
    miViewSearchResults: TMenuItem;
    miViewMessagesSep: TMenuItem;
    ViewDebugItem: TMenuItem;
    ViewBreakpointsItem: TMenuItem;
    ViewCallStackItem: TMenuItem;
    ViewWatchesItem: TMenuItem;
    ViewLocalVariablesItem: TMenuItem;
    ViewThreadsItem: TMenuItem;
    ViewModulesItem: TMenuItem;
    ViewEventLogItem: TMenuItem;
    ViewLogcatItem: TMenuItem;
    N14: TMenuItem;
    ViewCPUItem: TMenuItem;
    ViewFPUItem: TMenuItem;
    miViewAnalysisMenu: TMenuItem;
    miViewDebugSep: TMenuItem;
    miViewExpertsSep: TMenuItem;
    ViewDesktopsMenu: TMenuItem;
    miDesktops: TMenuItem;
    miDesktopsSep: TMenuItem;
    SaveDesktop1: TMenuItem;
    DeleteDesktop: TMenuItem;
    SetDebugDesktop1: TMenuItem;
    miResetLayoutSep: TMenuItem;
    miResetLayout: TMenuItem;
    N15: TMenuItem;
    ViewToggleFormItem: TMenuItem;
    ViewUnitItem: TMenuItem;
    ViewFormItem: TMenuItem;
    ViewTypeLibraryItem: TMenuItem;
    ProjectMenu: TMenuItem;
    ProjectAddItem: TMenuItem;
    ProjectRemoveItem: TMenuItem;
    ProjectImportTypeLibraryItem: TMenuItem;
    ProjectAddRepositoryItem: TMenuItem;
    ViewPrjSourceItem: TMenuItem;
    miFormatProject: TMenuItem;
    N2: TMenuItem;
    ProjectAddNewProjectItem: TMenuItem;
    ProjectAddExistingProjectItem: TMenuItem;
    ProjectCompileSeparator: TMenuItem;
    ProjectCompileItem: TMenuItem;
    ProjectBuildItem: TMenuItem;
    ProjectSyntaxItem: TMenuItem;
    ProjectInformationItem: TMenuItem;
    N1: TMenuItem;
    ProjectCompileAllItem: TMenuItem;
    ProjectBuildAllItem: TMenuItem;
    miBuildAllConfigs: TMenuItem;
    N22: TMenuItem;
    miInstallPackage: TMenuItem;
    miUninstallPackage: TMenuItem;
    ProjectSeparator2: TMenuItem;
    miBuildConfigs: TMenuItem;
    miBuildConfigManager: TMenuItem;
    miBuildConfigSep: TMenuItem;
    ProjectOptionsItem: TMenuItem;
    RunMenu: TMenuItem;
    RunRunItem: TMenuItem;
    RunRunNoDebugItem: TMenuItem;
    miRunProfile: TMenuItem;
    RunAttachtoProcessItem: TMenuItem;
    RunParametersItem: TMenuItem;
    miRunAndroidDevice: TMenuItem;
    miRunDeviceAuto: TMenuItem;
    miRunDeviceSep: TMenuItem;
    RunRegisterComItem: TMenuItem;
    RunUnregisterComItem: TMenuItem;
    RunParametersSeparator: TMenuItem;
    RunStepOverItem: TMenuItem;
    RunTraceIntoItem: TMenuItem;
    RunTraceToSourceItem: TMenuItem;
    RunGotoCursorItem: TMenuItem;
    RunUntilReturnItem: TMenuItem;
    RunShowCSIPItem: TMenuItem;
    RunPauseItem: TMenuItem;
    miApplyCodeChanges: TMenuItem;
    miRestartRoutine: TMenuItem;
    RunResetItem: TMenuItem;
    RunDetachItem: TMenuItem;
    RunInspectSeparator: TMenuItem;
    RunInspectItem: TMenuItem;
    RunEvalModItem: TMenuItem;
    RunAddWatchItem: TMenuItem;
    RunAddBreakItem: TMenuItem;
    RunAddSourceBreakpointItem: TMenuItem;
    RunAddAddressBreakpointItem: TMenuItem;
    RunAddDataBreakpointItem: TMenuItem;
    RunAddModuleLoadBreakpointItem: TMenuItem;
    miToggleBreak: TMenuItem;
    ComponentMenu: TMenuItem;
    ComponentNewItem: TMenuItem;
    ComponentAddtoPackage: TMenuItem;
    ComponentImportAXCItem: TMenuItem;
    ComponentInstallCompositeItem: TMenuItem;
    ComponentInstallPackagesItem: TMenuItem;
    ToolsMenu: TMenuItem;
    ToolsOptionsItem: TMenuItem;
    ToolsEditorOptionsItem: TMenuItem;
    ToolsDebuggerOptionsItem: TMenuItem;
    miFormatterOptions: TMenuItem;
    ToolsGalleryItem: TMenuItem;
    miImportDelphiSettings: TMenuItem;
    N27: TMenuItem;
    ToolsToolsItem: TMenuItem;
    WindowsMenu: TMenuItem;
    ViewNextWindowItem: TMenuItem;
    miPreviousTab: TMenuItem;
    miTabsLine: TMenuItem;
    HelpMenu: TMenuItem;
    miStudioHelp: TMenuItem;
    miStudioHelpSeparator: TMenuItem;
    HelpContentsItem: TMenuItem;
    HelpDelphiToolsItem: TMenuItem;
    miHelpLanguage: TMenuItem;
    miHelpCompilerMsgs: TMenuItem;
    miHelpCompilerOpts: TMenuItem;
    miHelpRefSeparator: TMenuItem;
    HelpVclRefItem: TMenuItem;
    miHelpObjectRef: TMenuItem;
    miHelpGuides: TMenuItem;
    miHelpProgramming: TMenuItem;
    miHelpDatabase: TMenuItem;
    miHelpInternet: TMenuItem;
    miHelpComponents: TMenuItem;
    miHelpCOM: TMenuItem;
    miAndroidGuideSeparator: TMenuItem;
    miWinSDKSeparator: TMenuItem;
    HelpWinSDKItem: TMenuItem;
    miAndroidGuide: TMenuItem;
    HelpProgGuideSeparater: TMenuItem;
    HelpAboutSeparator: TMenuItem;
    HelpAboutItem: TMenuItem;
    miCheckUpdates: TMenuItem;
    miBugReport: TMenuItem;
    miBugReportSeparator: TMenuItem;
    miAboutSeparator: TMenuItem;
    miFeatures: TMenuItem;
    miReleaseNotes: TMenuItem;
    miReleaseNotesSeparator: TMenuItem;
    ClosedFilesPopup: TPopupMenu;
    ProcessMenu: TPopupMenu;
    StatusConfigMenu: TPopupMenu;
    DesktopsMenu: TPopupMenu;
    FlipChildrenPopup: TPopupMenu;
    SelectionPopup: TPopupMenu;
    selCut: TMenuItem;
    selCopy: TMenuItem;
    selSep1: TMenuItem;
    selToggleComment: TMenuItem;
    selIndent: TMenuItem;
    selUnindent: TMenuItem;
    selSep2: TMenuItem;
    selDuplicate: TMenuItem;
    selMoveUp: TMenuItem;
    selMoveDown: TMenuItem;
    selSep3: TMenuItem;
    selUpperCase: TMenuItem;
    selLowerCase: TMenuItem;
    selToggleCase: TMenuItem;
    selSortLines: TMenuItem;
    selSurround: TMenuItem;
    selSurroundBegin: TMenuItem;
    selSurroundFinally: TMenuItem;
    selSurroundExcept: TMenuItem;
    selSep4: TMenuItem;
    selFormatSource: TMenuItem;
    FlipChildrenAllItem: TMenuItem;
    FlipChildrenSelectedItem: TMenuItem;
    PaletteBarPopup: TPopupMenu;
    pbAdd: TMenuItem;
    pbFavourite: TMenuItem;
    pbSep1: TMenuItem;
    pbCategory: TMenuItem;
    pbSep2: TMenuItem;
    pbList: TMenuItem;
    pbTabs: TMenuItem;
    pbSep4: TMenuItem;
    pbHide: TMenuItem;
    pbSep3: TMenuItem;
    pbConfigure: TMenuItem;
    pbProperties: TMenuItem;
    miProcess: TMenuItem;
    ToolbarsPopup: TPopupMenu;
    miPopTbCustomize: TMenuItem;
    miPopTbSep: TMenuItem;
    miPopTbReset: TMenuItem;
    EditorLocalMenu: TPopupMenu;
    pmEdHistRoutine: TMenuItem;
    HistoryMenu: TPopupMenu;
    pmHistRestore: TMenuItem;
    pmHistRestoreChange: TMenuItem;
    pmHistGotoCode: TMenuItem;
    pmHistCopy: TMenuItem;
    pmHistLabel: TMenuItem;
    pmHistRemoveLabel: TMenuItem;
    pmHistSep1: TMenuItem;
    pmHistPrevChange: TMenuItem;
    pmHistNextChange: TMenuItem;
    pmHistSep2: TMenuItem;
    pmHistComparePrev: TMenuItem;
    pmHistSideBySide: TMenuItem;
    pmHistIgnoreBlanks: TMenuItem;
    PreviewMenu: TPopupMenu;
    pmPreviewOpenLink: TMenuItem;
    pmPreviewCopyLink: TMenuItem;
    pmPreviewSep1: TMenuItem;
    pmPreviewCopy: TMenuItem;
    pmPreviewSelectAll: TMenuItem;
    pmPreviewSep2: TMenuItem;
    pmPreviewShowCode: TMenuItem;
    HistoryTimer: TTimer;
    aAlignLeftEdges: TAction;
    aAlignHCenters: TAction;
    aAlignHWinCenter: TAction;
    aAlignHSpace: TAction;
    aAlignRightEdges: TAction;
    aAlignTops: TAction;
    aAlignVCenters: TAction;
    aAlignVWinCenter: TAction;
    aAlignVSpace: TAction;
    aAlignBottoms: TAction;
    DesignerBar: TToolBar;
    CodeBar: TToolBar;
    tbMacro: TToolButton;
    tbCodeSep: TToolButton;
    tbRefactor: TToolButton;
    MinimapBar: TToolBar;
    tbMinimap: TToolButton;
    UndoBar: TToolBar;
    tbUndo: TToolButton;
    tbRedo: TToolButton;
    MinimapPopup: TPopupMenu;
    mmShow: TMenuItem;
    mmSep1: TMenuItem;
    mmPreview: TMenuItem;
    mmEntire: TMenuItem;
    mmSep2: TMenuItem;
    mmLarge: TMenuItem;
    RefactorPopup: TPopupMenu;
    MacroPopup: TPopupMenu;
    mcRecord: TMenuItem;
    mcPlay: TMenuItem;
    mcRepeat: TMenuItem;
    mcSep: TMenuItem;
    mcLibrary: TMenuItem;
    miMacroMenu: TMenuItem;
    miViewMacros: TMenuItem;
    miViewFileExplorer: TMenuItem;
    miViewDataExplorer: TMenuItem;
    miViewQueryResults: TMenuItem;
    miViewMetrics: TMenuItem;
    miViewProfiler: TMenuItem;
    miViewLeaks: TMenuItem;
    miViewCrashReports: TMenuItem;
    miViewHeap: TMenuItem;
    miViewDiagTools: TMenuItem;
    miViewBookmarks: TMenuItem;
    miViewCallHierarchy: TMenuItem;
    miViewTypeHierarchy: TMenuItem;
    miProjectMetrics: TMenuItem;
    miUnitDependencies: TMenuItem;
    miCheckSpelling: TMenuItem;
    ThreadList: TListView;
    ModuleList: TListView;
    tbAlGrid: TToolButton;
    tbAlSep0: TToolButton;
    tbAl0: TToolButton;
    tbAl1: TToolButton;
    tbAl2: TToolButton;
    tbAl3: TToolButton;
    tbAl4: TToolButton;
    tbAlSep1: TToolButton;
    tbAl5: TToolButton;
    tbAl6: TToolButton;
    tbAl7: TToolButton;
    tbAl8: TToolButton;
    tbAl9: TToolButton;
    tbDsnSep0: TToolButton;
    tbDsnFront: TToolButton;
    tbDsnBack: TToolButton;
    tbDsnSep1: TToolButton;
    tbDsnAlign: TToolButton;
    tbDsnSize: TToolButton;
    tbDsnScale: TToolButton;
    tbDsnSep2: TToolButton;
    tbDsnTabOrder: TToolButton;
    tbDsnCreationOrder: TToolButton;
    tbDsnSep3: TToolButton;
    tbDsnFlip: TToolButton;
    tbDsnSep4: TToolButton;
    tbDsnNonVisual: TToolButton;
    tbDsnLock: TToolButton;
    tbDsnSep5: TToolButton;
    aRecordMacro: TAction;
    aPlayMacro: TAction;
    aPlayMacroRepeat: TAction;
    aViewMacros: TAction;
    aViewFileExplorer: TAction;
    aViewDataExplorer: TAction;
    aViewQueryResults: TAction;
    aSqlRunStatement: TAction;
    aSqlRunScript: TAction;
    SqlBar: TToolBar;
    cbSqlConnection: TComboBox;
    tbSqlSep: TToolButton;
    tbSqlRun: TToolButton;
    tbSqlRunScript: TToolButton;
    aViewMetrics: TAction;
    aViewProfiler: TAction;
    aViewLeaks: TAction;
    aViewCrashReports: TAction;
    aViewHeap: TAction;
    aViewDiagTools: TAction;
    aViewLogcat: TAction;
    aRunDeviceAuto: TAction;
    aViewBookmarks: TAction;
    aViewSearchResults: TAction;
    aViewCallHierarchy: TAction;
    aViewTypeHierarchy: TAction;
    aProjectMetrics: TAction;
    aCheckSpelling: TAction;
    aUnitDependencies: TAction;
    aMacroMenu: TAction;
    aRefMenu: TAction;
    aOpenFileAtCursor: TAction;
    aBrowseSymbolAtCursor: TAction;
    aTopicSearch: TAction;
    ecCompleteClass: TAction;
    aQuickFix: TAction;
    aRefRename: TAction;
    aRefDeclareVar: TAction;
    aRefDeclareField: TAction;
    aRefExtractMethod: TAction;
    aRefIntroduceVar: TAction;
    aRefInlineVar: TAction;
    aRefChangeParams: TAction;
    aRefExtractResString: TAction;
    aRefFindUnit: TAction;
    aRefSyncEdit: TAction;
    aRefRenameUnit: TAction;
    aRefExtractConst: TAction;
    aRefConvertFormat: TAction;
    aRefImplementMethods: TAction;
    aRefEncapsulateField: TAction;
    aRefCompleteCase: TAction;
    aRefRemoveWith: TAction;
    aRefConstParams: TAction;
    aRefCleanUses: TAction;
    aRefSafeDelete: TAction;
    aRefMoveToUnit: TAction;
    aRefPullUp: TAction;
    aRefPushDown: TAction;
    aViewRefactorings: TAction;
    EditAddToDoItemCommand: TAction;
    aGotoAddress: TAction;
    aViewAsForm: TAction;
    aReadOnly: TAction;
    aMessageView: TAction;
    aToggleBookmark0: TAction;
    aToggleBookmark1: TAction;
    aToggleBookmark2: TAction;
    aToggleBookmark3: TAction;
    aToggleBookmark4: TAction;
    aToggleBookmark5: TAction;
    aToggleBookmark6: TAction;
    aToggleBookmark7: TAction;
    aToggleBookmark8: TAction;
    aToggleBookmark9: TAction;
    aGotoBookmark0: TAction;
    aGotoBookmark1: TAction;
    aGotoBookmark2: TAction;
    aGotoBookmark3: TAction;
    aGotoBookmark4: TAction;
    aGotoBookmark5: TAction;
    aGotoBookmark6: TAction;
    aGotoBookmark7: TAction;
    aGotoBookmark8: TAction;
    aGotoBookmark9: TAction;
    aEdClosePage: TAction;
    aEdCut: TAction;
    aEdCopy: TAction;
    aEdPaste: TAction;
    aEdToggleBreak: TAction;
    aEdRunToCursor: TAction;
    aEdEvaluate: TAction;
    aEdInspect: TAction;
    aEdAddWatch: TAction;
    aEdViewCPU: TAction;
    aEdProperties: TAction;
    pmEdDbgToggleBreak: TMenuItem;
    pmEdDbgRunToCursor: TMenuItem;
    pmEdDbgGotoAddress: TMenuItem;
    pmEdDbgInspect: TMenuItem;
    pmEdDbgEvaluate: TMenuItem;
    pmEdDbgAddWatch: TMenuItem;
    pmEdDbgViewCPU: TMenuItem;
    pmEdDbgSep: TMenuItem;
    pmEdGoTo: TMenuItem;
    pmEdFindDecl: TMenuItem;
    pmEdPeekDecl: TMenuItem;
    pmEdCallHierarchy: TMenuItem;
    pmEdTypeHierarchy: TMenuItem;
    pmEdSep1: TMenuItem;
    ecClosePage: TMenuItem;
    ecOpenFileAtCursor: TMenuItem;
    pmEdBrowse: TMenuItem;
    pmEdTopic: TMenuItem;
    pmEdComplete: TMenuItem;
    pmEdTodo: TMenuItem;
    pmEdFormatSource: TMenuItem;
    miEditQuickFix: TMenuItem;
    miRefactorMenu: TMenuItem;
    rpRename: TMenuItem;
    rpRenameUnit: TMenuItem;
    rpSep1: TMenuItem;
    rpDeclareVar: TMenuItem;
    rpDeclareField: TMenuItem;
    rpFindUnit: TMenuItem;
    rpSep2: TMenuItem;
    rpExtractMethod: TMenuItem;
    rpIntroduceVar: TMenuItem;
    rpInlineVar: TMenuItem;
    rpExtractConst: TMenuItem;
    rpExtractResString: TMenuItem;
    rpConvertFormat: TMenuItem;
    rpChangeParams: TMenuItem;
    rpSep4: TMenuItem;
    rpImplementMethods: TMenuItem;
    rpEncapsulateField: TMenuItem;
    rpCompleteCase: TMenuItem;
    rpSep5: TMenuItem;
    rpRemoveWith: TMenuItem;
    rpConstParams: TMenuItem;
    rpCleanUses: TMenuItem;
    rpSafeDelete: TMenuItem;
    rpSep6: TMenuItem;
    rpMoveToUnit: TMenuItem;
    rpPullUp: TMenuItem;
    rpPushDown: TMenuItem;
    rpSep3: TMenuItem;
    rpSyncEdit: TMenuItem;
    miEditRefSep: TMenuItem;
    miViewRefactorings: TMenuItem;
    pmEdRefactor: TMenuItem;
    selSep5: TMenuItem;
    selExtractMethod: TMenuItem;
    selIntroduceVar: TMenuItem;
    selSyncEdit: TMenuItem;
    pmEdFold: TMenuItem;
    pmEdFoldAll: TMenuItem;
    pmEdUnfoldAll: TMenuItem;
    pmEdFoldBlock: TMenuItem;
    pmEdUnfoldBlock: TMenuItem;
    pmEdFoldToggle: TMenuItem;
    pmEdFoldMethods: TMenuItem;
    pmEdFoldClasses: TMenuItem;
    pmEdFoldSections: TMenuItem;
    pmEdFoldUnit: TMenuItem;
    pmEdFoldNested: TMenuItem;
    pmEdFoldRegions: TMenuItem;
    pmEdFoldSep: TMenuItem;
    pmEdCodeFolding: TMenuItem;
    pmEdSep2: TMenuItem;
    pmEdCut: TMenuItem;
    pmEdCopy: TMenuItem;
    pmEdPaste: TMenuItem;
    pmEdSep3: TMenuItem;
    pmEdToggleBM: TMenuItem;
    pmEdToggleBM0: TMenuItem;
    pmEdToggleBM1: TMenuItem;
    pmEdToggleBM2: TMenuItem;
    pmEdToggleBM3: TMenuItem;
    pmEdToggleBM4: TMenuItem;
    pmEdToggleBM5: TMenuItem;
    pmEdToggleBM6: TMenuItem;
    pmEdToggleBM7: TMenuItem;
    pmEdToggleBM8: TMenuItem;
    pmEdToggleBM9: TMenuItem;
    pmEdGotoBM: TMenuItem;
    pmEdGotoBM0: TMenuItem;
    pmEdGotoBM1: TMenuItem;
    pmEdGotoBM2: TMenuItem;
    pmEdGotoBM3: TMenuItem;
    pmEdGotoBM4: TMenuItem;
    pmEdGotoBM5: TMenuItem;
    pmEdGotoBM6: TMenuItem;
    pmEdGotoBM7: TMenuItem;
    pmEdGotoBM8: TMenuItem;
    pmEdGotoBM9: TMenuItem;
    pmEdSep4: TMenuItem;
    pmEdDebug: TMenuItem;
    pmEdDebugToggleBreak: TMenuItem;
    pmEdDebugRunToCursor: TMenuItem;
    pmEdDebugGotoAddress: TMenuItem;
    pmEdDebugInspect: TMenuItem;
    pmEdDebugEvaluate: TMenuItem;
    pmEdDebugAddWatch: TMenuItem;
    pmEdDebugViewCPU: TMenuItem;
    pmEdSep5: TMenuItem;
    pmEdViewAsForm: TMenuItem;
    pmEdReadOnly: TMenuItem;
    pmEdMessageView: TMenuItem;
    pmEdViewExplorer: TMenuItem;
    pmEdView: TMenuItem;
    pmEdViewViewAsForm: TMenuItem;
    pmEdViewReadOnly: TMenuItem;
    pmEdViewMessageView: TMenuItem;
    pmEdViewViewExplorer: TMenuItem;
    pmEdSep6: TMenuItem;
    pmEdProperties: TMenuItem;
    TabPopup: TPopupMenu;
    ecClosePageII: TMenuItem;
    pmTabCloseAll: TMenuItem;
    pmTabSep1: TMenuItem;
    pmTabPages: TMenuItem;
    pmTabSep2: TMenuItem;
    pmTabMultiLine: TMenuItem;
    ViewTabsPopup: TPopupMenu;
    pmViewTabsLeft: TMenuItem;
    pmViewTabsRight: TMenuItem;
    BackMenu: TPopupMenu;
    ForwardMenu: TPopupMenu;
    DesignPopup: TPopupMenu;
    pmDesignVerbSep: TMenuItem;
    pmDesignEdit: TMenuItem;
    pmDesignUndo: TMenuItem;
    pmDesignEditSep0: TMenuItem;
    pmDesignCut: TMenuItem;
    pmDesignCopy: TMenuItem;
    pmDesignPaste: TMenuItem;
    pmDesignDelete: TMenuItem;
    pmDesignEditSep1: TMenuItem;
    pmDesignSelectAll: TMenuItem;
    pmDesignControl: TMenuItem;
    pmDesignBringFront: TMenuItem;
    pmDesignSendBack: TMenuItem;
    pmDesignSelSep: TMenuItem;
    pmDesignPosition: TMenuItem;
    pmDesignAlignGrid: TMenuItem;
    pmDesignAlign: TMenuItem;
    pmDesignSize: TMenuItem;
    pmDesignScale: TMenuItem;
    pmDesignFlip: TMenuItem;
    pmDesignFlipAll: TMenuItem;
    pmDesignFlipSelected: TMenuItem;
    pmDesignTabOrder: TMenuItem;
    pmDesignCreationOrder: TMenuItem;
    pmDesignRevert: TMenuItem;
    pmDesignRepository: TMenuItem;
    pmDesignViewAsText: TMenuItem;
    pmDesignTextDFM: TMenuItem;
    MsgPopup: TPopupMenu;
    pmMsg1: TMenuItem;
    pmMsg2: TMenuItem;
    pmMsgQuickFix: TMenuItem;
    pmEdQuickFix: TMenuItem;
    pmMsg3: TMenuItem;
    pmMsg4: TMenuItem;
    pmMsg5: TMenuItem;
    pmMsg6: TMenuItem;
    pmMsg7: TMenuItem;
    pmMsg8: TMenuItem;
    pmMsg9: TMenuItem;
    pmMsg10: TMenuItem;
    pmMsg11: TMenuItem;
    StackPopup: TPopupMenu;
    pmStack1: TMenuItem;
    pmStack2: TMenuItem;
    LocalsPopup: TPopupMenu;
    pmLocals1: TMenuItem;
    MsgHintsPopup: TPopupMenu;
    pmMh1: TMenuItem;
    pmMh2: TMenuItem;
    pmMh3: TMenuItem;
    pmMh4: TMenuItem;
    { the dock's commands alone: the menu of the captions and tabs of the views without a menu of
      their own (the experts' views, the debugger's Threads ... FPU) }
    DockPopup: TPopupMenu;
    pmMsgInfo: TMenuItem;
    LogPopup: TPopupMenu;
    pmLog1: TMenuItem;
    pmLog2: TMenuItem;
    pmLog3: TMenuItem;
    pmLog4: TMenuItem;
    pmLog5: TMenuItem;
    StructTimer: TTimer;
    UnitIndexTimer: TTimer;
    TestTimer: TTimer;
    aViewTestExplorer: TAction;
    aRunTests: TAction;
    aDebugTests: TAction;
    aRunTestsCoverage: TAction;
    aRunTest: TAction;
    aDebugTest: TAction;
    aCoverTest: TAction;
    miViewTestExplorer: TMenuItem;
    miRunTests: TMenuItem;
    miDebugTests: TMenuItem;
    miRunTestsCoverage: TMenuItem;
    miRunTestsSep: TMenuItem;
    pmEdRunTest: TMenuItem;
    pmEdDebugTest: TMenuItem;
    pmEdCoverTest: TMenuItem;
    pmEdTestSep: TMenuItem;
    TestMarkPopup: TPopupMenu;
    pmTmRun: TMenuItem;
    pmTmDebug: TMenuItem;
    pmTmCover: TMenuItem;
    N17: TMenuItem;
    N16: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure UnitIndexTimerTick(Sender: TObject);
    procedure TestTimerTick(Sender: TObject);
    { Run | Run Tests, Debug Tests, Run Tests with Coverage; the code editor's Run Test, Debug Test, Run Test with
      Coverage; View | Project Windows | Test Explorer }
    procedure ActTests(Sender: TObject);
    procedure TabsChange(Sender: TObject);
    procedure TabsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure TabsClose(Sender: TObject; Index: Integer);
    procedure TabsMove(Sender: TObject; FromIndex, ToIndex: Integer);
    procedure ProjViewOpen(Sender: TObject; Node: TTreeNode);
    procedure PkgTreeMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure MessagesDblClick(Sender: TObject);
    procedure MessagesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ErrorListDblClick(Sender: TObject);
    procedure StatusBarMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure StatusConfigMenuPopup(Sender: TObject);
    procedure StatusBarDrawPanel(StatusBar: TStatusBar; Panel: TStatusPanel; const Rect: TRect);
    procedure ViewDblClick(Sender: TObject);
    procedure PaneMenuPopup(Sender: TObject);
    procedure ActPane(Sender: TObject);
    procedure ActViewTabs(Sender: TObject);
    procedure ActMultiLineTabs(Sender: TObject);
    procedure ActBarCaptions(Sender: TObject);
    procedure ActViewMenu(Sender: TObject);
    procedure ActTwin(Sender: TObject);
    procedure ActEditorMenu(Sender: TObject);
    procedure ActQuickFix(Sender: TObject);
    procedure ActRefactor(Sender: TObject);
    procedure ActBookmark(Sender: TObject);
    procedure ActAlign(Sender: TObject);
    procedure ActFormText(Sender: TObject);
    procedure StructTimerTick(Sender: TObject);
    { the actions }
    procedure ActNewApp(Sender: TObject);
{$IFDEF RAD6}
    procedure ActNewCppApp(Sender: TObject);
    { the New Items C++Builder page's console application and DLL }
    procedure ActNewCppConsole(Sender: TObject);
    procedure ActNewCppDll(Sender: TObject);
    { the File | New item of the C++Builder application: made here, so that the
      Delphi 6 build's .dfm stays as it is }
    procedure AddCppNewItem;
{$ENDIF}
    procedure ActNewConsole(Sender: TObject);
    procedure ActNewAndroidApp(Sender: TObject);
    procedure ActNewPackage(Sender: TObject);
    procedure ActNewUnit(Sender: TObject);
    procedure ActNewForm(Sender: TObject);
{$IFDEF RAD6}
    { File | New | Form in a C++Builder project: the unit's .h/.cpp/.dfm and the
      .bpr's entry }
    procedure NewCppForm(Sender: TObject);
{$ENDIF}
    procedure ActOpen(Sender: TObject);
    procedure ActOpenProject(Sender: TObject);
    procedure ActSave(Sender: TObject);
    procedure ActSaveAs(Sender: TObject);
    procedure ActSaveAll(Sender: TObject);
    procedure ActClose(Sender: TObject);
    procedure ActCloseAll(Sender: TObject);
    procedure ActExit(Sender: TObject);
    procedure ActEdit(Sender: TObject);
    procedure ActEditor(Sender: TObject);
    procedure ActEditorSwitch(Sender: TObject);
    procedure ActInlineSuggest(Sender: TObject);
    procedure StickyJumped(Sender: TObject);
    procedure ActMinimap(Sender: TObject);
    procedure ActMinimapMenu(Sender: TObject);
    procedure ActMacroMenu(Sender: TObject);
    procedure ActZoom(Sender: TObject);
    procedure ActDesign(Sender: TObject);
    { the palette bar's menu: Add to Form, the favourites, its categories, Hide Palette Bar, Properties }
    procedure ActPaletteBar(Sender: TObject);
    procedure PaletteBarPopupPopup(Sender: TObject);
    procedure ActSearch(Sender: TObject);
    procedure ActView(Sender: TObject);
    procedure ActRunDevice(Sender: TObject);
    { a .sql page's Run Statement and Run Script; its connection chosen on the SQL bar }
    procedure ActSql(Sender: TObject);
    procedure SqlConnectionChange(Sender: TObject);
    procedure ActHistory(Sender: TObject);
    procedure HistoryMenuPopup(Sender: TObject);
    procedure ActPreview(Sender: TObject);
    procedure PreviewMenuPopup(Sender: TObject);
    procedure DiagramPopupPopup(Sender: TObject);
    procedure HistoryTimerTick(Sender: TObject);
    procedure ActProject(Sender: TObject);
    procedure ActResources(Sender: TObject);
    procedure ActRun(Sender: TObject);
    procedure ActDebugInsp(Sender: TObject);
    { the CPU view's menu: Copy, Copy Lines, Copy All (the clipboard), Open in Editor, Go to Address }
    procedure ActCpu(Sender: TObject);
    procedure ActRevert(Sender: TObject);
    procedure ActInspView(Sender: TObject);
    procedure ActRepository(Sender: TObject);
    procedure ActGroup(Sender: TObject);
    { the open page of the file of the Project Manager's chosen unit or resource script node; nil: none }
    function ProjUnitPage: TEditorPage;
    { P can be installed now: a design package (TSdProject.IsDesignPackage), no compile running, nothing debugged -
      the Project menu's, the Project Manager's and the package editors' Install }
    function CanInstallPackage(P: TSdProject): Boolean;
    procedure ActMsgHints(Sender: TObject);
    procedure ActBrowser(Sender: TObject);
    procedure ActCallHierarchy(Sender: TObject);
    procedure ActTypeHierarchy(Sender: TObject);
    procedure ActPeekDecl(Sender: TObject);
    procedure ActImport(Sender: TObject);
    procedure ActTypeLib(Sender: TObject);
    procedure ActTools(Sender: TObject);
    procedure ActFormat(Sender: TObject);
    procedure ActEncoding(Sender: TObject);
    procedure ActFile(Sender: TObject);
    procedure ActToolbar(Sender: TObject);
    procedure ActHelp(Sender: TObject);
    procedure ProcessMenuPopup(Sender: TObject);
    procedure DesktopsMenuPopup(Sender: TObject);
    procedure ToolbarsPopupPopup(Sender: TObject);
    procedure TabPopupPopup(Sender: TObject);
    procedure ActBrowse(Sender: TObject);
    procedure BrowseMenuPopup(Sender: TObject);
    procedure EditorLocalMenuPopup(Sender: TObject);
    procedure FormShortCut(var Msg: TWMKey; var Handled: Boolean);
    procedure AppIdle(Sender: TObject; var Done: Boolean);
    procedure AppActivate(Sender: TObject);
    procedure AppHint(Sender: TObject);
    procedure AppShowHint(var HintStr: string; var CanShow: Boolean; var HintInfo: THintInfo);
    procedure AppMessage(var Msg: tagMSG; var Handled: Boolean);
    procedure AppException(Sender: TObject; E: Exception);
    procedure DesignPopupPopup(Sender: TObject);
  private
    FServices: TMainServices;
    FOtaHost: TSdOtaHost; // what the Open Tools API asks of the IDE (TOtaMainHost)
    FMsgView: TSdMessageView; // Messages: Build (MessageList) and the experts' message groups
    FErrorListPage: TEditorPage; // the page whose errors ErrorList lists (compared, never used: it may be gone)
    FErrorListStamp: Integer; // ... their ErrorsStamp
    FErrorListHad: Boolean; // ... the page shown had errors: the Error List came to the front then

    FVerbDesigner: TFormDesigner;    // the designer a right click opens DesignPopup for (DesignPopupPopup)
    { what is not in the .dfm: the controls of D6 Studio's own }
    FPalette: TSdPaletteEngine;      // the palette's categories, favourites, usage, adding, drag and tool (SdPaletteEngine)
    FCompBar: TSdComponentBar;       // the Components view (it replaced the component palette)
    FPaletteBar: TSdPaletteBar;      // the design view's palette bar, lent to the page shown (SdPaletteBar)
    FIdePalette: TSdIdePalette;      // Delphi's palette for experts: hidden (SdOtaPalette)
    FExpertViews: TSdExpertViews;    // the experts' dockable windows as views (SdOtaViews)
    FExpertsLoaded: Boolean;         // the experts of the start have loaded (ExpertsLoaded)
    FCompPanel: TSdDockPanel;
    FPlacedName: string; // the component PlaceComponent added last, by name, and its designer's root
    FPlacedRoot: TComponent; // (compared only, never used: the form may be closed)
    FCodeExp: TCodeExplorerView;
    FObjTree: TObjTreeView;
    FObjTreeDirty: Boolean; // its designer's components changed since it was made: made again at StructTimer
    FObjTreeTexts: Boolean; // ... its form changed otherwise: the nodes' texts again (SyncTexts)
    FNavBar: TNavigationBar; // the code's Class / Methods boxes: on the shown page's bar (SdNavBar)
    FEncodingWidth: Integer; // the status bar's encoding panel as the form file has it (0: not taken yet)
    FProjView: TProjectManagerView;
    FInspector: TObjectInspector;
    FDesignWindows: TDesignWindows; // the floating design-time windows of the packages
    FPages: TList; // the files' pages (TEditorPage): those with a tab in the order of their tabs, then FBehind's
    FDocs: TList; // every page of the file area in its tabs' order: the files' and the resources' (TSdResPage)
    FBehind: TList; // the files' pages without a tab (OpenFileBehind), in the order they were opened
    FDesignWinHost: ISdDesignHost;
    FProject: TSdProject; // the active project: one of FGroup's (the group owns it)
    FMatchEdit: TSciEdit; // Find / Replace in Files: the search's own text, shown in no window
    FLensCache: TLensCache; // Code Lens: the counts of the project's units (SdCodeLens) ...
    FUnitIndex: TUnitIndex; // ... completion's names of the units on the paths (SdUnitIndex): FCIProject's
    FCIStates: TStringList; // ... both by project, the one in use first (UseCIState; Objects: TCIProjectState)
    FLensPlaces: TList; // ... the places LensPopup offers (TCIPlace)
    FLensFile: string; // ... and the routine whose lens it is (its file, its name's offset; -1: none)
    FLensRoutine: Integer;
    FQuickFixes: TList; // Quick Fix: the fixes of the menu last filled (TQuickFix) ...
    FQuickFixPage: TEditorPage; // ... of an error of this page ...
    FQuickFixError: TCIError; // ... this one
    FQuickFixGo: Boolean; // the caret goes to the error before a fix (the Error List's menu)
    FInspSpellRow: Integer; // the Object Inspector's Spelling menu: the row its fixes are for ...
    FInspSpellValue: string; // ... and its value then (IDE text)
    FGroup: TSdProjectGroup; // the project group: its projects loaded, FProject the active one; the packages beside it
    FNewProjectMode: TOpenMode; // Add New Project: the project New Items makes joins the group
    FDebugProject: TSdProject; // the project whose program the debug session runs (nil: none, an attach)
    FDeployProject: TSdProject; // an Android Run's project while it compiles: DeployToDevice follows the compile ...
    FDeployDebug: Boolean;      // ... the program waits for the debugger
    FCIProject: TSdProject; // the project code insight is configured for (the page shown's)
    FPaletteAndroid: Boolean; // the palette offers the Android runtime's components only (UpdatePaletteFilter)
    FBuildHost: TSdBuildHost; // what the compiles take from the IDE: its pages, forms, unsaved resources
    FBuilder: TSdBuilder; // the compiles (SdBuildRun): FCompiler, FScratch and FUnitCache are its
    FCompiler: TSdCompiler;
    FCompileBatch: Integer; // the batches of compiles under way (BeginCompileBatch); > 0: in one
    FCompileNoWait: Boolean; // an expert's BuildProject with Wait False: the Compiling dialog closes by itself
    FScratch: TSdScratchBuild; // the copies a compile gives the compiler: unsaved, converted
    FUnitCache: TSdCompileCache; // what the compiles learnt of the source files, while they do not change
    FRunHidden, FRunMinimized: Boolean; // Minimize on run: the session ran / it minimized the IDE
    FLockedPages: TList; // the pages Mark buffers read-only on run locked
    FSearchView: TSearchResultsView; // Search Results (SdSearchResults)
    FBreakView: TBreakpointsView; // Breakpoints (SdBreakpointsView)
    FTodoView: TTodoListView; // the To-Do List (SdTodoView) ...
    FTodoHost: TTodoHost; // ... and what it asks of the IDE (TTodoMainHost)
    FTodoLock: Integer; // > 0: the view is in a call to an expert, a dialog has an item: no refresh now
    FTodoPending: Boolean; // ... a refresh was asked for meanwhile
    FTodoPendingFull: Boolean; // ... with the files read again
    FTodoPosted: Boolean; // WM_SDTODOREFRESH is on its way
    FTodoShown: Boolean; // the To-Do List view was shown: the experts' items are collected from then on
    FTodoEdits, FTodoEditsSeen: Integer; // the pages' text changes; ... when the list was made
    FTodoProject: string; // the active project at the last change (IOTAToDoManager.ProjectChanged's, not called)
    FTodoProjectPosted: Boolean; // WM_SDTODOPROJECT is on its way
    FRunLocked: Boolean; // ... while the session lasts: a page opened then is locked too
    FDesktops: TSdDesktops; // the desktops, the debug desktop, the title bar's box (SdDesktops)
    FCodeInsight: TCodeInsight;
    FDebug: TDebugController;
    FFind: TFindOptionsRec;
    FFindFiles: TFindInFilesRec;
    FExpPage: TEditorPage; // the page whose unit the Code Explorer shows (nil: none)
    FExpVersion: Integer; // ... the TextVersion of the text it shows (-1: none)
    FExpFilled: Boolean; // it shows a Pascal unit: the next one keeps its nodes' state
    FClosing: Boolean;
    FSetup: Boolean;            // FormCreate ran to its end: the DFM was read and everything is there
  FRestart: Boolean;          // closing to start again (a new UI font): D6Studio.dpr starts the EXE
    FUpdater: TSdUpdater;       // the check for updates, a newer release's dialog and setup (SdUpdater)
    FResRecreated: TStringList; // the .res files written at the open of their projects, still to be told of (WMResRecreated)
    FFormZooms: TStringList; // the forms' zooms, 'file|zoom,x,y' (TEditorPage.DesignZoomText): KeepFormZoom, AdoptPage, the desktop
    FClosingAll: Boolean; // every page closes (project closed): none is activated on the way
    FCheckingFiles: Boolean; // AppActivate asks about files changed on the disk (its boxes activate again)
    FErrorPage: TEditorPage;
    FExecPage: TEditorPage; // the page with the execution point's markers (nil: none)
    { the values of a stop at the lines' ends (Debugger Options | Show values inline): the page, the place of the frame
      shown (its 1-based line), the stop they were read at; the values of the stops before it and of it, by routine
      and expression (what tells a changed one) }
    FValuesPage: TEditorPage;
    FValuesFile: string;
    FValuesLine: Integer;
    FValuesStop: Integer;
    FValuesBefore, FValuesNow: TStringList;
    FErrorText: string;
    FInPageChanged: Boolean;
    FInheritRenames: TStringList; // renames the forms built from a form or frame follow: 'class|old|new' (WMInheritRename)
    FFormMap: TStringList; // the group's forms on the disk: their classes, Objects TFormMapEntry (ValidFormMap) ...
    FFormMapStale: Boolean; // ... made again at the next look (a save, the projects changed) ...
    FFormMapTick: Cardinal; // ... or after a while
    FDock: TSdDock; // the docked tool views (SdDock)
    FCustomize: TCustomizeDlg; // the Customize dialog while it is open
    FCpuView: TSdCpuView; // View | Debug Windows | CPU (SdCpuView)
    FCpuStepping: Boolean; // the last run command came from the CPU view's disassembly
    FMachinePanels: array[0 .. 4] of TSdDockPanel; // Thread Status, Modules, CPU, FPU, Debug Inspector
    FDebugInsp: TSdInspectorView; // Run | Inspect (SdDebugInspector)
    FWatchView: TSdWatchView; // the Watch List: WatchTree, its columns and groups (SdWatchViewFrame)
    FTodo: TSdTodoList; // the To-Do List's items, sort and filters (SdTodo)
    FLastTodo: TTodoValues; // the values of Add To-Do Item's last OK (the List's Add offers them)
    FTestHint: string; // test command todohint
    FTestTip: THintWindow; // test command tooltip: a tool button's hint, shown as the VCL shows it
    FTestTipText: string; // ... its text
    FMsgHints: TSdMessageHints; // View | Additional Message Info (SdMsgInfo)
    FBrowser: TSdBrowser; // View | Browser (SdBrowserFrame)
    FBrowserPanel: TSdDockPanel;
    FCallView: TSdCallHierarchy; // Search | Call Hierarchy (SdCallHierarchyFrame)
    FCallPanel: TSdDockPanel;
    FTypeView: TSdTypeHierarchy; // Search | Type Hierarchy (SdTypeHierarchyFrame)
    FTypePanel: TSdDockPanel;
    { the override markers' model of the project group's units (SdTypeHierarchy; nil: none): the declarations of the
      texts it was made of (PagesDeclGen), its files; the type of the method whose marker's menu is shown (its file,
      its class) }
    FTypeModel: TCIBrowseModel;
    FTypeModelGen: Integer;
    FTypeModelFiles: string;
    FOverrideFile, FOverrideClass: string;
    { the Diagram tab's Units mode: the uses graph of a project (SdUnitGraph; nil: none) - the texts it was brought up
      to date with (PagesTextGen), its project's files, the files of the pages open then -; Delphi's units shown in it
      ([Layout] DiagramDelphiUnits) }
    FUnitGraph: TUnitGraph;
    FUnitGraphGen: Integer;
    FUnitGraphKey: string;
    FUnitGraphPages: TStringList;
    FDiagramForeign: Boolean;
    FRefs: TSdRefactorTools; // the refactorings, the Refactorings view (SdRefactorTools)
    FForms: TSdFormTools; // Search | Find in Forms and Replace in Forms (SdFormTools)
    FStruct: TSdStructTools; // Search | Structural Search and Replace, the saved patterns (SdStructTools)
    FMacros: TSdMacroLibrary; // the keystroke macros kept (SdMacros), [Macros] of the settings
    FMacroView: TMacrosView; // ... the Macro Library view (SdMacrosView)
    FMacroPanel: TSdDockPanel; // ... its view of the dock
    FFileExp: TFileExplorerView; // View | Project Windows | File Explorer (SdFileExplorer) ...
    FFileExpHost: TFileExplorerHost; // ... what it asks of the IDE
    FFileExpPanel: TSdDockPanel; // ... its view of the dock
    FData: TSdDataTools; // the Data Explorer, the .sql pages' SQL, Query Results (SdDataTools)
    FMetricsView: TMetricsView; // Project | Metrics: the results (SdMetricsView)
    FMetricsPanel: TSdDockPanel; // ... its view of the dock
    FBuildConfigFile: string; // the project whose configurations the Project Manager's Build Configuration lists
    FBookmarkView: TBookmarksView; // View | Code Windows | Bookmarks: the open files' bookmarks (SdBookmarksView)
    FBookmarkPanel: TSdDockPanel; // ... its view of the dock
    FBookmarkHost: TBookmarkHost; // ... what it asks of the IDE
    FLogcatView: TLogcatView;     // View | Debug Windows | Logcat: the Android device's log (SdLogcatView)
    FLogcatPanel: TSdDockPanel;   // ... its view of the dock
    FLogcatHost: TLogcatHost;     // ... what it asks of the IDE
    FDevices: TStringList;        // Run | Android Device's devices: serial=description, as the menu lists them
    FMetricsCancel: Boolean; // ... Esc pressed while they are computed
    FRun: TSdRunTools; // the program the IDE runs: profiler, Diagnostic Tools, leaks (SdRunTools)
    FTests: TSdTestExplorer; // the Test Explorer: its tests, runs, marks and commands (SdTestExplorer)
    FEnc: TSdEncTools; // Edit and Continue: Run | Apply Code Changes (SdEncTools)
    FReload: TSdFormReload; // Run | Apply Form Changes of an Android program (SdFormReload)
    FBrowserFresh: Boolean; // just built (Browse Symbol): showing it builds nothing
    FBrowserStale: Boolean; // a unit of the active project was saved since the Browser was built
    FBrowserPosted: Boolean; // WM_SDBROWSERREBUILD is on its way
    FTypeLibView: TSdTypeLibView; // View | Type Library (SdTypeLibViewFrame)
    FTypeLibPanel: TSdDockPanel;
    FPkgs: TSdPackageTools; // the package editors, installing packages (SdPackageTools)
    FMinimapShown: Integer; // Editor Options' Minimap before Show Minimap hid it (MinimapNone: none yet)
    FRes: TSdResTools; // View | Project Windows | Resources and the resources' pages (SdResTools)
    FResWritten: Boolean; // an expert wrote the view's .res: filled again at the next idle
    { an expert changed the editor options / the active project's options: written and applied at
      the next idle (FlushOtaOptions) }
    FOtaEditorOptions, FOtaProjectOptions, FOtaEnvOptions: Boolean;
    FMsgHintsPanel: TSdDockPanel;
    FSourceCache: TStringList; // the lines of the file the CPU view read last
    FSourceCacheName: string;
    FSourceCacheStamp: TSdFileStamp; // ... and that file's stamp then (a changed file is read again)
    FDefaultButtons: string; // the tool bar's buttons as the .dfm has them (Reset)
    FBarTooltips, FBarShortcuts: Boolean; // Customize | Options
    FPageTabs: TSdFileTabs; // the file tabs (SdTabStrip): tab I is FDocs[I]
    FTabRow: TSdDockHost; // the row above the pages: the file tabs, HistoryBar
    FViewTabsRight: Boolean; // the tabs of the pages' views at the right of their strip ([Layout] ViewTabsRight)
    FEditWindow: TSciWindow; // the window of the files' text, over the page shown (SciFileWindow)
    FHistory: TSdNavHistory; // Back / Forward (SdNavHistory)
    FNavPage: TEditorPage; // the page shown last: a jump starts at its caret
    FNavFrom: TSdNavPlace; // where the jump under way started ...
    FNavPending: Boolean; // ... recorded when it is over (WM_SDNAVRECORD)
    FNavLock: Integer; // > 0: what is shown now is no jump (Back itself, a desktop, the debugger)
    FLeftArea, FRightArea, FBottomArea: TSdDockArea;
    FBottomFullArea: TSdDockArea; // along the window's bottom edge, under the left and right areas
    FRightFullArea: TSdDockArea; // along the window's right edge, beside the right area (Diagnostic Tools)
    FCenterAreas: array[TSdDockEdge] of TSdDockArea; // inside the editor area, under the file tabs
    FProjPanel, FCodeExpPanel, FObjTreePanel, FInspPanel: TSdDockPanel;
    FStructPage: TEditorPage; // the page and view (1 code, 2 design) the Object TreeView / Code Explorer tab followed last
    FStructKind: Integer;
    FBottomPanels: array[0 .. 8] of TSdDockPanel; // Messages .. Error List, indexed BT_MESSAGES .. BT_ERRORS
    FMenuPanel: TSdDockPanel; // the panel whose caption or tab menu is open
    FMenuGroup: Boolean; // ... opened on the caption: its whole group
    FMenuBar: TToolBar; // ... opened on a view's tool bar (Show Captions): that bar, else nil
    FTwins: array of TTwinActions; // the menus' actions with Delphi's names there, and their commands
    FFlickerDone: Boolean; // UIReduceFlicker ran again on the first idle (for what was made since FormCreate)
    FReopenBatch: Boolean; // files open in a batch (LoadDesktop): the Reopen menus are made once, after it
    FReopenStale: Boolean; // ... and a file was added to the recent files meanwhile
    FUnreadable: string; // the last file an open found missing or could not read (Reopen drops it from the list)
    FStartMaximized: Boolean; // [Layout] Maximized, read by LoadState, given to the window by ApplyStartState
    FFilledMenus: TList; // the submenus filled by their OnClick when their menu opened (FillSubmenus)
    FFindLo, FFindHi: Integer; // Find / Replace with Selected text: the range taken from the selection
    FFindRangeEd: TSciEdit; // ... in this editor (nil: no range)
    FFindSkip: Integer; // where the last empty match (^, x*) was: the next search passes it
    FFindSkipEd: TSciEdit; // ... in this editor (nil: none)
    FBookmarkActions: array[0 .. 9, Boolean] of TAction; // aToggleBookmarkN (False), aGotoBookmarkN (True)
    FTestItem: TMenuItem; // test mode: the menu item a "menu" command clicks
    FTestResult: Integer; // test mode: 1 done, 3 no such menu item (panel, area), 4 item disabled
    procedure CreatePanes;
    function CenterPaneAction(Edge: TSdDockEdge): TAction;
    function ViewBarCaptions(Bar: TToolBar; Default: Boolean): Boolean;
    procedure DisableUnbuilt;
    function WithoutDesktopsButton(const Buttons: string): string;
    procedure LoadBands;
    function FillMainBar: Boolean;
    procedure FreezeToolRow(Freeze: Boolean);
    function ToolbarAction(const Name: string): TAction;
    function AvailableButtons(const Buttons: string; out Missing: Boolean): string;
    function NewToolButton(Bar: TToolBar; const Item: string; X: Integer): TToolButton;
    procedure FillToolbar(Bar: TToolBar; const Buttons: string);
    function ToolbarButtons(Bar: TToolBar): TList;
    function ToolbarButtonsText(Bar: TToolBar): string;
    procedure StoreToolbarButtons(Bar: TToolBar);
    function BarAt(const ScreenPt: TPoint; out Index: Integer): TToolBar;
    procedure ApplyBarHints;
    procedure ShowCustomize;
    procedure CustomizeDrop(Sender: TObject; Action: TBasicAction; Source: TToolButton;
      const ScreenPt: TPoint; Drop: Boolean; var Accept: Boolean);
    procedure ResetToolbar;
    procedure CustomizeOptions(Sender: TObject);
    procedure CustomizeClosed(Sender: TObject);
    function AskNewProject(const Kind, Ext: string; var FileName, ProjName: string): Boolean;
    function AskSaveName(const Title, Filter, DefaultExt: string; var FileName: string): Boolean;
    function AskProjectFile(Groups: Boolean; out FileName: string): Boolean;
    procedure NewApplication(const FileName: string; Platform: TSdPlatform = spWin32);
{$IFDEF RAD6}
    { File | New | C++Builder Application: the .bpr, WinMain and one form unit }
    procedure NewCppApplication(const FileName: string);
    { File | New | C++ Android Application: the .bpr, its C++ form program and the blank form (Target platform Android) }
    function NewCppAndroidProject(const BprFileName: string; out Err: string): Boolean;
{$ENDIF}
    procedure NewProjectOfKind(Kind: TNewProjectKind);
    procedure InstallComponent(const UnitFile: string = '');
    procedure RemoveProjectUnit(U: TProjectUnit);
    procedure WMCloseBeside(var Message: TMessage); message WM_SDCLOSEBESIDE;
    procedure WMSwapForm(var Message: TMessage); message WM_SDSWAPFORM;
    procedure RebuildBrowser;
    procedure BrowserFileSaved(const FileName: string);
    procedure WMBrowserRebuild(var Message: TMessage); message WM_SDBROWSERREBUILD;
    procedure WMShowUpdate(var Message: TMessage); message WM_SDSHOWUPDATE;
    procedure WMResRecreated(var Message: TMessage); message WM_SDRESRECREATED;
    function GetUpdateSetup: string;
    function ActiveResPage: TSdResPage;
    procedure ImportTypeLibrary(ActiveX: Boolean);
    function WriteTypeLibUnits(TL: ITypeLib; const Options: TTLBOptions; const UnitDir: string): string;
    function OpenTypeLibrary(const FileName: string): Boolean;
    { a menu list that comes from data made to show Items, its actions and items kept where they are the
      same: the items of List's actions from Base on in each of Menus (the same entries in each) }
    procedure SyncDataItems(const Menus: array of TMenuItem; Base: Integer; List: TActionList; const Items: TDataItems);
    { Menu's items of List's actions out, with their actions (another menu shares the list) }
    procedure ClearDataItems(Menu: TMenuItem; List: TActionList);
    { File | Close All (an expert's too): the project with its group, else every page }
    function CloseAllFiles: Boolean;
    { P under FileName, saved (Write) or not: its tab follows, and the project's uses clause when P
      is a unit of it }
    function RenamePage(P: TEditorPage; const FileName: string; Write: Boolean): Boolean;
    { P under another name, nothing written (Delphi 6's IOTAModule.FileName of a project) }
    function RenameProjectOnly(P: TSdProject; const AName: string): Boolean;
    { a project of the group or beside it has a new name: the To-Do List's caption, the window's, the
      Project Manager and code insight follow }
    procedure ProjectNameShown(P: TSdProject);
    { P's source as it is to be under NewName: the program's name, its units' and resource
      scripts' paths from the new folder, in the source's encoding E; False when that encoding
      cannot name one of them }
    function ProjectSourceFor(P: TSdProject; const NewName: string; out Src: string; out E: TSdEncoding): Boolean;
    { File | Save As: P under a name the user gives (RenamePage) }
    function SaveDocAs(P: TEditorPage): Boolean;
    { before the debugger runs or attaches: the breakpoints of the open pages into the engine, the
      folders of the sources into Dirs, the event log shown }
    procedure ModuleFolders(Dirs: TStrings);
    function DeployToRemote(const Exe, RemoteExe: string): Boolean;
    procedure AttachTo(Pid: Cardinal; const Machine: string = '');
    function StartArrangement: string;
    procedure ClearSearchResults;
    procedure InitialFindText(var FindText: string);
    procedure LockForRun(P: TEditorPage);
    function RevertableRow(R: Integer): Boolean;
    procedure AddFormUnit(Src: string; const UnitName, RootName, Code, Dfm, Comment: string;
      CanCreate: Boolean);
    procedure FlushOtaOptions;
    function StepMessage(Delta: Integer): Boolean;
    procedure ReloadPage(P: TEditorPage);
    { the text of Page is its file's (saved, read again): a project source's units follow }
    procedure ProjectTextChanged(Page: TEditorPage);
    { a unit (a .pas) into the active project: the .dpr's uses clause (a form's comment), or the
      package's contains clause; False: no project, or the package refused it }
    function ProjectAddUnit(const FileName: string): Boolean;
    { a resource script (a .rc) into P: its $R with the .res of the same name beside it (Delphi$16's Add to Project of a .rc); one that is there already is True and changes nothing }
    function ProjectAddResScriptTo(P: TSdProject; const FileName: string): Boolean;
    { a unit or a resource script (by its extension) into the active project: Project | Add to
      Project's, the File Explorer's, a file dropped on the Project Manager }
    procedure AddFileToProject(const FileName: string);
    { files dropped on the Project Manager: units and resource scripts into the active project, any
      other file opened }
    procedure ProjFilesDropped(Control: TControl; Files: TStrings);
    { the File Explorer's questions about a file: of the group, open, changed }
    function FileExpState(const FileName: string): TFxFileStates;
    procedure FileExpRenamed(const OldName, NewName: string; Folder: Boolean);
    procedure FitStatusPanel(Index, MinWidth: Integer);
    procedure UpdateStatusConfig;
    procedure UpdateInlineStatus;
    procedure SetStatusPanel(Index: Integer; const S: string);
    procedure UpdateErrorInsight;
    procedure FillErrorList;
    procedure UpdateCaption;
    procedure UpdateReopenMenu;
    procedure ReopenExecute(Sender: TObject);
    procedure ClearRecentExecute(Sender: TObject);
    { the main menu: the lists that come from data are made again when their menu opens }
    procedure WMInitMenuPopup(var Message: TWMInitMenuPopup); message WM_INITMENUPOPUP;
    procedure WMExitMenuLoop(var Message: TMessage); message WM_EXITMENULOOP;
    procedure FillSubmenus(Item: TMenuItem);
    procedure WMEndSession(var Message: TWMEndSession); message WM_ENDSESSION;
    procedure WMShowWindow(var Message: TWMShowWindow); message WM_SHOWWINDOW;
    procedure UpdatePageItems(Menu: TMenuItem; Sorted: Boolean);
    { Run | Android Device: the devices adb reaches, the one chosen checked }
    procedure UpdateDeviceItems;
    procedure FillDataMenu(Item: TMenuItem);
    procedure ActiveControlChange(Sender: TObject);
    procedure DockFocusChanged(Sender: TObject);
    procedure AddTwins(const Pairs: array of TAction);
    function TwinCommand(A: TObject): TAction;
    procedure ApplyCompBarOptions;
    function SourceLineText(const FileName: string; Line: Integer): string;
    procedure CpuGotoAddress(Sender: TObject);
    function ParseAddress(const Text: string; out Addr: Int64): Boolean;
    function CpuBreakpointAt(Addr: Int64): Integer;
    function CursorExpression(P: TEditorPage): string;
    procedure InspectExpression(const Expr: string);
    procedure DebugInspDescend(Sender: TObject);
    procedure BrowserFiles(Sender: TObject; Files: TStrings);
    procedure ShowQuickFixMenu(P: TEditorPage; const ScreenPt: TPoint);
    function LensStamp(const FileName: string): string;
    procedure ShowLensPlaces(Places: TList; const ScreenPt: TPoint; const FileName: string; Routine: Integer);
    procedure ShowPlaceMenu(Places: TList; const ScreenPt: TPoint; Lead: TAction; LeadExecute: TNotifyEvent;
      Captions: TStrings; const Empty: string);
    function ProjectOfFile(const FileName: string): TSdProject;
    function UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph;
    procedure ShowUnitDependencies;
    procedure DiagramWhyUses;
    procedure ShowOverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
    procedure OverrideHierarchyExecute(Sender: TObject);
    procedure ShowTypeHierarchy(const FileName, Source: string; Pos: Integer);
    procedure LensPlaceExecute(Sender: TObject);
    procedure LensHierarchyExecute(Sender: TObject);
    procedure ShowCallHierarchy(const FileName, Source: string; Pos: Integer);
    procedure CallHierarchyFiles(Sender: TObject; Files: TStrings);
    procedure QuickFixFill(Menu: TMenuItem; P: TEditorPage; const E: TCIError; GoToError: Boolean);
    procedure QuickFixExecute(Sender: TObject);
    { the changes of quick fix F made in page P at once, one undo step (False: Err says why not) }
    function ApplyQuickFix(P: TEditorPage; F: TQuickFix; out Err: string): Boolean;
    { completion's index of the units on the paths: a pass from FromFile, read in steps (UnitIndexTimer) }
    procedure SweepUnitIndex(const FromFile: string);
    procedure QuickFixClear;
    procedure QuickFixSubmenu(Item: TMenuItem; P: TEditorPage; const E: TCIError; GoToError: Boolean);
    function ErrorListError(out P: TEditorPage; out E: TCIError): Boolean;
    { A with its enabled state as it is now (the window sets the states at idle time), when it is
      enabled: what Execute answered }
    function RunEnabled(A: TCustomAction): Boolean;
    procedure MacroRecorded;
    procedure UseCurrentMacro;
    procedure SaveMacros;
    function ChooseMacro(I: Integer): Boolean;
    procedure FocusCodeEditor;
    procedure PlayMacroRepeatedly;
    procedure MacroChoose(Sender: TObject);
    procedure MacroPlay(Sender: TObject; Repeated: Boolean);
    procedure MacroRecord(Sender: TObject);
    procedure MacroChanged(Sender: TObject);
    procedure MetricsRun(Sender: TObject; UnitOnly: Boolean);
    procedure MetricsProgress(Done, Total: Integer; const UnitName: string; var Cancel: Boolean);
    procedure MetricsOptions(Sender: TObject);
    procedure WMTestNext(var Message: TMessage); message WM_SDTESTNEXT;
    procedure WMEncRun(var Message: TMessage); message WM_SDENCRUN;
    procedure BrowserGoto(Sender: TObject; const FileName: string; Line, Col: Integer);
    function AlignActionKind(A: TObject; out Kind: TAlignKind; out Need: Integer): Boolean;
    procedure OpenFileAtCursor;
    procedure AddTodoItem;
    function TodoDialog(Mode: TTodoDlgMode; var V: TTodoValues): Boolean;
    procedure AddProjectTodo;
    function TodoCanEdit(Item: TSdTodoItem): Boolean;
    procedure ChangeTodoComment(Item: TSdTodoItem; const NewComment: string);
    function TodoSource(const FileName: string; out E: TSdEncoding; out Ansi: Boolean): string;
    procedure SetTodoSource(const FileName, Text: string; const E: TSdEncoding; Ansi, Save: Boolean);
    procedure EditTodo(Item: TSdTodoItem);
    procedure WindowExecute(Sender: TObject);
    procedure FloatWindowExecute(Sender: TObject);
    procedure WatchGroupMenu;
    procedure WatchMoveExecute(Sender: TObject);
    procedure InspViewMenu;
    procedure InspCategoryExecute(Sender: TObject);
    procedure UpdateToolsMenu;
    procedure ToolExecute(Sender: TObject);
    procedure UseUnit;
    procedure SaveProjectAs;
    function SaveProjectAsName(P: TSdProject; const AName: string): Boolean;
    procedure RegisterServer(Unregister: Boolean);
    procedure FlipDesignChildren(D: TFormDesigner; All: Boolean);
    procedure AlignSelection(D: TFormDesigner);
    procedure SizeSelection(D: TFormDesigner);
    procedure ScaleRoot(D: TFormDesigner);
    procedure EditTabOrder(D: TFormDesigner);
    procedure EditCreationOrder(D: TFormDesigner);
    procedure NewComponent;
    procedure PlaceComponent(Cls: TComponentClass; After: Boolean = False);
    procedure ShowComponentList;
    procedure PaletteComponents(L: TStringList);
    procedure ShowInsight;
    procedure InsightCommand(Entries, Seen: TList; Target: TComponent; A: TBasicAction; const Name, Path: string;
      ShortCut: TShortCut; ImageIndex: Integer);
    procedure InsightAction(Entries, Seen: TList; A: TBasicAction; const Path: string);
    procedure InsightCommands(Entries, Seen: TList; Menu: TMenuItem; const Path: string);
    procedure InsightBar(Entries, Seen: TList; Bar: TToolBar; const Path: string);
    procedure InsightFiles(Entries: TList);
    procedure InsightOptions(Entries: TList);
    procedure InsightComponents(Entries: TList);
    procedure InsightDesktops(Entries: TList);
    procedure RunInsightEntry(E: TInsightEntry);
    procedure ChooseInsightEntry(Entries: TList; const Section, Cue: string);
    procedure GotoSymbol;
    procedure NewItems;
    procedure RefreshTodoList;
    { the experts' To-Do items (IOTAToDoServices, SdOtaToDo): collected again and shown (UpdateList),
      those of a package taken out at once (0: all); a refresh asked for while the view calls an
      expert or a dialog has an item comes after it (TodoUnlock, WM_SDTODOREFRESH) }
    procedure TodoExpertsChanged;
    procedure TodoDropModule(Module: HMODULE);
    procedure TodoUnlock;
    procedure TodoRefreshLater;
    procedure WMTodoRefresh(var Message: TMessage); message WM_SDTODOREFRESH;
    procedure TodoProjectLater;
    procedure WMTodoProject(var Message: TMessage); message WM_SDTODOPROJECT;
    procedure TodoTypingPause;
    { an action of the list on an expert's item, the list collected again after it }
    procedure TodoExpertCommand(Item: TSdTodoItem; Action: TSdTodoAction);
    procedure AddFormTemplate(const Path: string; Use: Boolean);
    procedure CopyProjectTemplate(const Path: string);
    procedure FindErrorAddress;
    procedure BrowseSymbol;
    procedure ShowProjectInfo;
    function ExpandTransferMacros(const S: string): string;
    procedure OpenHelpFile(const FileName: string; const Keyword: string = '');
    function StudioHelp(Command: UINT; Data: DWORD; const Macro: WideString = ''): Boolean;
    function ContextHelp(Wnd: HWND): Boolean;
    procedure TopicSearch(const Word: string);
    procedure CloseHelp;
    { pages: the file area's - the files' (TEditorPage: FPages, Pages[]) and the resources'
      (TSdResPage); FDocs holds both in the order of their tabs, a "page" below is either }
    function GetPage(Index: Integer): TEditorPage;
    function GetDoc(Index: Integer): TWinControl;
    { every open page: FDocs' (the tabs), then FBehind's - what is saved, asked about and closed }
    function AllDocCount: Integer;
    function AllDoc(Index: Integer): TWinControl;
    function DocOpen(Doc: TWinControl): Boolean; // one of AllDoc's
    function GetSampler: TSdSamplerBase;
    function ActiveDoc: TWinControl; // the page shown, of either kind
    { Doc's tab to place ToIndex (a dragged tab's place, the desktop's order); FDocs and FPages follow }
    procedure MoveDoc(Doc: TWinControl; ToIndex: Integer);
    { the row above the pages as high as the file tabs' rows, the buttons beside them as one row;
      Editor Options' MultiLineTabs - the file tabs' menu, Multi-line Tabs - on the tabs (their titles
      again: a new window has the code page's only) }
    procedure FitTabRow;
    procedure FocusDoc(Doc: TWinControl);
    procedure TabsResized(Sender: TObject);
    procedure ApplyMultiLineTabs;
    { Edit | Form Designer | Hide Non-Visual Components: Environment Options' Show non-visual components the other way
      round, for every form at once }
    procedure ToggleNonVisual;
    procedure ForgetDesigner(Page: TEditorPage);
    procedure FreePage(Page: TWinControl);
    function DocModified(Doc: TWinControl): Boolean;
    function DocTitle(Doc: TWinControl): string; // its file's name, a resource's title
    function ActiveEditor: TSciEdit;
    function FoldAction(FA: TSciFoldAction): TAction;
    { Editor Options | Zoom on every editor - the files' pages and the text resources' -, in the
      status bar }
    procedure ApplyZoom;
    { the zoom of a page of the file area: its view shown's (SdZoom), nil when it does not zoom }
    function DocZoomView(Doc: TWinControl): ISdZoomView;
    { the zoom bar's Fit button only while the view ZV can fit (never the code, text and hex
      editors); True when it came or went. Not while the zoom bar has no parent (no page shows it) }
    function ShowZoomFit(const ZV: ISdZoomView): Boolean;
    { the page bar of Doc, the page shown: the zoom bar first, what its view puts there after it - lent
      while nothing of the centre reaches the screen (SwapPage) or Doc's view changed }
    procedure ArrangePageBar(Doc: TWinControl);
    { a view's zoom changed (SdZoom.OnZoomChanged): the status bar shows it }
    procedure ZoomViewChanged(Sender: TObject);
    procedure HistoryFileChanged(const FileName: string);
    procedure ApplyHistoryOptions;
    procedure HostPaletteChanged(Sender: TObject);
    procedure HostPackageUnloading(Sender: TObject);
    procedure HostPackageUnloaded(Sender: TObject);
    { the pages whose form holds something of the design package E (TDesignHost.DesignerUses) }
    procedure PackageFormPages(E: TPackageEntry; List: TList);
    { E is rebuilt: the designers of its forms go before it is unloaded (List: their pages) and come
      back from the forms' texts after it is loaded again }
    procedure ReleasePackageForms(E: TPackageEntry; List: TList);
    procedure RestorePackageForms(List: TList);
    { E goes for good (TDesignHost.OnClosePackageForms): its forms' pages closed, saved first if asked;
      False: the question was cancelled }
    function HostClosePackageForms(E: TPackageEntry): Boolean;
    procedure HostDesignWindow(Form: TCustomForm; Appearing: Boolean);
    procedure HostSyncDesignWindows(Sender: TObject);
    function DesignWindowOrigin: TPoint;
    function DesignWindowShown(Root: TComponent): Boolean;
    function ActiveDesigner: TFormDesigner;
    function ActivePreview: TSdRichView; // the active page's Preview tab while it is shown (nil: none)
    function FileOfGroup(const FileName: string): Boolean;
    function OpenFile(const FileName: string; Activate: Boolean): TEditorPage;
    { FileName's page without a tab, as Delphi 6 opens a module without a view (IOTAModuleInfo.OpenModule, a
      source editor an expert writes to, a project source changed): read, hidden, a module for the experts, not
      in the tab row, the desktop or the recent files; an open page as it is. It gets its tab when it is opened
      or shown (GiveTab). nil: not opened }
    function OpenFileBehind(const FileName: string): TEditorPage;
    function OpenPage(const FileName: string; Activate, Tab: Boolean): TEditorPage;
    procedure GiveTab(Page: TEditorPage);
    procedure AddRecentFile(const FileName: string);
    { a Markdown file opened and activated on its Preview tab, at the heading Anchor ('' its top); nil:
      it could not be opened or shown so }
    function OpenPreview(const FileName: string; const Anchor: WideString): TEditorPage;
    procedure AdoptPage(Page: TEditorPage; const FileName: string; Activate: Boolean; Tab: Boolean = True);
    procedure SwapPage(Page, Old: TWinControl);
    function FollowingPage(Page, Skip: TWinControl): TWinControl;
    function FollowingPageOf(Page: TWinControl; Going: TList; Skip: TWinControl): TWinControl;
    procedure ShowChosenPage;
    procedure ShowPageLine(P: TEditorPage; Line, Col: Integer);
    procedure ShowPageCode(P: TEditorPage);
    { the browse history (Back, Forward) }
    function PagePlace(Page: TEditorPage): TSdNavPlace;
    procedure WMNavRecord(var Message: TMessage); message WM_SDNAVRECORD;
    function ShowPlace(Index: Integer): Boolean;
    procedure HistoryExecute(Sender: TObject);
    function ClosePage(Page: TEditorPage; Prompt: Boolean): Boolean;
    function CloseAllDocs(Prompt: Boolean): Boolean;
    function SavePage(Page: TEditorPage): Boolean;
    function SaveDoc(Doc: TWinControl): Boolean;
    procedure RenamePageOnly(Page: TEditorPage; const FileName: string);
    procedure PageMoved(Page: TEditorPage; const Old: string);
    function SaveAllPages: Boolean;
    function SaveAllFiles: Boolean;
    { Preferences | Autosave options | Editor files: the modified pages, and the project options and
      resources that changed, are saved before a compile; False when something could not be written }
    function AutosaveFiles: Boolean;
    procedure PageViewChanged(Page: TEditorPage);
    procedure FollowStructureTab(Page: TEditorPage);
    procedure ApplyEditorOptions;
    procedure EditorOptionChanged;
    procedure ApplyFixedFont;
    { project }
    procedure OpenProject(const FileName: string; Mode: TOpenMode = omOpen);
    { a project or package loaded - of the group or beside it -, or the group's file }
    function ProjectIsOpen(const FileName: string): Boolean;
    function OpenBeside(const FileName, ViewName: string; Show, Activate: Boolean): TSdProject;
    function LoadProjectFile(const FileName: string; out Why: string): TSdProject;
    function LoadProjectOrSay(const FileName: string): TSdProject;
    procedure ProjectJoined(const FileName: string; P: TSdProject);
    function CloseGroup: Boolean;
    function OpensBeside(const FileName: string; Mode: TOpenMode): Boolean;
    function CloseForProject(const FileName: string; Mode: TOpenMode): Boolean;
    procedure DisplayProject(P: TSdProject);
    { project groups }
    procedure OpenProjectGroup(const FileName: string);
    function ConfirmSaveGroup: Boolean;
    function SaveGroup(AskName: Boolean): Boolean;
    procedure ActivateProject(const FileName: string);
    function LoadGroupProject(const FileName: string; Idx: Integer): TSdProject;
    procedure ShowGroupPackage(const FileName: string);
    procedure AddExistingProject;
    procedure AddNewProject;
    procedure RemoveGroupProject(const FileName: string; Ask: Boolean; Keep: Boolean = False);
    function CloseGroupProject(const FileName: string; Force: Boolean = False): Boolean;
    procedure ProjectUnbinds(const FileName: string);
    procedure ProjectGoes(const FileName: string; Remove, Activate: Boolean);
    procedure ProjectOwnDocs(P: TSdProject; const ProjectFile: string; Docs: TList);
    function CloseProjectDocs(Docs: TList): Boolean;
    procedure GroupEmptied;
    function CompileAllProjects(Build: Boolean): Boolean;
    function GroupProject(I: Integer; out Temp: Boolean): TSdProject;
    { a project's build configurations: Build Configuration (the Project menu's, the Project Manager's), one
      activated, the Configuration Manager, Build All Configurations }
    procedure UpdateBuildConfigItems(Menu: TMenuItem; P: TSdProject);
    procedure BuildConfigExecute(Sender: TObject);
    procedure ActivateBuildConfigOf(P: TSdProject; const Name: string);
    procedure BuildConfigChanged;
    procedure OpenNewProject(const FileName: string; Platform: TSdPlatform = spWin32);
    procedure ShowBuildConfigs(P: TSdProject);
    function BuildAllConfigsOf(P: TSdProject): Boolean;
    { breakpoints are kept per project (the settings' Breakpoints:<project file>): a breakpoint
      belongs to the first loaded project whose file it is in, else to the active project }
    function BreakpointProject(BP: TDbgBreakpoint): TSdProject;
    procedure SaveProjectBreakpoints(Only: TSdProject);
    procedure LoadProjectBreakpoints(P: TSdProject);
    procedure DropProjectBreakpoints(P: TSdProject);
    procedure ClearMessageViews;
    procedure ClearBuildMessages;
    procedure ResetViews(KeepDebug: Boolean = False);
    function CodeInsightProject: TSdProject;
    procedure UseCIState(P: TSdProject);
    procedure TrimCIStates;
    procedure OpenPageFiles(Files: TStrings);
    procedure SetSourceOf(const FileName, Source: string);
    procedure ProjectSourceChanged(const Source: string);
    function UniqueUnitName(const Base: string; const Dir: string = ''; const Ext: string = '.pas'): string;
    function RootNameUsed(const Name: string): Boolean;
    function UniqueRootName(const Base: string): string;
    function SaveProject(P: TSdProject): Boolean;
    { P's options written (TSdProject.SaveOptions); False: they could not be, said }
    function SaveProjectOptions(P: TSdProject): Boolean;
    { Delphi's "Save changes to project X?" (the MessageBox's answer) }
    function AskSaveProject(const FileName: string): Integer;
    { the options of P changed and are not saved: the question about the project - No lets them go,
      False: Cancel, or the save failed }
    function ConfirmSaveOptions(P: TSdProject): Boolean;
    function CIGetSource(const FileName: string; var Source: string): Boolean;
    { Error Insight's C++ check finished for that file: the page asks again }
    procedure CppDiagReady(const FileName: string);
    procedure CIGetPendingUses(const FileName: string; Units: TStrings);
    { Name - a file's name in D6 Studio's text - as text of the project source SourceFile, whose
      encoding is E (a code page's text is its bytes). False, after a message, when E has no
      character for one of Name's: the source cannot name the file (nor could Delphi 6) }
    function NameForSource(const SourceFile, Name: string; const E: TSdEncoding; out Text: string): Boolean;
    { ... FileName relative to P's folder, for P's project source }
    { build / run }
    function CompileBusy: Boolean;
    function CompileNow(P: TSdProject; Build, ForDebug, SyntaxOnly, ForRun: Boolean;
      out Cancelled: Boolean): Boolean;
{$IFDEF RAD6}
    { a C++Builder project: bpr2mak makes its .mak, make runs the compiler and linker }
    function CompileCppProject(P: TSdProject; Build, AutoClose: Boolean): Boolean;
{$ENDIF}
    { a batch of Count compiles - Compile / Build All Projects, Build All Configurations. More than one
      is a batch (the result): until EndCompileBatch (nested too) the "Compiling" dialog closes by
      itself after each compile that succeeds; one alone is a compile as any other }
    function BeginCompileBatch(Count: Integer): Boolean;
    procedure EndCompileBatch(Batch: Boolean);
    { a batch (BeginCompileBatch's result) whose every compile succeeded: Text in a box captioned
      Command - not inside an outer batch, which tells its own }
    procedure CompileBatchSucceeded(Batch: Boolean; const Command, Text: string);
    procedure FloatHidden(P: TSdDockPanel; AWidth, AHeight: Integer);
    procedure CheckErrorLine;
    function StartDebug(StopAtEntry: Boolean): Boolean;
    procedure AttachToProcess;
    procedure ValidFormMap;
    function FormUnitOf(const ClassName: string; P: TSdProject): string;
    function FindFormClass(const ClassName: string; P: TSdProject; out Pas, Dfm: string): Boolean;
    function AncestorDfms(const ClassName: string; Dfms: TStrings; P: TSdProject; Base: PString = nil): Boolean;
    function AncestorChain(const ClassName: string; Dfms, Classes: TStrings; P: TSdProject; Base: PString): Boolean;
    function FrameRefersTo(const Cls, Target: string; P: TSdProject; Depth: Integer): Boolean;
    procedure ProjectFrames(P: TSdProject; const Designed: string; Names, Classes: TStrings);
    function InsertFrame(D: TFormDesigner; Drop: Boolean; const ScreenPt: TPoint): Boolean;
    procedure AddInheritedForm(const AncestorFile, AncestorClass: string);
    procedure AddToRepository(Project: Boolean);
    function RepositoryDefault(const Key: string): string;
    procedure EditRepository;
    procedure LoadCompTemplates;
    procedure CreateCompTemplate;
    function RunWithoutDebugging: Boolean;
    function DeployToDevice: Boolean;
    { debugger callbacks }
    procedure DebugLocation(const FileName: string; Line: Integer);
    procedure DebugDeclaredTypes(const FileName: string; Line: Integer; Exprs, Types: TStrings;
      const Bases: array of string);
    procedure DebugRunning(Sender: TObject);
    procedure DebugStateChange(Sender: TObject);
    procedure StopDebugNow;
    procedure RunStateChanged(Running, Active: Boolean);
    function DesktopFile: string;
    function DesktopActiveProject: TSdProject;
    procedure SaveDesktop;
    function LoadDesktop: Boolean;
    { a page's form zoom and scroll positions into FFormZooms, for the form opened again (AdoptPage) and the
      project desktop; 100 % at 0, 0 takes the form's entry out }
    procedure KeepFormZoom(Page: TEditorPage);
    { FFormZooms' value of a file, 'file|zoom,x,y': Delphi 6's TStrings has no NameValueSeparator, so the
      '|' is found here; setting it adds the file's entry, an empty value keeps it empty as D7's Values[] }
    function FormZoomValue(const FileName: string): string;
    procedure SetFormZoomValue(const FileName, Value: string);
    procedure DebugBreakpointsChanged(Sender: TObject);
    procedure RefreshBreakMarkers(Page: TEditorPage);
    procedure SyncBreakpoints(Page: TEditorPage);
    procedure SyncAllBreakpoints;
    procedure ClearExecMarkers;
    procedure ShowInlineValues;
    procedure ClearInlineValues;
    { designer environment }
    procedure DesSelectionChanged(D: TFormDesigner);
    procedure DesModified(D: TFormDesigner);
    procedure DesStructureChanged(D: TFormDesigner);
    procedure DesItemDeleted(D: TFormDesigner; Item: TPersistent);
    procedure DesFocusInspector(Key: Char; const PropName: string);
    procedure DesContextMenu(D: TFormDesigner; const ScreenPt: TPoint);
    procedure DropVerbs;
    procedure DesVerbExecute(Sender: TObject);
    procedure PaletteAdd(Sender: TObject; Item: TPaletteItem; After: Boolean; var Done: Boolean);
    procedure PaletteCanAdd(Sender: TObject; var Allowed: Boolean);
    procedure CompBarStatus(Sender: TObject);
    procedure CompBarToolBar(Sender: TObject);
    procedure PaletteCanDrop(Sender: TObject; const ScreenPt: TPoint; var Accept: Boolean);
    procedure PaletteDrop(Sender: TObject; Item: TPaletteItem; const ScreenPt: TPoint; var Done: Boolean);
    function PaletteToolClick(Designer: TFormDesigner; const ScreenPt: TPoint; Shift: TShiftState): Boolean;
    procedure StructGotoLine(Sender: TObject; Line, Col: Integer);
    procedure StructAddItem;
    procedure StructDeleteItem;
    procedure WMInheritRename(var Message: TMessage); message WM_SDINHERITRENAME;
    procedure QueueInheritRename(Page: TEditorPage; const OldName, NewName: string);
    function RenameInheritedEntries(const Text, X, OldName, NewName: string; P: TSdProject): string;
    procedure ObjTreeCommand(Sender: TObject);
    procedure RefreshObjTree(Force: Boolean);
    procedure RefreshExplorer;
    procedure ExpForget;
    function ExpPageOf(Edit: Boolean): TEditorPage;
    procedure ExpFollowCaret(Page: TEditorPage);
    procedure UpdateExplorerTitle;
    procedure ExpParse(Sender: TObject);
    procedure ExpShowSource(Sender: TObject; TopLine, Line, Col: Integer; TakeFocus: Boolean);
    function ExpNew(Sender: TObject; const Place: TExpNewPlace; const Text: string): Boolean;
    function ExpRename(Sender: TObject; Node: TCIExpNode; const ClassName, NewName: string): Boolean;
    procedure ExpViewEditor(Sender: TObject);
    procedure ExpProperties(Sender: TObject);
    function ExpApply(P: TEditorPage; OK: Boolean; const NewSource, Error: string): Boolean;
    procedure ArrangementNames(const Section: string; Names: TStrings; Ini: TCustomIniFile = nil);
    procedure ShowOptions(Section: TOptionsSection; Page: Integer = 0);
    function DoCloseQuery: Boolean; // CloseQuery's checks and saving
    { Project | Format Project Sources: the project file, its units and (Formatter Options) their
      text form files - open files in their editors, the others on the disk }
    procedure FormatProjectSources;
    procedure CheckProjectSpelling;
    procedure SpellOptionsChanged;
    procedure InspSpellMenu;
    procedure InspSpellExecute(Sender: TObject);
    { the window the Edit commands go to as its own messages (WM_CUT ...): the keyboard's, unless it is in the
      active page, the file area's window or the Object TreeView of the designer shown - there they act on the
      editor or the designer -; a combo box gives its edit. 0: none. IsEdit: an edit (Select All, the states) }
    function EditCommandWindow(out IsEdit: Boolean): HWND;
    procedure ShowBrowsedSymbol(const Item: TCIItem);
    procedure BrowseSymbolAtCursor;
    procedure ViewHelp;
    procedure PropertyHelp(FromInspector: Boolean);
    procedure SaveLinesAs(const Title: string; Lines: TStrings);
    procedure DockPanelShow(Sender: TObject; Panel: TSdDockPanel);
    procedure LoadPackageEditors(D: TCustomIniFile);
    procedure SavePackageEditors(D: TCustomIniFile);
    { search }
    procedure BeginSearch(Ed: TSciEdit);
    procedure SearchRange(Ed: TSciEdit; out Lo, Hi: Integer);
    function FindNextMatch(ShowNotFound: Boolean): Boolean;
    procedure DoReplace;
    function MenuList: TListBox;
    procedure DoFindInFiles;
    procedure DoReplaceInFiles;
    procedure FindFilesOf(Files: TStrings);
    function MatchText(const Text: string; const E: TSdEncoding; Replace: Boolean; Matches: TList): Integer;
    procedure LoadState;
    procedure LoadOptionsState;
    procedure SaveState(Quiet: Boolean = False);
    procedure WMDropFiles(var Message: TWMDropFiles); message WM_DROPFILES;
    procedure WMCopyData(var Message: TWMCopyData); message WM_COPYDATA;
    procedure TestCommand(const Cmd: string);
    procedure TestToolTip(Index: Integer);
    function FindNamed(const Name: string): TComponent;
    function FindMenuItem(const Path: string): TMenuItem;
    procedure DumpMenu(const FileName, Path: string);
    procedure CMTestClick(var Message: TMessage); message WM_APP + 77;
    procedure CMTestPopup(var Message: TMessage); message WM_APP + 78;
    procedure CMTestKey(var Message: TMessage); message WM_SDTESTKEY;
    procedure DumpState(const FileName: string);
  private
    { the trees of the views that are frames of their own (inline in the .dfm), by the names the
      code has always used }
    function GetWatchTree: TTreeView;
    function GetResTree: TTreeView;
    property WatchTree: TTreeView read GetWatchTree;
    property ResTree: TTreeView read GetResTree;
  protected
    procedure CreateWnd; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    { the topic of D7Studio.hlp whose F1 key is Key (a topic's @f1); Help Topics when the help map has no such key }
    procedure StudioHelpTopic(const Key: string);
    destructor Destroy; override;
    function CloseQuery: Boolean; override;
    { File | Open of a file - also the command line's, files dropped, an expert's
      IOTAActionServices.OpenFile (ProjectMode omNewGroup); True: it is open then }
    function OpenAny(const FileName: string; ProjectMode: TOpenMode = omOpen): Boolean;
    procedure ShowFloatingViews; // once the window is on the screen: the floating views' windows
    procedure ExpertsLoaded; // the experts loaded at the start: their views placed as saved
    procedure ApplyStartState; // just before the window is first shown: the state it was closed in
    property Pages[Index: Integer]: TEditorPage read GetPage;
    { the IDE closed to start again (Restart now after a new UI font): D6Studio.dpr starts its EXE
      once the experts are shut down }
    property RestartWanted: Boolean read FRestart;
    { the check for updates in the background: Manual (Help | Check for Updates) reports every result,
      else it runs only when it is due (SdUpdate.UpdateCheckDue) and reports only a newer release }
    procedure CheckForUpdates(Manual: Boolean);
    { Question asked ("... Restart now?"); Yes: D6 Studio closes and starts again (RestartWanted) }
    procedure OfferRestart(const Question: string);
    { Tools | Import Delphi 6 Settings: what D6 Studio keeps apart from Delphi 6 (SdImportDlg) into its
      settings file; they count from its next start, which it offers }
    procedure ImportDelphiSettings;
    { a new installation's first start: the import offered once ([Shared] ImportOffered); never in
      the test instance }
    procedure OfferImportAtFirstStart;
    { the first start of a version newer than the one that last ran with these settings ([Updates]
      LastVersion; none: a new installation's first start): the release notes beside the EXE on their
      Preview tab at the version's heading, while Environment Options asks for it (ShowReleaseNotes).
      Never in the test instance, nor when the start ends in a restart: the next start shows them }
    procedure ShowReleaseNotesAfterUpdate;
    { the release notes FileName on their Preview tab, at the heading of Version ('## [<version>]';
      none: the top); nil: not opened }
    function ShowReleaseNotes(const FileName, Version: string): TEditorPage;
    { the document Name that Setup installs beside the EXE }
    function InstalledDocument(const Name: string): string;
    { the release notes Setup installs beside the EXE }
    function ReleaseNotesFile: string;
    { Help | Release Notes: they on their Preview tab at this version's heading }
    procedure OpenReleaseNotes;
    { a guide Setup installs beside the EXE on its Preview tab: Help | D6 Studio in a Nutshell (FEATURES.md),
      Help | Android Programs (ANDROID.md) }
    procedure OpenGuide(const Name: string);
    { a file Setup installs beside the EXE is not there: an error box that says so }
    procedure ReportMissingFile(const FileName: string);
    { Help | Create Bug Report: bugreport.txt of the crash log, opened in the editor }
    procedure CreateBugReport;
    { the IDE closed to update: D6Studio.dpr starts this setup once the experts are shut down }
    property UpdateSetup: string read GetUpdateSetup;
    { what the parts of the main window in units of their own use (SdTestExplorer, SdDataTools, SdUpdater,
      SdDesktops) }
    property IsClosing: Boolean read FClosing;
    property OpenGroup: TSdProjectGroup read FGroup;
    property CurrentProject: TSdProject read FProject; // the active project; nil: none
    property DebugControl: TDebugController read FDebug;
    property DebugProject: TSdProject read FDebugProject write FDebugProject;
    property Sampler: TSdSamplerBase read GetSampler; // the run being profiled; nil: none
    property ProjectCompiler: TSdCompiler read FCompiler;
    property CodeInsightEngine: TCodeInsight read FCodeInsight;
    function PageCount: Integer; // the files' pages (Pages[])
    function ActivePage: TEditorPage; // the file shown; nil: none, or a resource is
    function ShowFileLine(const FileName: string; Line, Col: Integer): TEditorPage;
    procedure MarkErrorLine(P: TEditorPage; Line: Integer);
    function SourceOf(const FileName: string): string;
    procedure SearchOpen(Sender: TObject; const FileName: string; Line: Integer);
    procedure ShowBottom(Index: Integer; Slide: Boolean = True);
    { the status bar's message: Text }
    procedure ShowStatus(const Text: string);
    procedure ShowDockPanel(P: TSdDockPanel; Slide: Boolean = True);
    procedure ViewDockPanel(P: TSdDockPanel);
    { a line of a message group of the IDE's own (TSdMessageGroup: Tests, SQL): its place shown }
    procedure MsgGroupDblClick(Sender: TObject);
    procedure UpdateActionStates;
    procedure SetActiveProject(P: TSdProject);
    { the same as ProjectAddUnit into P, a project of the group, with the form's name given (the unit's .dfm may not
      be on the disk yet) }
    function ProjectAddUnitTo(P: TSdProject; const FileName, FormName: string): Boolean;
    procedure NewProjectUnit(const Name, Source: string);
    function TypeModel(const FileName: string): TCIBrowseModel;
    { TSdProject.FirstUsedUnitBy's first name of a file: its page's text, else the file's (the unit cache's
      while the file does not change) }
    function FirstNameOf(const FileName: string; const Names: array of string): Integer;
    { the experts hear of a compile (IOTAIDENotifier: they can cancel it) around CompileNow }
    function CompileProject(P: TSdProject; Build, ForDebug, SyntaxOnly: Boolean; ForRun: Boolean = False): Boolean;
    { an Android project's Run (Debug: with the debugger) }
    function RunOnDevice(Debug: Boolean): Boolean;
    { adb and the device an Android Run goes to - the one chosen in Run | Android Device, else the one attached -, which
      every adb the IDE starts goes to from then on (ANDROID_SERIAL); False: Error says why there is none }
    function DeviceAdb(out Adb, Error: string): Boolean;
    { Commands for a device run one after another in the Compiling dialog, each with its title of Titles - adb's lines
      the compile's messages -; False when one fails or Cancel stopped them }
    function RunDeviceSteps(P: TSdProject; Commands, Titles: TStrings): Boolean;
    function StartProgram(P: TSdProject; const Exe: string; out Process: THandle; const Env: string = '';
      Hidden: Boolean = False; const Dir: string = ''): Boolean;
    { what P's Run | Parameters give the program Exe: its parameters and its folder (Dir: another one) }
    procedure ProgramStartInfo(P: TSdProject; const Exe, Dir: string; out Params, WorkDir: string);
    procedure PrepareDebug(Dirs: TStrings);
    procedure DebugSourceDirs(Dirs: TStrings);
    procedure DiagStart(Pid: Cardinal; const Name: string);
    function FindPage(const FileName: string): TEditorPage;
    { Named: Name is the file the page is saved to (TEditorPage.NewFile) }
    procedure NewUntitledPage(const Name, Text: string; const Dfm: string = ''; Named: Boolean = False);
    procedure ClearErrorLine;
    { the form text of the unit Pas and its file: its open page's or its .dfm's (RefFormTextOf) }
    function FormTextOf(const Pas: string; out Dfm, DfmFile: string): Boolean;
    { a drag of components (the Components view's, the Data Explorer's) is over ScreenPt: the code or diagram of a
      unit with a form shows its form there; True when the designed form takes a drop at the point }
    function DesignDropAllowed(const ScreenPt: TPoint): Boolean;
    { the Data Explorer's drop at ScreenPt: its components onto the designed form there }
    function DropDataAt(const Drop: TSdDataDrop; const ScreenPt: TPoint): Boolean;
    property MainDock: TSdDock read FDock;
    { the dock's arrangement of Section in Ini (nil: the settings) }
    procedure LoadArrangement(const Section: string; Ini: TCustomIniFile = nil);
    { D6 Studio's own layout made the Debug Layout's (SdDesktops) }
    procedure ArrangeForDebugging;
    { an action of a menu list that comes from data (TDataItem), in List }
    function NewAction(List: TActionList; const ACaption, AHint: string; ATag: Integer;
      AOnExecute: TNotifyEvent): TAction;
    function NewActionItem(Menu: TMenuItem; A: TAction; Index: Integer = -1): TMenuItem;
    { ... a disabled one that only says something (nothing to choose, how many more) }
    procedure NewNoteItem(Menu: TMenuItem; List: TActionList; const ACaption: string; AOnExecute: TNotifyEvent);
    procedure ClearActions(List: TActionList);
    { the file area's pages of both kinds (TEditorPage, TSdResPage), in the order of their tabs }
    function DocCount: Integer;
    property Docs[Index: Integer]: TWinControl read GetDoc;
    property DockRightArea: TSdDockArea read FRightArea;
    property FormMapStale: Boolean read FFormMapStale write FFormMapStale;
    property MainServices: TMainServices read FServices;
    property Refactorings: TSdRefactorTools read FRefs;
    property SearchResults: TSearchResultsView read FSearchView;
    procedure AddMessage(const Text: string; Obj: TObject);
    function DoCompile(Build, ForDebug, SyntaxOnly: Boolean; ForRun: Boolean = False): Boolean;
    function RunTarget(var Exe: string): Boolean;
    function OpenFileView(const FileName: string; Design, Activate: Boolean): TEditorPage;
    procedure AddProjectFiles(P: TSdProject; Files: TStrings; ThereOnly: Boolean = False; Seen: TTextMap = nil);
    procedure NavMark;
    function SavePageAs(Page: TEditorPage; const FileName: string): Boolean;
    function SourceAndEncoding(const FileName: string; out E: TSdEncoding): string;
    procedure EditorZoomChanged(Sender: TObject);
    { the encoding of a file as the IDE has it, without its text: its page's, else the one chosen
      for it, else the detected one (the system code page for a file that is not there) }
    function SourceEncoding(const FileName: string): TSdEncoding;
    procedure AddDockItems(const Menus: array of TPopupMenu);
    procedure ShowDockItems(Menu: TPopupMenu; Value: Boolean);
    function ProjectLeaves(const FileName: string; Remove, Ask: Boolean; Force: Boolean = False;
      Activate: Boolean = False): Boolean;
    procedure SetProjectSourceOf(P: TSdProject; const Source: string);
    procedure RefreshProjectTree;
    procedure ConfigureCodeInsight;
    procedure UpdatePaletteFilter(P: TSdProject);
    procedure GetComponentClasses(Classes, Pages: TStrings);
    procedure LoadImportInfo(ActiveX: Boolean; var Info: TImportTLBInfo; Pages, Added: TStrings);
    procedure SaveImportInfo(ActiveX: Boolean; const Info: TImportTLBInfo; Added: TStrings; Chosen: Boolean);
    function ImportTypeLibUnit(ActiveX: Boolean; const Info: TImportTLBInfo): string;
    procedure WriteNewComponent(const Info: TNewCompInfo);
    procedure ProjectSourceChangedOf(P: TSdProject; const Source: string);
    procedure RemoveProjectUnitOf(P: TSdProject; U: TProjectUnit);
    { "Remove <What> from <P's file>?" answered Yes }
    function ConfirmRemoveFrom(P: TSdProject; const What: string): Boolean;
    procedure ShowProjectOptionsOf(P: TSdProject; Page: Integer);
{$IFDEF RAD6}
    { Project | Options of a C++Builder project: the same dialog as a Delphi project's, with the
      Directories/Conditionals and Packages pages' values taken from the .bpr's macros and written
      back to them }
    procedure SeedCppOptions(P: TSdProject);
    procedure SyncCppOptions(P: TSdProject);
    procedure SyncCppLinking(P: TSdProject; Dynamic, Packages, Debug: Boolean);
    procedure SyncCppDefine(P: TSdProject; const Name: string; Add: Boolean);
    { the run-time packages of the units the project's sources include: their .bpi
      into PACKAGES, their .lib into SPARELIBS, as C++Builder's IDE does }
    procedure SyncCppPackages(P: TSdProject);
    { the folders a C++ unit's header is looked for in: the project's, its INCLUDEPATH,
      Environment Options' C++ include path, C++Builder's own }
    procedure CppIncludeDirs(P: TSdProject; Dirs: TStrings);
{$ENDIF}
    procedure ViewProjectSource(P: TSdProject);
    procedure OpenProjectUnit(U: TProjectUnit);
    function ProjectSourceName(P: TSdProject; const FileName: string; out Rel: string): Boolean;
    { the designed forms without an icon of their own show their program's icon again where it changed
      (Project | Options | Application, a resource saved into the .res) }
    procedure UpdateProgramIcons;
    procedure PlaceView(View: TFrame; Popup: TPopupMenu);
    procedure WireViewMenu(Menu: TPopupMenu; Actions: TActionList; Handler: TNotifyEvent);
    function ConfirmSave(Page: TWinControl): Boolean;
    procedure LeavePage(Page: TWinControl; Swap: Boolean);
    function CloseDoc(Doc: TWinControl; Prompt: Boolean): Boolean;
    procedure ActivatePage(Page: TWinControl);
    procedure AddPageTab(Page: TWinControl);
    procedure AddDoc(Doc: TWinControl);
    procedure UpdatePageTab(Page: TWinControl);
    procedure UpdateStatus;
    procedure ShowProjectOptions(Page: Integer);
    function ProjectSource: string;
  end;

var
  MainForm: TAppBuilder;

implementation

uses
  ShlObj, WindowsEx, SdDbgTD32, SdDroidBuild, SdDroidDevices, SdDroidForms, SdCompInfoDlg, SdNewItemsDlg, SdNewThreadDlg, SdCppNew,
  SdCppSrc, SdDroidCppRules, SdCppPackages, SdTarget,
  SdPrintDlg, SdPasLex, SdDfmText, SdWatchEditDlg, TypInfo, FileCtrl, CommCtrl, PropertyCategories,
  SdFormatter, SdFormatterOptions, ToolsAPI, SdOtaModules, SdOtaServices,
  SdOtaDesktop, SdOtaCodeInsight, SdOtaStudio, SdOtaEditWindow, SdDesignMenus, SdHints, Dialogs, SdUpdateDlg,
  SdImportDlg, SdRichDoc, SdHelp, SdDbgRemote, SdRemoteDeploy, SdBuildConfigs, SdEditorThemes, SdDiag;

{$R *.dfm}

type
  { what the IDE's compiles take from it (TSdBuildHost): the texts of its pages, the forms of its designer, its
    unsaved resources; the compiler run behind Delphi's "Compiling" dialog when Preferences ask for it }
  TIdeBuildHost = class(TSdBuildHost)
  private
    FMain: TAppBuilder;
    FPasswords: TStringList;       // the keystores' passwords given in this session: path=password
  public
    constructor Create(Main: TAppBuilder);
    destructor Destroy; override;
    function KeystorePassword(const Keystore: string; out Password: WideString): Boolean; override;
    procedure HeldFiles(Files: TStrings); override;
    function Holds(const FileName: string): Boolean; override;
    function HeldText(const FileName: string; out E: TSdEncoding): string; override;
    function HeldEncoding(const FileName: string): TSdEncoding; override;
    function HeldModified(const FileName: string): Boolean; override;
    function HeldBytes(const FileName: string): string; override;
    function HeldForm(const FileName: string): string; override;
    function UnsavedRes(const ProjectFile: string; Warnings: TStrings): string; override;
    function RunCompiler(Job: TSdBuildJob; const Dcc, Args, WorkDir: string; Work: TCompileWork = nil): Boolean;
      override;
    procedure Busy(On: Boolean); override;
    procedure Note(const Line: string); override;
  end;

type
  { the row of the file tabs: its client area begins the tab control's row inset left of its edge, so
    that the tab control (alClient) starts there and its first tab lines up with the pages' frame below;
    Windows still hit-tests its tabs where it draws them }
  TFileTabRow = class(TSdDockHost)
  protected
    FTabs: TSdFileTabs;
    procedure AdjustClientRect(var Rect: TRect); override;
  end;

procedure TFileTabRow.AdjustClientRect(var Rect: TRect);
begin
  inherited AdjustClientRect(Rect);
  if FTabs <> nil then
    Dec(Rect.Left, FTabs.RowInset);
end;

type
  { code insight's caches of one project (TAppBuilder.UseCIState): its Code Lens counts and its completion index,
    kept while another project's files are shown - for CIStateIdleMs after they were last in use (LastUsed) }
  TCIProjectState = class
  public
    Lens: TLensCache;
    Index: TUnitIndex;
    LastUsed: Cardinal;
    destructor Destroy; override;
  end;

destructor TCIProjectState.Destroy;
begin
  Lens.Free;
  Index.Free;
  inherited Destroy;
end;

var
  { the last help request - file, command, topic or keyword -, which the test command lasthelp
    writes: the cloaked test instance shows no help (OpenHelpFile, StudioHelp) }
  LastHelpRequest: string;

const
  { the status bar's panels }
  spPosition = 0; // the caret's line and column
  spModified = 1; // Modified, Recording
  spMode = 2; // Insert, Overwrite
  spErrors = 3; // Error Insight's errors of the file shown
  spConfig = 4; // the active project's build configuration (none: no text, no width)
  spEncoding = 5; // the encoding, the zoom
  spInline = 6; // an expert's inline suggestions: on, off, asking (none: no text, no width)
  spMessage = 7; // hints, the compiler's and the debugger's state
  CompSection = 'Components'; // the Components view: its look, the components added from it
  ToolbarSection = 'Toolbars'; // Customize | Options: ShowTooltips, ShowShortcuts
  InspSection = 'PropertyInspector'; // the Object Inspector's ArrangeBy, HiddenCategories (Delphi's)
  ViewBarSection = 'ViewBarCaptions'; // Show Captions of each view's bar: <view>=0/1 (UIViewBarKey)
  UnitFilter = 'Delphi unit (*.pas)|*.pas|Any file (*.*)|*.*'; // Save / Save As of a page

{ the file dialog filter of a project file: a package (.dpk), a Delphi program/library (.dpr) or a
  C++Builder project (.bpr); Cpp puts C++Builder's first, so that it is the dialog's default }
function ProjectFilter(Package: Boolean; Cpp: Boolean = False): string;
begin
  if Package then Result := 'Delphi package (*.dpk)|*.dpk'
{$IFDEF RAD6}
  else if Cpp then Result := 'C++Builder project (*.bpr)|*.bpr|Delphi project (*.dpr)|*.dpr'
  else Result := 'Delphi project (*.dpr)|*.dpr|C++Builder project (*.bpr)|*.bpr';
{$ELSE}
  else Result := 'Delphi project (*.dpr)|*.dpr';
{$ENDIF}
end;

{ ---------------------------------------------------------------- the Open Tools API's host }

function FormFileText(const Dfm: string): string; forward;

type
  { how TOtaMainHost.OpenPage makes a page: the file read, a new file of a text (written when
    saved), the existing file shown with a text that is not read from it }
  TPageLoad = (plRead, plNew, plText);

  { what the Open Tools API (SdOta*) asks of the main window: the main form's own
    parts and routines }
  TOtaMainHost = class(TSdOtaHost)
  private
    FMain: TAppBuilder;
  public
    function MainForm: TCustomForm; override;
    function MainMenu: TMainMenu; override;
    function ActionList: TCustomActionList; override;
    function ImageList: TCustomImageList; override;
    function ToolBar(const Name: string): TToolBar; override;
    function StatusBar: TStatusBar; override;
    function WizardMenu: TMenuItem; override;
    function WizardActions: TActionList; override;
    function ExecuteAction(const Name: string): Boolean; override;
    procedure SwapSourceFormLater(Page: TEditorPage); override;
    function MenuShortCut(SC: TShortCut): Boolean; override;
    function PageCount: Integer; override;
    function Pages(Index: Integer): TEditorPage; override;
    function ActivePage: TEditorPage; override;
    function FindPage(const FileName: string): TEditorPage; override;
    function OpenFile(const FileName: string; Activate: Boolean): TEditorPage; override;
    function OpenFileBehind(const FileName: string): TEditorPage; override;
    function PageHasTab(Page: TEditorPage): Boolean; override;
    function OpenAny(const FileName: string): Boolean; override;
    procedure ShowPage(Page: TEditorPage); override;
    procedure ShowFileLine(const FileName: string; Line, Col: Integer); override;
    function ClosePage(Page: TEditorPage; Prompt: Boolean): Boolean; override;
    function SavePage(Page: TEditorPage; AskName: Boolean): Boolean; override;
    function RenamePage(Page: TEditorPage; const FileName: string): Boolean; override;
    function RenameProject(P: TSdProject; const FileName: string): Boolean; override;
    function SaveProjectAs(P: TSdProject; const FileName: string): Boolean; override;
    function SaveAll: Boolean; override;
    function CloseAll: Boolean; override;
    function ReloadPage(Page: TEditorPage): Boolean; override;
    function NewItemsDialog: Boolean; override;
    function NewModule(const FileName, Source, Dfm: string; Unnamed, AddToProject, ShowForm,
      ShowSource: Boolean): TEditorPage; override;
    function NewModuleOf(Owner: TSdProject; const FileName, Source, Dfm: string; Unnamed, ShowForm,
      ShowSource: Boolean): TEditorPage; override;
    function UniqueUnitName(const Prefix: string): string; override;
    function UniqueRootName(const Prefix: string): string; override;
    function DefaultDir: string; override;
    function Project: TSdProject; override;
    function ProjectGroup: TSdProjectGroup; override;
    function GroupProject(const FileName: string): TSdProject; override;
    function OpenProject(const FileName: string; NewGroup: Boolean): Boolean; override;
    procedure ActivateProject(const FileName: string); override;
    procedure AddNewProject; override;
    procedure AddExistingProject; override;
    procedure RemoveGroupProject(const FileName: string); override;
    function CloseGroupProject(const FileName: string; Force: Boolean): Boolean; override;
    function CloseProject(Force: Boolean): Boolean; override;
    function CompileProject(P: TSdProject; Mode: TOTACompileMode; Wait, ClearMessages: Boolean): Boolean; override;
    procedure EditProjectOptions(P: TSdProject); override;
    procedure ProjectOptionsChanged(P: TSdProject); override;
    function ProjectAddFile(const FileName: string): Boolean; override;
    function ProjectRemoveFile(const FileName: string): Boolean; override;
    function ProjectAddFileTo(P: TSdProject; const FileName: string): Boolean; override;
    function ProjectRemoveFileFrom(P: TSdProject; const FileName: string): Boolean; override;
    function SourceOf(const FileName: string): string; override;
    procedure ShowMessages; override;
    procedure ClearSearchResults; override;
    function Debug: TDebugController; override;
    procedure DebugSourceDirs(Dirs: TStrings); override;
    procedure DebugRun(const Exe, Params, Machine: string); override;
    procedure DebugAttach(Pid: Cardinal; const Machine: string); override;
    procedure BreakpointsChanged; override;
    procedure ResourcesWritten(const ResFile: string); override;
    procedure EditorOptionsChanged; override;
    procedure EnvironmentOptionsChanged; override;
    function StepMessage(Delta: Integer): Boolean; override;
    function TodoList: TSdTodoList; override;
    procedure TodoExpertsChanged; override;
    procedure TodoDropModule(Module: HMODULE); override;
    function TodoCanEdit(Item: TSdTodoItem): Boolean; override;
    procedure TodoChange(Item: TSdTodoItem; const NewComment: string); override;
    procedure TodoEdit(Item: TSdTodoItem); override;
    function TypeLibraryFile: string; override;
    function TypeLibraryUnit: string; override;
    function TypeLibraryUnitText: string; override;
    function OpenTypeLibrary(const FileName: string): Boolean; override;
    function CloseTypeLibrary: Boolean; override;
    function OpenVirtualFile(const FileName, FileSystem, Source: string; New, Activate: Boolean): TEditorPage; override;
    function OpenWithText(const FileName, FileSystem, Text: string; Activate: Boolean): TEditorPage; override;
    procedure StudioFiles(Files: TStrings); override;
    function StudioProposeRename(const FileName, Source: string; Pos: Integer; const NewName: string;
      out Summary, Problem: string): Boolean; override;
    function StudioStartTests(const ProjectFile, Test: string; out Problem: string): Boolean; override;
    function StudioAndroidProject(const ProjectFile: string): TSdProject; override;
    function StudioCheckAndroid(P: TSdProject; Messages: TStrings; out Summary: string): Boolean; override;
    function StudioRunAndroid(Debug: Boolean; Lines: TStrings): Boolean; override;
    function StudioAndroidGuide: string; override;
    function StudioAndroidLog(Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean; out Error: string): Boolean;
      override;
    function StudioTestsDone: Boolean; override;
    procedure StudioTestResults(Results: TStrings; out Summary: string); override;
    function StudioFromEditor(const FileName, S: string): string; override;
    function OpenPage(const FileName, FileSystem, Source: string; Load: TPageLoad; Activate: Boolean): TEditorPage;
  end;

function TOtaMainHost.MainForm: TCustomForm;
begin
  Result := FMain;
end;

function TOtaMainHost.MainMenu: TMainMenu;
begin
  Result := FMain.MainMenu;
end;

function TOtaMainHost.ActionList: TCustomActionList;
begin
  Result := FMain.ActionList;
end;

function TOtaMainHost.ImageList: TCustomImageList;
begin
  Result := FMain.Icons;
end;

{ Delphi 6's tool bars are one bar here (MainBar): each of their names finds it }
function TOtaMainHost.ToolBar(const Name: string): TToolBar;
var
  C: TComponent;
begin
  { D6's ToolsAPI names the custom, standard, debug, view and desktop tool bars;
    Delphi 6's adds the Internet and CORBA ones - here as their names }
  if SameText(Name, sCustomToolBar) or SameText(Name, sStandardToolBar) or SameText(Name, sDebugToolBar) or
    SameText(Name, sViewToolBar) or SameText(Name, sDesktopToolBar) or
    SameText(Name, 'InternetToolBar') or SameText(Name, 'CORBAToolBar') then
    Result := FMain.MainBar
  else
  begin
    C := FMain.FindComponent(Name);
    if C is TToolBar then
      Result := TToolBar(C)
    else
      Result := nil;
  end;
end;

function TOtaMainHost.StatusBar: TStatusBar;
begin
  Result := FMain.StatusBar;
end;

function TOtaMainHost.WizardMenu: TMenuItem;
begin
  Result := FMain.HelpMenu;
end;

function TOtaMainHost.WizardActions: TActionList;
begin
  Result := FMain.WizardActions;
end;

{ the enabled states as they are now (RunEnabled): an expert may have changed the page (its view,
  its file) in the same call }
function TOtaMainHost.ExecuteAction(const Name: string): Boolean;
var
  C: TComponent;
begin
  C := FMain.FindNamed(Name);
  Result := (C is TCustomAction) and FMain.RunEnabled(TCustomAction(C));
end;

{ as the VCL finds a shortcut (TActionList.IsShortCut, TMenu.IsShortCut): an action of the main
  window with the shortcut, enabled after its update, or a menu item of it without an action }
function TOtaMainHost.MenuShortCut(SC: TShortCut): Boolean;
var
  I: Integer;
  C: TComponent;
begin
  Result := False;
  if SC = 0 then
    Exit;
  for I := 0 to FMain.ComponentCount - 1 do
  begin
    C := FMain.Components[I];
    if C is TCustomAction then
    begin
      if (TCustomAction(C).ShortCut <> SC) and (TCustomAction(C).SecondaryShortCuts.IndexOfShortCut(SC) < 0) then
        Continue;
      TCustomAction(C).Update;
      Result := TCustomAction(C).Enabled;
    end
    else if (C is TMenuItem) and (TMenuItem(C).Action = nil) and (TMenuItem(C).ShortCut = SC) then
      Result := TMenuItem(C).Enabled;
    if Result then
      Exit;
  end;
end;

procedure TOtaMainHost.SwapSourceFormLater(Page: TEditorPage);
begin
  if FMain.HandleAllocated then
    PostMessage(FMain.Handle, WM_SDSWAPFORM, 0, LPARAM(Page));
end;

function TOtaMainHost.PageCount: Integer;
begin
  Result := FMain.PageCount;
end;

function TOtaMainHost.Pages(Index: Integer): TEditorPage;
begin
  Result := FMain.Pages[Index];
end;

function TOtaMainHost.ActivePage: TEditorPage;
begin
  Result := FMain.ActivePage;
end;

function TOtaMainHost.FindPage(const FileName: string): TEditorPage;
begin
  Result := FMain.FindPage(FileName);
  if (Result = nil) and (FileName <> '') then
    Result := FMain.FindPage(ExpandPathU(FileName));
end;

function TOtaMainHost.OpenFile(const FileName: string; Activate: Boolean): TEditorPage;
begin
  Result := FMain.OpenFile(FileName, Activate);
end;

function TOtaMainHost.OpenFileBehind(const FileName: string): TEditorPage;
begin
  Result := FMain.OpenFileBehind(FileName);
end;

function TOtaMainHost.PageHasTab(Page: TEditorPage): Boolean;
begin
  Result := FMain.FBehind.IndexOf(Page) < 0;
end;

{ a project, package or group in a group of its own: Delphi's default open procedure leaves the
  package create mode at 0 (only its File | Open command sets 1, a package beside the group) }
function TOtaMainHost.OpenAny(const FileName: string): Boolean;
begin
  Result := (FileName <> '') and FMain.OpenAny(ExpandPathU(FileName), omNewGroup);
end;

procedure TOtaMainHost.ShowPage(Page: TEditorPage);
begin
  FMain.ActivatePage(Page);
end;

procedure TOtaMainHost.ShowFileLine(const FileName: string; Line, Col: Integer);
begin
  FMain.ShowFileLine(FileName, Line, Col);
end;

function TOtaMainHost.ClosePage(Page: TEditorPage; Prompt: Boolean): Boolean;
begin
  Result := FMain.ClosePage(Page, Prompt);
end;

function TOtaMainHost.SavePage(Page: TEditorPage; AskName: Boolean): Boolean;
begin
  if AskName then
    Result := FMain.SaveDocAs(Page)
  else
    Result := FMain.SavePage(Page);
end;

function TOtaMainHost.RenamePage(Page: TEditorPage; const FileName: string): Boolean;
begin
  Result := FMain.RenamePage(Page, FileName, False);
end;

function TOtaMainHost.RenameProject(P: TSdProject; const FileName: string): Boolean;
begin
  Result := (P <> nil) and FMain.RenameProjectOnly(P, FileName);
end;

function TOtaMainHost.SaveProjectAs(P: TSdProject; const FileName: string): Boolean;
begin
  Result := (P <> nil) and FMain.SaveProjectAsName(P, FileName);
end;

{ File | Save All: the projects' modified options too, the group of several projects when it changed }
function TOtaMainHost.SaveAll: Boolean;
begin
  Result := FMain.SaveAllFiles;
end;

{ Delphi's Close All: the project group and every file }
function TOtaMainHost.CloseAll: Boolean;
begin
  Result := FMain.CloseAllFiles;
end;

function TOtaMainHost.ReloadPage(Page: TEditorPage): Boolean;
begin
  FMain.ReloadPage(Page);
  Result := True;
end;

function TOtaMainHost.NewItemsDialog: Boolean;
begin
  FMain.NewItems;
  Result := True;
end;

{ an expert's new module (IOTAModuleServices.CreateModule): into its files and the project as the
  IDE's New Form puts a form there, or an untitled page }
{ An expert's new module: made in memory - a page under its name, an untitled page when unnamed -,
  its files written when it is saved, as Delphi 6 writes a new module's (a file of its name that is
  there already stays as it is until then). }
function TOtaMainHost.NewModule(const FileName, Source, Dfm: string; Unnamed, AddToProject, ShowForm,
  ShowSource: Boolean): TEditorPage;
var
  Owner: TSdProject;
begin
  if AddToProject then
    Owner := FMain.FProject
  else
    Owner := nil;
  Result := NewModuleOf(Owner, FileName, Source, Dfm, Unnamed, ShowForm, ShowSource);
end;

{ ... into Owner's uses clause (a project of the group, active or not), with its form's
  CreateForm as the IDE's New Form puts it there }
function TOtaMainHost.NewModuleOf(Owner: TSdProject; const FileName, Source, Dfm: string; Unnamed, ShowForm,
  ShowSource: Boolean): TEditorPage;
var
  Src, N, C: string;
begin
  { nothing is written before the page is saved (Delphi 6's, measured): a named module is a page in
    memory under its name, modified, an unnamed one an untitled page }
  if Unnamed then
    FMain.NewUntitledPage(ExtractFileName(FileName), Source, Dfm)
  else
    FMain.NewUntitledPage(FileName, Source, Dfm, True);
  Result := FMain.ActivePage;
  if not Unnamed and (Owner <> nil) then
  begin
    if not DfmObjectHeader(Dfm, N, C) then
      N := '';
    if FMain.ProjectAddUnitTo(Owner, FileName, N) and (N <> '') and not Owner.IsPackage and
      EnvOptions.AutoCreateForms and (Pos('CLASS(TFRAME)', UpperCase(StringReplace(Source, ' ', '', [rfReplaceAll]))) = 0) then
    begin
      Src := FMain.SourceOf(Owner.FileName);
      DprAddCreateForm(Src, C, N);
      FMain.ProjectSourceChangedOf(Owner, Src);
    end;
  end;
  if (Result <> nil) and ShowForm and Result.HasForm then
    Result.ShowDesign(True);
end;

function TOtaMainHost.UniqueUnitName(const Prefix: string): string;
begin
  Result := FMain.UniqueUnitName(Prefix);
end;

function TOtaMainHost.UniqueRootName(const Prefix: string): string;
begin
  Result := FMain.UniqueRootName(Prefix);
end;

function TOtaMainHost.DefaultDir: string;
begin
  if FMain.FProject <> nil then
    Result := FMain.FProject.Dir
  else
    Result := IncludeTrailingPathDelimiter(GetCurrentDir);
end;

function TOtaMainHost.Project: TSdProject;
begin
  Result := FMain.FProject;
end;

function TOtaMainHost.ProjectGroup: TSdProjectGroup;
begin
  Result := FMain.FGroup;
end;

function TOtaMainHost.GroupProject(const FileName: string): TSdProject;
begin
  Result := FMain.FGroup.LoadedProjectOf(FileName);
end;

{ True when it is open then - also when its desktop made a package beside the group the active
  project }
function TOtaMainHost.OpenProject(const FileName: string; NewGroup: Boolean): Boolean;
begin
  if NewGroup then
    FMain.OpenProject(FileName, omNewGroup)
  else
    FMain.OpenProject(FileName, omAddToGroup);
  Result := FMain.ProjectIsOpen(FileName);
end;

procedure TOtaMainHost.ActivateProject(const FileName: string);
begin
  FMain.ActivateProject(FileName);
end;

procedure TOtaMainHost.AddNewProject;
begin
  FMain.AddNewProject;
end;

procedure TOtaMainHost.AddExistingProject;
begin
  FMain.AddExistingProject;
end;

{ IOTAProjectGroup.RemoveProject: Remove Project without the Project Manager's question, the project
  kept beside the group (Delphi 6's) }
procedure TOtaMainHost.RemoveGroupProject(const FileName: string);
begin
  FMain.RemoveGroupProject(FileName, False, True);
end;

{ the project group with every project and file (Delphi's IOTAModule.Close of the group); the
  user is asked about unsaved files also when an expert forces the close: nothing is lost without
  the user's answer }
function TOtaMainHost.CloseProject(Force: Boolean): Boolean;
begin
  Result := FMain.CloseGroup;
end;

function TOtaMainHost.CompileProject(P: TSdProject; Mode: TOTACompileMode; Wait, ClearMessages: Boolean): Boolean;
var
  Before: Boolean;
begin
  Before := FMain.FCompileNoWait;
  FMain.FCompileNoWait := not Wait;
  try
    case Mode of
      cmOTABuild:
        Result := FMain.CompileProject(P, True, False, False);
      cmOTACheck:
        Result := FMain.CompileProject(P, False, False, True);
    else
      Result := FMain.CompileProject(P, False, False, False);
    end;
  finally
    FMain.FCompileNoWait := Before;
  end;
end;

procedure TOtaMainHost.EditProjectOptions(P: TSdProject);
begin
  FMain.ShowProjectOptionsOf(P, 0);
end;

{ IOTAModule.CloseModule of a project: Delphi's closed project - it stays in the group }
function TOtaMainHost.CloseGroupProject(const FileName: string; Force: Boolean): Boolean;
begin
  Result := FMain.CloseGroupProject(FileName, Force);
end;

{ the project modified (written when it is saved); the active project's options applied once, at the next
  idle (an expert sets many in a row), another project's at once - code insight follows when it works for
  that project }
procedure TOtaMainHost.ProjectOptionsChanged(P: TSdProject);
begin
  P.OptionsChanged;
  if P = FMain.FProject then
    FMain.FOtaProjectOptions := True
  else if P = FMain.FCIProject then
    FMain.ConfigureCodeInsight;
end;

function TOtaMainHost.ProjectAddFile(const FileName: string): Boolean;
begin
  Result := ProjectAddFileTo(FMain.FProject, FileName);
end;

function TOtaMainHost.ProjectRemoveFile(const FileName: string): Boolean;
begin
  Result := ProjectRemoveFileFrom(FMain.FProject, FileName);
end;

{ a unit, or a resource script (its $R, as Delphi's AddFile of a .rc) }
function TOtaMainHost.ProjectAddFileTo(P: TSdProject; const FileName: string): Boolean;
begin
  if SameText(ExtractFileExt(FileName), '.rc') then
    Result := (P <> nil) and FMain.ProjectAddResScriptTo(P, FileName)
  else
    Result := (P <> nil) and SameText(ExtractFileExt(FileName), '.pas') and
      FMain.ProjectAddUnitTo(P, FileName, UnitFormName(FileName));
end;

function TOtaMainHost.ProjectRemoveFileFrom(P: TSdProject; const FileName: string): Boolean;
var
  U: TProjectUnit;
begin
  Result := False;
  if P = nil then
    Exit;
  U := P.FindUnit(FileName);
  if U = nil then
    U := P.FindResScript(FileName);
  Result := U <> nil;
  if Result then
    FMain.RemoveProjectUnitOf(P, U);
end;

function TOtaMainHost.SourceOf(const FileName: string): string;
begin
  Result := FMain.SourceOf(FileName);
end;

procedure TOtaMainHost.StudioFiles(Files: TStrings);
begin
  FMain.FRefs.RefactorFiles(Files);
end;

{ Rename as Refactor | Rename plans it, for a place and a name given: shown in the Refactorings view }
function TOtaMainHost.StudioProposeRename(const FileName, Source: string; Pos: Integer; const NewName: string;
  out Summary, Problem: string): Boolean;
var
  R: TRefactoring;
begin
  Result := False;
  Summary := '';
  R := nil;
  FMain.FRefs.RefBegin;
  try
    R := FMain.FRefs.RefNew(FileName, Source);
    if not FMain.FRefs.RefRenameAt(R, FileName, Source, Pos, NewName, Problem) then
    begin
      if Problem = '' then
        Problem := 'The rename could not be planned.';
      Exit;
    end;
    if not FMain.FRefs.RefFinishAndShow(R, Problem) then
      Exit;
    Summary := FMain.FRefs.View.Summary;
    Result := True;
  finally
    FMain.FRefs.RefEnd;
    R.Free;
  end;
end;

function TOtaMainHost.StudioStartTests(const ProjectFile, Test: string; out Problem: string): Boolean;
begin
  Result := FMain.FTests.StartForExpert(ProjectFile, Test, Problem);
end;

function TOtaMainHost.StudioAndroidProject(const ProjectFile: string): TSdProject;
begin
  if ProjectFile = '' then
    Result := FMain.FProject
  else
  begin
    Result := FMain.ProjectOfFile(ProjectFile);
    if (Result <> nil) and not SameText(Result.FileName, ProjectFile) then
      Result := nil;
  end;
  if not IsAndroid(Result) then
    Result := nil;
end;

function TOtaMainHost.StudioCheckAndroid(P: TSdProject; Messages: TStrings; out Summary: string): Boolean;
var
  Job: TSdBuildJob;
begin
  Job := TSdBuildJob.Create(FMain.FBuilder, P);
  try
    Result := Job.CheckAndroid(Messages, Summary);
  finally
    Job.Free;
  end;
end;

function TOtaMainHost.StudioRunAndroid(Debug: Boolean; Lines: TStrings): Boolean;
var
  I: Integer;
begin
  Result := FMain.RunOnDevice(Debug);
  for I := 0 to FMain.FCompiler.MessageCount - 1 do
    Lines.Add(FMain.FCompiler.Messages[I].Text);
end;

function TOtaMainHost.StudioAndroidGuide: string;
begin
  Result := FMain.InstalledDocument('ANDROID.md');
  if not FileExistsU(Result) then Result := '';
end;

function TOtaMainHost.StudioAndroidLog(Lines: TStrings; MaxLines: Integer; ProgramOnly: Boolean;
  out Error: string): Boolean;
begin
  Result := LogcatLines(FMain.FLogcatHost, Lines, MaxLines, ProgramOnly, Error);
end;

function TOtaMainHost.StudioTestsDone: Boolean;
begin
  Result := not FMain.FTests.Busy;
end;

procedure TOtaMainHost.StudioTestResults(Results: TStrings; out Summary: string);
begin
  FMain.FTests.ExpertResults(Results, Summary);
end;

function TOtaMainHost.StudioFromEditor(const FileName, S: string): string;
begin
  Result := EditorToAnsi(S, FMain.SourceEncoding(FileName));
end;

procedure TOtaMainHost.ShowMessages;
begin
  FMain.ShowBottom(BT_MESSAGES);
end;

procedure TOtaMainHost.ClearSearchResults;
begin
  FMain.ClearSearchResults;
end;

function TOtaMainHost.Debug: TDebugController;
begin
  Result := FMain.FDebug;
end;

procedure TOtaMainHost.DebugSourceDirs(Dirs: TStrings);
begin
  FMain.DebugSourceDirs(Dirs);
end;

{ Delphi 6's IOTADebuggerServices.CreateProcess (measured): the program loaded and stopped at its main
  block's begin - the entry, when its line has debug information }
procedure TOtaMainHost.DebugRun(const Exe, Params, Machine: string);
var
  Dirs: TStringList;
  Error: string;
begin
  if FMain.FDebug.Active then
    Exit;
  { on another machine Exe is its path there (Delphi 6's RemoteHost) }
  if (Machine <> '') and not FMain.FDebug.UseMachine(Machine, Exe, Error) then
    Exit;
  Dirs := TStringList.Create;
  try
    FMain.PrepareDebug(Dirs);
    FMain.FDebug.Run(Exe, Params, ExtractFilePath(Exe), Dirs, True);
  finally
    Dirs.Free;
  end;
end;

procedure TOtaMainHost.DebugAttach(Pid: Cardinal; const Machine: string);
begin
  FMain.AttachTo(Pid, Machine);
end;

procedure TOtaMainHost.BreakpointsChanged;
begin
  FMain.FDebug.BreakpointsChanged;
end;

{ the Resources view shows the file again once the expert's command is over: several entries
  written by one command fill it once }
procedure TOtaMainHost.ResourcesWritten(const ResFile: string);
var
  R: TSdResources;
begin
  R := FMain.FRes.View.Resources;
  if (R <> nil) and SameText(R.ResFile, ResFile) then
    FMain.FResWritten := True;
end;

{ into the settings at once; the file written and the editors changed once, at the next idle }
procedure TOtaMainHost.EditorOptionsChanged;
begin
  SaveEditorOptions(Settings);
  FMain.FOtaEditorOptions := True;
end;

procedure TOtaMainHost.EnvironmentOptionsChanged;
begin
  FMain.FOtaEnvOptions := True;
end;

function TOtaMainHost.StepMessage(Delta: Integer): Boolean;
begin
  Result := FMain.StepMessage(Delta);
end;

function TOtaMainHost.TodoList: TSdTodoList;
begin
  Result := FMain.FTodo;
end;

procedure TOtaMainHost.TodoExpertsChanged;
begin
  FMain.TodoExpertsChanged;
end;

procedure TOtaMainHost.TodoDropModule(Module: HMODULE);
begin
  FMain.TodoDropModule(Module);
end;

function TOtaMainHost.TodoCanEdit(Item: TSdTodoItem): Boolean;
begin
  Result := FMain.TodoCanEdit(Item);
end;

procedure TOtaMainHost.TodoChange(Item: TSdTodoItem; const NewComment: string);
begin
  FMain.ChangeTodoComment(Item, NewComment);
end;

procedure TOtaMainHost.TodoEdit(Item: TSdTodoItem);
begin
  FMain.EditTodo(Item);
end;

function TOtaMainHost.TypeLibraryFile: string;
begin
  Result := FMain.FTypeLibView.FileName;
end;

function TOtaMainHost.TypeLibraryUnit: string;
begin
  Result := '';
  if FMain.FTypeLibView.TypeLib = nil then
    Exit;
  try
    Result := TypeLibUnitName(FMain.FTypeLibView.TypeLib);
  except
    Result := '';
  end;
end;

function TOtaMainHost.TypeLibraryUnitText: string;
var
  Imp: TTLBImport;
  Main: string;
  I: Integer;
begin
  Result := '';
  if FMain.FTypeLibView.TypeLib = nil then
    Exit;
  Imp := TypeLibTextImport;
  try
    try
      Main := Imp.Import(FMain.FTypeLibView.TypeLib);
      for I := 0 to Imp.Count - 1 do
        if SameText(Imp.UnitName(I), Main) then
          Result := SystemToIde(Imp.Source(I));
    except
      Result := '';
    end;
  finally
    Imp.Free;
  end;
end;

function TOtaMainHost.OpenTypeLibrary(const FileName: string): Boolean;
begin
  Result := FMain.OpenTypeLibrary(FileName);
end;

{ the library's module goes (its notifiers told Destroyed), the view is emptied and hidden }
function TOtaMainHost.CloseTypeLibrary: Boolean;
var
  F: string;
begin
  Result := True;
  F := FMain.FTypeLibView.FileName;
  if F = '' then
    Exit;
  OtaFileNotification(ofnFileClosing, F);
  OtaModules.Forget(F);
  FMain.FTypeLibView.Clear;
  FMain.FDock.HidePanel(FMain.FTypeLibPanel);
end;

{ a page of a file of an expert's file system (IOTACreator.GetFileSystem): read through it, or a
  new one of Source written through it when it is saved - no file of the disk: not among the
  recent files, not in a desktop. An error of the file system reaches the expert. }
function TOtaMainHost.OpenVirtualFile(const FileName, FileSystem, Source: string; New, Activate: Boolean): TEditorPage;
begin
  if New then
    Result := OpenPage(FileName, FileSystem, Source, plNew, Activate)
  else
    Result := OpenPage(FileName, FileSystem, '', plRead, Activate);
end;

function TOtaMainHost.OpenWithText(const FileName, FileSystem, Text: string; Activate: Boolean): TEditorPage;
begin
  Result := OpenPage(FileName, FileSystem, Text, plText, Activate);
end;

{ a page of a file of FileSystem made as Load says (plText: a file of the disk too, FileSystem ''),
  unless one is open }
function TOtaMainHost.OpenPage(const FileName, FileSystem, Source: string; Load: TPageLoad;
  Activate: Boolean): TEditorPage;
var
  Name: string;
begin
  if FileSystem = '' then
    Name := ExpandPathU(FileName)
  else
    Name := FileName;
  Result := FMain.FindPage(Name);
  if Result = nil then
  begin
    if not OtaFileNotification(ofnFileOpening, Name) then
      Exit;
    Result := TEditorPage.Create(FMain);
    FMain.AddPageTab(Result);
    try
      case Load of
        plNew:
          begin
            Result.NewFile(Name, Source, '', True);
            Result.FileSystem := FileSystem;
          end;
        plText:
          Result.LoadWithText(Name, FileSystem, Source);
      else
        Result.LoadFromFileSystem(Name, FileSystem);
      end;
    except
      FMain.FreePage(Result);
      raise;
    end;
    FMain.AdoptPage(Result, Name, Activate);
  end;
  if Activate then
    FMain.ActivatePage(Result);
end;

{ ---------------------------------------------------------------- the To-Do List's host }

type
  { what the To-Do List (SdTodoView) asks of the IDE: the items' files, the project, and the
    experts' To-Do managers, called while the list is locked (FTodoLock: no refresh meanwhile) }
  TTodoMainHost = class(TTodoHost)
  private
    FMain: TAppBuilder;
  public
    function CanEdit(Item: TSdTodoItem): Boolean; override;
    function HasProject: Boolean; override;
    procedure Add; override;
    procedure Edit(Item: TSdTodoItem); override;
    procedure ChangeComment(Item: TSdTodoItem; const NewComment: string); override;
    procedure OpenSource(Item: TSdTodoItem); override;
    function ExpertQuery(Item: TSdTodoItem; Action: TSdTodoAction): Boolean; override;
    procedure ExpertCommand(Item: TSdTodoItem; Action: TSdTodoAction); override;
    function ExpertDrawImage(Item: TSdTodoItem; Canvas: TCanvas; const R: TRect): Boolean; override;
    procedure ExpertsChanged; override;
  end;

{ ---------------------------------------------------------------- the File Explorer's host }

type
  TFileExpMainHost = class(TFileExplorerHost)
  private
    FMain: TAppBuilder;
  public
    function ProjectFolder: string; override;
    function ActiveFile: string; override;
    function FileState(const FileName: string): TFxFileStates; override;
    function HasOpenFiles(const Folder: string): Boolean; override;
    function CanAddToProject(const FileName: string): Boolean; override;
    procedure AddToProject(const FileName: string); override;
    procedure OpenFile(const FileName: string); override;
    procedure RenameUnit(const FileName: string); override;
    procedure Renamed(const OldName, NewName: string; Folder: Boolean); override;
    procedure FindInFolder(const Folder: string); override;
  end;

function TFileExpMainHost.ProjectFolder: string;
begin
  if FMain.FProject <> nil then
    Result := ExcludeTrailingPathDelimiter(FMain.FProject.Dir)
  else
    Result := '';
end;

function TFileExpMainHost.ActiveFile: string;
var
  P: TEditorPage;
begin
  P := FMain.ActivePage;
  if (P <> nil) and not P.Untitled then
    Result := P.FileName
  else
    Result := '';
end;

function TFileExpMainHost.FileState(const FileName: string): TFxFileStates;
begin
  Result := FMain.FileExpState(FileName);
end;

function TFileExpMainHost.HasOpenFiles(const Folder: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to FMain.FPages.Count - 1 do
    if PathIsUnder(FMain.Pages[I].FileName, Folder) then
      Exit;
  Result := False;
end;

{ a unit or a resource script the active project does not have yet }
function TFileExpMainHost.CanAddToProject(const FileName: string): Boolean;
var
  P: TSdProject;
begin
  P := FMain.FProject;
  Result := (P <> nil) and IsProjectAddable(FileName) and (P.FindUnit(FileName) = nil) and (P.FindResScript(FileName) = nil);
end;

procedure TFileExpMainHost.AddToProject(const FileName: string);
begin
  FMain.AddFileToProject(FileName);
end;

procedure TFileExpMainHost.OpenFile(const FileName: string);
begin
  FMain.OpenAny(FileName);
end;

{ the unit's code shown, then Refactor | Rename Unit on it }
procedure TFileExpMainHost.RenameUnit(const FileName: string);
var
  P: TEditorPage;
begin
  P := FMain.OpenFile(FileName, True);
  if P = nil then
    Exit;
  P.ShowDesign(False);
  FMain.aRefRenameUnit.Execute;
end;

procedure TFileExpMainHost.Renamed(const OldName, NewName: string; Folder: Boolean);
begin
  FMain.FileExpRenamed(OldName, NewName, Folder);
end;

{ Search | Find in Files, the folder and those below it chosen in the dialog }
procedure TFileExpMainHost.FindInFolder(const Folder: string);
begin
  FMain.FFindFiles.Where := 2;
  FMain.FFindFiles.Directory := Folder;
  FMain.FFindFiles.Recurse := True;
  FMain.DoFindInFiles;
end;

{ ---------------------------------------------------------------- the Bookmarks view's host }

type
  TBookmarkMainHost = class(TBookmarkHost)
  private
    FMain: TAppBuilder;
  public
    procedure GetPages(Pages: TList); override;
    function ActivePage: TEditorPage; override;
    procedure ShowPage(Page: TEditorPage); override;
    procedure ShowStatus(const Text: string); override;
  end;

procedure TBookmarkMainHost.GetPages(Pages: TList);
var
  I: Integer;
begin
  for I := 0 to FMain.FDocs.Count - 1 do
    if TObject(FMain.FDocs[I]) is TEditorPage then
      Pages.Add(FMain.FDocs[I]);
end;

function TBookmarkMainHost.ActivePage: TEditorPage;
begin
  Result := FMain.ActivePage;
end;

procedure TBookmarkMainHost.ShowPage(Page: TEditorPage);
begin
  FMain.NavMark;
  FMain.ActivatePage(Page);
  FMain.ShowPageCode(Page);
end;

procedure TBookmarkMainHost.ShowStatus(const Text: string);
begin
  FMain.FServices.ShowStatus(Text);
end;

{ ---- the Logcat view's host ---- }

type
  TLogcatMainHost = class(TLogcatHost)
  private
    FMain: TAppBuilder;
  public
    function AdbExe: string; override;
    function Device(out Error: string): string; override;
    function ProgramPackage: string; override;
    procedure ShowStatus(const Text: string); override;
  end;

function TLogcatMainHost.AdbExe: string;
begin
  Result := SdDroidBuild.AdbExe;
end;

function TLogcatMainHost.Device(out Error: string): string;
begin
  Result := AdbTarget(AdbExe, Settings.ReadString('Android', 'Device', ''), Error);
end;

function TLogcatMainHost.ProgramPackage: string;
begin
  if (FMain.FProject <> nil) and (FMain.FProject.Platform = spAndroid) then Result := AndroidPackage(FMain.FProject)
  else Result := '';
end;

procedure TLogcatMainHost.ShowStatus(const Text: string);
begin
  if FMain.FLogcatPanel <> nil then FMain.FLogcatPanel.StatusText := Text;
end;

function TTodoMainHost.CanEdit(Item: TSdTodoItem): Boolean;
begin
  Result := FMain.TodoCanEdit(Item);
end;

function TTodoMainHost.HasProject: Boolean;
begin
  Result := FMain.FProject <> nil;
end;

procedure TTodoMainHost.Add;
begin
  FMain.AddProjectTodo;
end;

procedure TTodoMainHost.Edit(Item: TSdTodoItem);
begin
  FMain.EditTodo(Item);
end;

procedure TTodoMainHost.ChangeComment(Item: TSdTodoItem; const NewComment: string);
begin
  FMain.ChangeTodoComment(Item, NewComment);
end;

procedure TTodoMainHost.OpenSource(Item: TSdTodoItem);
begin
  FMain.FServices.OpenFileAt(Item.FileName, Item.Line, 1);
end;

function TTodoMainHost.ExpertQuery(Item: TSdTodoItem; Action: TSdTodoAction): Boolean;
begin
  Inc(FMain.FTodoLock);
  try
    Result := OtaTodoAction(Item, Action);
  finally
    FMain.TodoUnlock;
  end;
end;

procedure TTodoMainHost.ExpertCommand(Item: TSdTodoItem; Action: TSdTodoAction);
begin
  FMain.TodoExpertCommand(Item, Action);
end;

function TTodoMainHost.ExpertDrawImage(Item: TSdTodoItem; Canvas: TCanvas; const R: TRect): Boolean;
begin
  Inc(FMain.FTodoLock);
  try
    Result := OtaTodoDrawImage(Item, Canvas, R);
  finally
    FMain.TodoUnlock;
  end;
end;

procedure TTodoMainHost.ExpertsChanged;
begin
  FMain.TodoExpertsChanged;
end;

{ ---------------------------------------------------------------- TMainServices }

function TMainServices.CodeInsight: TCodeInsight;
begin
  Result := FMain.FCodeInsight;
end;

{ the C++ provider's host services: the include folders and macros the project builds with, and
  where the C++Builder tools (cpp32) are }
procedure TMainServices.CppIndexDirs(Dirs: TStrings);
begin
  FMain.CppIncludeDirs(FMain.FProject, Dirs);
end;

procedure TMainServices.CppIndexDefines(Defines: TStrings);
var
  P: TSdProject;
begin
  Defines.Clear;
  P := FMain.FProject;
  if P <> nil then
  begin
    Defines.Add(P.CppMacro('USERDEFINES'));
    Defines.Add(P.CppMacro('SYSDEFINES'));
    { an Android project: the editor's C++ Error Insight scans the Android refusals (SdCppDiag) instead of running bcc32 }
    if P.Platform = spAndroid then Defines.Add('ANDROID');
  end;
end;

function TMainServices.CppToolRoot: string;
begin
  Result := ExcludeTrailingPathDelimiter(DelphiRoot);
end;

function TMainServices.ProjectExeBase: string;
begin
  if FMain.FProject <> nil then
    Result := ChangeFileExt(FMain.FProject.ExeName, '')
  else
    Result := '';
end;

procedure TMainServices.OpenFileAt(const FileName: string; Line, Col: Integer);
begin
  FMain.ShowFileLine(FileName, Line, Col);
end;

procedure TMainServices.PageChanged(Page: TEditorPage);
begin
  if FMain.FClosing or FMain.FInPageChanged then
    Exit;
  FMain.FInPageChanged := True;
  try
    if Page = FMain.ActivePage then
    begin
      FMain.UpdateStatus;
      FMain.PageViewChanged(Page);
      OtaModules.PageViewChanged(Page);
    end;
    if Page = FMain.FErrorPage then
      FMain.CheckErrorLine;
    FMain.StructTimer.Enabled := False;
    FMain.StructTimer.Enabled := True;
  finally
    FMain.FInPageChanged := False;
  end;
end;

{ a form renamed in its designer: every project of the group whose unit it is follows - its
  CreateForm line and the form's comment in its uses clause (a unit of two projects: both) }
procedure TMainServices.FormRenamed(Page: TEditorPage; const OldName, NewName, OldClass, NewClass: string);
var
  Src, Rel: string;
  U: TProjectUnit;
  P: TSdProject;
  Owners: TList;
  I: Integer;
  Changed: Boolean;
begin
  if not FMain.FClosing then
    OtaModules.ComponentRenamed(Page, OldName, NewName);
  Changed := False;
  Owners := TList.Create;
  try
    FMain.FGroup.OwnersOf(Page.FileName, Owners);
    for I := 0 to Owners.Count - 1 do
    begin
      P := TSdProject(Owners[I]);
      U := P.FindUnit(Page.FileName);
      if U = nil then
        Continue;
      Src := FMain.SourceOf(P.FileName);
      DprRenameCreateForm(Src, OldClass, OldName, NewClass, NewName);
      if FMain.ProjectSourceName(P, U.FileName, Rel) then
        DprAddUnit(Src, U.Name, Rel, NewName);
      FMain.SetProjectSourceOf(P, Src);
      Changed := True;
    end;
  finally
    Owners.Free;
  end;
  if Changed then
    FMain.RefreshProjectTree;
end;

function TMainServices.EvaluateForTip(const Expr: string; out V: TDbgVar): Boolean;
begin
  Result := FMain.FDebug.TipValue(Expr, V);
end;

function TMainServices.ChildrenForTip(const Expr: string; out Vars: TDbgVarArray): Boolean;
begin
  Result := FMain.FDebug.TipChildren(Expr, Vars);
end;

procedure TMainServices.ToggleBreakpoint(Page: TEditorPage; Line: Integer);
begin
  FMain.SyncBreakpoints(Page);
{$IFDEF RAD6}
  { the file of the editor the gutter is in: a C++ page's header tab has its own }
  FMain.FDebug.ToggleBreakpoint(Page.CodeFile, Line);
{$ELSE}
  FMain.FDebug.ToggleBreakpoint(Page.FileName, Line);
{$ENDIF}
  FMain.RefreshBreakMarkers(Page);
end;

procedure TMainServices.RefreshBreakMarkers(Page: TEditorPage);
begin
  FMain.RefreshBreakMarkers(Page);
end;

procedure TMainServices.ShowMessage(const Text: string);
begin
  FMain.AddMessage(Text, nil);
  FMain.ShowBottom(BT_MESSAGES);
end;

procedure TMainServices.ShowStatus(const Text: string);
begin
  FMain.StatusBar.Panels[spMessage].Text := Text;
end;

{ the menu's PopupComponent is the editor control, as when the VCL pops up a control's menu
  (experts look at it) }
procedure TMainServices.EditorContextMenu(Page: TEditorPage; const ScreenPt: TPoint);
begin
  FMain.EditorLocalMenu.PopupComponent := FMain.FEditWindow;
  FMain.EditorLocalMenu.Popup(ScreenPt.X, ScreenPt.Y);
end;

{ the page of a form becomes the visible one because a design window of that form was
  activated; the keyboard stays where it is }
{ the key mapping's commands that are the IDE's: its menu commands; Read / Write Block (Delphi's
  Ctrl+K R / W) a file into the text at the caret, the block into a file }
{ the project of Page's file (Delphi's rule: TSdProjectGroup.ProjectForFile); no page: the active one }
function TMainServices.PageProject(Page: TEditorPage): TSdProject;
begin
  if Page <> nil then
    Result := FMain.FGroup.ProjectForFile(Page.FileName)
  else
    Result := FMain.FProject;
end;

function TMainServices.AncestorDfms(Page: TEditorPage; const ClassName: string; Dfms: TStrings): Boolean;
begin
  Result := FMain.AncestorDfms(ClassName, Dfms, PageProject(Page));
end;

function TMainServices.FormBase(Page: TEditorPage; const ClassName: string; Dfms: TStrings): string;
begin
  if not FMain.AncestorDfms(ClassName, Dfms, PageProject(Page), @Result) then
    Result := '';
end;

function TMainServices.FormUnitName(Page: TEditorPage; const ClassName: string): string;
var
  Pas, Dfm: string;
begin
  Result := '';
  if FMain.FindFormClass(ClassName, PageProject(Page), Pas, Dfm) then
    Result := FSGetUnitName(Pas);
end;

{ "Chart.hpp", or "Ccalendr.h" for a C++Builder sample component, whose unit is a C++ one
  with a .h - found in the project's and C++Builder's include folders }
function TMainServices.CppUnitHeader(const UnitName: string): string;
var
  Dirs: TStringList;
begin
  if UnitName = '' then
  begin
    Result := '';
    Exit;
  end;
  Dirs := TStringList.Create;
  try
    FMain.CppIncludeDirs(FMain.FProject, Dirs);
    Result := CppHeaderName(UnitName, Dirs);
  finally
    Dirs.Free;
  end;
end;

{ the project's icon (SdProject.ProgramIconOf: one Project Options gave it, else MAINICON of its .res);
  the key changes with the project and with its icon }
function TMainServices.ProgramIconKey(Page: TEditorPage): string;
var
  P: TSdProject;
begin
  P := PageProject(Page);
  if P = nil then
    Result := '|'
  else
    Result := P.FileName + '|' + P.IconKey;
end;

function TMainServices.ProgramIcon(Page: TEditorPage): string;
begin
  Result := ProgramIconOf(PageProject(Page));
end;

{ the header the compile gives a Win32 program (TSdProject.HeaderVersion: 0 - the linker's 4.0 - or
  5.1 below 6.0); a library's or a package's forms run in a host whose header is not known here: the
  one of today's programs }
function TMainServices.OldProgramHeader(Page: TEditorPage): Boolean;
var
  P: TSdProject;
  Major, Minor: Word;
begin
  P := PageProject(Page);
  Result := False;
  if (P = nil) or (P.Platform <> spWin32) or P.IsLibrary or P.IsPackage then
    Exit;
  P.HeaderVersion(Major, Minor);
  Result := Major < 6;
end;

function TMainServices.DiagramBar: TWinControl;
begin
  Result := FMain.DiagramBar;
end;

function TMainServices.HistoryBar: TWinControl;
begin
  Result := FMain.FileHistoryBar;
end;

function TMainServices.DesignerBar: TWinControl;
begin
  Result := FMain.DesignerBar;
end;

{ the code view's bar: the Refactor drop-down }
function TMainServices.CodeBar: TWinControl;
begin
  Result := FMain.CodeBar;
end;

function TMainServices.SqlBar: TWinControl;
begin
  Result := FMain.SqlBar;
end;

function TMainServices.SqlCompletions(Page: TEditorPage; List: TCIItemList; var Start: Integer): Boolean;
begin
  Result := FMain.FData.Completions(Page, List, Start);
end;

function TMainServices.MinimapBar: TWinControl;
begin
  Result := FMain.MinimapBar;
end;

{ Undo and Redo of the code and design views: the Edit menu's actions }
function TMainServices.UndoBar: TWinControl;
begin
  Result := FMain.UndoBar;
end;

{ Environment Options | Designer | Categories shown as: the palette bar's categories as a drop-down list (0) or as
  tabs (1, and a value it does not know) }
function PaletteCategoryStyle: TPaletteCategories;
begin
  if DesignEnv.PaletteCategories = 0 then Result := pgList else Result := pgTabs;
end;

{ none while Environment Options | Designer | Show palette bar is off: the design view's second bar hidden; its
  categories as Categories shows them }
function TMainServices.PaletteBar: TWinControl;
begin
  FMain.FPaletteBar.Categories := PaletteCategoryStyle;
  if DesignEnv.ShowPaletteBar then Result := FMain.FPaletteBar else Result := nil;
end;

function TMainServices.ViewTabsMenu: TPopupMenu;
begin
  Result := FMain.ViewTabsPopup;
end;

function TMainServices.ViewTabsAtRight: Boolean;
begin
  Result := FMain.FViewTabsRight;
end;

{ the History tab's menu: the timeline's commands on its list, the diff's on its windows (HistoryMenuPopup) }
procedure TMainServices.HistoryViewMade(View: TSdHistoryView);
begin
  View.Timeline.PopupMenu := FMain.HistoryMenu;
  View.DiffWindow.PopupMenu := FMain.HistoryMenu;
  View.SideWindow.PopupMenu := FMain.HistoryMenu;
end;

function TMainServices.NavigationBar: TWinControl;
begin
  Result := FMain.FNavBar;
end;

function TMainServices.ZoomBar: TWinControl;
begin
  Result := FMain.ZoomBar;
end;

procedure TMainServices.PageBarChanged(Page: TEditorPage);
begin
  if not FMain.FClosing and (Page = FMain.ActivePage) then
  begin
    FMain.ArrangePageBar(Page);
    FMain.FNavBar.Follow(Page, False);
  end;
end;

procedure TMainServices.ErrorsChanged(Page: TEditorPage);
begin
  if not FMain.FClosing and (Page = FMain.ActivePage) then
    FMain.UpdateStatus;
end;

procedure TMainServices.PageEdited(Page: TEditorPage; Position, LinesAdded: Integer);
begin
  Inc(FMain.FTodoEdits);
  if FMain.FBookmarkView <> nil then
    FMain.FBookmarkView.MarkStale;
  if not FMain.FClosing then
    OtaModules.PageEdited(Page, Position, LinesAdded);
end;

procedure TMainServices.BookmarksChanged(Page: TEditorPage);
begin
  if FMain.FBookmarkView <> nil then
    FMain.FBookmarkView.MarkStale;
end;

procedure TMainServices.ComponentRenamed(Page: TEditorPage; const OldName, NewName: string);
begin
  if FMain.FClosing then
    Exit;
  OtaModules.ComponentRenamed(Page, OldName, NewName);
  FMain.QueueInheritRename(Page, OldName, NewName);
end;

procedure TMainServices.EditorZoomed(Page: TEditorPage);
begin
  FMain.ApplyZoom;
end;

function TMainServices.CIInvoke(Page: TEditorPage; Key: Char; Pos: Integer): Boolean;
begin
  Result := OtaCIInvoke(Page, Key, Pos);
end;

function TMainServices.CIOwnAllowed(Page: TEditorPage): Boolean;
begin
  Result := OtaCIOwnAllowed(Page);
end;

function TMainServices.CIKeyDown(Page: TEditorPage; var Key: Word; Shift: TShiftState): Boolean;
begin
  Result := OtaCIKeyDown(Page, Key, Shift);
end;

function TMainServices.CIKeyPress(Page: TEditorPage; var Key: Char): Boolean;
begin
  Result := OtaCIKeyPress(Page, Key);
end;

procedure TMainServices.CIChanged(Page: TEditorPage);
begin
  OtaCIChanged(Page);
end;

procedure TMainServices.CICancel(Page: TEditorPage);
begin
  OtaCICancel(Page);
end;

procedure TMainServices.InlineChanged(Page: TEditorPage; Inserted: Boolean);
begin
  OtaEditorChanged(Page, Inserted);
end;

procedure TMainServices.InlineTyped(Page: TEditorPage; Enter: Boolean);
begin
  OtaEditorTyped(Page, Enter);
end;

procedure TMainServices.InlinePlaced(Page: TEditorPage; Changed: Boolean);
begin
  OtaEditorPlaced(Page, Changed);
end;

function TMainServices.InlineKey(Page: TEditorPage; Key: Word; Shift: TShiftState): Boolean;
begin
  Result := OtaEditorKey(Page, Key, Shift);
end;

procedure TMainServices.InlineTrigger(Page: TEditorPage);
begin
  OtaEditorTrigger(Page);
end;

procedure TMainServices.InlineAnswer(Page: TEditorPage; const Text: string);
begin
  OtaEditorAnswer(Page, Text);
end;

procedure TMainServices.PreviewViewMade(View: TSdRichView);
begin
  View.PopupMenu := FMain.PreviewMenu;
end;

procedure TMainServices.DiagramViewMade(View: TSdDiagramView);
begin
  View.PopupMenu := FMain.DiagramPopup;
end;

function TMainServices.UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph;
begin
  Result := FMain.UnitGraph(FileName, Focus);
end;

function TMainServices.DiagramForeignUnits: Boolean;
begin
  Result := FMain.FDiagramForeign;
end;

procedure TMainServices.QuickFixMenu(Page: TEditorPage; const ScreenPt: TPoint);
begin
  FMain.ShowQuickFixMenu(Page, ScreenPt);
end;

function TMainServices.LensCache: TLensCache;
begin
  Result := FMain.FLensCache;
end;

function TMainServices.TypeModel(const FileName: string): TCIBrowseModel;
begin
  Result := FMain.TypeModel(FileName);
end;

procedure TMainServices.OverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
begin
  FMain.ShowOverrideMenu(Page, Line, ScreenPt);
end;

procedure TMainServices.TestMarkMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
begin
  FMain.FTests.MarkClick(Page, Line, ScreenPt);
end;

function TMainServices.TestMarkNote(Page: TEditorPage; Line: Integer): string;
begin
  Result := FMain.FTests.MarkNote(Page, Line);
end;

procedure TMainServices.TestMarksWanted;
begin
  FMain.FTests.Wanted;
end;

procedure TMainServices.PageSaved(Page: TEditorPage);
begin
  FMain.FFormMapStale := True; // its form may be of another class now, or new
  FMain.FTests.PageSaved(Page);
end;

{ a file's page for Peek Definition: the open one, else one opened without being shown (its tab comes) }
function TMainServices.PeekPage(const FileName: string; out Opened: Boolean): TEditorPage;
begin
  Result := FMain.FindPage(ExpandPathU(FileName));
  Opened := Result = nil;
  if Opened then
    Result := FMain.OpenFile(FileName, False);
  if Result = nil then
    Opened := False;
end;

procedure TMainServices.ClosePeeked(Page: TEditorPage);
begin
  if not FMain.FClosing and (FMain.FPages.IndexOf(Page) >= 0) then
    FMain.ClosePage(Page, False);
end;

{ the index's names (a pass, when one is due, goes on meanwhile: the list has what it holds now) of the units the
  page's text does not use }
procedure TMainServices.UnitNames(Page: TEditorPage; const Prefix: string; List: TCIItemList);
var
  Used: TStringList;
  InImpl: Boolean;
begin
  FMain.SweepUnitIndex(Page.FileName);
  Used := TStringList.Create;
  try
    UsedUnits(FMain.FCodeInsight, Page.FileName, Page.GetSource, Page.Editor.CaretPos, Used, InImpl);
    FMain.FUnitIndex.Lookup(Prefix, Used, List, Page.FileName);
  finally
    Used.Free;
  end;
end;

{ the unit into the uses clause of the part that holds Pos, as the quick fix of an undeclared name puts it there }
procedure TMainServices.UnitUsed(Page: TEditorPage; const UnitName: string; Pos: Integer);
var
  F: TQuickFix;
  Used: TStringList;
  Err: string;
begin
  F := TQuickFix.Create;
  Used := TStringList.Create;
  try
    F.Kind := qfAddUses;
    F.UnitName := UnitName;
    UsedUnits(FMain.FCodeInsight, Page.FileName, Page.GetSource, Pos, Used, F.InImpl);
    if not FMain.ApplyQuickFix(Page, F, Err) then
      ShowStatus(Err);
  finally
    Used.Free;
    F.Free;
  end;
end;

procedure TMainServices.ShowPlaces(Page: TEditorPage; Places: TList; const ScreenPt: TPoint; Routine: Integer);
begin
  FMain.ShowLensPlaces(Places, ScreenPt, Page.FileName, Routine);
end;

{ a Markdown file opens in its Preview tab at the heading, any other file as File | Open opens it }
procedure TMainServices.OpenLink(Page: TEditorPage; const FileName: string; const Anchor: WideString);
begin
  if LanguageFromFileName(FileName) <> slMarkdown then
    FMain.OpenAny(FileName)
  else
    FMain.OpenPreview(FileName, Anchor);
end;

procedure TMainServices.EditorCommand(Page: TEditorPage; Cmd: TEdCmd; Arg: Integer);

  procedure Run(A: TAction);
  begin
    if not FMain.RunEnabled(A) then
      MessageBeep(0);
  end;

const
  BlockFilter = 'Pascal files (*.pas)|*.pas|Text files (*.txt)|*.txt|All files (*.*)|*.*';
var
  S, E: Integer;
  BlockFile: string;
begin
  with FMain do
    case Cmd of
      ecFind:
        Run(SearchFindCommand);
      ecReplace:
        Run(SearchReplaceCommand);
      ecSearchAgain:
        Run(SearchAgainCommand);
      ecIncSearch:
        Run(SearchIncrementalCommand);
      ecGotoLine:
        Run(SearchGoToCommand);
      ecSave:
        Run(FileSaveCommand);
      ecSaveAll:
        Run(FileSaveAllCommand);
      ecOpen:
        Run(FileOpenCommand);
      ecClose:
        Run(FileCloseCommand);
      ecWindowList:
        Run(ViewWindowListCommand);
      ecNextWindow:
        Run(ViewNextWindow);
      ecExit:
        Run(FileExitCommand);
      ecFindDecl:
        Run(aFindDecl);
      ecCompletion:
        Run(aComplete);
      ecFoldingOnOff:
        Run(aCodeFolding);
      ecBlockPrint:
        Run(FilePrintCommand);
      ecBlockRead, ecBlockWrite:
        begin
          if (Cmd = ecBlockWrite) and not Page.Editor.BlockRange(S, E) then
          begin
            MessageBeep(0);
            Exit;
          end;
          BlockFile := '';
          if Cmd = ecBlockRead then
          begin
            { the file in its own encoding, put into the page's }
            if BrowseFile('Read Block from File', BlockFilter, BlockFile) then
              Page.Editor.InsertText(Page.Editor.CaretPos, ReadSourceFileAs(BlockFile, Page.Editor.Encoding));
          end
          else
          begin
            { the block in the page's encoding (remembered for the file, as a page's save does) }
            if AskSaveName('Write Block to File', BlockFilter, '', BlockFile) then
              WriteSourceFile(BlockFile, Page.Editor.GetRange(S, E), Page.Editor.Encoding);
          end;
        end;
    end;
end;

procedure TMainServices.ShowPage(Page: TEditorPage);
begin
  if not FMain.FClosing and (FMain.ActivePage <> Page) then
    FMain.ActivatePage(Page);
end;

{ ---------------------------------------------------------------- TAppBuilder: construction

  The form and everything on it that is a standard component - the action lists, the menus,
  the control bar with the tool bars, the dock site with the centre and the lists and trees
  of the tool views, the status bar - is SdMain.dfm. Every command is an action; menu, tool
  bar and popup items only link to one. What the form designer does not know is created in
  OnCreate: the dock (SdDock) with its captions and tab strips, the Components view, the
  Code Explorer, the Object TreeView and the Object Inspector (the editor pages come and go with the files). }
procedure CopyInspectorOptions; forward;

function MenuTextW(Item: TMenuItem): WideString; forward;

{ the items of Source again under Dest: the same actions and lines (menus that show one list) }
procedure CopyMenuItems(Source, Dest: TMenuItem);
var
  I: Integer;
  M: TMenuItem;
begin
  for I := 0 to Source.Count - 1 do
  begin
    M := TMenuItem.Create(Dest.Owner);
    if Source[I].IsLine then
      M.Caption := cLineCaption
    else
      M.Action := Source[I].Action;
    Dest.Add(M);
  end;
end;

procedure TAppBuilder.FormCreate(Sender: TObject);
var
  X, Y, I: Integer;
  WinHost: TDesignWindowHost;
begin
  FUpdater := TSdUpdater.Create(Self);
  FDesktops := TSdDesktops.Create(Self);
  FRes := TSdResTools.Create(Self);
  FPkgs := TSdPackageTools.Create(Self);
  FRefs := TSdRefactorTools.Create(Self);
  FForms := TSdFormTools.Create(Self);
  FStruct := TSdStructTools.Create(Self);
  FRun := TSdRunTools.Create(Self);
  UIApplyFont(Self);
  { the dialogs' Help buttons: what F1 shows }
  ContextHelpHandler := ContextHelp;
  FPages := TList.Create;
  FDocs := TList.Create;
  FBehind := TList.Create;
  FLockedPages := TList.Create;
  FFormZooms := TStringList.Create;
  FHistory := TSdNavHistory.Create;
  LoadSettings;
{$IFDEF RAD6}
  AddCppNewItem;
{$ENDIF}
  { Environment Options (SdEnvOptions): its values, and the variables it overrides }
  EnvOptions.Load;
  EnvOptions.ApplyVariables;
  CopyInspectorOptions;
  { the icons: Icons, the image list of the .dfm that the actions, menus and tool bars use with
    the ImageIndex values stored there, with their images of disabled commands (SdUI) }
  InitIcons(Icons);
  UIDisabledImages(Icons, DisabledIcons);
  { the states of the form's actions are UpdateActionStates' (SdUI: no search of the controls for them) }
  UIOwnActionStates(Self);
  { Edit | Refactor and the editor's Refactoring list the code view's Refactor drop-down }
  CopyMenuItems(RefactorPopup.Items, miRefactorMenu);
  CopyMenuItems(RefactorPopup.Items, pmEdRefactor);
  { Edit | Macros lists the code view's Macros drop-down }
  CopyMenuItems(MacroPopup.Items, miMacroMenu);
  { the menus in D6 Studio's flat style (SdUI); a Reopen entry outside the code page with its
    real name }
  UIMenuTextW := MenuTextW;
  UIModernMenus(Self);
  FServices := TMainServices.Create;
  FServices.FMain := Self;
  IDE := FServices;
  FBuildHost := TIdeBuildHost.Create(Self);
  FBuilder := TSdBuilder.Create(FBuildHost);
  FCompiler := FBuilder.Compiler;
  FScratch := FBuilder.Scratch;
  FUnitCache := FBuilder.Cache;
  FCodeInsight := TCodeInsight.Create;
  FCodeInsight.OnStamp := LensStamp;
  { the C++ index has no factory in the other products: this creates its provider, whose timer
    builds the VCL header index while the IDE is idle (the first C++ completion then need not) }
  FCodeInsight.Cpp;
  { ... and Error Insight's background check tells the page when its errors are there }
  if FCodeInsight.Cpp <> nil then
    FCodeInsight.Cpp.OnDiagnosticsReady := CppDiagReady;
  FCIStates := TStringList.Create;
  UseCIState(nil);
  FLensPlaces := TList.Create;
  FGroup := TSdProjectGroup.Create;
  FNewProjectMode := omOpen;
  FCodeInsight.OnGetSource := CIGetSource;
  FCodeInsight.OnGetPendingUses := CIGetPendingUses;
  { code insight reads units and include files through the IDE's file access: also names
    outside the code page (SdFileNames) }
  FCodeInsight.ReadFileFunc := ReadFileU;
  FCodeInsight.FileAgeFunc := FileAgeU;
  { without Scintilla every editor would stay blank: say why once }
  if not ScintillaAvailable then
    MessageBox(Handle, PChar(ScintillaLoadError), AppTitle, MB_OK or MB_ICONERROR);
  FDebug := TDebugController.Create(Self);
  FDebug.OnLocation := DebugLocation;
  FDebug.OnDeclaredTypes := DebugDeclaredTypes;
  FDebug.OnStateChange := DebugStateChange;
  FDebug.OnBreakpointsChanged := DebugBreakpointsChanged;
  FDebug.AddressFunc := ParseAddress;
  FDebug.OnRunning := DebugRunning;
  FDebug.Debugger.OnLeaks := FRun.DebugLeaks;
  FDebug.Debugger.OnHeapSnapshot := FRun.DebugHeap;
  FDebug.OnLogEvent := FRun.DiagLogEvent;
  FValuesBefore := THashedStringList.Create;
  FValuesNow := THashedStringList.Create;
  CompletionPopup := TCompletionPopup.Create(Self);
  ParamHint := TParamHintWindow.Create(Self);
  CodeTip := TSdCodeTip.Create(Self);
  ValueTip := TSdValueTip.Create(Self);
  FFind.PromptOnReplace := True;
  FFindFiles.Mask := '*.pas;*.dpr;*.inc';
  FFindFiles.Recurse := True;
  { the bookmark commands of the .dfm, for their states at every idle }
  for I := 0 to 9 do
  begin
    FBookmarkActions[I, False] := FindComponent('aToggleBookmark' + IntToStr(I)) as TAction;
    FBookmarkActions[I, True] := FindComponent('aGotoBookmark' + IntToStr(I)) as TAction;
  end;
  LoadState;
  if UITestOrigin(X, Y) then
  begin
    FStartMaximized := False;
    SetBounds(X, Y, 1366, 738);
  end;
  CreatePanes;
  DesignEnv.Options := Settings;
  DesignEnv.OnSelectionChanged := DesSelectionChanged;
  DesignEnv.OnModified := DesModified;
  DesignEnv.OnStructureChanged := DesStructureChanged;
  DesignEnv.OnItemDeleted := DesItemDeleted;
  DesignEnv.OnFocusInspector := DesFocusInspector;
  DesignEnv.OnContextMenu := DesContextMenu;
  WinHost := TDesignWindowHost.Create;
  WinHost.FMain := Self;
  FDesignWinHost := WinHost;
  if DesignEnvironment <> nil then
    DesignEnvironment.Host := FDesignWinHost;
  DesignHost.OnPaletteChanged := HostPaletteChanged;
  DesignHost.OnPackageUnloading := HostPackageUnloading;
  DesignHost.OnPackageUnloaded := HostPackageUnloaded;
  DesignHost.OnClosePackageForms := HostClosePackageForms;
  FDesignWindows := TDesignWindows.Create(Self);
  FDesignWindows.OnGetOrigin := DesignWindowOrigin;
  FDesignWindows.OnShown := DesignWindowShown;
  DesignHost.OnDesignWindow := HostDesignWindow;
  DesignHost.OnSyncDesignWindows := HostSyncDesignWindows;
  LoadCompTemplates;
  { Application's OnIdle, OnActivate, OnHint, OnShowHint and OnException come through AppEvents
    (SdMain.dfm): AppEvnts' dispatcher owns Application's events, and every TApplicationEvents of
    the design packages and experts gets them too }
  Application.HintHidePause := 6000;
  { a command's shortcut key is added by AppShowHint, after a tab (grey in the hint window), as
    Customize's option says: not by the VCL as well (" (F9)", Application.HintShortCuts) }
  Application.HintShortCuts := False;
  { units opened without a project still complete against the RTL and VCL sources }
  ConfigureCodeInsight;
  UpdateReopenMenu;
  UpdateToolsMenu;
  UpdateCaption;
  { the current desktop on the title bar, left of the caption buttons }
  FDesktops.MakeBox;
  DisableUnbuilt;
  { the Open Tools API: the IDE behind BorlandIDEServices - the menu wizards of the
    packages loaded so far get their items, the DLL experts load; the expert packages follow
    (D6Studio.dpr: TDesignHost.LoadDeferredPackages) }
  FOtaHost := TOtaMainHost.Create;
  TOtaMainHost(FOtaHost).FMain := Self;
  OtaHost := FOtaHost;
  OtaHostReady(FMsgView);
  { the look of the controls (the tool bar's: its disabled images of Visual Studio's set) and
    the commands' states now, not at the first idle: the window is shown and the start-up
    project opened before the message loop runs (D6Studio.dpr) - every command showed enabled
    until then. The first idle does it again for what was made meanwhile. }
  UIReduceFlicker(Self);
  UpdateActionStates;
  FSetup := True;
end;

{ the commands of Delphi's menus that are not built (no OnExecute) are disabled: the VCL's
  DisableIfNoHandler reaches only the actions of the form's controls and main menu - those of
  the views' menus stayed enabled and did nothing }
procedure TAppBuilder.DisableUnbuilt;
var
  I: Integer;
begin
  for I := 0 to ActionList.ActionCount - 1 do
    if (ActionList.Actions[I] is TCustomAction) and not Assigned(ActionList.Actions[I].OnExecute) then
      TCustomAction(ActionList.Actions[I]).Enabled := False;
end;

function TAppBuilder.GetWatchTree: TTreeView;
begin
  Result := FWatchView.Tree;
end;

function TAppBuilder.GetResTree: TTreeView;
begin
  Result := FRes.View.Tree;
end;

{ a view made of one of the reused frames (its own .dfm): hidden until the dock shows it, the main
  form's popup menu on it }
procedure TAppBuilder.PlaceView(View: TFrame; Popup: TPopupMenu);
begin
  View.Visible := False;
  View.Parent := DockSite;
  View.PopupMenu := Popup;
end;

{ the parts of the window that are not in the .dfm, and the arrangement the user left behind }
procedure TAppBuilder.CreatePanes;
var
  I: Integer;
  S: string;

begin
  { the dock: the editor in the centre, areas at the left, the right and under the editor (the
    bottom area docks with the editor only). Without a saved arrangement RAD Studio's Default
    Layout: Code Explorer / Object TreeView above the Object Inspector at the left, Project
    Manager / File Explorer above the Components view at the right, Messages and the debugger's
    views under the editor }
  { each view's bar with or without its captions as kept for its view (Show Captions), from the
    first bar on - the package editors' too, made later }
  UIViewBarCaptionsWanted := ViewBarCaptions;
  FDock := TSdDock.Create(Self);
  Screen.OnActiveControlChange := ActiveControlChange;
  FDock.Parent := DockSite;
  FDock.Align := alClient;
  FDock.Images := Icons; // the views' tab icons, of the icon set shown

  FDock.AutoDragDocking := EnvOptions.AutoDragDocking;
  FDock.Center := CenterPanel;
  FDock.OnFocusChanged := DockFocusChanged;
{$IFDEF RAD6}
  { the cat background in the empty centre's bottom right corner: 250 px high at 96 DPI, 30 per cent
    opaque, 12 px from the edges - as d7studio's backdrop is since 1.5.0.0 }
  UIEmptyPhotoCorner(CenterPanel, 'BACKDROP', 250, 30);
{$ELSE}
  UIEmptyPicture(CenterPanel, 'BACKDROP', 250, 30);
{$ENDIF}
  { the row of the file tabs above the pages, shown with the first page: the tabs, then at the row's
    right end one tool bar (HistoryBar), no separators: Back and Forward with the places of their
    history in drop-downs (BackMenu, ForwardMenu; as Delphi 6 has them, at the end of the row). A host
    without CS_HREDRAW /
    CS_VREDRAW: a resize repaints what it uncovers only. The dock places it across the pages,
    inside the centre areas (TSdDock.CenterHeader) }
  FTabRow := TFileTabRow.Create(Self);
  FTabRow.Visible := False;
  FDock.CenterHeader := FTabRow;
  FPageTabs := TSdFileTabs.Create(Self);
  TFileTabRow(FTabRow).FTabs := FPageTabs;
  FPageTabs.Parent := FTabRow;
  FPageTabs.Align := alClient;
  HistoryBar.Parent := FTabRow;
  HistoryBar.Align := alRight;
  HistoryBar.Visible := True;
  FPageTabs.TabStop := False;
  FPageTabs.MultiLine := EditorOptions.MultiLineTabs;
  FPageTabs.RaggedRight := True; // in rows: each tab as wide as its title, not stretched
  FPageTabs.OnResize := TabsResized;
  FPageTabs.OnChange := TabsChange;
  FPageTabs.OnMouseDown := TabsMouseDown;
  FPageTabs.OnClose := TabsClose;
  FPageTabs.OnMove := TabsMove;
  { the window of the files' text: one for every page, lying over the slot of the page shown
    (TSciWindow.Follow, SwapPage); hidden while the page shown has no code view up. Delphi's
    editor control as experts find it (SdOtaEditWindow: the edit window's Editor) }
  FEditWindow := TEditControl.CreateShared(Self);
  FEditWindow.Borderless := True; // the page's views have the frame, around the page bar too
  FEditWindow.SelectionMenu := SelectionPopup;
  FEditWindow.OnStickyJump := StickyJumped; // a sticky line clicked: a jump of the browse history
  aMinimapEntire.Caption := MinimapModeCaptions[True];
  FEditWindow.Visible := False;
  FEditWindow.Parent := CenterPanel;
  SciFileWindow := FEditWindow;
  { the navigation bar: one for every page as well, lent to the bar of the page shown
    (ArrangePageBar) over a Pascal file's code, as the zoom bar (ZoomBar of SdMain.dfm: the View |
    Zoom commands) after what the view shown puts there }
  FNavBar := TNavigationBar.Create(Self);
  FNavBar.Visible := False;
  FNavBar.Parent := CenterPanel;
  FNavBar.OnGoto := StructGotoLine;
  SdZoom.OnZoomChanged := ZoomViewChanged;
  SdZoom.OnEditorZoom := EditorZoomChanged;
  SdHistory.OnHistoryChanged := HistoryFileChanged;
  LoadWheelZoomKey;
  { the outer bottom area first: it spans the whole width, under the left and right areas; then the
    outer right area, from the tool row down to it, beside the right area; the bottom area last:
    under the editor only }
  FBottomFullArea := FDock.AddArea('BottomFull', deBottom, 150, True);
  FRightFullArea := FDock.AddArea('RightFull', deRight, 300, True);
  FLeftArea := FDock.AddArea('Left', deLeft, 232);
  FRightArea := FDock.AddArea('Right', deRight, 232);
  FBottomArea := FDock.AddArea('Bottom', deBottom, 150);
  { the areas inside the editor area, under the file tabs, beside the pages: left and right from
    the tabs down, top and bottom between them }
  FCenterAreas[deLeft] := FDock.AddCenterArea('CenterLeft', deLeft, 232);
  FCenterAreas[deRight] := FDock.AddCenterArea('CenterRight', deRight, 232);
  FCenterAreas[deTop] := FDock.AddCenterArea('CenterTop', deTop, 150);
  FCenterAreas[deBottom] := FDock.AddCenterArea('CenterBottom', deBottom, 150);
  { the Code Explorer (Delphi 6's) and the Object TreeView: views made once, the IDE carries out
    what reaches beyond them }
  FCodeExp := TCodeExplorerView.Create(Self);
  FCodeExp.OnParse := ExpParse;
  FCodeExp.OnShowSource := ExpShowSource;
  FCodeExp.OnNew := ExpNew;
  FCodeExp.OnRename := ExpRename;
  FCodeExp.OnViewEditor := ExpViewEditor;
  FCodeExp.OnProperties := ExpProperties;
  FCodeExp.ExpPopup.OnPopup := PaneMenuPopup;
  FCodeExp.Tree.OnMouseDown := PkgTreeMouseDown;
  FExpVersion := -1;
  FObjTree := TObjTreeView.Create(Self);
  FObjTree.OnCommand := ObjTreeCommand;
  FObjTree.OnMenuPopup := PaneMenuPopup;
  FObjTree.Tree.OnMouseDown := PkgTreeMouseDown;
  { its menu's Hide and Help are this form's actions (not linked in its .dfm) }
  FObjTree.pmObjTreeHide.Action := aPaneHide;
  FObjTree.pmObjTreeHelp.Action := aViewHelp;
  FInspector := TObjectInspector.Create(Self);
  WireViewMenu(FInspector.InspPopup, FInspector.MenuActions, ActViewMenu);
  FInspector.aOIViewAll.OnExecute := ActInspView;
  FInspector.aOIViewToggle.OnExecute := ActInspView;
  FInspector.aOIViewNone.OnExecute := ActInspView;
  FInspector.aOIArrangeCategory.OnExecute := ActInspView;
  FInspector.aOIArrangeName.OnExecute := ActInspView;
  FInspector.aOIRevert.OnExecute := ActRevert;
  FInspector.pmInsp13.Action := aPaneHide;
  FInspector.pmInsp14.Action := aViewHelp;
  { the in-place edit's Cut ... Select All are the Edit menu's (ActEdit sends them to the edit) }
  FInspector.pmInspCut.Action := EditCutCommand;
  FInspector.pmInspCopy.Action := EditCopyCommand;
  FInspector.pmInspPaste.Action := EditPasteCommand;
  FInspector.pmInspDelete.Action := EditDeleteCommand;
  FInspector.pmInspSelectAll.Action := EditSelectAllCommand;
  FInspector.ShowEditCommands(False);
  FProjView := TProjectManagerView.Create(Self);
  FProjView.Group := FGroup;
  FProjView.OnCommand := ActGroup;
  FProjView.OnOpen := ProjViewOpen;
  FProjView.OnMenuPopup := PaneMenuPopup;
  FProjView.Tree.OnMouseDown := PkgTreeMouseDown;
  { its menu's group commands and its tool bar's New are this form's actions (not linked in its
    .dfm: a designer binds "AppBuilder.<action>" to the running IDE's own main form); New keeps
    the caption of Delphi's button }
  FProjView.pmProjG1.Action := ProjectAddNewProjectCommand;
  FProjView.tbPMNew.Action := ProjectAddNewProjectCommand;
  FProjView.tbPMNew.Caption := 'New';
  FProjView.pmProjG2.Action := ProjectAddExistingProjectCommand;
  FProjView.pmProjG10.Action := ProjectCompileAllCommand;
  FProjView.pmProjG11.Action := ProjectBuildAllCommand;
  { the left area as RAD Studio's Structure view: the Code Explorer and the Object TreeView, tabs
    of one group above the Object Inspector }
  FObjTreePanel := FDock.AddPanel(FObjTree, 'ObjectTreeView', 'Object TreeView', FLeftArea, 275); // the Object Inspector below it the taller
  FObjTreePanel.FocusControl := FObjTree.Tree;
  FCodeExpPanel := FDock.AddTab(FCodeExp, 'CodeExplorer', 'Code Explorer', FObjTreePanel);
  FCodeExpPanel.FocusControl := FCodeExp.Tree;
  FCodeExpPanel.TabText := 'Code Explorer';
  { an arrangement saved with the Structure view of before: the Object TreeView in its place }
  FObjTreePanel.FormerName := 'Structure';
  FInspPanel := FDock.AddPanel(FInspector, 'ObjectInspector', 'Object Inspector', FLeftArea);
  { the right area: the Project Manager's group }
  FProjPanel := FDock.AddPanel(FProjView, 'ProjectManager', 'Project Manager', FRightArea, 320);
  FProjPanel.ToolBar := FProjView.Bar;
  FProjPanel.TabText := 'Project';
  FProjPanel.FocusControl := FProjView.Tree;
  FProjView.Panel := FProjPanel;
  { View | Project Windows | File Explorer: the files of the project's folder and the pinned ones, a tab of the
    Project Manager's group }
  FFileExpHost := TFileExpMainHost.Create;
  TFileExpMainHost(FFileExpHost).FMain := Self;
  FFileExp := TFileExplorerView.Create(Self);
  FFileExp.Host := FFileExpHost;
  FFileExp.OnMenuPopup := PaneMenuPopup;
  FFileExp.Load(Settings);
  FFileExpPanel := FDock.AddTab(FFileExp, 'FileExplorer', 'File Explorer', FProjPanel);
  FFileExpPanel.ToolBar := FFileExp.Bar;
  FFileExpPanel.FocusControl := FFileExp.Tree;
  FFileExpPanel.PopupMenu := FFileExp.FxPopup;
  FFileExpPanel.ShowStatus := True;
  FFileExp.Panel := FFileExpPanel;
  FFileExp.ProjectChanged;
  { View | Project Windows | Data Explorer: database connections, saved and of the project's forms, a tab of the
    Project Manager's group after the File Explorer's }
  FData := TSdDataTools.Create(Self, FDock, FProjPanel);
  { files dropped on the Project Manager: into the active project }
  AcceptFileDrops(FProjView.Tree, ProjFilesDropped);
  { the palette engine of every face of the palette, made before them: they go first }
  FPalette := TSdPaletteEngine.Create(Self);
  FPalette.OnCanAdd := PaletteCanAdd;
  FPalette.OnAdd := PaletteAdd;
  FPalette.OnCanDrop := PaletteCanDrop;
  FPalette.OnDrop := PaletteDrop;
  FPalette.Used.CommaText := Settings.ReadString(CompSection, 'Used', '');
  FPalette.Favourites.CommaText := Settings.ReadString(CompSection, 'Favourites', '');
  { the Components view (after Component Bar) in place of Delphi's component palette }
  FCompBar := TSdComponentBar.Create(Self);
  FCompBar.Engine := FPalette;
  WireViewMenu(FCompBar.CompPopup, FCompBar.MenuActions, ActViewMenu);
  FCompBar.pmComp5.Action := ComponentPaletteCommand;
  FCompBar.OnChoose := ViewDblClick;
  { the design view's palette bar: a category's components to drag onto the form, on the page's second bar }
  FPaletteBar := TSdPaletteBar.Create(Self, FPalette);
  FPaletteBar.Visible := False;
  FPaletteBar.Restore(Settings.ReadString(CompSection, 'PaletteBarCategory', ''));
  FPaletteBar.PopupMenu := PaletteBarPopup;
  { Delphi's palette as experts reach it (AppBuilder's TabControl and Palette): hidden, filled
    with the palette the Components view shows; a tool an expert chooses there is placed by the
    next click on the designed form }
  FIdePalette := TSdIdePalette.Create(Self, FPalette);
  { the experts' dockable windows (designide's TDockableForm) become views of the dock: floating
    when first shown, docked as the user docks them; an expert that shows its window or brings it
    to the front gives its view the keyboard, as a View command does }
  FExpertViews := TSdExpertViews.Create(Self, FDock, FRightArea, ViewDockPanel);
  ExpertFormHook := FExpertViews.Adopt;
  ExpertDropHook := FExpertViews.DropModule;
  PaletteToolHook := PaletteToolClick;
  { the Components view's group at the right, below the Project Manager's - where C++Builder 6 and
    RAD Studio before 1.7.1.0 had it }
  FCompPanel := FDock.AddPanel(FCompBar, 'Components', 'Components', FRightArea);
  { a click on their captions focuses the grid and the list (not the first box of the view) }
  FInspPanel.FocusControl := FInspector.Grid;
  FCompPanel.FocusControl := FCompBar.List;
  FCompBar.List.PopupMenu := FCompBar.CompPopup;
  FCompPanel.PopupMenu := FCompBar.CompPopup;
  FCompBar.OnToolBarChange := CompBarToolBar;
  { the count and the sort order at the view's foot }
  FCompPanel.ShowStatus := True;
  FCompBar.OnStatusChange := CompBarStatus;
  CompBarStatus(FCompBar);
  ApplyCompBarOptions;
  FInspector.Grid.Split := Settings.ReadInteger('Layout', 'InspectorSplit', FInspector.Grid.SplitWanted);
  { its View and Arrange, under the names of Delphi's desktop }
  FInspector.Grid.HiddenCategories := Settings.ReadString(InspSection, 'HiddenCategories', '');
  FInspector.Grid.ByCategory := SameText(Settings.ReadString(InspSection, 'ArrangeBy', ArrangeNames[False]),
    ArrangeNames[True]);
  { the Project Manager's status line: the chosen item's file (Delphi 6's Status Bar, on at first) }
  FProjPanel.ShowStatus := Settings.ReadBool('Layout', 'ProjectStatusBar', True);
  { Messages: Build and the experts' message groups, their tabs below (SdMessageView) }
  FMsgView := TSdMessageView.Create(Self);
  FMsgView.Parent := DockSite;
  FMsgView.Attach(MessageList);
  FBottomPanels[BT_MESSAGES] := FDock.AddPanel(FMsgView, 'Messages', 'Messages', FBottomArea);
  FBottomPanels[BT_MESSAGES].FocusControl := MessageList;
  { the Error List: Error Insight's errors of the file shown, the tab beside Messages, with its menu }
  FBottomPanels[BT_ERRORS] := FDock.AddTab(ErrorList, 'ErrorList', 'Error List', FBottomPanels[BT_MESSAGES]);
  { Search Results: a form of its own with the Messages view's menu (its commands act on either view) }
  FSearchView := TSearchResultsView.Create(Self);
  FSearchView.OnOpen := SearchOpen;
  FSearchView.SearchList.PopupMenu := MsgPopup;
  FBottomPanels[BT_SEARCH] := FDock.AddTab(FSearchView, 'SearchResults', 'Search Results', FBottomPanels[BT_MESSAGES]);
  { Breakpoints: a form of its own; its menus' Add items are Run | Add Breakpoint's commands }
  FBreakView := TBreakpointsView.Create(Self);
  FBreakView.Debug := FDebug;
  FBreakView.OnMenuPopup := PaneMenuPopup;
  FBreakView.pmBreak2.Action := RunAddSourceBreakpointCommand;
  FBreakView.pmBreak3.Action := RunAddAddressBreakpointCommand;
  FBreakView.pmBreak4.Action := RunAddDataBreakpointCommand;
  FBreakView.pmBreakItem11.Action := RunAddSourceBreakpointCommand;
  FBreakView.pmBreakItem12.Action := RunAddAddressBreakpointCommand;
  FBreakView.pmBreakItem13.Action := RunAddDataBreakpointCommand;
  FBottomPanels[BT_BREAKS] := FDock.AddTab(FBreakView, 'Breakpoints', 'Breakpoints', FBottomPanels[BT_MESSAGES]);
  FBottomPanels[BT_STACK] := FDock.AddTab(CallStackList, 'CallStack', 'Call Stack', FBottomPanels[BT_MESSAGES]);
  { Delphi's Watch List: WatchTree in two columns with a header, the groups as tabs below it;
    Show Column Headers and the first column's width are kept in [Layout] }
  FWatchView := TSdWatchView.Create(Self);
  WireViewMenu(FWatchView.WatchPopup, FWatchView.MenuActions, ActViewMenu);
  FWatchView.aWatchNew.OnExecute := ActRun;
  FWatchView.aWatchDelete.OnExecute := ActRun;
  PlaceView(FWatchView, FWatchView.WatchPopup);
  FWatchView.Tree.PopupMenu := FWatchView.WatchPopup;
  FWatchView.Tree.OnDblClick := ViewDblClick;
  FWatchView.ShowHeaders := Settings.ReadBool('Layout', 'WatchShowColumnHeaders', True);
  FWatchView.ColumnWidth := Settings.ReadInteger('Layout', 'WatchColumnWidth', 100);
  FBottomPanels[BT_WATCHES] := FDock.AddTab(FWatchView, 'Watches', 'Watches', FBottomPanels[BT_MESSAGES]);
  FBottomPanels[BT_WATCHES].FocusControl := WatchTree;
  FBottomPanels[BT_LOCALS] := FDock.AddTab(LocalsTree, 'LocalVariables', 'Local Variables', FBottomPanels[BT_MESSAGES]);
  FBottomPanels[BT_LOG] := FDock.AddTab(EventLogList, 'EventLog', 'Event Log', FBottomPanels[BT_MESSAGES]);
  { the To-Do List: its sort order, filters and options (Delphi's, kept in [ToDo List]) }
  FTodo := TSdTodoList.Create;
  FTodo.Load(Settings);
  FTodoHost := TTodoMainHost.Create;
  TTodoMainHost(FTodoHost).FMain := Self;
  FTodoView := TTodoListView.Create(Self);
  FTodoView.Todo := FTodo;
  FTodoView.Host := FTodoHost;
  FTodoView.OnMenuPopup := PaneMenuPopup;
  FBottomPanels[BT_TODO] := FDock.AddTab(FTodoView, 'ToDoList', 'To-Do List', FBottomPanels[BT_MESSAGES]);
  { View | Debug Windows: Delphi's Thread Status, Modules, CPU and FPU, tabs of the bottom group
    hidden until shown }
  FCpuView := TSdCpuView.Create(Self);
  FCpuView.Parent := DockSite;
  FCpuView.OnSourceText := SourceLineText;
  WireViewMenu(FCpuView.CpuPopup, FCpuView.MenuActions, ActCpu);
  FCpuView.OnBreakpointAt := CpuBreakpointAt;
  FpuList.DoubleBuffered := True; // refilled at every stop
  FDebugInsp := TSdInspectorView.Create(Self);
  WireViewMenu(FDebugInsp.DebugInspPopup, FDebugInsp.MenuActions, ActDebugInsp);
  FDebugInsp.Parent := DockSite;
  FDebugInsp.OnDescend := ViewDblClick;
  ApplyFixedFont; // the debugger's views exist now (their lists of the .dfm too)
  FMachinePanels[0] := FDock.AddTab(ThreadList, 'Threads', 'Thread Status', FBottomPanels[BT_MESSAGES]);
  FMachinePanels[1] := FDock.AddTab(ModuleList, 'Modules', 'Modules', FBottomPanels[BT_MESSAGES]);
  FMachinePanels[2] := FDock.AddTab(FCpuView, 'CPU', 'CPU', FBottomPanels[BT_MESSAGES]);
  FMachinePanels[3] := FDock.AddTab(FpuList, 'FPU', 'FPU', FBottomPanels[BT_MESSAGES]);
  { Delphi's inspector is a tall, narrow window: a tab of the Components view's group }
  FMachinePanels[4] := FDock.AddTab(FDebugInsp, 'DebugInspector', 'Debug Inspector', FCompPanel);
  FDebugInsp.PopupMenu := FDebugInsp.DebugInspPopup;
  FMachinePanels[4].PopupMenu := FDebugInsp.DebugInspPopup;
  { the CPU, the FPU and the Debug Inspector float, as Delphi 6's windows: the CPU large, the inspector tall and
    narrow (docked back: the bottom group, the Components view's group) }
  FloatHidden(FMachinePanels[2], 860, 540);
  FloatHidden(FMachinePanels[3], 520, 320);
  FloatHidden(FMachinePanels[4], 340, 440);
  { View | Additional Message Info: Delphi's Message Hints, a floating window as Delphi 6's (docked back: a tab of the
    bottom group) }
  FMsgHints := TSdMessageHints.Create(MsgHintsList);
  FMsgHints.FontChanged;
  FMsgHintsPanel := FDock.AddTab(MsgHintsList, 'MessageHints', 'Message Hints', FBottomPanels[BT_MESSAGES]);
  FMsgHintsPanel.PopupMenu := MsgHintsPopup;
  FloatHidden(FMsgHintsPanel, 520, 300);
  { View | Browser: Delphi's project browser, a floating window as Delphi 6's (docked back: a tab of the bottom group,
    wide - its two sides lie side by side) }
  FBrowser := TSdBrowser.Create(Self);
  WireViewMenu(FBrowser.BrowserPopup, FBrowser.MenuActions, ActBrowser);
  PlaceView(FBrowser, FBrowser.BrowserPopup);
  FBrowser.SymList.SmallImages := Icons;
  FBrowser.ClassTree.Images := Icons;
  FBrowser.DetailTree.Images := Icons;
  FBrowser.DetailList.SmallImages := Icons;
  FBrowser.CodeInsight := FCodeInsight;
  FBrowser.AllUnits := EnvOptions.ExBrowserScope = 1;
  FBrowser.View := BrowserViewOf(EnvOptions.ExBrowserView);
  FBrowser.OnGetFiles := BrowserFiles;
  FBrowser.OnGoto := BrowserGoto;
  FBrowser.OnChoose := ViewDblClick;
  FBrowserPanel := FDock.AddTab(FBrowser, 'Browser', 'Browser', FBottomPanels[BT_MESSAGES]);
  FBrowserPanel.PopupMenu := FBrowser.BrowserPopup;
  FloatHidden(FBrowserPanel, 760, 480);
  { Search | Call Hierarchy: a routine's callers or the routines it calls, a floating window hidden until the command
    shows it, as the Type Hierarchy (docked back: a tab of the bottom group, wide - its two sides lie side by side) }
  FCallView := TSdCallHierarchy.Create(Self);
  WireViewMenu(FCallView.CallPopup, FCallView.MenuActions, ActCallHierarchy);
  PlaceView(FCallView, FCallView.CallPopup);
  FCallView.CallTree.Images := Icons;
  FCallView.SiteTree.Images := Icons;
  FCallView.Bar.Images := Icons;
  FCallView.CodeInsight := FCodeInsight;
  FCallView.OnGetFiles := CallHierarchyFiles;
  FCallView.OnGoto := BrowserGoto;
  FCallPanel := FDock.AddTab(FCallView, 'CallHierarchy', 'Call Hierarchy', FBottomPanels[BT_MESSAGES]);
  FCallPanel.ToolBar := FCallView.Bar;
  FCallPanel.FocusControl := FCallView.CallTree;
  FCallPanel.PopupMenu := FCallView.CallPopup;
  FloatHidden(FCallPanel, 760, 440);
  FTypeView := TSdTypeHierarchy.Create(Self);
  WireViewMenu(FTypeView.TypePopup, FTypeView.MenuActions, ActTypeHierarchy);
  PlaceView(FTypeView, FTypeView.TypePopup);
  FTypeView.TypeTree.Images := Icons;
  FTypeView.MemberTree.Images := Icons;
  FTypeView.Bar.Images := Icons;
  FTypeView.CodeInsight := FCodeInsight;
  FTypeView.OnGetFiles := CallHierarchyFiles;
  FTypeView.OnGoto := BrowserGoto;
  { Search | Type Hierarchy: a floating window of its own in the middle of the screen (docked back,
    it goes to the right area), hidden until the command shows it; a saved arrangement has its place }
  FTypePanel := FDock.AddPanel(FTypeView, 'TypeHierarchy', 'Type Hierarchy', FRightArea);
  FTypePanel.ToolBar := FTypeView.Bar;
  FTypePanel.FocusControl := FTypeView.TypeTree;
  FTypePanel.PopupMenu := FTypeView.TypePopup;
  FloatHidden(FTypePanel, 760, 440);
  { View | Type Library: a type library to read, a floating window as Delphi 6's (docked back: a tab of the bottom
    group) }
  FTypeLibView := TSdTypeLibView.Create(Self);
  WireViewMenu(FTypeLibView.TypeLibPopup, FTypeLibView.MenuActions, ActTypeLib);
  PlaceView(FTypeLibView, FTypeLibView.TypeLibPopup);
  FTypeLibView.LibTree.Images := Icons;
  FTypeLibPanel := FDock.AddTab(FTypeLibView, 'TypeLibrary', 'Type Library', FBottomPanels[BT_MESSAGES]);
  FTypeLibPanel.PopupMenu := FTypeLibView.TypeLibPopup;
  FloatHidden(FTypeLibPanel, 760, 480);
  { Refactor: the Refactorings view, what a refactoring will change before it changes it, a tab of
    the bottom group hidden until a refactoring shows its changes }
  FRefs.MakeView(FDock, FBottomPanels[BT_MESSAGES]);
  { Edit | Macros | Macro Library: the keystroke macros kept, a tab of the bottom group hidden until
    shown; the current one is the IDE's macro again (Shift+Ctrl+P) }
  FMacros := TSdMacroLibrary.Create;
  FMacros.Load(Settings);
  FStruct.Load(Settings);
  UseCurrentMacro;
  FMacroView := TMacrosView.Create(Self);
  FMacroView.Macros := FMacros;
  FMacroView.OnMenuPopup := PaneMenuPopup;
  FMacroView.OnChoose := MacroChoose;
  FMacroView.OnPlay := MacroPlay;
  FMacroView.OnRecord := MacroRecord;
  FMacroView.OnChange := MacroChanged;
  FMacroView.Fill(FMacros.Current);
  FMacroPanel := FDock.AddTab(FMacroView, 'MacroLibrary', 'Macro Library', FBottomPanels[BT_MESSAGES]);
  FMacroPanel.ToolBar := FMacroView.Bar;
  FMacroPanel.FocusControl := FMacroView.MacroList;
  FMacroPanel.PopupMenu := FMacroView.MacroPopup;
  FDock.HidePanel(FMacroPanel);
  { View | Code Windows | Bookmarks: the open files' bookmarks, a tab of the bottom group hidden until shown }
  FBookmarkHost := TBookmarkMainHost.Create;
  TBookmarkMainHost(FBookmarkHost).FMain := Self;
  FBookmarkView := TBookmarksView.Create(Self);
  FBookmarkView.Host := FBookmarkHost;
  FBookmarkView.OnMenuPopup := PaneMenuPopup;
  FBookmarkPanel := FDock.AddTab(FBookmarkView, 'Bookmarks', 'Bookmarks', FBottomPanels[BT_MESSAGES]);
  FBookmarkPanel.ToolBar := FBookmarkView.Bar;
  FBookmarkPanel.FocusControl := FBookmarkView.BookmarkList;
  FBookmarkPanel.PopupMenu := FBookmarkView.BookmarkPopup;
  FDock.HidePanel(FBookmarkPanel);
  { View | Debug Windows | Logcat: the Android device's log, a tab of the bottom group hidden until shown; adb's logcat runs
    while it is shown }
  FLogcatHost := TLogcatMainHost.Create;
  TLogcatMainHost(FLogcatHost).FMain := Self;
  FLogcatView := TLogcatView.Create(Self);
  FLogcatView.Host := FLogcatHost;
  FLogcatView.OnMenuPopup := PaneMenuPopup;
  FLogcatPanel := FDock.AddTab(FLogcatView, 'Logcat', 'Logcat', FBottomPanels[BT_MESSAGES]);
  FLogcatPanel.ToolBar := FLogcatView.Bar;
  FLogcatPanel.FocusControl := FLogcatView.LogList;
  FLogcatPanel.PopupMenu := FLogcatView.LogcatPopup;
  FLogcatPanel.ShowStatus := True;
  FDock.HidePanel(FLogcatPanel);
  { Project | Metrics: the code metrics of the active project or the unit shown }
  FMetricsView := TMetricsView.Create(Self);
  FMetricsView.OnMenuPopup := PaneMenuPopup;
  FMetricsView.OnRun := MetricsRun;
  FMetricsView.OnOpen := SearchOpen;
  FMetricsView.OnOptions := MetricsOptions;
  FMetricsPanel := FDock.AddTab(FMetricsView, 'Metrics', 'Metrics', FBottomPanels[BT_MESSAGES]);
  FMetricsPanel.ToolBar := FMetricsView.Bar;
  FMetricsPanel.FocusControl := FMetricsView.MetricList;
  FMetricsPanel.PopupMenu := FMetricsView.MetricsPopup;
  FMetricsPanel.ShowStatus := True;
  FDock.HidePanel(FMetricsPanel);
  { a .sql page's results, in the bottom group, hidden until a query shows rows }
  FData.MakeResultsView(FDock, FBottomPanels[BT_MESSAGES]);
  { Run | Profile, the Memory Leaks in the bottom group, the Diagnostic Tools in their column at the right edge }
  FRun.MakeViews(FDock, FBottomPanels[BT_MESSAGES], FRightFullArea);
  { the Test Explorer: the group's DUnit tests, the runs of their test hosts, a run's coverage - a tab of the Project
    Manager's group }
  FTests := TSdTestExplorer.Create(Self, FMsgView, FDock, FProjPanel);
  FEnc := TSdEncTools.Create(Self);
  FReload := TSdFormReload.Create(Self);
  FData.MakeMessages(FMsgView);
  { Delphi's package editors: one view for each open package, the first made now for the arrangement to place }
  FPkgs.MakeViews;
  { the Resources view: a tab of Project Manager's group (View | Project Windows | Resources); its status line shows
    the chosen resource or the file }
  FRes.MakeView(FDock, FProjPanel);
  FDiagramForeign := Settings.ReadBool('Layout', 'DiagramDelphiUnits', True);
  { the pages' views' tabs (their strip's menu) and the file tabs in rows (the file tabs' menu) }
  FViewTabsRight := Settings.ReadBool('Layout', 'ViewTabsRight', False);
  aViewTabsLeft.Checked := not FViewTabsRight;
  aViewTabsRight.Checked := FViewTabsRight;
  aMultiLineTabs.Checked := EditorOptions.MultiLineTabs;
  { the Resources view shown in its group, the Project Manager in front }
  FDock.ShowPanel(FRes.Panel);
  FDock.ShowPanel(FProjPanel);
  for I := 0 to High(FMachinePanels) do
    FDock.HidePanel(FMachinePanels[I]);
  FDock.OnPanelShow := DockPanelShow;
  FDock.OnPanelHide := FPkgs.PanelHidden;
  { Delphi 6's code editor menu names some commands of the main menu its own way: an action of its
    own each, which does the command and takes its state }
  AddTwins([aEdClosePage, FileCloseCommand, aEdCut, EditCutCommand, aEdCopy, EditCopyCommand,
    aEdPaste, EditPasteCommand, aEdToggleBreak, aToggleBreak, aEdRunToCursor, RunGotoCursorCommand,
    aEdEvaluate, RunEvalModCommand, aEdInspect, RunInspectCommand, aEdAddWatch, RunAddWatchCommand, aEdViewCPU, DebugCPUCommand, aEdProperties, ToolsEditorOptionsCommand, aViewAsForm, ViewSwapSourceFormCommand]);
  { every view has the local menu of Delphi 6's window, also on its caption and its tab }
  FProjPanel.PopupMenu := FProjView.ProjPopup;
  FCodeExpPanel.PopupMenu := FCodeExp.ExpPopup;
  FObjTreePanel.PopupMenu := FObjTree.ObjTreePopup;
  FInspPanel.PopupMenu := FInspector.InspPopup;
  FInspector.PopupMenu := FInspector.InspPopup;
  FBottomPanels[BT_MESSAGES].PopupMenu := MsgPopup;
  FBottomPanels[BT_ERRORS].PopupMenu := MsgPopup;
  FBottomPanels[BT_SEARCH].PopupMenu := MsgPopup;
  FBottomPanels[BT_BREAKS].PopupMenu := FBreakView.BreakPopup;
  FBottomPanels[BT_STACK].PopupMenu := StackPopup;
  FBottomPanels[BT_WATCHES].PopupMenu := FWatchView.WatchPopup;
  FBottomPanels[BT_LOCALS].PopupMenu := LocalsPopup;
  FBottomPanels[BT_LOG].PopupMenu := LogPopup;
  FBottomPanels[BT_TODO].PopupMenu := FTodoView.TodoPopup;
  AddDockItems([FTests.View.TestPopup, FProjView.ProjPopup, FCodeExp.ExpPopup, FObjTree.ObjTreePopup, FInspector.InspPopup, FCompBar.CompPopup, FWatchView.WatchPopup, FDebugInsp.DebugInspPopup,
    MsgHintsPopup, FBrowser.BrowserPopup, FCallView.CallPopup, FTypeView.TypePopup, FTypeLibView.TypeLibPopup, FRes.View.ResPopup, MsgPopup, FBreakView.BreakPopup,
    FBreakView.BreakItemPopup, StackPopup, LocalsPopup, LogPopup, FTodoView.TodoPopup, FCpuView.CpuPopup, FRefs.View.RefPopup, FMacroView.MacroPopup, FMetricsView.MetricsPopup, FRun.ProfView.ProfPopup, FRun.LeaksView.LeakPopup, FRun.CrashView.CrashPopup, FRun.HeapView.HeapPopup, FRun.DiagView.DiagPopup, FBookmarkView.BookmarkPopup, FLogcatView.LogcatPopup, FFileExp.FxPopup, FData.Explorer.DxPopup, FData.Results.ResultsPopup, DockPopup]);
  { a view without a menu of its own - an expert's, made later too - has the dock's commands alone
    on its caption, its tab and its auto-hide tab (TSdDock.CaptionMenu) }
  FDock.CaptionMenu := DockPopup;
  { messages, search results and the views of the debugger }
  FDebug.AttachViews(CallStackList, LocalsTree, FWatchView, FBreakView.BreakList, EventLogList);
  FDebug.AttachMachineViews(ThreadList, ModuleList, FCpuView, FpuList, FDebugInsp);
  { Automatically show Explorer: the Code Explorer of an arrangement that does not name it (the
    first start, one saved before it was there) }
  if not EnvOptions.ExAutoShow then
    FDock.HidePanel(FCodeExpPanel);
  { the design layout: the bottom group holds Messages, the Error List, the Event Log and Heap Snapshots; Search Results and the
    To-Do List come with their commands, the other debugger's views with the Debug Layout (ArrangeForDebugging) or,
    without a debug desktop, through ShowBottom }
  FDock.HidePanel(FBottomPanels[BT_SEARCH]);
  FDock.HidePanel(FBottomPanels[BT_TODO]);
  FDock.HidePanel(FBottomPanels[BT_BREAKS]);
  FDock.HidePanel(FBottomPanels[BT_STACK]);
  FDock.HidePanel(FBottomPanels[BT_WATCHES]);
  FDock.HidePanel(FBottomPanels[BT_LOCALS]);
  FDock.HidePanel(FMachinePanels[0]);
  FDock.HidePanel(FMachinePanels[1]);
  { Heap Snapshots shown there too, after the Event Log, Messages in front }
  FDock.ShowPanel(FRun.HeapPanel);
  FDock.ShowPanel(FBottomPanels[BT_MESSAGES]);
  { ... and unpinned: its tabs at the dock's bottom edge, the group sliding out when a compile or a search shows it }
  FDock.SetAutoHide(FBottomPanels[BT_MESSAGES].Group, True);
  { the right area's group unpinned too - the Project Manager's: its tabs at the right edge, sliding out when one is
    chosen; the file area takes the width }
  FDock.SetAutoHide(FProjPanel.Group, True);
  { D6 Studio's own layout, before a saved one replaces it: the Desktops dialog's Reset Layout and the Default Layout
    desktop; beside it the Debug Layout desktop's, made from it, and then the own layout again }
  FDesktops.MakePresets;
  LoadArrangement(StartArrangement);
  LoadBands;
  { the tool bars' host: a flat line under its bands and 2 px of padding below the line }
  { the tool row on the menu bar's ground (UIBarColor), under Windows' line below the bar }
  ToolRow.Color := UIBarColor;
  MainBar.Color := UIBarColor;
  UIBottomBorder(ToolRow, 2, 2);
end;

{ The menu is the form's (MainMenu). Under it one row, ToolRow: the tool bar MainBar with the
  buttons of Delphi's Standard, View, Debug and Custom bars, a separator where one bar ended;
  nothing moves, the row is always shown. The desktops are the title bar's box (TSdDesktops) and
  View | Desktops. [ToolbarButtons] keeps MainBar's actions (Customize, which does not list
  aDesktops). Without them the .dfm's buttons are the first ones. }

{ the windows of the floating views appear after the main window (UIShowPainted), not before it }
procedure TAppBuilder.ShowFloatingViews;
begin
  FDock.FloatsShown := True;
end;

{ the views a dock arrangement names (Group<i>=area,size,active,view,-hidden view,...) }
procedure TAppBuilder.ArrangementNames(const Section: string; Names: TStrings; Ini: TCustomIniFile);
var
  F: TStringList;
  I, K: Integer;
  S: string;
begin
  if Ini = nil then
    Ini := Settings;
  Names.Clear;
  F := TStringList.Create;
  try
    for I := 1 to Ini.ReadInteger(Section, 'Groups', 0) do
    begin
      F.CommaText := Ini.ReadString(Section, 'Group' + IntToStr(I), '');
      for K := 3 to F.Count - 1 do
      begin
        S := F[K];
        if Copy(S, 1, 1) = '-' then
          Delete(S, 1, 1);
        Names.Add(S);
      end;
    end;
  finally
    F.Free;
  end;
end;

{ An arrangement of the dock applied (Section of Settings: [Panes], a desktop). The experts' views it
  names keep their places in it also while their experts have not made their forms: a view without
  a form for each (TSdExpertViews.Reserve), which the dock places and saves again. Once the experts
  of the start have loaded, the forms of the experts' views it shows are made as Delphi's desktop
  makes them (TSdExpertViews.MakeForms). The package editors it names are made for it too
  (TSdPackageTools.ReserveViews). }
procedure TAppBuilder.LoadArrangement(const Section: string; Ini: TCustomIniFile);
var
  Names: TStringList;
begin
  if Ini = nil then
    Ini := Settings;
  Names := TStringList.Create;
  try
    ArrangementNames(Section, Names, Ini);
    FExpertViews.Reserve(Names);
    FPkgs.ReserveViews(Names);
    FDock.Load(Ini, Section);
    FExpertViews.Placed(Names);
    if FExpertsLoaded then
      FExpertViews.MakeForms;
  finally
    Names.Free;
  end;
end;

{ The arrangement at start: with Autosave Desktop the one the IDE closed with ([Panes]); without
  it the chosen desktop - the one saved or loaded last -, else [Panes] as it was saved last }
function TAppBuilder.StartArrangement: string;
var
  S: string;
begin
  S := Settings.ReadString('Desktops', '.Current', '');
  if not EnvOptions.AutosaveDesktop and (S <> '') and Settings.ValueExists('Desktops', S) then
    Result := 'Desktop:' + S
  else
    Result := PaneSection;
end;

{ The experts loaded while D6 Studio starts (D6Studio.dpr, after LoadDeferredPackages) made their
  windows after the arrangement was applied (FormCreate): it is applied again for their views, and
  the ones it names keep their places; the others float when they are first shown. The windows it
  shows that their experts have not made are made now. The tool bar gets the buttons of their
  actions (FillMainBar) }
procedure TAppBuilder.ExpertsLoaded;
begin
  FExpertsLoaded := True;
  if FExpertViews.Count > 0 then
    LoadArrangement(StartArrangement);
  FillMainBar;
end;

{ The names the main form's actions had before they took Delphi 6's (experts find the IDE's
  commands by Delphi's names): a tool bar kept with them
  ([ToolbarButtons]) is read with today's }
const
  RenamedActions: array[0 .. 130] of array[0 .. 1] of string = (
    (
      'aNewApp',
      'FileNewVclApplicationCommand'
    ),
    (
      'aNewDataModule',
      'FileNewVclDataModuleCommand'
    ),
    (
      'aNewForm',
      'FileNewVclFormCommand'
    ),
    (
      'aNewFrame',
      'FileNewVclFrameCommand'
    ),
    (
      'aNewUnit',
      'FileNewUnitCommand'
    ),
    (
      'aNewOther',
      'FileNewCommand'
    ),
    (
      'aOpen',
      'FileOpenCommand'
    ),
    (
      'aOpenProject',
      'FileOpenProjectCommand'
    ),
    (
      'aSave',
      'FileSaveCommand'
    ),
    (
      'aSaveAs',
      'FileSaveAsCommand'
    ),
    (
      'aSaveProjectAs',
      'FileSaveProjectAsCommand'
    ),
    (
      'aSaveAll',
      'FileSaveAllCommand'
    ),
    (
      'aClose',
      'FileCloseCommand'
    ),
    (
      'aCloseAll',
      'FileCloseAllCommand'
    ),
    (
      'aUseUnit',
      'FileUseUnitCommand'
    ),
    (
      'aPrint',
      'FilePrintCommand'
    ),
    (
      'aExit',
      'FileExitCommand'
    ),
    (
      'aUndo',
      'EditUndoCommand'
    ),
    (
      'aRedo',
      'EditRedoCommand'
    ),
    (
      'aCut',
      'EditCutCommand'
    ),
    (
      'aCopy',
      'EditCopyCommand'
    ),
    (
      'aPaste',
      'EditPasteCommand'
    ),
    (
      'aDelete',
      'EditDeleteCommand'
    ),
    (
      'aSelectAll',
      'EditSelectAllCommand'
    ),
    (
      'aAlignGrid',
      'EditAlignGridCommand'
    ),
    (
      'aBringFront',
      'EditFrontCommand'
    ),
    (
      'aSendBack',
      'EditBackCommand'
    ),
    (
      'aAlignDlg',
      'EditAlignCommand'
    ),
    (
      'aSizeDlg',
      'EditSizeCommand'
    ),
    (
      'aScaleDlg',
      'EditScaleCommand'
    ),
    (
      'aTabOrder',
      'EditTabOrderCommand'
    ),
    (
      'aCreationOrder',
      'EditCreationOrderCommand'
    ),
    (
      'aFlipAll',
      'EditFlipChildrenAllCommand'
    ),
    (
      'aFlipSelected',
      'EditFlipChildrenSelectedCommand'
    ),
    (
      'aLock',
      'EditLockControlsCommand'
    ),
    (
      'aFind',
      'SearchFindCommand'
    ),
    (
      'aFindInFiles',
      'SearchFileFindCommand'
    ),
    (
      'aReplace',
      'SearchReplaceCommand'
    ),
    (
      'aSearchAgain',
      'SearchAgainCommand'
    ),
    (
      'aIncSearch',
      'SearchIncrementalCommand'
    ),
    (
      'aGotoLine',
      'SearchGoToCommand'
    ),
    (
      'aFindError',
      'SearchFindErrCommand'
    ),
    (
      'aBrowseSymbol',
      'SearchSymbolCommand'
    ),
    (
      'aViewProject',
      'ViewPrjMgrCommand'
    ),
    (
      'aViewInspector',
      'ViewObjInspCommand'
    ),
    (
      'aViewStructure',
      'ViewObjTreeViewCommand'
    ),
    (
      'aViewTodo',
      'ViewToDoListCommand'
    ),
    (
      'aViewBrowser',
      'ViewBrowserCommand'
    ),
    (
      'aViewCodeExplorer',
      'ViewCodeExplorerCommand'
    ),
    (
      'aViewCompList',
      'ViewCompListCommand'
    ),
    (
      'aViewWindowList',
      'ViewWindowListCommand'
    ),
    (
      'aViewMsgInfo',
      'ViewAddlMsgInfoCommand'
    ),
    (
      'aViewBreaks',
      'DebugBreakPointsCommand'
    ),
    (
      'aViewStack',
      'DebugCallStackCommand'
    ),
    (
      'aViewWatches',
      'DebugWatchesCommand'
    ),
    (
      'aViewLocals',
      'DebugLocalVariablesCommand'
    ),
    (
      'aViewThreads',
      'DebugThreadsCommand'
    ),
    (
      'aViewModules',
      'DebugModulesCommand'
    ),
    (
      'aViewLog',
      'DebugEventLogCommand'
    ),
    (
      'aViewCPU',
      'DebugCPUCommand'
    ),
    (
      'aViewFPU',
      'DebugFPUCommand'
    ),
    (
      'aSaveDesktop',
      'ViewSaveDesktopCommand'
    ),
    (
      'aDeleteDesktop',
      'ViewDeleteDesktopCommand'
    ),
    (
      'aDebugDesktop',
      'ViewRuntimeDesktopCommand'
    ),
    (
      'aToggleForm',
      'ViewToggleFormCommand'
    ),
    (
      'aViewUnits',
      'ViewUnitCommand'
    ),
    (
      'aViewForms',
      'ViewFormCommand'
    ),
    (
      'aViewTypeLib',
      'ViewTypeLibraryCommand'
    ),
    (
      'aNextWindow',
      'ViewNextWindow'
    ),
    (
      'aAddToProject',
      'ProjectAddCommand'
    ),
    (
      'aRemoveFromProject',
      'ProjectRemoveCommand'
    ),
    (
      'aImportTypeLib',
      'ProjectImportTypeLibraryCommand'
    ),
    (
      'aAddToRepository',
      'ProjectAddRepositoryCommand'
    ),
    (
      'aViewSource',
      'ProjectViewSourceCommand'
    ),
    (
      'aAddNewProject',
      'ProjectAddNewProjectCommand'
    ),
    (
      'aAddExistingProject',
      'ProjectAddExistingProjectCommand'
    ),
    (
      'aCompile',
      'ProjectCompileCommand'
    ),
    (
      'aBuild',
      'ProjectBuildCommand'
    ),
    (
      'aSyntax',
      'ProjectSyntaxCommand'
    ),
    (
      'aProjInfo',
      'ProjectInformationCommand'
    ),
    (
      'aCompileAll',
      'ProjectCompileAllCommand'
    ),
    (
      'aBuildAll',
      'ProjectBuildAllCommand'
    ),
    (
      'aProjOptions',
      'ProjectOptionsCommand'
    ),
    (
      'aRun',
      'RunRunCommand'
    ),
    (
      'aRunNoDebug',
      'RunRunNoDebugCommand'
    ),
    (
      'aAttach',
      'RunAttachCommand'
    ),
    (
      'aParamsDlg',
      'RunParametersCommand'
    ),
    (
      'aRegisterCom',
      'RunRegisterComCommand'
    ),
    (
      'aUnregisterCom',
      'RunUnregisterComCommand'
    ),
    (
      'aStepOver',
      'RunStepOverCommand'
    ),
    (
      'aTraceInto',
      'RunTraceIntoCommand'
    ),
    (
      'aTraceToSource',
      'RunTraceToSourceCommand'
    ),
    (
      'aRunToCursor',
      'RunGotoCursorCommand'
    ),
    (
      'aStepOut',
      'RunUntilReturnCommand'
    ),
    (
      'aShowExecPoint',
      'RunShowCSIPCommand'
    ),
    (
      'aPause',
      'RunPauseCommand'
    ),
    (
      'aReset',
      'RunResetCommand'
    ),
    (
      'aDetach',
      'RunDetachCommand'
    ),
    (
      'aInspect',
      'RunInspectCommand'
    ),
    (
      'aEvaluate',
      'RunEvalModCommand'
    ),
    (
      'aAddWatch',
      'RunAddWatchCommand'
    ),
    (
      'aSourceBP',
      'RunAddSourceBreakpointCommand'
    ),
    (
      'aAddressBP',
      'RunAddAddressBreakpointCommand'
    ),
    (
      'aDataBP',
      'RunAddDataBreakpointCommand'
    ),
    (
      'aModuleBP',
      'RunAddModuleLoadBreakpointCommand'
    ),
    (
      'aNewComponent',
      'ComponentNewCommand'
    ),
    (
      'aInstallComponent',
      'ComponentAddtoPackageCommand'
    ),
    (
      'aImportAX',
      'ComponentImportAXCCommand'
    ),
    (
      'aCompTemplate',
      'ComponentInstallCompositeCommand'
    ),
    (
      'aPackages',
      'ComponentInstallPackagesCommand'
    ),
    (
      'aConfigPalette',
      'ComponentPaletteCommand'
    ),
    (
      'aEnvOptions',
      'ToolsOptionsCommand'
    ),
    (
      'aEditorOptions',
      'ToolsEditorOptionsCommand'
    ),
    (
      'aDebuggerOptions',
      'ToolsDebuggerOptionsCommand'
    ),
    (
      'aRepository',
      'ToolsGalleryCommand'
    ),
    (
      'aConfigTools',
      'ToolsToolsCommand'
    ),
    (
      'aHelpContents',
      'HelpContentsCommand'
    ),
    (
      'aHelpTools',
      'HelpDelphiToolsCommand'
    ),
    (
      'aHelpWinSDK',
      'HelpWinSDKCommand'
    ),
    (
      'aAbout',
      'HelpAboutCommand'
    ),
    (
      'aDsnViewAsText',
      'ViewSwapSourceFormCommand'
    ),
    (
      'aTbCustomize',
      'ViewCustomizeCommand'
    ),
    (
      'aHelpVclRef',
      'HelpVclRefCommand'
    ),
    (
      'aAddTodo',
      'EditAddToDoItemCommand'
    ),
    (
      'aCompleteClass',
      'ecCompleteClass'
    ),
    (
      'aDsnAlignGrid',
      'EditAlignGridCommand'
    ),
    (
      'aDsnBringFront',
      'EditFrontCommand'
    ),
    (
      'aDsnSendBack',
      'EditBackCommand'
    ),
    (
      'aDsnCreationOrder',
      'EditCreationOrderCommand'
    ),
    (
      'aDiagZoomIn',
      'aZoomIn'
    ),
    (
      'aDiagZoomOut',
      'aZoomOut'
    )
  );

function CurrentActionNames(const Buttons: string): string;
var
  L: TStringList;
  I, K: Integer;
begin
  L := TStringList.Create;
  try
    L.CommaText := Buttons;
    for I := 0 to L.Count - 1 do
      for K := Low(RenamedActions) to High(RenamedActions) do
        if L[I] = RenamedActions[K, 0] then
        begin
          L[I] := RenamedActions[K, 1];
          Break;
        end;
    Result := L.CommaText;
  finally
    L.Free;
  end;
end;

{ a saved list of MainBar's buttons without aDesktops, which is no button of the tool bar (the
  desktops are the title bar's box), and without the separators it leaves at the end }
function TAppBuilder.WithoutDesktopsButton(const Buttons: string): string;
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    L.CommaText := Buttons;
    for I := L.Count - 1 downto 0 do
      if SameText(L[I], aDesktops.Name) then
        L.Delete(I);
    while (L.Count > 0) and (L[L.Count - 1] = '-') do
      L.Delete(L.Count - 1);
    Result := L.CommaText;
  finally
    L.Free;
  end;
end;

procedure TAppBuilder.LoadBands;
begin
  { Customize | Reset: the bar as the .dfm has it }
  if FDefaultButtons = '' then
    FDefaultButtons := ToolbarButtonsText(MainBar);
  { stored again as the bar shows it (the desktop combo box was once stored as a '-'): a list
    that is the .dfm's after all goes. Not while it names an action that is not there: an
    expert's comes when the expert loads, after this (ExpertsLoaded) }
  if FillMainBar then
    StoreToolbarButtons(MainBar);
  FBarTooltips := Settings.ReadBool(ToolbarSection, 'ShowTooltips', True);
  FBarShortcuts := Settings.ReadBool(ToolbarSection, 'ShowShortcuts', True);
  ApplyBarHints;
end;

{ MainBar's buttons as [ToolbarButtons] keeps them (without the key: the .dfm's). Kept with names
  of actions that are not there - an expert's before it loads, or after its package is removed -,
  the bar is filled without them and the key keeps them: the buttons come back when the actions
  do (ExpertsLoaded, HostPaletteChanged, HostPackageUnloaded fill the bar again). The bar is
  filled only while the main form's own buttons differ from what the key can have now; the buttons
  an expert put on the bar itself stay (FillToolbar). False: a name was not found }
function TAppBuilder.FillMainBar: Boolean;
var
  S: string;
  Missing: Boolean;
begin
  Result := True;
  S := WithoutDesktopsButton(CurrentActionNames(Settings.ReadString('ToolbarButtons', MainBar.Name, '')));
  { a list as the .dfm has it is no customization: the bar follows the .dfm, also its changes }
  if (S <> '') and (S = FDefaultButtons) then
  begin
    Settings.DeleteKey('ToolbarButtons', MainBar.Name);
    S := '';
  end;
  if S = '' then
    Exit;
  S := AvailableButtons(S, Missing);
  Result := not Missing;
  if S = ToolbarButtonsText(MainBar) then
    Exit;
  FreezeToolRow(True);
  try
    FillToolbar(MainBar, S);
  finally
    FreezeToolRow(False);
  end;
end;

{ The tool row while its bars change (Freeze True ... False): nothing is drawn meanwhile - the
  VCL makes every button of a bar again for each one it gets or loses -, then the row is drawn
  once }
procedure TAppBuilder.FreezeToolRow(Freeze: Boolean);
begin
  UIFreezeRedraw(ToolRow, Freeze);
end;

{ where a button goes at the end of a bar }
function BarEnd(Bar: TToolBar): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Bar.ControlCount - 1 do
    if Bar.Controls[I].BoundsRect.Right > Result then
      Result := Bar.Controls[I].BoundsRect.Right;
end;

{ a tool bar's items (action names, '-' a separator) without the separators that separate nothing:
  at the start, at the end, after another - the ones items left out left alone }
procedure DropLoneSeparators(L: TStrings);
var
  I: Integer;
begin
  for I := L.Count - 1 downto 0 do
    if (L[I] = '-') and ((I = 0) or (I = L.Count - 1) or (L[I + 1] = '-')) then
      L.Delete(I);
end;

{ a command of the tool bar by its name: the main form's own, else one of ActionList - the
  experts put theirs there (INTAServices.ActionList) without the main form as their owner }
function TAppBuilder.ToolbarAction(const Name: string): TAction;
var
  C: TComponent;
  I: Integer;
begin
  C := FindComponent(Name);
  if C is TAction then
  begin
    Result := TAction(C);
    Exit;
  end;
  for I := 0 to ActionList.ActionCount - 1 do
  begin
    C := ActionList.Actions[I];
    if (C is TAction) and SameText(C.Name, Name) then
    begin
      Result := TAction(C);
      Exit;
    end;
  end;
  Result := nil;
end;

{ the buttons of a list of action names that can be made now: without the names of actions that
  are not there (Missing) - an expert's before it loads, or after its package is removed - and the
  separators they leave alone }
function TAppBuilder.AvailableButtons(const Buttons: string; out Missing: Boolean): string;
var
  L: TStringList;
  I: Integer;
begin
  Missing := False;
  L := TStringList.Create;
  try
    L.CommaText := Buttons;
    for I := L.Count - 1 downto 0 do
      if (L[I] <> '-') and (ToolbarAction(L[I]) = nil) then
      begin
        L.Delete(I);
        Missing := True;
      end;
    DropLoneSeparators(L);
    Result := L.CommaText;
  finally
    L.Free;
  end;
end;

{ one button of a bar before the button at X (at BarEnd: the last): Item an action's name or '-'
  (a separator); Open and Run get their drop-down menus as in Delphi. nil: no such action }
function TAppBuilder.NewToolButton(Bar: TToolBar; const Item: string; X: Integer): TToolButton;
var
  A: TAction;
begin
  Result := nil;
  A := nil;
  if Item <> '-' then
  begin
    A := ToolbarAction(Item);
    if A = nil then
      Exit;
  end;
  Result := TToolButton.Create(Self);
  if A = nil then
  begin
    Result.Style := tbsSeparator;
    Result.Width := 8;
  end
  else
  begin
    Result.Action := A;
    if A = FileOpenCommand then
      Result.DropdownMenu := ClosedFilesPopup
    else if A = RunRunCommand then
      Result.DropdownMenu := ProcessMenu;
    if Result.DropdownMenu <> nil then
      Result.Style := tbsDropDown;
  end;
  Result.Left := X;
  Result.Parent := Bar;
end;

{ a tool bar's own buttons from a list of action names ('-' a separator: AvailableButtons). The
  buttons an expert put on the bar itself (TKitToolButtons, the OTA demo's: not the main form's -
  its own, which frees them) are never freed: they follow the list's in their order, hidden while
  the list has their action (they would be there twice) and a separator of theirs while it
  separates nothing, shown again when the list no longer has it (a Reset); one whose action is
  gone (its package removed) goes }
procedure TAppBuilder.FillToolbar(Bar: TToolBar; const Buttons: string);
var
  L, Shown: TStringList;
  Theirs: TList;
  I, Listed: Integer;
  B: TToolButton;
begin
  L := TStringList.Create;
  Shown := TStringList.Create;
  Theirs := TList.Create;
  try
    L.CommaText := Buttons;
    Listed := L.Count;
    { every button in the bar's order, the hidden ones too (ToolbarButtons has those shown); Buttons
      lists every control: TObject, not to make "is" a test for nil (ToolbarButtons) }
    for I := 0 to Bar.ButtonCount - 1 do
      if TObject(Bar.Buttons[I]) is TToolButton then
        Theirs.Add(Bar.Buttons[I]);
    for I := Theirs.Count - 1 downto 0 do
    begin
      B := TToolButton(Theirs[I]);
      if (B.Owner = Self) or ((B.Style <> tbsSeparator) and (B.Action = nil)) then
      begin
        Theirs.Delete(I);
        B.Free;
      end
      else
        B.Parent := nil;
    end;
    for I := 0 to Theirs.Count - 1 do
    begin
      B := TToolButton(Theirs[I]);
      if B.Style = tbsSeparator then
        L.AddObject('-', B)
      else if (B.Action.Name = '') or (L.IndexOf(B.Action.Name) < 0) or (L.IndexOf(B.Action.Name) >= Listed) then
        L.AddObject(B.Action.Name, B);
    end;
    DropLoneSeparators(L);
    for I := 0 to L.Count - 1 do
      if L.Objects[I] = nil then
        NewToolButton(Bar, L[I], BarEnd(Bar))
      else
        Shown.AddObject('', L.Objects[I]);
    for I := 0 to Theirs.Count - 1 do
    begin
      B := TToolButton(Theirs[I]);
      B.Visible := Shown.IndexOfObject(B) >= 0;
      B.Left := BarEnd(Bar);
      B.Parent := Bar;
    end;
  finally
    Theirs.Free;
    Shown.Free;
    L.Free;
  end;
end;

{ --- Customize (the tool bars' menu) --- }

{ the buttons of a bar shown, from left to right (separators too; not other controls on it, nor an
  expert's button FillToolbar hides). From
  Controls: Buttons lists every control, and as Buttons[I] is declared a TToolButton, the
  compiler makes "Buttons[I] is TToolButton" a test for nil - the Desktop bar's combo box passed,
  counted as a button by the drops and stored as a separator }
function TAppBuilder.ToolbarButtons(Bar: TToolBar): TList;
var
  I, K: Integer;
  C: TControl;
begin
  Result := TList.Create;
  for I := 0 to Bar.ControlCount - 1 do
  begin
    C := Bar.Controls[I];
    if not(C is TToolButton) or not C.Visible then
      Continue;
    K := 0;
    while (K < Result.Count) and (TToolButton(Result[K]).Left <= C.Left) do
      Inc(K);
    Result.Insert(K, C);
  end;
end;

{ ... as [ToolbarButtons] keeps them: the actions' names, '-' a separator - the buttons the main
  form made, not those an expert put on the bar itself (TKitToolButtons, the OTA demo's), which it
  puts there again at every start; one moved by Customize becomes the main form's }
function TAppBuilder.ToolbarButtonsText(Bar: TToolBar): string;
var
  L: TList;
  S: TStringList;
  I: Integer;
  B: TToolButton;
begin
  L := ToolbarButtons(Bar);
  S := TStringList.Create;
  try
    for I := 0 to L.Count - 1 do
    begin
      B := TToolButton(L[I]);
      if B.Owner <> Self then
        Continue;
      if (B.Style = tbsSeparator) or (B.Action = nil) then
        S.Add('-')
      else
        S.Add(B.Action.Name);
    end;
    Result := S.CommaText;
  finally
    S.Free;
    L.Free;
  end;
end;

{ a bar keeps the buttons it has now; the .dfm's are not stored: the bar keeps following the
  .dfm (Reset) }
procedure TAppBuilder.StoreToolbarButtons(Bar: TToolBar);
var
  S: string;
begin
  S := ToolbarButtonsText(Bar);
  if S = FDefaultButtons then
    Settings.DeleteKey('ToolbarButtons', Bar.Name)
  else
    Settings.WriteString('ToolbarButtons', Bar.Name, S);
end;

{ the tool bar when a point of the screen is over it (a little beyond its ends as well: there a
  drop goes first or last), and the place among its buttons there }
function TAppBuilder.BarAt(const ScreenPt: TPoint; out Index: Integer): TToolBar;
var
  R: TRect;
  P: TPoint;
  L: TList;
begin
  Result := nil;
  Index := 0;
  R := MainBar.BoundsRect;
  InflateRect(R, 6, 0);
  OffsetRect(R, ToolRow.ClientOrigin.X, ToolRow.ClientOrigin.Y);
  if not PtInRect(R, ScreenPt) then
    Exit;
  Result := MainBar;
  P := Result.ScreenToClient(ScreenPt);
  L := ToolbarButtons(Result);
  try
    while (Index < L.Count) and (TToolButton(L[Index]).Left + TToolButton(L[Index]).Width div 2 < P.X) do
      Inc(Index);
  finally
    L.Free;
  end;
end;

{ A command of the Commands page or a button of a bar dropped at a point: onto a bar it goes
  there, a button dropped off the bars is gone (Delphi's way of removing one) }
procedure TAppBuilder.CustomizeDrop(Sender: TObject; Action: TBasicAction; Source: TToolButton;
  const ScreenPt: TPoint; Drop: Boolean; var Accept: Boolean);
var
  Target, From: TToolBar;
  Index, X: Integer;
  Item: string;
  Btns: TList;
  Before: TToolButton;
begin
  Target := BarAt(ScreenPt, Index);
  if Action = nil then
    Item := '-'
  else
    Item := Action.Name;
  Accept := (Target <> nil) and (Item <> '');
  if not Drop or (Item = '') then
    Exit;
  if not Accept then
    Target := nil; // as off the bars: a button goes, a command not
  if (Source = nil) and (Target = nil) then
    Exit;
  { the button the new one goes before (nil: the last) }
  Before := nil;
  if Target <> nil then
  begin
    Btns := ToolbarButtons(Target);
    try
      if Index < Btns.Count then
        Before := TToolButton(Btns[Index]);
      { where it was }
      if (Source <> nil) and ((Before = Source) or ((Index > 0) and (Btns[Index - 1] = Source))) then
        Exit;
    finally
      Btns.Free;
    end;
  end;
  From := nil;
  if Source <> nil then
    From := Source.Parent as TToolBar;
  { one button goes, one comes - the rest of the bar stays }
  FreezeToolRow(True);
  try
    Source.Free;
    if Target <> nil then
    begin
      if Before <> nil then
        X := Before.Left
      else
        X := BarEnd(Target);
      NewToolButton(Target, Item, X);
      StoreToolbarButtons(Target);
    end;
    if (From <> nil) and (From <> Target) then
      StoreToolbarButtons(From);
  finally
    FreezeToolRow(False);
  end;
end;

{ Reset... of the tool bar's menu: its buttons as the .dfm has them, after Delphi's question }
procedure TAppBuilder.ResetToolbar;
begin
  if MessageBox(Handle, PChar(Format('Reset changes made to the ''%s'' toolbar?', [MainBar.Caption])),
    'Confirm', MB_OKCANCEL or MB_ICONQUESTION) <> IDOK then
    Exit;
  FreezeToolRow(True);
  try
    FillToolbar(MainBar, FDefaultButtons);
    StoreToolbarButtons(MainBar);
  finally
    FreezeToolRow(False);
  end;
end;

procedure TAppBuilder.CustomizeOptions(Sender: TObject);
begin
  FBarTooltips := FCustomize.ShowTooltips;
  FBarShortcuts := FCustomize.ShowShortcuts;
  Settings.WriteBool(ToolbarSection, 'ShowTooltips', FBarTooltips);
  Settings.WriteBool(ToolbarSection, 'ShowShortcuts', FBarShortcuts);
  ApplyBarHints;
end;

procedure TAppBuilder.CustomizeClosed(Sender: TObject);
begin
  FCustomize := nil;
end;

{ Customize | Options: tooltips on the tool bar or none }
procedure TAppBuilder.ApplyBarHints;
begin
  MainBar.ShowHint := FBarTooltips;
end;

type
  TControlAccess = class(TControl); // a control's Action (protected in TControl)

{ ... with the shortcut key of a command's control (Customize | Options | Show shortcut keys on
  tooltips) after a tab: the hint window shows it in grey at the right end (SdHints.TSdHintWindow;
  the VCL's own " (F9)" is off, FormCreate) }
{ an Alt that made the wheel zoom (SdZoom: Alt as the zoom key) opens no menu when it is released.
  F1 alone, in any form of the IDE's, modal dialogs too (their keys come here before the VCL's
  shortcuts and WM_HELP): the help of the dialog, Options page or view that has the keyboard
  (ContextHelp); where it has none, the key goes on - in the code editor to Topic Search.
  Msg is a tagMSG, not its alias TMsg: TMessageEvent's type information names tagMSG, and Delphi 6's
  form designer compares the names as text when it opens the form }
procedure TAppBuilder.AppMessage(var Msg: tagMSG; var Handled: Boolean);
begin
  UINextActionPass; // what the message runs updates the states it needs first (SdUI)
  if (Msg.Message = WM_SYSKEYUP) and (Msg.wParam = VK_MENU) and TakeZoomAlt then
    Handled := True
  else if (Msg.Message = WM_KEYDOWN) and (Msg.wParam = VK_F1) and (GetKeyState(VK_SHIFT) >= 0) and
    (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_MENU) >= 0) then
    Handled := ContextHelp(Msg.HWND);
end;

procedure TAppBuilder.AppShowHint(var HintStr: string; var CanShow: Boolean; var HintInfo: THintInfo);
var
  C: TControl;
  A: TBasicAction;
  R: TRect;
  S: string;
begin
  C := HintInfo.HintControl;
  { the To-Do List: the whole text of a cell that is cut (Show ToolTips when Clipped) - again
    when the pointer goes to another cell }
  if C = FTodoView.TodoList then
  begin
    CanShow := FTodoView.CellHint(HintInfo.CursorPos, S, R);
    if CanShow then
    begin
      HintStr := S;
      HintInfo.CursorRect := R;
      HintInfo.HintMaxWidth := FTodoView.TodoList.ClientWidth;
    end;
    Exit;
  end;
  if not FBarShortcuts or (C = nil) or (HintStr = '') then
    Exit;
  A := TControlAccess(C).Action;
  if (A is TCustomAction) and (TCustomAction(A).ShortCut <> 0) then
    HintStr := HintStr + #9 + ShortCutToText(TCustomAction(A).ShortCut);
end;

{ Delphi's Customize stays open beside the IDE. Every command with an icon can go on a bar: by
  the menu of
  the main menu that has it (its items and submenus), the others - the local menus' commands, the
  designer's alignments - by their category }
procedure TAppBuilder.ShowCustomize;

  { aDesktops is never a button of a customized bar: the desktops are the title bar's box }
  function Listed(A: TBasicAction): Boolean;
  begin
    Result := (A is TCustomAction) and (A.Name <> '') and (A <> aDesktops) and
      (TCustomAction(A).ActionList = ActionList) and (TCustomAction(A).ImageIndex >= 0);
  end;

  procedure AddItems(const Category: string; M: TMenuItem);
  var
    I: Integer;
  begin
    for I := 0 to M.Count - 1 do
    begin
      if Listed(M[I].Action) then
        FCustomize.AddCommand(Category, TContainedAction(M[I].Action));
      AddItems(Category, M[I]);
    end;
  end;

var
  I: Integer;
  A: TContainedAction;
begin
  if FCustomize = nil then
  begin
    FCustomize := TCustomizeDlg.Create(Self);
    FCustomize.OnClosed := CustomizeClosed;
    FCustomize.Images := Icons;
    FCustomize.AddBar(MainBar);
    for I := 0 to MainMenu.Items.Count - 1 do
      AddItems(CommandCaption(MainMenu.Items[I].Caption), MainMenu.Items[I]);
    for I := 0 to ActionList.ActionCount - 1 do
    begin
      A := ActionList.Actions[I];
      if Listed(A) then
        if A.Category <> '' then
          FCustomize.AddCommand(A.Category, A)
        else
          FCustomize.AddCommand('Other', A);
    end;
    FCustomize.ShowTooltips := FBarTooltips;
    FCustomize.ShowShortcuts := FBarShortcuts;
    FCustomize.OnDrop := CustomizeDrop;
    FCustomize.OnOptions := CustomizeOptions;
    FCustomize.Start;
  end;
  FCustomize.Show;
end;

{ the list of the Messages / Search Results view whose menu is open (Messages by default) - of
  Messages the group shown, Build or an expert's }
function TAppBuilder.MenuList: TListBox;
begin
  if (FMenuPanel <> nil) and (FMenuPanel.Control = FSearchView) then
    Result := FSearchView.SearchList
  else if (FMenuPanel <> nil) and (FMenuPanel.Control is TListBox) then
    Result := TListBox(FMenuPanel.Control)
  else if (FMenuPanel <> nil) and (FMenuPanel.Control = FMsgView) and (FMsgView.ShownList <> nil) then
    Result := FMsgView.ShownList
  else
    Result := MessageList;
end;

{ the dock's commands at the end of each view's menu, the same in every one (made here, not in
  the menus' .dfm): the submenu Dock - Dock Left ... Dock in Editor Area, Floating -, Tabs, Show Captions (on a
  view's tool bar only), Auto Hide, and Close where
  Delphi's items of the menu have no Hide (PaneMenuPopup sets their states); the separator only
  after items of the view. Each carries DockItemTag (ShowDockItems). }
const
  DockItemTag = $D0C;

procedure TAppBuilder.AddDockItems(const Menus: array of TPopupMenu);
var
  I, K: Integer;
  M: TPopupMenu;
  Dock, Tabs, Center: TMenuItem;
  E: TSdDockEdge;
  HasHide: Boolean;

  function NewItem(Parent: TMenuItem; Action: TBasicAction; const ACaption: string; Group: Byte;
    Radio: Boolean): TMenuItem;
  begin
    Result := TMenuItem.Create(M.Owner);
    if Action <> nil then
      Result.Action := Action
    else
      Result.Caption := ACaption;
    Result.GroupIndex := Group;
    Result.RadioItem := Radio;
    Result.Tag := DockItemTag;
    Parent.Add(Result);
  end;

begin
  for I := Low(Menus) to High(Menus) do
  begin
    M := Menus[I];
    HasHide := False;
    for K := 0 to M.Items.Count - 1 do
      if M.Items[K].Action = aPaneHide then
        HasHide := True;
    if M.Items.Count > 0 then
      NewItem(M.Items, nil, cLineCaption, 0, False);
    Dock := NewItem(M.Items, nil, 'Doc&king', 0, False);
    NewItem(Dock, aPaneLeft, '', 0, True);
    NewItem(Dock, aPaneRight, '', 0, True);
    NewItem(Dock, aPaneBottom, '', 0, True);
    NewItem(Dock, aPaneBottomFull, '', 0, True);
    Center := NewItem(Dock, nil, 'Dock in &Editor Area', 0, False);
    for E := Low(TSdDockEdge) to High(TSdDockEdge) do
      NewItem(Center, CenterPaneAction(E), '', 8, True);
    NewItem(Dock, aPaneFloat, '', 0, True);
    Tabs := NewItem(M.Items, nil, '&Tabs', 0, False);
    NewItem(Tabs, aTabsTop, '', 7, True);
    NewItem(Tabs, aTabsBottom, '', 7, True);
    NewItem(Tabs, aTabsLeft, '', 7, True);
    NewItem(Tabs, aTabsRight, '', 7, True);
    NewItem(M.Items, aBarCaptions, '', 0, False);
    NewItem(M.Items, aAutoHide, '', 0, False);
    if not HasHide then
      NewItem(M.Items, aPaneClose, '', 0, False);
  end;
end;

{ the dock's commands of a view's menu (AddDockItems) shown or hidden; an item of an action that is hidden (Show
  Captions off a tool bar) stays hidden }
procedure TAppBuilder.ShowDockItems(Menu: TPopupMenu; Value: Boolean);
var
  I: Integer;
  Item: TMenuItem;
begin
  for I := 0 to Menu.Items.Count - 1 do
  begin
    Item := Menu.Items[I];
    if Item.Tag <> DockItemTag then
      Continue;
    if Item.Action is TCustomAction then
      Item.Visible := Value and TCustomAction(Item.Action).Visible
    else
      Item.Visible := Value;
  end;
end;

{ a view's menu and the actions only it has, in the view's unit (its .dfm): carried out here -
  Handler for every action (a few have another one, set after the call) -, with the IDE's icons,
  the views' OnPopup (PaneMenuPopup) and drawn as every menu (the .dfm links nothing of this form:
  a designer would bind "AppBuilder.<x>" to the running IDE's own main form) }
procedure TAppBuilder.WireViewMenu(Menu: TPopupMenu; Actions: TActionList; Handler: TNotifyEvent);
var
  I: Integer;
begin
  Menu.Images := Icons;
  Menu.OnPopup := PaneMenuPopup;
  Actions.Images := Icons;
  for I := 0 to Actions.ActionCount - 1 do
    Actions.Actions[I].OnExecute := Handler;
  UIOwnActionStates(Actions.Owner); // their states are UpdateActionStates' (or the view's own OnUpdate)
  UIOwnerDrawMenus(Menu.Owner);
end;

{ The local menu of a view (Delphi 6's for that window), shown on the view, its caption or its
  tab: on the caption the dock commands are about the whole group, elsewhere about the view.
  The states of the view's commands are set here. }
procedure TAppBuilder.PaneMenuPopup(Sender: TObject);
var
  C: TComponent;
  L: TListBox;
  EP: TEditorPage;
  EE: TCIError;
  W: TWatchItem;
  E: TSdDockEdge;
  Dockable, InCenter: Boolean;
begin
  { the idle update's states first: a right click chose the node under it just now (PkgTreeMouseDown)
    and the menu opens before the next idle pass - the Project Manager's and the package editors'
    commands would still be those of the node chosen before }
  UpdateActionStates;
  C := TPopupMenu(Sender).PopupComponent;
  FMenuPanel := FDock.PanelOf(C);
  FMenuGroup := C is TSdDockCaption;
  { the Project Manager's Build Configuration: the configurations of the project chosen }
  if Sender = FProjView.ProjPopup then
    UpdateBuildConfigItems(FProjView.pmProjConfigs, FGroup.LoadedProjectOf(FProjView.SelectedProject));
  { Show Captions: opened on a view's tool bar (or a button of it) }
  if (C is TToolButton) and (TToolButton(C).Parent is TToolBar) then
    FMenuBar := TToolBar(TToolButton(C).Parent)
  else if C is TToolBar then
    FMenuBar := TToolBar(C)
  else
    FMenuBar := nil;
  if not UIIsViewToolBar(FMenuBar) then
    FMenuBar := nil;
  aBarCaptions.Visible := FMenuBar <> nil;
  aBarCaptions.Checked := (FMenuBar <> nil) and FMenuBar.ShowCaptions;
  { by the edge: a column beside an area (side by side) is docked at that edge too; a centre
    area's view has its side in Dock in Editor Area }
  InCenter := (FMenuPanel <> nil) and not FMenuPanel.Group.Floating and FMenuPanel.Group.Area.InCenter;
  aPaneLeft.Checked := (FMenuPanel <> nil) and not FMenuPanel.Group.Floating and not InCenter and
    (FMenuPanel.Group.Area.Edge = FLeftArea.Edge);
  aPaneRight.Checked := (FMenuPanel <> nil) and not FMenuPanel.Group.Floating and not InCenter and
    (FMenuPanel.Group.Area.Edge = FRightArea.Edge);
  aPaneBottom.Checked := (FMenuPanel <> nil) and not FMenuPanel.Group.Floating and not InCenter and
    (FMenuPanel.Group.Area.Edge = FBottomArea.Edge) and not FMenuPanel.Group.Area.Outer;
  aPaneBottomFull.Checked := (FMenuPanel <> nil) and FMenuPanel.Group.Area.Outer and
    (FMenuPanel.Group.Area.Edge = FBottomFullArea.Edge);
  aPaneFloat.Checked := (FMenuPanel <> nil) and FMenuPanel.Group.Floating;
  { a float-only view (TSdDock.SetFloatOnly) stays where it is }
  Dockable := (FMenuPanel = nil) or not FMenuPanel.Group.FloatOnly;
  aPaneLeft.Enabled := Dockable;
  aPaneRight.Enabled := Dockable;
  aPaneBottom.Enabled := Dockable;
  aPaneBottomFull.Enabled := Dockable;
  for E := Low(TSdDockEdge) to High(TSdDockEdge) do
  begin
    CenterPaneAction(E).Checked := InCenter and (FMenuPanel.Group.Area.Edge = E);
    CenterPaneAction(E).Enabled := Dockable;
  end;
  aPaneFloat.Enabled := Dockable;
  aAutoHide.Enabled := (FMenuPanel <> nil) and not FMenuPanel.Group.Floating; // no edge to hide at
  aTabsTop.Checked := (FMenuPanel <> nil) and (FMenuPanel.Group.TabSide = tsTop);
  aTabsBottom.Checked := (FMenuPanel <> nil) and (FMenuPanel.Group.TabSide = tsBottom);
  aTabsLeft.Checked := (FMenuPanel <> nil) and (FMenuPanel.Group.TabSide = tsLeft);
  aTabsRight.Checked := (FMenuPanel <> nil) and (FMenuPanel.Group.TabSide = tsRight);
  aAutoHide.Checked := (FMenuPanel <> nil) and FMenuPanel.Group.AutoHide;
  L := MenuList;
  { the Error List: the fixes of the error chosen (Quick Fix; the caret goes to it first) }
  if (L <> ErrorList) or not ErrorListError(EP, EE) then
    EP := nil;
  QuickFixSubmenu(pmMsgQuickFix, EP, EE, True);
  aMsgViewSource.Enabled := L.ItemIndex >= 0;
  aMsgEditSource.Enabled := L.ItemIndex >= 0;
  aMsgClear.Enabled := L.Items.Count > 0;
  aMsgSave.Enabled := L.Items.Count > 0;
  aMsgClearAll.Enabled := (MessageList.Items.Count > 0) or (FSearchView.SearchList.Items.Count > 0);
  aMsgSaveAll.Enabled := aMsgClearAll.Enabled;
  aMsgViewEditor.Enabled := ActivePage <> nil;
  aStackViewSource.Enabled := FDebug.ShownPaused and (CallStackList.ItemIndex >= 0);
  aStackEditSource.Enabled := aStackViewSource.Enabled;
  FWatchView.aWatchCopyValue.Enabled := WatchTree.Selected <> nil;
  FWatchView.aWatchCopyName.Enabled := WatchTree.Selected <> nil;
  FWatchView.aWatchDeleteAll.Enabled := WatchTree.Items.Count > 0;
  { Delphi's Watch List (WatchMenuPopup) }
  W := FDebug.SelectedWatch;
  FWatchView.aWatchEnable.Enabled := (W <> nil) and not W.Enabled;
  FWatchView.aWatchDisable.Enabled := (W <> nil) and W.Enabled;
  FWatchView.aWatchEnableAll.Enabled := FDebug.WatchCount > 0;
  FWatchView.aWatchDisableAll.Enabled := FWatchView.aWatchEnableAll.Enabled;
  FWatchView.aWatchDeleteGroup.Enabled := FDebug.WatchGroupCount > 1;
  FWatchView.aWatchMoveGroup.Enabled := (W <> nil) and (FDebug.WatchGroupCount > 1);
  FWatchView.aWatchBreakChanged.Checked := (W <> nil) and FDebug.WatchBreaks(W);
  FWatchView.aWatchBreakChanged.Enabled := (W <> nil) and (FWatchView.aWatchBreakChanged.Checked or
    (FDebug.Active and (W.Address <> 0) and (W.Size <> 0)));
  FWatchView.aWatchHeaders.Checked := FWatchView.ShowHeaders;
  if TComponent(Sender).Owner is TSdPackageView then
    FPkgs.SenderView(Sender).aPkgStatusBar.Checked := FPkgs.StatusShown;
  FRes.View.aResStatusBar.Checked := FRes.Panel.ShowStatus;
  FCpuView.UpdateCommands;
  if Sender = FWatchView.WatchPopup then
    WatchGroupMenu;
  aLogClear.Enabled := EventLogList.Items.Count > 0;
  aLogSave.Enabled := EventLogList.Items.Count > 0;
  FInspector.aOIExpand.Enabled := FInspector.Grid.SelectedRow >= 0;
  FInspector.aOICollapse.Enabled := FInspector.Grid.SelectedRow >= 0;
  if Sender = FInspector.InspPopup then
  begin
    InspViewMenu;
    InspSpellMenu;
    FInspector.ShowEditCommands(C = FInspector.Grid.InplaceEdit);
    { on the properties or their edit the menu is about them: the dock's commands on the view's caption and
      tab only }
    ShowDockItems(FInspector.InspPopup, (C is TSdDockCaption) or (C is TSdDockStrip));
  end;
  if Sender = FCompBar.CompPopup then
    FCompBar.MenuOpening;
end;


{ the commands of the views' menus that D6 Studio can do (the others are disabled) }
procedure TAppBuilder.ActViewMenu(Sender: TObject);
var
  L: TListBox;
  All: TStringList;
  S: string;
begin
  L := MenuList;
  if (Sender = aMsgViewSource) or (Sender = aMsgEditSource) then
  begin
    { the list's own double click: a compiler message, a search result, an expert's message }
    if Assigned(L.OnDblClick) then
      L.OnDblClick(L);
    if (Sender = aMsgViewSource) and L.CanFocus then
      L.SetFocus;
  end
  else if Sender = aMsgClear then
  begin
    if L = FSearchView.SearchList then
      ClearSearchResults
    else
    begin
      L.Items.Clear;
      OtaMessageGroupCleared(FMsgView.ListGroup(L));
    end;
  end
  else if Sender = aMsgClearAll then
    ClearMessageViews
  else if Sender = aMsgSave then
    SaveLinesAs('Save Messages', L.Items)
  else if Sender = aMsgSaveAll then
  begin
    All := TStringList.Create;
    try
      All.AddStrings(MessageList.Items);
      All.AddStrings(FSearchView.SearchList.Items);
      SaveLinesAs('Save All Messages', All);
    finally
      All.Free;
    end;
  end
  else if Sender = aMsgViewEditor then
  begin
    if (ActivePage <> nil) and ActivePage.CodeView and ActivePage.Editor.CanFocus then
      ActivePage.Editor.SetFocus;
  end

  else if (Sender = aStackViewSource) or (Sender = aStackEditSource) then
  begin
    FDebug.ShowStackSource;
    if (Sender = aStackViewSource) and CallStackList.CanFocus then
      CallStackList.SetFocus;
  end
  else if Sender = FWatchView.aWatchCopyValue then
    Clipboard.AsText := FDebug.SelectedWatchText(True)
  else if Sender = FWatchView.aWatchCopyName then
    Clipboard.AsText := FDebug.SelectedWatchText(False)
  else if Sender = FWatchView.aWatchDeleteAll then
    FDebug.DeleteAllWatches
    { Delphi's Watch List }
  else if Sender = FWatchView.aWatchEdit then
    FDebug.EditSelectedWatch
  else if (Sender = FWatchView.aWatchEnable) or (Sender = FWatchView.aWatchDisable) then
    FDebug.EnableSelectedWatches(Sender = FWatchView.aWatchEnable)
  else if (Sender = FWatchView.aWatchEnableAll) or (Sender = FWatchView.aWatchDisableAll) then
    FDebug.EnableAllWatches(Sender = FWatchView.aWatchEnableAll)
  else if Sender = FWatchView.aWatchAddGroup then
  begin
    { Delphi's Add Watch Group asks again for an empty name }
    S := '';
    repeat
      if not InputDialog(Self, 'Add Watch Group', '&Group Name:', S) then
        Exit;
      S := Trim(S);
      if S = '' then
        MessageBox(Handle, 'No group name entered.', 'Error', MB_OK or MB_ICONERROR);
    until S <> '';
    FDebug.AddWatchGroup(S);
  end
  else if Sender = FWatchView.aWatchDeleteGroup then
    FDebug.DeleteWatchGroup
  else if Sender = FWatchView.aWatchBreakChanged then
    FDebug.BreakWhenChanged
  else if Sender = FWatchView.aWatchHeaders then
    FWatchView.ShowHeaders := not FWatchView.ShowHeaders
    { aWatchMoveGroup is the submenu of the groups (WatchGroupMenu) }
  else if Sender = aDsnTextDFM then
  begin
    { the designer's Text DFM: the format the form file is saved in }
    if (ActivePage <> nil) and ActivePage.HasForm then
      ActivePage.DfmText := not ActivePage.DfmText;
  end
  else if Sender = aMsgCloseTab then
  begin
    { Delphi's Messages window closes the tab of a list; here the list is a view of its own }
    if FMenuPanel <> nil then
      FDock.HidePanel(FMenuPanel);
  end
  else if Sender = aLogClear then
    EventLogList.Items.Clear
  else if Sender = aLogProperties then
    ShowOptions(osDebugger, DebuggerOptionsEventLogPage)
  else if Sender = aViewHelp then
    ViewHelp
  else if Sender = aBrowseSymbolAtCursor then
    BrowseSymbolAtCursor
  else if Sender = aLogSave then
    SaveLinesAs('Save Events to File', EventLogList.Items)
  else if Sender = aLogComment then
  begin
    S := '';
    if InputDialog(Self, 'Add Comment', '&Comment:', S) and (Trim(S) <> '') then
      FDebug.AddLog(S);
  end
  else if Sender = FInspector.aOIExpand then
    FInspector.Grid.ExpandSelected(True)
  else if Sender = FInspector.aOICollapse then
    FInspector.Grid.ExpandSelected(False)
  else if Sender = FInspector.aOIProperties then
    ShowOptions(osEnvironment, EnvOptionsInspectorPage)
  else if Sender = FCompBar.aCompAdd then
    FCompBar.AddSelected
  else if Sender = FCompBar.aCompProperties then
    ShowOptions(osEnvironment, EnvOptionsComponentsPage)
  else if FCompBar.Switch(Sender) then
  begin
    { the view's switches are options of Environment Options | Components: kept with them }
    EnvOptions.CompSort := Ord(FCompBar.SortMode);
    EnvOptions.CompMatchAnywhere := FCompBar.MatchAnywhere;
    EnvOptions.CompToolBar := FCompBar.ToolBar;
    EnvOptions.CompLetterBar := FCompBar.LetterBar;
    EnvOptions.CompClassic := FCompBar.Classic;
    EnvOptions.CompLettersLeft := FCompBar.LettersLeft;
    EnvOptions.Save;
  end
  else if Sender = FCompBar.aCompResetUsage then
  begin
    if MessageBox(Handle, 'Reset the usage statistics of the components?', AppTitle,
      MB_YESNO or MB_ICONQUESTION) = IDYES then
    begin
      FPalette.ResetUsage;
      Settings.WriteString(CompSection, 'Used', '');
    end;
  end
  else if Sender = FCompBar.aCompPrevCategory then
    FCompBar.StepCategory(-1)
  else if Sender = FCompBar.aCompNextCategory then
    FCompBar.StepCategory(1)
  else if Sender = FCompBar.aCompShowCategory then
    FCompBar.ShowCategory(FCompBar.SelectedCategory)
  else if Sender = FCompBar.aCompFavourite then
    FCompBar.ToggleFavourite
  else if Sender = FCompBar.aCompShowFavourites then
    FCompBar.ShowFavourites
  else if Sender = FCompBar.aCompAll then
    FCompBar.ShowCategory('');
end;

{ lines of a view into a text file (Save Messages, Save Events to File) }
procedure TAppBuilder.SaveLinesAs(const Title: string; Lines: TStrings);
var
  FileName: string;
begin
  FileName := '';
  if AskSaveName(Title, 'Text files (*.txt)|*.txt|All files (*.*)|*.*', 'txt', FileName) then
    WriteFileU(FileName, Lines.Text);
end;

{ Search Results emptied (a new search, Clear, an expert's ClearSearchResults) }
procedure TAppBuilder.ClearSearchResults;
begin
  FSearchView.Clear;
end;

{ the menu of the strip under a page: the views' tabs (Code, Design ...) at its left or right end, on
  every page }
procedure TAppBuilder.ActViewTabs(Sender: TObject);
var
  I: Integer;
begin
  FViewTabsRight := Sender = aViewTabsRight;
  TAction(Sender).Checked := True;
  for I := 0 to FPages.Count - 1 do
    Pages[I].ViewTabsChanged;
end;

{ the file tabs' menu: Editor Options' MultiLineTabs - the tabs in as many rows as they need -, saved and
  applied as an option of the Options dialog }
procedure TAppBuilder.ActMultiLineTabs(Sender: TObject);
begin
  EditorOptions.MultiLineTabs := not EditorOptions.MultiLineTabs;
  EditorOptionChanged;
end;

procedure TAppBuilder.ActPane(Sender: TObject);
var
  A: TSdDockArea;
  E: TSdDockEdge;
begin
  if FMenuPanel = nil then
    Exit;
  if (Sender = aPaneClose) or (Sender = aPaneHide) then
  begin
    if FMenuGroup then
      FDock.HideGroup(FMenuPanel.Group)
    else
      FDock.HidePanel(FMenuPanel);
    Exit;
  end;
  { Tabs: the side of the view where the group's tabs lie (top, bottom, left or right) }
  if Sender = aTabsTop then
    FDock.SetTabSide(FMenuPanel.Group, tsTop)
  else if Sender = aTabsBottom then
    FDock.SetTabSide(FMenuPanel.Group, tsBottom)
  else if Sender = aTabsLeft then
    FDock.SetTabSide(FMenuPanel.Group, tsLeft)
  else if Sender = aTabsRight then
    FDock.SetTabSide(FMenuPanel.Group, tsRight);
  if (Sender = aTabsTop) or (Sender = aTabsBottom) or (Sender = aTabsLeft) or (Sender = aTabsRight) then
    Exit;
  { Auto Hide: the pin of the group's caption }
  if Sender = aAutoHide then
  begin
    FDock.SetAutoHide(FMenuPanel.Group, not FMenuPanel.Group.AutoHide);
    Exit;
  end;
  { Floating: the group (on its caption)
    or the view in a window of its own; when it floats already, back where it was docked }
  if Sender = aPaneFloat then
  begin
    if FMenuPanel.Group.Floating then
    begin
      if FMenuGroup or (FMenuPanel.Group.PanelCount = 1) then
        FDock.DockBack(FMenuPanel.Group)
      else if FMenuPanel.Group.HomeArea <> nil then
        FDock.MovePanel(FMenuPanel, FMenuPanel.Group.HomeArea)
      else
        FDock.MovePanel(FMenuPanel, FLeftArea);
    end
    else if FMenuGroup then
      FDock.FloatGroup(FMenuPanel.Group, Rect(0, 0, 0, 0))
    else
      FDock.FloatPanel(FMenuPanel, Rect(0, 0, 0, 0));
    Exit;
  end;
  if Sender = aPaneLeft then
    A := FLeftArea
  else if Sender = aPaneRight then
    A := FRightArea
  else if Sender = aPaneBottomFull then
    A := FBottomFullArea
  else
    A := FBottomArea;
  for E := Low(TSdDockEdge) to High(TSdDockEdge) do
    if Sender = CenterPaneAction(E) then
      A := FCenterAreas[E];
  if FMenuGroup then
    FDock.MoveGroup(FMenuPanel.Group, A)
  else
    FDock.MovePanel(FMenuPanel, A);
end;

{ Show Captions: the bar's captions to the right of its icons, or its icons alone - on every bar of
  its view (all package editors) and kept for the view (ViewBarCaptions) }
procedure TAppBuilder.ActBarCaptions(Sender: TObject);
var
  Show: Boolean;
begin
  if not UIIsViewToolBar(FMenuBar) then
    Exit;
  Show := not FMenuBar.ShowCaptions;
  UIShowViewBarCaptions(FMenuBar, Show);
  Settings.WriteBool(ViewBarSection, UIViewBarKey(FMenuBar), Show);
  FDock.Layout;
end;

{ the captions a view's bar shows (UIViewBarCaptionsWanted): as kept for its view, else Default -
  its .dfm's }
function TAppBuilder.ViewBarCaptions(Bar: TToolBar; Default: Boolean): Boolean;
begin
  Result := Settings.ReadBool(ViewBarSection, UIViewBarKey(Bar), Default);
end;

{ the command of Dock in Editor Area that moves a view into the centre area of Edge }
function TAppBuilder.CenterPaneAction(Edge: TSdDockEdge): TAction;
begin
  case Edge of
    deLeft:
      Result := aPaneCenterLeft;
    deTop:
      Result := aPaneCenterTop;
    deRight:
      Result := aPaneCenterRight;
  else
    Result := aPaneCenterBottom;
  end;
end;

{ An action of its own for every entry of a list that comes from data (Reopen, the verbs of a
  component editor): the entries are commands like all others. }
function TAppBuilder.NewAction(List: TActionList; const ACaption, AHint: string; ATag: Integer;
  AOnExecute: TNotifyEvent): TAction;
begin
  Result := TAction.Create(Self);
  Result.Caption := ACaption;
  Result.Hint := AHint;
  Result.Tag := ATag;
  Result.OnExecute := AOnExecute;
  Result.ActionList := List;
end;

{ ... and its menu item: into Menu at Index, at the end for -1 }
function TAppBuilder.NewActionItem(Menu: TMenuItem; A: TAction; Index: Integer): TMenuItem;
begin
  Result := TMenuItem.Create(Self);
  Result.Action := A;
  if Index < 0 then
    Menu.Add(Result)
  else
    Menu.Insert(Index, Result);
end;

procedure TAppBuilder.NewNoteItem(Menu: TMenuItem; List: TActionList; const ACaption: string; AOnExecute: TNotifyEvent);
var
  A: TAction;
begin
  A := NewAction(List, ACaption, '', -1, AOnExecute);
  A.Enabled := False;
  NewActionItem(Menu, A);
end;

procedure TAppBuilder.ClearActions(List: TActionList);
begin
  while List.ActionCount > 0 do
    List.Actions[List.ActionCount - 1].Free;
end;

{ a menu item of a list that comes from data: its action belongs to List }
function ListItem(Item: TMenuItem; List: TActionList): Boolean;
begin
  Result := (Item.Action is TContainedAction) and (TContainedAction(Item.Action).ActionList = List);
end;

{ an entry at the end of Items }
procedure AddDataItem(var Items: TDataItems; const ACaption, AHint: string; ATag: Integer; AOnExecute: TNotifyEvent;
  AChecked: Boolean = False; AEnabled: Boolean = True);
var
  N: Integer;
begin
  N := Length(Items);
  SetLength(Items, N + 1);
  Items[N].Caption := ACaption;
  Items[N].Hint := AHint;
  Items[N].Tag := ATag;
  Items[N].OnExecute := AOnExecute;
  Items[N].Checked := AChecked;
  Items[N].Enabled := AEnabled;
end;

{ Every item inserted into or taken out of a menu whose window exists makes the VCL build the whole
  menu again (TMenuItem.RebuildHandle), and so does a caption that changes: a list made anew at every
  opening cost the square of its entries. Here the entries there are kept, only what differs is set on
  their actions (their check marks, captions, hints, tags, states, commands), and entries are added or
  taken away at the end. List's actions are those of the entries; items of List elsewhere in the menus
  (an expert's item between them, another number of them in one menu) make the list anew. }
procedure TAppBuilder.SyncDataItems(const Menus: array of TMenuItem; Base: Integer; List: TActionList;
  const Items: TDataItems);
var
  M, I, N, K: Integer;
  A: TAction;
  Same, Renamed: Boolean;
begin
  { the entries there: the run of List's items from Base, the same actions in every menu and no other }
  N := 0;
  while (Base + N < Menus[0].Count) and ListItem(Menus[0][Base + N], List) do
    Inc(N);
  Same := List.ActionCount = N;
  for M := 0 to High(Menus) do
  begin
    K := 0;
    for I := 0 to Menus[M].Count - 1 do
      if ListItem(Menus[M][I], List) then
        if (I < Base) or (I >= Base + N) or (Menus[M][I].Action <> Menus[0][I].Action) then
          Same := False
        else
          Inc(K);
    if K <> N then
      Same := False;
  end;
  if not Same then
  begin
    for M := 0 to High(Menus) do
      for I := Menus[M].Count - 1 downto 0 do
        if ListItem(Menus[M][I], List) then
          Menus[M][I].Free;
    ClearActions(List);
    N := 0;
  end;
  { those left over go from the end }
  while N > Length(Items) do
  begin
    Dec(N);
    A := TAction(Menus[0][Base + N].Action);
    for M := 0 to High(Menus) do
      Menus[M][Base + N].Free;
    A.Free;
  end;
  for I := 0 to High(Items) do
  begin
    if I < N then
      A := TAction(Menus[0][Base + I].Action)
    else
    begin
      A := NewAction(List, Items[I].Caption, Items[I].Hint, Items[I].Tag, Items[I].OnExecute);
      for M := 0 to High(Menus) do
        NewActionItem(Menus[M], A, Base + I);
    end;
    Renamed := A.Caption <> Items[I].Caption;
    if Renamed then
      A.Caption := Items[I].Caption;
    if A.Hint <> Items[I].Hint then
    begin
      A.Hint := Items[I].Hint;
      { an entry drawn from its hint (UIMenuTextW: a name outside the code page) under the same caption: Windows
        measures it again only as an item made anew (a new caption makes the menu anew) - else the new name keeps
        the old one's width }
      if (I < N) and not Renamed and Assigned(UIMenuTextW) then
        for M := 0 to High(Menus) do
          if UIMenuTextW(Menus[M][Base + I]) <> '' then
          begin
            Menus[M][Base + I].Free;
            NewActionItem(Menus[M], A, Base + I);
          end;
    end;
    A.Tag := Items[I].Tag;
    if (TMethod(A.OnExecute).Code <> TMethod(Items[I].OnExecute).Code) or
      (TMethod(A.OnExecute).Data <> TMethod(Items[I].OnExecute).Data) then
      A.OnExecute := Items[I].OnExecute;
    A.Checked := Items[I].Checked;
    A.Enabled := Items[I].Enabled;
  end;
end;

procedure TAppBuilder.ClearDataItems(Menu: TMenuItem; List: TActionList);
var
  I: Integer;
  A: TBasicAction;
begin
  for I := Menu.Count - 1 downto 0 do
    if ListItem(Menu[I], List) then
    begin
      A := Menu[I].Action;
      Menu[I].Free;
      A.Free;
    end;
end;

{ the Options dialog at a page of a section: Tools | Environment / Editor / Debugger / Formatter
  Options, Configure Palette, the views' Properties; the editors, designers and views take what
  changed }
procedure TAppBuilder.ShowOptions(Section: TOptionsSection; Page: Integer);

  { the DLL experts as Environment Options | Experts writes them: each entry's name, file and flags,
    in their order - what the next start loads }
  function ExpertListText: string;
  var
    L: TStringList;
    I: Integer;
  begin
    Result := '';
    L := TStringList.Create;
    try
      ReadExpertList(L);
      for I := 0 to L.Count - 1 do
        Result := Result + L[I] + '|' + IntToStr(Integer(L.Objects[I])) + #13#10;
    finally
      L.Free;
    end;
  end;

var
  OldName, NewName, OldExperts, Changed: string;
  OldSize, NewSize: Integer;
  FontChanged, ExpertsChanged: Boolean;
begin
  OldName := Settings.ReadString('UI', 'FontName', '');
  OldSize := Settings.ReadInteger('UI', 'FontSize', 0);
  OldExperts := ExpertListText;
  if OptionsDialog(Self, Section, Page) then
  begin
    { Designer | Show palette bar, Categories: the page shown's second bar, at once }
    ArrangePageBar(ActiveDoc);
    ApplyEditorOptions;
    FMetricsView.SettingsChanged(EnvOptions.Metrics);
    FDebug.LogFontChanged;
    FDebug.VisualizersChanged;
    EventLogList.Invalidate;
    ShowInlineValues;
    SaveState;
    { the UI font is set as D6 Studio starts (D6Studio.dpr), and the DLL experts are loaded then (a
      loaded DLL stays loaded): a font changed here, other than the font it runs with, or a changed
      expert list is offered a restart, one question for both. Closing asks what closing always asks
      (a debug session, modified files); a Cancel there cancels the restart (CloseQuery) }
    NewName := Settings.ReadString('UI', 'FontName', '');
    NewSize := Settings.ReadInteger('UI', 'FontSize', 0);
    FontChanged := (not SameText(NewName, OldName) or (NewSize <> OldSize)) and
      (not SameText(NewName, UIFontOverride) or (NewSize <> UIFontSizeOverride));
    ExpertsChanged := ExpertListText <> OldExperts;
    if FontChanged and ExpertsChanged then
      Changed := 'The user interface font and the changes to the experts take'
    else if FontChanged then
      Changed := 'The user interface font takes'
    else if ExpertsChanged then
      Changed := 'The changes to the experts take'
    else
      Changed := '';
    if Changed <> '' then
      OfferRestart(Changed + ' effect when D6 Studio starts again. Restart now?');
  end;
end;

procedure TAppBuilder.OfferRestart(const Question: string);
begin
  if MessageBox(Handle, PChar(Question), AppTitle, MB_YESNO or MB_ICONQUESTION) = IDYES then
  begin
    FRestart := True;
    PostMessage(Handle, WM_CLOSE, 0, 0);
  end;
end;

{ The import writes D6Studio.ini itself: what this instance holds is saved first, so the import
  works on the file as it is, then the file is read back (ReloadSettings) and with it every option
  kept in memory that SaveState or EnvOptions.Save would write over the imported values. }
procedure TAppBuilder.ImportDelphiSettings;
var
  Imported: Boolean;
begin
  SaveState(True);
  Imported := TImportDelphiDlg.Execute(Self, ExtractFilePath(ParamStr(0)), SettingsDir);
  ReloadSettings;
  EnvOptions.Load;
  LoadOptionsState;
  FTodo.Load(Settings);
  if Imported then
    OfferRestart(DelphiProductName + '''s settings are imported: ' + StudioProductName +
      ' uses them when it starts again. Restart now?');
end;

procedure TAppBuilder.OfferImportAtFirstStart;
const
  Section = 'Shared';
  Key = 'ImportOffered';
begin
  if Settings.ReadBool(Section, Key, False) then
    Exit;
  Settings.WriteBool(Section, Key, True);
  SaveSettings;
  { the test instance is never asked: its settings are the tests' }
  if GetEnvironmentVariable('D6S_HOME') <> '' then Exit;
  if MessageBox(Handle, PChar('Import the settings of ' + DelphiProductName + ' that ' + StudioProductName +
    ' keeps apart - its options, colours, key mapping, Tools menu and history?'#13#10#13#10'Tools | Import ' +
    DelphiProductName + ' Settings does it later too.'),
    PChar(AppTitle), MB_YESNO or MB_ICONQUESTION) = IDYES then
    ImportDelphiSettings;
end;

procedure TAppBuilder.ShowReleaseNotesAfterUpdate;
begin
  FUpdater.ShowNotesAfterUpdate;
end;

function TAppBuilder.InstalledDocument(const Name: string): string;
begin
  Result := ExtractFilePath(ParamStr(0)) + Name;
end;

function TAppBuilder.ReleaseNotesFile: string;
begin
  Result := InstalledDocument('RELEASE-NOTES.md');
end;

procedure TAppBuilder.OpenReleaseNotes;
var
  Notes: string;
begin
  Notes := ReleaseNotesFile;
  if FileExistsU(Notes) then
    ShowReleaseNotes(Notes, CurrentVersion)
  else
    ReportMissingFile(Notes);
end;

procedure TAppBuilder.OpenGuide(const Name: string);
var
  FileName: string;
begin
  FileName := InstalledDocument(Name);
  if FileExistsU(FileName) then
    OpenPreview(FileName, '')
  else
    ReportMissingFile(FileName);
end;

procedure TAppBuilder.ReportMissingFile(const FileName: string);
begin
  MessageBox(Handle, PChar(Format('%s is missing: install %s again.', [FileName, AppTitle])), AppTitle,
    MB_OK or MB_ICONERROR);
end;

function TAppBuilder.ShowReleaseNotes(const FileName, Version: string): TEditorPage;
var
  B: TSdBlock;
begin
  Result := OpenPreview(FileName, '');
  if Result = nil then
    Exit;
  { the version's heading, '## [1.1.0.4]': its anchor is that of '1.1.0.4' }
  B := Result.Preview.Document.FindAnchor(HeadingAnchor(Version), False);
  if B <> nil then
    Result.Preview.GotoAnchor(B.Anchor);
end;

{ a View command: the panel visible and chosen in its group; its content is brought up to
  date also when it was shown already }
procedure TAppBuilder.ShowDockPanel(P: TSdDockPanel; Slide: Boolean);
begin
  if P.Showing then
    DockPanelShow(FDock, P)
  else if Slide or not P.Group.AutoHide then
    FDock.ShowPanel(P);
end;

{ a View command, a package that opens for its package editor, an expert showing its window: the
  panel shown, and the keyboard to its view - a floating group's window is activated by that. What the IDE shows by
  itself (Messages after a compile, the views of a stop, Search Results) leaves the keyboard where
  it is: ShowDockPanel }
procedure TAppBuilder.ViewDockPanel(P: TSdDockPanel);
begin
  ShowDockPanel(P);
  FDock.FocusPanel(P);
end;

{ a tool view has just become visible: views that are filled only while seen catch up }
procedure TAppBuilder.DockPanelShow(Sender: TObject; Panel: TSdDockPanel);
begin
  if FClosing then
    Exit;
  if Panel = FCodeExpPanel then
    RefreshExplorer
    { a new window of the tree (its group floated or docked) keeps the nodes, not the active
      project's bold }
  else if Panel = FProjPanel then
    FProjView.MarkActive
  else if Panel = FFileExpPanel then
    FFileExp.Shown
  else if (FData <> nil) and (Panel = FData.ExplorerPanel) then
    FData.Explorer.Shown
  else if Panel = FObjTreePanel then
    RefreshObjTree(True)
  else if Panel = FBottomPanels[BT_TODO] then
  begin
    FTodoShown := True;
    RefreshTodoList;
  end
  else if Panel.Control is TSdPackageView then
    FPkgs.RefreshView(TSdPackageView(Panel.Control))
  else if Panel = FRes.Panel then
    FRes.Refresh
  else if Panel = FBookmarkPanel then
    FBookmarkView.Refresh
  else if Panel = FMsgHintsPanel then
    FMsgHints.Shown
  else if Panel = FBottomPanels[BT_ERRORS] then
    FillErrorList
  else if (FTests <> nil) and (Panel = FTests.Panel) then
    FTests.RefreshAll(nil)
  else if Panel = FBrowserPanel then
  begin
    if FBrowserFresh then
      FBrowserFresh := False
    else
      RebuildBrowser;
  end
    { a view of the machine a stop found hidden catches up }
  else if FDebug <> nil then
    FDebug.MachineViewShown(Panel.Control);
end;

destructor TAppBuilder.Destroy;
var
  I: Integer;
begin
  { a DFM that could not be read (a property or a component Delphi 6 does not know) stops
    the constructor before FormCreate ran: the form was never set up, and nothing below is
    there to undo. Its own components go, then the exception on its way out is the one the
    user must see, not a second one from here. }
  if not FSetup then
  begin
    inherited Destroy;
    Exit;
  end;
  FClosing := True;
  SdHistory.OnHistoryChanged := nil;
  { a run being profiled: the sampling ends, the program runs on }
  if FRun <> nil then
    FRun.EndRuns;
  { a test host's run: the coverage's program ends with it, one without the debugger runs on }
  if FTests <> nil then
    FTests.EndRuns;
  { the experts first, while everything they hold on to is there: their wizards are told
    Destroyed, the DLL experts terminated }
  OtaShutdown;
  OtaHost := nil;
  FCustomize.Free; // it holds the bars' window procedures
  Screen.OnActiveControlChange := nil;
  { a constructor that stopped before the DFM made it - its exception is on its way out -
    has no AppEvents, and the form must still go }
  if AppEvents <> nil then
  begin
    AppEvents.OnShowHint := nil;
    AppEvents.OnIdle := nil;
    AppEvents.OnActivate := nil;
    AppEvents.OnHint := nil;
    AppEvents.OnException := nil;             // AppException uses the form
  end;
  DesignEnv.OnSelectionChanged := nil;
  DesignEnv.OnModified := nil;
  DesignEnv.OnStructureChanged := nil;
  DesignEnv.OnItemDeleted := nil;
  DesignEnv.OnFocusInspector := nil;
  DesignEnv.OnContextMenu := nil;
  DesignHost.OnPaletteChanged := nil;
  DesignHost.OnPackageUnloading := nil;
  DesignHost.OnPackageUnloaded := nil;
  DesignHost.OnClosePackageForms := nil;
  DesignHost.OnDesignWindow := nil;
  DesignHost.OnSyncDesignWindows := nil;
  PaletteToolHook := nil;
  { the experts' forms given back before the views (their parents) go: the experts free them }
  ExpertFormHook := nil;
  ExpertDropHook := nil;
  if FExpertViews <> nil then
    FExpertViews.ReleaseAll;
  FreeAndNil(FExpertViews);
  FreeAndNil(FIdePalette);
  if DesignEnvironment <> nil then
    DesignEnvironment.Host := nil;
  FDesignWinHost := nil;
  if FInspector <> nil then
    FInspector.SetDesigner(nil);
  if FCodeExp <> nil then
    FCodeExp.Clear;
  if FObjTree <> nil then
    FObjTree.Clear;
  if FDocs <> nil then
    for I := FDocs.Count - 1 downto 0 do
      TObject(FDocs[I]).Free;
  FreeAndNil(FDocs);
  if FBehind <> nil then
    for I := FBehind.Count - 1 downto 0 do
      TObject(FBehind[I]).Free;
  FreeAndNil(FBehind);
  FreeAndNil(FPages);
  FLockedPages.Free;
  FreeAndNil(FFormZooms);
  FreeAndNil(FInheritRenames);
  FreeAndNil(FFilledMenus);
  FHistory.Free;
  FDebug.Free;
  FValuesBefore.Free;
  FValuesNow.Free;
  FTodo.Free;
  FTodoHost.Free;
  FFileExpHost.Free;
  FBookmarkHost.Free;
  FLogcatHost.Free;
  FDevices.Free;
  FMacros.Free;
  QuickFixClear;
  FQuickFixes.Free;
  FMsgHints.Free;
  FSourceCache.Free;
  IDE := nil;
  for I := 0 to FCIStates.Count - 1 do
    FCIStates.Objects[I].Free;
  FCIStates.Free;
  if FFormMap <> nil then
    for I := 0 to FFormMap.Count - 1 do
      FFormMap.Objects[I].Free;
  FFormMap.Free;
  FTypeModel.Free;
  FUnitGraph.Free;
  FUnitGraphPages.Free;
  FreeObjects(FLensPlaces);
  FLensPlaces.Free;
  FCodeInsight.Free;
  FBuilder.Free;
  FBuildHost.Free;
  FProject := nil; // the group's
  FServices.Free;
  FOtaHost.Free;
  MainForm := nil;
  FGroup.Free;
  FTests.Free;
  FEnc.Free;
  FReload.Free;
  FData.Free;
  FUpdater.Free;
  FResRecreated.Free;
  FDesktops.Free;
  FRes.Free;
  FPkgs.Free;
  FRefs.Free;
  FForms.Free;
  FStruct.Free;
  FRun.Free;
  inherited;
end;

procedure TAppBuilder.CreateWnd;
begin
  inherited CreateWnd;
  DragAcceptFiles(Handle, True);
  { a jump's WM_SDNAVRECORD went with the old window: the history records the next one }
  FNavPending := False;
end;

procedure TAppBuilder.WMDropFiles(var Message: TWMDropFiles);
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    DroppedFiles(Message.Drop, L); // usable names (SdFileNames)
    DragFinish(Message.Drop);
    for I := 0 to L.Count - 1 do
      OpenAny(L[I]);
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- automated UI tests }

const
  TestCopyDataId = $D7C0DE;

procedure TAppBuilder.WMCopyData(var Message: TWMCopyData);
var
  S: string;
  X, Y: Integer;
begin
  { only the off-screen test instance (D6S_POS) accepts commands }
  Message.Result := 0;
  if (Message.CopyDataStruct = nil) or (Message.CopyDataStruct^.dwData <> TestCopyDataId) or
    not UITestOrigin(X, Y) then
    Exit;
  SetString(S, PChar(Message.CopyDataStruct^.lpData), Message.CopyDataStruct^.cbData);
  S := Trim(PChar(S));
  UINextActionPass; // a sent message: not seen by AppMessage
  try
    FTestResult := 1;
    TestCommand(S);
    Message.Result := FTestResult;
  except
    on E: Exception do
    begin
      LogException(E, 'test: ' + S, ErrorLogFile);
      Message.Result := 2;
    end;
  end;
end;

{ test command tooltip: the hint of MainBar's button Index as the VCL shows a hint (its control's
  CM_HINTSHOW, then OnShowHint) in the hint window class, below the button; the real pointer of the
  test instance is the user's, so the VCL's own timer never shows one. -1 hides it }
procedure TAppBuilder.TestToolTip(Index: Integer);
var
  Info: THintInfo;
  CanShow: Boolean;
  Btn: TToolButton;
  R: TRect;
  P: TPoint;
begin
  FTestTipText := '';
  if (Index < 0) or (Index >= MainBar.ButtonCount) then
  begin
    if (FTestTip <> nil) and FTestTip.HandleAllocated then
      ShowWindow(FTestTip.Handle, SW_HIDE);
    Exit;
  end;
  Btn := MainBar.Buttons[Index];
  Info.HintControl := Btn;
  Info.HintWindowClass := HintWindowClass;
  P := Btn.ClientToScreen(Point(0, Btn.Height));
  Info.HintPos := P;
  Info.HintMaxWidth := Screen.Width;
  Info.HintColor := Application.HintColor;
  Info.CursorRect := Btn.ClientRect;
  Info.CursorPos := Point(Btn.Width div 2, Btn.Height div 2);
  Info.ReshowTimeout := 0;
  Info.HideTimeout := Application.HintHidePause;
  Info.HintData := nil;
  Info.HintStr := GetShortHint(Btn.Hint);
  CanShow := Btn.Perform(CM_HINTSHOW, 0, Integer(@Info)) = 0;
  if CanShow then
    AppShowHint(Info.HintStr, CanShow, Info);
  if not CanShow or (Info.HintStr = '') then
    Exit;
  FTestTipText := Info.HintStr;
  if (FTestTip = nil) or (FTestTip.ClassType <> Info.HintWindowClass) then
  begin
    FTestTip.Free;
    FTestTip := Info.HintWindowClass.Create(Self);
  end;
  R := FTestTip.CalcHintRect(Info.HintMaxWidth, Info.HintStr, Info.HintData);
  OffsetRect(R, Info.HintPos.X, Info.HintPos.Y);
  FTestTip.Color := Info.HintColor;
  FTestTip.ActivateHintData(R, Info.HintStr, Info.HintData);
end;

{ the test channel's drop: Files ('|' between them) as Explorer drops them on Wnd - a file list of this process
  (HDROP, its names in UTF-16) in a posted WM_DROPFILES, which the window's DragFinish frees }
procedure TestDropFiles(Wnd: HWND; const Files: string);
var
  L: TStringList;
  W: WideString;
  I: Integer;
  H: HGLOBAL;
  P: PDropFiles;
begin
  L := TStringList.Create;
  try
    L.Text := StringReplace(Files, '|', #13#10, [rfReplaceAll]);
    for I := 0 to L.Count - 1 do
      if Trim(L[I]) <> '' then
        W := W + WidePath(Trim(L[I])) + WideChar(0);
  finally
    L.Free;
  end;
  H := GlobalAlloc(GMEM_MOVEABLE or GMEM_ZEROINIT, SizeOf(TDropFiles) + (Length(W) + 1) * SizeOf(WideChar));
  if H = 0 then
    Exit;
  P := GlobalLock(H);
  P^.pFiles := SizeOf(TDropFiles);
  P^.fWide := True;
  Move(PWideChar(W)^, (PChar(P) + SizeOf(TDropFiles))^, Length(W) * SizeOf(WideChar));
  GlobalUnlock(H);
  if not PostMessage(Wnd, WM_DROPFILES, H, 0) then
    GlobalFree(H);
end;

procedure TAppBuilder.TestCommand(const Cmd: string);
var
  Verb, Arg, A1, A2: string;
  P: Integer;
  Page: TEditorPage;
  D: TFormDesigner;
  C: TComponent;
  OtaProj: IOTAProject;
  L: TList;
  Names, Warn: TStringList;
  I: Integer;
  Sh: TShiftState;
  Dp: TSdDockPanel;
  Da: TSdDockArea;
  WN: TTreeNode;
  K: Integer;
  S: string;
  R: TRect;
  Pkg: TPackageEntry;
  Cls: TComponentClass;
  It: TPaletteItem;
  Pt: TPoint;
  Done: Boolean;
  Dv: TDbgVar;
  BuildErr: string;
  Threads: TDbgThreadArray;

  { the modifiers of an argument: c = Ctrl, s = Shift, a = Alt }
  function ShiftOf(const Mods: string): TShiftState;
  begin
    Result := [];
    if Pos('c', LowerCase(Mods)) > 0 then
      Include(Result, ssCtrl);
    if Pos('s', LowerCase(Mods)) > 0 then
      Include(Result, ssShift);
    if Pos('a', LowerCase(Mods)) > 0 then
      Include(Result, ssAlt);
  end;

  { the menu item of Path is to be clicked (FTestItem); False: there is none (3) or it is
    disabled (4) }
  function ItemReady(const Path: string): Boolean;
  begin
    FTestItem := FindMenuItem(Path);
    Result := (FTestItem <> nil) and FTestItem.Enabled;
    if FTestItem = nil then
      FTestResult := 3
    else if not Result then
      FTestResult := 4;
  end;

  { cppandroidrun <dfm> <apk> / cppandroiddebug: build the C++ Android app from its form (as CompileCppProject does),
    install it and start its activity on the device - the same steps an Android Run takes; Debug: wait for a debugger
    (am start -D). FTestResult: 0 ok, 5 build failed, 6 no adb, 7 a command failed }
  procedure CppAndroidRun(Debug: Boolean);
  var
    Adb, Pkg, Dfm, Apk, OutText, Dir: string;
    Cmds, Ttls: TStringList;
    Code: Cardinal;
    K: Integer;
  begin
    Dfm := A1; Apk := A2; Pkg := 'org.rad6studio.cpprun';
    if (Dfm = '') or (Apk = '') then begin FTestResult := 5; Exit; end;
    if not BuildCppFormFromDfm(Dfm, Apk, AndroidRtlDir, AndroidDebugKeyFile, Pkg, BuildErr) then
    begin FTestResult := 5; Exit; end;
    Adb := AdbExe;
    if Adb = '' then begin FTestResult := 6; Exit; end;
    Cmds := TStringList.Create;
    Ttls := TStringList.Create;
    try
      AdbRunCommands(Adb, Apk, Pkg, Debug, Cmds, Ttls);
      Dir := ExtractFileDir(ExpandFileName(Dfm));
      for K := 0 to Cmds.Count - 1 do
        if not RunConsoleTool(Cmds[K], Dir, OutText, Code) or (Code <> 0) then
        begin FTestResult := 7; Exit; end;
    finally
      Cmds.Free; Ttls.Free;
    end;
  end;

  { cppandroidlint <file>: scan a C++ source file for the constructs Android refuses (SdDroidCppRules) and write the
    findings to <file>.lint.txt, one 'line: message' per line. FTestResult: 1 ok, 3 no such file }
  procedure CppAndroidLint;
  var
    Src, Rep: string;
    Sl, OutList: TStringList;
    Findings: TAndroidCppFindings;
  begin
    Src := A1;
    if (Src = '') or not FileExists(Src) then begin FTestResult := 3; Exit; end;
    Sl := TStringList.Create;
    try
      Sl.LoadFromFile(Src);
      ScanAndroidSource(Sl.Text, Findings);
    finally
      Sl.Free;
    end;
    Rep := ChangeFileExt(Src, '.lint.txt');
    OutList := TStringList.Create;
    try
      OutList.Text := FindingsText(Findings);
      OutList.SaveToFile(Rep);
    finally
      OutList.Free;
    end;
  end;

  { cppandroidapp <cpp> <apk>: build a C++ Android program from a hand-written .cpp (SdDroidBuild.CppMixedBuild) - the
    program's own main builds its UI in code; the runtime units (Forms, StdCtrls) come from the model. FTestResult:
    1 ok, 3 no such file, 5 build failed }
  procedure CppAndroidBuildProgram;
  var
    Src, Apk, CppText: string;
    O: TDroidBuildOptions;
    R: TDroidBuildResult;
    D, A: Integer;
    Sl: TStringList;
  begin
    Src := A1; Apk := A2;
    if (Src = '') or not FileExists(Src) then begin FTestResult := 3; Exit; end;
    Sl := TStringList.Create;
    try
      Sl.LoadFromFile(Src);
      CppText := Sl.Text;
    finally
      Sl.Free;
    end;
    DroidDefaults(O);
    O.Package := 'org.rad6studio.androidcppdemo';
    O.OutApk := Apk;
    O.RtlDir := AndroidRtlDir;
    O.DebugKey := AndroidDebugKeyFile;
    O.AppLabel := ChangeFileExt(ExtractFileName(Src), '');
    O.Debuggable := True;
    R := CppMixedBuild(O, CppText, ExtractFileName(Src), 'Forms, StdCtrls', D, A);
    if not R.Ok then
    begin
      BuildErr := R.ErrorText;
      FTestResult := 5;
    end;
  end;

begin
  P := Pos(' ', Cmd);
  if P = 0 then
    P := Length(Cmd) + 1;
  Verb := LowerCase(Copy(Cmd, 1, P - 1));
  Arg := Trim(Copy(Cmd, P + 1, MaxInt));
  P := Pos(' ', Arg);
  if P = 0 then
    P := Length(Arg) + 1;
  A1 := Copy(Arg, 1, P - 1);
  A2 := Trim(Copy(Arg, P + 1, MaxInt));
  Page := ActivePage;
  D := ActiveDesigner;
  if Verb = 'state' then
    DumpState(Arg)
  else if Verb = 'open' then
    OpenAny(Arg)
  else if Verb = 'relnotes' then
    ShowReleaseNotes(Arg, CurrentVersion)
  else if Verb = 'goto' then
  begin
    if Page <> nil then
    begin
      Page.ShowDesign(False);
      Page.GotoLine(StrToIntDef(A1, 1), StrToIntDef(A2, 1));
    end;
  end
  else if Verb = 'text' then
  begin
    if (Page <> nil) and Page.CodeView then
      Page.Editor.ReplaceSel(Arg);
  end
  else if Verb = 'dxdrag' then // the Data Explorer's drag of its node chosen (then post the mouse to its tree)
    FData.Explorer.TestDrag
  else if Verb = 'sel' then // sel <anchor> <caret>: the editor's selection (byte positions)
  begin
    if (Page <> nil) and Page.CodeView then
      Page.Editor.SetSel(StrToIntDef(A1, 0), StrToIntDef(A2, 0));
  end
  else if Verb = 'select' then
  begin
    if D <> nil then
    begin
      L := TList.Create;
      Names := TStringList.Create;
      try
        Names.CommaText := Arg;
        for I := 0 to Names.Count - 1 do
        begin
          C := D.GetComponent(Names[I]); // a placed frame's by its path, Frame21.Button1
          if C <> nil then
            L.Add(C);
        end;
        D.SelectList(L);
      finally
        Names.Free;
        L.Free;
      end;
    end;
  end
  else if Verb = 'prop' then
    FInspector.FocusProperty(#0, Arg)
  else if Verb = 'row' then // select a row of the current inspector page
    FInspector.Grid.SelectByName(Arg)
  else if Verb = 'oicategory' then // oicategory -|c|cs <category>: a click on it in View
    FInspector.Grid.ClickCategory(A2, ShiftOf(A1)) // (with Ctrl, Ctrl+Shift: a posted click has neither)
  else if Verb = 'ghost' then // ghost <text>: an inline suggestion at the caret, as an answer, \n a line break
  begin
    if (Page <> nil) and Page.CodeView then
      Page.ShowSuggestion(StringReplace(Arg, '\n', #13#10, [rfReplaceAll]));
  end
  else if Verb = 'ghostcontext' then // ghostcontext <file>: what an inline completion at the caret is told besides its lines
  begin
    if (Page <> nil) and Page.CodeView then
    begin
      Names := TStringList.Create;
      try
        Names.Text := Page.InlineContext;
        Names.SaveToFile(Arg);
      finally
        Names.Free;
      end;
    end;
  end
  else if Verb = 'key' then // key <virtual key> [c][s][a]: an editor key with modifiers
  begin
    if (Page <> nil) and Page.CodeView then
    begin
      Page.SimulateKey(StrToIntDef(A1, 0), ShiftOf(A2));
    end;
  end
  else if Verb = 'postkey' then // postkey <virtual key> [c][s][a]: as key, from the message loop
    PostMessage(Handle, WM_SDTESTKEY, StrToIntDef(A1, 0), Byte(ShiftOf(A2)))
  else if Verb = 'edit' then // edit <component>: its component editor (a double click)
  begin
    { selected first, as a double click selects it; a placed frame's by its path, Frame21.Button1 }
    D := ActiveDesigner;
    if (D <> nil) and (D.Root <> nil) and (D.GetComponent(Arg) <> nil) then
    begin
      D.Select(D.GetComponent(Arg));
      D.EditComponent(D.GetComponent(Arg));
    end;
  end
  else if Verb = 'events' then
    FInspector.ShowEvents(not SameText(Arg, '0'))
  else if Verb = 'bottom' then
    ShowBottom(StrToIntDef(Arg, 0))
  else if Verb = 'watchselect' then // watchselect 0,2: those watches selected, as Ctrl+clicks
  begin
    Names := TStringList.Create;
    try
      Names.CommaText := Arg;
      for I := 0 to Names.Count - 1 do
      begin
        WN := WatchTree.Items.GetFirstNode;
        K := StrToIntDef(Names[I], -1);
        while (WN <> nil) and (K > 0) do
        begin
          WN := WN.GetNextSibling;
          Dec(K);
        end;
        if (WN = nil) or (K < 0) then
          Continue;
        if I = 0 then
          Sh := []
        else
          Sh := [ssCtrl];
        WatchTree.Select(WN, Sh);
      end;
    finally
      Names.Free;
    end;
  end
  else if (Verb = 'menu') or (Verb = 'menuwait') then // menu File|New|Windows Application: click it
  begin
    UpdateActionStates;
    { an item of a popup menu: the menu opens first (its OnPopup sets the states, and makes the
      items that come from data anew - Move Watch To Group), then the item is looked for }
    C := FindNamed(Copy(Arg, 1, Pos('|', Arg + '|') - 1));
    if (C is TPopupMenu) and Assigned(TPopupMenu(C).OnPopup) then
      TPopupMenu(C).OnPopup(C);
    if ItemReady(Arg) then
      if Verb = 'menuwait' then
      begin
        FTestItem.Click;
        FTestItem := nil;
      end
      else
        PostMessage(Handle, WM_APP + 77, 0, 0); // a dialog it opens must not block the sender
  end
  else if Verb = 'close' then // close <panel>: as Close on its tab
    FDock.HidePanel(FDock.FindPanel(Arg))
  else if Verb = 'closegroup' then // closegroup <panel>: its group, as the close box
  begin
    if FDock.FindPanel(Arg) <> nil then
      FDock.HideGroup(FDock.FindPanel(Arg).Group);
  end
  else if Verb = 'autohide' then // autohide <panel>: its group's pin, as a click on it
  begin
    if FDock.FindPanel(Arg) <> nil then
      FDock.SetAutoHide(FDock.FindPanel(Arg).Group, not FDock.FindPanel(Arg).Group.AutoHide);
  end
  else if Verb = 'dockback' then // dockback <panel>: its floating group, as a double click
  begin
    if FDock.FindPanel(Arg) <> nil then
      FDock.DockBack(FDock.FindPanel(Arg).Group);
  end
  else if Verb = 'dockmax' then // dockmax <panel>: its floating group maximized or restored, as the caption's button
  begin
    if FDock.FindPanel(Arg) <> nil then
      FDock.MaximizeFloat(FDock.FindPanel(Arg).Group, not FDock.FindPanel(Arg).Group.Maximized);
  end
  else if (Verb = 'dock') or (Verb = 'dockgroup') then
  begin
    { dock <panel> <area> [index]: as a drag of its tab (a group of its own); dockgroup: as a
      drag of its caption (the whole group); index = before that visible group of the area }
    Dp := FDock.FindPanel(A1);
    Da := FDock.FindArea(Copy(A2 + ' ', 1, Pos(' ', A2 + ' ') - 1));
    I := StrToIntDef(Trim(Copy(A2, Pos(' ', A2 + ' ') + 1, MaxInt)), -1);
    if (Dp = nil) or (Da = nil) then
      FTestResult := 3
    else if Verb = 'dock' then
      FDock.MovePanel(Dp, Da, I)
    else
      FDock.MoveGroup(Dp.Group, Da, I);
  end
  else if Verb = 'tab' then // tab <panel> <panel2>: as a drop on panel2's group
  begin
    Dp := FDock.FindPanel(A1);
    if (Dp = nil) or (FDock.FindPanel(A2) = nil) then
      FTestResult := 3
    else
      FDock.TabPanel(Dp, FDock.FindPanel(A2).Group);
  end

  else if Verb = 'edtext' then // edtext <file>: the active editor's text into a file
  begin
    if ActiveEditor <> nil then
      WriteFileU(Arg, ActiveEditor.GetText)
    else
      FTestResult := 3;
  end
  else if Verb = 'messages' then // messages <file>: the Messages view's lines, as a build left them
    WriteFileU(Arg, MessageList.Items.Text)
  else if Verb = 'popup' then // popup <popup menu>: shows it (find it with Get-Dialogs)
  begin
    if FindNamed(Arg) is TPopupMenu then
      PostMessage(Handle, WM_APP + 78, Integer(FindNamed(Arg)), 0);
  end
  else if Verb = 'erasereset' then // start counting erases per window class again
    UITestEraseText(True)
  else if Verb = 'minimaphover' then // minimaphover <x> <y>: the pointer over the minimap, window coordinates
  begin
    if FEditWindow.Map <> nil then
      FEditWindow.Map.TestHover(StrToIntDef(A1, 0), StrToIntDef(A2, 0))
    else
      FTestResult := 3;
  end
  else if Verb = 'package' then // package <0|1> <file>: unloaded / loaded, as Install Packages does
  begin
    Pkg := DesignHost.FindPackage(A2);
    if Pkg <> nil then
      DesignHost.EnablePackage(Pkg, A1 = '1', S);
  end
  else if Verb = 'savepackages' then // savepackages: the package list saved, as Install Packages' changes are
    DesignHost.SavePackageList
  else if Verb = 'palettelayout' then // palettelayout <file>: the palette's arrangement, as Environment Options | Palette has it
    WriteFileU(Arg, DesignHost.PaletteLayout)
  else if Verb = 'dropcomp' then // dropcomp <Class>: that component dropped by the palette onto the form
  begin
    D := ActiveDesigner;
    Cls := DesignHost.FindComponentClass(Arg);
    if (D = nil) or (Cls = nil) then FTestResult := 3
    else
    begin
      It := nil;
      for I := 0 to DesignHost.PageCount - 1 do
      begin
        for K := 0 to DesignHost.Pages[I].Items.Count - 1 do
          if TPaletteItem(DesignHost.Pages[I].Items[K]).ComponentClass = Cls then
          begin
            It := TPaletteItem(DesignHost.Pages[I].Items[K]);
            Break;
          end;
        if It <> nil then Break;
      end;
      if It = nil then FTestResult := 3
      else
      begin
        Pt := TForm(D.Root).ClientToScreen(Point(24, 24));
        Done := False;
        PaletteDrop(Self, It, Pt, Done);
        if not Done then FTestResult := 3;
      end;
    end;
  end
  else if Verb = 'cpppackages' then // cpppackages <file>: the units of the runtime packages, "unit=bpi"
  begin
    Names := TStringList.Create;
    try
      CppRuntimePackageUnits(Names);
      WriteFileU(Arg, Names.Text);
    finally
      Names.Free;
    end;
  end
  else if Verb = 'setpalette' then // setpalette <file>: an arrangement applied and saved, as Palette's OK
    DesignHost.SetPaletteLayout(ReadFileU(Arg))
  else if Verb = 'envlibrary' then // envlibrary <path>: the library path set and saved, as Environment Options' OK
  begin
    EnvOptions.LibraryPath := Arg;
    EnvOptions.Save;
  end
  else if Verb = 'menus' then // menus <file> [path]: the items with their states
    DumpMenu(A1, A2)
  else if Verb = 'expand' then // expand <file>: its text with the Tools macros of the page shown, in <file>.out
    WriteFileU(Arg + '.out', ExpandTransferMacros(ReadFileU(Arg)))
  else if Verb = 'lasthelp' then // lasthelp <file>: the last help request (F1, the Help
  begin // menu), which the test instance does not show
    Names := TStringList.Create;
    try
      Names.Text := LastHelpRequest;
      Names.SaveToFile(Arg);
    finally
      Names.Free;
    end;
  end
  else if Verb = 'evaluate' then // evaluate <file> <expr>: Evaluate/Modify's value of expr ('error: ' and why)
  begin
    Names := TStringList.Create;
    try
      if FDebug.DialogEvaluate(A2, Dv, S) then
        Names.Text := Dv.Value
      else
        Names.Text := 'error: ' + S;
      Names.SaveToFile(A1);
    finally
      Names.Free;
    end;
  end
  else if Verb = 'modify' then // modify <expr>=<value>: Evaluate/Modify's Modify (5: refused)
  begin
    P := Pos('=', Arg);
    if (P = 0) or not FDebug.ModifyValue(Trim(Copy(Arg, 1, P - 1)), Trim(Copy(Arg, P + 1, MaxInt)), S) then
      FTestResult := 5;
  end
  else if Verb = 'threads' then // threads <file>: the Thread Status view's rows - id, name, current, status, location
  begin // (5: the program does not stand)
    Names := TStringList.Create;
    try
      if FDebug.Session.GetThreads(Threads, True) then
        for P := 0 to High(Threads) do
          Names.Add(Format('%d|%s|%d|%s|%s', [Threads[P].ThreadId, Threads[P].Name, Ord(Threads[P].IsCurrent),
            Threads[P].Status, Threads[P].Location]))
      else
        FTestResult := 5;
      Names.SaveToFile(Arg);
    finally
      Names.Free;
    end;
  end
  else if Verb = 'breakchanged' then // breakchanged: the Watch List's Break When Changed on the selected watch
    FDebug.BreakWhenChanged
  else if Verb = 'showthread' then // showthread <id>: the thread inspected, as the view's double click (5: refused)
  begin
    if not FDebug.ShowThread(StrToIntDef(Arg, 0)) then FTestResult := 5;
  end
  else if Verb = 'bpprops' then // bpprops <pass count> <condition>: the last breakpoint's, as its Properties dialog
  begin // sets them (3: no breakpoint)
    if FDebug.BreakpointCount = 0 then
      FTestResult := 3
    else
    begin
      FDebug.Breakpoint(FDebug.BreakpointCount - 1).PassCount := StrToIntDef(A1, 0);
      FDebug.Breakpoint(FDebug.BreakpointCount - 1).Condition := A2;
      FDebug.BreakpointsChanged;
    end;
  end
  else if Verb = 'writedlg' then // writedlg <dialog> <file>: the dialog as laid out, as .dfm text
    WriteDialogText(A1, A2)
  else if Verb = 'paste' then // paste <file>: form text into the designer, as Paste
  begin // (without the system clipboard - the user's)
    if D <> nil then
      D.PasteText(ReadFileU(Arg));
  end
  else if Verb = 'action' then // action <name>: runs an action, as its key would
  begin // (one without a menu item: Record Macro ...)
    if FindNamed(Arg) is TCustomAction then
      RunEnabled(TCustomAction(FindNamed(Arg)));
  end
  else if Verb = 'openmodule' then // openmodule <file>: an expert's IOTAModuleInfo.OpenModule of a project unit
  begin
    if (FProject <> nil) and Supports(OtaModules.ModuleIntf(FProject.FileName), IOTAProject, OtaProj) then
      for I := 0 to OtaProj.GetModuleCount - 1 do
        if SameText(OtaProj.GetModule(I).GetFileName, ExpandFileName(Arg)) then
        begin
          OtaProj.GetModule(I).OpenModule;
          Break;
        end;
  end
  else if Verb = 'newapp' then // newapp <file.dpr>: File | New | Application without
    NewApplication(Arg) // its Save dialog
  else if Verb = 'newandroidapp' then // newandroidapp <file.dpr>: New Items' Android
    NewApplication(Arg, spAndroid) // Application without its Save dialog
  else if Verb = 'newcppandroidapp' then // newcppandroidapp <file.cpp>: a starter C++ Android form project (the .cpp
  begin // and a blank .dfm, next to it), as New Items' C++ Android Application writes them
    if not NewCppAndroidFormProject(Arg, BuildErr) then
      FTestResult := 5;
  end
  else if Verb = 'newcppandroidproj' then // newcppandroidproj <file.bpr>: New Items' C++ Android Application without its
  begin // Save dialog - the .bpr, its C++ form program (<Proj>.cpp) and the blank form (<Proj>.dfm), opened as an
    if not NewCppAndroidProject(Arg, BuildErr) then // Android C++ project (5: files; 6: not opened as one)
      FTestResult := 5
    else if (FProject = nil) or not FProject.IsCpp or (FProject.Platform <> spAndroid) then
      FTestResult := 6;
  end
  else if Verb = 'runapp' then // runapp: the active project run as Run | Run does (an Android project: built, then
  begin // installed and started on the device adb reaches; 5: it failed)
    if (FProject = nil) or not RunWithoutDebugging then
      FTestResult := 5;
  end
  else if Verb = 'cppformapp' then // cppformapp <dfm> <apk>: build a C++ Android form from its .dfm (the C++ front end:
  begin // SdCppFormProjectSource then SdDroidBuild.CppMixedBuild, signed by D6 Studio's debug key)
    if not BuildCppFormFromDfm(A1, A2, AndroidRtlDir, AndroidDebugKeyFile,
      'org.rad6studio.cppform', BuildErr) then
      FTestResult := 5;
  end
  else if Verb = 'cppvclapp' then // cppvclapp <bpr> <apk>: build a C++Builder VCL Android project (its main .cpp + the
  begin // form unit its USEFORM names) into <apk>
    if not BuildCppVclProject(ChangeFileExt(ExpandFileName(A1), '.cpp'), A2, AndroidRtlDir,
      AndroidDebugKeyFile, 'org.rad6studio.cppvcl', BuildErr) then
      FTestResult := 5;
  end
  else if Verb = 'cppandroidrun' then // cppandroidrun <dfm> <apk>: build, install and start a C++ Android app (an
    CppAndroidRun(False)              // Android Run's build+deploy steps)
  else if Verb = 'cppandroiddebug' then // cppandroiddebug <dfm> <apk>: the same, the app waiting for a debugger
    CppAndroidRun(True)
  else if Verb = 'cppandroidlint' then // cppandroidlint <file>: scan a C++ file for the constructs Android refuses
    CppAndroidLint                     // (asm, exports, Windows API, message maps, templates) into <file>.lint.txt
  else if Verb = 'cppandroidapp' then // cppandroidapp <cpp> <apk>: build a C++ Android program from a hand-written .cpp
    CppAndroidBuildProgram             // (its main builds the UI in code; Forms/StdCtrls from the model)
  else if Verb = 'addnewapp' then // addnewapp <file.dpr>: Project | Add New Project's
  begin // Application without New Items and its Save dialog
    FNewProjectMode := omAddToGroup;
    try
      NewApplication(Arg);
    finally
      FNewProjectMode := omOpen;
    end;
  end
  else if Verb = 'newitem' then // newitem <name>: File | New | Other's item of an
  begin // expert's wizard run without the dialog (3: none)
    if not OtaRunRepositoryWizard(Arg) then
      FTestResult := 3;
  end
  else if Verb = 'todohtml' then // todohtml <file>: Copy As | HTML Table's text into a
    WriteFileU(Arg, FTodo.Table.Html(FTodo)) // file (never the user's clipboard)
  else if Verb = 'todohint' then // todohint <x> <y>: Show ToolTips when Clipped there
  begin // (todohint= in the state: shown|text|cell|text width)
    if FTodoView.CellHint(Point(StrToIntDef(A1, 0), StrToIntDef(A2, 0)), S, R) then
      FTestHint := Format('1|%s|%d,%d,%d,%d|%d', [S, R.Left, R.Top, R.Right, R.Bottom, FTodoView.TodoList.Canvas.TextWidth(S)])
    else
      FTestHint := '0';
  end
  else if Verb = 'resselect' then // resselect <n>: the Resources view's row n chosen (folders count)
  begin
    I := StrToIntDef(Arg, -1);
    if (I >= 0) and (I < ResTree.Items.Count) then
      ResTree.Items[I].Selected := True;
  end
  else if Verb = 'unsavedres' then // unsavedres <file>: the .res a compile of the project takes now
  begin
    S := '';
    if FProject <> nil then
    begin
      Warn := TStringList.Create;
      try
        S := FRes.Unsaved(FProject.FileName, Warn);
      finally
        Warn.Free;
      end;
    end;
    if S = '' then
      FTestResult := 3
    else
      WriteFileU(Arg, S);
  end
  else if (Verb = 'histselect') or (Verb = 'histroutine') or (Verb = 'histfind') or (Verb = 'histfile') then
  begin
    { the History tab of the page: histselect <a> [<b>] its row a chosen (and b, as with Ctrl), histroutine
      [<name>] its routine filter, histfind [<text>] its find box (as typed, then the pause), histfile 0|1
      the versions of the unit, of its form }
    if (Page <> nil) and (Page.History <> nil) then
      if Verb = 'histselect' then
        Page.History.SelectRows(StrToIntDef(A1, -1), StrToIntDef(A2, -1))
      else if Verb = 'histroutine' then
        Page.History.ShowRoutine(Arg)
      else if Verb = 'histfind' then
        Page.History.FindText(Arg)
      else
        Page.History.ShowFile(Arg = '1');
  end
  else if Verb = 'histkeep' then // histkeep: the pages' unsaved versions taken now (HistoryTimer's work)
    HistoryTimerTick(nil)
  else if Verb = 'todoselect' then // todoselect <n>: the To-Do List's row n chosen
  begin
    I := StrToIntDef(Arg, -1);
    if (I >= 0) and (I < FTodoView.TodoList.Items.Count) then
    begin
      FTodoView.TodoList.Selected := FTodoView.TodoList.Items[I];
      FTodoView.TodoList.ItemFocused := FTodoView.TodoList.Selected;
    end;
  end
  else if Verb = 'drop' then                 // drop <hwnd> <file>|<file>...: the files dropped on that window
    TestDropFiles(HWND(StrToIntDef(A1, 0)), A2)     // as from Explorer (WM_DROPFILES)
  {$IFDEF RAD6}
  else if Verb = 'viewheader' then // viewheader 0|1: the header tab of a C++Builder source
  begin
    if Page <> nil then
      Page.ShowHeader(Arg <> '0');
  end
{$ENDIF}
  else if Verb = 'viewdiagram' then // viewdiagram 0|1: the Diagram tab (the structure view)
  begin
    if Page <> nil then
      Page.ShowDiagram(Arg <> '0');
  end
  else if Verb = 'dwell' then                // dwell <offset> [<x> <y>]: the mouse rests there (the debugger's
  begin                                      // value, the hint of code insight - an expert's or D6 Studio's own;
                                             // x y: at that client point, a folded line's box with -1 as offset)
    if (Page <> nil) and Assigned(Page.ShownEditor.OnDwellStart) then
      Page.ShownEditor.OnDwellStart(Page.ShownEditor, StrToIntDef(A1, 0), StrToIntDef(Copy(A2, 1, Pos(' ', A2 + ' ') - 1), 0),
        StrToIntDef(Copy(A2, Pos(' ', A2 + ' ') + 1, MaxInt), 0));
  end
  else if Verb = 'dwellend' then // dwellend: the mouse moved on (the code tip goes)
  begin
    if (Page <> nil) and Assigned(Page.ShownEditor.OnDwellEnd) then
      Page.ShownEditor.OnDwellEnd(Page.ShownEditor);
  end
  else if Verb = 'tooltip' then // tooltip <i>: the hint of the main tool bar's button i as
    TestToolTip(StrToIntDef(Arg, -1)) // the VCL shows it, below the button (-1: hidden)
  else if Verb = 'ctrlclick' then // ctrlclick <offset>: a Ctrl+click there (Find Declaration, an
  begin // expert's GotoDefinition)
    if (Page <> nil) and Assigned(Page.Editor.OnCtrlClick) then
      Page.Editor.OnCtrlClick(Page.Editor, StrToIntDef(Arg, 0));
  end
  else if Verb = 'closeproject' then // closeproject <n>: the group's project n closed in the
  begin // group, as an expert's IOTAModule.CloseModule
    I := StrToIntDef(Arg, -1);
    if (I < 0) or (I >= FGroup.Count) then
      FTestResult := 3
    else if not CloseGroupProject(FGroup.Projects[I]) then
      FTestResult := 4;
  end
  else if (Verb = 'projectnode') or (Verb = 'activate') or (Verb = 'removeproject') then
  begin
    { the Project Manager's node of project n (0: the group's first; after the group's projects the
      packages beside it) chosen; activate: then Activate, removeproject: Remove Project from a
      posted message (its question does not block the sender) }
    WN := FProjView.ProjectNode(StrToIntDef(Arg, -1));
    if WN = nil then
      FTestResult := 3
    else
    begin
      WN.Selected := True;
      if Verb = 'activate' then
        ActivateProject(FProjView.SelectedProject)
      else if Verb = 'removeproject' then
      begin
        UpdateActionStates;
        if ItemReady('ProjPopup|Remove Project') then
          PostMessage(Handle, WM_APP + 77, 0, 0);
      end;
    end;
  end;
end;

{ test mode: a popup menu shown from a posted message (TrackPopupMenu runs its own loop) }
procedure TAppBuilder.CMTestPopup(var Message: TMessage);
begin
  TPopupMenu(Message.wParam).Popup(Left + 500, Top + 300);
end;

{ test mode: the key command's key from the message loop - what it runs may open a menu (an
  expert's), which TrackPopupMenu does not while the sender of a command waits for its answer }
procedure TAppBuilder.CMTestKey(var Message: TMessage);
var
  Page: TEditorPage;
begin
  Page := ActivePage;
  if (Page <> nil) and Page.CodeView then
    Page.SimulateKey(Message.wParam, TShiftState(Byte(Message.LPARAM)));
end;

procedure TAppBuilder.CMTestClick(var Message: TMessage);
var
  It: TMenuItem;
begin
  It := FTestItem;
  FTestItem := nil;
  if It <> nil then
    It.Click;
end;

function MenuCaption(It: TMenuItem): string;
begin
  Result := StripHotkey(It.Caption);
end;

{ a component by its name - one of this form's, of a view form or frame it owns (the Project
  Manager's, the To-Do List's ... menus and actions) or the edit window's (SdOtaEditWindow: the
  editor's menus); nil: none }
function TAppBuilder.FindNamed(const Name: string): TComponent;
var
  I: Integer;
  Dp: TSdDockPanel;
begin
  { <view>.<name>: a component of a view of the dock - several views are made of one frame (the
    package editors: PackageEditor2.PkgPopup) }
  I := Pos('.', Name);
  if I > 0 then
  begin
    Result := nil;
    Dp := FDock.FindPanel(Copy(Name, 1, I - 1));
    if (Dp <> nil) and (Dp.Control <> nil) then
      Result := Dp.Control.FindComponent(Copy(Name, I + 1, MaxInt));
    Exit;
  end;
  Result := FindComponent(Name);
  for I := 0 to ComponentCount - 1 do
    if (Result = nil) and ((Components[I] is TCustomForm) or (Components[I] is TCustomFrame)) then
      Result := Components[I].FindComponent(Name);
  if (Result = nil) and (EditWindowForm <> nil) then
    Result := EditWindowForm.FindComponent(Name);
end;

{ test mode: an item of the main menu by its captions, "File|New|Windows Application", or of a popup
  menu, "WatchPopup|Delete Watch"; '' is the main menu, a popup's name alone the popup }
function TAppBuilder.FindMenuItem(const Path: string): TMenuItem;
var
  Rest, Part: string;
  P, I: Integer;
  Parent: TMenuItem;
  Popup: TComponent;
begin
  Parent := MainMenu.Items;
  Rest := Path;
  P := Pos('|', Rest + '|');
  Popup := FindNamed(Copy(Rest, 1, P - 1));
  if Popup is TPopupMenu then
  begin
    Parent := TPopupMenu(Popup).Items;
    Delete(Rest, 1, P);
  end;
  Result := Parent;
  while Rest <> '' do
  begin
    P := Pos('|', Rest);
    if P = 0 then
      P := Length(Rest) + 1;
    Part := Copy(Rest, 1, P - 1);
    Delete(Rest, 1, P);
    Result := nil;
    for I := 0 to Parent.Count - 1 do
      if not Parent[I].IsLine and SameText(MenuCaption(Parent[I]), Part) then
      begin
        Result := Parent[I];
        Break;
      end;
    { a caption that names the project, "Compile Project1", is found as "Compile" }
    if Result = nil then
      for I := 0 to Parent.Count - 1 do
        if not Parent[I].IsLine and SameText(Copy(MenuCaption(Parent[I]), 1, Length(Part) + 1), Part + ' ') then
        begin
          Result := Parent[I];
          Break;
        end;
    if Result = nil then
      Exit;
    { a menu whose items come from data: made as when it opens }
    FillDataMenu(Result);
    Parent := Result;
  end;
end;

{ test mode: one line per item - caption | shortcut | states }
procedure TAppBuilder.DumpMenu(const FileName, Path: string);
var
  L: TStringList;
  Parent, It: TMenuItem;
  I: Integer;
  S: string;
begin
  UpdateActionStates;
  Parent := FindMenuItem(Path);
  { a popup menu: as it opens (its OnPopup makes and orders items, sets the states) }
  if (Parent <> nil) and (Parent.GetParentMenu is TPopupMenu) and
    Assigned(TPopupMenu(Parent.GetParentMenu).OnPopup) then
  begin
    TPopupMenu(Parent.GetParentMenu).OnPopup(Parent.GetParentMenu);
    Parent := FindMenuItem(Path);
  end;
  L := TStringList.Create;
  try
    if Parent <> nil then
      for I := 0 to Parent.Count - 1 do
      begin
        It := Parent[I];
        if It.IsLine then
          S := '-'
        else
        begin
          S := MenuCaption(It) + ' | ' + ShortCutToText(It.ShortCut) + ' |';
          if not It.Enabled then
            S := S + ' disabled';
          if It.Checked then
            S := S + ' checked';
          if It.Count > 0 then
            S := S + ' submenu';
          if It.ImageIndex >= 0 then
            S := S + ' image';
        end;
        if not It.Visible then
          S := S + ' hidden';
        L.Add(S);
      end;
    L.SaveToFile(FileName);
  finally
    L.Free;
  end;
end;

procedure TAppBuilder.DumpState(const FileName: string);
const
  ResEditorNames: array[TSdResEditorKind] of string = (
    'imageedit',
    'stringtable',
    'restext',
    'hexedit'
  );
var
  TI: TSdTodoItem;
  L: TStringList;
  I: Integer;
  P: TEditorPage;
  RP: TSdResPage;
  K: TSdResEditorKind;
  D: TFormDesigner;
  S, Pn, T, Sp: string;
  N: TTreeNode;
  Owners: TList;
  R: TRect;
  PkV, Pv: TSdPackageView;

  procedure Tree(T: TTreeView; const Title: string);
  var
    N: TTreeNode;
  begin
    L.Add('[' + Title + ']');
    N := T.Items.GetFirstNode;
    while N <> nil do
    begin
      L.Add(StringOfChar(' ', N.Level * 2) + N.Text);
      N := N.GetNext;
    end;
  end;

  procedure List(Items: TStrings; const Title: string);
  var
    K: Integer;
  begin
    L.Add('[' + Title + ']');
    for K := 0 to Items.Count - 1 do
      L.Add(Items[K]);
  end;

  { the group's projects and the packages beside it, entries From .. Upto - 1 of AllProject:
    file|units|* active (a closed one: -) }
  function ProjectsText(From, Upto: Integer): string;
  var
    K: Integer;
    Prj: TSdProject;
  begin
    Result := '';
    for K := From to Upto - 1 do
    begin
      Prj := FGroup.AllProject(K);
      if Prj = nil then
        Result := Result + ExtractFileName(FGroup.AllFile(K)) + '|-|;'
      else
        Result := Result + Format('%s|%d|%s;', [ExtractFileName(FGroup.AllFile(K)), Prj.UnitCount,
          Copy('*', 1, Ord(Prj = FProject))]);
    end;
  end;

  { a tool bar's controls by position: bar:item@left-right,...; (item: the action, '-', a class) }
  function BarButtons(Bar: TToolBar): string;
  var
    K: Integer;
    C: TControl;
  begin
    Result := Bar.Name + ':';
    for K := 0 to Bar.ControlCount - 1 do
    begin
      C := Bar.Controls[K];
      if (C is TToolButton) and (TToolButton(C).Style = tbsSeparator) then
        Result := Result + '-'
      else if (C is TToolButton) and (TToolButton(C).Action <> nil) then
        Result := Result + TToolButton(C).Action.Name
      else
        Result := Result + C.ClassName;
      Result := Result + Format('@%d-%d,', [C.Left, C.Left + C.Width]);
    end;
    Result := Result + ';';
  end;

begin
  L := TStringList.Create;
  try
    L.Add('caption=' + Caption);
    L.Add('status=' + StatusBar.Panels[spPosition].Text + '|' + StatusBar.Panels[spModified].Text + '|' +
      StatusBar.Panels[spMode].Text + '|' + StatusBar.Panels[spErrors].Text + '|' + StatusBar.Panels[spEncoding].Text + '|' +
      StatusBar.Panels[spMessage].Text);
    L.Add('statusconfig=' + StatusBar.Panels[spConfig].Text + '|' + IntToStr(StatusBar.Panels[spConfig].Width));
    { Error Insight: the page shown's errors (line:col message; ...), its list's rows }
    S := '';
    if ActivePage <> nil then
      for I := 0 to ActivePage.ErrorCount - 1 do
        S := S + Format('%d:%d %s;', [ActivePage.Errors[I].Line, ActivePage.Errors[I].Col, ActivePage.Errors[I].Msg]);
    L.Add('errors=' + S);
    { ... its warnings (the code inspections) and its hints of code nothing uses }
    S := '';
    T := '';
    Sp := '';
    if ActivePage <> nil then
      for I := ActivePage.ErrorCount to ActivePage.ProblemCount - 1 do
        case ActivePage.ProblemKind(I) of
          pkWarning:
            T := T + Format('%d:%d %s;', [ActivePage.Problem(I).Line, ActivePage.Problem(I).Col, ActivePage.Problem(I).Msg]);
          pkSpelling:
            Sp := Sp + Format('%d:%d %s;', [ActivePage.Problem(I).Line, ActivePage.Problem(I).Col, ActivePage.Problem(I).Msg]);
        else
          S := S + Format('%d:%d %s;', [ActivePage.Problem(I).Line, ActivePage.Problem(I).Col, ActivePage.Problem(I).Msg]);
        end;
    L.Add('warnings=' + T);
    L.Add('spelling=' + Sp);
    L.Add('spelllangs=' + SpellLanguagesInUse);
    L.Add('hints=' + S);
    { ... its lenses (name:line:references; the first 40), how many }
    S := '';
    if (ActivePage <> nil) and (ActivePage.Lenses <> nil) then
    begin
      for I := 0 to ActivePage.Lenses.Count - 1 do
        if I < 40 then
          S := S + Format('%s:%d:%d;', [ActivePage.Lenses.Names[I], ActivePage.Lenses.Lines[I] + 1,
            ActivePage.Lenses.Refs[I]]);
      S := IntToStr(ActivePage.Lenses.Count) + ' ' + S;
    end;
    L.Add('lenses=' + S);
    { ... the values of a stop at its lines' ends }
    S := '';
    if ActivePage <> nil then
      S := ActivePage.Editor.LineValuesDump;
    L.Add('linevalues=' + S);
    { ... its override markers }
    S := '';
    if ActivePage <> nil then
      S := ActivePage.OverrideMarksDump;
    L.Add('overridemarks=' + S);
    FillErrorList; // filled while it is seen: the rows it would show
    L.Add('errorlist=' + IntToStr(ErrorList.Items.Count));
    S := '';
    for I := 0 to FDocs.Count - 1 do
      S := S + FPageTabs.DebugTitle(I) + ';';
    L.Add('pages=' + S);
    S := '';
    for I := 0 to FBehind.Count - 1 do
      S := S + ExtractFileName(TEditorPage(FBehind[I]).FileName) + ';';
    L.Add('behind=' + S);
    L.Add('filetabs=' + FPageTabs.DebugTabs);
    L.Add('history=' + FHistory.DebugText);
    P := ActivePage;
    if P <> nil then
    begin
      L.Add('page=' + P.FileName);
      L.Add('view=' + LowerCase(P.ViewTab)); // code, design, diagram, history, preview
      { the Preview tab: SdRichView.StateText; its selected text in [previewsel] }
      if P.Preview <> nil then
        L.Add('preview=' + P.Preview.StateText)
      else
        L.Add('preview=-');
      { the Diagram tab: boxes|selected|scroll x,y|size; the boxes in [diagram] }
      if P.Diagram <> nil then
        L.Add('diagram=' + P.Diagram.StateText);
      { the History tab: SdHistoryFrame.StateText; its rows in [filehistory], its diff's lines in
        [filehistorydiff] }
      if P.History <> nil then
        L.Add('filehistory=' + P.History.StateText)
      else
        L.Add('filehistory=-');
      L.Add('designundo=' + P.DesignUndoState);
      L.Add(Format('caret=%d:%d', [P.Editor.CaretLine + 1, P.Editor.CaretCol + 1]));
      L.Add('modified=' + IntToStr(Ord(P.Modified)));
      L.Add('lines=' + IntToStr(P.Editor.LineCount));
      L.Add('line=' + P.Editor.GetLineText(P.Editor.CaretLine));
      { the first line in view (display line) and the horizontal offset in pixels: the scroll bars }
      L.Add(Format('scroll=%d,%d', [P.Editor.ScrollPos.Y, P.Editor.ScrollPos.X]));
      { the minimap of the file area's window (TSciMinimap.StateText) }
      if FEditWindow.Map <> nil then
        L.Add('minimap=' + FEditWindow.Map.StateText)
      else
        L.Add('minimap=-');
      L.Add(Format('errorline=%d', [P.Editor.MarkerNext(0, 1 shl MK_ERROR_LINE) + 1]));
      L.Add('link=' + P.Editor.LinkRange);
      L.Add('seltext=' + P.Editor.SelText);
      { the highlights of the Highlighting page as offset ranges; the carets; the zoom }
      L.Add('hl.ident=' + P.Editor.IndicatorRanges(IND_IDENT));
      L.Add('hl.decl=' + P.Editor.IndicatorRanges(IND_IDENTDECL));
      L.Add('hl.block=' + P.Editor.IndicatorRanges(IND_BLOCKMATCH));
      L.Add('hl.brace=' + P.Editor.IndicatorRanges(IND_BRACE));
      L.Add('hl.bracebad=' + P.Editor.IndicatorRanges(IND_BRACEBAD));
      L.Add('hl.find=' + P.Editor.IndicatorRanges(IND_FIND));
      L.Add('hl.rainbow=' + P.Editor.IndicatorRanges(IND_RAINBOW) + '|' + P.Editor.IndicatorRanges(IND_RAINBOW + 1) +
        '|' + P.Editor.IndicatorRanges(IND_RAINBOW + 2));
      L.Add('hl.autoclose=' + P.Editor.IndicatorRanges(IND_AUTOCLOSE));
      L.Add(Format('carets=%d', [P.Editor.CaretCount]));
      L.Add(Format('zoom=%d', [EditorOptions.Zoom]));
    end;
    { the window of the files' text: shown or not, where, the file it shows; how often a document
      came into the hidden worker }
    S := '-';
    if (FEditWindow.Edit <> nil) and (FEditWindow.Edit.Owner is TEditorPage) then
      S := ExtractFileName(TEditorPage(FEditWindow.Edit.Owner).FileName);
    L.Add(Format('editwin=%d|%d,%d %dx%d|%s|%d', [Ord(FEditWindow.Visible), FEditWindow.Left, FEditWindow.Top,
      FEditWindow.Width, FEditWindow.Height, S, SciWorkerAttaches]));
    L.Add('navbar=' + FNavBar.TestText);
    { the page bar of the page shown (its items in its client coordinates); the zoom bar shown and
      the zoom of the view shown (- none) }
    if ActiveDoc is TEditorPage then
    begin
      L.Add('pagebar=' + TEditorPage(ActiveDoc).PageBar.TestText);
      L.Add('secondbar=' + TEditorPage(ActiveDoc).SecondBar.TestText);
    end
    else if ActiveDoc is TSdResPage then
      L.Add('pagebar=' + TSdResPage(ActiveDoc).PageBar.TestText)
    else
      L.Add('pagebar=-');
    if DocZoomView(ActiveDoc) <> nil then
      S := IntToStr(DocZoomView(ActiveDoc).ZoomPercent)
    else
      S := '-';
    L.Add(Format('zoombar=%d|%s', [Ord(ZoomBar.Visible), S]));
    if ActiveDesigner <> nil then
      L.Add('designzoom=' + ActiveDesigner.ZoomState)
    else
      L.Add('designzoom=-');
    D := ActiveDesigner;
    if D <> nil then
    begin
      S := '';
      { a placed frame's component by its path (Frame21.Button1) }
      for I := 0 to D.SelectionCount - 1 do
        if D.Selections[I] is TComponent then
          S := S + D.GetComponentName(TComponent(D.Selections[I])) + ';'
        else
          S := S + D.Selections[I].ClassName + ';';
      L.Add('selection=' + S);
      S := '';
      for I := 0 to D.Root.ComponentCount - 1 do
        S := S + D.Root.Components[I].Name + ':' + D.Root.Components[I].ClassName + ';';
      L.Add('components=' + S);
      L.Add('positioner=' + D.PositionerText);
    end;
    L.Add(Format('shown=%d%d', [Ord(FDebug.ShownPaused), Ord(FDebug.ShownRunning)]));
    if FDebug.Paused then
      L.Add('debug=paused')
    else if FDebug.Active then
      L.Add('debug=running')
    else
      L.Add('debug=none');
    L.Add(Format('exec=%s:%d', [ExtractFileName(FDebug.ExecFile), FDebug.ExecLine]));
    L.Add(Format('erases=%d', [UITestErases]));
    L.Add('erasesby=' + UITestEraseText(False));
    L.Add(Format('bars=%s@%d,%d %dx%d;', [MainBar.Name, MainBar.Left, MainBar.Top, MainBar.Width, MainBar.Height]));
    { the tool bars' controls by position: the main one, the Desktops bar at the row's right end,
      Back / Forward at the end of the file tabs' row }
    L.Add('toolbuttons=' + BarButtons(MainBar) + BarButtons(HistoryBar));
    L.Add('panes=' + FDock.DebugText);
    { the focused control and the group whose caption shows it }
    if Screen.ActiveControl <> nil then
      S := Screen.ActiveControl.ClassName + ':' + Screen.ActiveControl.Name
    else
      S := '';
    if (FDock.FocusGroup <> nil) and (FDock.FocusGroup.Active <> nil) then
      S := S + '|' + FDock.FocusGroup.Active.Name;
    L.Add('focus=' + S);
    L.Add('docktabs=' + FDock.DebugTabs);
    L.Add('compbar=' + FCompBar.DebugText);
    { the library's folders and the variables, Delphi 6's: search|browsing|dpl|dcp, the overrides }
    L.Add('library=' + EnvOptions.LibraryPath + '|' + EnvOptions.BrowsingPath + '|' + EnvOptions.BplOutputDir +
      '|' + EnvOptions.DcpOutputDir + ' vars=' + EnvOptions.VarOverrides.CommaText);
    { the hidden palette experts drive (SdOtaPalette): its pages, the page shown, its tools, the
      tool chosen }
    L.Add('palette=' + FIdePalette.DebugText);
    { the design view's palette bar: category|items|first|shown|tool }
    L.Add('palettebar=' + FPaletteBar.DebugText);
    { the experts' windows as views: name:form class,shown,floating }
    L.Add('expertviews=' + FExpertViews.DebugText);
    { the Open Tools API: wizards, menu items, DLL experts, key bindings, IDE notifiers, the
      message groups (name:messages) and the Messages view's tabs (* shown) }
    L.Add('ota=' + OtaDebugText + ' view=' + FMsgView.DebugText);
    { designide's desktop hooks: the experts' registered window variables, the handlers of the
      main window's created / shown events, which were sent }
    L.Add('desk=' + DeskDebugText);
    L.Add('dinsp=' + FDebugInsp.DebugText);
    L.Add('browser=' + FBrowser.DebugText);
    L.Add('browsertree=' + FBrowser.DebugTree);
    FData.DumpState(L);
    L.Add('callhierarchy=' + FCallView.DebugText);
    L.Add('typehierarchy=' + FTypeView.DebugText);
    L.Add('typelib=' + FTypeLibView.DebugText);
    S := FGroup.Name + '|' + FGroup.FileName + '|';
    for I := 0 to FGroup.Projects.Count - 1 do
    begin
      S := S + ExtractFileName(FGroup.Projects[I]);
      if (FProject <> nil) and SameText(FGroup.Projects[I], FProject.FileName) then
        S := S + '*';
      S := S + ';';
    end;
    L.Add('group=' + S);
    { the group's projects as loaded, then the packages open beside the group }
    L.Add('projects=' + ProjectsText(0, FGroup.Count));
    L.Add('beside=' + ProjectsText(FGroup.Count, FGroup.AllCount));
    { the projects the page shown belongs to, * the one its services use (Delphi's rule) }
    S := '';
    if ActivePage <> nil then
    begin
      Owners := TList.Create;
      try
        FGroup.OwnersOf(ActivePage.FileName, Owners);
        for I := 0 to Owners.Count - 1 do
          S := S + ExtractFileName(TSdProject(Owners[I]).FileName) +
            Copy('*', 1, Ord(Owners[I] = FGroup.ProjectForFile(ActivePage.FileName))) + ';';
      finally
        Owners.Free;
      end;
    end;
    L.Add('owners=' + S);
    if FDebugProject <> nil then
      L.Add('debugproject=' + ExtractFileName(FDebugProject.FileName))
    else
      L.Add('debugproject=');
    if FCIProject <> nil then
      L.Add('ciproject=' + ExtractFileName(FCIProject.FileName))
    else
      L.Add('ciproject=');
    L.Add('completion=' + CompletionPopup.DebugText);
    L.Add('unitindex=' + FUnitIndex.DebugText);
    L.Add('paramhint=' + IntToStr(Ord(ParamHint.Showing)) + '|' + ParamHint.DebugText);
    { the hover tips (SdHints): the code tip's lines, the value tip's layout and rows; the test
      command tooltip's text (a tab as \t) and bounds }
    L.Add('codetip=' + CodeTip.DebugText);
    L.Add('valuetip=' + ValueTip.DebugText);
    if (FTestTip <> nil) and FTestTip.HandleAllocated and IsWindowVisible(FTestTip.Handle) then
    begin
      GetWindowRect(FTestTip.Handle, R);
      L.Add(Format('tooltip=%s|%d,%d,%d,%d', [StringReplace(FTestTipText, #9, '\t', [rfReplaceAll]),
        R.Left, R.Top, R.Right, R.Bottom]));
    end
    else
      L.Add('tooltip=');
    S := '';
    for I := 0 to FDebug.BreakpointCount - 1 do
      with FDebug.Breakpoint(I) do
        if Kind = bkSource then
          S := S + Format('%s:%d:%d:%d;', [ExtractFileName(FileName), Line, Ord(Enabled), Ord(Valid)])
        else if Kind = bkModule then
          S := S + Format('%s:0:%d:%d;', [FileName, Ord(Enabled), Ord(Valid)])
        else
          S := S + Format('$%.8x:%d:%d:%d;', [Address, DataLength * Ord(Kind = bkData), Ord(Enabled), Ord(Valid)]);
    L.Add('breakpoints=' + S);
    L.Add('watchlist=' + FDebug.WatchDebugText);
    L.Add('watchview=' + FWatchView.DebugText);
    { the package editors: view:package (- free):1 visible; pkgview= the active project's, else the
      first one with a package }
    S := '';
    Pv := nil;
    for I := 0 to FPkgs.Views.Count - 1 do
    begin
      PkV := TSdPackageView(FPkgs.Views[I]);
      if PkV.Project = nil then
        Pn := '-'
      else
        Pn := ExtractFileName(PkV.Project.FileName);
      S := S + Format('%s:%s:%d;', [FDock.PanelOf(PkV).Name, Pn, Ord(FDock.PanelOf(PkV).Visible)]);
      if (PkV.Project <> nil) and ((Pv = nil) or (PkV.Project = FProject)) then
        Pv := PkV;
    end;
    L.Add('pkgviews=' + S);
    if Pv <> nil then
      L.Add('pkgview=' + Pv.DebugText)
    else
      L.Add('pkgview=|');
    L.Add('resview=' + FRes.View.DebugText);
    L.Add('metrics=' + FMetricsView.DebugText);
    L.Add('profiler=' + FRun.ProfView.DebugText);
    FTests.DumpState(L);
    L.Add('leaks=' + FRun.LeaksView.DebugText);
    L.Add('crashes=' + FRun.CrashView.DebugText);
    L.Add('heap=' + FRun.HeapView.DebugText);
    L.Add('diag=' + FRun.DiagView.DebugText);
    if ActivePage <> nil then
      L.Add('heat=' + ActivePage.Editor.HeatDump);
    if ActivePage <> nil then
      L.Add('coverage=' + ActivePage.Editor.CoverageDump);
    if ActivePage <> nil then
      L.Add('testmarks=' + ActivePage.TestMarksDump);
    if ActivePage <> nil then
      L.Add('encmarks=' + ActivePage.AppliedMarksDump);
    if ActivePage <> nil then
      L.Add('ghost=' + ActivePage.GhostDump);
    { the resource page shown: kind of editor|title|modified|key, and its editor's state }
    RP := ActiveResPage;
    S := '';
    if RP <> nil then
      S := Format('%s|%s|%d|%s', [ResEditorNames[RP.EditorKind], RP.Title, Ord(RP.Modified), RP.Key]);
    L.Add('respage=' + S);
    for K := Low(TSdResEditorKind) to High(TSdResEditorKind) do
      if (RP <> nil) and (RP.EditorKind = K) then
        L.Add(ResEditorNames[K] + '=' + RP.EditorText)
      else
        L.Add(ResEditorNames[K] + '=');
    { the To-Do List: sort order, ascending, completed shown, tooltips, hidden, pending; its rows
      (text|priority|module|owner|category|done|kind|file:line) and the header's arrow }
    L.Add(Format('todolist=%d|%d|%d|%d|%d|%d', [Ord(FTodo.SortOrder), Ord(FTodo.Ascending), Ord(FTodo.ShowCompleted),
      Ord(FTodo.ShowHints), FTodo.HiddenCount, FTodo.Pending]));
    L.Add('todohint=' + FTestHint);
    { the Open Tools API's To-Do List (managers|experts' items|notifiers) and code insight
      (managers|current manager|state|typed text|exact row|close key) }
    L.Add('todoexp=' + OtaTodoDebugText);
    L.Add('ci=' + OtaCIDebugText);
    { Delphi 1-3's experts: legacy= and the [legacy] section (SdOtaLegacy) }
    OtaLegacyState(L);
    L.Add('[diagram]');
    if (ActivePage <> nil) and (ActivePage.Diagram <> nil) then
      ActivePage.Diagram.BoxesText(L);
    L.Add('[previewsel]');
    if (ActivePage <> nil) and (ActivePage.Preview <> nil) then
      L.Add(WideToIde(ActivePage.Preview.SelectedText));
    L.Add('[filehistory]');
    if (ActivePage <> nil) and (ActivePage.History <> nil) then
      ActivePage.History.RowsText(L);
    L.Add('[filehistorydiff]');
    if (ActivePage <> nil) and (ActivePage.History <> nil) then
      ActivePage.History.DiffText(L);
    L.Add('[todo]');
    for I := 0 to FTodoView.TodoList.Items.Count - 1 do
    begin
      TI := FTodoView.RowItem(I);
      if TI = nil then
        Continue;
      { an expert's item: its module, line 0 }
      if TI.Ext <> nil then
        S := TI.ExtModule + ':0'
      else
        S := Format('%s:%d', [ExtractFileName(TI.FileName), TI.Line]);
      L.Add(Format('%s|%d|%s|%s|%s|%d|%s|%s', [TI.Text, TI.Priority, TI.ModuleCaption, TI.Owner, TI.Category,
        Ord(TI.Done), TI.Kind, S]) + Copy('|selected', 1, 9 * Ord(FTodoView.TodoList.Items[I].Selected)));
    end;
    { Build and the experts' message groups (IOTAMessageServices); a message with children has
      '+' (closed) or '-' (open) before its row }
    L.Add('[messages]');
    OtaMessageRows(MessageList, L);
    for I := 1 to FMsgView.GroupCount - 1 do
    begin
      L.Add('[messages ' + FMsgView.GroupName(I) + ']');
      OtaMessageRows(FMsgView.Lists[I], L);
    end;
    List(FSearchView.SearchList.Items, 'search');
    List(FDebug.CallStackView.Items, 'callstack');
    Tree(FDebug.LocalsView, 'locals');
    { the Watch List: name: value per row (as before), the watches, the view }
    L.Add('[watches]');
    N := FDebug.WatchView.Items.GetFirstNode;
    while N <> nil do
    begin
      L.Add(StringOfChar(' ', N.Level * 2) + FDebug.WatchNodeText(N));
      N := N.GetNext;
    end;
    List(FDebug.LogView.Items, 'log');
    Tree(FProjView.Tree, 'project');
    Tree(FCodeExp.Tree, 'codeexplorer');
    Tree(FObjTree.Tree, 'objtree');
    L.Add('[inspector]');
    L.Add(FInspector.DebugText);
    L.SaveToFile(FileName);
  finally
    L.Free;
  end;
end;

{ ---------------------------------------------------------------- state }

const
  DesignerSection = 'Designer';

{ the form designer's options (Environment Options | Designer) in [Designer]: each key once, for
  reading and for writing; a key that is not there keeps the value DesignEnv has - its default
  (TDesignEnvironment.Create) when the settings are read at the start }
function DesignerOptionTable: TSdOptions;
begin
  Result := nil;
  with DesignEnv do
    AddOptions(Result, [
      OptFlag('ShowGrid', ShowGrid),
      OptFlag('SnapToGrid', SnapToGrid),
      OptFlag('ShowCaptions', ShowCaptions),
      OptFlag('ShowNonVisual', ShowNonVisual),
      OptFlag('ShowPositioner', ShowPositioner),
      OptFlag('PositionerSnap', PositionerSnap),
      OptFlag('NoParentBackground', NoParentBackground),
      OptFlag('ShowPaletteBar', ShowPaletteBar),
      OptInt('PaletteCategories', PaletteCategories),
      OptInt('GridX', GridX),
      OptInt('GridY', GridY),
      OptFlag('SnapLines', SnapLines),
      OptFlag('SnapText', SnapText),
      OptInt('SnapDistance', SnapDistance),
      OptInt('SnapSpacing', SnapSpacing),
      OptInt('SnapMargin', SnapMargin)]);
end;

{ the switches of the History tabs (SdHistoryFrame) and of the Refactorings view's comparison
  (SdRefactorView) in [Layout], for reading and for writing }
function HistorySwitchTable: TSdOptions;
begin
  Result := nil;
  AddOptions(Result, [
    OptFlag('HistorySideBySide', HistorySideBySide, -1),
    OptFlag('HistoryIgnoreBlanks', HistoryIgnoreBlanks, -1),
    OptFlag('HistoryComparePrevious', HistoryComparePrevious, -1),
    OptFlag('RefactorSideBySide', RefactorSideBySide, -1)]);
end;

procedure TAppBuilder.LoadState;
var
  R, Work: TRect;
begin
  { where the window was closed - also across monitors -, unless no monitor shows its caption
    any more (one was unplugged since): then whole on the nearest one (as a floating view's
    window, TSdDock.EnsureFloat); maximized there when it was - that state is given to the
    window just before it is shown (ApplyStartState) }
  R := MainWindowRect;
  { a first start, with nothing saved: centred on the primary monitor's work area. The form's
    Position is poDesigned: poScreenCenter would centre a saved place too when the window is first
    shown (TCustomForm.CMShowingChanged), and Position set here would make the window again
    (TCustomForm.SetPosition) }
  if not Settings.ValueExists('Layout', 'Left') then
  begin
    SystemParametersInfo(SPI_GETWORKAREA, 0, @Work, 0);
    OffsetRect(R, Work.Left + (Work.Right - Work.Left - (R.Right - R.Left)) div 2 - R.Left,
      Work.Top + (Work.Bottom - Work.Top - (R.Bottom - R.Top)) div 2 - R.Top);
  end;
  if not UICaptionOnScreen(R, GetSystemMetrics(SM_CYCAPTION)) then
    UIFitWorkArea(R);
  BoundsRect := R;
  FStartMaximized := Settings.ReadBool('Layout', 'Maximized', True);
  LoadOptionsState;
end;

{ the options and lists kept in memory that SaveState writes back: Editor, Debugger and Formatter
  Options, the code templates (Ctrl+J), the designer's options, the History tabs' switches, the Find
  and Replace boxes' lists }
procedure TAppBuilder.LoadOptionsState;
var
  HL: TStringList;
begin
  LoadEditorOptions(Settings);
  SetSpellOptions(EditorOptions.SpellLanguages, EditorOptions.SpellWords);
  ApplyHistoryOptions;
  ReadOptions(HistorySwitchTable, Settings, 'Layout', []);
  LoadDebuggerOptions(Settings);
  LoadFormatterOptions(Settings);
  LoadCodeTemplates;
  ReadOptions(DesignerOptionTable, Settings, DesignerSection, []);
  { the Find and Replace boxes' lists, one entry per key (Delphi's history lists: a text with a
    "|", a regular expression, stays whole) }
  HL := TStringList.Create;
  try
    LoadHistory(Settings, 'hlFindText', HL);
    FFind.History := HL.Text;
    LoadHistory(Settings, 'hlReplaceText', HL);
    FFind.ReplaceHistory := HL.Text;
  finally
    HL.Free;
  end;
end;

{ The form's window exists from its creation on, so WindowState set while it is hidden is only
  the VCL's field, without WS_MAXIMIZE: a WM_SIZE that comes before the window is shown says
  SIZE_RESTORED, and TCustomForm.Resizing sets the field back to wsNormal. One comes whenever
  the menu bar changes its rows - the main menu is rebuilt for each item that the experts and
  the packages add (CM_MENUCHANGED -> TCustomForm.SetMenu), and a narrow window wraps the bar
  onto another row. The state is therefore set last, after the experts and packages loaded:
  Show then maximizes the window (SW_SHOWMAXIMIZED). }
procedure TAppBuilder.ApplyStartState;
begin
  if FStartMaximized then
    WindowState := wsMaximized;
end;

procedure TAppBuilder.SaveState(Quiet: Boolean);
var
  WP: TWindowPlacement;
  R, Work: TRect;
  HL: TStringList;
  V: TSdPackageView;
  S: string;
begin
  if Settings = nil then
    Exit;
  { the window's place and state at every close (it started maximized whenever Autosave Desktop
    was off); not the test instance's, which D6S_POS places }
  WP.length := SizeOf(WP);
  if not UITestMode and HandleAllocated and GetWindowPlacement(Handle, @WP) then
  begin
    { rcNormalPosition counts from the primary monitor's work area (workspace coordinates; they
      differ from the screen's while a task bar is on the left or at the top) }
    SystemParametersInfo(SPI_GETWORKAREA, 0, @Work, 0);
    R := WP.rcNormalPosition;
    OffsetRect(R, Work.Left, Work.Top);
    Settings.WriteInteger('Layout', 'Left', R.Left);
    Settings.WriteInteger('Layout', 'Top', R.Top);
    Settings.WriteInteger('Layout', 'Width', R.Right - R.Left);
    Settings.WriteInteger('Layout', 'Height', R.Bottom - R.Top);
    { closed minimized: the state it comes back in (the VCL minimizes the application's window
      and the form keeps its state; a form minimized itself says it in the flags) }
    Settings.WriteBool('Layout', 'Maximized', (WindowState = wsMaximized) or
      (IsIconic(Handle) and (WP.flags and WPF_RESTORETOMAXIMIZED <> 0)));
  end;
  { the desktop - the arrangement of the views, floating ones included - only with Preferences |
    Autosave options | Desktop, as Delphi 6; a named desktop (View | Desktops) is saved when
    the user saves it }
  if EnvOptions.AutosaveDesktop then
    FDock.Save(Settings, PaneSection);
  Settings.WriteInteger('Layout', 'InspectorSplit', FInspector.Grid.SplitWanted);
  Settings.WriteString(InspSection, 'ArrangeBy', ArrangeNames[FInspector.Grid.ByCategory]);
  Settings.WriteString(InspSection, 'HiddenCategories', FInspector.Grid.HiddenCategories);
  Settings.WriteBool('Layout', 'ProjectStatusBar', FProjPanel.ShowStatus);
  Settings.WriteBool('Layout', 'WatchShowColumnHeaders', FWatchView.ShowHeaders);
  Settings.WriteInteger('Layout', 'WatchColumnWidth', FWatchView.ColumnWidth);
  Settings.WriteBool('Layout', 'PackageStatusBar', FPkgs.StatusShown);
  { the package editors' first column: the active package's, else the first editor's }
  V := FPkgs.ViewOf(FProject, False);
  if V = nil then
    V := TSdPackageView(FPkgs.Views[0]);
  Settings.WriteInteger('Layout', 'PackageColumnWidth', V.ColumnWidth);
  Settings.WriteBool('Layout', 'ResourceStatusBar', FRes.Panel.ShowStatus);
  Settings.WriteBool('Layout', 'DiagramDelphiUnits', FDiagramForeign);
  Settings.WriteBool('Layout', 'ViewTabsRight', FViewTabsRight);
  Settings.WriteInteger('Layout', 'ResourceColumnWidth', FRes.View.ColumnWidth);
  WriteOptions(HistorySwitchTable, Settings, 'Layout');
  if FTodo <> nil then
    FTodo.Save(Settings);
  FFileExp.Save(Settings);
  FData.Save(Settings);
  Settings.WriteString(CompSection, 'Used', FPalette.Used.CommaText);
  Settings.WriteString(CompSection, 'Favourites', FPalette.Favourites.CommaText);
  Settings.WriteString(CompSection, 'PaletteBarCategory', FPaletteBar.Category);
  SaveEditorOptions(Settings);
  SaveDebuggerOptions(Settings);
  SaveFormatterOptions(Settings);
  WriteOptions(DesignerOptionTable, Settings, DesignerSection);
  HL := TStringList.Create;
  try
    HL.Text := FFind.History;
    SaveHistory(Settings, 'hlFindText', HL);
    HL.Text := FFind.ReplaceHistory;
    SaveHistory(Settings, 'hlReplaceText', HL);
  finally
    HL.Free;
  end;
  { the project the next start opens - the group when it has a file (all its projects open again),
    else the active project: the group's first one (also a closed one) while a package beside the
    group is active, a package beside it only when the group has no project; none when the IDE
    closes without a project }
  if FGroup.FileName <> '' then
    S := FGroup.FileName
  else if FGroup.IsBeside(FProject) and (FGroup.Count > 0) then
    S := FGroup.Projects[0]
  else if FProject <> nil then
    S := FProject.FileName
  else
    S := '';
  if S <> '' then
    Settings.WriteString('Project', 'Last', S)
  else
    Settings.DeleteKey('Project', 'Last');
  { a settings file that cannot be written is reported after the user's OK, not at exit (it is
    in error.log then) }
  if not SaveSettings and not Quiet then
    MessageBox(Handle, PChar('The settings could not be saved: ' + SettingsSaveError), AppTitle,
      MB_OK or MB_ICONWARNING);
end;

function TAppBuilder.CloseQuery: Boolean;
begin
  Result := False;
  try
    Result := DoCloseQuery;
  finally
    { a close that does not happen does not start D6 Studio again later }
    if not Result then
    begin
      FRestart := False;
      FUpdater.CloseCancelled;
    end;
  end;
end;

function TAppBuilder.DoCloseQuery: Boolean;
begin
  Result := inherited CloseQuery;
  if not Result then
    Exit;
  { the compile (its messages are pumped) still uses the project }
  if CompileBusy then
  begin
    Result := False;
    Exit;
  end;
  if FDebug.Active then
  begin
    if MessageBox(Handle, 'A debug session is in progress. Terminate?', AppTitle, MB_YESNO or MB_ICONQUESTION) <> IDYES then
    begin
      Result := False;
      Exit;
    end;
    StopDebugNow;
  end;
  SaveState(True);
  Result := ConfirmSaveGroup and CloseGroup;
  if Result then
  begin
    { CloseGroup kept the projects' breakpoints in the settings: into the file with them }
    SaveSettings;
    FClosing := True;
    if not CloseAllDocs(True) then
    begin
      Result := False;
      FClosing := False;
      Exit;
    end;
    { the help windows close with the IDE (Delphi 6 closed its help too) - here, because D6
      Studio ends its process and its main form is never destroyed }
    CloseHelp;
    { the scratch builds' folders go, with the units compiled from their copies (a later make, of Delphi 6
      too, would take them for up to date) - here for the same reason }
    FScratch.ForgetAll;
  end;
end;

{ ---------------------------------------------------------------- application events }

{ a page's file read again from the disk (its breakpoints stay): the Object Inspector and the
  Object TreeView let go of its designer first; the project file parsed again }
procedure TAppBuilder.ReloadPage(P: TEditorPage);
begin
  SyncBreakpoints(P);
  ForgetDesigner(P);
  P.Reload;
  RefreshBreakMarkers(P);
  UpdatePageTab(P);
  ProjectTextChanged(P);
end;

{ the source of a project of the group or of a package beside it as saved or read again: its units
  are the ones it lists now (new objects: the tree is made again), code insight with them }
procedure TAppBuilder.ProjectTextChanged(Page: TEditorPage);
var
  P: TSdProject;
begin
  P := FGroup.LoadedProjectOf(Page.FileName);
  if P = nil then
    Exit;
  P.ParseSource(Page.GetSource, Page.Encoding);
  RefreshProjectTree;
  ConfigureCodeInsight;
end;

{ Files another program wrote since they were read or saved (TEditorPage.CheckFileChanged: the
  last write time to 100 ns and the size): asked about when D6 Studio becomes the active program
  again, in Delphi 6's words - Yes reads the file again (its breakpoints stay),
  No keeps the text and asks again only after the next change on the disk. A form shown as text
  (View as Text) and its unit are left alone: their text goes back into each other. }
procedure TAppBuilder.AppActivate(Sender: TObject);
var
  I: Integer;
  P: TEditorPage;
  Name, Msg: string;
  Lost: Boolean;
begin
  if FCheckingFiles or FClosing then
    Exit;
  FCheckingFiles := True;
  try
    I := 0;
    while I < PageCount do
    begin
      P := Pages[I];
      Inc(I);
      if (P.FormOwner <> nil) or (P.FormTextPage <> nil) or not P.CheckFileChanged then
        Continue;
      P.CheckHistoryDisk;
      Name := FromWide(DisplayPath(P.ChangedFile), CP_ACP, Lost);
      if P.ChangedFileModified then
        Msg := Format('Module %s''s time/date on disk has changed.  In-memory changes to this module ' +
          'have been detected as well.  Reloading the module from disk will overwrite these changes. ' +
          'Reload?', [Name])
      else
        Msg := Format('Module %s''s time/date changed. Reload?', [Name]);
      if MessageBox(Handle, PChar(Msg), AppTitle, MB_YESNO or MB_ICONQUESTION) <> IDYES then
      begin
        P.ClearFileChanged;
        Continue;
      end;
      ReloadPage(P);
    end;
  finally
    FCheckingFiles := False;
  end;
  { the project's .res may have been changed by another program }
  if FRes.Panel.Showing then
    FRes.Refresh;
  UpdateStatus;
end;

{ what experts changed through the Open Tools API since the last idle: the environment and the
  editor options written, then taken by the editors, the designers, the Object Inspector, the dock
  and code insight (its library and browsing paths) - once for both; the active project's options
  taken by code insight and the tree (the project is modified: TSdProject.OptionsChanged) }
procedure TAppBuilder.FlushOtaOptions;
var
  Apply: Boolean;
begin
  Apply := FOtaEnvOptions or FOtaEditorOptions;
  if FOtaEnvOptions then
  begin
    FOtaEnvOptions := False;
    EnvOptions.Save;
  end;
  if FOtaEditorOptions then
  begin
    FOtaEditorOptions := False;
    SaveSettings;
  end;
  if Apply then
    ApplyEditorOptions;
  if FOtaProjectOptions then
  begin
    FOtaProjectOptions := False;
    if FProject = nil then
      Exit;
    ConfigureCodeInsight;
    RefreshProjectTree;
  end;
end;

procedure TAppBuilder.AppIdle(Sender: TObject; var Done: Boolean);
begin
  UINextActionPass; // the actions' updates of this idle (TApplication.DoActionIdle, after this)
  if not FFlickerDone and Showing then
  begin
    FFlickerDone := True;
    UIReduceFlicker(Self);
  end;
  if FResWritten and not FClosing then
  begin
    FResWritten := False;
    if FRes.Panel.Showing then
      FRes.Refresh;
  end;
  if not FClosing then
    FlushOtaOptions;
  if not FClosing and (FBookmarkView <> nil) then
    FBookmarkView.RefreshIfStale;
  ShowChosenPage;
  UpdateActionStates;
  if (FDesignWindows <> nil) and not FClosing then FDesignWindows.Sync;
  { a newer release found in the background: its dialog once D6 Studio is the active program and no
    dialog of its own is open }
  FUpdater.Idle;
  Done := True;
end;

procedure TAppBuilder.AppHint(Sender: TObject);
begin
  if StatusBar <> nil then
    StatusBar.Panels[spMessage].Text := GetLongHint(Application.Hint);
end;

procedure TAppBuilder.AppException(Sender: TObject; E: Exception);
begin
  if E is EAbort then
    Exit;
  LogException(E, 'ui', ErrorLogFile);
  { after the message loop (the IDE closing, the experts unloading) the error is only logged: a box's
    own message loop would dispatch the same message again, and each error would open another box }
  if Application.Terminated then Exit;
  MessageBox(Handle, PChar(E.Message), AppTitle, MB_OK or MB_ICONERROR);
end;

{ the number of the designer's selected controls (not the form itself) }
function SelectedControlCount(D: TFormDesigner): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to D.SelectionCount - 1 do
    if (D.Selections[I] is TControl) and (D.Selections[I] <> D.Root) then
      Inc(Result);
end;

procedure TAppBuilder.UpdateActionStates;
const
  RecordMacroCaptions: array[Boolean] of string = (
    '&Record Macro',
    'Stop &Recording Macro'
  );
var
  MacroRec: Boolean;
  P, UnitPage: TEditorPage;
  R: TSdResPage;
  Doc: TWinControl;
  Marked: Boolean;
  Ed: TSciEdit;
  D: TFormDesigner;
  Dgm: TSdDiagramView;
  Hv: TSdHistoryView;
  V: TSdPackageView;
  ZV: ISdZoomView;
  HasProj, Code, Dbg, Paused, Pas, Src, IsEdit, Writable, Cpp: Boolean;
  I, N, Need: Integer;
  EditWnd: HWND;
  SelFrom, SelTo: DWORD;
  AK: TAlignKind;
  QE: TCIError;
  FA: TSciFoldAction;
  S: string;
begin
  if FClosing then
    Exit;
  P := ActivePage;
  D := ActiveDesigner;
  Code := (P <> nil) and P.CodeView;
  if Code then
    Ed := P.Editor
  else if (P <> nil) and P.HeaderView then
    Ed := P.HeaderEditor        // a C++ page's .h tab: the same commands act on it
  else
    Ed := nil;
  HasProj := FProject <> nil;
  { a C++Builder project: its .bpr, and no Edit and Continue (a Delphi compiler's) }
  Cpp := HasProj and FProject.IsCpp;
  Dbg := FDebug.Active;
  Paused := FDebug.ShownPaused; // the states of the last stop during a step
  Pas := Code and P.IsPascal;
{$IFDEF RAD6}
  { a line a breakpoint can be put on: a Delphi unit's, a C++ source's, a C++ page's .h tab }
  Src := (P <> nil) and ((Code and P.CanBreakpoint) or P.HeaderView);
{$ELSE}
  Src := Pas;
{$ENDIF}
  R := ActiveResPage;
  { a file tab marks its page modified ('*'): whatever changed or saved it, also in the background }
  for I := 0 to FDocs.Count - 1 do
  begin
    Doc := TWinControl(FDocs[I]);
    if Doc is TEditorPage then
      Marked := TEditorPage(Doc).TabMarked
    else
      Marked := TSdResPage(Doc).TabMarked;
    if (I < FPageTabs.Tabs.Count) and (DocModified(Doc) <> Marked) then
      UpdatePageTab(Doc);
  end;
  FileSaveCommand.Enabled := (ActiveDoc <> nil) and DocModified(ActiveDoc);
  aBrowseBack.Enabled := FHistory.CanBack;
  aBrowseForward.Enabled := FHistory.CanForward;
  { a form's text (View as Text) is saved with its unit, under the unit's names }
  FileSaveAsCommand.Enabled := (P <> nil) and (P.FormOwner = nil);
  { Save All and Close All also act on the projects (their options, the group, the packages beside
    it): a package opens without a page, a project's pages may all be closed; and on the pages without a tab }
  FileSaveAllCommand.Enabled := (AllDocCount > 0) or (FGroup.AllCount > 0);
  FileCloseCommand.Enabled := ActiveDoc <> nil;
  { a compile whose messages are pumped still uses the project: nothing replaces it meanwhile
    (CloseGroup refuses it as well) }
  FileCloseAllCommand.Enabled := ((AllDocCount > 0) or (FGroup.AllCount > 0)) and not FCompiler.Running;
  FileOpenProjectCommand.Enabled := not FCompiler.Running;
  FileNewVclFormCommand.Enabled := HasProj;
  FileNewVclDataModuleCommand.Enabled := HasProj;
  FileNewVclFrameCommand.Enabled := HasProj;
  { in the design view the designer's own steps (SdDesignUndo) }
  EditUndoCommand.Enabled := ((Ed <> nil) and Ed.CanUndo) or ((D <> nil) and P.CanDesignUndo);
  EditRedoCommand.Enabled := ((Ed <> nil) and Ed.CanRedo) or ((D <> nil) and P.CanDesignRedo);
  EditCutCommand.Enabled := ((Ed <> nil) and (Ed.SelEnd > Ed.SelStart)) or ((D <> nil) and (D.SelectionCount > 0) and (D.Selections[0] <> D.Root));
  EditDeleteCommand.Enabled := EditCutCommand.Enabled;
  { Editor Options | Force cut and copy enabled: also without a block }
  if (Ed <> nil) and EditorOptions.ForceCutCopy then
    EditCutCommand.Enabled := True;
  EditCopyCommand.Enabled := EditCutCommand.Enabled;
  EditPasteCommand.Enabled := ((Ed <> nil) and Ed.CanPaste) or ((D <> nil) and D.CanPasteNow);
  EditSelectAllCommand.Enabled := P <> nil;
  { the Preview tab: its selection copied }
  if ActivePreview <> nil then
    EditCopyCommand.Enabled := ActivePreview.HasSelection;
  aPreviewShowCode.Enabled := ActivePreview <> nil;
  aPreviewOpenLink.Enabled := aPreviewShowCode.Enabled;
  aPreviewCopyLink.Enabled := aPreviewShowCode.Enabled;
  { a resource's page: its editor's commands (an edit box with the keyboard takes them itself) }
  if R <> nil then
  begin
    EditUndoCommand.Enabled := R.EditEnabled('EditUndoCommand');
    EditRedoCommand.Enabled := R.EditEnabled('EditRedoCommand');
    EditCutCommand.Enabled := R.EditEnabled('EditCutCommand');
    EditCopyCommand.Enabled := R.EditEnabled('EditCopyCommand');
    EditPasteCommand.Enabled := R.EditEnabled('EditPasteCommand');
    EditDeleteCommand.Enabled := R.EditEnabled('EditDeleteCommand');
    EditSelectAllCommand.Enabled := R.EditEnabled('EditSelectAllCommand');
  end;
  { an edit outside the page with the keyboard (the Object Inspector's, a view's box): the commands ActEdit
    sends it, by its selection, its text and the clipboard }
  EditWnd := EditCommandWindow(IsEdit);
  if IsEdit then
  begin
    SendMessage(EditWnd, EM_GETSEL, WPARAM(@SelFrom), LPARAM(@SelTo));
    Writable := GetWindowLong(EditWnd, GWL_STYLE) and ES_READONLY = 0;
    EditCopyCommand.Enabled := SelTo > SelFrom;
    EditCutCommand.Enabled := Writable and EditCopyCommand.Enabled;
    EditDeleteCommand.Enabled := EditCutCommand.Enabled;
    EditPasteCommand.Enabled := Writable and (IsClipboardFormatAvailable(CF_UNICODETEXT) or
      IsClipboardFormatAvailable(CF_TEXT));
    EditSelectAllCommand.Enabled := GetWindowTextLength(EditWnd) > 0;
  end;
  aToggleComment.Enabled := Ed <> nil;
  aIndent.Enabled := Ed <> nil;
  aUnindent.Enabled := Ed <> nil;
  aDuplicateLine.Enabled := (Ed <> nil) and not Ed.ReadOnly;
  aMoveLinesUp.Enabled := aDuplicateLine.Enabled;
  aMoveLinesDown.Enabled := aDuplicateLine.Enabled;
  aJoinLines.Enabled := aDuplicateLine.Enabled;
  aUpperCase.Enabled := aDuplicateLine.Enabled;
  aLowerCase.Enabled := aDuplicateLine.Enabled;
  aToggleCase.Enabled := aDuplicateLine.Enabled;
  aSortLines.Enabled := aDuplicateLine.Enabled;
  aSurroundBegin.Enabled := aDuplicateLine.Enabled and Ed.CanSurround;
  aSurroundFinally.Enabled := aSurroundBegin.Enabled;
  aSurroundExcept.Enabled := aSurroundBegin.Enabled;
  aSelectNextOccurrence.Enabled := Ed <> nil;
  aSelectAllOccurrences.Enabled := Ed <> nil;
  aAddCaretAbove.Enabled := Ed <> nil;
  aAddCaretBelow.Enabled := Ed <> nil;
  aExpandSelection.Enabled := Ed <> nil;
  aShrinkSelection.Enabled := (Ed <> nil) and Ed.CanShrinkSelection;
  for FA := Low(TSciFoldAction) to High(TSciFoldAction) do
    FoldAction(FA).Enabled := (Ed <> nil) and Ed.CanFold(FA);
  aCodeFolding.Checked := EditorOptions.ShowFolding;
  aStickyScroll.Checked := EditorOptions.StickyScroll;
  aInlineSuggestions.Checked := EditorOptions.InlineSuggestions;
  aInlineSuggestions.Enabled := OtaEditorFollowed;
  aInlineSuggest.Enabled := OtaEditorFollowed and EditorOptions.InlineSuggestions and (ActivePage <> nil) and
    ActivePage.CodeView;
  UpdateInlineStatus;
  aMinimapShow.Checked := EditorOptions.Minimap <> MinimapNone;
  aMinimapPreview.Enabled := aMinimapShow.Checked;
  aMinimapPreview.Checked := EditorOptions.Minimap = MinimapPreview;
  aMinimapEntire.Enabled := aMinimapShow.Checked;
  aMinimapEntire.Checked := EditorOptions.MinimapEntire;
  aMinimapLarge.Enabled := aMinimapShow.Checked;
  aMinimapLarge.Checked := EditorOptions.MinimapLarge;
  { the zoom of the view shown (SdZoom) }
  ZV := DocZoomView(ActiveDoc);
  aZoomIn.Enabled := (ZV <> nil) and ZV.CanZoom(1);
  aZoomOut.Enabled := (ZV <> nil) and ZV.CanZoom(-1);
  aZoomReset.Enabled := (ZV <> nil) and (ZV.ZoomPercent <> 100);
  aZoomFit.Enabled := (ZV <> nil) and ZV.CanZoomFit;
  if ShowZoomFit(ZV) then
    ArrangePageBar(ActiveDoc);
  aFormatSource.Enabled := (Ed <> nil) and not Ed.ReadOnly and P.CanFormat;
  EditLockControlsCommand.Enabled := D <> nil;
  EditLockControlsCommand.Checked := (D <> nil) and D.Locked;
  aHideNonVisual.Enabled := D <> nil;
  aHideNonVisual.Checked := not DesignEnv.ShowNonVisual;
  SearchFindCommand.Enabled := Ed <> nil;
  SearchReplaceCommand.Enabled := Ed <> nil;
  SearchAgainCommand.Enabled := (Ed <> nil) and (FFind.FindText <> '');
  SearchGoToCommand.Enabled := Ed <> nil;
  SearchIncrementalCommand.Enabled := Ed <> nil;
  aFindDecl.Enabled := Pas;
  aComplete.Enabled := Pas;
  aTemplates.Enabled := (Ed <> nil);
  aParams.Enabled := Pas;
  { F12: a form unit's code and form; a Markdown file's code and preview }
  ViewToggleFormCommand.Enabled := (P <> nil) and (P.HasForm or P.CanPreview);
  aViewDiagram.Enabled := (P <> nil) and P.CanDiagram;
  aViewDiagram.Checked := aViewDiagram.Enabled and P.DiagramView;
  { the Diagram tab's tool bar }
  if (P <> nil) and P.DiagramView and (P.Diagram <> nil) then
    Dgm := P.Diagram
  else
    Dgm := nil;
  aDiagExpandAll.Enabled := (Dgm <> nil) and Dgm.CanExpand;
  aDiagCollapseAll.Enabled := (Dgm <> nil) and Dgm.CanCollapse;
  aDiagReset.Enabled := Dgm <> nil;
  aDiagClasses.Enabled := Dgm <> nil;
  aDiagUnits.Enabled := Dgm <> nil;
  aDiagClasses.Checked := (Dgm <> nil) and not P.DiagramUnits;
  aDiagUnits.Checked := (Dgm <> nil) and P.DiagramUnits;
  aDiagForeign.Enabled := aDiagUnits.Checked;
  aDiagForeign.Checked := FDiagramForeign;
  aDiagWhyUses.Enabled := aDiagUnits.Checked;
  { the History tab: its tool bar and menu act on the page shown's }
  aViewHistory.Enabled := (P <> nil) and P.CanHistory;
  aViewHistory.Checked := aViewHistory.Enabled and P.HistoryView;
  if (P <> nil) and P.HistoryView and (P.History <> nil) then
    Hv := P.History
  else
    Hv := nil;
  aHistPrevChange.Enabled := (Hv <> nil) and Hv.CanGotoChange(False);
  aHistNextChange.Enabled := (Hv <> nil) and Hv.CanGotoChange(True);
  aHistSideBySide.Enabled := Hv <> nil;
  aHistSideBySide.Checked := HistorySideBySide;
  aHistIgnoreBlanks.Enabled := Hv <> nil;
  aHistIgnoreBlanks.Checked := HistoryIgnoreBlanks;
  aHistComparePrev.Enabled := Hv <> nil;
  aHistComparePrev.Checked := HistoryComparePrevious;
  aHistRestore.Enabled := (Hv <> nil) and Hv.CanRestore;
  aHistRestoreChange.Enabled := (Hv <> nil) and Hv.CanRestoreChange;
  aHistLabel.Enabled := (Hv <> nil) and Hv.CanLabel;
  aHistRemoveLabel.Enabled := (Hv <> nil) and Hv.CanRemoveLabel;
  aHistGotoCode.Enabled := (Hv <> nil) and Hv.CanGotoCode;
  aHistCopy.Enabled := (Hv <> nil) and Hv.CanCopy;
  aHistRoutine.Enabled := Pas and P.CanHistory;
  ViewUnitCommand.Enabled := HasProj;
  ViewFormCommand.Enabled := HasProj;
  ProjectAddCommand.Enabled := HasProj;
  ProjectRemoveCommand.Enabled := HasProj;
  ProjectViewSourceCommand.Enabled := HasProj;
  aFormatProject.Enabled := HasProj and not FCompiler.Running;
  ProjectCompileCommand.Enabled := HasProj and not Dbg and not FCompiler.Running;
  ProjectBuildCommand.Enabled := ProjectCompileCommand.Enabled;
  ProjectSyntaxCommand.Enabled := ProjectCompileCommand.Enabled;
  aInstallPackage.Enabled := CanInstallPackage(FProject);
  aUninstallPackage.Enabled := aInstallPackage.Enabled and (FPkgs.Installed(FProject) <> nil);
  { the package editors that are seen, each for its own package: Install is Uninstall while the
    package is installed }
  for I := 0 to FPkgs.Views.Count - 1 do
  begin
    V := TSdPackageView(FPkgs.Views[I]);
    if not FDock.PanelOf(V).Visible then
      Continue;
    V.aPkgAdd.Enabled := (V.Project <> nil) and not Dbg and not FCompiler.Running;
    V.aPkgCompile.Enabled := V.aPkgAdd.Enabled;
    V.aPkgBuild.Enabled := V.aPkgAdd.Enabled;
    V.aPkgRemove.Enabled := V.aPkgAdd.Enabled and ((V.SelectedUnit <> nil) or (V.SelectedPackage <> ''));
    V.aPkgInstall.Enabled := CanInstallPackage(V.Project);
    if V.aPkgInstall.Enabled and (FPkgs.Installed(V.Project) <> nil) then
      S := 'Uninstall'
    else
      S := 'Install';
    if V.aPkgInstall.Caption <> S then
    begin
      V.aPkgInstall.Caption := S;
      V.aPkgInstall.Hint := S + ' package';
    end;
    V.aPkgOptions.Enabled := V.Project <> nil;
    V.aPkgViewSource.Enabled := V.Project <> nil;
    V.aPkgOpen.Enabled := V.SelectedUnit <> nil;
  end;
  aViewPackage.Enabled := HasProj and FProject.IsPackage;
  FRes.UpdateActions;
  ComponentAddtoPackageCommand.Enabled := not Dbg and not FCompiler.Running;
  { without a project: the default options (Default Project Options), as Delphi 6's }
  ProjectOptionsCommand.Enabled := True;
  { paused: also a program attached to without a project (Run | Attach to Process) }
  RunRunCommand.Enabled := (Paused or (HasProj and not Dbg)) and not FCompiler.Running;
  RunRunNoDebugCommand.Enabled := HasProj and not Dbg and not FCompiler.Running;
  aRunProfile.Enabled := HasProj and not Dbg and not FCompiler.Running and (FRun.Sampler = nil) and
    ((FTests = nil) or not FTests.Running);
  if FTests <> nil then
    FTests.UpdateActions((FGroup.Count > 0) and not Dbg and not FCompiler.Running and (FRun.Sampler = nil));
  FRun.UpdateActions(aRunProfile.Enabled);
  RunParametersCommand.Enabled := HasProj;
  RunStepOverCommand.Enabled := RunRunCommand.Enabled;
  RunTraceIntoCommand.Enabled := RunStepOverCommand.Enabled;
  RunGotoCursorCommand.Enabled := Paused and Code;
  RunUntilReturnCommand.Enabled := Paused;
  RunPauseCommand.Enabled := Dbg and not Paused;
  RunResetCommand.Enabled := Dbg;
  miApplyCodeChanges.Visible := not Cpp;
  miRestartRoutine.Visible := not Cpp;
  aApplyCodeChanges.Enabled := FEnc.CanApply;
  aApplyFormChanges.Enabled := FReload.CanApply;
  aRestartRoutine.Enabled := Paused;
  RunEvalModCommand.Enabled := Paused;
  RunInspectCommand.Enabled := Paused;
  aDsnRevert.Enabled := (D <> nil) and D.CanRevert;
  aDsnAddToRepository.Enabled := (D <> nil) and HasProj;
  ProjectAddRepositoryCommand.Enabled := HasProj;
  ToolsGalleryCommand.Enabled := True;
  ViewAddlMsgInfoCommand.Enabled := True;
  ViewBrowserCommand.Enabled := FProject <> nil;
  FBrowser.aBrGoto.Enabled := FBrowser.CanGoto;
  FBrowser.aBrBrowse.Enabled := FBrowser.CanBrowse;
  FBrowser.aBrBack.Enabled := FBrowser.CanBack;
  FBrowser.aBrRefresh.Enabled := FProject <> nil;
  FBrowser.aBrDetails.Checked := FBrowser.Details;
  { Search | Call Hierarchy: a Pascal file's code; its view's commands }
  aCallHierarchy.Enabled := Pas;
  FCallView.aChGoto.Enabled := FCallView.CanGoto;
  FCallView.aChGotoCall.Enabled := FCallView.CanGotoCall;
  FCallView.aChCallers.Checked := not FCallView.Callees;
  FCallView.aChCallees.Checked := FCallView.Callees;
  FCallView.aChRefresh.Enabled := FCallView.HasRoot;
  FCallView.aChDetails.Checked := FCallView.Details;
  aTypeHierarchy.Enabled := Pas;
  FTypeView.aThGoto.Enabled := FTypeView.CanGoto;
  FTypeView.aThHierarchy.Checked := FTypeView.Mode = thmHierarchy;
  FTypeView.aThSupertypes.Checked := FTypeView.Mode = thmSupertypes;
  FTypeView.aThSubtypes.Checked := FTypeView.Mode = thmSubtypes;
  FTypeView.aThRefresh.Enabled := FTypeView.HasRoot;
  FTypeView.aThDetails.Checked := FTypeView.Details;
  FTypeLibView.aTlExport.Enabled := FTypeLibView.TypeLib <> nil;
  FTypeLibView.aTlRefresh.Enabled := FTypeLibView.FileName <> '';
  aMhCopy.Enabled := MsgHintsList.ItemIndex >= 0;
  aMhCopyAll.Enabled := MsgHintsList.Items.Count > 0;
  aMhClear.Enabled := aMhCopyAll.Enabled;
  ComponentInstallCompositeCommand.Enabled := (D <> nil) and (D.SelectionCount > 0) and (D.Selections[0] <> D.Root);
  ProjectAddNewProjectCommand.Enabled := HasProj and not FCompiler.Running;
  ProjectAddExistingProjectCommand.Enabled := ProjectAddNewProjectCommand.Enabled;
  FProjView.UpdateCommands(FCompiler.Running, Dbg, FProject);
  FProjView.aPMInstall.Enabled := CanInstallPackage(FProjView.SelectedPackage);
  FProjView.aPMUninstall.Enabled := FProjView.aPMInstall.Enabled and
    (FPkgs.Installed(FProjView.SelectedPackage) <> nil);
  UnitPage := ProjUnitPage;
  FProjView.aPMSaveFile.Enabled := (UnitPage <> nil) and UnitPage.Modified;
  FInspector.aOIRevert.Enabled := aDsnRevert.Enabled and RevertableRow(FInspector.Grid.SelectedRow);
  { address and data breakpoints name memory of the program: while it is being debugged }
  RunAddAddressBreakpointCommand.Enabled := Dbg;
  RunAddDataBreakpointCommand.Enabled := Dbg;
  RunAddModuleLoadBreakpointCommand.Enabled := True;
  RunAttachCommand.Enabled := not Dbg;
  RunDetachCommand.Enabled := Dbg;
  FDebugInsp.aDiChange.Enabled := Paused and (FDebugInsp.SelectedExpr <> '');
  FDebugInsp.aDiInspect.Enabled := FDebugInsp.aDiChange.Enabled;
  FDebugInsp.aDiDescend.Enabled := FDebugInsp.aDiChange.Enabled;
  FDebugInsp.aDiNewExpr.Enabled := Paused;
  FDebugInsp.aDiTypeCast.Enabled := Paused and (FDebugInsp.Expression <> '');
  FDebugInsp.aDiSortDecl.Checked := not FDebugInsp.SortByName;
  FDebugInsp.aDiSortName.Checked := FDebugInsp.SortByName;
  FDebugInsp.aDiDynamic.Checked := FDebugInsp.Dynamic;
  FWatchView.aWatchDelete.Enabled := (FDebug.WatchView <> nil) and (FDebug.WatchView.Selected <> nil);
  { not on a form's text (View as Text): its bytes are the form's, kept by the unit's page }
  aReopenEncoding.Enabled := (P <> nil) and not P.Untitled and (P.FormOwner = nil);
  aConvertEncoding.Enabled := (P <> nil) and (P.FormOwner = nil);
  { in the CPU view's disassembly: an address breakpoint (ActRun) }
  aToggleBreak.Enabled := Src or (Paused and FCpuView.DisasmFocused);
  { Delphi 6's commands }
  if HasProj then
  begin
    ProjectCompileCommand.Caption := '&Compile ' + FProject.Name;
    ProjectBuildCommand.Caption := '&Build ' + FProject.Name;
    ProjectSyntaxCommand.Caption := '&Syntax Check ' + FProject.Name;
    ProjectInformationCommand.Caption := '&Information for ' + FProject.Name;
  end
  else
  begin
    ProjectCompileCommand.Caption := '&Compile';
    ProjectBuildCommand.Caption := '&Build';
    ProjectSyntaxCommand.Caption := '&Syntax Check';
    ProjectInformationCommand.Caption := '&Information...';
  end;
  FileSaveProjectAsCommand.Enabled := HasProj and not FCompiler.Running;
  FileUseUnitCommand.Enabled := Pas and HasProj;
  FilePrintCommand.Enabled := Code;
  ViewWindowListCommand.Enabled := FDocs.Count > 0;
  { Delphi 6: while there is an edit window }
  ViewCodeExplorerCommand.Enabled := FDocs.Count > 0;
  ecViewExplorer.Enabled := ViewCodeExplorerCommand.Enabled;
  ViewNextWindow.Enabled := FDocs.Count > 1;
  aPreviousTab.Enabled := ViewNextWindow.Enabled;
  ProjectCompileAllCommand.Enabled := ProjectCompileCommand.Enabled;
  ProjectBuildAllCommand.Enabled := ProjectCompileCommand.Enabled;
  aBuildAllConfigs.Enabled := ProjectCompileCommand.Enabled;
  aBuildConfigManager.Enabled := HasProj and not FCompiler.Running;
  miBuildConfigs.Enabled := aBuildConfigManager.Enabled;
  UpdateStatusConfig;
  RunRegisterComCommand.Enabled := ProjectCompileCommand.Enabled and FProject.IsLibrary and (FProject.Platform = spWin32);
  RunUnregisterComCommand.Enabled := RunRegisterComCommand.Enabled;
  RunShowCSIPCommand.Enabled := Paused;
  EditAlignCommand.Enabled := (D <> nil) and (D.SelectionCount > 0) and (D.Selections[0] <> D.Root);
  EditSizeCommand.Enabled := EditAlignCommand.Enabled;
  EditScaleCommand.Enabled := D <> nil;
  EditTabOrderCommand.Enabled := D <> nil;
  ViewCompListCommand.Enabled := D <> nil;
  EditCreationOrderCommand.Enabled := D <> nil;
  SearchFindErrCommand.Enabled := HasProj and not FCompiler.Running;
  SearchSymbolCommand.Enabled := HasProj or Pas;
  aGotoSymbol.Enabled := SearchSymbolCommand.Enabled;
  ProjectInformationCommand.Enabled := HasProj;
  aProjectMetrics.Enabled := HasProj;
  aUnitDependencies.Enabled := HasProj;
  aCheckSpelling.Enabled := HasProj and EditorOptions.SpellCheck;
  if FMetricsView <> nil then
    FMetricsView.SetState(HasProj, Pas);
  { Align to Grid, Bring to Front, Send to Back and Flip Children | Selected act on the selected
    controls, never on the form: enabled while one is selected; Flip Children | All mirrors the
    form's controls: enabled while it has one }
  if D <> nil then
    N := SelectedControlCount(D)
  else
    N := 0;
  EditAlignGridCommand.Enabled := N > 0;
  EditFrontCommand.Enabled := N > 0;
  EditBackCommand.Enabled := N > 0;
  EditFlipChildrenSelectedCommand.Enabled := N > 0;
  EditFlipChildrenAllCommand.Enabled := (D <> nil) and (D.Root is TWinControl) and
    (TWinControl(D.Root).ControlCount > 0);
  { the menus' own names of commands: their states }
  for I := 0 to High(FTwins) do
  begin
    FTwins[I, 0].Enabled := FTwins[I, 1].Enabled;
    FTwins[I, 0].Checked := FTwins[I, 1].Checked;
  end;
  { the ten alignments of the designer's tool bar by the selected controls N (its other buttons'
    commands have their states above) }
  for I := 0 to DesignerBar.ButtonCount - 1 do
    if (DesignerBar.Buttons[I].Action is TAction) and
      AlignActionKind(DesignerBar.Buttons[I].Action, AK, Need) then
      TAction(DesignerBar.Buttons[I].Action).Enabled := N >= Need;
  RunTraceToSourceCommand.Enabled := FDebug.ShownPaused or RunTraceIntoCommand.Enabled;
  aGotoAddress.Enabled := FDebug.ShownPaused;
  { View as Text / View as Form (Alt+F12) }
  ViewSwapSourceFormCommand.Enabled := (P <> nil) and ((P.DesignView and P.HasForm) or (P.FormOwner <> nil));
  { Peek Definition shares Alt+F12 with it: the code of a Pascal file peeks, a form swaps (ActPeekDecl) }
  aPeekDecl.Enabled := Pas or ViewSwapSourceFormCommand.Enabled;
  aDsnTextDFM.Enabled := (P <> nil) and P.DesignView and P.HasForm;
  aDsnTextDFM.Checked := aDsnTextDFM.Enabled and P.DfmText;
  { the editor's menu }
  aOpenFileAtCursor.Enabled := (Ed <> nil);
  aRecordMacro.Enabled := (Ed <> nil) and not OtaMacroPlaying;
  aPlayMacro.Enabled := (Ed <> nil) and not OtaMacroRecording and (OtaMacroLength > 0);
  aPlayMacroRepeat.Enabled := aPlayMacro.Enabled;
  { Record Macro stops a recording: its caption and image, also on the Macros drop-down }
  MacroRec := OtaMacroRecording;
  aRecordMacro.Caption := RecordMacroCaptions[MacroRec];
  aRecordMacro.ImageIndex := IconIndex(MacroRecordIcons[MacroRec]);
  aMacroMenu.ImageIndex := aRecordMacro.ImageIndex;
  if FMacroView <> nil then
    FMacroView.SetState(aRecordMacro.Enabled, (Ed <> nil) and not MacroRec and not OtaMacroPlaying, MacroRec);
  aTopicSearch.Enabled := (Ed <> nil);
  EditAddToDoItemCommand.Enabled := (Ed <> nil) and not Ed.ReadOnly;
  ecCompleteClass.Enabled := Pas and not Ed.ReadOnly;
  aQuickFix.Enabled := (Ed <> nil) and not Ed.ReadOnly and P.ErrorAtCaret(QE);
  { Refactor: a Pascal file's code that can be changed; Extract Method and Introduce Variable a
    selection of it }
  aRefRename.Enabled := Pas and not Ed.ReadOnly;
  aRefDeclareVar.Enabled := aRefRename.Enabled;
  aRefDeclareField.Enabled := aRefRename.Enabled;
  aRefFindUnit.Enabled := aRefRename.Enabled;
  aRefInlineVar.Enabled := aRefRename.Enabled;
  aRefChangeParams.Enabled := aRefRename.Enabled;
  aRefExtractResString.Enabled := aRefRename.Enabled;
  aRefRenameUnit.Enabled := aRefRename.Enabled;
  aRefExtractConst.Enabled := aRefRename.Enabled;
  aRefConvertFormat.Enabled := aRefRename.Enabled;
  aRefImplementMethods.Enabled := aRefRename.Enabled;
  aRefEncapsulateField.Enabled := aRefRename.Enabled;
  aRefCompleteCase.Enabled := aRefRename.Enabled;
  aRefRemoveWith.Enabled := aRefRename.Enabled;
  aRefConstParams.Enabled := aRefRename.Enabled;
  aRefCleanUses.Enabled := aRefRename.Enabled;
  aRefSafeDelete.Enabled := aRefRename.Enabled;
  aRefMoveToUnit.Enabled := aRefRename.Enabled;
  aRefPullUp.Enabled := aRefRename.Enabled;
  aRefPushDown.Enabled := aRefRename.Enabled;
  aRefExtractMethod.Enabled := aRefRename.Enabled and (Ed.SelStart <> Ed.SelEnd);
  aRefIntroduceVar.Enabled := aRefExtractMethod.Enabled;
  aRefSyncEdit.Enabled := (Ed <> nil) and not Ed.ReadOnly and ((Ed.SelStart <> Ed.SelEnd) or Ed.SyncEditing);
  aRefMenu.Enabled := aRefRename.Enabled or aRefSyncEdit.Enabled;
  aRefSyncEdit.Checked := (Ed <> nil) and Ed.SyncEditing;
  aReadOnly.Enabled := (Ed <> nil);
  aReadOnly.Checked := (Ed <> nil) and Ed.ReadOnly;
  aMessageView.Checked := FBottomPanels[BT_MESSAGES].Showing;
  for I := 0 to 9 do
  begin
    FBookmarkActions[I, False].Enabled := Ed <> nil;
    FBookmarkActions[I, True].Enabled := Ed <> nil;
  end;
end;

procedure TAppBuilder.UpdateStatus;
var
  P: TEditorPage;
  ZV: ISdZoomView;
  Ed: TSciEdit;
begin
  if StatusBar = nil then
    Exit;
  P := ActivePage;
  { the editor shown: the code's, or a C++ page's header the .h tab shows }
  Ed := nil;
  if P <> nil then
    if P.CodeView then
      Ed := P.Editor
    else if P.HeaderView then
      Ed := P.HeaderEditor;
  if Ed = nil then
  begin
    StatusBar.Panels[spPosition].Text := '';
    StatusBar.Panels[spMode].Text := '';
  end
  else
  begin
    StatusBar.Panels[spPosition].Text := Format('%d: %d', [Ed.CaretLine + 1, Ed.CaretCol + 1]);
    if Ed.Overwrite then
      StatusBar.Panels[spMode].Text := 'Overwrite'
    else
      StatusBar.Panels[spMode].Text := 'Insert';
  end;
  { a keystroke macro being recorded shows there, as in Delphi }
  if (P <> nil) and P.CodeView and OtaMacroRecording then
    StatusBar.Panels[spModified].Text := 'Recording'
  else if (ActiveDoc <> nil) and DocModified(ActiveDoc) then
    StatusBar.Panels[spModified].Text := 'Modified'
  else
    StatusBar.Panels[spModified].Text := '';
  if P <> nil then
    StatusBar.Panels[spEncoding].Text := EncodingShortName(P.Encoding)
  else
    StatusBar.Panels[spEncoding].Text := '';
  { the zoom of the view shown beside the encoding while it is not 100 % (SdZoom: the editors' - the
    font's size in points and Scintilla's points added to it -, the designer's, the diagram's, a
    resource editor's) }
  ZV := DocZoomView(ActiveDoc);
  if (ZV <> nil) and (ZV.ZoomPercent <> 100) then
  begin
    if StatusBar.Panels[spEncoding].Text <> '' then
      StatusBar.Panels[spEncoding].Text := StatusBar.Panels[spEncoding].Text + '  ';
    StatusBar.Panels[spEncoding].Text := StatusBar.Panels[spEncoding].Text + ZoomText(ZV.ZoomPercent);
  end;
  { the encoding's panel at least as wide as the form file has it }
  if FEncodingWidth = 0 then
    FEncodingWidth := StatusBar.Panels[spEncoding].Width;
  FitStatusPanel(spEncoding, FEncodingWidth);
  UpdateErrorInsight;
end;

{ the status bar's build configuration: the active project's, while it has configurations of its own (a
  click lists them) - at every idle (UpdateActionStates): a switch, a project activated, opened or closed;
  laid out only when it changes }
procedure TAppBuilder.UpdateStatusConfig;
var
  S: string;
begin
  if (FProject <> nil) and HasBuildConfigs(FProject) then
    S := ActiveBuildConfig(FProject)
  else
    S := '';
  SetStatusPanel(spConfig, S);
end;

{ the status bar's panel Index shows S, as wide as it (none: no width); laid out only when it changes }
procedure TAppBuilder.SetStatusPanel(Index: Integer; const S: string);
begin
  if (StatusBar.Panels[Index].Text = S) and ((S = '') = (StatusBar.Panels[Index].Width = 0)) then
    Exit;
  StatusBar.Panels[Index].Text := S;
  FitStatusPanel(Index, 0);
end;

{ the status bar's panel Index as wide as its text, MinWidth at least (no text: MinWidth) }
procedure TAppBuilder.FitStatusPanel(Index, MinWidth: Integer);
var
  W: Integer;
begin
  if not StatusBar.HandleAllocated then
    Exit;
  StatusBar.Canvas.Font := StatusBar.Font;
  if StatusBar.Panels[Index].Text = '' then
    W := 0
  else
    W := StatusBar.Canvas.TextWidth(StatusBar.Panels[Index].Text) + 16;
  if W < MinWidth then
    W := MinWidth;
  if StatusBar.Panels[Index].Width <> W then
    StatusBar.Panels[Index].Width := W;
end;

{ Error Insight's errors of the page shown: their number in the status bar, their list in the
  Error List (FillErrorList), which comes to the
  front of its group when the page shown gets errors - it does not slide out of a hidden edge -
  and its tab's title is red while there are any. Its warnings (the code inspections) and its hints (code nothing
  uses) follow the errors in the list; they are not counted, nor do they colour the tab or bring the list to the
  front }
procedure TAppBuilder.UpdateErrorInsight;
var
  P: TEditorPage;
  Has: Boolean;
begin
  P := ActivePage;
  Has := (P <> nil) and (P.ErrorCount > 0);
  if not Has then
    StatusBar.Panels[spErrors].Text := ''
  else if P.ErrorCount = 1 then
    StatusBar.Panels[spErrors].Text := '1 error'
  else
    StatusBar.Panels[spErrors].Text := Format('%d errors', [P.ErrorCount]);
  if (FBottomPanels[BT_ERRORS] <> nil) and not FClosing then
  begin
    if Has then
      FBottomPanels[BT_ERRORS].TabTextColor := UIErrorTabText
    else
      FBottomPanels[BT_ERRORS].TabTextColor := clNone;
    if Has and not FErrorListHad then
      ShowBottom(BT_ERRORS, False);
  end;
  FErrorListHad := Has;
  if ErrorList.Showing then
    FillErrorList;
end;

{ the Error List's rows: the problems of the page shown - made again only for another page or another list
  of problems, and while the list is seen (else when it is shown: DockPanelShow); rows that stay the same
  leave the list as it is }
procedure TAppBuilder.FillErrorList;
var
  P: TEditorPage;
  I: Integer;
  E: TCIError;
  Rows: TStringList;
  Same: Boolean;
begin
  P := ActivePage;
  if (P = FErrorListPage) and ((P = nil) or (P.ErrorsStamp = FErrorListStamp)) then
    Exit;
  FErrorListPage := P;
  if P <> nil then
    FErrorListStamp := P.ErrorsStamp;
  Rows := TStringList.Create;
  try
    if P <> nil then
      for I := 0 to P.ProblemCount - 1 do
      begin
        E := P.Problem(I);
        Rows.AddObject(Format('[%s] %s(%d): %s', [ProblemKindNames[P.ProblemKind(I)], ExtractFileName(P.FileName),
          E.Line, EditorToAnsi(E.Msg, P.Encoding)]), TObject(I));
      end;
    Same := Rows.Count = ErrorList.Items.Count;
    I := 0;
    while Same and (I < Rows.Count) do
    begin
      Same := (Rows[I] = ErrorList.Items[I]) and (Rows.Objects[I] = ErrorList.Items.Objects[I]);
      Inc(I);
    end;
    if not Same then
      ErrorList.Items.Assign(Rows);
  finally
    Rows.Free;
  end;
end;

{ the message panel (spMessage, owner-drawn) shows its text; while it has none - no hint, compile,
  debugger state or search result - where IDE Insight is, in grey. The text starts where Windows
  starts a panel's text. }
procedure TAppBuilder.StatusBarDrawPanel(StatusBar: TStatusBar; Panel: TStatusPanel; const Rect: TRect);
var
  R: TRect;
  S: string;
  Color: TColor;
begin
  S := Panel.Text;
  Color := clBtnText;
  if S = '' then
  begin
    if aViewInsight.ShortCut <> 0 then
      S := Format('Press %s for IDE Insight: find a command, file, option, component or desktop',
        [ShortCutToText(aViewInsight.ShortCut)])
    else
      S := 'View > IDE Insight finds a command, file, option, component or desktop';
    Color := clGrayText;
  end;
  R := Rect;
  Inc(R.Left);
  SetBkMode(StatusBar.Canvas.Handle, TRANSPARENT);
  UIText(StatusBar.Canvas.Handle, S, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS, Color);
end;

{ a click on the status bar: on the count of errors it shows the Error List, on the build configuration
  the active project's configurations to choose another (StatusConfigMenu, at the pointer) }
procedure TAppBuilder.StatusBarMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I, Left: Integer;
  Pt: TPoint;
begin
  if Button <> mbLeft then
    Exit;
  Left := 0;
  I := 0;
  while (I < StatusBar.Panels.Count - 1) and (X >= Left + StatusBar.Panels[I].Width) do
  begin
    Inc(Left, StatusBar.Panels[I].Width);
    Inc(I);
  end;
  if StatusBar.Panels[I].Text = '' then
    Exit;
  if I = spErrors then
    ShowBottom(BT_ERRORS)
  else if I = spInline then
    aInlineSuggestions.Execute
  else if I = spConfig then
  begin
    Pt := StatusBar.ClientToScreen(Point(X, Y));
    StatusConfigMenu.Popup(Pt.X, Pt.Y);
  end;
end;

procedure TAppBuilder.StatusConfigMenuPopup(Sender: TObject);
begin
  UpdateBuildConfigItems(StatusConfigMenu.Items, FProject);
end;

{ an error of the list: its place in the page shown (the list is the page's) }
procedure TAppBuilder.ErrorListDblClick(Sender: TObject);
var
  P: TEditorPage;
  E: TCIError;
begin
  if not ErrorListError(P, E) then
    Exit;
  NavMark;
  ShowPageLine(P, E.Line, E.Col);
end;

{ the error or hint chosen in the Error List and its page (the page shown, whose errors the list holds) }
function TAppBuilder.ErrorListError(out P: TEditorPage; out E: TCIError): Boolean;
var
  I: Integer;
begin
  P := ActivePage;
  I := ErrorList.ItemIndex;
  Result := (P <> nil) and (P = FErrorListPage) and (I >= 0);
  if not Result then
    Exit;
  I := Integer(ErrorList.Items.Objects[I]);
  Result := (I >= 0) and (I < P.ProblemCount);
  if Result then
    E := P.Problem(I);
end;

procedure TAppBuilder.UpdateCaption;
var
  S: string;
begin
  S := AppTitle;
  if FProject <> nil then
    S := S + ' - ' + FProject.Name + FProject.PlatformTag;
  if FDebug <> nil then
    if FDebug.ShownPaused then
      S := S + ' [Stopped]'
    else if FDebug.Active then
      S := S + ' [Running]';
  Caption := S;
  Application.Title := S;
  if (FProject <> nil) and NeedsUnicode(FProject.FileName) then
    SetWindowTextUnicode(Handle, AppTitle + ' - ' +
      WideChangeFileExt(WideFileName(DisplayPath(FProject.FileName)), '') + Copy(S, Length(AppTitle + ' - ' + FProject.Name) + 1, MaxInt));
end;

{ the Watch List's Move Watch To Group: the other groups, an action each (WatchGroupActions; Tag
  the group), made when its menu opens - as Delphi's WatchMenuPopup does }
procedure TAppBuilder.WatchGroupMenu;
var
  L: TStringList;
  I: Integer;
begin
  FWatchView.pmWatch16.Clear;
  ClearActions(WatchGroupActions);
  L := TStringList.Create;
  try
    FDebug.GetWatchGroups(L);
    for I := 0 to L.Count - 1 do
      if I <> FDebug.WatchGroup then
        NewActionItem(FWatchView.pmWatch16, NewAction(WatchGroupActions, UINoAccel(L[I]), L[I], I, WatchMoveExecute));
  finally
    L.Free;
  end;
end;

procedure TAppBuilder.WatchMoveExecute(Sender: TObject);
begin
  FDebug.MoveSelectedWatches(TAction(Sender).Tag);
end;

{ the Object Inspector's View (Delphi's ViewWhatClick): a check item per category of the
  properties shown, sorted, an action each (InspCategoryActions; the action's Category is the
  property category), before All - while one is hidden -, Toggle and None - while one is shown;
  Arrange's choice }
procedure TAppBuilder.InspViewMenu;
var
  L: TStringList;
  I: Integer;
  A: TAction;
  AnyShown, AnyHidden: Boolean;
begin
  while FInspector.pmInsp1.Items[0] <> FInspector.pmInspViewBar do
    FInspector.pmInsp1.Items[0].Free;
  ClearActions(InspCategoryActions);
  AnyShown := False;
  AnyHidden := False;
  L := TStringList.Create;
  try
    FInspector.Grid.ViewCategories(L);
    for I := 0 to L.Count - 1 do
    begin
      A := NewAction(InspCategoryActions, UINoAccel(L[I]),
        'Show or hide the properties of the category (Ctrl: only these, Ctrl+Shift: all others)', 0,
        InspCategoryExecute);
      A.Category := L[I];
      A.Checked := TPropertyCategory(L.Objects[I]).Visible;
      if A.Checked then
        AnyShown := True
      else
        AnyHidden := True;
      NewActionItem(FInspector.pmInsp1, A, I);
    end;
  finally
    L.Free;
  end;
  FInspector.aOIViewAll.Enabled := AnyHidden;
  FInspector.aOIViewNone.Enabled := AnyShown;
  FInspector.aOIArrangeCategory.Checked := FInspector.Grid.ByCategory;
  FInspector.aOIArrangeName.Checked := not FInspector.Grid.ByCategory;
end;

{ the Object Inspector's menu, Spelling: the fixes of the selected row's misspelled words (SdEditorPage.SpellingFixes,
  the code editor's), each word's in a submenu of its own when the value has several; hidden while it has none }
procedure TAppBuilder.InspSpellMenu;
var
  Item, Sub: TMenuItem;
  W: WideString;
  Issues: TSpellIssues;
  E: TCIError;
  I, K, First: Integer;
begin
  Item := FInspector.pmInspSpelling;
  Item.Clear;
  ClearActions(QuickFixActions);
  if FQuickFixes = nil then
    FQuickFixes := TList.Create;
  QuickFixClear;
  FQuickFixPage := nil;
  FInspSpellRow := FInspector.Grid.SelectedRow;
  Issues := nil;
  if FInspector.Grid.SpellValue(FInspSpellRow, W) then
    Issues := FInspector.Grid.SpellIssues(W);
  { the fixes work on the value as IDE text: the findings' places of UTF-16 made places of its bytes }
  FInspSpellValue := WideToIde(W);
  for I := 0 to High(Issues) do
  begin
    E.Start := Length(WideToIde(Copy(W, 1, Issues[I].Start)));
    E.Len := Length(WideToIde(Copy(W, Issues[I].Start + 1, Issues[I].Len)));
    E.Line := 1;
    E.Col := E.Start + 1;
    E.Msg := WideToIde(SpellIssueMsg(Issues[I]));
    First := FQuickFixes.Count;
    SpellingFixes(FInspSpellValue, E, GetACP, FQuickFixes);
    if Length(Issues) > 1 then
    begin
      Sub := TMenuItem.Create(Item);
      Sub.Caption := UINoAccel(WideToIde(Issues[I].Word));
      Item.Add(Sub);
    end
    else
      Sub := Item;
    for K := First to FQuickFixes.Count - 1 do
      NewActionItem(Sub, NewAction(QuickFixActions, UINoAccel(TQuickFix(FQuickFixes[K]).Caption), '', K, InspSpellExecute));
  end;
  Item.Visible := Issues <> nil;
  FInspector.pmInspSpellBar.Visible := Item.Visible;
end;

{ a fix of the Spelling menu: the word into the dictionary or ignored, or the value with the word changed (the
  in-place edit's way: an undo step of the designer) }
procedure TAppBuilder.InspSpellExecute(Sender: TObject);
var
  F: TQuickFix;
  Err: string;
begin
  if (FQuickFixes = nil) or (TAction(Sender).Tag < 0) or (TAction(Sender).Tag >= FQuickFixes.Count) then
    Exit;
  F := TQuickFix(FQuickFixes[TAction(Sender).Tag]);
  if F.Kind in [qfAddWord, qfIgnoreWord] then
    ApplyQuickFix(nil, F, Err)
  else if (F.Kind = qfText) and (FInspector.Grid.SelectedRow = FInspSpellRow) then
    FInspector.Grid.SetSpellValue(FInspSpellRow, IdeTextToWide(Copy(FInspSpellValue, 1, F.Start) + F.Text +
      Copy(FInspSpellValue, F.Start + F.Len + 1, MaxInt)));
end;

procedure TAppBuilder.InspCategoryExecute(Sender: TObject);
begin
  FInspector.Grid.ClickCategory(TAction(Sender).Category, KeyboardStateToShiftState);
end;

{ the Object Inspector's View | All, Toggle, None and Arrange | by Category, by Name }
procedure TAppBuilder.ActInspView(Sender: TObject);
begin
  if Sender = FInspector.aOIViewAll then
    FInspector.Grid.ShowCategories(pcvAll)
  else if Sender = FInspector.aOIViewToggle then
    FInspector.Grid.ShowCategories(pcvToggle)
  else if Sender = FInspector.aOIViewNone then
    FInspector.Grid.ShowCategories(pcvNone)
  else
    FInspector.Grid.ByCategory := Sender = FInspector.aOIArrangeCategory;
end;

{ File | Reopen and the drop-down of Open on the tool bar: one action per recent project and
  file (ReopenActions), then Clear Recent Items after a line, the same entries in both, kept where
  they are the same (SyncDataItems); a name outside the code page is drawn by D6 Studio, in Unicode
  (the VCL draws ANSI captions) }
procedure TAppBuilder.UpdateReopenMenu;
var
  L: TStringList;
  I, Files: Integer;
  Items: TDataItems;
begin
  FReopenStale := False;
  L := TStringList.Create;
  try
    GetRecent('RecentProjects', L);
    Files := L.Count;
    for I := 0 to L.Count - 1 do
      AddDataItem(Items, Format('&%d %s', [I, UINoAccel(L[I])]), L[I], 0, ReopenExecute);
    if L.Count > 0 then
      AddDataItem(Items, '-', '', 0, nil, False, False);
    GetRecent('RecentFiles', L);
    Inc(Files, L.Count);
    for I := 0 to L.Count - 1 do
      AddDataItem(Items, Format('&%s %s', [Chr(Ord('A') + I), UINoAccel(L[I])]), L[I], 0, ReopenExecute);
  finally
    L.Free;
  end;
  if Files > 0 then
  begin
    if Items[High(Items)].Caption <> '-' then
      AddDataItem(Items, '-', '', 0, nil, False, False);
    AddDataItem(Items, 'Clear Recent Items', '', 0, ClearRecentExecute);
  end;
  SyncDataItems([FileClosedFilesItem, ClosedFilesPopup.Items], 0, ReopenActions, Items);
  FileClosedFilesItem.Enabled := Files > 0;
end;

{ an entry whose file is gone or that the open could not read (FUnreadable: the open said why) leaves
  both lists; one not opened for another reason - the user cancelled closing the open project, a
  compile runs, an expert refused it - stays }
procedure TAppBuilder.ReopenExecute(Sender: TObject);
var
  F: string;
begin
  { a reference of its own: opening remakes the Reopen list, which frees this action and the
    Hint that held the name }
  F := TAction(Sender).Hint;
  FUnreadable := '';
  if OpenAny(F) or (FileExistsU(F) and not SameText(FUnreadable, F)) then
    Exit;
  RemoveRecent('RecentProjects', F);
  RemoveRecent('RecentFiles', F);
  UpdateReopenMenu;
end;

{ both lists emptied, after a question }
procedure TAppBuilder.ClearRecentExecute(Sender: TObject);
var
  None: TStringList;
begin
  if MessageBox(Handle, 'Clear the list of recent projects and files?', AppTitle,
    MB_YESNO or MB_ICONQUESTION or MB_DEFBUTTON2) <> IDYES then
    Exit;
  None := TStringList.Create;
  try
    SetRecent('RecentProjects', None);
    SetRecent('RecentFiles', None);
  finally
    None.Free;
  end;
  UpdateReopenMenu;
end;

{ --- the main menu ---------------------------------------------------------------------------

  The form's TMainMenu MainMenu, drawn by the VCL with the icons of Icons (the IDE uses only
  TMainMenu, TToolBar and TPopupMenu; it was Delphi's TActionMainMenuBar).
  Window (the open files) and Tools (the programs of Configure Tools) are made again from their
  data when they open; File's Reopen list is kept up to date (UpdateReopenMenu). }
procedure TAppBuilder.WMInitMenuPopup(var Message: TWMInitMenuPopup);
var
  Item: TMenuItem;
begin
  if Message.SystemMenu then
  begin
    inherited;
    Exit;
  end;
  Item := Menu.FindItem(Message.MenuPopup, fkHandle);
  if Item <> nil then
    FillDataMenu(Item);
  { a submenu filled when its menu opened is not clicked again: its OnClick would make its items
    anew while Windows opens it - and the VCL then makes its parent menu anew too, which takes the
    item being opened away (the submenu does not open) }
  if (Item = nil) or (FFilledMenus = nil) or (FFilledMenus.IndexOf(Item) < 0) then
    inherited;
  if Item <> nil then
    FillSubmenus(Item);
end;

{ the items of a main menu that come from data, made as it opens (Windows', Tools', the build configurations', the Android
  devices'): when Windows opens it, and when the test channel goes through it }
procedure TAppBuilder.FillDataMenu(Item: TMenuItem);
begin
  if Item = WindowsMenu then
    UpdatePageItems(WindowsMenu, False)
  else if Item = ToolsMenu then
    UpdateToolsMenu
  else if Item = ProjectMenu then
    UpdateBuildConfigItems(miBuildConfigs, FProject)
  else if Item = miRunAndroidDevice then
    UpdateDeviceItems;
end;

{ The submenus of a menu that opens whose items their OnClick makes - an expert's, as GExperts'
  File | GExperts Favorites (D6 Studio's own commands are actions): clicked now, while their
  parent's items may still change, and not again while the menus stay open (WMInitMenuPopup).
  Delphi's VCL clicks a submenu's item when the submenu opens, and a submenu that is filled then
  first loses its items and gets new ones: its parent menu is made again under the submenu. }
procedure TAppBuilder.FillSubmenus(Item: TMenuItem);
var
  I: Integer;
  Sub: TMenuItem;
begin
  I := 0;
  while I < Item.Count do
  begin
    Sub := Item[I];
    if (Sub.Count > 0) and Sub.Visible and Sub.Enabled and Assigned(Sub.OnClick) and (Sub.Action = nil) then
    begin
      if FFilledMenus = nil then
        FFilledMenus := TList.Create;
      if FFilledMenus.IndexOf(Sub) < 0 then
      begin
        try
          Sub.Click;
        except
          on E: Exception do
            LogException(E, 'menu', ErrorLogFile);
        end;
        { the click may have made the menu's items anew: the item is looked for again }
        if (I < Item.Count) and (Item[I] = Sub) then
        begin
          FFilledMenus.Add(Sub);
          Sub.FreeNotification(Self);
        end;
      end;
    end;
    Inc(I);
  end;
end;

{ the menus closed: the next time a submenu opens it is filled again }
procedure TAppBuilder.WMExitMenuLoop(var Message: TMessage);
begin
  if FFilledMenus <> nil then
    FFilledMenus.Clear;
  inherited;
end;

{ a filled submenu's item that an expert frees (its menu made anew) leaves the list }
procedure TAppBuilder.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FFilledMenus <> nil) then
    FFilledMenus.Remove(AComponent);
end;

{ Windows asks before it ends the session (WM_QUERYENDSESSION -> CloseQuery: the project and the
  files close, FClosing is set); when another program refuses, the session goes on and the IDE
  must work again - without what CloseQuery closed }
procedure TAppBuilder.WMEndSession(var Message: TWMEndSession);
begin
  if not Message.EndSession then
    FClosing := False;
  inherited;
end;

{ Minimizing the IDE minimizes the application's window, and Windows hides only the windows that
  window owns: this one. The windows this one owns - the floating dock groups, Borland's
  design-time windows, the Customize dialog - would stay on the screen, so they are hidden with
  it and shown again with it. ShowOwnedPopups(True) shows only those that ShowOwnedPopups(False)
  hid. }
procedure TAppBuilder.WMShowWindow(var Message: TWMShowWindow);
begin
  inherited;
  case Message.Status of
    SW_PARENTCLOSING:
      ShowOwnedPopups(Handle, False);
    SW_PARENTOPENING:
      ShowOwnedPopups(Handle, True);
  end;
end;

{ the open pages - files and resources -, one entry each, the active one checked: the Tabs menu
  (after Next Tab, Previous Tab and their line; then a line and the windows outside the main
  window - the floating dock groups, a group by the view it shows, and the packages' design-time
  windows that are shown -, "(no windows)" when there is none) and the Open Tabs menu of the file tabs
  (Delphi 6's Pages; in alphabetical order with Editor Options | Sort pages menu, as Delphi 6 sorts it).
  One action list for both: only one of them is open at a time - the other one's entries go. The
  entries of the menu that opens are kept where they are the same (SyncDataItems) }
procedure TAppBuilder.UpdatePageItems(Menu: TMenuItem; Sorted: Boolean);
var
  I, K, Base, Floats: Integer;
  L: TStringList;
  Doc: TWinControl;
  Hint: string;
  P: TSdDockPanel;
  F: TCustomForm;
  Items: TDataItems;
begin
  { the other menu's entries go: an entry left there would lose its action to this menu's }
  if Menu = WindowsMenu then
    ClearDataItems(pmTabPages, WindowActions)
  else
    ClearDataItems(WindowsMenu, WindowActions);
  { the Tabs menu's entries come after its line; the other menus are the entries alone }
  if Menu = WindowsMenu then
    Base := Menu.IndexOf(miTabsLine) + 1
  else
    Base := 0;
  L := TStringList.Create;
  try
    for I := 0 to FDocs.Count - 1 do
      L.AddObject(UINoAccel(DocTitle(TWinControl(FDocs[I]))), TObject(I));
    if Sorted then
      L.Sort;
    for I := 0 to L.Count - 1 do
    begin
      K := Integer(L.Objects[I]);
      Doc := TWinControl(FDocs[K]);
      if Doc is TEditorPage then
        Hint := TEditorPage(Doc).FileName
      else
        Hint := TSdResPage(Doc).Title + ' - ' + TSdResPage(Doc).ResFile;
      AddDataItem(Items, L[I], Hint, K, WindowExecute, Doc = ActiveDoc);
    end;
  finally
    L.Free;
  end;
  if Menu = WindowsMenu then
  begin
    if FDocs.Count > 0 then
      AddDataItem(Items, '-', '', 0, nil, False, False);
    Floats := Length(Items);
    for I := 0 to FDock.PanelCount - 1 do
    begin
      P := FDock.Panels[I];
      if P.Visible and (P.Group <> nil) and P.Group.Floating and (P.Group.Active = P) then
        AddDataItem(Items, UINoAccel(P.Title), UINoAccel(P.Title), Integer(P), FloatWindowExecute);
    end;
    for I := 0 to FDesignWindows.Count - 1 do
    begin
      F := FDesignWindows.Form(I);
      if F.Visible then
        AddDataItem(Items, UINoAccel(F.Caption), UINoAccel(F.Caption), Integer(F), FloatWindowExecute);
    end;
    if Length(Items) = Floats then
      AddDataItem(Items, '(no windows)', '', 0, nil, False, False);
  end;
  SyncDataItems([Menu], Base, WindowActions, Items);
end;

procedure TAppBuilder.UpdateDeviceItems;
var
  Items: TDataItems;
  Chosen: string;
  I: Integer;
begin
  if FDevices = nil then FDevices := TStringList.Create;
  AdbDevices(AdbExe, FDevices);
  Chosen := Settings.ReadString('Android', 'Device', '');
  aRunDeviceAuto.Checked := Chosen = '';
  for I := 0 to FDevices.Count - 1 do
    AddDataItem(Items, UINoAccel(FDevices.Values[FDevices.Names[I]] + ' (' + FDevices.Names[I] + ')'), FDevices.Names[I], I,
      ActRunDevice, SameText(Chosen, FDevices.Names[I]));
  { a device chosen before that is not attached now: still the one a Run goes to }
  if (Chosen <> '') and (FDevices.IndexOfName(Chosen) < 0) then
    AddDataItem(Items, UINoAccel(Chosen + ' (not attached)'), Chosen, -1, nil, True, False);
  if Length(Items) = 0 then
    AddDataItem(Items, '(no devices attached)', '', 0, nil, False, False);
  SyncDataItems([miRunAndroidDevice], miRunAndroidDevice.IndexOf(miRunDeviceSep) + 1, DeviceActions, Items);
end;

{ Run | Android Device's Automatic (the one device attached) or a device: the one every Run goes to from now on - its
  Logcat too }
procedure TAppBuilder.ActRunDevice(Sender: TObject);
begin
  if Sender = aRunDeviceAuto then Settings.WriteString('Android', 'Device', '')
  else if (FDevices <> nil) and (TAction(Sender).Tag >= 0) and (TAction(Sender).Tag < FDevices.Count) then
    Settings.WriteString('Android', 'Device', FDevices.Names[TAction(Sender).Tag]);
  FLogcatView.Start(True);
end;

{ Debugger Options | Map TD32 keystrokes on run: while a program is debugged, Turbo Debugger's
  keys as well - F2 toggles a breakpoint, Alt+F2 adds one, Ctrl+F4 evaluates, Ctrl+F7 adds a
  watch, Alt+F8 runs until return (the keys both have, F4 F7 F8 F9 Ctrl+F2, are the same) }
procedure TAppBuilder.FormShortCut(var Msg: TWMKey; var Handled: Boolean);
var
  A: TAction;
  R: TSdResPage;
begin
  { a resource page's editor has its own keys (Visual Studio's image editor's ...) while the
    keyboard is in it, before the menus' and the actions' (SdResPage) }
  R := ActiveResPage;
  if (R <> nil) and R.HasFocus and R.IsShortCut(Msg) then
  begin
    Handled := True;
    Exit;
  end;
  if not(DebuggerOptions.TD32Keys and FDebug.Active) then
    Exit;
  case ShortCut(Msg.CharCode, KeyDataToShiftState(Msg.KeyData)) of
    VK_F2:
      A := aToggleBreak;
    VK_F2 or scAlt:
      A := RunAddSourceBreakpointCommand;
    VK_F4 or scCtrl:
      A := RunEvalModCommand;
    VK_F7 or scCtrl:
      A := RunAddWatchCommand;
    VK_F8 or scAlt:
      A := RunUntilReturnCommand;
  else
    Exit;
  end;
  RunEnabled(A);
  Handled := True;
end;

{ a source line for the CPU view's disassembly (IDE text, as its list shows it): from the open
  page, else from the file as the editor would open it - its lines kept while the file stays as
  it was (its stamp), and while it is not open (its encoding may change in a page) }
function TAppBuilder.SourceLineText(const FileName: string; Line: Integer): string;
var
  P: TEditorPage;
  E: TSdEncoding;
  Stamp: TSdFileStamp;
begin
  Result := '';
  P := FindPage(FileName);
  if P <> nil then
  begin
    if SameText(FSourceCacheName, FileName) then
      FSourceCacheName := '';
    Result := EditorToAnsi(P.Editor.GetLineText(Line - 1), P.Encoding);
    Exit;
  end;
  if FSourceCache = nil then
    FSourceCache := TStringList.Create;
  Stamp := FileStampU(FileName);
  if not SameText(FSourceCacheName, FileName) or not SameFileStamp(Stamp, FSourceCacheStamp) then
  begin
    FSourceCache.Clear;
    FSourceCacheName := FileName;
    FSourceCacheStamp := Stamp;
    if Stamp.Exists then
      try
        FSourceCache.Text := EditorToAnsi(ReadSourceFile(FileName, E), E);
      except
      end;
  end;
  if (Line >= 1) and (Line <= FSourceCache.Count) then
    Result := FSourceCache[Line - 1];
end;

{ Goto Address (the CPU view's Ctrl+G, the editor's Debug menu): an address in hexadecimal or
  an expression of the program (a pointer) - the disassembly, or the dump when it has the focus }
{ the expression at the caret for the debugger's commands: the selection, else the word there }
function TAppBuilder.CursorExpression(P: TEditorPage): string;
begin
  Result := '';
  if (P = nil) or not P.CodeView then
    Exit;
  { the debugger's dialogs take text of the system code page: the selection converted from the
    file's encoding (DesignatorAtCaret is ANSI already) }
  if P.Editor.SelEnd > P.Editor.SelStart then
    Result := EditorToAnsi(P.Editor.SelText, P.Editor.Encoding)
  else
    Result := P.DesignatorAtCaret;
end;

{ Run | Inspect, and the Debug Inspector's own Inspect / Descend / New Expression / Type Cast:
  Expr in the inspector, which is shown. Delphi opens a window for each Inspect; the view keeps
  the expressions inspected before in its list instead. }
procedure TAppBuilder.InspectExpression(const Expr: string);
begin
  if not FDebug.Paused then
    Exit;
  FDebug.MachineViewFresh(FDebugInsp); // Inspect fills it: no catching up when it is shown
  ShowDockPanel(FMachinePanels[4]);
  FDebugInsp.Inspect(FDebug.Debugger, Expr);
end;

procedure TAppBuilder.DebugInspDescend(Sender: TObject);
begin
  if FDebugInsp.SelectedExpr <> '' then
    InspectExpression(FDebugInsp.SelectedExpr);
end;

{ a double click (and Enter, where a view has it) on a view whose local menu has the command:
  the command's action, so that both take the same path and the action's state (made current
  first: the click may have changed the selection since the last idle) }
procedure TAppBuilder.ViewDblClick(Sender: TObject);
begin
  UpdateActionStates;
  if Sender = CallStackList then
    aStackViewSource.Execute
  else if Sender = WatchTree then
  begin
    if WatchTree.Selected = nil then
      FWatchView.aWatchNew.Execute;
  end
  else if Sender = FCompBar then
    FCompBar.aCompAdd.Execute
  else if Sender = FBrowser then
    FBrowser.aBrGoto.Execute
  else if Sender = FDebugInsp then
    FDebugInsp.aDiDescend.Execute;
end;

{ View | Additional Message Info and the commands of its view: Delphi's Message Hints }
procedure TAppBuilder.ActMsgHints(Sender: TObject);
begin
  if Sender = ViewAddlMsgInfoCommand then
    ViewDockPanel(FMsgHintsPanel)
  else if Sender = aMhClear then
    FMsgHints.ShowMessages(nil)
  else if Sender = aMhCopy then
    Clipboard.AsText := FMsgHints.SelectedText
  else if Sender = aMhCopyAll then
    Clipboard.AsText := FMsgHints.AllText
  else if Sender = aMhEdit then
    { the explanations are D6 Studio's own copy of Delphi's file from now on (read again at
      the next compile when it has changed) }
    OpenFile(EditableMsgInfoFile, True);
end;

{ View | Browser and the Browser's menu }
procedure TAppBuilder.ActBrowser(Sender: TObject);
begin
  if Sender = ViewBrowserCommand then
    ViewDockPanel(FBrowserPanel)
  else if Sender = FBrowser.aBrGoto then
    FBrowser.GotoSelected
  else if Sender = FBrowser.aBrBrowse then
    FBrowser.BrowseSelected
  else if Sender = FBrowser.aBrBack then
    FBrowser.Back
  else if Sender = FBrowser.aBrRefresh then
    RebuildBrowser
  else if Sender = FBrowser.aBrDetails then
    FBrowser.Details := not FBrowser.Details
  else if Sender = FBrowser.aBrProperties then
    ShowOptions(osEnvironment, EnvOptionsExplorerPage);
end;

{ what the Browser browses: the active project's file and its units }
{ a project's source and the files of its units, into Files once each (Find in Files, the To-Do
  List, the Browser, Refactor); ThereOnly: only those on the disk or open. Seen: the files in Files, which a
  caller that adds several projects keeps (nil: made from Files here) }
procedure TAppBuilder.AddProjectFiles(P: TSdProject; Files: TStrings; ThereOnly: Boolean; Seen: TTextMap);
var
  I: Integer;
  Own: TTextMap;

  procedure Add(const F: string);
  begin
    if (F <> '') and not Seen.Has(F) and (not ThereOnly or FileExistsU(F) or (FindPage(F) <> nil)) then
    begin
      Seen.Add(F);
      Files.Add(F);
    end;
  end;

begin
  if P = nil then
    Exit;
  Own := nil;
  if Seen = nil then
  begin
    Own := TTextMap.Create(Files.Count + P.UnitCount);
    for I := 0 to Files.Count - 1 do
      Own.Add(Files[I]);
    Seen := Own;
  end;
  try
    Add(P.FileName);
    for I := 0 to P.UnitCount - 1 do
      Add(P.Units[I].FileName);
  finally
    Own.Free;
  end;
end;

procedure TAppBuilder.BrowserFiles(Sender: TObject; Files: TStrings);
begin
  AddProjectFiles(FProject, Files, True);
end;

{ --- Refactor (SdRefactorTools): the commands (ActRefactor) and the form text the other parts read --- }

function TAppBuilder.FormTextOf(const Pas: string; out Dfm, DfmFile: string): Boolean;
begin
  Result := FRefs.FormTextOf(Pas, Dfm, DfmFile);
end;

procedure TAppBuilder.ActRefactor(Sender: TObject);
var
  P: TEditorPage;
  R: TRefactoring;
  OK, InMethod, InImpl: Boolean;
  Err, Src, FN, Name, TypeName, Lit, Cls: string;
  Caret, A, B, I: Integer;
  Units, Shown: TStringList;
  D: TRefDlgData;
begin
  P := ActivePage;
  if (P = nil) or not P.CodeView or P.Editor.ReadOnly then
    Exit;
  { the code view's Refactor button: its menu under it }
  if Sender = aRefMenu then
  begin
    UIDropButtonMenu(tbRefactor);
    Exit;
  end;
  if Sender = aRefSyncEdit then
  begin
    if P.Editor.SyncEditing then
      P.Editor.SyncEditEnd
    else if not P.Editor.SyncEditStart(P.IsPascal) then
      MessageBox(Handle, 'The selection has no name that occurs more than once.', 'Sync Edit', MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  if not P.IsPascal then
    Exit;
  FN := P.FileName;
  Src := P.GetSource;
  Caret := P.Editor.CaretPos;
  A := P.Editor.SelStart;
  B := P.Editor.SelEnd;
  Err := '';
  OK := False;
  R := nil;
  Screen.Cursor := crHourGlass;
  FRefs.RefBegin;
  try
    R := FRefs.RefNew(FN, Src);
    if Sender = aRefRename then
    begin
      Screen.Cursor := crDefault;
      OK := FRefs.RefRename(R, P, Err);
    end
    else if (Sender = aRefDeclareVar) or (Sender = aRefDeclareField) then
    begin
      OK := DeclareTarget(FCodeInsight, FN, Src, Caret, Name, TypeName, InMethod, Err);
      if OK and (Sender = aRefDeclareField) and not InMethod then
      begin
        OK := False;
        Err := 'Declare Field works on a name in a method of a class';
      end;
      Screen.Cursor := crDefault;
      if OK then
      begin
        if Sender = aRefDeclareVar then
          D := RefDlgData('Declare Variable', [rrName, rrType])
        else
          D := RefDlgData('Declare Field', [rrName, rrType, rrAccess]);
        D.Name := Name;
        D.TypeName := TypeName;
        OK := TRefactorDlg.Execute(Self, D);
        if OK then
          if Sender = aRefDeclareVar then
            OK := PlanDeclareVariable(R, FCodeInsight, FN, Src, Caret, D.Name, D.TypeName, Err)
          else
            OK := PlanDeclareField(R, FCodeInsight, FN, Src, Caret, D.Name, D.TypeName, D.Access, Err);
      end;
    end
    else if Sender = aRefFindUnit then
    begin
      Units := TStringList.Create;
      Shown := TStringList.Create;
      try
        OK := FindUnitTarget(FCodeInsight, FN, Src, Caret, Name, Units, InImpl, Err);
        Screen.Cursor := crDefault;
        if OK then
        begin
          for I := 0 to Units.Count - 1 do
            Shown.Add(Units.Names[I] + '  (' + Copy(Units[I], Pos('=', Units[I]) + 1, MaxInt) + ')');
          I := 0;
          OK := ListDialog(Self, Format('Find Unit - %s', [Name]), Shown, I) and (I >= 0) and
            PlanAddUses(R, FCodeInsight, FN, Src, Units.Names[I], InImpl, Err);
        end;
      finally
        Shown.Free;
        Units.Free;
      end;
    end
    else if Sender = aRefExtractMethod then
    begin
      OK := ExtractTarget(FCodeInsight, FN, Src, A, B, Cls, Err);
      Screen.Cursor := crDefault;
      if OK then
      begin
        D := RefDlgData('Extract Method', [rrName]);
        if Cls <> '' then
          Include(D.Rows, rrAccess);
        D.Name := 'NewMethod';
        OK := TRefactorDlg.Execute(Self, D);
        if OK then
        begin
          Screen.Cursor := crHourGlass;
          OK := PlanExtractMethod(R, FCodeInsight, FN, Src, A, B, D.Name, D.Access, Err);
        end;
      end;
    end
    else if Sender = aRefIntroduceVar then
    begin
      OK := IntroduceTarget(FCodeInsight, FN, Src, A, B, Lit, TypeName, Name, Err);
      Screen.Cursor := crDefault;
      if OK then
      begin
        D := RefDlgData('Introduce Variable', [rrName, rrType, rrValue, rrCheck]);
        D.Name := Name;
        D.TypeName := TypeName;
        D.ValueCaption := 'Expression:';
        D.Value := Lit;
        OK := TRefactorDlg.Execute(Self, D) and
          PlanIntroduceVariable(R, FCodeInsight, FN, Src, A, B, D.Name, D.TypeName, D.Checked, Err);
      end;
    end
    else if Sender = aRefInlineVar then
      OK := PlanInlineVariable(R, FCodeInsight, FN, Src, Caret, Err)
    else if Sender = aRefChangeParams then
    begin
      Screen.Cursor := crDefault;
      OK := FRefs.RefChangeParams(R, P, Err);
    end
    else if Sender = aRefExtractResString then
    begin
      OK := ResStringTarget(FCodeInsight, FN, Src, Caret, Lit, Name, Err);
      Screen.Cursor := crDefault;
      if OK then
      begin
        D := RefDlgData('Extract Resource String', [rrName, rrValue]);
        D.Name := Name;
        D.ValueCaption := 'String:';
        D.Value := Lit;
        OK := TRefactorDlg.Execute(Self, D) and PlanExtractResString(R, FCodeInsight, FN, Src, Caret, D.Name, Err);
      end;
    end
    else if Sender = aRefImplementMethods then
      OK := FRefs.RefImplementMethods(R, P, Err)
    else if Sender = aRefEncapsulateField then
      OK := FRefs.RefEncapsulateField(R, P, Err)
    else if Sender = aRefExtractConst then
      OK := FRefs.RefExtractConst(R, P, Err)
    else if Sender = aRefCompleteCase then
      OK := PlanCompleteCase(R, FCodeInsight, FN, Src, Caret, Err)
    else if Sender = aRefConvertFormat then
      OK := PlanConvertToFormat(R, FCodeInsight, FN, Src, A, B, Err)
    else if Sender = aRefRemoveWith then
      OK := PlanRemoveWith(R, FCodeInsight, FN, Src, Caret, Err)
    else if Sender = aRefCleanUses then
      OK := FRefs.RefCleanUses(R, P, Err)
    else if Sender = aRefSafeDelete then
      OK := FRefs.RefSafeDelete(R, P, Err)
    else if Sender = aRefConstParams then
      OK := FRefs.RefConstParams(R, P, Err)
    else if Sender = aRefRenameUnit then
      OK := FRefs.RefRenameUnit(R, P, Err)
    else if Sender = aRefMoveToUnit then
      OK := FRefs.RefMoveToUnit(R, P, Err)
    else if (Sender = aRefPullUp) or (Sender = aRefPushDown) then
      OK := FRefs.RefMoveMembers(R, P, Sender = aRefPullUp, Err);
    if OK then
    begin
      Screen.Cursor := crHourGlass;
      FRefs.RefFinishAndShow(R, Err);
    end;
  finally
    Screen.Cursor := crDefault;
    FRefs.RefEnd;
    R.Free;
  end;
  if Err <> '' then
    MessageBox(Handle, PChar(Err), 'Refactor', MB_OK or MB_ICONINFORMATION);
end;

{ the changes made: the texts must still be those the refactoring read; an open file's changes in its
  editor as one undo step, a closed file's written (History keeps the text before), a form's through
  its designer (a component's or a handler's name, a class), else its page or its file }
{ Edit | Quick Fix (Alt+Enter): the fixes of the error at the caret, as a menu under it }
procedure TAppBuilder.ActQuickFix(Sender: TObject);
var
  P: TEditorPage;
  E: TCIError;
begin
  P := ActivePage;
  if (P = nil) or not P.CodeView or not P.ErrorAtCaret(E) then
    Exit;
  ShowQuickFixMenu(P, P.Editor.ScreenPointBelow(E.Start));
end;

{ a Quick Fix submenu (the code editor's, the Error List's): shown with the fixes of error E of page P while
  that may have some; P nil: hidden }
procedure TAppBuilder.QuickFixSubmenu(Item: TMenuItem; P: TEditorPage; const E: TCIError; GoToError: Boolean);
begin
  Item.Visible := (P <> nil) and P.ProblemCurrent(E) and ProblemHasFixes(E);
  if Item.Visible then
    QuickFixFill(Item, P, E, GoToError);
end;

{ the fixes of the error at P's caret as QuickFixPopup at ScreenPt (Alt+Enter, the light bulb) }
procedure TAppBuilder.ShowQuickFixMenu(P: TEditorPage; const ScreenPt: TPoint);
var
  E: TCIError;
begin
  if not P.ErrorAtCaret(E) then
    Exit;
  QuickFixFill(QuickFixPopup.Items, P, E, False);
  QuickFixPopup.Popup(ScreenPt.X, ScreenPt.Y);
end;

procedure TAppBuilder.QuickFixClear;
var
  I: Integer;
begin
  if FQuickFixes = nil then
    Exit;
  for I := 0 to FQuickFixes.Count - 1 do
    TObject(FQuickFixes[I]).Free;
  FQuickFixes.Clear;
end;

{ Menu's items: the fixes of error E of page P (SdQuickFix), an action each (QuickFixActions); none: an
  item that says so. GoToError: the caret goes to the error before a fix is made (the Error List's menu) }
procedure TAppBuilder.QuickFixFill(Menu: TMenuItem; P: TEditorPage; const E: TCIError; GoToError: Boolean);
var
  I: Integer;
  Units: TStringList;
begin
  Menu.Clear;
  ClearActions(QuickFixActions);
  if FQuickFixes = nil then
    FQuickFixes := TList.Create;
  QuickFixClear;
  FQuickFixPage := P;
  FQuickFixError := E;
  FQuickFixGo := GoToError;
  if not P.Editor.ReadOnly and P.ProblemCurrent(E) then
  begin
    Screen.Cursor := crHourGlass;
    Units := TStringList.Create;
    try
      if IsSpellMsg(E.Msg) then
        SpellingFixes(P.GetSource, E, EditorCodePage(P.Encoding), FQuickFixes)
      else if P.IsPascal then
      begin
        P.UnusedUnitNames(Units); // Remove all unused units
        QuickFixes(FCodeInsight, P.FileName, P.GetSource, E, FQuickFixes, Units);
      end;
    finally
      Units.Free;
      Screen.Cursor := crDefault;
    end;
  end;
  for I := 0 to FQuickFixes.Count - 1 do
    NewActionItem(Menu, NewAction(QuickFixActions, UINoAccel(TQuickFix(FQuickFixes[I]).Caption), '', I, QuickFixExecute));
  if FQuickFixes.Count = 0 then
    NewNoteItem(Menu, QuickFixActions, 'No quick fix for this error', QuickFixExecute);
end;

{ a fix of the menu made at once in its page, one undo step - as a refactoring's changes are made, without
  the Refactorings view's preview }
procedure TAppBuilder.QuickFixExecute(Sender: TObject);
var
  P: TEditorPage;
  Err: string;
  I: Integer;
begin
  I := TAction(Sender).Tag;
  P := FQuickFixPage;
  if (FQuickFixes = nil) or (I < 0) or (I >= FQuickFixes.Count) or (P = nil) or (FindPage(P.FileName) <> P) or
    not P.ProblemCurrent(FQuickFixError) then
    Exit;
  if FQuickFixGo then
  begin
    NavMark;
    ShowPageLine(P, FQuickFixError.Line, FQuickFixError.Col);
  end;
  if not ApplyQuickFix(P, TQuickFix(FQuickFixes[I]), Err) then
    MessageBox(Handle, PChar(Err), 'Quick Fix', MB_OK or MB_ICONINFORMATION);
end;

function TAppBuilder.ApplyQuickFix(P: TEditorPage; F: TQuickFix; out Err: string): Boolean;
var
  R: TRefactoring;
begin
  { a misspelled word into the dictionary (kept with Editor Options), or ignored until D6 Studio closes: every
    text checked again }
  if F.Kind in [qfAddWord, qfIgnoreWord] then
  begin
    if F.Kind = qfAddWord then
      EditorOptions.SpellWords := SpellWordsWith(EditorOptions.SpellWords, IdeTextToWide(F.Text))
    else
      SpellIgnore(IdeTextToWide(F.Text));
    SpellOptionsChanged;
    Result := True;
    Exit;
  end;
  R := TRefactoring.Create(FRefs.RefGetSource);
  try
    Result := PlanQuickFix(R, FCodeInsight, P.FileName, P.GetSource, F, EnvOptions.ExFinishProperties, Err);
    if Result then
      FRefs.RefEditPage(P, R, P.FileName);
  finally
    R.Free;
  end;
end;

procedure TAppBuilder.SweepUnitIndex(const FromFile: string);
begin
  TrimCIStates;
  if not EditorOptions.CompleteAllUnits or (FromFile = '') then
    Exit;
  FUnitIndex.Sweep(FromFile);
  UnitIndexTimer.Enabled := FUnitIndex.Busy;
end;

{ a step of the index's pass - a budget that leaves the keyboard and the painting their turn }
procedure TAppBuilder.UnitIndexTimerTick(Sender: TObject);
begin
  if FUnitIndex.Step(30) then
    UnitIndexTimer.Enabled := False;
end;

{ code insight's, Code Lens's and the units' index's stamp of a file - its page's text version while it is open (the
  page by its serial number: a page made where a closed one was is another), else the file's age }
function TAppBuilder.LensStamp(const FileName: string): string;
var
  P: TEditorPage;
begin
  P := FindPage(FileName);
  if P <> nil then
    Result := 'P' + IntToStr(P.Serial) + '.' + IntToStr(P.TextVersion)
  else
    Result := 'F' + IntToStr(FileAgeU(FileName));
end;

{ the places of a lens (TCIPlace; the menu takes them) at ScreenPt; a routine's lens (Routine: the offset of its name
  in FileName; -1 none) first Call Hierarchy }
procedure TAppBuilder.ShowLensPlaces(Places: TList; const ScreenPt: TPoint; const FileName: string; Routine: Integer);
begin
  FLensFile := FileName;
  FLensRoutine := Routine;
  if Routine >= 0 then
    ShowPlaceMenu(Places, ScreenPt, aCallHierarchy, LensHierarchyExecute, nil, 'No references')
  else
    ShowPlaceMenu(Places, ScreenPt, nil, nil, nil, 'No references');
end;

{ Places (TCIPlace; the menu takes them) as LensPopup at ScreenPt, a choice going there: an action each
  (LensActions) - Captions[I] with the icon index its object holds, else "File(line): text" with the go-to-line
  icon -, at most MaxLensItems; first a copy of Lead running LeadExecute (nil: none); Empty: the note when there are
  no places }
procedure TAppBuilder.ShowPlaceMenu(Places: TList; const ScreenPt: TPoint; Lead: TAction; LeadExecute: TNotifyEvent;
  Captions: TStrings; const Empty: string);
const
  MaxLensItems = 40;
var
  I: Integer;
  P: TCIPlace;
  S: string;
  A: TAction;
begin
  LensPopup.Items.Clear;
  ClearActions(LensActions);
  FreeObjects(FLensPlaces);
  FLensPlaces.Clear;
  for I := 0 to Places.Count - 1 do
    FLensPlaces.Add(Places[I]);
  Places.Clear;
  if Lead <> nil then
  begin
    A := NewAction(LensActions, Lead.Caption, Lead.Hint, 0, LeadExecute);
    A.ImageIndex := Lead.ImageIndex;
    NewActionItem(LensPopup.Items, A);
    LensPopup.Items.Add(Menus.NewLine);
  end;
  for I := 0 to FLensPlaces.Count - 1 do
  begin
    if I = MaxLensItems then
      Break;
    P := TCIPlace(FLensPlaces[I]);
    if (Captions <> nil) and (I < Captions.Count) then
    begin
      A := NewAction(LensActions, UINoAccel(Captions[I]), P.FileName, I, LensPlaceExecute);
      A.ImageIndex := Integer(Captions.Objects[I]);
    end
    else
    begin
      S := Trim(StringReplace(P.LineText, #9, ' ', [rfReplaceAll]));
      if Length(S) > 80 then
        S := Copy(S, 1, 77) + '...';
      A := NewAction(LensActions, UINoAccel(Format('%s(%d): %s', [ExtractFileName(P.FileName), P.Line, S])), P.FileName,
        I, LensPlaceExecute);
      A.ImageIndex := IconIndex(iiGotoLine); // a place, as the Browser's References show one
    end;
    NewActionItem(LensPopup.Items, A);
  end;
  if FLensPlaces.Count > MaxLensItems then
    NewNoteItem(LensPopup.Items, LensActions, Format('%d more', [FLensPlaces.Count - MaxLensItems]), LensPlaceExecute)
  else if (FLensPlaces.Count = 0) and (Empty <> '') then
    NewNoteItem(LensPopup.Items, LensActions, Empty, LensPlaceExecute);
  LensPopup.Popup(ScreenPt.X, ScreenPt.Y);
end;

{ the override markers' model: the project group's units (FRefs.RefactorFiles) and FileName, made again when the
  declarations of a text (not the statements of a routine within their lines: PagesDeclGen) or the files changed
  since }
function TAppBuilder.TypeModel(const FileName: string): TCIBrowseModel;
var
  Files: TStringList;
  Key: string;
begin
  Result := nil;
  if FCodeInsight = nil then
    Exit;
  Files := TStringList.Create;
  try
    FRefs.RefactorFiles(Files);
    if (FileName <> '') and (Files.IndexOf(FileName) < 0) then
      Files.Add(FileName);
    Key := Files.Text;
    if (FTypeModel = nil) or (FTypeModelGen <> PagesDeclGen) or (FTypeModelFiles <> Key) then
    begin
      FreeAndNil(FTypeModel);
      FTypeModel := FCodeInsight.Browse(Files, False);
      FTypeModelGen := PagesDeclGen;
      FTypeModelFiles := Key;
    end;
    Result := FTypeModel;
  finally
    Files.Free;
  end;
end;

{ the project FileName is the file of or a unit of: the active one, else one of the group's or of the packages beside
  it; the active one when it is in none }
function TAppBuilder.ProjectOfFile(const FileName: string): TSdProject;
var
  I: Integer;

  function Owns(P: TSdProject): Boolean;
  begin
    Result := (P <> nil) and (SameText(P.FileName, FileName) or (P.FindUnit(FileName) <> nil));
  end;

begin
  Result := FProject;
  if Owns(FProject) or (FGroup = nil) then
    Exit;
  for I := 0 to FGroup.AllCount - 1 do
    if Owns(FGroup.AllProject(I)) then
    begin
      Result := FGroup.AllProject(I);
      Exit;
    end;
end;

{ the Diagram tab's Units mode: the uses graph of FileName's project (ProjectOfFile) - its file, its units and every
  unit they reach, those in the project's folder or along its search path followed, the others ends (Delphi's) -,
  made again when the project's files changed; after an edit only the files of the pages open now and of those open
  at the last look (closed without saving: back as the disk has them) are read again, when their text changed.
  FileName's node in Focus (a file outside the project is taken in with what it reaches) }
function TAppBuilder.UnitGraph(const FileName: string; out Focus: TUnitNode): TUnitGraph;
var
  P: TSdProject;
  Dirs: TStringList;
  Roots, Reached: TList;
  Key, Name: string;
  I: Integer;
  Changed: Boolean;

  { what Node reaches, its uses found, and the circular references among all the graph has }
  procedure ReachFrom(Node: TUnitNode);
  begin
    Roots.Clear;
    if Node <> nil then
      Roots.Add(Node);
    FUnitGraph.Reach(Roots, nil, nil, Reached);
    FUnitGraph.FindCycles;
  end;

begin
  Result := nil;
  Focus := nil;
  if FCodeInsight = nil then
    Exit;
  P := ProjectOfFile(FileName);
  Dirs := TStringList.Create;
  Roots := TList.Create;
  Reached := TList.Create;
  try
    Key := '';
    if P <> nil then
    begin
      Dirs.Add(P.Dir);
      AddPathList(Dirs, P.SearchPathList, P.Dir);
      for I := 0 to Dirs.Count - 1 do
        Dirs[I] := IncludeTrailingPathDelimiter(ExpandFileName(Dirs[I]));
      Key := P.FileName + #13 + Dirs.Text;
      for I := 0 to P.UnitCount - 1 do
        Key := Key + P.Units[I].FileName + #13;
    end;
    if (FUnitGraph <> nil) and (FUnitGraphKey = Key) and (FUnitGraphGen <> PagesTextGen) then
    begin
      for I := 0 to PageCount - 1 do
        if Pages[I].IsPascal and (FUnitGraphPages.IndexOf(Pages[I].FileName) < 0) then
          FUnitGraphPages.Add(Pages[I].FileName);
      Changed := False;
      for I := 0 to FUnitGraphPages.Count - 1 do
        if FUnitGraph.Refresh(FUnitGraphPages[I]) then
          Changed := True;
      if Changed then
        if P <> nil then
          ReachFrom(FUnitGraph.Find('<' + P.FileName))
        else
          ReachFrom(nil);
      FUnitGraphGen := PagesTextGen;
    end;
    if (FUnitGraph = nil) or (FUnitGraphKey <> Key) then
    begin
      FreeAndNil(FUnitGraph);
      FUnitGraph := TUnitGraph.Create(FCodeInsight);
      FUnitGraph.OwnDirs.Assign(Dirs);
      if P <> nil then
      begin
        for I := 0 to P.UnitCount - 1 do
          if SameText(ExtractFileExt(P.Units[I].FileName), '.pas') then
            FUnitGraph.AddUnit(P.Units[I].Name, P.Units[I].FileName);
        ReachFrom(FUnitGraph.ProjectNode(P.FileName));
      end;
      FUnitGraphGen := PagesTextGen;
      FUnitGraphKey := Key;
    end;
    { the pages open now: the next look reads their files again when their text changed }
    if FUnitGraphPages = nil then
      FUnitGraphPages := TStringList.Create;
    FUnitGraphPages.Clear;
    for I := 0 to PageCount - 1 do
      if Pages[I].IsPascal then
        FUnitGraphPages.Add(Pages[I].FileName);
    Result := FUnitGraph;
    if IsProjectFile(FileName) then
      Focus := FUnitGraph.Find('<' + FileName)
    else
    begin
      Name := ChangeFileExt(ExtractFileName(FileName), '');
      Focus := FUnitGraph.Find(Name);
    end;
    if Focus = nil then
    begin
      { a file the project does not reach: its own uses, read now }
      if IsProjectFile(FileName) then
        Focus := FUnitGraph.ProjectNode(FileName)
      else
        Focus := FUnitGraph.AddUnit(Name, FileName);
      ReachFrom(Focus);
    end;
  finally
    Reached.Free;
    Roots.Free;
    Dirs.Free;
  end;
end;

{ Project | Unit Dependencies: the active project's file, its Diagram tab in Units mode }
procedure TAppBuilder.ShowUnitDependencies;
var
  Page: TEditorPage;
begin
  if FProject = nil then
    Exit;
  Page := OpenFile(FProject.FileName, True);
  if Page = nil then
    Exit;
  Page.DiagramUnits := True;
  Page.ShowDiagram(True);
end;

{ the Diagram tab's Why Does It Use It? for the two units of its LinkPair, in Search Results: a unit its clause names -
  the place of the clause, then every name of the text that names a declaration of that unit; another - the shortest
  chain of uses from the one to the other, each use's place in its clause }
procedure TAppBuilder.DiagramWhyUses;
var
  P: TEditorPage;
  Graph: TUnitGraph;
  Focus, A, B: TUnitNode;
  Direct: TUnitUse;
  Path, Places: TList;
  FromName, ToName, Text, Error, Msg: string;
  I: Integer;
  Place: TCIPlace;

  { a place as Search Results lists it: the item keeps the usable name (the view's double click opens it), its
    Unicode form is shown }
  procedure AddPlace(const FileName: string; Line: Integer; const What: string);
  begin
    FSearchView.AddResult(Format('%s(%d): %s', [FileName, Line, What]),
      DisplayPath(FileName) + WideString(Format('(%d): %s', [Line, What])));
  end;

  { the text of Line (1-based) of Source, trimmed }
  function LineText(const Source: string; Line: Integer): string;
  var
    Ofs: Integer;
  begin
    Ofs := 0;
    while (Line > 1) and (Ofs < Length(Source)) do
    begin
      Ofs := NextLineStart(Source, Ofs);
      Dec(Line);
    end;
    Result := LineAround(Source, Ofs);
  end;

begin
  P := ActivePage;
  if (P = nil) or (P.Diagram = nil) or not P.Diagram.LinkPair(FromName, ToName) then
  begin
    StatusBar.Panels[spMessage].Text := 'Choose a unit, then a unit it uses or a unit of its uses clauses.';
    Exit;
  end;
  Graph := UnitGraph(P.FileName, Focus);
  if Graph = nil then
    Exit;
  A := Graph.Find(FromName);
  B := Graph.Find(ToName);
  if (A = nil) or (B = nil) then
    Exit;
  Direct := nil;
  for I := 0 to A.UsesList.Count - 1 do
    if SameText(TUnitUse(A.UsesList[I]).Name, ToName) then
      Direct := TUnitUse(A.UsesList[I]);
  Path := TList.Create;
  Places := TList.Create;
  Screen.Cursor := crHourGlass;
  try
    FSearchView.BeginResults;
    try
      if Direct <> nil then
      begin
        if not FCodeInsight.ReadText(A.FileName, Text) then
          Text := '';
        AddPlace(A.FileName, Direct.Line, LineText(Text, Direct.Line));
        if not UnitUseReasons(FCodeInsight, A.FileName, Text, ToName, Places, Error) then
          Msg := Error
        else
        begin
          for I := 0 to Places.Count - 1 do
          begin
            Place := TCIPlace(Places[I]);
            AddPlace(Place.FileName, Place.Line, Trim(StringReplace(Place.LineText, #9, ' ', [rfReplaceAll])));
          end;
          if Places.Count = 0 then
            Msg := Format('%s names nothing of %s: its uses clause alone needs it.', [A.Name, B.Name])
          else
            Msg := Format('%s names %s %d times.', [A.Name, B.Name, Places.Count]);
        end;
      end
      else if Graph.Chain(A, B, Path) then
      begin
        Text := '';
        for I := 0 to Path.Count - 1 do
          with TUnitUse(Path[I]) do
          begin
            AddPlace(Owner.FileName, Line, Format('%s uses %s', [Owner.Name, Name]));
            if I > 0 then
              Text := Text + ', ' + Owner.Name;
          end;
        Msg := Format('%s uses %s through %s.', [A.Name, B.Name, Copy(Text, 3, MaxInt)]);
      end
      else
        Msg := Format('%s does not use %s.', [A.Name, B.Name]);
    finally
      FSearchView.EndResults;
    end;
  finally
    Screen.Cursor := crDefault;
    FreeObjects(Places);
    Places.Free;
    Path.Free;
  end;
  StatusBar.Panels[spMessage].Text := Msg;
  ShowBottom(BT_SEARCH);
end;

{ the methods behind the override marker of Line of Page as a menu at ScreenPt: Type Hierarchy of the method's class
  first, then the method it overrides and those that override it }
procedure TAppBuilder.ShowOverrideMenu(Page: TEditorPage; Line: Integer; const ScreenPt: TPoint);
var
  Model: TCIBrowseModel;
  Nav: TCINavigation;
  L, Places: TList;
  Captions: TStringList;
  Up: Boolean;
  I: Integer;
  M: TCIBrowseSym;
  P: TCIPlace;
  Cls: TCINavItem;
begin
  Model := TypeModel(Page.FileName);
  if Model = nil then
    Exit;
  L := TList.Create;
  Places := TList.Create;
  Captions := TStringList.Create;
  Nav := FCodeInsight.GetNavigation(Page.FileName, Page.GetSource);
  try
    FOverrideClass := '';
    for Up := True downto False do
    begin
      MarkTargets(Model, Page.FileName, Nav, Line, Up, L);
      for I := 0 to L.Count - 1 do
      begin
        M := TCIBrowseSym(L[I]);
        if (M.UnitInfo = nil) or (M.UnitInfo.FileName = '') then
          Continue;
        P := TCIPlace.Create;
        P.FileName := M.UnitInfo.FileName;
        P.Line := M.Line;
        P.Col := M.Col;
        Places.Add(P);
        if Up then
          Captions.AddObject(OverridesText + MethodPath(M), TObject(IconIndex(iiOverriding)))
        else
          Captions.AddObject(OverriddenText + MethodPath(M), TObject(IconIndex(iiOverridden)));
      end;
    end;
    { the class whose method the marker is at: the Type Hierarchy's }
    Nav.At(Line, Cls);
    if Cls <> nil then
      FOverrideClass := Cls.Name;
    FOverrideFile := Page.FileName;
    ShowPlaceMenu(Places, ScreenPt, aTypeHierarchy, OverrideHierarchyExecute, Captions, '');
  finally
    Nav.Free;
    FreeObjects(Places);
    Places.Free;
    Captions.Free;
    L.Free;
  end;
end;

procedure TAppBuilder.LensPlaceExecute(Sender: TObject);
var
  I: Integer;
  P: TCIPlace;
begin
  I := TAction(Sender).Tag;
  if (I < 0) or (I >= FLensPlaces.Count) then
    Exit;
  P := TCIPlace(FLensPlaces[I]);
  NavMark;
  ShowFileLine(P.FileName, P.Line, P.Col);
end;

{ the lens's Call Hierarchy: its routine's }
procedure TAppBuilder.LensHierarchyExecute(Sender: TObject);
var
  Src: string;
begin
  if (FLensRoutine >= 0) and FCodeInsight.ReadText(FLensFile, Src) then
    ShowCallHierarchy(FLensFile, Src, FLensRoutine);
end;

{ the Call Hierarchy view of the routine at Pos of a file's text (Search | Call Hierarchy, the editor's
  menu, a routine's lens) }
procedure TAppBuilder.ShowCallHierarchy(const FileName, Source: string; Pos: Integer);
begin
  if FCallView.ShowAt(FileName, Source, Pos) then
    ViewDockPanel(FCallPanel)
  else
    MessageBox(Handle, 'Put the caret in a routine, or on the name of a routine that code insight knows.',
      'Call Hierarchy', MB_OK or MB_ICONINFORMATION);
end;

{ the files a call hierarchy searches: those a refactoring reaches (the project group's units, the open
  Pascal files) }
procedure TAppBuilder.CallHierarchyFiles(Sender: TObject; Files: TStrings);
begin
  FRefs.RefactorFiles(Files);
end;

{ Search | Call Hierarchy and the view's menu }
procedure TAppBuilder.ActCallHierarchy(Sender: TObject);
var
  P: TEditorPage;
begin
  if Sender = aCallHierarchy then
  begin
    P := ActivePage;
    if (P <> nil) and P.CodeView and P.IsPascal then
      ShowCallHierarchy(P.FileName, P.GetSource, P.Editor.CaretPos);
  end
  else if Sender = FCallView.aChGoto then
    FCallView.GotoSelected
  else if Sender = FCallView.aChGotoCall then
    FCallView.GotoCall
  else if Sender = FCallView.aChCallers then
    FCallView.Callees := False
  else if Sender = FCallView.aChCallees then
    FCallView.Callees := True
  else if Sender = FCallView.aChRefresh then
    FCallView.Rebuild
  else if Sender = FCallView.aChDetails then
    FCallView.Details := not FCallView.Details;
end;

{ the Type Hierarchy view of the class or interface at Pos of a file's text (Search | Type Hierarchy, the editor's
  menu) }
procedure TAppBuilder.ShowTypeHierarchy(const FileName, Source: string; Pos: Integer);
begin
  if FTypeView.ShowAt(FileName, Source, Pos) then
    ViewDockPanel(FTypePanel)
  else
    MessageBox(Handle, 'Put the caret in a class or interface, or on the name of one that code insight knows.',
      'Type Hierarchy', MB_OK or MB_ICONINFORMATION);
end;

{ an override marker's menu: the Type Hierarchy of its method's class }
procedure TAppBuilder.OverrideHierarchyExecute(Sender: TObject);
begin
  if (FOverrideClass <> '') and FTypeView.ShowType(FOverrideFile, FOverrideClass) then
    ViewDockPanel(FTypePanel);
end;

{ Search | Type Hierarchy and the view's menu }
procedure TAppBuilder.ActTypeHierarchy(Sender: TObject);
var
  P: TEditorPage;
begin
  if Sender = aTypeHierarchy then
  begin
    P := ActivePage;
    if (P <> nil) and P.CodeView and P.IsPascal then
      ShowTypeHierarchy(P.FileName, P.GetSource, P.Editor.CaretPos);
  end
  else if Sender = FTypeView.aThGoto then
    FTypeView.GotoSelected
  else if Sender = FTypeView.aThHierarchy then
    FTypeView.Mode := thmHierarchy
  else if Sender = FTypeView.aThSupertypes then
    FTypeView.Mode := thmSupertypes
  else if Sender = FTypeView.aThSubtypes then
    FTypeView.Mode := thmSubtypes
  else if Sender = FTypeView.aThRefresh then
    FTypeView.Rebuild
  else if Sender = FTypeView.aThDetails then
    FTypeView.Details := not FTypeView.Details;
end;

{ Search | Peek Definition (Alt+F12): in a Pascal file's code the declaration at the caret laid into the code
  (TEditorPage.PeekDefinition); on a designed form or a form's text the key stays Delphi 6's View as Text / View as
  Form, which no main menu item holds }
procedure TAppBuilder.ActPeekDecl(Sender: TObject);
var
  P: TEditorPage;
begin
  P := ActivePage;
  if (P <> nil) and P.CodeView and P.IsPascal then
    P.PeekDefinition
  else if not RunEnabled(ViewSwapSourceFormCommand) then
    MessageBeep(0);
end;

procedure TAppBuilder.RebuildBrowser;
begin
  FBrowserStale := False;
  FBrowser.Rebuild;
end;

{ a file saved: the Browser shown is made again once the saves of this command are over (Save All:
  once), when the file is one of the active project's; a compile that rebuilds it first makes that
  rebuild needless }
procedure TAppBuilder.BrowserFileSaved(const FileName: string);
begin
  if FClosing or (FBrowserPanel = nil) or not FBrowserPanel.Showing then
    Exit;
  if (FProject = nil) or not FProject.Owns(FileName) then
    Exit; // one of BrowserFiles' files
  FBrowserStale := True;
  if FBrowserPosted or not HandleAllocated then
    Exit;
  FBrowserPosted := True;
  PostMessage(Handle, WM_SDBROWSERREBUILD, 0, 0);
end;

procedure TAppBuilder.WMBrowserRebuild(var Message: TMessage);
begin
  FBrowserPosted := False;
  if FClosing or not FBrowserStale or not FBrowserPanel.Showing then
    Exit;
  RebuildBrowser;
end;

{ ---------------------------------------------------------------- updates (SdUpdater) }

procedure TAppBuilder.CheckForUpdates(Manual: Boolean);
begin
  FUpdater.Check(Manual);
end;

{ Help | Create Bug Report: bugreport.exe beside the EXE writes bugreport.txt of the crash log of the
  settings' folder (error.log), run without a window and waited for - -NoOpen: its hidden console would
  count as one of its own, and it would open the report itself -; the report opens in the editor -
  read again when a page shows it already }
procedure TAppBuilder.CreateBugReport;
var
  Exe, Report, Output: string;
  Code: Cardinal;
  OK: Boolean;
  P: TEditorPage;
begin
  Exe := ExtractFilePath(ParamStr(0)) + 'bugreport.exe';
  Report := SettingsDir + 'bugreport.txt';
  if not FileExistsU(Exe) then
  begin
    ReportMissingFile(Exe);
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    OK := RunConsoleTool(Format('"%s" "%s" -Out "%s" -NoOpen', [Exe, ErrorLogFile, Report]),
      ExcludeTrailingPathDelimiter(SettingsDir), Output, Code);
  finally
    Screen.Cursor := crDefault;
  end;
  if not OK then
    Output := SysErrorMessage(GetLastError);
  if not OK or (Code <> 0) or not FileExistsU(Report) then
  begin
    MessageBox(Handle, PChar('The bug report could not be made.'#13#10#13#10 + Trim(Output)), AppTitle,
      MB_OK or MB_ICONERROR);
    Exit;
  end;
  P := FindPage(ExpandPathU(Report));
  if P <> nil then
    P.Reload;
  OpenFile(Report, True);
end;

procedure TAppBuilder.WMShowUpdate(var Message: TMessage);
begin
  FUpdater.ShowRelease;
end;

{ Delphi 6's message of a project's .res written again at its open - out of the open: a box shown during it ran the
  message loop while the project was in the group but not yet the active one (an access violation in the idle work) }
procedure TAppBuilder.WMResRecreated(var Message: TMessage);
var
  Res: string;
begin
  while (FResRecreated <> nil) and (FResRecreated.Count > 0) do
  begin
    Res := FResRecreated[0];
    FResRecreated.Delete(0);
    DelphiMessageDlg(Format('Cannot find resource file: %s.  Recreated.', [Res]), mtError, [mbOK]);
  end;
end;

function TAppBuilder.GetUpdateSetup: string;
begin
  Result := FUpdater.Setup;
end;

procedure TAppBuilder.BrowserGoto(Sender: TObject; const FileName: string; Line, Col: Integer);
begin
  FServices.OpenFileAt(FileName, Line, Col);
end;

{ project groups: Project | Add New / Existing Project, the Project Manager's Save Project Group
  (As), Activate, Remove Project, and the commands of the chosen project node - Save, Options,
  Compile, Build, View Source, Package Editor - and D6 Studio's Configuration Manager, Build All Configurations,
  Install and Uninstall -
  act on that project, active or not (Delphi's TStdProjectContainer); those of a chosen unit or resource script
  node - Open, Remove From Project, Save, Save As - on its file in the project it lies under }
procedure TAppBuilder.ActGroup(Sender: TObject);
var
  P: TSdProject;
  Page: TEditorPage;
begin
  if Sender = FProjView.aPMOpenFile then
  begin
    if FProjView.SelectedUnit <> nil then
      OpenProjectUnit(FProjView.SelectedUnit);
    Exit;
  end
  else if Sender = FProjView.aPMSaveFile then
  begin
    if ProjUnitPage <> nil then
      SaveDoc(ProjUnitPage);
    Exit;
  end
  else if Sender = FProjView.aPMSaveFileAs then
  begin
    { not open: opened in the editor first, as Delphi 6 opens the module it saves }
    Page := ProjUnitPage;
    if (Page = nil) and (FProjView.SelectedUnit <> nil) then
      Page := OpenFile(FProjView.SelectedUnit.FileName, True);
    if Page <> nil then
      SaveDocAs(Page);
    Exit;
  end;
  if Sender = ProjectAddNewProjectCommand then
    AddNewProject
  else if Sender = ProjectAddExistingProjectCommand then
    AddExistingProject
  else if Sender = FProjView.aSaveGroup then
    SaveGroup(False)
  else if Sender = FProjView.aSaveGroupAs then
    SaveGroup(True)
  else if Sender = FProjView.aActivateProject then
    ActivateProject(FProjView.SelectedProject)
  else if Sender = FProjView.aRemoveProject then
    RemoveGroupProject(FProjView.SelectedProject, True)
  else if Sender = FProjView.aPMPackageEditor then
    ShowGroupPackage(FProjView.SelectedProject)
  else
  begin
    P := FGroup.LoadedProjectOf(FProjView.SelectedProject);
    if P = nil then
      Exit;
    if Sender = FProjView.aPMSave then
      SaveProject(P)
    else if Sender = FProjView.aPMOptions then
      ShowProjectOptionsOf(P, 0)
    else if Sender = FProjView.aPMCompile then
      CompileProject(P, False, False, False)
    else if Sender = FProjView.aPMBuild then
      CompileProject(P, True, False, False)
    else if Sender = FProjView.aPMBuildConfigs then
      ShowBuildConfigs(P)
    else if Sender = FProjView.aPMBuildAllConfigs then
      BuildAllConfigsOf(P)
    else if Sender = FProjView.aPMViewSource then
      ViewProjectSource(P)
    else if Sender = FProjView.aPMInstall then
      FPkgs.Install(P)
    else if Sender = FProjView.aPMUninstall then
      FPkgs.Uninstall(P)
    else if (Sender = FProjView.aPMRemoveFile) and (FProjView.SelectedUnit <> nil) and
      ConfirmRemoveFrom(P, ExtractFileName(FProjView.SelectedUnit.FileName)) then
      RemoveProjectUnitOf(P, FProjView.SelectedUnit);
  end;
end;

function TAppBuilder.CanInstallPackage(P: TSdProject): Boolean;
begin
  Result := (P <> nil) and P.IsDesignPackage and not FDebug.Active and not FCompiler.Running;
end;

function TAppBuilder.ProjUnitPage: TEditorPage;
begin
  if FProjView.SelectedUnit <> nil then
    Result := FindPage(FProjView.SelectedUnit.FileName)
  else
    Result := nil;
end;

{ the Object Repository and the component templates: the designer's Add to Repository (a form),
  Project | Add to Repository, Tools | Repository, Component | Create Component Template }
procedure TAppBuilder.ActRepository(Sender: TObject);
begin
  if Sender = aDsnAddToRepository then
    AddToRepository(False)
  else if Sender = ProjectAddRepositoryCommand then
    AddToRepository(True)
  else if Sender = ToolsGalleryCommand then
    EditRepository
  else if Sender = ComponentInstallCompositeCommand then
    CreateCompTemplate;
end;

{ Revert to Inherited: the designer's for the selection, the inspector's for its property }
{ an inspector row whose property Revert to Inherited can take back: a property of the selected
  components themselves (the designer reverts a property by its name: a sub-property's name - the
  Color of Font.Color - would name another one) }
function TAppBuilder.RevertableRow(R: Integer): Boolean;
begin
  Result := (R >= 0) and (R < FInspector.Grid.RowCount) and not FInspector.Grid.IsCategoryRow(R) and
    FInspector.Grid.Rows[R].Top;
end;

procedure TAppBuilder.ActRevert(Sender: TObject);
var
  D: TFormDesigner;
  R: Integer;
begin
  D := ActiveDesigner;
  if D = nil then
    Exit;
  if Sender = FInspector.aOIRevert then
  begin
    R := FInspector.Grid.SelectedRow;
    if RevertableRow(R) then
      D.RevertToInherited(FInspector.Grid.Rows[R].Name);
  end
  else
    D.RevertToInherited;
end;

procedure TAppBuilder.ActCpu(Sender: TObject);
var
  L: TListBox;
  S: string;
  N: Integer;
begin
  L := FCpuView.CommandPane;
  if Sender = FCpuView.aCpuGotoAddress then
  begin
    CpuGotoAddress(Sender);
    Exit;
  end;
  if Sender = FCpuView.aCpuCopy then
    S := FCpuView.PaneText(L, True)
  else if Sender = FCpuView.aCpuCopyAll then
    S := FCpuView.PaneText(L, False)
  else if Sender = FCpuView.aCpuCopyLines then
  begin
    S := IntToStr(FCpuView.LineCount(L));
    if not InputDialog(Self, 'Copy Lines', '&Number of lines:', S) then
      Exit;
    N := StrToIntDef(Trim(S), 0);
    if (N <= 0) or (N > 100000) then
      Exit;
    FCpuView.SetLineCount(L, N);
    S := FCpuView.LinesText(L, N);
  end
  else
  begin
    { Open in Editor: the selected lines, else every line of the pane }
    S := FCpuView.PaneText(L, L.SelCount > 1);
    if S <> '' then
      NewUntitledPage(UniqueUnitName('Cpu', '', '.txt') + '.txt', S);
    Exit;
  end;
  if S <> '' then
    Clipboard.AsText := S;
end;

procedure TAppBuilder.ActDebugInsp(Sender: TObject);
var
  V: TDbgVar;
  S, Err: string;
begin
  if Sender = FDebugInsp.aDiSortDecl then
    FDebugInsp.SortByName := False
  else if Sender = FDebugInsp.aDiSortName then
    FDebugInsp.SortByName := True
  else if Sender = FDebugInsp.aDiDynamic then
    FDebugInsp.Dynamic := not FDebugInsp.Dynamic
  else if not FDebug.Paused then
    Exit
  else if (Sender = FDebugInsp.aDiInspect) or (Sender = FDebugInsp.aDiDescend) then
    DebugInspDescend(nil)
  else if Sender = FDebugInsp.aDiNewExpr then
  begin
    S := FDebugInsp.Expression;
    if InputDialog(Self, 'Inspect', '&Expression:', S) and (Trim(S) <> '') then
      InspectExpression(Trim(S));
  end
  else if Sender = FDebugInsp.aDiTypeCast then
  begin
    S := '';
    if InputDialog(Self, 'Type Cast', '&Type:', S) and (Trim(S) <> '') then
      InspectExpression(Trim(S) + '(' + FDebugInsp.Expression + ')');
  end
  else if (Sender = FDebugInsp.aDiChange) and FDebugInsp.Selected(V) and (V.Expr <> '') then
  begin
    S := V.Value;
    if InputDialog(Self, 'Change', Format('&New value for %s:', [V.Name]), S) and
      not FDebug.ModifyValue(V.Expr, S, Err) then
      MessageBox(Handle, PChar(Err), 'Change', MB_OK or MB_ICONERROR);
  end;
end;

{ the address an address text names, as Delphi takes it (Goto Address, the address and data
  breakpoints): a hexadecimal number with or without $, else an expression of the stopped program
  whose value is an address ('@X', a pointer, an integer) }
function TAppBuilder.ParseAddress(const Text: string; out Addr: Int64): Boolean;
var
  S, V: string;
  A: Int64;
begin
  Result := False;
  Addr := 0;
  S := Trim(Text);
  if S = '' then
    Exit;
  if S[1] <> '$' then
    if TryStrToInt64('$' + S, A) then
      S := '$' + S
    else
    begin
      if not FDebug.EvalValue(S, V) then
        Exit;
      S := Trim(V);
      if Pos(' ', S) > 0 then
        S := Copy(S, 1, Pos(' ', S) - 1);
      if Copy(S, 1, 1) = '@' then
        Delete(S, 1, 1);
    end;
  Result := TryStrToInt64(S, A);
  if Result then
    Addr := A;
end;

procedure TAppBuilder.CpuGotoAddress(Sender: TObject);
var
  S: string;
  A: Int64;
begin
  if not FDebug.Paused then
    Exit;
  S := '';
  if not InputDialog(Self, 'Enter Address to Position to', 'Address to position to:', S) or (Trim(S) = '') then
    Exit;
  if not ParseAddress(S, A) then
  begin
    MessageBox(Handle, PChar('Invalid address: ' + Trim(S)), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  ShowDockPanel(FMachinePanels[2]);
  FCpuView.GotoAddress(A);
end;

{ the CPU view's disassembly: 1 an enabled address breakpoint at Addr, 2 a disabled one, 0 none }
function TAppBuilder.CpuBreakpointAt(Addr: Int64): Integer;
var
  BP: TDbgBreakpoint;
begin
  BP := FDebug.AddressBreakpointAt(Addr);
  if BP = nil then
    Result := 0
  else
    Result := 2 - Ord(BP.Enabled);
end;

{ the focus moved: the dock's captions show where it is }
{ Environment Options | Components: the view's look, its tool bar and letter bar, Component Bar's sort
  order, filter mode, filter reset, list colour and the shortcut of View | Components }
procedure TAppBuilder.ApplyCompBarOptions;
begin
  FCompBar.Classic := EnvOptions.CompClassic;
  FCompBar.HideCategory := EnvOptions.CompHideCategory;
  if (EnvOptions.CompSort >= Ord(Low(TSdCompSort))) and (EnvOptions.CompSort <= Ord(High(TSdCompSort))) then
    FCompBar.SortMode := TSdCompSort(EnvOptions.CompSort);
  FCompBar.MatchAnywhere := EnvOptions.CompMatchAnywhere;
  FCompBar.ToolBar := EnvOptions.CompToolBar;
  FCompBar.LetterBar := EnvOptions.CompLetterBar;
  FCompBar.LettersLeft := EnvOptions.CompLettersLeft;
  FCompBar.ResetDelay := EnvOptions.CompResetDelay;
  FCompBar.ListColor := EnvOptions.CompColor;
  aViewComponents.ShortCut := EnvOptions.CompHotkey;
end;

procedure TAppBuilder.ActiveControlChange(Sender: TObject);
begin
  if not FClosing and (FDock <> nil) then
    FDock.FocusChanged;
end;

{ the file tabs show whether the keyboard is in the pages (the dock's Center: the editor's
  window, the designer and every page lie on CenterPanel) }
procedure TAppBuilder.DockFocusChanged(Sender: TObject);
begin
  if FPageTabs <> nil then
    FPageTabs.KeyboardIn := FDock.FocusCenter;
end;

procedure TAppBuilder.TabPopupPopup(Sender: TObject);
begin
  UpdatePageItems(pmTabPages, EditorOptions.SortPagesMenu);
  pmTabPages.Enabled := FDocs.Count > 0; // files and resources
end;

{ The editor's menu, Delphi 6's (its actions and twins in the .dfm), with the name of Delphi's
  edit window's: experts find EditorLocalMenu on INTAEditWindow.Form - this form - and add their
  items, often from an OnPopup of their own that calls this one. Debugger Options |
  Rearrange editor local menu on run: while a program is debugged Delphi's Debug commands come
  first and View as Form, Read Only and Message View go into a View submenu - items with Tag 1
  are shown only then, those with Tag 2 only otherwise; an expert's items (Tag 0) stay as they
  are. }
procedure TAppBuilder.EditorLocalMenuPopup(Sender: TObject);
var
  I: Integer;
  Lift, Tests: Boolean;
  P: TEditorPage;
  E: TCIError;
  L: TList;
begin
  Lift := DebuggerOptions.RearrangeMenu and FDebug.Active;
  for I := 0 to EditorLocalMenu.Items.Count - 1 do
    with EditorLocalMenu.Items[I] do
      if Tag = 1 then
        Visible := Lift
      else if Tag = 2 then
        Visible := not Lift;
  { Run Test, Debug Test, Run Test with Coverage: while the caret is at a test }
  L := TList.Create;
  try
    FTests.TestsAtCaret(L);
    Tests := L.Count > 0;
  finally
    L.Free;
  end;
  pmEdTestSep.Visible := Tests;
  pmEdRunTest.Visible := Tests;
  pmEdDebugTest.Visible := Tests;
  pmEdCoverTest.Visible := Tests;
  { Quick Fix: the fixes of the error at the caret }
  P := ActivePage;
  if (P <> nil) and not P.ErrorAtCaret(E) then
    P := nil;
  QuickFixSubmenu(pmEdQuickFix, P, E, False);
end;

procedure TAppBuilder.WindowExecute(Sender: TObject);
var
  I: Integer;
begin
  I := TAction(Sender).Tag;
  if (I >= 0) and (I < FDocs.Count) then
    ActivatePage(TWinControl(FDocs[I]));
end;

{ a floating window of the Tabs menu to the front - Tag: a floating dock group's view, or a
  design-time window; looked for again, the menu was made when it opened }
procedure TAppBuilder.FloatWindowExecute(Sender: TObject);
var
  I: Integer;
  T: TObject;
  F: TCustomForm;
begin
  T := TObject(TAction(Sender).Tag);
  for I := 0 to FDock.PanelCount - 1 do
    if FDock.Panels[I] = T then
    begin
      ViewDockPanel(FDock.Panels[I]);
      Exit;
    end;
  for I := 0 to FDesignWindows.Count - 1 do
    if FDesignWindows.Form(I) = T then
    begin
      F := FDesignWindows.Form(I);
      if F.Visible then
      begin
        F.BringToFront;
        if F.CanFocus then
          F.SetFocus;
      end;
      Exit;
    end;
end;

{ Tools: the programs of Configure Tools (Delphi's "Transfer" list) after Configure Tools, a line
  above them, kept where they are the same (SyncDataItems); what an expert put into the menu stays
  where it is }
procedure TAppBuilder.UpdateToolsMenu;
var
  I: Integer;
  L: TStringList;
  Items: TDataItems;
begin
  L := TStringList.Create;
  try
    GetTransferTools(L);
    if L.Count > 0 then
      AddDataItem(Items, '-', '', 0, nil, False, False);
    for I := 0 to L.Count - 1 do
      AddDataItem(Items, L.Names[I], L.Names[I], I, ToolExecute);
  finally
    L.Free;
  end;
  SyncDataItems([ToolsMenu], ToolsToolsItem.MenuIndex + 1, ToolActions, Items);
end;

procedure TAppBuilder.ToolExecute(Sender: TObject);
var
  T: TTransferTool;
  Exe, Params, Dir: string;
begin
  if not ReadTransferTool(TAction(Sender).Tag, T) then
    Exit;
  Exe := ExpandTransferMacros(T.Path);
  Params := ExpandTransferMacros(T.Params);
  Dir := ExpandTransferMacros(T.WorkingDir);
  { $SAVEALL saves every file, $SAVE the current one }
  if Pos('$SAVEALL', UpperCase(T.Params)) > 0 then
    SaveAllPages
  else if (Pos('$SAVE', UpperCase(T.Params)) > 0) and (ActiveDoc <> nil) and DocModified(ActiveDoc) then
    SaveDoc(ActiveDoc);
  if Pos('$PROMPT', UpperCase(T.Params)) > 0 then
    if not InputDialog(Self, T.Title, 'Parameters:', Params) then
      Exit;
  if ShellExecute(Handle, nil, PChar(Exe), PChar(Params), PChar(Dir), SW_SHOWNORMAL) <= 32 then
    MessageBox(Handle, PChar('Cannot run ' + Exe + '.'#13#10#13#10 + SysErrorMessage(GetLastError)), AppTitle,
      MB_OK or MB_ICONERROR);
end;

{ Delphi's macros of Configure Tools: $EXENAME, $EDNAME, $PARAMS, $ROW, $COL, $CURTOKEN,
  $PATH(), $DIR(), $NAME(), $NAMEONLY(), $EXT(); $SAVE, $SAVEALL and $PROMPT are actions and
  vanish from the text }
function TAppBuilder.ExpandTransferMacros(const S: string): string;
const
  FileMacros: array[0 .. 4] of string = (
    '$PATH(',
    '$DIR(',
    '$NAME(',
    '$NAMEONLY(',
    '$EXT('
  );
var
  P: TEditorPage;
  A, B: Integer;

  procedure Put(const Macro, Value: string);
  begin
    Result := StringReplace(Result, Macro, Value, [rfReplaceAll, rfIgnoreCase]);
  end;

  { the ')' that closes the '(' at OpenPos: one inside quotes, or a pair inside (a folder named
    'New folder (2)'), is no end }
  function CloseParen(const Text: string; OpenPos: Integer): Integer;
  var
    K, Depth: Integer;
    Quote: Char;
  begin
    Result := 0;
    Depth := 0;
    Quote := #0;
    K := OpenPos;
    while K <= Length(Text) do
    begin
      if Quote <> #0 then
      begin
        if Text[K] = Quote then
        begin
          if (K < Length(Text)) and (Text[K + 1] = Quote) then Inc(K)
          else Quote := #0;
        end;
      end
      else if (Text[K] = '"') or (Text[K] = '''') then
        Quote := Text[K]
      else if Text[K] = '(' then
        Inc(Depth)
      else if Text[K] = ')' then
      begin
        Dec(Depth);
        if Depth = 0 then
        begin
          Result := K;
          Exit;
        end;
      end;
      Inc(K);
    end;
  end;

  { a macro argument without the quotes it may come with ($EDNAME is quoted): an argument that
    was quoted stays one value, as the path functions want it }
  function Dequoted(const Text: string): string;
  var
    Q: Char;
  begin
    Result := Text;
    if Length(Result) < 2 then Exit;
    Q := Result[1];
    if ((Q = '"') or (Q = '''')) and (Result[Length(Result)] = Q) then
    begin
      Result := Copy(Result, 2, Length(Result) - 2);
      Result := StringReplace(Result, Q + Q, Q, [rfReplaceAll]);
    end;
  end;

  { the file macros, the first one in the text at each pass; its argument is expanded first, so
    that $PATH($EDNAME) and the like take the value of the variable }
  function ExpandFunctions(const Text: string): string;
  var
    Best, BestMacro, K, E: Integer;
    Upper, Arg, V: string;
  begin
    Result := Text;
    repeat
      Upper := UpperCase(Result);
      Best := 0;
      BestMacro := -1;
      for K := Low(FileMacros) to High(FileMacros) do
      begin
        E := Pos(FileMacros[K], Upper);
        if (E > 0) and ((Best = 0) or (E < Best)) then
        begin
          Best := E;
          BestMacro := K;
        end;
      end;
      if BestMacro < 0 then Break;
      K := Best + Length(FileMacros[BestMacro]);         // after '('
      E := CloseParen(Result, K - 1);
      if E = 0 then Break;                               // nothing closes it: leave the text
      Arg := Dequoted(ExpandFunctions(Copy(Result, K, E - K)));
      case BestMacro of
        0, 1:
          V := ExtractFilePath(Arg);
        2:
          V := ExtractFileName(Arg);
        3:
          V := ChangeFileExt(ExtractFileName(Arg), '');
      else
        V := ExtractFileExt(Arg);
      end;
      if (Pos(' ', V) > 0) or (Pos(#9, V) > 0) then
        { the text already puts it between quotes: they keep it one argument, no second pair }
        if not ((Best > 1) and (Result[Best - 1] = '"') and (E < Length(Result)) and
          (Result[E + 1] = '"')) then
          V := AnsiQuotedStr(V, '"');
      Result := Copy(Result, 1, Best - 1) + V + Copy(Result, E + 1, MaxInt);
    until False;
  end;

begin
  Result := S;
  P := ActivePage;
  if FProject <> nil then
  begin
    Put('$EXENAME', FProject.ExeName);
    Put('$PARAMS', FProject.OptStr('Parameters', 'RunParams', ''));
  end
  else
  begin
    Put('$EXENAME', '');
    Put('$PARAMS', '');
  end;
  if P <> nil then
  begin
{$IFDEF RAD6}
    { a C++Builder unit's header, shown in the code slot: the file, the position and the word are
      the header's while it is the one shown, as C++Builder's IDE gives them }
    if P.IsCpp and P.HeaderView then
    begin
      Put('$EDNAME', AnsiQuotedStr(P.HeaderFile, '"'));
      Put('$ROW', IntToStr(P.HeaderEditor.CaretLine + 1));
      Put('$COL', IntToStr(P.HeaderEditor.CaretCol + 1));
      Put('$CURTOKEN', EditorToAnsi(P.HeaderEditor.WordAt(P.HeaderEditor.CaretPos, A, B),
        P.HeaderEditor.Encoding));
    end
    else
{$ENDIF}
    begin
{$IFDEF RAD6}
      { C++Builder 6's IDE gives $EDNAME with a double quote at either end, so that a file's path
        with spaces stays one argument to the tool }
      Put('$EDNAME', AnsiQuotedStr(P.FileName, '"'));
{$ELSE}
      Put('$EDNAME', P.FileName);
{$ENDIF}
      if P.CodeView then
      begin
        Put('$ROW', IntToStr(P.Editor.CaretLine + 1));
        Put('$COL', IntToStr(P.Editor.CaretCol + 1));
        Put('$CURTOKEN', P.WordAtCaret);
      end;
    end;
  end;
  Put('$EDNAME', '');
  Put('$ROW', '');
  Put('$COL', '');
  Put('$CURTOKEN', '');
  Put('$SAVEALL', '');
  Put('$SAVE', '');
  Put('$PROMPT', '');
  Result := ExpandFunctions(Result);
  Result := Trim(Result);
end;

{ File | New | Other, Save Project As, Use Unit, Print }
procedure TAppBuilder.ActFile(Sender: TObject);
var
  PO: TPrintOptions;
  P: TEditorPage;
begin
  P := ActivePage;
  if Sender = FilePrintCommand then
  begin
    if (P <> nil) and P.CodeView and
      TPrintDlg.Execute(Self, P.FileName, P.Editor.SelEnd > P.Editor.SelStart, PO) then
      PrintEditor(P.Editor, ExtractFileName(P.FileName), PO);
  end
  else if Sender = FileNewCommand then
    NewItems
  else if Sender = FileSaveProjectAsCommand then
    SaveProjectAs
  else if Sender = FileUseUnitCommand then
    UseUnit;
end;

{ Help: D6 Studio's own WinHelp file for the IDE (SdHelp); Delphi 6's WinHelp files in its Help\ for
  the language and what relates to it, and the Win32 SDK's in Borland Shared\MSHelp, shown by
  Windows' WinHelp viewer (winhlp32.exe). Windows 10 and later have only a stub of it, which says
  that the feature is missing; D6 Studio's Setup puts Microsoft's viewer in its place. }

const
  HelpVclFile = 'Help\d7vcl.hlp';
  { Microsoft's Win32 Programmer's Reference, below the Common Files of 32-bit programs, where
    Delphi 6's installer puts it }
  HelpWinSdkFile = 'Borland Shared\MSHelp\win32.hlp';
  CSIDL_PROGRAM_FILES_COMMON = $002B;

var
  { the help file of the last request, which HELP_QUIT names when D6 Studio closes }
  LastHelpFile: WideString;

{ the Common Files folder of 32-bit programs, D6 Studio's (on 64-bit Windows: Program Files
  (x86)\Common Files), with a trailing backslash }
function CommonFilesDir: string;
var
  Path: array[0 .. MAX_PATH] of WideChar;
begin
  Result := '';
  if SHGetSpecialFolderPathW(0, Path, CSIDL_PROGRAM_FILES_COMMON, False) then
    Result := IncludeTrailingPathDelimiter(WideToIde(Path));
end;

{ a help file of Delphi's in WinHelp's window: its Help Topics, or with a Keyword the topic its
  index has for it - WinHelp's list when there are several, the index at the word when there is
  none (HELP_PARTIALKEY, as Delphi 6 asks). Not in the cloaked test instance: the viewer is a
  process of its own, whose windows the test guard cannot cloak. }
procedure TAppBuilder.OpenHelpFile(const FileName: string; const Keyword: string);
var
  K: WideString;
begin
  if not FileExists(FileName) then
  begin
    MessageBox(Handle, PChar('Help file not found: ' + FileName), AppTitle, MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  LastHelpRequest := ExtractFileName(FileName) + #13#10 + Keyword;
  if UITestMode then
    Exit;
  LastHelpFile := IdeTextToWide(FileName);
  if Keyword = '' then
    WinHelpW(Handle, PWideChar(LastHelpFile), HELP_FINDER, 0)
  else
  begin
    K := IdeTextToWide(Keyword);
    WinHelpW(Handle, PWideChar(LastHelpFile), HELP_PARTIALKEY, DWORD(PWideChar(K)));
  end;
end;

{ WinHelp closes once no program needs it any more }
procedure TAppBuilder.CloseHelp;
begin
  if LastHelpFile <> '' then
    WinHelpW(Handle, PWideChar(LastHelpFile), HELP_QUIT, 0);
end;

{ D6 Studio's help file (SdHelp.HelpFileName) in WinHelp's window: Command and Data as WinHelp
  takes them, a macro's text in Macro (HELP_COMMAND). False, after saying so, when it is not
  installed; not in the cloaked test instance (OpenHelpFile) }
procedure TAppBuilder.StudioHelpTopic(const Key: string);
var
  E: THelpMapEntry;
begin
  if FindHelpEntry(Key, E) and (E.Context <> 0) then StudioHelp(HELP_CONTEXT, E.Context)
  else StudioHelp(HELP_FINDER, 0);
end;

function TAppBuilder.StudioHelp(Command: UINT; Data: DWORD; const Macro: WideString): Boolean;
var
  F: string;
begin
  F := HelpFileName(DelphiRoot);
  Result := F <> '';
  if not Result then
  begin
    MessageBox(Handle, 'D6 Studio''s help file D6Studio.hlp is not installed in Delphi 6''s Help folder.',
      AppTitle, MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  LastHelpRequest := ExtractFileName(F) + #13#10 + IntToStr(Command) + #13#10 + IntToStr(Data) + #13#10 +
    WideToIde(Macro);
  if UITestMode then
    Exit;
  LastHelpFile := IdeTextToWide(F);
  if Macro <> '' then
    Data := DWORD(PWideChar(Macro));
  WinHelpW(Handle, PWideChar(LastHelpFile), Command, Data);
end;

{ F1 in a window of the IDE (AppMessage): the Object Inspector and the Object TreeView give
  Delphi 6's VCL help at the chosen property or component, as Delphi 6's do; elsewhere the help
  map (SdHelp.HelpTargetFor) gives D6 Studio's topic or Delphi 6's keyword of the dialog, Options
  page or view. False where neither applies: the key goes on (Topic Search in the code editor) }
function TAppBuilder.ContextHelp(Wnd: HWND): Boolean;
var
  C: TWinControl;
  Context: Integer;
  Keyword: string;
begin
  Result := False;
  C := FindControl(Wnd);
  while (C = nil) and (Wnd <> 0) do
  begin
    Wnd := GetParent(Wnd);
    C := FindControl(Wnd);
  end;
  if C = nil then
    Exit;
  { an expert's message in the Messages view: the key goes on to the list, which calls its help }
  if OtaMessageHasOwnHelp(C) then
    Exit;
  if (FInspector <> nil) and ((C = FInspector) or FInspector.ContainsControl(C)) then
  begin
    PropertyHelp(True);
    Result := True;
    Exit;
  end;
  if (FObjTree <> nil) and ((C = FObjTree) or FObjTree.ContainsControl(C)) then
  begin
    PropertyHelp(False);
    Result := True;
    Exit;
  end;
  case HelpTargetFor(C, Context, Keyword) of
    htTopic:
      begin
        StudioHelp(HELP_CONTEXT, Context);
        Result := True;
      end;
    htDelphiKeyword:
      begin
        TopicSearch(Keyword);
        Result := True;
      end;
  end;
end;

{ Help: D6 Studio's help for the IDE - also Delphi 6's Help Contents and Delphi Tools, which experts
  may run (their menu items are hidden) -; Delphi 6's own files for the language and what relates
  to it, each action naming its file by its Tag (SdHelp.LanguageHelpFiles); the Windows SDK }
procedure TAppBuilder.ActHelp(Sender: TObject);
var
  T: Integer;
begin
  T := 0;
  if Sender is TComponent then
    T := TComponent(Sender).Tag;
  if (Sender = aStudioHelp) or (Sender = HelpContentsCommand) or (Sender = HelpDelphiToolsCommand) then
    StudioHelp(HELP_FINDER, 0)
  else if (T >= 1) and (T <= LanguageHelpCount) then
    OpenHelpFile(DelphiRoot + 'Help\' + LanguageHelpFiles[T])
  else if Sender = HelpWinSDKCommand then
    OpenHelpFile(CommonFilesDir + HelpWinSdkFile);
end;

{ Topic Search (F1 in the code editor): Word in Delphi 6's help of the language - the first of its
  files whose index has it (SdHelp.LanguageHelpFor), its index at the word; without one, the
  language reference's index at the word }
procedure TAppBuilder.TopicSearch(const Word: string);
var
  F: string;
begin
  F := LanguageHelpFor(DelphiRoot + 'Help\', Word);
  if F = '' then
    F := DelphiRoot + 'Help\' + LanguageHelpFiles[1];
  OpenHelpFile(F, Word);
end;

{ --- the editor's menu (Delphi 6's) --- }

procedure TAppBuilder.ActEditorMenu(Sender: TObject);
var
  Ed: TSciEdit;
  S, E: Integer;
  Word: string;
begin
  Ed := ActiveEditor;
  if Sender = aMessageView then
  begin
    if FBottomPanels[BT_MESSAGES].Showing then
      FDock.HidePanel(FBottomPanels[BT_MESSAGES])
    else
      ShowBottom(BT_MESSAGES);
    Exit;
  end;
  if Ed = nil then
    Exit;
  { Delphi's keystroke macro: the keyboard services' record of the IDE (SdOtaServices) - recorded
    and played key by key }
  if Sender = aRecordMacro then
  begin
    if OtaRecordMacro then
      MacroRecorded;
    UpdateStatus;
  end
  else if Sender = aPlayMacro then
    OtaPlayMacro
  else if Sender = aPlayMacroRepeat then
    PlayMacroRepeatedly
  else if Sender = aOpenFileAtCursor then
    OpenFileAtCursor
  else if Sender = EditAddToDoItemCommand then
    AddTodoItem
  else if Sender = ecCompleteClass then
  begin
    if not ActivePage.CompleteClass(EnvOptions.ExFinishProperties) then
      MessageBeep(0);
  end
  else if Sender = aReadOnly then
    Ed.ReadOnly := not Ed.ReadOnly
  else if Sender = aTopicSearch then
  begin
    { F1: Delphi 6's help of the language on the word at the caret }
    Word := Ed.WordAt(Ed.CaretPos, S, E);
    TopicSearch(Word);
  end;
end;

{ Toggle Bookmarks (Shift+Ctrl+0..9) and Goto Bookmarks (Ctrl+0..9): Tag 10.. and 20.. }
procedure TAppBuilder.ActBookmark(Sender: TObject);
var
  P: TEditorPage;
  N: Integer;
begin
  P := ActivePage;
  if (P = nil) or not P.CodeView then
    Exit;
  N := TAction(Sender).Tag;
  if N < 20 then
    P.ToggleBookmark(N - 10)
  else
    P.GotoBookmark(N - 20);
end;

{ Open File at Cursor (Ctrl+Enter): the name at the caret - a unit of a uses clause, the file of
  an include or resource directive, any name of a file - from the unit's folder, the project's,
  the search and library paths }
procedure TAppBuilder.OpenFileAtCursor;
const
  FileChars = ['A' .. 'Z', 'a' .. 'z', '0' .. '9', '_', '.', '\', '/', ':', '-', '$', '~'];
var
  Ed: TSciEdit;
  S, E, I: Integer;
  Name, F: string;
  Dirs: TStringList;
begin
  Ed := ActiveEditor;
  if Ed = nil then
    Exit;
  S := Ed.CaretPos;
  while (S > 0) and (Ed.CharAt(S - 1) in FileChars) do
    Dec(S);
  E := Ed.CaretPos;
  while Ed.CharAt(E) in FileChars do
    Inc(E);
  Name := Ed.GetRange(S, E);
  while (Name <> '') and (Name[Length(Name)] = '.') do
    Delete(Name, Length(Name), 1);
  if Name = '' then
    Exit;
  F := '';
  if ExtractFileExt(Name) = '' then
    F := FCodeInsight.FindUnitFile(Name, ActivePage.FileName)
  else if IsAbsolutePath(Name) then
  begin
    if FileExistsU(Name) then
      F := Name;
  end
  else
  begin
    Dirs := TStringList.Create;
    try
      Dirs.Add(ExtractFileDir(ActivePage.FileName));
      if FProject <> nil then
        Dirs.Add(ExcludeTrailingPathDelimiter(FProject.Dir));
      Dirs.AddStrings(FCodeInsight.SearchPath);
      for I := 0 to Dirs.Count - 1 do
        if (F = '') and FileExistsU(IncludeTrailingPathDelimiter(Dirs[I]) + Name) then
          F := ExpandFileName(IncludeTrailingPathDelimiter(Dirs[I]) + Name);
    finally
      Dirs.Free;
    end;
  end;
  if F <> '' then
    OpenFile(F, True)
  else
    MessageBox(Handle, PChar(Format('Unable to locate file ''%s''.', [Name])), AppTitle, MB_OK or MB_ICONERROR);
end;

{ Delphi's Add To-Do Item for Mode with V; the owners and categories offered are those of the
  items the To-Do List shows }
function TAppBuilder.TodoDialog(Mode: TTodoDlgMode; var V: TTodoValues): Boolean;
var
  Owners, Cats: TStringList;
begin
  Owners := TStringList.Create;
  Cats := TStringList.Create;
  try
    FTodo.ShownValues(tfOwner, Owners);
    FTodo.ShownValues(tfCategory, Cats);
    Result := AddTodoDialog(Self, Mode, Owners, Cats, V);
  finally
    Cats.Free;
    Owners.Free;
  end;
end;

{ Add To-Do Item (Shift+Ctrl+T): Delphi's dialog; the comment ("TODO ..." in braces) goes in at the caret
  (Delphi's format, TodoText) - its text on one line, a closing brace in it as ")" }
procedure TAppBuilder.AddTodoItem;
var
  V: TTodoValues;
  S, Comment: string;
  Ed: TSciEdit;
begin
  Ed := ActiveEditor;
  if Ed = nil then
    Exit;
  V.Text := '';
  V.Owner := '';
  V.Category := '';
  V.Priority := 0;
  V.Done := False;
  if not TodoDialog(tmEditorAdd, V) then
    Exit;
  S := Trim(StringReplace(StringReplace(V.Text, #13#10, ' ', [rfReplaceAll]), '}', ')', [rfReplaceAll]));
  if S = '' then
    Exit;
  Comment := '{ ' + TodoText(V.Done, V.Priority, Trim(V.Owner), Trim(V.Category), S) + ' }';
  { at the caret, apart from code that follows it; the dialog's text in the file's encoding }
  if not(Ed.CharAt(Ed.CaretPos) in [#0, #9, #10, #13, ' ']) then
    Comment := Comment + ' ';
  Ed.InsertText(Ed.CaretPos, AnsiToEditor(Comment, Ed.Encoding));
  if FBottomPanels[BT_TODO].Showing then
    RefreshTodoList;
end;

{ the To-Do List's Add... (Delphi's): the item goes first into the project's To-Do file
  (<project>.todo, "TODO ..." in braces and a line break) - made and named in the project source
  ("%ToDo" entry) the first time; the dialog offers the values of its last OK again }
procedure TAppBuilder.AddProjectTodo;
var
  F, Src, Item: string;
  E: TSdEncoding;
  Ansi: Boolean;
begin
  if FProject = nil then
    Exit;
  if not TodoDialog(tmAdd, FLastTodo) then
    Exit;
  F := TodoFileOf(ProjectSource, FProject.Dir);
  if F = '' then
  begin
    F := ChangeFileExt(FProject.FileName, TodoExt);
    Src := ProjectSource;
    DprAddTodoFile(Src, ExtractRelativePath(IncludeTrailingPathDelimiter(FProject.Dir), F));
    ProjectSourceChanged(Src);
  end;
  if FileExistsU(F) or (FindPage(F) <> nil) then
    Src := TodoSource(F, E, Ansi)
  else
  begin
    Src := '';
    E := SystemEncoding;
    Ansi := True;
  end;
  { with the file's line ends, in the form TodoSource gave: the item (IDE text) in the file's
    encoding when the text stays in it }
  Item := '{' + TodoText(False, FLastTodo.Priority, FLastTodo.Owner, FLastTodo.Category, FLastTodo.Text) + '}';
  if not Ansi then
    Item := AnsiToEditor(Item, E);
  Src := Item + DetectEOL(Src) + Src;
  SetTodoSource(F, Src, E, Ansi, True);
  RefreshTodoList;
end;

{ the text of a file as the To-Do List reads and changes it: the editor's when the file is
  open, else the file's decoded (E: the encoding); in the system code page, the list's and its
  dialogs', when the way back loses nothing (Ansi), else in its encoding as it is }
function TAppBuilder.TodoSource(const FileName: string; out E: TSdEncoding; out Ansi: Boolean): string;
var
  A: string;
begin
  Result := SourceAndEncoding(FileName, E);
  A := EditorToAnsi(Result, E);
  Ansi := AnsiToEditor(A, E) = Result;
  if Ansi then
    Result := A;
end;

{ ... and the text changed in that form back: into the editor (one undo step; saved with Save),
  else into the file in its encoding }
procedure TAppBuilder.SetTodoSource(const FileName, Text: string; const E: TSdEncoding; Ansi, Save: Boolean);
var
  P: TEditorPage;
  S: string;
begin
  if Ansi then
    S := AnsiToEditor(Text, E)
  else
    S := Text;
  P := FindPage(FileName);
  if P = nil then
    WriteSourceFile(FileName, S, E)
  else
  begin
    P.SetSourceUndoable(S);
    if Save then
      P.Save;
  end;
end;

{ Edit and Delete may change an item: one of the To-Do file, or one of a file open in the editor
  (Delphi's CanEdit: the file has an edit view) that is not read-only }
function TAppBuilder.TodoCanEdit(Item: TSdTodoItem): Boolean;
var
  P: TEditorPage;
begin
  Result := False;
  if Item = nil then
    Exit;
  if Item.InTodoFile then
    Result := True
  else
  begin
    P := FindPage(Item.FileName);
    Result := (P <> nil) and not P.Editor.ReadOnly;
  end;
end;

{ Edit (Delphi's SetText, SetOwner ...) and Delete: the item's comment becomes NewComment ('':
  taken out) - in the editor (one undo step, not saved, as Delphi changes the buffer), in the
  project's To-Do file (written) }
procedure TAppBuilder.ChangeTodoComment(Item: TSdTodoItem; const NewComment: string);
var
  Src: string;
  At: Integer;
  E: TSdEncoding;
  Ansi: Boolean;
begin
  if not Item.InTodoFile and (FindPage(Item.FileName) = nil) then
    Exit;
  { the form the list read it in (TodoSource) }
  Src := TodoSource(Item.FileName, E, Ansi);
  { the list is not kept up to date while the text changes: the comment where it is now }
  At := TodoFindComment(Src, Item);
  if At >= 0 then
    SetTodoSource(Item.FileName, Copy(Src, 1, At) + NewComment + Copy(Src, At + Length(Item.Comment) + 1, MaxInt),
      E, Ansi, Item.InTodoFile)
  else
    MessageBeep(MB_ICONWARNING);
  RefreshTodoList;
end;

{ Edit... (Delphi's): Edit To-Do Item with the item's values; what changed is changed in its
  comment (TodoEditComment) }
procedure TAppBuilder.EditTodo(Item: TSdTodoItem);
var
  V: TTodoValues;
  S: string;
  E: TSdEncoding;
  Ansi: Boolean;

  { a value typed in the dialog (system code page) in the form of the item's text: an unchanged
    one as it is }
  function Taken(const Typed, Old: string): string;
  begin
    if Ansi or (Typed = Old) then
      Result := Typed
    else
      Result := AnsiToEditor(Typed, E);
  end;

begin
  if not TodoCanEdit(Item) then
    Exit;
  V.Text := Item.RawText;
  V.Owner := Item.Owner;
  V.Category := Item.Category;
  V.Priority := Item.Priority;
  V.Done := Item.Done;
  { no refresh of the list frees the item while its dialog is open }
  Inc(FTodoLock);
  try
    if not TodoDialog(tmEdit, V) then
      Exit;
  finally
    TodoUnlock;
  end;
  FLastTodo := V; // Delphi's Add offers the values of the last OK
  TodoSource(Item.FileName, E, Ansi);
  S := TodoEditComment(Item, V.Done, V.Priority, Taken(V.Owner, Item.Owner), Taken(V.Category, Item.Category),
    Taken(V.Text, Item.RawText));
  if S <> Item.Comment then
    ChangeTodoComment(Item, S);
end;

{ --- desktops (SdDesktops) --- }

procedure TAppBuilder.DesktopsMenuPopup(Sender: TObject);
begin
  FDesktops.MenuPopup;
end;

{ The Debug Layout desktop's arrangement, made from D6 Studio's own on screen as RAD Studio's Debug Layout has it:
  Call Stack, Watches and Local Variables one above another on the left, Diagnostic Tools in its column at the
  window's right edge, the Event Log, Breakpoints, Thread Status and Heap Snapshots as tabs in the bottom area below
  the file area, between the two columns; the other
  views - the designer's (Code Explorer, Object TreeView, Object Inspector, Components), the Project Manager's group
  (Project Manager, File Explorer ...) and the bottom group's (Messages, Error List, Search Results, To-Do List ...) -
  hidden }
procedure TAppBuilder.ArrangeForDebugging;
var
  Rest: TSdDockGroup;
begin
  FDock.HidePanel(FCodeExpPanel);
  FDock.HidePanel(FObjTreePanel);
  FDock.HidePanel(FInspPanel);
  FDock.HidePanel(FCompPanel);
  FDock.HideGroup(FProjPanel.Group);
  Rest := FBottomPanels[BT_MESSAGES].Group;
  { the design layout's bottom group is unpinned: pinned again here, hidden below - shown during a debug session, it
    takes its place under the file area }
  FDock.SetAutoHide(Rest, False);
  FDock.MovePanel(FBottomPanels[BT_STACK], FLeftArea);
  FDock.MovePanel(FBottomPanels[BT_WATCHES], FLeftArea);
  FDock.MovePanel(FBottomPanels[BT_LOCALS], FLeftArea);
  FDock.SizeGroup(FBottomPanels[BT_STACK].Group, 170);
  FDock.SizeGroup(FBottomPanels[BT_WATCHES].Group, 140);
  FDock.MovePanel(FBottomPanels[BT_LOG], FBottomArea);
  FDock.TabPanel(FBottomPanels[BT_BREAKS], FBottomPanels[BT_LOG].Group);
  FDock.TabPanel(FMachinePanels[0], FBottomPanels[BT_LOG].Group);
  FDock.ShowPanel(FBottomPanels[BT_BREAKS]);
  FDock.ShowPanel(FMachinePanels[0]);
  { Heap Snapshots, which a stop of the program fills, the group's tab after Thread Status }
  FDock.TabPanel(FRun.HeapPanel, FBottomPanels[BT_LOG].Group);
  FDock.ShowPanel(FBottomPanels[BT_LOG]);
  FDock.HideGroup(Rest);
  FDock.ShowPanel(FRun.DiagPanel);
end;

{ the drop-down of Run on the Debug tool bar: the process being debugged }
procedure TAppBuilder.ProcessMenuPopup(Sender: TObject);
var
  P: TSdProject;
begin
  { the session's program: its project's, another may be active meanwhile }
  P := FDebugProject;
  if P = nil then
    P := FProject;
  if FDebug.Active and (P <> nil) then
  begin
    aProcess.Caption := ExtractFileName(P.ExeName);
    aProcess.Checked := True;
    aProcess.Enabled := True;
  end
  else
  begin
    aProcess.Caption := '(none)';
    aProcess.Checked := False;
    aProcess.Enabled := False;
  end;
end;

{ the tool bar's menu: Customize, Reset }
procedure TAppBuilder.ActToolbar(Sender: TObject);
begin
  if Sender = ViewCustomizeCommand then
    ShowCustomize
  else if Sender = aTbReset then
    ResetToolbar;
end;

{ Reset while the tool bar has other buttons than the .dfm's }
procedure TAppBuilder.ToolbarsPopupPopup(Sender: TObject);
begin
  aTbReset.Enabled := ToolbarButtonsText(MainBar) <> FDefaultButtons;
end;

{ File | Use Unit: a unit of the project goes into the uses clause of the implementation }
procedure TAppBuilder.UseUnit;
var
  P: TEditorPage;
  L, Used: TStringList;
  I, Idx: Integer;
  Src: string;
begin
  P := ActivePage;
  if (P = nil) or (FProject = nil) then
    Exit;
  Src := P.GetSource;
  L := TStringList.Create;
  Used := TStringList.Create;
  try
    FSGetUses(Src, True, Used);
    FSGetUses(Src, False, Used);
    Used.Add(FSGetUnitName(Src));
    for I := 0 to FProject.UnitCount - 1 do
      if Used.IndexOf(FProject.Units[I].Name) < 0 then
        L.Add(FProject.Units[I].Name);
    if L.Count = 0 then
    begin
      MessageBox(Handle, 'All units of the project are used by this unit already.', 'Use Unit',
        MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    L.Sort;
    Idx := 0;
    if not ListDialog(Self, 'Use Unit', L, Idx) then
      Exit;
    if not FSAddUses(Src, L[Idx], False) then
      Exit;
    P.SetSourceUndoable(Src);
  finally
    Used.Free;
    L.Free;
  end;
end;

{ File | Save Project As: the active project's file under a new name (with its .dof, .res and
  .cfg), the paths of its units relative to the new folder }
procedure TAppBuilder.SaveProjectAs;
begin
  SaveProjectAsName(FProject, '');
end;

{ P, a project of the group or a package beside it, under another name: AName, or the one asked
  for ('') - its source written under the new name (the program's name and its units' paths
  changed), its options and resources copied. Its entry follows (Delphi's TWorkspace.RenameProject):
  every file stays open, the page of its source shows the new file, its Open Tools API module takes
  the new name, the group is modified (a project of it). True when the project has the name now. }
function TAppBuilder.ProjectSourceFor(P: TSdProject; const NewName: string; out Src: string;
  out E: TSdEncoding): Boolean;
var
  NewDir, Rel, Rc, Res: string;
  I: Integer;
  Names, Rels: TStringList;
begin
  Result := False;
  Src := SourceAndEncoding(P.FileName, E); // the new file keeps the encoding
  DprSetProgramName(Src, ChangeFileExt(ExtractFileName(NewName), ''));
  { the units' names from the new folder, in the source's encoding (the project's file names are
    D6 Studio's text), in one pass }
  NewDir := ExtractFilePath(NewName);
  Names := TStringList.Create;
  Rels := TStringList.Create;
  try
    for I := 0 to P.UnitCount - 1 do
    begin
      if not NameForSource(P.FileName, ExtractRelativePath(NewDir, P.Units[I].FileName), E, Rel) then
        Exit;
      Names.Add(P.Units[I].Name);
      Rels.Add(Rel);
    end;
    DprRenameUnits(Src, Names, Names, Rels);
  finally
    Rels.Free;
    Names.Free;
  end;
  { ... and the resource scripts' }
  for I := 0 to P.ResScriptCount - 1 do
    with P.ResScripts[I] do
    begin
      if not NameForSource(P.FileName, ExtractRelativePath(NewDir, FileName), E, Rc) or
        not NameForSource(P.FileName, ExtractRelativePath(NewDir, ResFileName), E, Res) then
        Exit;
      if not SameText(Rc, RelRc) or not SameText(Res, RelRes) then
        DprRenameResScript(Src, RelRc, Res, Rc);
    end;
  Result := True;
end;

{ Delphi 6's IOTAModule.FileName of a project (measured): its entry - of the group or beside it - and
  the page of its source follow the new name, the program's name and its units' paths change in
  that source unsaved; nothing is written - the source, its options and its .res go there when the
  project is saved }
function TAppBuilder.RenameProjectOnly(P: TSdProject; const AName: string): Boolean;
var
  Src, NewName, OldName: string;
  E: TSdEncoding;
  Page: TEditorPage;
begin
  Result := False;
  if (FGroup.IndexOfProject(P) < 0) and not FGroup.IsBeside(P) then
    Exit;
  OldName := P.FileName;
  NewName := ChangeFileExt(ExpandPathU(AName), ExtractFileExt(OldName));
  Result := SameText(NewName, OldName);
  if Result or (FGroup.IndexOf(NewName) >= 0) or (FGroup.IndexOfBeside(NewName) >= 0) then
    Exit;
  if not ProjectSourceFor(P, NewName, Src, E) then
    Exit;
  { the unsaved source needs its page }
  Page := FindPage(OldName);
  if Page = nil then
    Page := OpenFile(OldName, False);
  if Page = nil then
    Exit;
  Page.SetSourceUndoable(Src);
  { the entry first, so that the module's notifiers (ModuleRenamed) find the project under its new name }
  FGroup.RenameProject(P, NewName);
  P.Rename(NewName);
  FScratch.Forget(OldName);
  RenamePageOnly(Page, NewName);
  UpdatePageTab(Page);
  ProjectNameShown(P);
  Result := True;
end;

procedure TAppBuilder.ProjectNameShown(P: TSdProject);
begin
  if P = FProject then
    FTodo.Table.Caption := ExtractFileName(P.FileName);
  UpdateCaption;
  RefreshProjectTree;
  ConfigureCodeInsight;
end;

function TAppBuilder.SaveProjectAsName(P: TSdProject; const AName: string): Boolean;
var
  Src, NewName, OldName, OldBase, NewBase, Ext: string;
  I: Integer;
  E: TSdEncoding;
  Page: TEditorPage;
  WasModified, Saved: Boolean;
const
  Companions: array[0 .. 2] of string = (
    '.dof',
    '.res',
    '.cfg'
  );
begin
  Result := False;
  if (FGroup.IndexOfProject(P) < 0) and not FGroup.IsBeside(P) then
    Exit;
  if not SaveAllPages then
    Exit;
  OldName := P.FileName;
  Ext := ExtractFileExt(OldName);
  NewName := AName;
  if NewName = '' then
  begin
    NewName := OldName;
    if not AskSaveName('Save ' + P.Name + ' As', ProjectFilter(P.IsPackage
      {$IFDEF RAD6}, P.IsCpp{$ENDIF}), Copy(Ext, 2, MaxInt), NewName) then
      Exit;
  end;
  NewName := ChangeFileExt(ExpandPathU(NewName), Ext);
  Result := SameText(NewName, OldName);
  if Result then
    Exit;
  if (FGroup.IndexOf(NewName) >= 0) or (FGroup.IndexOfBeside(NewName) >= 0) then
  begin
    MessageBox(Handle, PChar(Format('The project group has a project %s already.', [ExtractFileName(NewName)])),
      AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  { the options first, whose files go along: when they cannot be written (it raises), nothing
    of the new project is written yet }
  P.SaveOptions;
  if not ProjectSourceFor(P, NewName, Src, E) then
    Exit;
  OldBase := ChangeFileExt(OldName, '');
  NewBase := ChangeFileExt(NewName, '');
  for I := Low(Companions) to High(Companions) do
    if FileExistsU(OldBase + Companions[I]) then
      CopyFileW(PWideChar(WidePath(OldBase + Companions[I])), PWideChar(WidePath(NewBase + Companions[I])), False);
  { the page of the source under the new name (its module follows: SavePageAs); without a page
    the file is written and the module renamed. Its entry - of the group or beside it - is renamed
    first, so that the module's notifiers (ModuleRenamed) find the project under its new name; it
    is put back when the page cannot be saved }
  Page := FindPage(OldName);
  if Page <> nil then
  begin
    Page.SetSourceUndoable(Src);
    WasModified := FGroup.Modified;
    FGroup.RenameProject(P, NewName);
    Saved := False;
    try
      Saved := SavePageAs(Page, NewName);
    finally
      if not Saved then
      begin
        FGroup.RenameProject(P, OldName);
        FGroup.Modified := WasModified;
      end;
    end;
    if not Saved then
      Exit;
    UpdatePageTab(Page);
  end
  else
  begin
    WriteSourceFile(NewName, Src, E);
    FGroup.RenameProject(P, NewName);
    OtaModules.Renamed(OldName, NewName);
  end;
  { the project: read from the new file; the scratch build of its old name goes }
  P.Load(NewName);
  FScratch.Forget(OldName);
  AddRecent('RecentProjects', NewName);
  UpdateReopenMenu;
  if P = FProject then
    SetCurrentDir(P.Dir);
  ProjectNameShown(P);
  Result := True;
end;

{ Run | Register / Unregister ActiveX Server: a library's DllRegisterServer, a program's
  /regserver }
procedure TAppBuilder.RegisterServer(Unregister: Boolean);
type
  TRegProc = function: HResult; stdcall;
const
  Procs: array[Boolean] of PChar = (
    'DllRegisterServer',
    'DllUnregisterServer'
  );
  Switch: array[Boolean] of string = (
    '/regserver',
    '/unregserver'
  );
  Done: array[Boolean] of string = (
    'registered',
    'unregistered'
  );
  Verb: array[Boolean] of string = (
    'register',
    'unregister'
  );
var
  Lib: HMODULE;
  Proc: TRegProc;
  Exe, Err: string;
  HR: HResult;

  { a program's /regserver: started and waited for - the IDE keeps painting meanwhile, as the
    server may show a message box - and judged by its exit code ('' done, else why not) }
  function RunServer(const Cmd, Dir: string): string;
  var
    SI: TStartupInfo;
    PI: TProcessInformation;
    Code: DWORD;
  begin
    Result := '';
    FillChar(SI, SizeOf(SI), 0);
    SI.cb := SizeOf(SI);
    SI.dwFlags := STARTF_USESHOWWINDOW;
    SI.wShowWindow := SW_HIDE;
    if not CreateProcess(nil, PChar(Cmd), nil, nil, False, 0, nil, PChar(Dir), SI, PI) then
    begin
      Result := SysErrorMessage(GetLastError);
      Exit;
    end;
    { no command of the IDE runs meanwhile: the main window takes no input, as under a dialog }
    EnableWindow(Handle, False);
    Screen.Cursor := crHourGlass;
    try
      while MsgWaitForMultipleObjects(1, PI.hProcess, False, INFINITE, QS_ALLINPUT) = WAIT_OBJECT_0 + 1 do
        Application.ProcessMessages;
      if not GetExitCodeProcess(PI.hProcess, Code) then
        Result := SysErrorMessage(GetLastError)
      else if Code <> 0 then
        Result := Format('%s ended with exit code %d.', [ExtractFileName(Exe), Code]);
    finally
      Screen.Cursor := crDefault;
      EnableWindow(Handle, True);
      CloseHandle(PI.hThread);
      CloseHandle(PI.hProcess);
    end;
  end;

begin
  if (FProject = nil) or not DoCompile(False, False, False, True) then
    Exit;
  Exe := FProject.ExeName;
  Err := '';
  if FProject.IsLibrary then
  begin
    Lib := LoadLibrary(PChar(Exe));
    if Lib = 0 then
      Err := SysErrorMessage(GetLastError)
    else
      try
        @Proc := GetProcAddress(Lib, Procs[Unregister]);
        if @Proc = nil then
          Err := Format('%s does not export %s: it is not an ActiveX server.', [ExtractFileName(Exe), Procs[Unregister]])
        else
        begin
          HR := Proc();
          if Failed(HR) then
            Err := SysErrorMessage(HR);
        end;
      finally
        FreeLibrary(Lib);
      end;
  end
  else
    Err := RunServer('"' + Exe + '" ' + Switch[Unregister], FolderArg(ExtractFilePath(Exe)));
  if Err = '' then
    MessageBox(Handle, PChar(Format('Successfully %s ActiveX Server ''%s''.', [Done[Unregister], Exe])),
      AppTitle, MB_OK or MB_ICONINFORMATION)
  else
    MessageBox(Handle, PChar(Format('Cannot %s ActiveX Server ''%s''.'#13#10#13#10'%s',
      [Verb[Unregister], Exe, Err])), AppTitle, MB_OK or MB_ICONERROR);
end;

{ a Reopen entry with the real file name: "&0 " (ASCII) and the name from DisplayPath, its "&"
  doubled (NoAccel) }
function ReopenCaptionW(A: TBasicAction): WideString;
var
  W: WideString;
  I: Integer;
begin
  Result := WideString(Copy(TCustomAction(A).Caption, 1, 3));
  W := DisplayPath(TCustomAction(A).Hint);
  for I := 1 to Length(W) do
  begin
    if W[I] = '&' then
      Result := Result + '&';
    Result := Result + W[I];
  end;
end;

{ the text of a menu item for SdUI's menus: a Reopen entry whose name is outside the code page
  (its ANSI caption cannot hold it), '' for the others }
function MenuTextW(Item: TMenuItem): WideString;
begin
  Result := '';
  if (Item.Action is TCustomAction) and (TCustomAction(Item.Action).ActionList = MainForm.ReopenActions) and
    NeedsUnicode(TCustomAction(Item.Action).Hint) then
    Result := ReopenCaptionW(Item.Action);
end;

{ ---------------------------------------------------------------- pages }

function TAppBuilder.GetPage(Index: Integer): TEditorPage;
begin
  Result := TEditorPage(FPages[Index]);
end;

function TAppBuilder.PageCount: Integer;
begin
  Result := FPages.Count;
end;

function TAppBuilder.GetSampler: TSdSamplerBase;
begin
  Result := FRun.Sampler;
end;

function TAppBuilder.GetDoc(Index: Integer): TWinControl;
begin
  Result := TWinControl(FDocs[Index]);
end;

function TAppBuilder.DocCount: Integer;
begin
  Result := FDocs.Count;
end;

function TAppBuilder.AllDocCount: Integer;
begin
  Result := FDocs.Count + FBehind.Count;
end;

function TAppBuilder.AllDoc(Index: Integer): TWinControl;
begin
  if Index < FDocs.Count then
    Result := TWinControl(FDocs[Index])
  else
    Result := TWinControl(FBehind[Index - FDocs.Count]);
end;

function TAppBuilder.DocOpen(Doc: TWinControl): Boolean;
begin
  Result := (FDocs.IndexOf(Doc) >= 0) or (FBehind.IndexOf(Doc) >= 0);
end;

{ The file tabs (FPageTabs, Windows' tab control with close boxes): tab I is FDocs[I]; the pages
  lie on the centre below their row (FTabRow). }
function TAppBuilder.ActiveDoc: TWinControl;
begin
  if (FPageTabs <> nil) and (FDocs <> nil) and (FPageTabs.TabIndex >= 0) and (FPageTabs.TabIndex < FDocs.Count) then
    Result := TWinControl(FDocs[FPageTabs.TabIndex])
  else
    Result := nil;
end;

function TAppBuilder.ActivePage: TEditorPage;
var
  D: TWinControl;
begin
  D := ActiveDoc;
  if D is TEditorPage then
    Result := TEditorPage(D)
  else
    Result := nil;
end;

function TAppBuilder.ActiveResPage: TSdResPage;
var
  D: TWinControl;
begin
  D := ActiveDoc;
  if D is TSdResPage then
    Result := TSdResPage(D)
  else
    Result := nil;
end;

{ a new page lies on the centre; its tab comes with AddDoc. A hidden control is not aligned: the
  page gets its size here, and what is made in it is laid out for that - a resource page's editor
  laid out in a page of 0 x 0 kept the controls anchored at its right collapsed (the VCL dropped
  their anchors) }
procedure TAppBuilder.AddPageTab(Page: TWinControl);
begin
  Page.Visible := False;
  Page.Parent := CenterPanel;
  Page.Align := alClient;
  Page.BoundsRect := CenterPanel.ClientRect;
end;

{ ... it is one of the file area's, its tab the last: a file's page after the others with a tab in FPages, before
  those without one - a page without a tab (FBehind) gets its tab so }
procedure TAppBuilder.AddDoc(Doc: TWinControl);
begin
  if Doc is TEditorPage then
  begin
    FBehind.Remove(Doc);
    FPages.Remove(Doc);
    FPages.Insert(FPages.Count - FBehind.Count, Doc);
  end;
  FDocs.Add(Doc);
  UpdatePageTab(Doc);
end;

{ a tab dragged along the row moved (SdTabStrip has moved it): FDocs keeps the tabs' order, FPages
  the files' in it - the Window menu, the Open Tabs menu, Next Window, the desktop and the experts'
  modules have the new order }
procedure TAppBuilder.TabsMove(Sender: TObject; FromIndex, ToIndex: Integer);
var
  D: TWinControl;
  I, K: Integer;
begin
  if (FromIndex < 0) or (FromIndex >= FDocs.Count) or (ToIndex < 0) or (ToIndex >= FDocs.Count) then
    Exit;
  D := TWinControl(FDocs[FromIndex]);
  FDocs.Move(FromIndex, ToIndex);
  if not(D is TEditorPage) then
    Exit;
  if FBookmarkView <> nil then
    FBookmarkView.MarkStale; // its rows follow the tabs' order
  FPages.Remove(D);
  K := 0;
  for I := 0 to ToIndex - 1 do
    if TObject(FDocs[I]) is TEditorPage then
      Inc(K);
  FPages.Insert(K, D);
end;

procedure TAppBuilder.MoveDoc(Doc: TWinControl; ToIndex: Integer);
var
  From: Integer;
begin
  From := FDocs.IndexOf(Doc);
  if ToIndex >= FDocs.Count then
    ToIndex := FDocs.Count - 1;
  if (From < 0) or (ToIndex < 0) or (From = ToIndex) then
    Exit;
  FPageTabs.MoveTab(From, ToIndex);
  TabsMove(FPageTabs, From, ToIndex);
end;

function TAppBuilder.DocModified(Doc: TWinControl): Boolean;
begin
  if Doc is TEditorPage then
    Result := TEditorPage(Doc).Modified
  else
    Result := TSdResPage(Doc).Modified;
end;

function TAppBuilder.DocTitle(Doc: TWinControl): string;
begin
  if Doc is TEditorPage then
    Result := ExtractFileName(TEditorPage(Doc).FileName)
  else
    Result := TSdResPage(Doc).Title;
end;

procedure TAppBuilder.UpdatePageTab(Page: TWinControl);
var
  Idx: Integer;
  P: TEditorPage;
  Caption: string;
begin
  Idx := FDocs.IndexOf(Page);
  if Idx < 0 then
    Exit;
  if Page is TEditorPage then
  begin
    P := TEditorPage(Page);
    P.TabMarked := P.Modified;
    Caption := P.TabCaption;
  end
  else
  begin
    P := nil;
    TSdResPage(Page).TabMarked := TSdResPage(Page).Modified;
    Caption := TSdResPage(Page).TabCaption;
  end;
  if Idx >= FPageTabs.Tabs.Count then
  begin
    FPageTabs.Tabs.Add(Caption);
    if not FTabRow.Visible then
    begin
      { as high as the tab control makes its tabs (it has one now); the buttons fill it. A tool
        button is never lower than its image and frame - comctl32 keeps it that high when asked for
        less: when the tabs are lower (a small UI font), they are raised to the buttons
        (FitRowHeight) - else the row cut the buttons off }
      HistoryBar.ButtonHeight := 1;
      FPageTabs.FitRowHeight(UIToolButtonHeight(HistoryBar));
      FTabRow.Realign; // the row's inset is known now (TFileTabRow)
      FitTabRow;
      FTabRow.Visible := True;
    end;
  end
  else
    FPageTabs.Tabs[Idx] := Caption;
  FPageTabs.SetTabModified(Idx, DocModified(Page));
  if FPageTabs.MultiLine then
    FitTabRow; // a tab more or a longer title: maybe a row more
  { the File Explorer's green dot of an open file with unsaved changes }
  if FFileExp <> nil then
    FFileExp.FilesChanged;
  if P = nil then
    Exit;
  { the Bookmarks view's rows show the file's name (Save As, a unit renamed) }
  if FBookmarkView <> nil then
    FBookmarkView.MarkStale;
  { a name outside the code page: the tab gets the real one }
  if NeedsUnicode(P.FileName) then
    FPageTabs.SetTabTextW(Idx, P.TabCaptionW);
  { its form shown as text (View as Text) is named after it (Save As) }
  if P.FormTextPage <> nil then
    UpdatePageTab(P.FormTextPage);
end;

procedure TAppBuilder.FitTabRow;
begin
  if FTabRow.Height <> FPageTabs.StripHeight then
    FTabRow.Height := FPageTabs.StripHeight;
  HistoryBar.ButtonHeight := FPageTabs.RowHeight;
end;

{ the tabs went into more or fewer rows }
procedure TAppBuilder.TabsResized(Sender: TObject);
begin
  if FPageTabs.MultiLine and FTabRow.Visible then
    FitTabRow;
end;

procedure TAppBuilder.ApplyMultiLineTabs;
var
  I: Integer;
begin
  aMultiLineTabs.Checked := EditorOptions.MultiLineTabs;
  if FPageTabs.MultiLine = EditorOptions.MultiLineTabs then
    Exit;
  FPageTabs.MultiLine := EditorOptions.MultiLineTabs;
  for I := 0 to FDocs.Count - 1 do
    UpdatePageTab(TWinControl(FDocs[I]));
  if FTabRow.Visible then
    FitTabRow;
end;

function TAppBuilder.ActiveEditor: TSciEdit;
var
  P: TEditorPage;
begin
  P := ActivePage;
  if (P <> nil) and P.CodeView then
    Result := P.Editor
  else if (P <> nil) and P.HeaderView then
    Result := P.HeaderEditor
  else
    Result := nil;
end;

function TAppBuilder.ActiveDesigner: TFormDesigner;
var
  P: TEditorPage;
begin
  P := ActivePage;
  if (P <> nil) and P.DesignView then
    Result := P.Designer
  else
    Result := nil;
end;

function TAppBuilder.ActivePreview: TSdRichView;
var
  P: TEditorPage;
begin
  P := ActivePage;
  if (P <> nil) and P.PreviewView then
    Result := P.Preview
  else
    Result := nil;
end;

{ a package goes: the Object Inspector's rows may hold property editors of its classes - they go
  while the package's code is there, and come again (the designer's selection) after it }
procedure TAppBuilder.HostPackageUnloading(Sender: TObject);
begin
  { while closing, an inspector without a designer holds nothing of the package: its grid is not built again for
    each package unloaded }
  if (FInspector <> nil) and not (FClosing and (FInspector.Designer = nil)) then
    FInspector.SetDesigner(nil);
  DropVerbs;
end;

procedure TAppBuilder.PackageFormPages(E: TPackageEntry; List: TList);
var
  I: Integer;
begin
  for I := 0 to PageCount - 1 do
    if (Pages[I].Designer <> nil) and (DesignHost.DesignerUses(Pages[I].Designer, E) <> '') then
      List.Add(Pages[I]);
end;

{ the Object Inspector and the Object TreeView let go of each designer before it is freed }
procedure TAppBuilder.ReleasePackageForms(E: TPackageEntry; List: TList);
var
  I: Integer;
begin
  PackageFormPages(E, List);
  for I := 0 to List.Count - 1 do
  begin
    ForgetDesigner(TEditorPage(List[I]));
    TEditorPage(List[I]).ReleaseDesigner;
  end;
end;

procedure TAppBuilder.RestorePackageForms(List: TList);
var
  I: Integer;
begin
  for I := 0 to List.Count - 1 do
    if FPages.IndexOf(List[I]) >= 0 then
      TEditorPage(List[I]).RestoreDesigner;
end;

{ one question for all of them, owned by the window that is active - the Options dialog's Install
  Packages page too, whose modal loop a box owned by the main form would end }
function TAppBuilder.HostClosePackageForms(E: TPackageEntry): Boolean;
var
  List: TList;
  I: Integer;
  Names, Text: string;
  Modified: Boolean;
  Owner: HWND;
  Answer: Integer;
begin
  Result := True;
  List := TList.Create;
  try
    PackageFormPages(E, List);
    if List.Count = 0 then
      Exit;
    Names := '';
    Modified := False;
    for I := 0 to List.Count - 1 do
    begin
      Names := Names + #13#10'    ' + DocTitle(TEditorPage(List[I]));
      Modified := Modified or DocModified(TEditorPage(List[I]));
    end;
    Text := Format('%s is used by the forms of these files, which will be closed:%s', [ExtractFileName(E.FileName),
      Names]);
    Owner := GetActiveWindow;
    if Owner = 0 then
      Owner := Handle;
    if Modified then
      Answer := MessageBox(Owner, PChar(Text + #13#10#13#10'Save the changes first?'), 'Confirm',
        MB_YESNOCANCEL or MB_ICONQUESTION)
    else
      Answer := MessageBox(Owner, PChar(Text), 'Confirm', MB_OKCANCEL or MB_ICONQUESTION);
    Result := Answer <> IDCANCEL;
    if not Result then
      Exit;
    { a page that is not saved or not closed is left open: the unload refuses then, naming it }
    for I := 0 to List.Count - 1 do
    begin
      if (Answer = IDYES) and DocModified(TEditorPage(List[I])) and not SaveDoc(TEditorPage(List[I])) then
        Exit;
      if not ClosePage(TEditorPage(List[I]), False) then
        Exit;
    end;
  finally
    List.Free;
  end;
end;

{ the designer menu's verbs, their actions and the editors behind them go: an unloading package
  may have made them (an editor's handlers are its code). The component editor's verbs are the
  items above pmDesignVerbSep, the selection editors' those between pmDesignControl and
  pmDesignSelSep. }
procedure TAppBuilder.DropVerbs;
var
  I: Integer;
begin
  while DesignPopup.Items[0] <> pmDesignVerbSep do
    DesignPopup.Items[0].Free;
  while DesignPopup.Items[pmDesignControl.MenuIndex + 1] <> pmDesignSelSep do
    DesignPopup.Items[pmDesignControl.MenuIndex + 1].Free;
  ClearActions(VerbActions);
  for I := 0 to PageCount - 1 do
    if Pages[I].Designer <> nil then
      Pages[I].Designer.ReleaseVerbs;
end;

procedure TAppBuilder.HostPackageUnloaded(Sender: TObject);
begin
  if FClosing then
    Exit;
  { as PageViewChanged: the active page's designer }
  if (FInspector <> nil) and (ActivePage <> nil) then
    FInspector.SetDesigner(ActivePage.Designer);
  { the buttons of its experts' actions, freed with its wizards, go; the bar's settings keep them }
  FillMainBar;
end;

{ a package was installed or removed, or the palette arranged again (Environment Options) }
procedure TAppBuilder.HostPaletteChanged(Sender: TObject);
begin
  if FClosing or (FPalette = nil) then
    Exit;
  { the palette's faces: the hidden palette at every change (it keeps pages), the Components view and the palette
    bar once a batch of packages is over (they keep items) - the engine's pcPages and pcPalette }
  FPalette.PaletteChanged;
  { a package installed after the start: the tool bar's buttons of its experts' actions }
  if FExpertsLoaded and not DesignHost.PaletteUpdating then
    FillMainBar;
end;

{ A design-time window of a package (action list editor, menu designer, collection editor ...)
  is being created or destroyed. These windows float as in Delphi; see SdDesignWin. }
procedure TAppBuilder.HostDesignWindow(Form: TCustomForm; Appearing: Boolean);
begin
  if FClosing or (FDesignWindows = nil) then
    Exit;
  if Appearing then
    FDesignWindows.Add(Form)
  else
    FDesignWindows.Remove(Form);
end;

{ an editor has just returned: the window it may have opened gets its owner and place now,
  before it is painted for the first time }
procedure TAppBuilder.HostSyncDesignWindows(Sender: TObject);
begin
  if not FClosing and (FDesignWindows <> nil) then
    FDesignWindows.Sync;
end;

{ a design window's form is shown: the active page shows this designer's form (the same root) }
function TAppBuilder.DesignWindowShown(Root: TComponent): Boolean;
var
  D: TFormDesigner;
begin
  D := ActiveDesigner;
  Result := (D <> nil) and (D.Root <> nil) and (Root = D.Root);
end;

{ where a new design window opens: beside the left column, just inside the page area }
function TAppBuilder.DesignWindowOrigin: TPoint;
begin
  if (CenterPanel <> nil) and CenterPanel.HandleAllocated then
    Result := CenterPanel.ClientToScreen(Point(8, 8))
  else
    Result := ClientToScreen(Point(240, 90));
end;

{ ---------------------------------------------------------------- TDesignWindowHost }

{ A new design window opens 2 px below the bottom of this rectangle: the top of the page area. }
function TDesignWindowHost.MainWindowRect: TRect;
var
  P: TPoint;
begin
  P := FMain.ClientToScreen(Point(0, 0));
  Result := Rect(P.X, P.Y, P.X + FMain.ClientWidth, P.Y + 86);
end;

function TDesignWindowHost.WorkspaceOrigin: TPoint;
begin
  Result := FMain.ClientToScreen(Point(0, 0));
end;

procedure TDesignWindowHost.FocusInspector(Key: Char; const PropName: string);
begin
  if not FMain.FClosing then
    FMain.DesFocusInspector(Key, PropName);
end;

procedure TDesignWindowHost.SelectionChanged;
var
  D: TFormDesigner;
begin
  if FMain.FClosing then
    Exit;
  D := FMain.ActiveDesigner;
  if D <> nil then
    FMain.DesSelectionChanged(D);
end;

procedure TDesignWindowHost.ComponentsChanged;
var
  D: TFormDesigner;
begin
  if FMain.FClosing then
    Exit;
  D := FMain.ActiveDesigner;
  if D <> nil then
  begin
    FMain.DesStructureChanged(D);
    FMain.DesModified(D);
  end;
end;

{ "Form1.Button1" or "Form1" among the forms that are open }
{ a root (form, data module) by its name among the open designers - those of the designed page's
  project first: two projects of the group may each have a Form1 }
function TDesignWindowHost.FindGlobalComponent(const Name: string): TComponent;
var
  I, P, Pass: Integer;
  RootName, Rest: string;
  Page: TEditorPage;
  Prj: TSdProject;
begin
  Result := nil;
  P := Pos('.', Name);
  if P > 0 then
  begin
    RootName := Copy(Name, 1, P - 1);
    Rest := Copy(Name, P + 1, MaxInt);
  end
  else
  begin
    RootName := Name;
    Rest := '';
  end;
  Prj := FMain.CodeInsightProject;
  for Pass := 0 to 1 do
    for I := 0 to FMain.FPages.Count - 1 do
    begin
      Page := TEditorPage(FMain.FPages[I]);
      if (Page.Designer <> nil) and (Page.Designer.Root <> nil) and
        SameText(Page.Designer.Root.Name, RootName) and
        ((Pass = 1) or ((Prj <> nil) and (Prj.FindUnit(Page.FileName) <> nil))) then
      begin
        if Rest = '' then
          Result := Page.Designer.Root
        else
          Result := Page.Designer.Root.FindComponent(Rest);
        Exit;
      end;
    end;
end;

procedure TDesignWindowHost.OpenRootByName(const RootName: string; Show: Boolean);
begin
end;

procedure TDesignWindowHost.DesignDialog(Dialog: TDesignDialog);
begin
end;

{ the form the design windows work on: the Object Inspector's, which stays while the form's code
  is shown, else the design view shown }
function TDesignWindowHost.FormDesigner: IDesigner;
var
  D: TFormDesigner;
begin
  Result := nil;
  if FMain.FClosing then
    Exit;
  D := nil;
  if FMain.FInspector <> nil then
    D := FMain.FInspector.Designer;
  if D = nil then
    D := FMain.ActiveDesigner;
  if D <> nil then
    Result := D;
end;

function TAppBuilder.FindPage(const FileName: string): TEditorPage;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FPages.Count - 1 do
    if SameText(Pages[I].FileName, FileName) then
    begin
      Result := Pages[I];
      Exit;
    end;
end;

{ FileName is a loaded project's of the group: its project file or one of its units }
function TAppBuilder.FileOfGroup(const FileName: string): Boolean;
begin
  Result := FGroup.FirstOwnerOf(FileName) <> nil;
end;

{ a page locked while a debug session lasts (Mark buffers read-only on run); one read-only
  before stays so after it }
procedure TAppBuilder.LockForRun(P: TEditorPage);
begin
  if P.Editor.ReadOnly then
    Exit;
  P.Editor.ReadOnly := True;
  FLockedPages.Add(P);
end;

{ a file's page with its tab: the open one (one without a tab gets it), else read into a new one; shown when
  Activate }
function TAppBuilder.OpenFile(const FileName: string; Activate: Boolean): TEditorPage;
begin
  Result := OpenPage(FileName, Activate, True);
  if Result = nil then
    Exit;
  GiveTab(Result);
  if Activate then
    ActivatePage(Result);
end;

function TAppBuilder.OpenFileBehind(const FileName: string): TEditorPage;
begin
  Result := OpenPage(FileName, False, False);
end;

{ the open page of FileName, else a new one with its text, which joins the file area with its tab (Tab; shown when
  Activate) or without one (FBehind); nil: not found, refused by an expert or unreadable (said) }
function TAppBuilder.OpenPage(const FileName: string; Activate, Tab: Boolean): TEditorPage;
var
  Full: string;
begin
  Full := ExpandPathU(FileName);
  Result := FindPage(Full);
  if Result <> nil then
    Exit;
  if not FileExistsU(Full) then
  begin
    MessageBox(Handle, PChar('File not found: ' + Full), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  { an expert may refuse it (IOTAIDENotifier.FileNotification) }
  if not OtaFileNotification(ofnFileOpening, Full) then
    Exit;
  Result := TEditorPage.Create(Self);
  AddPageTab(Result);
  try
    Result.LoadFromFile(Full);
  except
    on E: Exception do
    begin
      ReportCaughtError('file ' + ExtractFileName(Full) + ' opened', E);
      FreePage(Result);
      Result := nil;
      FUnreadable := Full;
      MessageBox(Handle, PChar('Cannot open ' + Full + #13#10 + E.Message), AppTitle, MB_OK or MB_ICONERROR);
      Exit;
    end;
  end;
  RefreshBreakMarkers(Result);
  if Tab then
    AddRecentFile(Full);
  AdoptPage(Result, Full, Activate, Tab);
end;

{ a page without a tab (OpenFileBehind) gets one, the last, as a file opened now: it is opened or shown; its module
  has a view from now on (the experts' editor notifiers are told) }
procedure TAppBuilder.GiveTab(Page: TEditorPage);
begin
  if FBehind.IndexOf(Page) < 0 then
    Exit;
  AddDoc(Page);
  AddRecentFile(Page.FileName);
  OtaModules.PageOpened(Page);
end;

{ Reopen's files: a file opened with its tab that no project of the group has }
procedure TAppBuilder.AddRecentFile(const FileName: string);
begin
  if IsProjectFile(FileName) or FileOfGroup(FileName) then
    Exit;
  AddRecent('RecentFiles', FileName);
  if FReopenBatch then
    FReopenStale := True
  else
    UpdateReopenMenu;
end;

function TAppBuilder.OpenPreview(const FileName: string; const Anchor: WideString): TEditorPage;
begin
  Result := OpenFile(FileName, True);
  if (Result = nil) or not Result.CanPreview then
  begin
    Result := nil;
    Exit;
  end;
  Result.ShowPreview(True);
  if Anchor <> '' then
    Result.Preview.GotoAnchor(Anchor);
end;

{ a page whose text has been read (a file's, a file of an expert's file system) joins the file
  area: its tab (Tab, else none: FBehind), locked while a debug session lasts (Mark buffers read-only on run), hidden
  unless it is shown now; the To-Do List takes its text from its editor from now on, and scans the file again once
  it is closed even when no collection came while it was open (its encoding may be chosen anew meanwhile -
  Reopen with Encoding, remembered for the file -, its stamp then not: ForgetFile); the experts are told
  (ofnFileOpened, the view notifiers of its module) }
procedure TAppBuilder.AdoptPage(Page: TEditorPage; const FileName: string; Activate: Boolean; Tab: Boolean);
begin
  FTodo.ForgetFile(FileName);
  Page.DesignZoomText := FormZoomValue(FileName); // the zoom the form had when it closed
  if Tab then
    AddDoc(Page)
  else
  begin
    FPages.Add(Page);
    FBehind.Add(Page);
  end;
  if FRunLocked then
    LockForRun(Page);
  if not Activate then
    Page.Visible := False;
  OtaFileNotification(ofnFileOpened, FileName);
  if Tab then
    OtaModules.PageOpened(Page); // without a tab its view comes with the tab (GiveTab)
  FRun.ApplyProfileHeat(Page);
  FTests.ApplyMarks(Page);
  FEnc.ApplyMarks(Page);
end;

{ a file opened in the view it is to show: a new page goes to its design view while it is still
  hidden - opened in the code view and switched afterwards, the editor showed before the designer
  (the project's main form at start-up) }
function TAppBuilder.OpenFileView(const FileName: string; Design, Activate: Boolean): TEditorPage;
begin
  Result := OpenFile(FileName, False);
  if Result = nil then
    Exit;
  if Design and Result.HasForm then
    Result.ShowDesign(True, False);
  if Activate then
  begin
    ActivatePage(Result);
    if Result.DesignView then
      Result.ShowDesign(True); // the designer takes the focus
  end;
end;

{ Page comes up on top of the page shown, which goes only afterwards: Old is freed (a file closed,
  a form's text back into the form), nil hides every other page. Hidden or freed first, the old
  page uncovered the centre's ground (the design view's colour) until the new one had
  painted - every switch of the file tabs showed an empty design view turning into the code.
  Nothing of the centre reaches the screen meanwhile, and the new page comes
  at the next paint in one piece (UIBeginSwap): a page that is shown is erased and framed at
  once, its contents later, window by window - the design view's stage first, then the form,
  then each control, with the old page showing through for up to 35 ms. The main form's bars go
  onto the page's bar while it covers the old one (ArrangePageBar). A page shown already is no
  swap. }
procedure TAppBuilder.SwapPage(Page, Old: TWinControl);
var
  I: Integer;
  Swap: Boolean;
  Swapping: IInterface;
  D: TWinControl;
begin
  Swap := not Page.Visible;
  if Swap then
    Swapping := UISwapping(CenterPanel);
  { a closed file's tab goes in the paint that shows the page coming up - painted at once, the tab
    went first and its page only at the swap's paint }
  if Swap and (Old <> nil) then
    UISwapCompanion(CenterPanel, FPageTabs);
  if Swap then
  begin
    Page.BringToFront;
    Page.Visible := True;
    ArrangePageBar(Page);
  end;
  { the window of the files' text: the page's file, over its slot (above the page); the
    navigation bar's lists of the page while nothing reaches the screen - filled afterwards, a
    box's refresh painted the centre at once through its composited buffer, the editor black in it }
  if Page is TEditorPage then
  begin
    FEditWindow.Follow(TEditorPage(Page).Slot);
    if not FClosing then
      FNavBar.Follow(TEditorPage(Page), False);
  end
  else
  begin
    FEditWindow.Follow(nil);
    if not FClosing then
      FNavBar.Follow(nil, False);
  end;
  if Old <> nil then
    FreePage(Old)
  else
    for I := 0 to FDocs.Count - 1 do
    begin
      D := TWinControl(FDocs[I]);
      if D = Page then
        Continue;
      if D is TEditorPage then
        TEditorPage(D).CloseCodePopups;
      D.Visible := False;
    end;
end;

{ a page comes up with its tab (one without a tab gets it: an expert shows it). A resource is no place of the
  browse history, and the Object Inspector and the Object TreeView have nothing of it }
procedure TAppBuilder.ActivatePage(Page: TWinControl);
var
  Idx: Integer;
  P: TEditorPage;
  Came: Boolean;
begin
  if Page is TEditorPage then
    GiveTab(TEditorPage(Page));
  Idx := FDocs.IndexOf(Page);
  if Idx < 0 then
    Exit;
  if Page is TSdResPage then
  begin
    if FPageTabs.TabIndex <> Idx then
      FPageTabs.TabIndex := Idx;
    SwapPage(Page, nil);
    if not FClosing then
    begin
      if FInspector.Designer <> nil then
        FInspector.SetDesigner(nil);
      RefreshObjTree(False);
      UpdateExplorerTitle;
      FCodeExp.Modified;
    end;
    UpdateStatus;
    FocusDoc(Page);
    Exit;
  end;
  P := TEditorPage(Page);
  { another file shown: a jump of the browse history, from the page shown before }
  if P <> FNavPage then
  begin
    NavMark;
    FNavPage := P;
  end;
  if FPageTabs.TabIndex <> Idx then
    FPageTabs.TabIndex := Idx;
  { its form with what its frames and ancestors changed meanwhile, before it shows }
  if P.DesignView and not FClosing then
    P.FollowAncestors;
  Came := not P.Visible;
  SwapPage(P, nil);
  PageViewChanged(P);
  UpdateStatus;
  { a file of another project of the group: code insight with that project's units and paths }
  if not FClosing and not FClosingAll and (CodeInsightProject <> FCIProject) then
    ConfigureCodeInsight;
  { the keyboard to the view shown: the code always (as before), another view - the designed form, the
    diagram ... - when its page came up, not when a page already shown is activated again (an expert
    showing it from a window of its own keeps the keyboard there) }
  if P.CodeView or Came then
    FocusDoc(P);
  OtaModules.PageActivated(P);
  if not FClosing and (FFileExp <> nil) then
    FFileExp.ActiveFileChanged;
end;

{ the chosen tab's page shown when it is hidden (AppIdle). A file opened in the background with its tab
  (OpenFile without Activate: Peek Definition's page, a page opened to be shown after it is set up) while
  no page is shown has the tab row's choice - its tab is the first - but stays hidden, so the
  chosen tab showed the centre's ground. Callers that show a page themselves (OpenFileView: a form in
  its designer) have done so before the IDE is idle. }
procedure TAppBuilder.ShowChosenPage;
var
  D: TWinControl;
begin
  if FClosing or FClosingAll or not Showing then
    Exit;
  D := ActiveDoc;
  if (D <> nil) and not D.Visible then
    ActivatePage(D);
end;

procedure TAppBuilder.TabsChange(Sender: TObject);
begin
  if FClosing then
    Exit;
  if ActiveDoc <> nil then
    ActivatePage(ActiveDoc);
end;

{ a click on a file tab's close box closes the page, as the middle button does }
procedure TAppBuilder.TabsClose(Sender: TObject; Index: Integer);
begin
  if (Index >= 0) and (Index < FDocs.Count) then
    CloseDoc(TWinControl(FDocs[Index]), True);
end;

{ the keyboard to Doc's view - a file's (the code, the designed form, the diagram ...) or a resource's
  editor - while the main window is active }
procedure TAppBuilder.FocusDoc(Doc: TWinControl);
begin
  if not Active then
    Exit;
  if Doc is TEditorPage then
    TEditorPage(Doc).FocusView
  else if Doc is TSdResPage then
    TSdResPage(Doc).FocusEditor;
end;

{ middle button on a file tab closes the file; the right button activates its tab and shows
  the tab menu; the left button gives its page's view the keyboard - also the tab chosen already,
  which changes nothing (no OnChange) while another view has the keyboard }
procedure TAppBuilder.TabsMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
  P: TPoint;
begin
  I := FPageTabs.IndexOfTabAt(X, Y);
  if (I < 0) or (I >= FDocs.Count) then
    Exit;
  if Button = mbLeft then
    FocusDoc(TWinControl(FDocs[I])) // the tab control chose it already (OnChange ran before)
  else if Button = mbMiddle then
    TabsClose(Sender, I)
  else if Button = mbRight then
  begin
    ActivatePage(TWinControl(FDocs[I]));
    P := FPageTabs.ClientToScreen(Point(X, Y));
    TabPopup.Popup(P.X, P.Y);
  end;
end;

procedure TAppBuilder.PageViewChanged(Page: TEditorPage);
begin
  if FClosing then
    Exit;
  { the inspector follows the active page's designer }
  if Page.Designer <> FInspector.Designer then
    FInspector.SetDesigner(Page.Designer);
  FollowStructureTab(Page);
  RefreshObjTree(False);
  { the Code Explorer: its caption at once, the unit's tree 500 ms later (Delphi's parse), the
    caret's node with Synchronize with the editor }
  UpdateExplorerTitle;
  FCodeExp.Modified;
  ExpFollowCaret(Page);
  ArrangePageBar(Page); // the view's bars on the page bar
  FNavBar.Follow(Page, False); // the caret's class and routine; a changed text waits for StructTimer
end;

{ the Object TreeView's and the Code Explorer's group shows the tab of the view that came up: the designed form the
  Object TreeView, the code the Code Explorer - once per page and view (a tab chosen meanwhile stays), only between
  the two while they are tabs of one pinned group and the other one is in front: a view hidden stays hidden, the
  keyboard stays where it is }
procedure TAppBuilder.FollowStructureTab(Page: TEditorPage);
var
  Kind: Integer;
  P, Other: TSdDockPanel;
begin
  if Page.DesignView then
    Kind := 2
  else if Page.CodeView then
    Kind := 1
  else
    Exit;
  if (Page = FStructPage) and (Kind = FStructKind) then
    Exit;
  FStructPage := Page;
  FStructKind := Kind;
  if Kind = 2 then
  begin
    P := FObjTreePanel;
    Other := FCodeExpPanel;
  end
  else
  begin
    P := FCodeExpPanel;
    Other := FObjTreePanel;
  end;
  if P.Visible and (P.Group = Other.Group) and (P.Group.Active = Other) and Other.Visible and
    not P.Group.AutoHide then
    FDock.ShowPanel(P);
end;

function TAppBuilder.DocZoomView(Doc: TWinControl): ISdZoomView;
begin
  Result := nil;
  if Doc is TEditorPage then
    Result := TEditorPage(Doc).ZoomView
  else if Doc is TSdResPage then
    Result := TSdResPage(Doc).ZoomView;
end;

{ only while the zoom bar lies on a page bar: a tool button shown or hidden asks its bar's window
  (TB_HIDEBUTTON), which a bar with no parent cannot make - the zoom bar has none between pages }
function TAppBuilder.ShowZoomFit(const ZV: ISdZoomView): Boolean;
var
  Fits: Boolean;
begin
  Fits := (ZV <> nil) and ZV.CanZoomFit;
  Result := (ZoomBar.Parent <> nil) and (tbZoomFit.Visible <> Fits);
  if Result then
    tbZoomFit.Visible := Fits;
end;

{ the page's bars on its page bar, then the zoom bar's Fit button for its view - arranged again when
  that button came or went, for the zoom bar's new width }
procedure TAppBuilder.ArrangePageBar(Doc: TWinControl);
var
  Pass: Integer;
begin
  if FClosing then
    Exit;
  for Pass := 1 to 2 do
  begin
    if Doc is TEditorPage then
      TEditorPage(Doc).ArrangePageBar
    else if Doc is TSdResPage then
      TSdResPage(Doc).ArrangePageBar;
    if not ShowZoomFit(DocZoomView(Doc)) then
      Break;
  end;
  if FData <> nil then
    FData.Follow(Doc);
end;

procedure TAppBuilder.ZoomViewChanged(Sender: TObject);
begin
  if not FClosing then
    UpdateStatus;
end;

procedure TAppBuilder.EditorZoomChanged(Sender: TObject);
begin
  ApplyZoom;
end;

{ the Save dialog of the IDE (SdDialogs.BrowseFile: Unicode names, an existing file asked
  about); FileName goes in as the proposal and comes back as the choice }
function TAppBuilder.AskSaveName(const Title, Filter, DefaultExt: string; var FileName: string): Boolean;
begin
  Result := BrowseFile(Title, Filter, FileName, bfSave, DefaultExt);
end;

{ Delphi's Open Project: a project or a package (Groups: a project group too) }
function TAppBuilder.AskProjectFile(Groups: Boolean; out FileName: string): Boolean;
begin
  FileName := '';
{$IFDEF RAD6}
  { a C++Builder project (.bpr) beside Delphi's projects and packages }
  if Groups then
    Result := BrowseFile('Open Project', 'Delphi and C++Builder projects, packages and groups ' +
      '(*.dpr;*.dpk;*.bpg;*.bpr)|*.dpr;*.dpk;*.bpg;*.bpr|Delphi project (*.dpr)|*.dpr|' +
      'C++Builder project (*.bpr)|*.bpr|Delphi package (*.dpk)|*.dpk|Project group (*.bpg)|*.bpg',
      FileName)
  else
    Result := BrowseFile('Open Project', 'Delphi and C++Builder projects and packages ' +
      '(*.dpr;*.dpk;*.bpr)|*.dpr;*.dpk;*.bpr|Delphi project (*.dpr)|*.dpr|C++Builder project (*.bpr)|*.bpr|' +
      'Delphi package (*.dpk)|*.dpk', FileName);
{$ELSE}
  if Groups then
    Result := BrowseFile('Open Project', 'Delphi projects, packages and groups (*.dpr;*.dpk;*.bpg)|' +
      '*.dpr;*.dpk;*.bpg|Delphi project (*.dpr)|*.dpr|Delphi package (*.dpk)|*.dpk|Project group (*.bpg)|*.bpg',
      FileName)
  else
    Result := BrowseFile('Open Project', 'Delphi projects and packages (*.dpr;*.dpk)|*.dpr;*.dpk', FileName);
{$ENDIF}
end;

{ Page under another name; the browse history's places follow it }
function TAppBuilder.SavePageAs(Page: TEditorPage; const FileName: string): Boolean;
var
  Old: string;
begin
  Old := Page.FileName;
  SyncBreakpoints(Page); // its breakpoints' lines as the markers have them
  OtaModules.PageSaving(Page);
  Result := Page.SaveAs(FileName);
  if Result then
  begin
    PageMoved(Page, Old);
    OtaModules.PageSaved(Page);
    { the project may still list the unit under its old name }
    BrowserFileSaved(Old);
    BrowserFileSaved(Page.FileName);
  end;
end;

{ ... nothing written (Delphi 6's IOTAModule.FileName): the page modified, Save writes it there }
procedure TAppBuilder.RenamePageOnly(Page: TEditorPage; const FileName: string);
var
  Old: string;
begin
  Old := Page.FileName;
  SyncBreakpoints(Page);
  Page.Rename(FileName);
  PageMoved(Page, Old);
end;

{ Page has the name now that was Old: the breakpoints go with the file (else the markers would go at
  the next refresh: the engine has none for that name), the browse history and its module follow }
procedure TAppBuilder.PageMoved(Page: TEditorPage; const Old: string);
begin
  if not SameText(Old, Page.FileName) then
    FDebug.RenameFileBreakpoints(Old, Page.FileName);
  FHistory.Renamed(Old, Page.FileName);
  OtaModules.PageRenamed(Page, Old);
  { a .sql file keeps its connection under its new name }
  FData.PageMoved(Page, Old);
end;

function TAppBuilder.SavePage(Page: TEditorPage): Boolean;
begin
  if Page.Untitled then
    Result := SaveDocAs(Page)
  else
  begin
    SyncBreakpoints(Page);
    OtaModules.PageSaving(Page);
    Result := Page.Save;
    if Result then
    begin
      OtaModules.PageSaved(Page);
      BrowserFileSaved(Page.FileName);
    end;
  end;
  if Result then
  begin
    UpdatePageTab(Page);
    ProjectTextChanged(Page); // a project's source (any project of the group): its units as saved
  end;
  UpdateStatus;
end;

function TAppBuilder.SaveDoc(Doc: TWinControl): Boolean;
begin
  if Doc is TEditorPage then
    Result := SavePage(TEditorPage(Doc))
  else
    Result := FRes.SavePage(TSdResPage(Doc));
end;

function TAppBuilder.SaveAllPages: Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to AllDocCount - 1 do
    if DocModified(AllDoc(I)) then
      if not SaveDoc(AllDoc(I)) then
        Result := False;
end;

{ "Save changes to X?" for a modified page: False when the user cancels or the save fails }
function TAppBuilder.ConfirmSave(Page: TWinControl): Boolean;
begin
  Result := True;
  if not DocModified(Page) then
    Exit;
  case MessageBox(Handle, PChar('Save changes to ' + DocTitle(Page) + '?'), 'Confirm',
    MB_YESNOCANCEL or MB_ICONQUESTION) of
    IDYES:
      Result := SaveDoc(Page);
    IDCANCEL:
      Result := False;
  end;
end;

{ the page that comes up when Page closes: the next tab, else the one before - not Skip, which
  closes with it; nil when none is left }
function TAppBuilder.FollowingPage(Page, Skip: TWinControl): TWinControl;
begin
  Result := FollowingPageOf(Page, nil, Skip);
end;

{ D goes with the pages of Docs: it is one of them, or the text of a form (View as Text) whose unit
  is one of them }
function DocGoes(D: TWinControl; Docs: TList): Boolean;
begin
  Result := (Docs.IndexOf(D) >= 0) or ((D is TEditorPage) and (TEditorPage(D).FormOwner <> nil) and
    (Docs.IndexOf(TEditorPage(D).FormOwner) >= 0));
end;

{ the page that comes up when Page goes: the next tab, else the one before, passing over the ones
  that go as well - Skip, and those that go with the pages of Going (nil: none, DocGoes); nil when
  none stays }
function TAppBuilder.FollowingPageOf(Page: TWinControl; Going: TList; Skip: TWinControl): TWinControl;
var
  I, Idx: Integer;

  function Stays(D: TWinControl): Boolean;
  begin
    Result := (D <> Skip) and ((Going = nil) or not DocGoes(D, Going));
  end;

begin
  Result := nil;
  Idx := FDocs.IndexOf(Page);
  for I := Idx + 1 to FDocs.Count - 1 do
    if Stays(TWinControl(FDocs[I])) then
    begin
      Result := TWinControl(FDocs[I]);
      Exit;
    end;
  for I := Idx - 1 downto 0 do
    if Stays(TWinControl(FDocs[I])) then
    begin
      Result := TWinControl(FDocs[I]);
      Exit;
    end;
end;

{ the page goes: the one that comes up comes over it before it goes (SwapPage); Swap: one comes
  up (not while the project or the IDE closes) }
procedure TAppBuilder.LeavePage(Page: TWinControl; Swap: Boolean);
var
  Follower, Active: TWinControl;
  Shown: Boolean;
begin
  { a page without a tab is never shown: the tabs and the page shown stay as they are }
  if FBehind.IndexOf(Page) >= 0 then
  begin
    FreePage(Page);
    Exit;
  end;
  Follower := FollowingPage(Page, nil);
  Shown := Page.Visible;
  Active := ActiveDoc;
  if Follower = nil then
  begin
    { the last page: it, the editor's window and the navigation bar hidden, then the tabs' row - the
      dock lays the centre out and paints it empty, picture and all, in one pass - and only then the
      page and its tab freed. Freed first, the tab went at once (the tab control paints inside
      TCM_DELETEITEM) and the editor's window, still shown, moved up with the centre over the row's
      place until the empty centre was painted }
    if Shown and not FClosing then
    begin
      FEditWindow.Follow(nil);
      FNavBar.Follow(nil, False);
      if Page is TEditorPage then
        TEditorPage(Page).CloseCodePopups;
      Page.Visible := False;
    end;
    FTabRow.Visible := False;
    FreePage(Page);
    UpdateStatus;
    Exit;
  end;
  if Swap and Shown then
    SwapPage(Follower, Page)
  else
    FreePage(Page);
  { the follower comes up when the page went from view (or ClosePage showed it already in place of a
    form's text); a page closed in the background leaves the page shown and its tab }
  if Swap then
    if Shown or Follower.Visible or (Active = Page) or (Active = nil) then
      ActivatePage(Follower)
    else
      FPageTabs.TabIndex := FDocs.IndexOf(Active);
end;

function TAppBuilder.CloseDoc(Doc: TWinControl; Prompt: Boolean): Boolean;
begin
  if Doc is TEditorPage then
  begin
    Result := ClosePage(TEditorPage(Doc), Prompt);
    Exit;
  end;
  Result := not Prompt or ConfirmSave(Doc);
  if Result then
    LeavePage(Doc, not(FClosing or FClosingAll));
end;

{ every page closes, the last first - those without a tab before them; False: one did not (Prompt: its changes
  were not let go) }
function TAppBuilder.CloseAllDocs(Prompt: Boolean): Boolean;
begin
  Result := True;
  while AllDocCount > 0 do
    if not CloseDoc(AllDoc(AllDocCount - 1), Prompt) then
    begin
      Result := False;
      Exit;
    end;
end;

{ a page closes; the one that comes up comes over it before it goes (SwapPage) }
function TAppBuilder.ClosePage(Page: TEditorPage; Prompt: Boolean): Boolean;
var
  T: TEditorPage;
  Follower: TWinControl;
  Swap, FormText: Boolean;
begin
  Result := True;
  if FPages.IndexOf(Page) < 0 then
    Exit;
  FormText := Page.FormOwner <> nil;
  { an expert may keep the file open (IOTAIDENotifier.FileNotification) - not when D6 Studio ends:
    it is told then as well, its answer does not count. A project's source that closes with its
    project (FClosingAll: the group, a project leaving it - of the group or beside it) was told with
    the project: once. }
  if (Page.FormOwner = nil) and
    not(FClosingAll and ((FGroup.IndexOf(Page.FileName) >= 0) or (FGroup.IndexOfBeside(Page.FileName) >= 0))) and
    not OtaFileNotification(ofnFileClosing, Page.FileName) and not FClosing then
  begin
    Result := False;
    Exit;
  end;
  { the form's text (View as Text): closed, it goes back into the form - not when its form
    closes as well (the project or the IDE closes: what is to be saved was asked) }
  if (Page.FormOwner <> nil) and not FClosing and not FClosingAll then
  begin
    Result := Page.ApplyFormText;
    if not Result then
      Exit;
    Prompt := False; // its text is the form's now
  end;
  Swap := not(FClosing or FClosingAll);
  { a unit whose form is text: the text first. Shown, the text is replaced by the unit when the
    unit is asked about (it stays when that is cancelled), else by the page that comes up when
    both have gone }
  T := Page.FormTextPage;
  if T <> nil then
  begin
    Page.TakeFormText;
    Page.DetachFormText;
    if not Swap or not T.Visible then
      FreePage(T)
    else if Prompt and Page.Modified then
    begin
      SwapPage(Page, T);
      ActivatePage(Page);
    end
    else
    begin
      Follower := FollowingPage(Page, T);
      if Follower <> nil then
        SwapPage(Follower, T)
      else
        FreePage(T);
    end;
  end;
  if Prompt and not ConfirmSave(Page) then
  begin
    Result := False;
    Exit;
  end;
  { changes that are let go (No, or a close that asks nothing): kept as a version of the file }
  if not FormText and Page.Modified then
    Page.KeepVersion(hkClosed);
  SyncBreakpoints(Page);
  LeavePage(Page, Swap);
end;

{ the designer of Page goes (the page closes, or its form becomes text): the Object Inspector
  and the Object TreeView let go of it }
procedure TAppBuilder.ForgetDesigner(Page: TEditorPage);
begin
  if (Page.Designer <> nil) and (FObjTree.Designer = Page.Designer) then
    FObjTree.Clear;
  if (Page.Designer <> nil) and (FInspector.Designer = Page.Designer) then
    FInspector.SetDesigner(nil);
end;

{ a page goes with its tab; nothing keeps pointing at it or at its designer }
procedure TAppBuilder.FreePage(Page: TWinControl);
var
  Idx: Integer;
  P: TEditorPage;
begin
  if Page is TEditorPage then
  begin
    P := TEditorPage(Page);
    if P = FErrorPage then
      FErrorPage := nil;
    if P = FExecPage then
      FExecPage := nil;
    if P = FValuesPage then
      FValuesPage := nil;
    if P = FNavPage then
      FNavPage := nil;
    if P = FStructPage then
      FStructPage := nil;
    if P.Editor = FFindRangeEd then
      FFindRangeEd := nil;
    if FBookmarkView <> nil then
      FBookmarkView.PageGone(P);
    KeepFormZoom(P);
    if P.Editor = FFindSkipEd then
      FFindSkipEd := nil;
    { the Code Explorer showed its unit }
    if P = FExpPage then
      ExpForget;
    ForgetDesigner(P);
    { its module's notifiers are told Destroyed while the page is there - when D6 Studio ends too,
      as Delphi closes its modules before its experts end (GExperts' module notifiers take
      themselves off then; dropped only with their DLL, they read their freed owner). Not once the
      experts have ended: OtaShutdown, then OtaHost is nil }
    if OtaHost <> nil then
      OtaModules.PageClosing(P);
    FPages.Remove(P);
    FBehind.Remove(P);
    FLockedPages.Remove(P);
  end;
  Idx := FDocs.IndexOf(Page);
  if Idx >= 0 then
  begin
    FDocs.Delete(Idx);
    FPageTabs.Tabs.Delete(Idx);
    if FPageTabs.MultiLine then
      FitTabRow;
  end;
  Page.Free;
  if (FFileExp <> nil) and not FClosing then
    FFileExp.FilesChanged;
  { the Code Explorer's caption: the view's name once no page is left (no page comes up to set it) }
  if not FClosing then
    UpdateExplorerTitle;
end;

{ Environment Options | Object Inspector, for the inspector (SdObjInsp keeps its own copy: the
  designer units do not use the IDE's) }
procedure CopyInspectorOptions;
begin
  with OIOptions do
  begin
    ShowInstanceList := EnvOptions.OIShowInstanceList;
    ShowClassNames := EnvOptions.OIShowClassNames;
    ShowStatusBar := EnvOptions.OIShowStatusBar;
    RenderGrid := EnvOptions.OIRenderGrid;
    ShowReadOnly := EnvOptions.OIShowReadOnly;
    BoldNonDefault := EnvOptions.OIBoldNonDefault;
    RefExpand := EnvOptions.OIRefExpand;
    RefOnEvents := EnvOptions.OIRefOnEvents;
    Background := EnvOptions.OIColors[ocBackground];
    Gutter := EnvOptions.OIColors[ocGutter];
    Category := EnvOptions.OIColors[ocCategory];
    NameColor := EnvOptions.OIColors[ocName];
    ValueColor := EnvOptions.OIColors[ocValue];
    NonDefault := EnvOptions.OIColors[ocNonDefault];
    Reference := EnvOptions.OIColors[ocReference];
    ReadOnlyName := EnvOptions.OIColors[ocReadOnly];
    SpellCheck := EditorOptions.SpellCheck and EditorOptions.SpellInspector;
    SpellColor := ElementFore(EditorOptions.Colors, eeSpelling);
  end;
  { Environment Options | Designer: the hints of the form designer }
  DesignEnv.ShowHints := EnvOptions.ShowDesignerHints;
  DesignEnv.ExtendedHints := EnvOptions.ShowExtendedHints;
end;

{ after Environment Options: the editors, the designers, the inspector and the Code Explorer
  take the new options }
{ Environment Options | Preferences | User interface | Fixed-size font (SdUI.UIAssignFixedFont). Only the
  debugger's views (the Event Log, the watches ...): the Messages view keeps the UI font. }
procedure TAppBuilder.ApplyFixedFont;
begin
  UIAssignFixedFont(FBreakView.BreakList.Font);
  UIAssignFixedFont(CallStackList.Font);
  UIAssignFixedFont(LocalsTree.Font);
  UIAssignFixedFont(EventLogList.Font);
  UIAssignFixedFont(ThreadList.Font);
  UIAssignFixedFont(ModuleList.Font);
  UIAssignFixedFont(FpuList.Font);
  FCpuView.FontChanged(CallStackList.Font);
  FDebugInsp.FontChanged(CallStackList.Font);
  UIAssignFixedFont(FWatchView.Tree.Font);
  FWatchView.FontChanged;
end;

procedure TAppBuilder.ApplyEditorOptions;
var
  I: Integer;
begin
  LoadWheelZoomKey; // Preferences | Zoom key
  ApplyFixedFont;
  EditWindowFontChanged; // the editor control's font, as experts measure it (SdOtaEditWindow)
  CopyInspectorOptions;
  if FInspector <> nil then
    FInspector.OptionsChanged;
  if FRefs.View <> nil then
    FRefs.View.OptionsChanged;
  if FDock <> nil then
    FDock.AutoDragDocking := EnvOptions.AutoDragDocking;
  if FCompBar <> nil then
    ApplyCompBarOptions;
  ConfigureCodeInsight; // the library and browsing paths
  if FBrowser <> nil then
  begin
    { Explorer | Initial browser view, Browser scope }
    FBrowser.View := BrowserViewOf(EnvOptions.ExBrowserView);
    if FBrowser.AllUnits <> (EnvOptions.ExBrowserScope = 1) then
    begin
      FBrowser.AllUnits := EnvOptions.ExBrowserScope = 1;
      if FBrowserPanel.Showing then
        RebuildBrowser;
    end;
  end;
  { the Code Explorer made again with the Explorer options }
  FExpVersion := -1;
  RefreshExplorer;
  StructTimer.Enabled := False;
  StructTimer.Enabled := True;
  ApplyHistoryOptions;
  ApplyMultiLineTabs; // the file tabs' Multi-line Tabs
  SpellOptionsChanged; // the Spelling page: its languages, dictionary and switches
  for I := 0 to FPages.Count - 1 do
  begin
    Pages[I].Editor.ApplyOptions;
    Pages[I].ViewOptionsChanged; // the views: Keep file history's tab, the Preview tab's code
    Pages[I].ApplyNavigationBar; // Display | Navigation bar, a file type's language
    if Pages[I].Designer <> nil then
    begin
      Pages[I].Designer.RefreshGrid;
      Pages[I].Designer.UpdateHelpers; // component captions, the form positioner on or off
    end;
  end;
  { the experts read the options again (their windows show the editor's font) }
  NotifyEditorOptionsChanged;
end;

{ a project, package or group as OpenProject opens it with ProjectMode - omOpen: a package beside
  an open group -, a type library in its view, any other file as a page }
function TAppBuilder.OpenAny(const FileName: string; ProjectMode: TOpenMode): Boolean;
begin
  { a project the compiler cannot open (its name is outside the code page and has no short
    name) is shown as a file }
  if (IsProjectFile(FileName) or IsProjectGroupFile(FileName)) and not IsUnicodePath(FileName) then
  begin
    OpenProject(FileName, ProjectMode);
    Result := ProjectIsOpen(FileName);
  end
  else if IsTypeLibFile(FileName) then
    Result := OpenTypeLibrary(FileName)
  else
    Result := OpenFile(FileName, True) <> nil;
end;

{ ---------------------------------------------------------------- project }

{ the text of a file as the IDE has it (editor text of E, its encoding): the editor's when it is
  open, else the file's as the editor would open it }
function TAppBuilder.SourceAndEncoding(const FileName: string; out E: TSdEncoding): string;
begin
  Result := FBuilder.SourceAndEncoding(FileName, E);
end;

function TAppBuilder.SourceOf(const FileName: string): string;
var
  E: TSdEncoding;
begin
  Result := SourceAndEncoding(FileName, E);
end;

function TAppBuilder.SourceEncoding(const FileName: string): TSdEncoding;
begin
  Result := FBuilder.SourceEncoding(FileName);
end;

{ Changes the text of a project source as one undo step of its page, not saved - as Delphi 6
  keeps the project source of an added or removed unit until the project is saved (a project
  source not open is opened without a tab, as Delphi 6 changes it without showing it). Only when no
  page can be opened (an expert refused it) is the file written, in its encoding. }
procedure TAppBuilder.SetSourceOf(const FileName, Source: string);
var
  P: TEditorPage;
{$IFDEF RAD6}
  E: TSdEncoding;
  Lost: Boolean;
  Txt, S: string;
{$ENDIF}
begin
  P := FindPage(FileName);
  if (P = nil) and FileExistsU(FileName) then
    P := OpenFileBehind(FileName);
  if P <> nil then
    P.SetSourceUndoable(Source)
{$IFDEF RAD6}
  else if IsCppSource(FileName) then
  begin
    { a C++Builder source the compiler reads in the system code page (bcc32 has no Unicode
      encodings): written so when its characters fit, else as UTF-8 without a byte order mark }
    Txt := Source;
    E := SourceEncoding(FileName);
    if IsUnicodeEncoding(E) then
    begin
      if ConvertText(Txt, E, SystemEncoding, S, Lost) and not Lost then
      begin
        Txt := S;
        E := SystemEncoding;
      end
      else
        E := MakeEncoding(CP_UTF8, False);
    end;
    WriteSourceFile(FileName, Txt, E);
  end
{$ENDIF}
  else
    WriteSourceFile(FileName, Source, SourceEncoding(FileName));
end;

function TAppBuilder.ProjectSource: string;
begin
  if FProject = nil then
    Result := ''
  else
    Result := SourceOf(FProject.FileName);
end;

{ the source of P, a project of the group (the active one or another): as SetSourceOf, then
  parsed (its units are new objects: RefreshProjectTree must follow) }
procedure TAppBuilder.SetProjectSourceOf(P: TSdProject; const Source: string);
begin
  if P = nil then
    Exit;
  SetSourceOf(P.FileName, Source);
  { Source is the editor's text of the page's encoding (the file's, when no page could be opened) }
  P.ParseSource(Source, SourceEncoding(P.FileName));
end;

function TAppBuilder.NameForSource(const SourceFile, Name: string; const E: TSdEncoding; out Text: string): Boolean;
var
  Lost: Boolean;
begin
  Result := ConvertText(Name, IdeEncoding, E, Text, Lost) and not Lost;
  if not Result then
    MessageBox(Handle, PChar(Format('%s cannot name %s: it is in %s, which has no character for some of ' +
      'that name - Delphi 6 could not read it there either. Move the file, or convert %0:s to UTF-8 ' +
      '(File | Convert to Encoding): only the UTF-8 compiler builds the project then.',
      [ExtractFileName(SourceFile), Name, EncodingName(E)])), AppTitle, MB_OK or MB_ICONERROR);
end;

function TAppBuilder.ProjectSourceName(P: TSdProject; const FileName: string; out Rel: string): Boolean;
begin
  Result := NameForSource(P.FileName, ExtractRelativePath(P.Dir, FileName), SourceEncoding(P.FileName), Rel);
end;

{ the project source after a change of its units (new unit, form, add/remove, options): the
  tree and the paths of code insight follow }
procedure TAppBuilder.ProjectSourceChanged(const Source: string);
begin
  ProjectSourceChangedOf(FProject, Source);
end;

procedure TAppBuilder.ProjectSourceChangedOf(P: TSdProject; const Source: string);
begin
  SetProjectSourceOf(P, Source);
  RefreshProjectTree;
  ConfigureCodeInsight;
end;

{ a project file loaded; nil when it cannot be read (Why: the reason) }
function TAppBuilder.LoadProjectFile(const FileName: string; out Why: string): TSdProject;
begin
  Why := '';
  Result := TSdProject.Create;
  try
    Result.Load(FileName);
  except
    on E: Exception do
    begin
      ReportCaughtError('project ' + ExtractFileName(FileName) + ' loaded', E);
      FreeAndNil(Result);
      Why := E.Message;
    end;
  end;
end;

{ ... nil when it cannot be read, and the user is told why (Open Project's message) }
function TAppBuilder.LoadProjectOrSay(const FileName: string): TSdProject;
var
  Why: string;
begin
  Result := LoadProjectFile(FileName, Why);
  if Result = nil then
  begin
    FUnreadable := FileName;
    MessageBox(Handle, PChar('Cannot open project: ' + Why), AppTitle, MB_OK or MB_ICONERROR);
  end;
end;

{ P, loaded from FileName, is in the group now: the experts hear it opened, and its breakpoints
  (its section of the settings) join the engine's }
procedure TAppBuilder.ProjectJoined(const FileName: string; P: TSdProject);
begin
  { the project's .res ($R *.res) missing: written again, as Delphi 6 does (the application icon; a compile adds the
    manifest the options ask for), and Delphi 6's message once the open is over }
  if LinksProjectRes(SourceOf(FileName)) and not FileExistsU(ChangeFileExt(FileName, '.res')) then
  begin
    NewProjectRes(FileName);
    if FResRecreated = nil then FResRecreated := TStringList.Create;
    FResRecreated.Add(ChangeFileExt(FileName, '.res'));
    PostMessage(Handle, WM_SDRESRECREATED, 0, 0);
  end;
  OtaFileNotification(ofnFileOpened, FileName);
  LoadProjectBreakpoints(P);
end;

{ The project group closes with every project and every file, and with the packages open beside
  it (Close All, Open Project, New Application, the IDE ends, an expert closes the group - Delphi's
  CloseMiscProjects): the experts are asked about each project first - one that refuses keeps the
  whole group, except when D6 Studio ends -, the desktop is saved, every unsaved page asked about
  (a Cancel keeps everything), the breakpoints written into their projects' sections; then the
  pages close, the Open Tools API's modules of the projects and the group go and the views start
  empty. }
function TAppBuilder.CloseGroup: Boolean;
var
  I: Integer;
  F: string;
begin
  Result := True;
  if FGroup.AllCount = 0 then
  begin
    { the empty group's module goes too: after Delphi 6's Close All no module is left }
    OtaModules.Forget(OtaModules.GroupKey);
    FGroup.Clear; // a group file without projects
    Exit;
  end;
  FlushOtaOptions;
  if CompileBusy then
  begin
    Result := False;
    Exit;
  end;
  for I := 0 to FGroup.AllCount - 1 do
    if (FGroup.AllProject(I) <> nil) and not OtaFileNotification(ofnFileClosing, FGroup.AllFile(I)) and not FClosing then
    begin
      Result := False;
      Exit;
    end;
  StopDebugNow;
  SaveDesktop;
  for I := 0 to AllDocCount - 1 do
    if not ConfirmSave(AllDoc(I)) then
    begin
      Result := False;
      Exit;
    end;
  { the projects' options changed and not saved; those let go are read again from their files }
  for I := 0 to FGroup.AllCount - 1 do
    if not ConfirmSaveOptions(FGroup.AllProject(I)) then
    begin
      Result := False;
      Exit;
    end;
  for I := 0 to FGroup.AllCount - 1 do
    if FGroup.AllProject(I) <> nil then
      FGroup.AllProject(I).DiscardOptions;
  { remember the breakpoints of the projects }
  SaveProjectBreakpoints(nil);
  { no page is activated on the way: each one would be parsed and shown only to go (a form's
    text goes without being taken into its form, which goes as well: ClosePage); a page that
    cannot close keeps the project open }
  FClosingAll := True;
  try
    if not CloseAllDocs(False) then
    begin
      Result := False;
      Exit;
    end;
  finally
    FClosingAll := False;
  end;
  { the browse history was the projects' files }
  FHistory.Clear;
  FNavPending := False;
  { the active project goes with the rest: no other one is activated on the way }
  FProject := nil;
  FGroup.Active := nil;
  while FGroup.BesideCount > 0 do
  begin
    F := FGroup.Beside(0).FileName; // a copy: the package is freed as it goes
    ProjectGoes(F, True, False);
  end;
  FFormZooms.Clear; // the group's forms: kept in its desktop
  GroupEmptied;
end;

{ OpenProject's omOpen (Delphi's package create mode 1): a package opens beside an open group }
function TAppBuilder.OpensBeside(const FileName: string; Mode: TOpenMode): Boolean;
begin
  Result := (Mode = omOpen) and IsPackageFile(FileName) and (FGroup.Count > 0);
end;

{ Before FileName opens with Mode in a group of its own (OpenProject; a new project, before its
  files are written): the open group goes - Close All's questions -, and the views start empty.
  The packages beside the group go with it, as Delphi's new workspace closes its misc projects -
  not when the group is empty and a project joins it (the group and its Open Tools API module
  stay, as Delphi's workspace takes it), nor when packages are beside the empty group and another
  package opens as File | Open opens it: Delphi makes no new workspace for these. }
function TAppBuilder.CloseForProject(const FileName: string; Mode: TOpenMode): Boolean;
begin
  if (FGroup.Count = 0) and ((Mode = omAddToGroup) or
    ((FGroup.BesideCount > 0) and (Mode = omOpen) and IsPackageFile(FileName))) then
  begin
    FGroup.Clear; // a group file without projects
    Result := True;
    Exit;
  end;
  Result := ConfirmSaveGroup and CloseGroup;
  if Result then
    ResetViews; // also after loose files without a project
end;

{ P is the active project now (Delphi's TWorkspace.ActivateProject: a pointer switch). Every file
  stays open where it is, no desktop is read, no main form opened; the Open Tools API's objects,
  the breakpoints, the watches, Messages and the debugger's views stay - a debug session goes on
  (Run, Step and Reset drive its program), and so do the package editors, each with its package.
  What shows the active project follows: the caption, the Project Manager (bold), the Resources
  view, the To-Do List, the Browser (emptied), code insight; the experts hear
  ofnActiveProjectChanged. Refused while a compile runs. }
procedure TAppBuilder.SetActiveProject(P: TSdProject);
var
  Cpp: Boolean;
begin
  if P = FProject then
    Exit;
  if CompileBusy then
    Exit;
  { an expert's options of the project before are written for that project }
  FlushOtaOptions;
  FProject := P;
  { the palette offers the active project's language: a Delphi project Delphi's sample components,
    a C++Builder project C++Builder's own (SdDesignHost.SetProjectKind) }
  if DesignHost <> nil then
  begin
    if P <> nil then Cpp := P.IsCpp else Cpp := True;
    DesignHost.SetProjectKind(Cpp);
  end;
  FGroup.Active := P;
  if P <> nil then
  begin
    FTodo.Table.Caption := ExtractFileName(P.FileName); // Copy As | HTML Table's caption
    SetCurrentDir(P.Dir);
  end
  else
    FTodo.Table.Caption := '';
  UpdateCaption;
  RefreshProjectTree; // with the package editors and the Resources view
  FBrowser.Clear;
  ConfigureCodeInsight;
  if FBottomPanels[BT_TODO].Showing then
    RefreshTodoList;
  TodoProjectLater;
  if P <> nil then
    OtaFileNotification(ofnActiveProjectChanged, P.FileName);
end;

{ Messages and Search Results empty (Clear All Messages, a project that goes) }
procedure TAppBuilder.ClearMessageViews;
begin
  ClearBuildMessages;
  ClearSearchResults;
end;

{ Messages' Build group empty (the experts' message services are told) }
procedure TAppBuilder.ClearBuildMessages;
begin
  MessageList.Items.Clear;
  OtaBuildMessagesCleared;
end;

{ The views start empty for the next project: the project tree, the Code Explorer and the Object TreeView, Messages and
  Search Results, the debugger's views - its breakpoints and watches are the project's, kept
  with it (the breakpoints in the settings, the watches in its desktop) - the Event Log and the
  To-Do List. KeepDebug: the debugger's part stays - breakpoints, watches, its views, the Event
  Log (a package open beside the group stays). The arrangement of the views stays the user's. }
procedure TAppBuilder.ResetViews(KeepDebug: Boolean);
var
  None: TStringList;
begin
  FProjView.Clear;
  ExpForget;
  FObjTree.Clear;
  ClearMessageViews;
  FTodoView.Clear;
  FTodo.Clear;
  FBrowser.Clear;
  FCallView.Clear;
  FTypeView.Clear;
  if KeepDebug then
    Exit;
  EventLogList.Items.Clear;
  None := TStringList.Create;
  try
    FDebug.LoadBreakpoints(None);
    FDebug.SetWatches(None);
  finally
    None.Free;
  end;
  FDebug.ClearViews;
end;

{ A project opens. Mode omNewGroup - in a group of its own, the group before closed (saved first if
  the user wants it) with the packages beside it; its desktop (Autosave options | Project desktop)
  or its main form. omAddToGroup - into the open group, which keeps its projects and files; it
  becomes the active project and shows its main form (a package: its package editor), never its
  desktop (Delphi's DisplayProject); a package open beside the group joins it as it is. omOpen -
  Delphi's File | Open: a package beside the open group (OpenBeside), anything else as omNewGroup.
  Into an empty group a project opens as into a group of its own (CloseForProject). Open already:
  a project of the group is activated (omAddToGroup), a package shows its package editor (omOpen).
  A .bpg opens as a group. }
procedure TAppBuilder.OpenProject(const FileName: string; Mode: TOpenMode);
var
  P: TSdProject;
  NewGroup: Boolean;
begin
  if IsProjectGroupFile(FileName) then
  begin
    OpenProjectGroup(FileName);
    Exit;
  end;
  P := FGroup.LoadedProjectOf(FileName);
  if (Mode = omAddToGroup) and (FGroup.IndexOf(FileName) >= 0) then
  begin
    ActivateProject(FileName);
    Exit;
  end;
  if (Mode = omOpen) and IsPackageFile(FileName) and ((P <> nil) or (FGroup.IndexOf(FileName) >= 0)) then
  begin
    { a closed one of the group is loaded again first }
    if P = nil then
    begin
      ActivateProject(FileName);
      P := FGroup.ProjectOf(FileName);
    end;
    FPkgs.ShowEditor(P, True);
    Exit;
  end;
  if not FileExists(FileName) then
  begin
    MessageBox(Handle, PChar('Project not found: ' + FileName), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  { a compile uses the group's projects: none joins it or goes meanwhile }
  if CompileBusy then
    Exit;
  if (Mode = omAddToGroup) and (P <> nil) then
  begin
    { a package beside the group joins it (active already: its node moves into the group) }
    FGroup.AddLoaded(FGroup.ExtractBeside(FGroup.IndexOfBeside(FileName)));
    if P = FProject then
      RefreshProjectTree
    else
      SetActiveProject(P);
    DisplayProject(P);
    Exit;
  end;
  if OpensBeside(FileName, Mode) then
  begin
    { its editor shown once it is the active project, with the keyboard }
    P := OpenBeside(FileName, '', False, True);
    if P = nil then
      Exit;
    FPkgs.ShowEditor(P, True);
  end
  else
  begin
    NewGroup := (Mode <> omAddToGroup) or (FGroup.Count = 0);
    if not OtaFileNotification(ofnFileOpening, FileName) then
      Exit;
    { a project opened on its own starts a group of its own (Delphi's ProjectGroup1) }
    if NewGroup and not CloseForProject(FileName, Mode) then
      Exit;
    P := LoadProjectOrSay(FileName);
    if P = nil then
      Exit;
    FGroup.AddLoaded(P);
    if NewGroup then
      FGroup.Modified := False;
    ProjectJoined(FileName, P);
    SetActiveProject(P);
    { the files of the last session of a project opened on its own (Autosave options | Project
      desktop); a project added to the group shows its main form; a package always its editor }
    if not(NewGroup and LoadDesktop) or P.IsPackage then
      DisplayProject(P);
  end;
  AddRecent('RecentProjects', P.FileName);
  UpdateReopenMenu;
end;

function TAppBuilder.ProjectIsOpen(const FileName: string): Boolean;
begin
  Result := (FGroup.LoadedProjectOf(FileName) <> nil) or SameText(FGroup.FileName, FileName);
end;

{ A package opens beside the open group (Delphi's misc project; OpenProject's omOpen, a desktop):
  the group, its projects and files stay as they are; the package is in none of them - the Project
  Manager shows it after the group -, has its package editor (ViewName: the one a desktop gives
  it; Show: shown) and is told to the experts as every project opened. Activate: it becomes the
  active project, as Delphi's THiddenRoot.AddUnboundPackage makes it. nil: not opened (an expert
  refused it, the file cannot be read) }
function TAppBuilder.OpenBeside(const FileName, ViewName: string; Show, Activate: Boolean): TSdProject;
begin
  Result := nil;
  if not OtaFileNotification(ofnFileOpening, FileName) then
    Exit;
  Result := LoadProjectOrSay(FileName);
  if Result = nil then
    Exit;
  FGroup.AddBeside(Result);
  ProjectJoined(FileName, Result);
  FPkgs.ViewOf(Result, True, ViewName);
  if Show then
    FPkgs.ShowEditor(Result);
  if Activate then
    SetActiveProject(Result)
  else
  begin
    RefreshProjectTree;
    { the page shown may be one of its units: code insight works for it then }
    if CodeInsightProject <> FCIProject then
      ConfigureCodeInsight;
  end;
end;

{ Delphi's DisplayProject: the project's main form in the designer (its first unit with a form,
  else its first unit, else its source); a package opens in its package editor, as in Delphi 6 -
  no unit with it -, which takes the keyboard }
procedure TAppBuilder.DisplayProject(P: TSdProject);
var
  I: Integer;
  First: string;
begin
  if P.IsPackage then
  begin
    FPkgs.ShowEditor(P, True);
    Exit;
  end;
  First := '';
  for I := 0 to P.UnitCount - 1 do
    if P.Units[I].HasForm and FileExists(P.Units[I].FileName) then
    begin
      First := P.Units[I].FileName;
      Break;
    end;
  if (First = '') and (P.UnitCount > 0) and FileExists(P.Units[0].FileName) then
    First := P.Units[0].FileName;
  if First = '' then
    First := P.FileName;
  OpenFileView(First, True, True);
end;

{ the project of a breakpoint: the first loaded project whose project file or unit its file is
  (a source breakpoint; a package beside the group too), else the active project - else the first
  loaded one }
function TAppBuilder.BreakpointProject(BP: TDbgBreakpoint): TSdProject;
begin
  Result := nil;
  if BP.Kind = bkSource then
    Result := FGroup.FirstOwnerOf(BP.FileName);
  if Result = nil then
    Result := FProject;
  if Result = nil then
    Result := FGroup.FirstLoaded;
end;

{ the breakpoints into the settings, each into its project's section (BreakpointProject): the
  sections of the loaded projects written anew - Only: that project's alone }
procedure TAppBuilder.SaveProjectBreakpoints(Only: TSdProject);
var
  L, Lines: TStringList;
  I, K: Integer;
  P: TSdProject;
  Section: string;
  Owners: array of TSdProject; // the project of each breakpoint (BreakpointProject), found once
begin
  SyncAllBreakpoints;
  L := TStringList.Create;
  Lines := TStringList.Create;
  try
    FDebug.SaveBreakpoints(L);
    SetLength(Owners, FDebug.BreakpointCount);
    for I := 0 to High(Owners) do
      Owners[I] := BreakpointProject(FDebug.Breakpoint(I));
    for K := 0 to FGroup.AllCount - 1 do
    begin
      P := FGroup.AllProject(K);
      if (P = nil) or ((Only <> nil) and (P <> Only)) then
        Continue;
      Lines.Clear;
      for I := 0 to L.Count - 1 do
        if (I < Length(Owners)) and (Owners[I] = P) then
          Lines.Add(L[I]);
      Section := 'Breakpoints:' + P.FileName;
      Settings.EraseSection(Section);
      for I := 0 to Lines.Count - 1 do
        Settings.WriteString(Section, IntToStr(I), Lines[I]);
    end;
  finally
    Lines.Free;
    L.Free;
  end;
end;

{ P's breakpoints (its section of the settings) join the engine's: a place that has one already
  keeps it (a unit of two projects) }
procedure TAppBuilder.LoadProjectBreakpoints(P: TSdProject);
var
  I: Integer;
  L, Keys: TStringList;
  Section: string;
begin
  if P = nil then
    Exit;
  Section := 'Breakpoints:' + P.FileName;
  L := TStringList.Create;
  Keys := TStringList.Create;
  try
    Settings.ReadSection(Section, Keys);
    for I := 0 to Keys.Count - 1 do
      L.Add(Settings.ReadString(Section, Keys[I], ''));
    if L.Count = 0 then
      Exit;
    SyncAllBreakpoints;
    FDebug.AddBreakpoints(L);
    FDebug.BreakpointsChanged;
  finally
    Keys.Free;
    L.Free;
  end;
end;

{ P leaves: its breakpoints leave the engine - not those whose file another loaded project has
  (they belong to it from now on) }
procedure TAppBuilder.DropProjectBreakpoints(P: TSdProject);
var
  I: Integer;
  BP: TDbgBreakpoint;
  L: TList;
  Changed: Boolean;
begin
  if P = nil then
    Exit;
  Changed := False;
  L := TList.Create;
  try
    for I := FDebug.BreakpointCount - 1 downto 0 do
    begin
      BP := FDebug.Breakpoint(I);
      if BreakpointProject(BP) <> P then
        Continue;
      if BP.Kind = bkSource then
      begin
        FGroup.OwnersOf(BP.FileName, L);
        L.Remove(P);
        if L.Count > 0 then
          Continue;
      end;
      FDebug.Debugger.RemoveBreakpoint(BP);
      Changed := True;
    end;
  finally
    L.Free;
  end;
  if Changed then
    FDebug.BreakpointsChanged;
end;

{ the pages that go with a project that leaves the group: its project file's, its units' that no
  other loaded project has (a form's text goes with its unit), its resources' pages - with a tab or without }
procedure TAppBuilder.ProjectOwnDocs(P: TSdProject; const ProjectFile: string; Docs: TList);
var
  I: Integer;
  D: TWinControl;
  F: string;
  L: TList;
begin
  Docs.Clear;
  L := TList.Create;
  try
    for I := 0 to AllDocCount - 1 do
    begin
      D := AllDoc(I);
      if D is TSdResPage then
      begin
        if SameText(TSdResPage(D).ProjectFile, ProjectFile) then
          Docs.Add(D);
        Continue;
      end;
      if TEditorPage(D).FormOwner <> nil then
        Continue;
      F := TEditorPage(D).FileName;
      if SameText(F, ProjectFile) then
      begin
        Docs.Add(D);
        Continue;
      end;
      if (P = nil) or (P.FindUnit(F) = nil) then
        Continue;
      FGroup.OwnersOf(F, L);
      L.Remove(P);
      if L.Count = 0 then
        Docs.Add(D);
    end;
  finally
    L.Free;
  end;
end;

{ Docs close without a question (it was asked); the page shown, when it goes, makes room for
  the one next to it. False: one stayed (an expert kept its file open) }
function TAppBuilder.CloseProjectDocs(Docs: TList): Boolean;
var
  I: Integer;
  Old, Follower: TWinControl;
begin
  Result := True;
  Old := ActiveDoc;
  Follower := nil;
  if (Old <> nil) and DocGoes(Old, Docs) then
    Follower := FollowingPageOf(Old, Docs, nil);
  { no page comes up on the way: each would be shown only to go }
  FClosingAll := True;
  try
    for I := Docs.Count - 1 downto 0 do
      if DocOpen(TWinControl(Docs[I])) and not CloseDoc(TWinControl(Docs[I]), False) then
        Result := False;
  finally
    FClosingAll := False;
  end;
  if (Old <> nil) and (FDocs.IndexOf(Old) >= 0) then
    { the page shown stays: its tab, after the ones that went }
    FPageTabs.TabIndex := FDocs.IndexOf(Old)
  else if (Follower <> nil) and (FDocs.IndexOf(Follower) >= 0) then
    ActivatePage(Follower)
  else if FDocs.Count > 0 then
    ActivatePage(TWinControl(FDocs[0]));
end;

{ the last project left the group, or the group closed (CloseGroup): no project of the group, the
  views start empty; files that are no project's stay open, and so do the packages beside the
  group - one of them stays the active project }
procedure TAppBuilder.GroupEmptied;
var
  I: Integer;
begin
  { Delphi's package editors go with their packages (their rows point into the projects) }
  for I := 0 to FGroup.Count - 1 do
    FPkgs.Release(FGroup.Project(I));
  { the projects' and the group's modules go (their resources written, notifiers told) }
  FRes.View.Fill(nil);
  OtaModules.ForgetProjects;
  { the projects' scratch folders go, with the units compiled from their copies; what the compiles learnt of the
    files with them }
  for I := 0 to FGroup.Count - 1 do
    FScratch.Forget(FGroup.Projects[I]);
  FUnitCache.Clear;
  if not FGroup.IsBeside(FProject) then
    FProject := nil;
  if not FGroup.IsBeside(FDebugProject) then
    FDebugProject := nil;
  FCIProject := nil;
  FGroup.Clear;
  OtaProjectClosed;
  FRes.Refresh;
  if FProject = nil then
  begin
    FTodo.Table.Caption := '';
    { no project is active: the palette is RAD Studio's own again (C++Builder's samples) }
    if DesignHost <> nil then DesignHost.SetProjectKind(True);
  end;
  { the packages beside the group stay, and the debugger's state with them: their breakpoints, the
    watches, a session of one of them going on (the group's projects took their breakpoints with
    them as they went: ProjectLeaves) }
  ResetViews(FGroup.BesideCount > 0);
  ConfigureCodeInsight;
  UpdateCaption;
  TodoProjectLater;
end;

const
  ResDeskSection = 'D6 Studio Resources'; // the .dsk's section of the resources' pages
  PkgDeskSection = 'D6 Studio Package Editors'; // ... of the package editors and the packages beside the group
  LayoutDeskSection = 'D6 Studio Layout'; // ... of the dock's arrangement, in [Panes]' format (TSdDock.Save)
  FormZoomDeskSection = 'D6 Studio Form Zoom'; // ... of the forms' zooms (FFormZooms)

procedure TAppBuilder.KeepFormZoom(Page: TEditorPage);
begin
  if (FFormZooms <> nil) and Page.HasForm and not Page.Untitled then
    SetFormZoomValue(Page.FileName, Page.DesignZoomText);
end;

function TAppBuilder.FormZoomValue(const FileName: string): string;
var
  I, P: Integer;
begin
  Result := '';
  if (FFormZooms = nil) or (FileName = '') then Exit;
  P := Length(FileName) + 1;
  for I := 0 to FFormZooms.Count - 1 do
    if (Length(FFormZooms[I]) > P) and (FFormZooms[I][P] = '|') and
      SameText(Copy(FFormZooms[I], 1, P - 1), FileName) then
    begin
      Result := Copy(FFormZooms[I], P + 1, MaxInt);
      Exit;
    end;
end;

procedure TAppBuilder.SetFormZoomValue(const FileName, Value: string);
var
  I, P: Integer;
begin
  if (FFormZooms = nil) or (FileName = '') then Exit;
  P := Length(FileName) + 1;
  for I := 0 to FFormZooms.Count - 1 do
    if (Length(FFormZooms[I]) > P) and (FFormZooms[I][P] = '|') and
      SameText(Copy(FFormZooms[I], 1, P - 1), FileName) then
    begin
      FFormZooms[I] := FileName + '|' + Value;
      Exit;
    end;
  FFormZooms.Add(FileName + '|' + Value);
end;

{ the package editors in the desktop - as Delphi keeps each package's window there
  (TPackageFormHandler.SaveModuleForms) -, in a section of D6 Studio's own: per editor view|shown|
  beside|package file, beside 1 for a package open beside the group, which the desktop opens
  again; the view's name keeps its place in the arrangement. Active: such a package when it is the
  active project ([ActiveProject] names the group's) }
procedure TAppBuilder.SavePackageEditors(D: TCustomIniFile);
var
  I, N: Integer;
  V: TSdPackageView;
begin
  N := 0;
  for I := 0 to FPkgs.Views.Count - 1 do
  begin
    V := TSdPackageView(FPkgs.Views[I]);
    if V.Project = nil then
      Continue;
    D.WriteString(PkgDeskSection, 'Editor' + IntToStr(N), Format('%s|%d|%d|%s', [FDock.PanelOf(V).Name,
      Ord(FDock.PanelOf(V).Visible), Ord(FGroup.IsBeside(V.Project)), V.Project.FileName]));
    Inc(N);
  end;
  if N > 0 then
    D.WriteInteger(PkgDeskSection, 'Count', N);
  if FGroup.IsBeside(FProject) then
    D.WriteString(PkgDeskSection, 'Active', FProject.FileName);
end;

{ ... read back: a package of the group gets its editor (shown as it was), a package beside the
  group opens again - the active one as the active project, so that its node opens as a project's
  new in the tree that is active; one whose file is gone is left out }
procedure TAppBuilder.LoadPackageEditors(D: TCustomIniFile);
var
  I: Integer;
  F: TStringList;
  P: TSdProject;
  Active: string;
begin
  Active := D.ReadString(PkgDeskSection, 'Active', '');
  F := TStringList.Create;
  try
    for I := 0 to D.ReadInteger(PkgDeskSection, 'Count', 0) - 1 do
    begin
      F.Text := StringReplace(D.ReadString(PkgDeskSection, 'Editor' + IntToStr(I), ''), '|', #13#10, [rfReplaceAll]);
      if (F.Count < 4) or not FileExistsU(F[3]) then
        Continue;
      P := FGroup.LoadedProjectOf(F[3]);
      if (P = nil) and (F[2] = '1') and (FGroup.IndexOf(F[3]) < 0) then
        OpenBeside(F[3], F[0], F[1] = '1', SameText(F[3], Active))
      else if P <> nil then
      begin
        FPkgs.ViewOf(P, True, F[0]);
        if F[1] = '1' then
          FPkgs.ShowEditor(P);
      end;
    end;
  finally
    F.Free;
  end;
  { one open beside the group already }
  P := FGroup.Beside(FGroup.IndexOfBeside(Active));
  if P <> nil then
    SetActiveProject(P);
end;

{ the desktop file of the open group (Delphi's): <group>.dsk when the group has a file or more than
  one project - a group without a file is ProjectGroup1.dsk in its first project's folder -, else
  the lone project's <project>.dsk; '' without a project }
function TAppBuilder.DesktopFile: string;
begin
  Result := '';
  if FGroup.FileName <> '' then
    Result := ChangeFileExt(FGroup.FileName, '.dsk')
  else if FGroup.Count > 1 then
    Result := ExtractFilePath(FGroup.Projects[0]) + FGroup.Name + '.dsk'
  else if FGroup.Count = 1 then
    Result := ChangeFileExt(FGroup.Projects[0], '.dsk');
end;

{ the project the group's desktop makes the active one (Delphi's [ActiveProject] ActiveProject,
  1-based: 0 none); nil: no desktop, no such project }
function TAppBuilder.DesktopActiveProject: TSdProject;
var
  D: TMemIniFile;
  F: string;
begin
  Result := nil;
  F := DesktopFile;
  if (F = '') or not EnvOptions.AutosaveDesktop or not FileExists(F) then
    Exit;
  try
    D := TMemIniFile.Create(F);
  except
    Exit;
  end;
  try
    Result := FGroup.Project(D.ReadInteger('ActiveProject', 'ActiveProject', 0) - 1);
  finally
    D.Free;
  end;
end;

{ Environment Options | Preferences | Autosave options | Project desktop: the open files - of every
  project of the group -, the active one, the caret and the view of each, the active project, in
  the group's desktop file (DesktopFile; Delphi's sections), the resources' pages, the package
  editors and the arrangement of the dock's views, as Delphi 6's desktop keeps its windows; Desktop
  and symbols adds the watches. A debug session has ended before (CloseGroup: StopDebugNow), so the
  arrangement is the one before the debug desktop }
procedure TAppBuilder.SaveDesktop;
var
  D: TMemIniFile;
  I, N, Place: Integer;
  P: TEditorPage;
  RP: TSdResPage;
  L: TStringList;
  V: string;

  { an untitled file and a file of an expert's file system cannot be opened again; a page without a tab was not
    opened by the user }
  function Reopens(Page: TEditorPage): Boolean;
  begin
    Result := not Page.Untitled and (Page.FileSystem = '') and (FBehind.IndexOf(Page) < 0);
  end;

begin
  if (FGroup.Count = 0) or not EnvOptions.AutosaveDesktop or (DesktopFile = '') then
    Exit;
  { a desktop file another program has locked: not saved (the project still closes) }
  try
    D := TMemIniFile.Create(DesktopFile);
  except
    Exit;
  end;
  L := TStringList.Create;
  try
    D.Clear;
    { the Project Manager's active project, 1-based (Delphi's SaveProjectManagerStates) }
    D.WriteInteger('ActiveProject', 'ActiveProject', FGroup.IndexOfProject(FProject) + 1);
    N := 0;
    { the files in the order of their tabs (FPages follows them), which Delphi's tabs take too }
    for I := 0 to FPages.Count - 1 do
    begin
      P := Pages[I];
      KeepFormZoom(P);
      if not Reopens(P) then
        Continue;
      V := 'View' + IntToStr(N);
      D.WriteString('Modules', 'Module' + IntToStr(N), P.FileName);
      D.WriteString(V, 'Module', P.FileName);
      D.WriteInteger(V, 'CursorX', P.Editor.CaretCol + 1);
      D.WriteInteger(V, 'CursorY', P.Editor.CaretLine + 1);
      D.WriteBool(V, 'DesignView', P.DesignView);
      D.WriteInteger('EditWindow0', 'View' + IntToStr(N), N);
      if P = ActivePage then
        D.WriteInteger('EditWindow0', 'CurrentView', N);
      Inc(N);
    end;
    D.WriteInteger('Modules', 'Count', N);
    D.WriteInteger('EditWindow0', 'ViewCount', N);
    { the resources' pages: a section of D6 Studio's own (Delphi reads none of it) - per page
      hex|project file|key, and its place among the pages saved (Tab<n>: the files and these in
      the order of the tabs), so that it comes back between the files }
    N := 0;
    Place := 0;
    for I := 0 to FDocs.Count - 1 do
      if TObject(FDocs[I]) is TSdResPage then
      begin
        RP := TSdResPage(FDocs[I]);
        D.WriteString(ResDeskSection, 'Page' + IntToStr(N), Format('%d|%s|%s', [Ord(RP.EditorKind = reHex),
          RP.ProjectFile, RP.Key]));
        D.WriteInteger(ResDeskSection, 'Tab' + IntToStr(N), Place);
        if RP = ActiveDoc then
          D.WriteInteger(ResDeskSection, 'Current', N);
        Inc(N);
        Inc(Place);
      end
      else if Reopens(TEditorPage(FDocs[I])) then
        Inc(Place);
    if N > 0 then
      D.WriteInteger(ResDeskSection, 'Count', N);
    SavePackageEditors(D);
    { the forms' zooms, open and closed: a section of D6 Studio's own }
    if FFormZooms.Count > 0 then
      SaveIniList(D, FormZoomDeskSection, FFormZooms);
    FDock.Save(D, LayoutDeskSection);
    if EnvOptions.DesktopSymbols then
    begin
      FDebug.GetWatches(L);
      D.WriteInteger('Watches', 'Count', L.Count);
      for I := 0 to L.Count - 1 do
      begin
        D.WriteString('Watches', 'Watch' + IntToStr(I), L[I]);
        { D6 Studio's own key beside Delphi 6's value, which stays as Delphi 6 reads it }
        if L.Objects[I] <> nil then D.WriteBool('Watches', 'NoVisualizer' + IntToStr(I), True);
      end;
    end;
    try
      D.UpdateFile;
      OtaFileNotification(ofnProjectDesktopSave, D.FileName);
    except
      ReportCaughtError('project desktop ' + ExtractFileName(D.FileName) + ' saved');
    end;
  finally
    L.Free;
    D.Free;
  end;
end;

function TAppBuilder.LoadDesktop: Boolean;
var
  D: TMemIniFile;
  I, N, Cur, K, Base, Place: Integer;
  P: TEditorPage;
  RP: TSdResPage;
  Active, Last: TWinControl;
  R: TSdResources;
  It: TSdResItem;
  Own, Hex: Boolean;
  L: TStringList;
  V, F: string;
begin
  Result := False;
  if (FGroup.Count = 0) or not EnvOptions.AutosaveDesktop or (DesktopFile = '') or
    not FileExists(DesktopFile) then
    Exit;
  { a desktop file that cannot be read (another program has it locked): the project opens as
    without one }
  try
    D := TMemIniFile.Create(DesktopFile);
  except
    Exit;
  end;
  OtaFileNotification(ofnProjectDesktopLoad, D.FileName);
  L := TStringList.Create;
  FReopenBatch := True; // the files' Reopen entries: the menus once, at the end
  Inc(FNavLock); // the files of the last session are no jumps
  try
    { the arrangement first, as at the start: the package editors and the experts' views it names keep their places
      for what opens next. A desktop without one (Delphi 6's, an earlier version's) leaves the arrangement as it is }
    if D.SectionExists(LayoutDeskSection) then
    begin
      LoadArrangement(LayoutDeskSection, D);
      FDesktops.ShowUnnamed;
    end;
    { the forms' zooms before the files: each page takes its form's as it opens (AdoptPage) }
    LoadIniList(D, FormZoomDeskSection, FFormZooms);
    N := D.ReadInteger('Modules', 'Count', 0);
    Cur := D.ReadInteger('EditWindow0', 'CurrentView', -1);
    Active := nil;
    Last := nil;
    Base := FDocs.Count; // the desktop's pages come after these, in the order saved
    { each file opened in the view it had, hidden: only the page shown at the end comes up (ActivatePage - the
      views that follow the page shown, the experts' ViewActivated, code insight's project), as Delphi 6's desktop
      activates one view }
    for I := 0 to N - 1 do
    begin
      V := 'View' + IntToStr(I);
      F := D.ReadString(V, 'Module', D.ReadString('Modules', 'Module' + IntToStr(I), ''));
      if (F = '') or not FileExistsU(F) then
        Continue;
      P := OpenFileView(F, D.ReadBool(V, 'DesignView', False), False);
      if P = nil then
        Continue;
      Result := True;
      { CursorX is the editor's column (SaveDesktop: CaretCol, tabs expanded), not a byte's }
      if P.CodeView then
        P.Editor.GotoLineCol(D.ReadInteger(V, 'CursorY', 1) - 1, D.ReadInteger(V, 'CursorX', 1) - 1);
      if I = Cur then
        Active := P;
      Last := P;
    end;
    { the resources' pages (SaveDesktop): one whose resource is not there any more is not opened }
    N := D.ReadInteger(ResDeskSection, 'Count', 0);
    Cur := D.ReadInteger(ResDeskSection, 'Current', -1);
    for I := 0 to N - 1 do
    begin
      V := D.ReadString(ResDeskSection, 'Page' + IntToStr(I), '');
      K := Pos('|', V);
      Hex := Copy(V, 1, K - 1) = '1';
      V := Copy(V, K + 1, MaxInt);
      K := Pos('|', V);
      F := Copy(V, 1, K - 1);
      V := Copy(V, K + 1, MaxInt);
      if (K = 0) or not FileExistsU(F) then
        Continue;
      RP := nil;
      R := FRes.ResourcesOf(F, Own);
      try
        It := R.FindKey(V);
        if It <> nil then
          RP := FRes.OpenPage(R, It, Hex);
      except
        RP := nil;
      end;
      if Own then
        R.Free;
      if RP = nil then
        Continue;
      Result := True;
      { back to its place between the files (a desktop of before has none: the page comes last) }
      Place := D.ReadInteger(ResDeskSection, 'Tab' + IntToStr(I), -1);
      if Place >= 0 then
        MoveDoc(RP, Base + Place);
      if I = Cur then
        Active := RP;
      Last := RP;
    end;
    { the experts' form notifiers told of each form opened in its designer (FormActivated), in the pages' order, before
      the page shown comes up - as Delphi 6 tells them of every form its desktop shows, then activates one view }
    for I := Base to FDocs.Count - 1 do
      if (TObject(FDocs[I]) is TEditorPage) and TEditorPage(FDocs[I]).DesignView then
        OtaModules.DesignShown(TEditorPage(FDocs[I]));
    { without a current page the last one opened, which came up last when each did }
    if Active = nil then
      Active := Last;
    if Active <> nil then
    begin
      ActivatePage(Active);
      { the designer takes the focus, as OpenFileView gives it }
      if (Active is TEditorPage) and TEditorPage(Active).DesignView then
        TEditorPage(Active).ShowDesign(True);
    end;
    LoadPackageEditors(D);
    if EnvOptions.DesktopSymbols and D.SectionExists('Watches') then
    begin
      for I := 0 to D.ReadInteger('Watches', 'Count', 0) - 1 do
        L.AddObject(D.ReadString('Watches', 'Watch' + IntToStr(I), ''),
          TObject(Ord(D.ReadBool('Watches', 'NoVisualizer' + IntToStr(I), False))));
      FDebug.SetWatches(L);
    end;
  finally
    Dec(FNavLock);
    L.Free;
    D.Free;
    FReopenBatch := False;
    if FReopenStale then
      UpdateReopenMenu;
  end;
end;

{ Delphi's Project Manager (SdProjectManager): the group (ProjectGroup1 until it has a file), its
  projects in their order and the packages beside it - the active one in bold - with their units
  (the other projects are read from their files for that); the package editors and the Resources
  view with it }
procedure TAppBuilder.RefreshProjectTree;
begin
  FFormMapStale := True; // the projects or their units changed
  try
    FProjView.ShowGroup(FProject);
    if FFileExp <> nil then
      FFileExp.ProjectChanged;
    if FData <> nil then
      FData.Explorer.ProjectChanged;
  finally
    FPkgs.RefreshViews;
    if FRes.Panel.Showing then
      FRes.Refresh;
  end;
end;

{ File | Open Project with a .bpg: every project of it loaded (Delphi's TWorkspace) - one that is
  not there or cannot be read leaves the group with Delphi's message (the group is modified
  then), one an expert refuses stays in it closed. The experts are told of the group's file and
  of each project as of every file opened (they may refuse them). The group's desktop (<group>.dsk)
  opens its files and names the active project; without one the last project loaded is the active
  one (Delphi's) and shows its main form (DisplayProject). }
procedure TAppBuilder.OpenProjectGroup(const FileName: string);
var
  I: Integer;
  P, Last: TSdProject;
  F, Why: string;
begin
  if not FileExistsU(FileName) then
  begin
    MessageBox(Handle, PChar('Project group not found: ' + FileName), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  if not OtaFileNotification(ofnFileOpening, FileName) or not ConfirmSaveGroup or not CloseGroup then
    Exit;
  ResetViews;
  FGroup.Load(FileName);
  AddRecent('RecentProjects', FileName);
  UpdateReopenMenu;
  OtaFileNotification(ofnFileOpened, FileName);
  Last := nil;
  I := 0;
  while I < FGroup.Count do
  begin
    F := FGroup.Projects[I];
    if not FileExistsU(F) then
    begin
      MessageBox(Handle, PChar(Format('Unable to locate project %s.  The project reference has been removed ' +
        'from the project group.', [F])), AppTitle, MB_OK or MB_ICONERROR);
      FGroup.Delete(I);
      Continue;
    end;
    if OtaFileNotification(ofnFileOpening, F) then
    begin
      P := LoadProjectFile(F, Why);
      if P = nil then
      begin
        MessageBox(Handle, PChar(Format('%s'#13#10#13#10'Unable to create project %s. This project will be ' +
          'removed from the project group.', [Why, F])), AppTitle, MB_OK or MB_ICONERROR);
        FGroup.Delete(I);
        Continue;
      end;
      FGroup.SetProject(I, P);
      ProjectJoined(F, P);
      Last := P;
    end;
    Inc(I);
  end;
  if Last = nil then
  begin
    RefreshProjectTree;
    Exit;
  end;
  { the active project: the group desktop's (Delphi's [ActiveProject]), else the last one loaded -
    Delphi activates each project as it joins the group; the files and the package editors: the
    desktop's - without one (Autosave options | Project desktop off, a group never closed) the
    active project's main form, as a project opened on its own shows it -, and the active
    package's editor }
  P := DesktopActiveProject;
  if P = nil then
    P := Last;
  SetActiveProject(P);
  if not LoadDesktop and not P.IsPackage then
    DisplayProject(P);
  if P.IsPackage then
    FPkgs.ShowEditor(P);
end;

{ a group of more than one project, or one saved before, that has changed: Delphi's question }
function TAppBuilder.ConfirmSaveGroup: Boolean;
begin
  Result := True;
  if not FGroup.Modified or ((FGroup.Projects.Count < 2) and (FGroup.FileName = '')) then
    Exit;
  case MessageBox(Handle, PChar(Format('Save changes to project group %s?', [FGroup.Name])), AppTitle,
    MB_YESNOCANCEL or MB_ICONQUESTION) of
    IDYES:
      Result := SaveGroup(FGroup.FileName = '');
    IDNO:
      FGroup.Modified := False;
  else
    Result := False;
  end;
end;

{ Save Project Group (As): the .bpg (asked for when AskName or when it has no file yet) }
function TAppBuilder.SaveGroup(AskName: Boolean): Boolean;
var
  F, OldKey: string;
begin
  F := FGroup.FileName;
  if AskName or (F = '') then
  begin
    if F = '' then
    begin
      F := 'ProjectGroup1.bpg';
      if FProject <> nil then
        F := FProject.Dir + F;
    end;
    Result := AskSaveName('Save Project Group As', 'Project groups (*.bpg)|*.bpg', 'bpg', F);
    if not Result then
      Exit;
  end;
  OldKey := OtaModules.GroupKey;
  FGroup.Save(F);
  { the group's Open Tools API module follows the new name, as Delphi's workspace (ModuleRenamed) }
  if not SameText(OldKey, OtaModules.GroupKey) then
    OtaModules.Renamed(OldKey, OtaModules.GroupKey);
  AddRecent('RecentProjects', F);
  UpdateReopenMenu;
  RefreshProjectTree;
  Result := True;
end;

{ another project of the group or a package beside it becomes the active one (Delphi's Activate, a
  double click on its node, IOTAProjectGroup.SetActiveProject): SetActiveProject - the files stay.
  A closed project is loaded again first (the experts are told of it as of a project opened). }
procedure TAppBuilder.ActivateProject(const FileName: string);
var
  P: TSdProject;
  Idx: Integer;
begin
  if (FProject <> nil) and SameText(FProject.FileName, FileName) then
    Exit;
  Idx := FGroup.IndexOf(FileName);
  if Idx < 0 then
  begin
    { a package beside the group }
    P := FGroup.Beside(FGroup.IndexOfBeside(FileName));
    if P <> nil then
      SetActiveProject(P);
    Exit;
  end;
  P := FGroup.Project(Idx);
  if P = nil then
    P := LoadGroupProject(FileName, Idx);
  if P <> nil then
    SetActiveProject(P);
end;

{ the closed project Idx of the group, FileName, loaded again - the experts are told of it as of a
  project opened; nil: a compile runs, its file is gone (said), it cannot be read (said) }
function TAppBuilder.LoadGroupProject(const FileName: string; Idx: Integer): TSdProject;
begin
  Result := nil;
  if CompileBusy then
    Exit;
  if not FileExistsU(FileName) then
  begin
    MessageBox(Handle, PChar('Project not found: ' + FileName), AppTitle, MB_OK or MB_ICONERROR);
    Exit;
  end;
  if not OtaFileNotification(ofnFileOpening, FileName) then
    Exit;
  Result := LoadProjectOrSay(FileName);
  if Result = nil then
    Exit;
  FGroup.SetProject(Idx, Result);
  ProjectJoined(FileName, Result);
end;

{ the Project Manager's Package Editor: the package FileName's editor, the package loaded first when it
  is a closed one of the group - it is not activated }
procedure TAppBuilder.ShowGroupPackage(const FileName: string);
var
  P: TSdProject;
begin
  P := FGroup.LoadedProjectOf(FileName);
  if (P = nil) and (FGroup.IndexOf(FileName) >= 0) then
    P := LoadGroupProject(FileName, FGroup.IndexOf(FileName));
  if (P <> nil) and P.IsPackage then
    FPkgs.ShowEditor(P, True);
end;

{ Project | Add Existing Project: a .dpr or .dpk into the group, active }
procedure TAppBuilder.AddExistingProject;
var
  F: string;
begin
  if AskProjectFile(False, F) then
    OpenProject(F, omAddToGroup);
end;

{ Project | Add New Project: Delphi's New Items, the project it makes joins the group }
procedure TAppBuilder.AddNewProject;
begin
  FNewProjectMode := omAddToGroup;
  try
    FileNewCommand.Execute;
  finally
    FNewProjectMode := omOpen;
  end;
end;

{ Remove Project (Delphi's TProjectManager.RemoveTarget, TWorkspace.RemoveTarget): the project
  leaves the group, its files stay on the disk. Ask: Delphi's question first (the Project
  Manager's; an expert's IOTAProjectGroup.RemoveProject is not asked). Refused while a compile
  runs and while its program is debugged. Its own pages close (ProjectOwnDocs) - unsaved ones are
  asked about once, as Delphi asks "Save changes to project X?" (No lets their changes go, Cancel
  keeps everything) -, the experts may keep it (ofnFileClosing); its breakpoints go into its
  section and leave the engine unless another project has their file, its Open Tools API module
  goes. The active project leaves: the group's first project becomes the active one (Delphi's
  ActivateNextTarget). }
{ Keep: the project stays loaded beside the group (ProjectUnbinds) }
procedure TAppBuilder.RemoveGroupProject(const FileName: string; Ask: Boolean; Keep: Boolean);
begin
  if Keep then
    ProjectUnbinds(FileName)
  else
    ProjectLeaves(FileName, True, Ask);
end;

{ Delphi 6's IOTAProjectGroup.RemoveProject (measured): out of the group, the project stays a module -
  owned by no module, as a project beside the group is -, its units' pages closed (each unsaved one
  asked about); its own source and its Open Tools API module stay (an expert's reference too), its
  CloseModule closes it. A closed project of the group just goes }
procedure TAppBuilder.ProjectUnbinds(const FileName: string);
var
  Idx, I: Integer;
  P, Next: TSdProject;
  Docs: TList;
  WasActive: Boolean;
begin
  Idx := FGroup.IndexOf(FileName);
  if Idx < 0 then
    Exit;
  P := FGroup.Project(Idx);
  if P = nil then
  begin
    ProjectLeaves(FileName, True, False);
    Exit;
  end;
  if CompileBusy then
    Exit;
  Docs := TList.Create;
  try
    ProjectOwnDocs(P, FileName, Docs);
    for I := Docs.Count - 1 downto 0 do
      if (TObject(Docs[I]) is TEditorPage) and SameText(TEditorPage(Docs[I]).FileName, FileName) then
        Docs.Delete(I);
    for I := 0 to Docs.Count - 1 do
      if not ConfirmSave(TWinControl(Docs[I])) then
        Exit;
    CloseProjectDocs(Docs);
  finally
    Docs.Free;
  end;
  WasActive := P = FProject;
  FGroup.ExtractProject(Idx);
  FGroup.AddBeside(P);
  if FGroup.Count = 0 then
    GroupEmptied;
  if WasActive then
  begin
    Next := FGroup.FirstLoaded;
    if Next <> nil then
      SetActiveProject(Next);
  end;
  RefreshProjectTree;
end;

{ IOTAModule.CloseModule of a project (Delphi's TCustomProject.HideOrClose): refused while its
  program is debugged; its own pages close (ProjectOwnDocs), each unsaved one asked about - a
  Cancel keeps everything -, the experts may keep it (ofnFileClosing); its breakpoints go into its
  section and leave the engine unless another project has their file, its Open Tools API module
  goes. It stays in the group closed (its node grey); Activate loads it again. A package beside the
  group goes (its package editor closed too). }
function TAppBuilder.CloseGroupProject(const FileName: string; Force: Boolean): Boolean;
begin
  Result := ProjectLeaves(FileName, False, False, Force);
end;

{ the two ways a project leaves (RemoveGroupProject, CloseGroupProject): Remove - out of the group,
  Delphi's question first when Ask, its unsaved pages asked about once; else closed in the group,
  each unsaved page asked about - a package beside the group closes so (Delphi's HideOrClose of a
  misc project) and goes; Force: no page asked about (Delphi 6's CloseModule(True): measured). Then
  the experts, its breakpoints, its pages (CloseProjectDocs) and ProjectGoes. Activate (always with
  Remove): the active project leaving, the group's first loaded one becomes active - the Project
  Manager's Remove and a closed package editor do so in Delphi 6, an expert's CloseModule does not.
  True: it went - closed: also when it was closed already }
function TAppBuilder.ProjectLeaves(const FileName: string; Remove, Ask, Force, Activate: Boolean): Boolean;
var
  Idx, I: Integer;
  P: TSdProject;
  Docs: TList;
  Unsaved: Boolean;
begin
  Result := False;
  if FileName = '' then
    Exit;
  Activate := Activate or Remove;
  Idx := FGroup.IndexOf(FileName);
  if Idx >= 0 then
    P := FGroup.Project(Idx)
  else
  begin
    P := FGroup.Beside(FGroup.IndexOfBeside(FileName));
    if P = nil then
      Exit;
    Remove := False;
  end;
  if not Remove and (P = nil) then
  begin
    Result := True;
    Exit;
  end;
  if CompileBusy then
    Exit;
  if (P <> nil) and (P = FDebugProject) and FDebug.Active then
  begin
    MessageBox(Handle, PChar(Format('Cannot close %s while it is running', [ExtractFileName(FileName)])), AppTitle,
      MB_OK or MB_ICONERROR);
    Exit;
  end;
  if Remove and Ask and (MessageBox(Handle, PChar(Format('Are you sure you want to remove %s from the project group?',
    [FGroup.Target(Idx)])), 'Confirm', MB_YESNO or MB_ICONQUESTION) <> IDYES) then
    Exit;
  Docs := TList.Create;
  try
    ProjectOwnDocs(P, FileName, Docs);
    if Remove and not Force then
    begin
      Unsaved := (P <> nil) and P.OptionsModified;
      for I := 0 to Docs.Count - 1 do
        if DocModified(TWinControl(Docs[I])) then
          Unsaved := True;
      if Unsaved then
        case AskSaveProject(FileName) of
          IDYES:
            begin
              for I := 0 to Docs.Count - 1 do
                if DocModified(TWinControl(Docs[I])) and not SaveDoc(TWinControl(Docs[I])) then
                  Exit;
              if (P <> nil) and P.OptionsModified and not SaveProjectOptions(P) then
                Exit;
            end;
          IDNO: ;
        else
          Exit;
        end;
    end
    else if not Force then
    begin
      for I := 0 to Docs.Count - 1 do
        if not ConfirmSave(TWinControl(Docs[I])) then
          Exit;
      if not ConfirmSaveOptions(P) then
        Exit;
    end;
    if not OtaFileNotification(ofnFileClosing, FileName) then
      Exit;
    if P <> nil then
    begin
      { options still modified were let go: No, or Force }
      P.DiscardOptions;
      SaveProjectBreakpoints(P);
      DropProjectBreakpoints(P);
    end;
    CloseProjectDocs(Docs);
  finally
    Docs.Free;
  end;
  ProjectGoes(FileName, Remove, Activate);
  Result := True;
end;

{ a project goes (its pages and breakpoints taken care of): the views that show it let go, its Open
  Tools API module goes; a project of the group: Remove - out of the group, else it stays in it
  closed; a package beside the group: out of that list. The last project of the group went: as
  when the group closes, the files that were no project's stay open and so do the packages beside
  it. The active project gone with Activate: the group's first loaded project becomes the active
  one (Delphi's ActivateNextTarget), else the first package beside the group; without it none is
  active, as after Delphi 6's TCustomProject.HideOrClose of an expert's CloseModule }
procedure TAppBuilder.ProjectGoes(const FileName: string; Remove, Activate: Boolean);
var
  Idx, BesideIdx: Integer;
  P, Next: TSdProject;
  WasActive, WasCI: Boolean;
begin
  Idx := FGroup.IndexOf(FileName);
  BesideIdx := FGroup.IndexOfBeside(FileName);
  if Idx >= 0 then
    P := FGroup.Project(Idx)
  else if BesideIdx >= 0 then
    P := FGroup.Beside(BesideIdx)
  else
    Exit;
  FPkgs.Release(P);
  if (P <> nil) and (FRes.View.Project = P) then
    FRes.View.Fill(nil);
  OtaModules.ForgetProject(FileName);
  FScratch.Forget(FileName);
  WasCI := (P <> nil) and (FCIProject = P);
  if WasCI then
    FCIProject := nil;
  WasActive := (P <> nil) and (P = FProject);
  if WasActive then
  begin
    FProject := nil;
    FGroup.Active := nil;
  end;
  { FileName may go with its entry }
  if Idx < 0 then
    FGroup.DeleteBeside(BesideIdx)
  else if Remove then
    FGroup.Delete(Idx)
  else
    FGroup.SetProject(Idx, nil);
  if (Idx >= 0) and (FGroup.Count = 0) then
    GroupEmptied
    { code insight worked for the project that went: for the page shown's now }
  else if WasCI then
    ConfigureCodeInsight;
  if WasActive and Activate then
    Next := FGroup.FirstLoaded
  else
    Next := nil;
  if Next <> nil then
    SetActiveProject(Next)
  else
  begin
    { none is active: the active project was closed, or no project is loaded any more }
    if WasActive then
    begin
      { no project of that language is active: the palette is RAD Studio's own again }
      if DesignHost <> nil then DesignHost.SetProjectKind(True);
      UpdateCaption;
      TodoProjectLater;
    end;
    RefreshProjectTree;
  end;
end;

{ Project | Compile / Build All Projects: each project of the group in its order (as the editor
  has its files); the first that fails ends it. A closed project is read for its compile. }
function TAppBuilder.CompileAllProjects(Build: Boolean): Boolean;
const
  Commands: array[Boolean] of string = (
    'Compile All Projects',
    'Build All Projects'
  );
  Done: array[Boolean] of string = (
    'compiled',
    'built'
  );
var
  I: Integer;
  P: TSdProject;
  Temp, Batch: Boolean;
begin
  Result := True;
  Batch := BeginCompileBatch(FGroup.Count);
  try
    for I := 0 to FGroup.Count - 1 do
    begin
      P := GroupProject(I, Temp);
      if P = nil then
        Result := False
      else
        try
          Result := CompileProject(P, Build, False, False, False);
        finally
          if Temp then
            P.Free;
        end;
      if not Result then
        Exit;
    end;
  finally
    EndCompileBatch(Batch);
  end;
  CompileBatchSucceeded(Batch, Commands[Build], Format('All %d projects of %s were %s without errors.',
    [FGroup.Count, FGroup.Name, Done[Build]]));
end;

function TAppBuilder.BeginCompileBatch(Count: Integer): Boolean;
begin
  Result := Count > 1;
  if Result then
    Inc(FCompileBatch);
end;

procedure TAppBuilder.EndCompileBatch(Batch: Boolean);
begin
  if Batch and (FCompileBatch > 0) then
    Dec(FCompileBatch);
end;

procedure TAppBuilder.CompileBatchSucceeded(Batch: Boolean; const Command, Text: string);
begin
  if Batch and (FCompileBatch = 0) then
    MessageBox(Handle, PChar(Text), PChar(Command), MB_OK or MB_ICONINFORMATION);
end;

{ a double click (or Enter) in the Project Manager on its chosen node: a project - of the group or a package beside
  it - the active one's source, another one is activated (Delphi's); a unit or a resource script opened; the group's
  node, Requires: nothing. The view's Activate and Open, their states made current first (the click may have changed
  the selection since the last idle) }
procedure TAppBuilder.ProjViewOpen(Sender: TObject; Node: TTreeNode);
var
  A: TAction;
begin
  A := nil;
  if FProjView.IsProjectNode(Node) then
  begin
    if (FProject <> nil) and SameText(FProjView.SelectedProject, FProject.FileName) then
      OpenFile(FProject.FileName, True)
    else
      A := FProjView.aActivateProject;
  end
  else if Node.Data <> nil then
    A := FProjView.aPMOpenFile;
  if A <> nil then
  begin
    UpdateActionStates;
    A.Execute;
  end;
end;

{ the project code insight works for (Delphi's kibitz compile, Pascodcmplt.DoKibitzCompile): the
  page shown's - the active project when the file is one of its, else the first project of the
  group whose file it is -, else the active project }
function TAppBuilder.CodeInsightProject: TSdProject;
var
  P: TEditorPage;
begin
  Result := FProject;
  P := ActivePage;
  if P = nil then
    Exit;
  if P.FormOwner <> nil then
    P := P.FormOwner;
  Result := FGroup.ProjectForFile(P.FileName);
end;

{ code insight's search path and unit list: those of CodeInsightProject (FCIProject) }
procedure TAppBuilder.ConfigureCodeInsight;
var
  P: TSdProject;
  Changed: Boolean;
begin
  P := CodeInsightProject;
  { another project: its units resolve names otherwise - its own Code Lens counts and completion index }
  Changed := P <> FCIProject;
  if Changed then
    UseCIState(P);
  FCIProject := P;
  { the project's conditional defines (Project | Options | Directories/Conditionals), as dcc32 gets them - the code
    they make active is the code that is read and checked (Error Insight) -, the path and the units' files }
  SdBuildRun.ConfigureCodeInsight(FCodeInsight, P);
  { completion's names of the units on the paths: read while the IDE is idle, before the first list wants them }
  if Changed and (P <> nil) then
    SweepUnitIndex(P.FileName);
  UpdatePaletteFilter(P);
end;

{ the palette of the forms of project P (the page shown's): an Android program's offers only the components its
  runtime has, and its forms show no form positioner (a window's place on Windows' screen) }
procedure TAppBuilder.UpdatePaletteFilter(P: TSdProject);
var
  Android, Changed: Boolean;
  L, B: TStringList;
  I: Integer;
begin
  Android := IsAndroid(P);
  if Android = FPaletteAndroid then
    Exit;
  FPaletteAndroid := Android;
  DesignEnv.AndroidForms := Android;
  for I := 0 to FPages.Count - 1 do
    if Pages[I].Designer <> nil then
      Pages[I].Designer.UpdateHelpers;
  if Android then
  begin
    L := TStringList.Create;
    B := TStringList.Create;
    try
      AndroidComponentClasses(AndroidRtlDir, L);
      AndroidComponentBases(B);
      Changed := SetPaletteOnly(L, B);
    finally
      B.Free;
      L.Free;
    end;
  end
  else
    Changed := SetPaletteOnly(nil);
  if Changed then
    FPalette.PaletteChanged;
end;

{ the Code Lens counts and the completion index of project P (nil: none) in use: kept from when its files were
  shown last - their entries are checked by their stamps as they are used -, else new ones }
procedure TAppBuilder.UseCIState(P: TSdProject);
var
  Key: string;
  K: Integer;
  S: TCIProjectState;
begin
  if P <> nil then
    Key := AnsiUpperCase(P.FileName)
  else
    Key := '';
  K := FCIStates.IndexOf(Key);
  if K >= 0 then
  begin
    S := TCIProjectState(FCIStates.Objects[K]);
    FCIStates.Delete(K);
  end
  else
  begin
    S := TCIProjectState.Create;
    S.Lens := TLensCache.Create(FCodeInsight);
    S.Lens.OnFiles := FRefs.RefactorFiles;
    S.Lens.OnStamp := LensStamp;
    S.Index := TUnitIndex.Create(FCodeInsight);
    S.Index.OnStamp := LensStamp;
    S.Index.OnOpenFiles := OpenPageFiles;
  end;
  if FCIStates.Count > 0 then
    TCIProjectState(FCIStates.Objects[0]).LastUsed := GetTickCount;
  FCIStates.InsertObject(0, Key, S);
  TrimCIStates;
  FLensCache := S.Lens;
  FUnitIndex := S.Index;
  UnitIndexTimer.Enabled := FUnitIndex.Busy;
end;

{ the states of other projects go - one over MaxCIStates (the least recently used first), one not used for
  CIStateIdleMs, one of a project no longer loaded - but the one in use }
procedure TAppBuilder.TrimCIStates;
const
  MaxCIStates = 3;
  CIStateIdleMs = 180000;
var
  I: Integer;
begin
  for I := FCIStates.Count - 1 downto 1 do
    if (I >= MaxCIStates) or (GetTickCount - TCIProjectState(FCIStates.Objects[I]).LastUsed >= CIStateIdleMs) or
      ((FCIStates[I] <> '') and (FGroup.LoadedProjectOf(FCIStates[I]) = nil)) then
    begin
      FCIStates.Objects[I].Free;
      FCIStates.Delete(I);
    end;
end;

{ the files of the open pages }
procedure TAppBuilder.OpenPageFiles(Files: TStrings);
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do
    Files.Add(Pages[I].FileName);
end;

function TAppBuilder.CIGetSource(const FileName: string; var Source: string): Boolean;
var
  P: TEditorPage;
  I: Integer;
begin
  { called on the UI thread only: the engine is never used from a worker here }
  P := FindPage(FileName);
  Result := P <> nil;
  if Result then
    Source := P.GetSource
    { a refactoring reads the files it reaches as the editor would: offsets of their decoded texts }
  else if (FRefs.Files <> nil) and (FRefs.Files.IndexOf(FileName) >= 0) then
    Result := FRefs.RefGetSource(FileName, Source)
  else
  begin
    { a C++ form's header is a second text of its page: the C++ index must see the editor's
      version of it, unsaved changes too (it is not a page of its own) }
    for I := 0 to FPages.Count - 1 do
      if SameText(Pages[I].HeaderFile, FileName) and Pages[I].HeaderTextForInsight(Source) then
      begin
        Result := True;
        Break;
      end;
  end;
end;

{ Error Insight's C++ check finished: the page asks for its result again (the marks are put there) }
procedure TAppBuilder.CppDiagReady(const FileName: string);
var
  P: TEditorPage;
begin
  P := FindPage(FileName);
  if P <> nil then
    P.RefreshErrors;
end;

{ the units of the components placed on an open page's form since its last save, which the save
  or a compile puts into its uses clause (TEditorPage.AddPlacedUnits): code insight counts them in
  its scope already - no Error Insight error for a placed component's class before the save }
procedure TAppBuilder.CIGetPendingUses(const FileName: string; Units: TStrings);
var
  P: TEditorPage;
begin
  P := FindPage(FileName);
  if P <> nil then
    P.PlacedUnitNames(Units);
end;

{ the first BaseN that is no unit of the project, no open page and no file in the project's
  folder - or in Dir, the folder of a project that does not exist yet (New Application, also
  while another project of the group is the active one) }
function TAppBuilder.UniqueUnitName(const Base: string; const Dir: string = ''; const Ext: string = '.pas'): string;
var
  I: Integer;
  D: string;
begin
  D := Dir;
  if (D = '') and (FProject <> nil) then
    D := FProject.Dir;
  I := 1;
  repeat
    Result := Base + IntToStr(I);
    Inc(I);
  until ((FProject = nil) or (FProject.FindUnitByName(Result) = nil)) and
    ((D = '') or not(FileExists(D + Result + Ext) or FileExists(D + Result + '.dfm'))) and
    (FindPage(Result + Ext) = nil);
end;

{ a form, data module or frame of the project has this name }
function TAppBuilder.RootNameUsed(const Name: string): Boolean;
var
  K: Integer;
begin
  Result := True;
  if FProject <> nil then
    for K := 0 to FProject.UnitCount - 1 do
      if SameText(FProject.Units[K].FormName, Name) then
        Exit;
  Result := False;
end;

function TAppBuilder.UniqueRootName(const Base: string): string;
var
  I: Integer;
begin
  I := 1;
  repeat
    Result := Base + IntToStr(I);
    Inc(I);
  until not RootNameUsed(Result);
end;

{ ---------------------------------------------------------------- build / run }

procedure TAppBuilder.AddMessage(const Text: string; Obj: TObject);
begin
  MessageList.Items.AddObject(Text, Obj);
  MessageList.TopIndex := MessageList.Items.Count - 1;
end;

{ P a floating window of its own, its content AWidth x AHeight, hidden until it is shown - then centred on the main
  window; docked back it goes to the group it was made in, and a saved arrangement has its own place }
procedure TAppBuilder.FloatHidden(P: TSdDockPanel; AWidth, AHeight: Integer);
begin
  FDock.FloatPanel(P, FDock.FloatRectFor(AWidth, AHeight), True);
  FDock.HidePanel(P);
end;

{ Messages, Search Results and the debugger's views (BT_MESSAGES .. BT_TODO), wherever the
  user docked them; a view hidden at the dock's edge slides out unless Slide is False }
procedure TAppBuilder.ShowBottom(Index: Integer; Slide: Boolean);
begin
  if (Index >= Low(FBottomPanels)) and (Index <= High(FBottomPanels)) then
    ShowDockPanel(FBottomPanels[Index], Slide);
end;

procedure TAppBuilder.ClearErrorLine;
begin
  if FErrorPage <> nil then
  begin
    FErrorPage.Editor.MarkerDeleteAll(MK_ERROR_LINE);
    FErrorPage := nil;
  end;
end;

{ The line of the selected compiler message is shown in the "error line" colours. As in Delphi
  the mark lasts until the caret leaves the line or the line is edited. }
procedure TAppBuilder.MarkErrorLine(P: TEditorPage; Line: Integer);
begin
  ClearErrorLine;
  if Line < 1 then
    Exit;
  { "end of file found" is reported one line past the last one }
  if Line > P.Editor.LineCount then
    Line := P.Editor.LineCount;
  P.Editor.MarkerAdd(Line - 1, MK_ERROR_LINE);
  FErrorPage := P;
  FErrorText := P.Editor.GetLineText(Line - 1);
end;

procedure TAppBuilder.CheckErrorLine;
var
  L: Integer;
begin
  { called for every caret/text notification of the page - including the one caused by the
    jump to the line itself, which must not remove the mark }
  if FErrorPage = nil then
    Exit;
  L := FErrorPage.Editor.MarkerNext(0, 1 shl MK_ERROR_LINE);
  if (L < 0) or (FErrorPage.Editor.CaretLine <> L) or (FErrorPage.Editor.GetLineText(L) <> FErrorText) then
    ClearErrorLine;
end;

procedure TAppBuilder.MessagesKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  { Enter on a message goes to its line, like a double-click (of an expert's group: its own) }
  if (Key = VK_RETURN) and (Shift = []) then
  begin
    if (Sender is TListBox) and Assigned(TListBox(Sender).OnDblClick) then
      TListBox(Sender).OnDblClick(Sender);
    Key := 0;
  end;
end;

{ a file at a line in the code view, the editor focused (messages, search results, code insight
  jumps, the debugger); nil when the file cannot be opened }
function TAppBuilder.ShowFileLine(const FileName: string; Line, Col: Integer): TEditorPage;
begin
  NavMark;
  Result := OpenFile(FileName, True);
  if Result <> nil then
    ShowPageLine(Result, Line, Col);
end;

{ ... a page's line in its code view, the editor focused }
procedure TAppBuilder.ShowPageLine(P: TEditorPage; Line, Col: Integer);
begin
  ShowPageCode(P);
  P.GotoLine(Line, Col);
end;

{ ... a page's code view, the editor focused }
procedure TAppBuilder.ShowPageCode(P: TEditorPage);
begin
  P.ShowDesign(False);
  if P.Editor.CanFocus then
    P.Editor.SetFocus;
end;

{ --- the browse history: Back and Forward at the end of the file tabs (SdNavHistory). A jump is another
  file shown, or a line gone to for the user (code
  browsing, Messages, Search Results, the Code Explorer, Go to Line Number ...); Back returns to
  where it started. }

{ where Page's caret is, in the view the page shows }
function TAppBuilder.PagePlace(Page: TEditorPage): TSdNavPlace;
begin
  Result.FileName := Page.FileName;
  Result.Line := Page.Editor.CaretLine + 1;
  Result.Col := Page.Editor.CaretCol + 1;
  Result.Design := Page.DesignView;
end;

{ a jump begins: the caret of the page shown last is the place it starts from. It is recorded
  when it is over - the commands it is made of (open a file, show it, go to a line) have run -
  with where the caret is then (WM_SDNAVRECORD) }
procedure TAppBuilder.NavMark;
begin
  if (FNavLock > 0) or FNavPending or FClosing or (FNavPage = nil) then
    Exit;
  FNavFrom := PagePlace(FNavPage);
  FNavPending := True;
  PostMessage(Handle, WM_SDNAVRECORD, 0, 0);
end;

procedure TAppBuilder.WMNavRecord(var Message: TMessage);
begin
  if not FNavPending then
    Exit;
  FNavPending := False;
  if not FClosing and (ActivePage <> nil) then
    FHistory.Jumped(FNavFrom, PagePlace(ActivePage));
end;

{ place Index of the history, shown as it was left: the form, or the code at its caret. A file
  that is neither open nor on the disk any more loses its place. }
function TAppBuilder.ShowPlace(Index: Integer): Boolean;
var
  Place: TSdNavPlace;
  P: TEditorPage;
  Design: Boolean;
begin
  Result := False;
  if (Index < 0) or (Index >= FHistory.Count) then
    Exit;
  Place := FHistory[Index];
  Inc(FNavLock);
  try
    P := FindPage(Place.FileName);
    if (P = nil) and FileExistsU(Place.FileName) then
      P := OpenFile(Place.FileName, False);
    if P = nil then
    begin
      FHistory.Delete(Index);
      MessageBeep(MB_ICONASTERISK);
      Exit;
    end;
    { the view while the page may still be hidden (shown in the other one first, it would
      flash), as OpenFileView does }
    Design := Place.Design and P.HasForm;
    if Design <> P.DesignView then
      P.ShowDesign(Design, False)
    else if not Design and not P.CodeView then
      P.ShowDesign(False, False); // the Diagram tab
    ActivatePage(P);
    if Design then
      P.ShowDesign(True) // the designer takes the focus
    else
    begin
      P.Editor.GotoLineCol(Place.Line - 1, Place.Col - 1);
      if P.Editor.CanFocus then
        P.Editor.SetFocus;
    end;
    FHistory.Index := Index;
    Result := True;
  finally
    Dec(FNavLock);
  end;
end;

{ Back, Forward (Delphi 6's Alt+Left, Alt+Right). A place where the caret is already would show
  nothing (its file was closed and the page before it shown instead): the one after it. }
procedure TAppBuilder.ActBrowse(Sender: TObject);
var
  I, Step: Integer;
  Here: TSdNavPlace;
begin
  if Sender = aBrowseBack then
    Step := -1
  else
    Step := 1;
  I := FHistory.Index + Step;
  if ActivePage <> nil then
  begin
    Here := PagePlace(ActivePage);
    FHistory.Left(Here); // the place left keeps the caret's line (Forward / Back returns to it)
    while (I >= 0) and (I < FHistory.Count) and SamePlace(FHistory[I], Here) do
      Inc(I, Step);
  end;
  ShowPlace(I);
end;

{ the drop-down menus of Back and Forward: the places before the one shown, the nearest first,
  and those after it - an action each (HistoryActions: one menu is open at a time), named as
  Delphi names them (the file and the line) }
procedure TAppBuilder.BrowseMenuPopup(Sender: TObject);
var
  Menu: TPopupMenu;
  I: Integer;

  { a place, with the icon the Code Lens places and the Browser's References show for one }
  procedure Add(Index: Integer);
  var
    A: TAction;
  begin
    A := NewAction(HistoryActions, UINoAccel(FHistory.Caption(Index)), FHistory[Index].FileName, Index,
      HistoryExecute);
    A.ImageIndex := IconIndex(iiGotoLine);
    NewActionItem(Menu.Items, A);
  end;

begin
  Menu := Sender as TPopupMenu;
  Menu.Items.Clear;
  ClearActions(HistoryActions);
  if Menu = BackMenu then
    for I := FHistory.Index - 1 downto 0 do
      Add(I)
  else
    for I := FHistory.Index + 1 to FHistory.Count - 1 do
      Add(I);
end;

procedure TAppBuilder.HistoryExecute(Sender: TObject);
begin
  ShowPlace(TAction(Sender).Tag);
end;

{ the drop-down at the right end of the code view's page bar: the minimap's switches }
procedure TAppBuilder.ActMinimapMenu(Sender: TObject);
begin
  UIDropButtonMenu(tbMinimap);
end;

{ the code view's Macros drop-down: Record (Stop), Play, Play Repeatedly, the Macro Library }
procedure TAppBuilder.ActMacroMenu(Sender: TObject);
begin
  UIDropButtonMenu(tbMacro);
end;

{ A recording of the IDE's macro ended: with keys it goes to the top of the Macro Library as the
  current macro; an empty one leaves the current macro of the library the IDE's again }
procedure TAppBuilder.MacroRecorded;
begin
  if OtaMacroLength > 0 then
  begin
    FMacros.Current := FMacros.Add(FMacros.NewName, OtaCurrentMacro, 0);
    SaveMacros;
    FMacroView.Fill(FMacros.Current);
  end
  else
    UseCurrentMacro;
end;

{ the library's current macro becomes the IDE's (none: the IDE's stays as it is) }
procedure TAppBuilder.UseCurrentMacro;
begin
  if FMacros.CurrentMacro <> nil then
    OtaSetCurrentMacro(FMacros.CurrentMacro.Rec);
end;

function TAppBuilder.RunEnabled(A: TCustomAction): Boolean;
begin
  UpdateActionStates;
  A.Update;
  Result := A.Enabled and A.Execute;
end;

procedure TAppBuilder.SaveMacros;
begin
  FMacros.Save(Settings);
end;

{ the library's macro I becomes the IDE's (Shift+Ctrl+P plays it); False while a macro records or
  plays }
function TAppBuilder.ChooseMacro(I: Integer): Boolean;
begin
  Result := (I >= 0) and (I < FMacros.Count);
  if not Result or (I = FMacros.Current) then
    Exit;
  Result := OtaSetCurrentMacro(FMacros[I].Rec);
  if not Result then
    Exit;
  FMacros.Current := I;
  SaveMacros;
  FMacroView.MarkCurrent;
end;

{ the keys go to the code editor of the active page (a macro played or recorded from the view) }
procedure TAppBuilder.FocusCodeEditor;
var
  P: TEditorPage;
begin
  P := ActivePage;
  if (P <> nil) and P.CodeView and P.Editor.CanFocus then
    P.Editor.SetFocus;
end;

{ Play Macro Repeatedly: how many times asked (the answer kept with the library), then the plays,
  one undo step }
procedure TAppBuilder.PlayMacroRepeatedly;
var
  Times: Integer;
  ToEnd: Boolean;
begin
  Times := FMacros.Times;
  ToEnd := FMacros.ToEnd;
  if not MacroPlayDialog(Self, Times, ToEnd) then
    Exit;
  FMacros.Times := Times;
  FMacros.ToEnd := ToEnd;
  SaveMacros;
  FocusCodeEditor;
  if ToEnd then
    OtaPlayMacroTimes(MaxMacroPlays, True)
  else
    OtaPlayMacroTimes(Times, False);
end;

procedure TAppBuilder.MacroChoose(Sender: TObject);
begin
  ChooseMacro(FMacroView.SelectedIndex);
end;

procedure TAppBuilder.MacroPlay(Sender: TObject; Repeated: Boolean);
begin
  if not ChooseMacro(FMacroView.SelectedIndex) then
    Exit;
  if Repeated then
    RunEnabled(aPlayMacroRepeat)
  else
  begin
    FocusCodeEditor;
    RunEnabled(aPlayMacro);
  end;
end;

{ the view's Record: Record Macro; the keys typed then go to the code editor }
procedure TAppBuilder.MacroRecord(Sender: TObject);
begin
  if RunEnabled(aRecordMacro) and OtaMacroRecording then
    FocusCodeEditor;
end;

{ the view changed the library: renamed, deleted, moved, imported }
procedure TAppBuilder.MacroChanged(Sender: TObject);
begin
  SaveMacros;
end;

{ a message's place: its line (and an expert's message's column); an expert's message with a file
  but no line opens the file }
procedure TAppBuilder.MessagesDblClick(Sender: TObject);
var
  M: TCompilerMessage;
  P: TEditorPage;
begin
  if MessageList.ItemIndex < 0 then
    Exit;
  M := TCompilerMessage(MessageList.Items.Objects[MessageList.ItemIndex]);
  if (M = nil) or (M.FileName = '') then
    Exit;
  if M.Line <= 0 then
  begin
    if FileExistsU(M.FileName) then
      ShowFileLine(M.FileName, 1, 1);
    Exit;
  end;
  if M.Column > 0 then
    P := ShowFileLine(M.FileName, M.Line, M.Column)
  else
    P := ShowFileLine(M.FileName, M.Line, 1);
  if P <> nil then
    MarkErrorLine(P, M.Line);
end;

{ the compiler's next (Delta 1) or previous (-1) message that names a place, from the one selected:
  selected and shown in its file (the Open Tools API's NextError / PriorError); False: none }
function TAppBuilder.StepMessage(Delta: Integer): Boolean;
var
  I: Integer;
  O: TObject;
begin
  Result := False;
  I := MessageList.ItemIndex;
  repeat
    Inc(I, Delta);
    if (I < 0) or (I >= MessageList.Items.Count) then
      Exit;
    O := MessageList.Items.Objects[I];
  until (O is TCompilerMessage) and (TCompilerMessage(O).FileName <> '') and (TCompilerMessage(O).Line > 0);
  MessageList.ItemIndex := I;
  MessagesDblClick(MessageList);
  Result := True;
end;

constructor TIdeBuildHost.Create(Main: TAppBuilder);
begin
  inherited Create;
  FMain := Main;
end;

procedure TIdeBuildHost.HeldFiles(Files: TStrings);
var
  I: Integer;
begin
  for I := 0 to FMain.FPages.Count - 1 do
    Files.Add(FMain.Pages[I].FileName);
end;

function TIdeBuildHost.Holds(const FileName: string): Boolean;
begin
  Result := FMain.FindPage(FileName) <> nil;
end;

function TIdeBuildHost.HeldText(const FileName: string; out E: TSdEncoding): string;
var
  Page: TEditorPage;
begin
  Page := FMain.FindPage(FileName);
  Result := Page.GetSource;
  E := Page.Encoding;
end;

function TIdeBuildHost.HeldEncoding(const FileName: string): TSdEncoding;
begin
  Result := FMain.FindPage(FileName).Encoding;
end;

function TIdeBuildHost.HeldModified(const FileName: string): Boolean;
var
  Page: TEditorPage;
begin
  Page := FMain.FindPage(FileName);
  Result := (Page <> nil) and Page.Modified;
end;

function TIdeBuildHost.HeldBytes(const FileName: string): string;
begin
  Result := FMain.FindPage(FileName).Editor.FileBytes;
end;

function TIdeBuildHost.HeldForm(const FileName: string): string;
begin
  Result := FMain.FindPage(FileName).CurrentDfm;
end;

function TIdeBuildHost.UnsavedRes(const ProjectFile: string; Warnings: TStrings): string;
begin
  Result := FMain.FRes.Unsaved(ProjectFile, Warnings);
end;

function TIdeBuildHost.RunCompiler(Job: TSdBuildJob; const Dcc, Args, WorkDir: string; Work: TCompileWork): Boolean;
begin
  if EnvOptions.ShowCompilerProgress then
    { Delphi's "Compiling" dialog; before a run, in a batch of compiles and after any compile with Auto close on
      successful compile, it closes by itself when all went well }
    Result := CompileWithProgress(FMain, Job.Builder.Compiler, Job.Project.FileName, Job.ConfigText, Dcc, Args, WorkDir,
      Job.Project.SearchPathList, Job.ForDebug or Job.ForRun or (FMain.FCompileBatch > 0) or FMain.FCompileNoWait or
      EnvOptions.AutoCloseCompilerProgress, False, Work) // NoLines: dcc32 reports positions
  else
  begin
    Busy(True);
    try
      Result := inherited RunCompiler(Job, Dcc, Args, WorkDir, Work);
    finally
      Busy(False);
    end;
  end;
end;

procedure TIdeBuildHost.Busy(On: Boolean);
begin
  if On then
    Screen.Cursor := crHourGlass
  else
    Screen.Cursor := crDefault;
end;

procedure TIdeBuildHost.Note(const Line: string);
begin
  FMain.AddMessage(Line, nil);
end;

destructor TIdeBuildHost.Destroy;
begin
  FPasswords.Free;
  inherited Destroy;
end;

{ the environment's password, else the one given for the keystore in this session, else asked for: kept in memory
  only, never written }
function TIdeBuildHost.KeystorePassword(const Keystore: string; out Password: WideString): Boolean;
var
  S: string;
  I: Integer;
begin
  Result := inherited KeystorePassword(Keystore, Password);
  if Result then Exit;
  if FPasswords = nil then
  begin
    FPasswords := TStringList.Create;
    FPasswords.CaseSensitive := False;
  end;
  I := FPasswords.IndexOfName(Keystore);
  if I >= 0 then S := ValueFromIndex(FPasswords, I)
  else
  begin
    S := '';
    if not InputSecret(FMain, 'Keystore Password', 'Password of ' + ExtractFileName(Keystore) + ':', S) or
      (S = '') then
      Exit;
    FPasswords.Values[Keystore] := S;
  end;
  Password := UTF8Decode(S);
  Result := True;
end;

function TAppBuilder.FirstNameOf(const FileName: string; const Names: array of string): Integer;
begin
  Result := FBuilder.FirstNameOf(FileName, Names);
end;

{ a compile is running (without the "Compiling" dialog its messages are pumped, and commands
  can arrive meanwhile): what would free or replace the project it uses is refused - the
  user is told why }
function TAppBuilder.CompileBusy: Boolean;
begin
  Result := FCompiler.Running;
  if Result then
    MessageBox(Handle, 'The project is being compiled: wait until the compile has ended.', AppTitle,
      MB_OK or MB_ICONINFORMATION);
end;

{ Compile, Build, Syntax Check of the open project }
function TAppBuilder.DoCompile(Build, ForDebug, SyntaxOnly: Boolean; ForRun: Boolean): Boolean;
begin
  Result := CompileProject(FProject, Build, ForDebug, SyntaxOnly, ForRun);
end;

function TAppBuilder.CompileProject(P: TSdProject; Build, ForDebug, SyntaxOnly: Boolean; ForRun: Boolean): Boolean;
var
  Cancelled: Boolean;
begin
  Result := False;
  if (P = nil) or FCompiler.Running then
    Exit;
  Result := CompileNow(P, Build, ForDebug, SyntaxOnly, ForRun, Cancelled);
  if not Cancelled then
    OtaAfterCompile(Result);
  { the group's packages and DLLs the compiler built again with a program: their room for Edit and Continue }
  if Result and not SyntaxOnly then
    FEnc.ProgramCompiled(P);
end;

{$IFDEF RAD6}
{ A C++Builder project builds out of the IDE: bpr2mak writes the .mak of the
  .bpr, make runs bcc32 and ilink32 over it. The tools write in the project's
  folder, so their output (the compiler's errors included) goes to the Messages
  view as it is, and the program's name is the .bpr's PROJECT macro (P.ExeName). }
type
  { a Win64 build's messages: SdCpp64's into this IDE's Messages view }
  TCpp64IdeSink = class
  public
    Builder: TAppBuilder;
    procedure Message(Kind: TSdCpp64Kind; const FileName: string; Line, Col: Integer;
      const Text: string);
  end;

procedure TCpp64IdeSink.Message(Kind: TSdCpp64Kind; const FileName: string; Line, Col: Integer;
  const Text: string);
var
  S: string;
begin
  if FileName <> '' then S := Format('%s(%d): %s', [FileName, Line, Text]) else S := Text;
  if Kind = c64Error then Builder.AddMessage('[Error] ' + S, nil)
  else if Kind = c64Warning then Builder.AddMessage('[Warning] ' + S, nil)
  else Builder.AddMessage(S, nil);
end;

function TAppBuilder.CompileCppProject(P: TSdProject; Build, AutoClose: Boolean): Boolean;

  function ShortPathOf(const Path: string): string;
  var
    Buf: array[0..MAX_PATH - 1] of Char;
  begin
    if GetShortPathName(PChar(ExcludeTrailingPathDelimiter(Path)), Buf, MAX_PATH) > 0 then
      Result := Buf
    else
      Result := ExcludeTrailingPathDelimiter(Path);
  end;

  { the tool's output into Messages: "Unit1.cpp(12): E2451 ..." is an error,
    "...(12): W8004 ..." a warning, the banners and progress lines are not }
  procedure AddOutput(const Text: string);
  const
    { what bcc32's F1008 does not say: its 64 MB of memory for a unit, and how a unit stays below it -
      an imported type library's header (the Office 2000 ones are 1.5 to 2.9 MB of source each, some
      15 MB compiled) is what a C++ unit with many such components runs out of }
    OutOfMemoryHint =
      '[Hint] bcc32 has 64 MB of memory for one unit and a big type library header (each Office 2000 ' +
      'one about 15 MB) takes much of it. Split the components over more units - no more than three ' +
      'Office 2000 libraries (Access, Excel, PowerPoint, Outlook, Word) in one - or use COM at run time.';
  var
    Lines: TStringList;
    I, A, B: Integer;
    S: string;
    Hinted: Boolean;
  begin
    Hinted := False;
    Lines := TStringList.Create;
    try
      Lines.Text := Text;
      for I := 0 to Lines.Count - 1 do
      begin
        S := Trim(Lines[I]);
        if S = '' then Continue;
        if (Pos('Borland C++', S) = 1) or (Pos('MAKE Version', S) = 1) or
          (Pos('Copyright (c)', S) = 1) or (Pos('Turbo Incremental Link', S) = 1) then Continue;
        A := Pos('(', S);
        B := Pos('): ', S);
        if (A > 0) and (B > A) then
        begin
          if Copy(S, B + 3, 1) = 'E' then AddMessage('[Error] ' + S, nil)
          else if Copy(S, B + 3, 1) = 'W' then AddMessage('[Warning] ' + S, nil)
          else AddMessage(S, nil);
        end
        else if (Pos('Fatal:', S) = 1) or (Pos('Error ', S) = 1) then AddMessage('[Error] ' + S, nil)
        else AddMessage(S, nil);
        { the compiler ran out of its memory: the reason and what to do follow its line }
        if not Hinted and (Pos('F1008', S) > 0) and (Pos('Out of memory', S) > 0) then
        begin
          AddMessage(OutOfMemoryHint, nil);
          Hinted := True;
        end;
      end;
    finally
      Lines.Free;
    end;
  end;

var
  Cmd, MakeArgs, OutText, Mak: string;
  Code: Cardinal;
  Msgs: TStringList;
  Sink: TCpp64IdeSink;
  MakeOk: Boolean;
  Dfm, Err, FormSrc: string;
  MainCpp, Dir, ProjText, UnitBase: string;
  UPos, UEnd: Integer;
  Fp: TEditorPage;
begin
  Result := False;
{$IFDEF RAD6}
  { an Android project: the C++ front end builds the .apk (from the project's form) with the shared Android runtime,
    signed by D6 Studio's debug key; Run then deploys it to the device and attaches the debugger }
  if P.Platform = spAndroid then
  begin
    ClearBuildMessages;
    if EnvOptions.AutosaveEditor then SaveAllPages;
    StatusBar.Panels[spMessage].Text := 'Building ' + ExtractFileName(P.FileName) + ' [Android]...';
    StatusBar.Update;
    { a C++Builder VCL project: its main source has USEFORM and the form is a unit (Unit1) - flush that unit's
      designer and source, then build from the project files (BuildCppVclProject). The single-source C++ form project
      (no USEFORM, built from <Proj>.dfm) keeps the path below. }
    MainCpp := ChangeFileExt(P.FileName, '.cpp');
    Dir := ExtractFilePath(ExpandFileName(P.FileName));
    ProjText := '';
    if FileExistsU(MainCpp) then ProjText := ReadFileU(MainCpp);
    if Pos('USEFORM(', ProjText) > 0 then
    begin
      UnitBase := 'Unit1';
      UPos := Pos('USEFORM("', ProjText);
      if UPos > 0 then
      begin
        Inc(UPos, Length('USEFORM("'));
        UEnd := UPos;
        while (UEnd <= Length(ProjText)) and (ProjText[UEnd] <> '"') do Inc(UEnd);
        UnitBase := Copy(ProjText, UPos, UEnd - UPos);
        if (Length(UnitBase) > 4) and SameText(Copy(UnitBase, Length(UnitBase) - 3, 4), '.cpp') then
          UnitBase := Copy(UnitBase, 1, Length(UnitBase) - 4);
      end;
      { the form unit's designer (Unit1.dfm) and its code, as the editor has them now }
      Fp := FindPage(Dir + UnitBase + '.cpp');
      if Fp = nil then Fp := FindPage(Dir + UnitBase + '.dfm');
      if Fp <> nil then
      begin
        FormSrc := Fp.CurrentDfm;
        if FormSrc <> '' then WriteFileU(Dir + UnitBase + '.dfm', FormSrc);
        if SameText(ExtractFileExt(Fp.FileName), '.cpp') and Fp.SourceModified then
          WriteFileU(Dir + UnitBase + '.cpp', Fp.Editor.FileBytes);
      end;
      Fp := FindPage(MainCpp);
      if (Fp <> nil) and Fp.SourceModified then WriteFileU(MainCpp, Fp.Editor.FileBytes);
      if BuildCppVclProject(MainCpp, P.ExeName, AndroidRtlDir, AndroidDebugKeyFile,
        AndroidPackage(P), Err) then
      begin
        AddMessage('Built ' + ExtractFileName(P.ExeName), nil);
        Result := True;
      end
      else
        AddMessage('[Error] ' + Err, nil);
      if Result and (FDeployProject = P) then
        Result := DeployToDevice;
      if Result then StatusBar.Panels[spMessage].Text := 'Build succeeded: ' + ExtractFileName(P.ExeName)
      else StatusBar.Panels[spMessage].Text := 'Build failed.';
      ShowBottom(BT_MESSAGES);
      Exit;
    end;
    Dfm := ChangeFileExt(P.FileName, '.dfm');
    { the form as the designer has it now: a control just dropped is not on disk until a save, and the .apk is built
      from the .dfm file - write the current form text, so a control added and not saved reaches the build }
    Fp := FindPage(ChangeFileExt(P.FileName, '.cpp'));
    if Fp = nil then Fp := FindPage(Dfm);
    if Fp <> nil then
    begin
      FormSrc := Fp.CurrentDfm;
      if FormSrc <> '' then WriteFileU(Dfm, FormSrc);
      { the C++ code as the editor has it now, too: a handler a double click made (or an edit not yet saved) is only in
        the page, and the build reads the .cpp from disk - write its bytes (the file's own encoding), so a new
        Button1Click reaches the build. Only when the source has unsaved changes }
      if SameText(ExtractFileExt(Fp.FileName), '.cpp') and Fp.SourceModified then
        WriteFileU(ChangeFileExt(P.FileName, '.cpp'), Fp.Editor.FileBytes);
    end;
    if not FileExists(Dfm) then
      AddMessage('[Fatal Error] a C++ Android project needs its form ' + ExtractFileName(Dfm) + ' beside the project', nil)
    else if BuildCppFormFromDfm(Dfm, P.ExeName, AndroidRtlDir, AndroidDebugKeyFile,
      AndroidPackage(P), Err) then
    begin
      AddMessage('Built ' + ExtractFileName(P.ExeName), nil);
      Result := True;
    end
    else
      AddMessage('[Error] ' + Err, nil);
    { a Run, not a plain Build or Compile: install the package on the device adb reaches and start it, and a debug
      Run attaches the debugger - the steps a Pascal Android Run takes (DeployToDevice, below) }
    if Result and (FDeployProject = P) then
      Result := DeployToDevice;
    if Result then StatusBar.Panels[spMessage].Text := 'Build succeeded: ' + ExtractFileName(P.ExeName)
    else StatusBar.Panels[spMessage].Text := 'Build failed.';
    ShowBottom(BT_MESSAGES);
    Exit;
  end;
  { a Win64 project: bcc64 of RAD Studio XE3 or later (SdCpp64), the program in the Win64 folder }
  if P.Platform = spWin64 then
  begin
    ClearBuildMessages;
    if EnvOptions.AutosaveEditor then SaveAllPages;
    SyncCppPackages(P);
    StatusBar.Panels[spMessage].Text := 'Building ' + ExtractFileName(P.FileName) + ' [Win64]...';
    StatusBar.Update;
    Sink := TCpp64IdeSink.Create;
    try
      Sink.Builder := Self;
      Result := BuildCpp64(P, Build, Sink.Message);
    finally
      Sink.Free;
    end;
    if Result then StatusBar.Panels[spMessage].Text := 'Build succeeded: ' + ExtractFileName(P.ExeName)
    else StatusBar.Panels[spMessage].Text := 'Build failed.';
    ShowBottom(BT_MESSAGES);
    Exit;
  end;
{$ENDIF}
  ClearBuildMessages;
  if EnvOptions.AutosaveEditor then SaveAllPages;
  { the packages the included headers' classes come from, as C++Builder's IDE adds them }
  SyncCppPackages(P);
  { the icon and the version information Project Options gave and the project has not saved yet, as
    C++Builder writes them at a compile: the project's .res, which the linker takes - the build
    number goes up first when AutoIncBuild is set, as Delphi 6's does }
  try
    P.WriteResChanges;
    UpdateVersionInfo(P, True);
  except
    on E: Exception do
      AddMessage(Format('[Warning] %s: the version information is not in %s (%s)',
        [ExtractFileName(P.FileName), ExtractFileName(ChangeFileExt(P.FileName, '.res')), E.Message]), nil);
  end;
  { the project's resource scripts: their .res beside the .rc, compiled by
    brcc32 first (the linker takes RESFILES) }
  if P.ResScriptCount > 0 then
  begin
    Msgs := TStringList.Create;
    try
      if not CompileResScripts(P, DelphiBin + 'brcc32.exe', Build, Msgs) then
      begin
        AddOutput(Msgs.Text);
        ShowBottom(BT_MESSAGES);
        StatusBar.Panels[spMessage].Text := 'Build failed: resource script.';
        Exit;
      end;
    finally
      Msgs.Free;
    end;
  end;
  { bpr2mak and make read $(BCB) from the environment }
  SetEnvironmentVariable('BCB', PChar(ShortPathOf(DelphiRoot)));
  P.MakeOutputDirs;
  Mak := ChangeFileExt(P.FileName, '.mak');
  StatusBar.Panels[spMessage].Text := 'Building ' + ExtractFileName(P.FileName) + '...';

  Cmd := '"' + DelphiBin + 'bpr2mak.exe" "' + P.FileName + '"';
  if not RunConsoleTool(Cmd, P.OutputDir, OutText, Code) then
  begin
    AddMessage('[Fatal Error] Cannot run ' + DelphiBin + 'bpr2mak.exe', nil);
    ShowBottom(BT_MESSAGES);
    StatusBar.Panels[spMessage].Text := 'Build failed: bpr2mak did not run.';
    Exit;
  end;
  AddOutput(OutText);
  if (Code <> 0) or not FileExists(Mak) then
  begin
    if Code = 0 then AddMessage('[Fatal Error] bpr2mak wrote no ' + ExtractFileName(Mak), nil);
    ShowBottom(BT_MESSAGES);
    StatusBar.Panels[spMessage].Text := 'Build failed: bpr2mak.';
    Exit;
  end;

  { a source outside the project's folder needs a rule of its own, and the C++ Library
    page's folders follow the project's own in every rule }
  AddCppMakeRules(P, Mak, EnvOptions.CppIncludePath, EnvOptions.CppLibraryPath);

  if Build then MakeArgs := '-B ' else MakeArgs := '';
  MakeArgs := MakeArgs + '-f "' + Mak + '"';
  if EnvOptions.ShowCompilerProgress then
  begin
    MakeOk := CompileWithProgress(Self, FCompiler, P.FileName, '', DelphiBin + 'make.exe', MakeArgs,
      P.OutputDir, P.SearchPathList, AutoClose or EnvOptions.AutoCloseCompilerProgress, True);
    AddOutput(FCompiler.RawOutput);
    if FCompiler.Cancelled then
    begin
      StatusBar.Panels[spMessage].Text := 'Build cancelled.';
      ShowBottom(BT_MESSAGES);
      Exit;
    end;
  end
  else
  begin
    Cmd := '"' + DelphiBin + 'make.exe" ' + MakeArgs;
    if not RunConsoleTool(Cmd, P.OutputDir, OutText, Code) then
    begin
      AddMessage('[Fatal Error] Cannot run ' + DelphiBin + 'make.exe', nil);
      ShowBottom(BT_MESSAGES);
      StatusBar.Panels[spMessage].Text := 'Build failed: make did not run.';
      Exit;
    end;
    AddOutput(OutText);
    MakeOk := Code = 0;
  end;
  Result := MakeOk and FileExists(P.ExeName);
  if Result then
    StatusBar.Panels[spMessage].Text := 'Build succeeded: ' + ExtractFileName(P.ExeName)
  else
  begin
    if MakeOk then
      AddMessage('[Fatal Error] make reported success, but ' + P.ExeName + ' is not there', nil);
    StatusBar.Panels[spMessage].Text := 'Build failed.';
  end;
  ShowBottom(BT_MESSAGES);
end;
{$ENDIF}

{ compiles a project of the group as the editor has its files (CompileTarget). Cancelled: the
  experts were not told of a compile - it could not start, or an expert's BeforeCompile stopped
  it - and get no AfterCompile }
function TAppBuilder.CompileNow(P: TSdProject; Build, ForDebug, SyntaxOnly, ForRun: Boolean;
  out Cancelled: Boolean): Boolean;
var
  Err, Status, VerNote: string;
  I, FirstErr: Integer;
  Hinted, Released: TList;
  Reload: TPackageEntry;
  Job: TSdBuildJob;

  { the compile cannot start: why, in Messages and the status bar }
  procedure Refuse(const Why, Why2: string);
  begin
    ClearBuildMessages;
    AddMessage('[Fatal Error] ' + Why, nil);
    ShowBottom(BT_MESSAGES);
    StatusBar.Panels[spMessage].Text := 'Compile failed: ' + Why2;
  end;

begin
  Result := False;
  Cancelled := True;
  if (P = nil) or FCompiler.Running then Exit;
{$IFDEF RAD6}
  { a C++Builder project: the Pascal compiler's path below does not apply }
  if P.IsCpp then
  begin
    Result := CompileCppProject(P, Build, ForDebug or ForRun or FCompileNoWait);
    Cancelled := False;
    Exit;
  end;
{$ENDIF}

  { an edit of the Code Explorer's New or Rename ends unchanged (Delphi's BeforeCompile) }
  FCodeExp.CancelEdit;
  ClearErrorLine;
  { the units of the components placed on the forms go into their uses clauses, as Delphi's designer
    puts them there for a compile }
  for I := 0 to FPages.Count - 1 do
    Pages[I].AddPlacedUnits;
  Released := nil;
  Job := TSdBuildJob.Create(FBuilder, P);
  try
    Job.Build := Build;
    Job.ForDebug := ForDebug;
    Job.SyntaxOnly := SyntaxOnly;
    Job.ForRun := ForRun;
    { quiet unless the "Compiling" dialog wants the position reports }
    Job.Quiet := not EnvOptions.ShowCompilerProgress;
    Job.HostDir := FTests.HostDir;
    if Job.HostDir <> '' then
      Job.HostExe := FTests.HostExe(P);
    { Apply Code Changes' shadow build; Run's compile gives the program its room for it }
    Job.ShadowDir := FEnc.ShadowDir;
    Job.EncRoom := True;
    { an Android Run: the package deployed in the compile's dialog }
    if (FDeployProject = P) and (P.Platform = spAndroid) then
      Job.AfterBuild := DeployToDevice;
    { Apply Form Changes: the forms' changes sent to the program on the device }
    Job.FormReload := FReload.Pending;
    if Job.FormReload <> nil then
      Job.AfterBuild := FReload.SendChanges;
    if not Job.Start(Err, Status) then
    begin
      Refuse(Err, Status);
      Exit;
    end;
    { an installed package is loaded in D6 Studio, and Windows keeps a loaded .bpl from being
      written: it is taken out for the compile and loaded again afterwards }
    Reload := nil;
    if not SyntaxOnly and (Job.ShadowDir = '') then
      Reload := FPkgs.Installed(P);
    if (Reload <> nil) and not Reload.Loaded then
      Reload := nil;
    { Environment Options | Preferences | Warn on package rebuild }
    if (Reload <> nil) and EnvOptions.WarnPackageRebuild and
      (MessageBox(Handle, PChar(Format('The installed package %s will be rebuilt. Continue?',
      [ExtractFileName(Reload.FileName)])), 'Confirm', MB_YESNO or MB_ICONQUESTION) <> IDYES) then
      Exit;
    { Preferences | Autosave options | Editor files: the modified files are saved first (whichever
      project of the group is compiled), and so are the options and resources a project changed - the
      compile fails when one of them cannot be written, since it would use what is on disk }
    if EnvOptions.AutosaveEditor and not SyntaxOnly and (Job.ShadowDir = '') then
      if not AutosaveFiles then
      begin
        Refuse('The modified files could not be saved: the compile would use what is on disk.',
          'the files could not be saved.');
        Exit;
      end;
    { the forms that use the package are taken out of the designer with it and come back with the
      package built anew }
    if Reload <> nil then
    begin
      Released := TList.Create;
      ReleasePackageForms(Reload, Released);
      if not DesignHost.EnablePackage(Reload, False, Err) then
      begin
        RestorePackageForms(Released);
        Refuse(Err, 'the package is in use.');
        Exit;
      end;
    end;
    { from here on the package is loaded again whatever happens (a .res that cannot be written) }
    try
      { the resources changed through the Open Tools API are written before D6 Studio changes the
        .res: its model of the file reads it again afterwards, with nothing of its own lost }
      OtaFlushResources;
      Job.PrepareFiles;
      { the icon and the version information Project Options gave and the project has not saved yet,
        as Delphi 6 writes them at a compile; then Version Info: the version resource of the .res (the
        build number first goes up) - after the .res exists, also the one the first compile creates }
      if not SyntaxOnly and (Job.HostDir = '') and (Job.ShadowDir = '') and (Job.FormReload = nil) then
      begin
        P.WriteResChanges;
        UpdateVersionInfo(P, True);
      end;
      { the experts' IOTAIDENotifier.BeforeCompile, as in Delphi: they see the resources as they
        are compiled, and what they change there (the version information) is written before the
        compiler runs. One that cancels ends the compile; the package taken out is loaded again
        (finally). The Build messages of the last compile go first: what the experts write there stays }
      ClearBuildMessages;
      if not OtaBeforeCompile(P.FileName) then
      begin
        StatusBar.Panels[spMessage].Text := 'Compile cancelled.';
        Exit;
      end;
      Cancelled := False;
      { the version resource as the experts left it is what Project Options' Version Info shows }
      VerNote := '';
      if not SyntaxOnly then
        try
          VersionInfoFromRes(P);
        except
          on E: Exception do
            VerNote := Format('[Warning] %s: the version information of the .res is not in the options (%s)',
              [ExtractFileName(ChangeFileExt(P.FileName, '.dof')), E.Message]);
        end;
      if VerNote <> '' then
        Job.Notes.Add(VerNote);
      if FRes.Panel.Showing then
        FRes.Refresh;
      for I := 0 to Job.Notes.Count - 1 do
        AddMessage(Job.Notes[I], nil);
      StatusBar.Panels[spMessage].Text := 'Compiling ' + ExtractFileName(P.FileName) + Job.ConfigText + '...';
      StatusBar.Update;
      { a handler the designer added and left empty is not compiled, as in Delphi }
      for I := 0 to FPages.Count - 1 do
        Pages[I].RemoveEmptyHandlers;
      Result := Job.Compile;
    finally
      Job.Finish(Result);
      if (Reload <> nil) and not DesignHost.EnablePackage(Reload, True, Err) then
        AddMessage(Format('[Error] %s could not be loaded again: %s', [ExtractFileName(Reload.FileName), Err]), nil);
      { a package that did not load again leaves its forms in the code view, their text kept: the
        designer would drop the components it cannot read }
      if (Released <> nil) and Reload.Loaded then
        RestorePackageForms(Released);
    end;
    if FCompiler.Cancelled then
    begin
      StatusBar.Panels[spMessage].Text := 'Compile cancelled.';
      Exit;
    end;
    FirstErr := -1;
    Hinted := TList.Create;
    try
      MessageList.Items.BeginUpdate;
      try
        for I := 0 to FCompiler.MessageCount - 1 do
        begin
          Hinted.Add(FCompiler.Messages[I]);
          if FCompiler.Messages[I].Listed then
          begin
            MessageList.Items.AddObject(FCompiler.Messages[I].Text, FCompiler.Messages[I]);
            if (FirstErr < 0) and (FCompiler.Messages[I].Kind in [mkError, mkFatal]) then
              FirstErr := MessageList.Items.Count - 1;
          end;
        end;
      finally
        MessageList.Items.EndUpdate;
      end;
      { Additional Message Info: the explanations of these messages }
      FMsgHints.ShowMessages(Hinted);
    finally
      Hinted.Free;
    end;
    if Result then
    begin
      if FCompiler.Summary <> '' then
        StatusBar.Panels[spMessage].Text := Format('Done%s: %s  (%d hints, %d warnings)', [Job.ConfigText,
          FCompiler.Summary, FCompiler.Hints, FCompiler.Warnings])
      else
        StatusBar.Panels[spMessage].Text := 'Done' + Job.ConfigText + '.';
      { hints and warnings: Messages shown - not for the build configuration's line alone -, but a view hidden
        at the edge stays there - an error slides it out }
      if MessageList.Items.Count > Job.QuietLines then
        ShowBottom(BT_MESSAGES, False);
    end
    else
    begin
      if FCompiler.Errors = 1 then
        StatusBar.Panels[spMessage].Text := 'Compile failed' + Job.ConfigText + ': 1 error'
      else
        StatusBar.Panels[spMessage].Text := Format('Compile failed%s: %d errors', [Job.ConfigText, FCompiler.Errors]);
      ShowBottom(BT_MESSAGES);
      if FirstErr >= 0 then
      begin
        MessageList.ItemIndex := FirstErr;
        MessagesDblClick(MessageList);
      end
      else if MessageList.Items.Count = 0 then
      begin
        MessageList.Items.BeginUpdate;
        try
          for I := 0 to FCompiler.MessageCount - 1 do
            MessageList.Items.AddObject(FCompiler.Messages[I].Text, nil);
        finally
          MessageList.Items.EndUpdate;
        end;
      end;
    end;
  finally
    Job.Free;
    Released.Free;
  end;
  { the Browser shows what was compiled (as Delphi's) }
  if Result and FBrowserPanel.Showing then
    RebuildBrowser;
end;

{ where the debugger looks for sources: the project's folders and search path, the folders of
  its units, its Debug source path, Library | Browsing path, Debugger Options | Debug Symbols
  Search Path (without a project: the last two) }
procedure TAppBuilder.DebugSourceDirs(Dirs: TStrings);
begin
  { the debug session's project (another one may have become active since it started) }
  if FDebugProject <> nil then
    DebugSourceDirsOf(FDebugProject, Dirs)
  else
    DebugSourceDirsOf(FProject, Dirs);
end;

type
  { a form of the group on the disk (TAppBuilder.FFormMap): its unit's file, its project }
  TFormMapEntry = class
  public
    Pas: string;
    Project: TSdProject; // compared, never used: the map is made again when the projects change
    Beside: Boolean; // a package beside the group
  end;

{ the group's forms on the disk, by class (FFormMap): made again when it is stale (FormMapStale: a save, the projects
  or their units changed) or FormMapMs old - each form's header kept by its file's stamp (ReadFormClass), so that
  making it again probes the files and reads only those that changed }
procedure TAppBuilder.ValidFormMap;
const
  FormMapMs = 3000;
var
  K, J: Integer;
  Prj: TSdProject;
  FN, FC: string;
  E: TFormMapEntry;
begin
  if (FFormMap <> nil) and not FFormMapStale and (GetTickCount - FFormMapTick < FormMapMs) then
    Exit;
  if FFormMap = nil then
    FFormMap := TStringList.Create;
  for K := 0 to FFormMap.Count - 1 do
    FFormMap.Objects[K].Free;
  FFormMap.Clear;
  for K := 0 to FGroup.AllCount - 1 do
  begin
    Prj := FGroup.AllProject(K);
    if Prj = nil then
      Continue;
    for J := 0 to Prj.UnitCount - 1 do
      if ReadFormClass(ChangeFileExt(Prj.Units[J].FileName, '.dfm'), FN, FC) then
      begin
        E := TFormMapEntry.Create;
        E.Pas := Prj.Units[J].FileName;
        E.Project := Prj;
        E.Beside := K >= FGroup.Count;
        FFormMap.AddObject(FC, E);
      end;
  end;
  FFormMapStale := False;
  FFormMapTick := GetTickCount;
end;

{ the unit of the group's form of class ClassName on the disk ('' none): P's first, else the first of the group's
  projects in their order (a package beside the group only when it is P) }
function TAppBuilder.FormUnitOf(const ClassName: string; P: TSdProject): string;
var
  I: Integer;
  E: TFormMapEntry;
begin
  ValidFormMap;
  Result := '';
  for I := 0 to FFormMap.Count - 1 do
    if SameText(FFormMap[I], ClassName) then
    begin
      E := TFormMapEntry(FFormMap.Objects[I]);
      if (P <> nil) and (E.Project = P) then
      begin
        Result := E.Pas;
        Exit;
      end;
      if (Result = '') and not E.Beside then
        Result := E.Pas;
    end;
end;

{ the unit (its source) and the form (its .dfm text) of form class ClassName - P's first (two
  projects of the group may have forms of one name): an open page of P's (with what is not
  saved), another open page, a unit of P whose .dfm declares that class, a unit of another
  project of the group (FormUnitOf) whose form file declares that class now }
function TAppBuilder.FindFormClass(const ClassName: string; P: TSdProject; out Pas, Dfm: string): Boolean;
const
  FormMapRenewMs = 1000;
var
  I, Pass: Integer;
  N, C, F: string;
  E: TSdEncoding;
begin
  Result := True;
  for Pass := 0 to 1 do
    for I := 0 to FPages.Count - 1 do
      if Pages[I].HasForm and SameText(Pages[I].FormClass, ClassName) and
        ((Pass = 1) or ((P <> nil) and (P.FindUnit(Pages[I].FileName) <> nil))) then
      begin
        Pas := Pages[I].GetSource;
        Dfm := Pages[I].CurrentDfm;
        Exit;
      end;
  Pas := '';
  { the map may be older than a form file written since (by another program): a class it does not have, or a form
    file that declares another class now, makes it again once - unless it was made just now - and looks again }
  for Pass := 0 to 1 do
  begin
    F := FormUnitOf(ClassName, P);
    Result := (F <> '') and ReadFormHeader(ChangeFileExt(F, '.dfm'), Dfm, N, C) and SameText(C, ClassName);
    if Result or (GetTickCount - FFormMapTick < FormMapRenewMs) then
      Break;
    FFormMapStale := True;
  end;
  if Result then
    Pas := ReadSourceFile(F, E) // as the editor has it
  else
    Dfm := '';
end;

{ visual form inheritance: the forms of ClassName and its ancestors, the first ancestor first -
  P's forms first; Base: the class the first of them derives from (TForm, TFrame, TDataModule ...) }
function TAppBuilder.AncestorDfms(const ClassName: string; Dfms: TStrings; P: TSdProject; Base: PString): Boolean;
begin
  Result := AncestorChain(ClassName, Dfms, nil, P, Base);
end;

{ AncestorDfms with the classes of the forms too, in the same order (Classes nil: not wanted) }
function TAppBuilder.AncestorChain(const ClassName: string; Dfms, Classes: TStrings; P: TSdProject;
  Base: PString): Boolean;
var
  Cls, Pas, Dfm: string;
  Guard: Integer;
begin
  Result := False;
  Dfms.Clear;
  if Classes <> nil then
    Classes.Clear;
  Cls := ClassName;
  for Guard := 1 to 16 do
  begin
    if not FindFormClass(Cls, P, Pas, Dfm) then
      Exit;
    Dfms.Insert(0, Dfm);
    if Classes <> nil then
      Classes.Insert(0, Cls);
    if not IsInheritedDfm(Dfm) then
    begin
      if Base <> nil then
        Base^ := FSGetAncestorName(Pas, Cls);
      Result := True;
      Exit;
    end;
    Cls := FSGetAncestorName(Pas, Cls);
  end;
end;

{ frame class Cls is Target, derives from it or holds it - itself or in a frame it holds, at any
  depth: such a frame placed in Target would hold itself }
function TAppBuilder.FrameRefersTo(const Cls, Target: string; P: TSdProject; Depth: Integer): Boolean;
var
  Dfms, Classes, Lines: TStringList;
  I, K: Integer;
  N, C: string;
begin
  Result := (Target <> '') and SameText(Cls, Target);
  if Result or (Target = '') or (Depth > 8) then
    Exit;
  Dfms := TStringList.Create;
  Classes := TStringList.Create;
  Lines := TStringList.Create;
  try
    if not AncestorChain(Cls, Dfms, Classes, P, nil) then
      Exit;
    Result := Classes.IndexOf(Target) >= 0;
    I := 0;
    while not Result and (I < Dfms.Count) do
    begin
      Lines.Text := Dfms[I];
      for K := 1 to Lines.Count - 1 do // the first line is the frame's own
        if SameText(Copy(TrimLeft(Lines[K]), 1, 7), 'inline ') and DfmObjectHeader(Lines[K], N, C) and
          FrameRefersTo(C, Target, P, Depth + 1) then
        begin
          Result := True;
          Break;
        end;
      Inc(I);
    end;
  finally
    Lines.Free;
    Classes.Free;
    Dfms.Free;
  end;
end;

{ "Select frame to insert": the frames of project P - form name and class of each unit whose chain
  of project forms ends at TFrame (an open page's form as it is now), in the project's order; not
  the class designed (Designed), nor a frame that derives from it or holds it }
procedure TAppBuilder.ProjectFrames(P: TSdProject; const Designed: string; Names, Classes: TStrings);
var
  I: Integer;
  Pg: TEditorPage;
  T, FN, FC, Base: string;
  Dfms: TStringList;
begin
  Dfms := TStringList.Create;
  try
    for I := 0 to P.UnitCount - 1 do
    begin
      Pg := FindPage(P.Units[I].FileName);
      if (Pg <> nil) and Pg.HasForm then
        FC := Pg.FormClass
      else if not ReadFormClass(ChangeFileExt(P.Units[I].FileName, '.dfm'), FN, FC) then
        Continue;
      if (FC = '') or (Classes.IndexOf(FC) >= 0) then
        Continue;
      Base := '';
      if not AncestorChain(FC, Dfms, nil, P, @Base) or not SameText(Base, 'TFrame') or
        FrameRefersTo(FC, Designed, P, 0) or not DfmObjectHeader(Dfms[Dfms.Count - 1], FN, T) then
        Continue;
      Names.Add(FN);
      Classes.Add(FC);
    end;
  finally
    Dfms.Free;
  end;
end;

{ Delphi 6's Frames tool placed on designer D: "Select frame to insert" with the frames of the
  designed unit's project (else the active one), then the chosen frame at ScreenPt (Drop) or in
  the selected container (TFormDesigner.PlaceFrame); Delphi's messages without a project or a
  frame. True: a frame was placed }
function TAppBuilder.InsertFrame(D: TFormDesigner; Drop: Boolean; const ScreenPt: TPoint): Boolean;
var
  I, Idx: Integer;
  Pg: TEditorPage;
  P: TSdProject;
  Designed: string;
  Names, Classes: TStringList;
begin
  Result := False;
  { a data module, a placed frame there: refused before a frame is asked for }
  if (D = nil) or not D.FramePlaceable(Drop, ScreenPt) then
    Exit;
  Pg := nil;
  for I := 0 to FPages.Count - 1 do
    if Pages[I].Designer = D then
      Pg := Pages[I];
  P := nil;
  if Pg <> nil then
  begin
    P := FGroup.ProjectForFile(Pg.FileName);
    Designed := Pg.FormClass;
  end
  else
    Designed := D.GetRootClassName;
  if P = nil then
    P := FProject;
  if P = nil then
  begin
    MessageBox(Handle, 'No project open. To insert a frame a project must be open', AppTitle,
      MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  Names := TStringList.Create;
  Classes := TStringList.Create;
  try
    ProjectFrames(P, Designed, Names, Classes);
    if Names.Count = 0 then
    begin
      MessageBox(Handle, 'No frames in project. To create a frame select File|New|Frame', AppTitle,
        MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    Idx := 0;
    if ListDialog(Self, 'Select frame to insert', Names, Idx) and (Idx >= 0) and (Idx < Classes.Count) then
      Result := D.PlaceFrame(Classes[Idx], Drop, ScreenPt);
  finally
    Classes.Free;
    Names.Free;
  end;
end;

{ a component of Page's form or frame was renamed - its designer asks before the name changes:
  once the rename is done (WMInheritRename), the open forms built from that form or frame rename
  their "inherited" entries for it, so that their changes to it stay }
procedure TAppBuilder.QueueInheritRename(Page: TEditorPage; const OldName, NewName: string);
begin
  if (Page = nil) or not Page.HasForm or (Page.FormClass = '') then
    Exit;
  if FInheritRenames = nil then
    FInheritRenames := TStringList.Create;
  if FInheritRenames.Count = 0 then
    PostMessage(Handle, WM_SDINHERITRENAME, 0, 0);
  FInheritRenames.Add(Page.FormClass + '|' + OldName + '|' + NewName);
end;

{ the renames queued: every other open page with a form whose text has entries for the renamed
  component takes its text with them renamed - its designer reads it again with the form or frame
  as it is now (the new name), a page without a designer keeps the text; files not open are not
  touched }
procedure TAppBuilder.WMInheritRename(var Message: TMessage);
var
  Q: TStringList;
  I, K, P1, P2: Integer;
  X, OldName, NewName, Text, NewText: string;
  Pg: TEditorPage;
  Prj: TSdProject;
begin
  if (FInheritRenames = nil) or FClosing then
    Exit;
  Q := FInheritRenames;
  FInheritRenames := nil;
  try
    for I := 0 to Q.Count - 1 do
    begin
      P1 := Pos('|', Q[I]);
      P2 := P1 + Pos('|', Copy(Q[I], P1 + 1, MaxInt));
      X := Copy(Q[I], 1, P1 - 1);
      OldName := Copy(Q[I], P1 + 1, P2 - P1 - 1);
      NewName := Copy(Q[I], P2 + 1, MaxInt);
      for K := 0 to FPages.Count - 1 do
      begin
        Pg := Pages[K];
        if not Pg.HasForm or SameText(Pg.FormClass, X) then
          Continue;
        Prj := FGroup.ProjectForFile(Pg.FileName);
        if Prj = nil then
          Prj := FProject;
        Text := Pg.CurrentDfm;
        NewText := RenameInheritedEntries(Text, X, OldName, NewName, Prj);
        if NewText <> Text then
          Pg.TakeChangedForm(NewText);
      end;
    end;
  finally
    Q.Free;
  end;
end;

{ form text Text with its "inherited" entries for component OldName of form or frame class X
  renamed NewName: those in the blocks whose names are X's - the root of a form built on X, a
  placed frame of X or of a frame built on it, the containers in them -, not those of another
  frame placed in such a block, which has names of its own. A block of a form or frame of the
  project (P's first) has X's names when its chain of project forms holds X; any other class's
  block has its parent's }
function TAppBuilder.RenameInheritedEntries(const Text, X, OldName, NewName: string; P: TSdProject): string;
var
  L, Known, Dfms, Classes: TStringList;
  Own: array of Boolean; // per open block: its names are X's
  Depth, I, Q, C: Integer;
  T, Kw, N, Cls, Indent: string;
  Parent, Changed: Boolean;

  procedure Push(Value: Boolean);
  begin
    if Depth >= Length(Own) then
      SetLength(Own, Depth + 16);
    Own[Depth] := Value;
    Inc(Depth);
  end;

  { the names of a block of class ACls: X's or not for a form or frame of the project, the
    parent's for a component of a package (Known: '1', '0', '-' per class, asked once) }
  function NamesOf(const ACls: string; InParent: Boolean): Boolean;
  var
    K: Integer;
    V: string;
  begin
    K := Known.IndexOfName(ACls);
    if K >= 0 then
      V := ValueFromIndex(Known, K)
    else
    begin
      if DesignHost.FindComponentClass(ACls) <> nil then
        V := '-'
      else if AncestorChain(ACls, Dfms, Classes, P, nil) then
      begin
        if Classes.IndexOf(X) >= 0 then
          V := '1'
        else
          V := '0';
      end
      else
        V := '-';
      Known.Add(ACls + '=' + V);
    end;
    if V = '-' then
      Result := InParent
    else
      Result := V = '1';
  end;

begin
  Result := Text;
  if (X = '') or (OldName = '') or SameText(OldName, NewName) then
    Exit;
  L := TStringList.Create;
  Known := TStringList.Create;
  Dfms := TStringList.Create;
  Classes := TStringList.Create;
  try
    L.Text := Text;
    Depth := 0;
    Changed := False;
    for I := 0 to L.Count - 1 do
    begin
      T := Trim(L[I]);
      if (T = 'end') or (Copy(T, 1, 4) = 'end>') then
      begin
        if Depth > 0 then
          Dec(Depth);
        Continue;
      end;
      if Depth = 0 then
        Parent := False
      else
        Parent := Own[Depth - 1];
      { a collection's item: an "end" closes it as well }
      if T = 'item' then
      begin
        Push(Parent);
        Continue;
      end;
      Q := Pos(' ', T);
      C := Pos(':', T);
      if (Q = 0) or (C < Q) then
        Continue;
      Kw := LowerCase(Copy(T, 1, Q - 1));
      if (Kw <> 'object') and (Kw <> 'inherited') and (Kw <> 'inline') then
        Continue;
      N := Trim(Copy(T, Q + 1, C - Q - 1));
      Cls := Trim(Copy(T, C + 1, MaxInt));
      if Pos(' ', Cls) > 0 then
        Cls := Copy(Cls, 1, Pos(' ', Cls) - 1);
      if (Depth > 0) and Parent and (Kw = 'inherited') and SameText(N, OldName) then
      begin
        Indent := Copy(L[I], 1, Length(L[I]) - Length(TrimLeft(L[I])));
        L[I] := Indent + Copy(T, 1, Q) + NewName + Copy(T, C, MaxInt);
        Changed := True;
      end;
      Push(NamesOf(Cls, Parent));
    end;
    if Changed then
      Result := L.Text;
  finally
    Classes.Free;
    Dfms.Free;
    Known.Free;
    L.Free;
  end;
end;

{ Run | Attach to Process: a running program (Delphi's dialog); its breakpoints are the open
  project's }
{ where a program's modules lie here: the project's output, its packages', Delphi 6's Bin (the run-time
  packages) - the debug information of a remote program's modules, the files a remote Run sends }
procedure TAppBuilder.ModuleFolders(Dirs: TStrings);
begin
  Dirs.Clear;
  if FProject <> nil then
  begin
    Dirs.Add(ExtractFileDir(FProject.ExeName));
    Dirs.Add(FProject.PackageOutputDir);
  end;
  { a Win64 program's run-time packages are RAD Studio's 64-bit ones }
  if (FProject <> nil) and (FProject.Platform = spWin64) then
  begin
    if Win64PackageDir <> '' then Dirs.Add(Win64PackageDir);
  end
  else
    Dirs.Add(ExcludeTrailingPathDelimiter(DelphiBin));
end;

{ before a remote Run: the program (Exe, here) at RemoteExe there, the project's output beside it when Exe is its
  host, and the run-time packages they import, each when the one there differs. False, said in a box, when one
  cannot be sent }
function TAppBuilder.DeployToRemote(const Exe, RemoteExe: string): Boolean;
var
  Dirs, Local, Remote: TStringList;
  Error: string;
begin
  Dirs := TStringList.Create;
  Local := TStringList.Create;
  Remote := TStringList.Create;
  try
    ModuleFolders(Dirs);
    DeployFiles(Exe, RemoteExe, FProject.ExeName, Dirs, Local, Remote);
    Result := DeployRemote(FDebug.Debugger.Target as TDbgRemoteTarget, Local, Remote, FDebug.AddLog, Error);
    if not Result then
      MessageBox(Handle, PChar('Unable to send the program to the remote machine:'#13#10 + Error), 'Error',
        MB_OK or MB_ICONERROR);
  finally
    Remote.Free;
    Local.Free;
    Dirs.Free;
  end;
end;

procedure TAppBuilder.PrepareDebug(Dirs: TStrings);
begin
  SyncAllBreakpoints;
  DebugSourceDirs(Dirs);
  ModuleFolders(FDebug.Debugger.ModuleDirs);
  ShowBottom(BT_LOG);
  { the leaks of the run before go; the active project's option asks for this run's }
  FRun.LeaksView.Clear;
  FDebug.Debugger.ReportLeaks := (FProject <> nil) and FProject.ReportMemoryLeaks;
end;

{ --- the program the IDE runs, watched (SdRunTools) --- }

procedure TAppBuilder.DiagStart(Pid: Cardinal; const Name: string);
begin
  FRun.DiagStart(Pid, Name);
end;

{ the debugger attached to process Pid of the machine Machine ('' this one; else D6 Studio Remote Debugger's
  there) - Run | Attach to Process, an expert's AttachProcess }
procedure TAppBuilder.AttachTo(Pid: Cardinal; const Machine: string);
var
  Dirs: TStringList;
  Error: string;
begin
  if FDebug.Active then
    Exit;
  if not FDebug.UseMachine(Machine, '', Error) then
  begin
    MessageBox(Handle, PChar(Format('Unable to connect to D6 Studio Remote Debugger on %s:'#13#10'%s', [Machine, Error])),
      'Error', MB_OK or MB_ICONERROR);
    Exit;
  end;
  Dirs := TStringList.Create;
  try
    PrepareDebug(Dirs);
    FDebug.Attach(Pid, Dirs);
  finally
    Dirs.Free;
  end;
end;

{ Run | Attach to Process: the active project's remote host (Run | Parameters | Remote) offered among the computers }
procedure TAppBuilder.AttachToProcess;
var
  Pid: Cardinal;
  Machine, Suggested: string;
begin
  if FDebug.Active then
    Exit;
  Suggested := '';
  if FProject <> nil then
    Suggested := Trim(FProject.OptStr('Parameters', 'RemoteHost', ''));
  if AttachDialog(Self, FDebug.MachineProcesses, Suggested, Pid, Machine) then
    AttachTo(Pid, Machine);
end;

function TAppBuilder.StartDebug(StopAtEntry: Boolean): Boolean;
var
  Dirs: TStringList;
  Host, WorkDir, Params, Env, Machine, RemoteExe, Error: string;
  Remote: Boolean;
  P: TSdProject;
begin
  Result := False;
  if IsAndroid(FProject) then
  begin
    Result := RunOnDevice(DebuggerOptions.Integrated);
    Exit;
  end;
  if (FProject = nil) or not RunTarget(Host) then
    Exit;
  { Debugger Options | Integrated debugging off: the program runs on its own }
  if not DebuggerOptions.Integrated then
  begin
    Result := RunWithoutDebugging;
    Exit;
  end;
  { Run | Parameters | Remote: Debug project on remote machine - the program's path there, the machine of
    D6 Studio Remote Debugger }
  Remote := FProject.OptInt('Parameters', 'RemoteDebug', 0) <> 0;
  Machine := '';
  RemoteExe := '';
  if Remote then
  begin
    Machine := Trim(FProject.OptStr('Parameters', 'RemoteHost', ''));
    RemoteExe := Trim(FProject.OptStr('Parameters', 'RemotePath', ''));
    if (Machine = '') or (RemoteExe = '') then
    begin
      MessageBox(Handle, 'To debug on a remote machine, Run | Parameters | Remote needs the remote path of the ' +
        'program and the remote host.', AppTitle, MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
  end;
  P := FProject;
  if not DoCompile(False, True, False) or (FProject <> P) then
    Exit;
  { a Win64 program on this computer: through the 64-bit debugger agent, which D6 Studio starts }
  if not Remote and (P.Platform = spWin64) then
  begin
    if not FDebug.UseLocalAgent64(Error) then
    begin
      MessageBox(Handle, PChar('Unable to debug the 64-bit program:'#13#10 + Error), 'Error', MB_OK or MB_ICONERROR);
      Exit;
    end;
  end
  else if not FDebug.UseMachine(Machine, RemoteExe, Error) then
  begin
    MessageBox(Handle, PChar(Format('Unable to connect to D6 Studio Remote Debugger on %s:'#13#10'%s'#13#10#13#10 +
      'It must run there and the firewall let its port through.', [Machine, Error])), 'Error', MB_OK or MB_ICONERROR);
    Exit;
  end;
  if Remote and not DeployToRemote(Host, RemoteExe) then
  begin
    FDebug.ForgetMachine;
    Exit;
  end;
  { the session's project: its folders are the debugger's, another project may become active
    while it runs }
  FDebugProject := P;
  Dirs := TStringList.Create;
  try
    PrepareDebug(Dirs);
    if Remote then
    begin
      { there: its parameters, its folder (else the program's), its machine's environment }
      Params := FProject.OptStr('Parameters', 'RemoteParams', '');
      WorkDir := FProject.OptStr('Parameters', 'RemoteCWD', '');
      Env := '';
    end
    else
    begin
      Params := FProject.OptStr('Parameters', 'RunParams', '');
      WorkDir := FProject.OptStr('Parameters', 'DebugCWD', '');
      if WorkDir = '' then
        WorkDir := FolderArg(FProject.OutputDir);
      Env := ProjectEnvironment(FProject);
    end;
    Result := FDebug.Run(Host, Params, WorkDir, Dirs, StopAtEntry, Env);
  finally
    Dirs.Free;
    if Result and FDebug.Active then
      FDebugProject := P
    else
      FDebugProject := nil;
  end;
end;

{ ---------------------------------------------------------------- debugger callbacks }

{ the execution point is on one page at most, the one DebugLocation marked: the others' documents
  stay where they are (a page that is not shown has its text in the hidden worker window while it
  is worked on) }
procedure TAppBuilder.ClearExecMarkers;
begin
  if (FExecPage <> nil) and (FPages.IndexOf(FExecPage) >= 0) then
  begin
    FExecPage.Editor.MarkerDeleteAll(MK_EXEC);
    FExecPage.Editor.MarkerDeleteAll(MK_EXEC_LINE);
  end;
  FExecPage := nil;
  ClearInlineValues;
end;

const
  MaxInlineValuesKept = 5000; // the values of the stops before, at most: more begin again

procedure TAppBuilder.ClearInlineValues;
begin
  if (FValuesPage <> nil) and (FPages.IndexOf(FValuesPage) >= 0) then
    FValuesPage.ClearDebugValues;
  FValuesPage := nil;
end;

{ the values of the stop at the place of the frame shown (FValuesFile, FValuesLine), compared with those of the stops
  before; a new stop makes the values of the last one those of before }
procedure TAppBuilder.ShowInlineValues;
var
  I, K: Integer;
begin
  ClearInlineValues;
  if not FDebug.Paused or (FValuesFile = '') or (FValuesLine <= 0) then
    Exit;
  if FValuesStop <> FDebug.StopCount then
  begin
    FValuesStop := FDebug.StopCount;
    if FValuesBefore.Count > MaxInlineValuesKept then
      FValuesBefore.Clear;
    for I := 0 to FValuesNow.Count - 1 do
    begin
      K := FValuesBefore.IndexOfName(FValuesNow.Names[I]);
      if K >= 0 then
        FValuesBefore[K] := FValuesNow[I]
      else
        FValuesBefore.Add(FValuesNow[I]);
    end;
    FValuesNow.Clear;
  end;
  if not DebuggerOptions.InlineValues then
    Exit;
  FValuesPage := FindPage(FValuesFile);
  if FValuesPage = nil then
    Exit;
  FValuesPage.ShowDebugValues(FValuesLine - 1, ValidInlineValueLength(DebuggerOptions.InlineValueLength),
    FValuesBefore, FValuesNow);
end;

procedure TAppBuilder.DebugLocation(const FileName: string; Line: Integer);
var
  P: TEditorPage;
begin
  ClearExecMarkers;
  if not FileExists(FileName) then
    Exit;
  { where the program stopped is no jump of the user's (Delphi 6 records none) }
  Inc(FNavLock);
  try
    P := ShowFileLine(FileName, Line, 1);
  finally
    Dec(FNavLock);
  end;
  if (P <> nil) and FDebug.Paused and SameText(FDebug.ExecFile, FileName) and (FDebug.ExecLine = Line) then
  begin
    P.Editor.MarkerAdd(Line - 1, MK_EXEC);
    P.Editor.MarkerAdd(Line - 1, MK_EXEC_LINE);
    FExecPage := P;
  end;
  { the values of the place shown: the stop's, or the frame's chosen in the Call Stack }
  if (P <> nil) and FDebug.Paused then
  begin
    FValuesFile := FileName;
    FValuesLine := Line;
    ShowInlineValues;
  end;
end;

{ the debugger's visualizers: the types the source declares for Exprs as if written at the start of
  FileName's line Line (its first character that is no blank) }
procedure TAppBuilder.DebugDeclaredTypes(const FileName: string; Line: Integer; Exprs, Types: TStrings;
  const Bases: array of string);
var
  Src: string;
  P, L: Integer;
begin
  Types.Clear;
  if (FindPage(FileName) = nil) and not FileExistsU(FileName) then
    Exit;
  Src := SourceOf(FileName);
  P := 1;
  L := 1;
  while (L < Line) and (P <= Length(Src)) do
  begin
    if Src[P] = #10 then
      Inc(L);
    Inc(P);
  end;
  if L < Line then
    Exit;
  while (P <= Length(Src)) and (Src[P] in [' ', #9]) do
    Inc(P);
  FCodeInsight.ExprTypeNames(FileName, Src, P - 1, Exprs, Types, Bases);
end;

{ the program runs for longer than a step: what showed the last stop goes now }
procedure TAppBuilder.DebugRunning(Sender: TObject);
begin
  if FClosing then
    Exit;
  ClearExecMarkers;
  DebugStateChange(Sender);
end;

procedure TAppBuilder.DebugStateChange(Sender: TObject);
var
  I: Integer;
begin
  if FClosing then
    Exit;
  { Debug Tests: the test host ended }
  if not FDebug.Active then
    FTests.DebugEnded;
  { Edit and Continue: the code a session starts with; Program Reset and Run after a refusal }
  FEnc.DebugStateChanged(FDebug.Active);
  { the value tip showed the program as it was stopped }
  if ValueTip <> nil then
    ValueTip.HideTip;
  if not FDebug.Active then
  begin
    FDebugProject := nil;
    { a new session compares with none of this one's values }
    FValuesBefore.Clear;
    FValuesNow.Clear;
    FValuesFile := '';
  end;
  { the experts' debugger notifiers (process created / destroyed, threads stopped / running) }
  OtaDebugStateChanged;
  FRun.DiagFollowDebugger;
  { ended, or stopped where there is no source (the CPU view shows the place): no arrow; while it
    runs the arrow goes with DebugRunning (a step keeps it until the next one is set: no blink) }
  if not FDebug.Active or (FDebug.Paused and (FDebug.ExecLine = 0)) then
    ClearExecMarkers;
  for I := 0 to FPages.Count - 1 do
    RefreshBreakMarkers(Pages[I]);
  UpdateCaption;
  if FDebug.ShownPaused then
  begin
    if not FDebug.Paused then
      Exit; // a step: the stop before stays shown
    StatusBar.Panels[spMessage].Text := 'Process stopped.';
    if FCpuStepping then
      FCpuView.FocusDisasm;
    { the local variables, where Messages or the Event Log were shown }
    if (FBottomPanels[BT_LOCALS].Group.Active = FBottomPanels[BT_MESSAGES]) or
      (FBottomPanels[BT_LOCALS].Group.Active = FBottomPanels[BT_LOG]) then
      ShowBottom(BT_LOCALS);
  end
  else if FDebug.Active then
    StatusBar.Panels[spMessage].Text := 'Running.'
  else if FDebug.Debugger.Detached then
    StatusBar.Panels[spMessage].Text := 'Process detached.'
  else
    StatusBar.Panels[spMessage].Text := 'Process terminated.';
  RunStateChanged(FDebug.ShownRunning, FDebug.Active);
end;

{ Environment Options | Preferences | Minimize on run: while the program runs the IDE is
  minimized; a stop (breakpoint, exception) brings the IDE back - once a session }
{ a debug session ends because the IDE or the project closes: FDebug.Stop only terminates the
  program and its state change arrives later, so the arrangement of the run (debug desktop)
  goes back now - before the layout and the desktop are saved }
procedure TAppBuilder.StopDebugNow;
begin
  if not FDebug.Active then
    Exit;
  FDebug.Stop;
  RunStateChanged(False, False);
end;

procedure TAppBuilder.RunStateChanged(Running, Active: Boolean);
var
  I: Integer;
begin
  { View | Desktops | Set Debug Desktop: that arrangement while the debugger runs, then the
    one before }
  FDesktops.DebugChanged(Active);
  { Debugger Options | Mark buffers read-only on run: the files can be read, not changed, while
    the debug session lasts; the ones it locked are unlocked after it }
  if Active and not FRunLocked and DebuggerOptions.MarkReadOnly then
  begin
    FRunLocked := True;
    for I := 0 to FPages.Count - 1 do
      LockForRun(Pages[I]);
  end
  else if not Active and FRunLocked then
  begin
    FRunLocked := False;
    for I := 0 to FLockedPages.Count - 1 do
      if FPages.IndexOf(FLockedPages[I]) >= 0 then
        TEditorPage(FLockedPages[I]).Editor.ReadOnly := False;
    FLockedPages.Clear;
  end;
  if Running and not FRunHidden then
  begin
    FRunHidden := True;
    FRunMinimized := False;
    if EnvOptions.MinimizeOnRun and not IsIconic(Application.Handle) then
    begin
      Application.Minimize;
      FRunMinimized := True;
    end;
  end
  else if not Running and FRunHidden then
  begin
    if FRunMinimized then
      Application.Restore;
    FRunMinimized := False;
    if not Active then
      FRunHidden := False;
  end;
end;

procedure TAppBuilder.DebugBreakpointsChanged(Sender: TObject);
var
  I: Integer;
begin
  if FClosing then
    Exit;
  for I := 0 to FPages.Count - 1 do
    RefreshBreakMarkers(Pages[I]);
  FCpuView.BreakpointsChanged;
  OtaBreakpointsChanged;
end;

procedure TAppBuilder.RefreshBreakMarkers(Page: TEditorPage);

  procedure Mark(Ed: TSciEdit; const FileName: string);
  var
    I: Integer;
    BP: TDbgBreakpoint;
  begin
    Ed.MarkerDeleteAll(MK_BREAK);
    Ed.MarkerDeleteAll(MK_BREAK_DISABLED);
    Ed.MarkerDeleteAll(MK_BREAK_INVALID);
    Ed.MarkerDeleteAll(MK_BREAK_LINE);
    Ed.MarkerDeleteAll(MK_BREAK_DISABLED_LINE);
    Ed.MarkerDeleteAll(MK_BREAK_INVALID_LINE);
    for I := 0 to FDebug.BreakpointCount - 1 do
    begin
      BP := FDebug.Breakpoint(I);
      if not SameText(BP.FileName, FileName) or (BP.Line < 1) or (BP.Line > Ed.LineCount) then
        Continue;
      if not BP.Enabled then
      begin
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK_DISABLED);
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK_DISABLED_LINE);
      end
      else if FDebug.Active and not BP.Valid then
      begin
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK_INVALID);
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK_INVALID_LINE);
      end
      else
      begin
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK);
        Ed.MarkerAdd(BP.Line - 1, MK_BREAK_LINE);
      end;
    end;
  end;

begin
  Mark(Page.Editor, Page.FileName);
{$IFDEF RAD6}
  { a C++ page's .h tab has an editor of its own: its own file's breakpoints (once read) }
  if Page.IsCpp and Page.HeaderLoaded then
    Mark(Page.HeaderEditor, Page.HeaderFile);
{$ENDIF}
end;

procedure TAppBuilder.SyncBreakpoints(Page: TEditorPage);

  { the markers of Ed into the engine, as the file's breakpoints }
  procedure Sync(Ed: TSciEdit; const FileName: string);
  const
    Mask = (1 shl MK_BREAK) or (1 shl MK_BREAK_DISABLED) or (1 shl MK_BREAK_INVALID);
  var
    Lines: TList;
    L: Integer;
  begin
    Lines := TList.Create;
    try
      L := Ed.MarkerNext(0, Mask);
      while L >= 0 do
      begin
        Lines.Add(Pointer(L + 1));
        L := Ed.MarkerNext(L + 1, Mask);
      end;
      FDebug.SetFileBreakpoints(FileName, Lines);
    finally
      Lines.Free;
    end;
  end;

begin
  { marker lines move while the text is edited: write them back to the engine }
  if Page = nil then
    Exit;
{$IFDEF RAD6}
  { a C++ source (a .h opened alone too): its markers and, for a .cpp page, its header's (once read) }
  if not Page.IsPascal then
  begin
    if Page.CanBreakpoint then
    begin
      Sync(Page.Editor, Page.FileName);
      if Page.IsCpp and Page.HeaderLoaded then
        Sync(Page.HeaderEditor, Page.HeaderFile);
    end;
    Exit;
  end;
{$ENDIF}
  if not Page.IsPascal then
    Exit;
  Sync(Page.Editor, Page.FileName);
end;

{ the breakpoints of every open page into the engine (before a run, an attach, a close) }
procedure TAppBuilder.SyncAllBreakpoints;
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do
    SyncBreakpoints(Pages[I]);
end;

{ ---------------------------------------------------------------- designer environment }

procedure TAppBuilder.DesSelectionChanged(D: TFormDesigner);
begin
  if FClosing then
    Exit;
  if (ActivePage <> nil) and (ActivePage.Designer = D) then
  begin
    FInspector.SetDesigner(D);
    if FObjTree.Designer = D then
      FObjTree.SyncSelection;
  end;
end;

procedure TAppBuilder.DesModified(D: TFormDesigner);
begin
  if FClosing then
    Exit;
  if FInspector.Designer = D then
    FInspector.RefreshValues;
  { a name or a caption the Object TreeView shows may have changed: the nodes' texts at StructTimer }
  if FObjTree.Designer = D then
    FObjTreeTexts := True;
  UpdateStatus;
end;

procedure TAppBuilder.DesStructureChanged(D: TFormDesigner);
begin
  if FClosing then
    Exit;
  if FInspector.Designer = D then
    FInspector.StructureChanged;
  { the Object TreeView's nodes may point to deleted components until StructTimer }
  if FObjTree.Designer = D then
  begin
    FObjTree.Outdated;
    FObjTreeDirty := True;
  end;
  StructTimer.Enabled := False;
  StructTimer.Enabled := True;
end;

{ a component goes (TDesignEnvironment.OnItemDeleted): the inspector's rows of it and the Object
  TreeView's nodes are let go of at once - the structure is reported after the message }
procedure TAppBuilder.DesItemDeleted(D: TFormDesigner; Item: TPersistent);
begin
  if FClosing then
    Exit;
  { also when the inspector shows another designer's form: an expanded reference may show this one's
    component (Label1.FocusControl -> Form2.Edit1); rows are matched by pointer. That designer reports
    nothing: its rows are made again now (the reference was cleared before the component left its owner) }
  if FInspector.ItemDeleted(Item) and (FInspector.Designer <> D) and (FInspector.Designer <> nil) then
    FInspector.SelectionChanged;
  if FObjTree.Designer = D then
  begin
    FObjTree.Outdated;
    FObjTreeDirty := True;
    StructTimer.Enabled := False;
    StructTimer.Enabled := True;
  end;
end;

procedure TAppBuilder.DesFocusInspector(Key: Char; const PropName: string);
begin
  ShowDockPanel(FInspPanel);
  FInspector.FocusProperty(Key, PropName);
end;

procedure TAppBuilder.DesVerbExecute(Sender: TObject);
var
  D: TFormDesigner;
begin
  D := ActiveDesigner;
  if D <> nil then
    D.ExecuteVerb(TAction(Sender).Tag);
end;

{ an item of the code editor's menu that is a command of the main menu under Delphi's other name }
procedure TAppBuilder.ActTwin(Sender: TObject);
var
  A: TAction;
begin
  A := TwinCommand(Sender);
  if A <> nil then
    A.Execute;
end;

{ the command A is a menu's twin action of (nil: A is none) }
function TAppBuilder.TwinCommand(A: TObject): TAction;
var
  I: Integer;
begin
  for I := 0 to High(FTwins) do
    if FTwins[I, 0] = A then
    begin
      Result := FTwins[I, 1];
      Exit;
    end;
  Result := nil;
end;

{ pairs of twin and command }
procedure TAppBuilder.AddTwins(const Pairs: array of TAction);
var
  I, N: Integer;
begin
  I := 0;
  while I < High(Pairs) do
  begin
    N := Length(FTwins);
    SetLength(FTwins, N + 1);
    FTwins[N, 0] := Pairs[I];
    FTwins[N, 1] := Pairs[I + 1];
    Inc(I, 2);
  end;
end;

{ The designer's context menu, Delphi 6's: the verbs of the component editor, the Edit and Control
  submenus, the verbs of the selection editors (DesignPopupPopup), then Delphi's designer commands.
  Its commands are the main menu's actions themselves (caption, icon, shortcut, state and the
  routing in one place): the right click that opens the menu has put the keyboard on the design
  surface, so ActEdit sends the Edit submenu's commands to this designer. }
procedure TAppBuilder.DesContextMenu(D: TFormDesigner; const ScreenPt: TPoint);
begin
  FVerbDesigner := D;
  DesignPopup.Popup(ScreenPt.X, ScreenPt.Y);
end;

{ the verbs, as the menu opens (also when the test channel opens it): an action each, in
  VerbActions, its item made ready by its editor (PrepareItem through SdDesignMenus) - for the
  designer the right click was on, else the active one. The component editor's go to the top, a
  line under them when one of them shows; the selection editors' (experts' commands) after the
  Control submenu. As in Delphi's designer, Edit is enabled when one of its commands is, and
  Control (the z-order) shows when a control of the form is selected. }
procedure TAppBuilder.DesignPopupPopup(Sender: TObject);
var
  D: TFormDesigner;
  Verbs: TStringList;
  Item: TMenuItem;
  I, CompVerbs: Integer;
  Shown, Controls: Boolean;
begin
  D := FVerbDesigner;
  FVerbDesigner := nil;
  if D = nil then
    D := ActiveDesigner;
  DropVerbs;
  UpdateActionStates;
  Shown := False;
  Controls := False;
  if D <> nil then
  begin
    Verbs := TStringList.Create;
    try
      CompVerbs := D.GetVerbs(Verbs);
      for I := 0 to Verbs.Count - 1 do
      begin
        if I < CompVerbs then
          Item := NewActionItem(DesignPopup.Items, NewAction(VerbActions, Verbs[I], '', I, DesVerbExecute), I)
        else
          Item := NewActionItem(DesignPopup.Items, NewAction(VerbActions, Verbs[I], '', I, DesVerbExecute),
            pmDesignSelSep.MenuIndex);
        D.PrepareVerb(I, MenuItemIntf(Item, VerbActions));
        if I < CompVerbs then
          Shown := Shown or Item.Visible;
      end;
    finally
      Verbs.Free;
    end;
    Controls := SelectedControlCount(D) > 0;
  end;
  pmDesignVerbSep.Visible := Shown;
  pmDesignEdit.Enabled := EditUndoCommand.Enabled or EditCutCommand.Enabled or EditCopyCommand.Enabled or
    EditPasteCommand.Enabled or EditDeleteCommand.Enabled or EditSelectAllCommand.Enabled;
  pmDesignControl.Visible := Controls;
end;

procedure TAppBuilder.CompBarStatus(Sender: TObject);
begin
  if FCompPanel = nil then
    Exit;
  FCompPanel.StatusText := FCompBar.StatusText;
  FCompPanel.StatusColor := FCompBar.List.Color;
  FCompPanel.StatusTextColor := FCompBar.HeaderColor;
end;

{ the Components view's tool bar, while its Tool Bar option is on, is its panel's: the dock lays it out above the
  view's header }
procedure TAppBuilder.CompBarToolBar(Sender: TObject);
begin
  if FCompPanel = nil then
    Exit;
  if FCompBar.ToolBar then
    FCompPanel.ToolBar := FCompBar.Bar
  else
    FCompPanel.ToolBar := nil;
end;

{ Add to Form can add: a form is being designed }
procedure TAppBuilder.PaletteCanAdd(Sender: TObject; var Allowed: Boolean);
begin
  Allowed := ActiveDesigner <> nil;
end;

{ the palette's faces (the Components view's Enter or double click, the palette bar's double click): the item
  added to the designed form (PlaceComponent) }
procedure TAppBuilder.PaletteAdd(Sender: TObject; Item: TPaletteItem; After: Boolean; var Done: Boolean);
begin
  Done := ActiveDesigner <> nil;
  { the Frames tool: a frame of the project, in the selected container }
  if Item.IsFrames then
  begin
    Done := InsertFrame(ActiveDesigner, False, Point(0, 0));
    Exit;
  end;
  { a component template: its components, in the selected container }
  if Item.Template <> '' then
  begin
    if Done then
      ActiveDesigner.PasteText(ShiftTemplateText(Item.Template, 8, 8));
    Exit;
  end;
  PlaceComponent(Item.ComponentClass, After);
end;

{ a drag from a face of the palette onto the form: the form under the point takes it }
procedure TAppBuilder.PaletteCanDrop(Sender: TObject; const ScreenPt: TPoint; var Accept: Boolean);
begin
  Accept := DesignDropAllowed(ScreenPt);
end;

function TAppBuilder.DesignDropAllowed(const ScreenPt: TPoint): Boolean;
var
  P: TEditorPage;
  V: TWinControl;
  R: TRect;
begin
  P := ActivePage;
  if (P <> nil) and P.HasForm and not P.DesignView then
  begin
    if P.DiagramView then
      V := P.Diagram
    else
      V := P.Editor.Window;
    if (V <> nil) and V.HandleAllocated and IsWindowVisible(V.Handle) then
    begin
      GetWindowRect(V.Handle, R);
      if PtInRect(R, ScreenPt) then
        P.ShowDesign(True, False);
    end;
  end;
  Result := (ActiveDesigner <> nil) and (ActiveDesigner.ControlAtScreen(ScreenPt) <> nil);
end;

{ the components as form text (SdDataDrop) for the designed form - a data module takes no controls -, dropped as a
  component template is; what the kind's package could not make said in a message box }
function TAppBuilder.DropDataAt(const Drop: TSdDataDrop; const ScreenPt: TPoint): Boolean;
var
  D: TFormDesigner;
  Text: string;
begin
  Result := False;
  D := ActiveDesigner;
  if (D = nil) or (ActivePage = nil) or not DesignDropAllowed(ScreenPt) then
    Exit;
  try
    Text := DataDropText(Drop, D.Root, ActivePage.FileName, D.HostKind <> hkDataModule);
  except
    on E: Exception do
    begin
      ReportCaughtError('Data Explorer: a drop on the form', E);
      MessageBox(Handle, PChar(E.Message), 'Data Explorer', MB_OK or MB_ICONWARNING);
      Exit;
    end;
  end;
  if Text <> '' then
    Result := D.DropText(Text, ScreenPt);
end;

{ a face of the palette dropped an item on the designed form at ScreenPt (a drag, the tool's click): a frame of the
  project (the Frames tool), a component template's components, or the component }
procedure TAppBuilder.PaletteDrop(Sender: TObject; Item: TPaletteItem; const ScreenPt: TPoint; var Done: Boolean);
var
  D: TFormDesigner;
begin
  D := ActiveDesigner;
  if Item.IsFrames then
    Done := InsertFrame(D, True, ScreenPt)
  else if Item.Template <> '' then
    Done := (D <> nil) and D.DropText(Item.Template, ScreenPt)
  else
    Done := (D <> nil) and D.DropComponent(Item.ComponentClass, ScreenPt);
end;

{ a left click on the designed form while a tool is chosen - the engine's: on the palette bar, or on the hidden
  palette by an expert (SdOtaPalette) -: the tool goes there, as Delphi's palette places it; then the selector is
  down again, unless Shift is held }
function TAppBuilder.PaletteToolClick(Designer: TFormDesigner; const ScreenPt: TPoint;
  Shift: TShiftState): Boolean;
begin
  Result := (FPalette <> nil) and FPalette.DropTool(ScreenPt, ssShift in Shift);
end;

{ a component on the form being designed, inside the selected container (Enter or a double
  click in the Components view, View | Component List | Add to form); After (Shift with Enter or a
  double click): beside the one added last, if it is still on this form - in its container, 8 px
  right of and below it -, so that several in a row neither cover each other nor go into the one
  before (a panel just added is selected) }
procedure TAppBuilder.PlaceComponent(Cls: TComponentClass; After: Boolean = False);
var
  D: TFormDesigner;
  C, Prev: TComponent;
  Parent: TComponent;
begin
  D := ActiveDesigner;
  if (D = nil) or (Cls = nil) then
    Exit;
  Prev := nil;
  if After and (FPlacedName <> '') and (FPlacedRoot = D.Root) then
    Prev := D.Root.FindComponent(FPlacedName);
  if Prev <> nil then
    C := D.AddComponentAfter(Cls, Prev, 8)
  else
  begin
    Parent := D.Root;
    if (D.SelectionCount = 1) and (D.Selections[0] is TWinControl) and
      (csAcceptsControls in TWinControl(D.Selections[0]).ControlStyle) then
      Parent := TComponent(D.Selections[0]);
    C := D.AddComponent(Cls, Parent, 16, 16, 0, 0);
  end;
  if C = nil then
    Exit;
  D.Select(C);
  FPlacedName := C.Name;
  FPlacedRoot := D.Root;
end;

procedure TAppBuilder.StructTimerTick(Sender: TObject);
begin
  StructTimer.Enabled := False;
  { the timer follows every change of the page as well: the Object TreeView only when its form changed }
  RefreshObjTree(FObjTreeDirty);
  if not FClosing then
    FNavBar.Follow(ActivePage, True);
  TodoTypingPause;
end;

{ the Object TreeView: the form of the active page's designer - also while the page shows its code
  (the Object Inspector follows that designer too). Force: made again for the same designer (its
  form changed: StructTimer) }
procedure TAppBuilder.RefreshObjTree(Force: Boolean);
var
  P: TEditorPage;
  D: TFormDesigner;
begin
  if FClosing or not FObjTree.Visible then
    Exit;
  P := ActivePage;
  D := nil;
  if P <> nil then
    D := P.Designer;
  if D = nil then
  begin
    if FObjTree.Designer <> nil then
      FObjTree.Clear;
    Exit;
  end;
  if not Force and (D = FObjTree.Designer) then
  begin
    { a change of the form that added, deleted or renamed no component: the names and captions in
      place - the tree made again only when its structure is not the form's (SyncTexts says so) }
    if not FObjTreeTexts then
      Exit;
    FObjTreeTexts := False;
    if FObjTree.SyncTexts then
      Exit;
  end;
  FObjTree.ShowDesigner(D);
  FObjTreeDirty := False;
  FObjTreeTexts := False;
end;

{ the Code Explorer: the unit of the active page, its picture made
  again only when its text changed (the caret moving changes the page too) and only while the view
  is shown. No page, a page of another kind of file: an empty tree - the next unit starts as new
  (Delphi's new model); a parse that fails leaves the tree as it was }
procedure TAppBuilder.RefreshExplorer;
var
  P: TEditorPage;
  Root: TCIExpNode;
begin
  if FClosing then
    Exit;
  UpdateExplorerTitle;
  if not FCodeExp.Visible then
    Exit;
  P := ActivePage;
  if (P = nil) or not P.IsPascal then
  begin
    ExpForget;
    Exit;
  end;
  if (P = FExpPage) and (P.TextVersion = FExpVersion) then
    Exit;
  Root := FCodeInsight.GetExplorer(P.FileName, P.GetSource);
  if Root = nil then
    Exit;
  FCodeExp.ShowExplorer(Root, not FExpFilled);
  FExpPage := P;
  FExpVersion := P.TextVersion;
  FExpFilled := True;
  ExpFollowCaret(P);
end;

{ the page whose unit the Code Explorer shows while it is the active one (nil: none); Edit - only
  while its text may be changed }
function TAppBuilder.ExpPageOf(Edit: Boolean): TEditorPage;
begin
  Result := ActivePage;
  if (Result = nil) or (Result <> FExpPage) or Edit and Result.Editor.ReadOnly then
    Result := nil;
end;

{ the Code Explorer shows no unit: an empty tree, the next unit starts as new (Delphi's new model) }
procedure TAppBuilder.ExpForget;
begin
  if FCodeExp.Root <> nil then
    FCodeExp.Clear;
  FExpPage := nil;
  FExpVersion := -1;
  FExpFilled := False;
end;

{ Synchronize with the editor (Environment Options | Explorer): the caret of the page whose text the
  Code Explorer shows as it is now - a changed text waits for its new tree (RefreshExplorer) }
procedure TAppBuilder.ExpFollowCaret(Page: TEditorPage);
var
  E: TSciEdit;
begin
  if not EnvOptions.ExSyncEditor or (Page = nil) or (Page <> FExpPage) or (Page.TextVersion <> FExpVersion) then
    Exit;
  E := Page.Editor;
  { code insight's column: the byte in the line + 1 }
  FCodeExp.CaretMoved(E.CaretLine + 1, E.CaretPos - E.PosFromLine(E.CaretLine) + 1);
end;

{ Delphi's caption "Exploring Unit1.pas" (the file's name; a page of another kind of file
  "Exploring "), without a page the view's name; its tab says Code Explorer }
procedure TAppBuilder.UpdateExplorerTitle;
var
  P: TEditorPage;
  T: string;
begin
  if FCodeExpPanel = nil then
    Exit;
  P := ActivePage;
  if P = nil then
    T := 'Code Explorer'
  else if P.IsPascal then
    T := 'Exploring ' + ExtractFileName(P.FileName)
  else
    T := 'Exploring ';
  if FCodeExpPanel.Title <> T then
    FCodeExpPanel.Title := T;
end;

procedure TAppBuilder.ExpParse(Sender: TObject);
begin
  RefreshExplorer;
end;

{ Enter, a double click in the Code Explorer: the page's code with TopLine at its top and the caret
  at the place, the editor focused (Delphi's ShowSource / ShowText). A node chosen with Synchronize
  with the editor: the same in the code shown - the focus stays in the tree, the browse history
  takes no jump, a form shown stays }
procedure TAppBuilder.ExpShowSource(Sender: TObject; TopLine, Line, Col: Integer; TakeFocus: Boolean);
var
  P: TEditorPage;
begin
  P := ExpPageOf(False);
  if P = nil then
    Exit;
  if not TakeFocus then
  begin
    if P.CodeView then
      P.ShowText(TopLine, Line, Col);
    Exit;
  end;
  NavMark;
  P.ShowDesign(False);
  P.ShowText(TopLine, Line, Col);
  if P.Editor.CanFocus then
    P.Editor.SetFocus;
end;

{ View Editor: the page's code, focused }
procedure TAppBuilder.ExpViewEditor(Sender: TObject);
var
  P: TEditorPage;
begin
  P := ActivePage;
  if P = nil then
    Exit;
  P.ShowDesign(False);
  if P.Editor.CanFocus then
    P.Editor.SetFocus;
end;

{ Properties: Environment Options at its Explorer page (Delphi: the dialog Explorer Options, that
  page alone) }
procedure TAppBuilder.ExpProperties(Sender: TObject);
begin
  ShowOptions(osEnvironment, EnvOptionsExplorerPage);
end;

{ New: what New's edit took, written into the page's unit as Delphi writes it (SdExplorerEdit);
  Delphi's reason when it cannot }
function TAppBuilder.ExpNew(Sender: TObject; const Place: TExpNewPlace; const Text: string): Boolean;
var
  P: TEditorPage;
  S, Err: string;
  OK: Boolean;
begin
  Result := False;
  P := ExpPageOf(True);
  if P = nil then
    Exit;
  { the call first: ExpApply's arguments S and Err would be taken (pushed) before a call among them
    fills them }
  OK := FCodeInsight.ExplorerNew(P.FileName, P.GetSource, Place.ClassName, Place.Access, Place.InUses,
    Text, S, Err);
  Result := ExpApply(P, OK, S, Err);
end;

{ Rename: a form's class, its components and its event handlers through the designer - the form
  renamed, the component renamed, the handler renamed with its events (Delphi's IForm) -, anything
  else in the page's unit as Delphi renames it (SdExplorerEdit) }
function TAppBuilder.ExpRename(Sender: TObject; Node: TCIExpNode; const ClassName, NewName: string): Boolean;
var
  P: TEditorPage;
  D: TFormDesigner;
  Kind: TExpRenameKind;
  S, Err: string;
begin
  Result := False;
  P := ExpPageOf(True);
  if P = nil then
    Exit;
  case Node.Kind of
    xkClass:
      Kind := erClass;
    xkProcedure, xkFunction:
      Kind := erMethod;
    xkProperty:
      Kind := erProperty;
  else
    Kind := erField;
  end;
  { the unit's rename first: it checks the new name (Delphi's reasons) and is the text of all but
    the form's own }
  if not FCodeInsight.ExplorerRename(P.FileName, P.GetSource, Kind, ClassName, Node.Name, NewName, S, Err) then
  begin
    ExpApply(P, False, '', Err);
    Exit;
  end;
  { the designer for what is the form's (its class, a component, an event handler): the form
    follows }
  D := nil;
  if P.HasForm and (P.FormClass <> '') and (SameText(ClassName, P.FormClass) or
    (Kind = erClass) and SameText(Node.Name, P.FormClass)) and P.EnsureDesigner then
    D := P.Designer;
  if (D <> nil) and (D.Root <> nil) then
  begin
    try
      if (Kind = erClass) and SameText(Node.Name, D.Root.ClassName) then
      begin
        if (Length(NewName) > 1) and (UpCase(NewName[1]) = 'T') then
          D.Root.Name := Copy(NewName, 2, MaxInt)
        else
          D.Root.Name := NewName;
        D.Modified;
        Result := True;
        Exit;
      end;
      if SameText(ClassName, D.Root.ClassName) and (Kind in [erField, erMethod]) and
        DesignerRename(D, Kind = erField, Node.Name, NewName) then
      begin
        Result := True;
        Exit;
      end;
    except
      on E: Exception do
      begin
        ReportCaughtError('Code Explorer: ' + NewName + ' renamed in the form', E);
        ExpApply(P, False, '', E.Message);
        Exit;
      end;
    end;
  end;
  Result := ExpApply(P, True, S, '');
end;

{ what New or Rename made of the page's text: NewSource taken as one step of its undo; when OK is
  False, Error in a message box }
function TAppBuilder.ExpApply(P: TEditorPage; OK: Boolean; const NewSource, Error: string): Boolean;
begin
  Result := OK;
  if not OK then
    MessageBox(Handle, PChar(Error), AppTitle, MB_OK or MB_ICONERROR)
  else if NewSource <> P.GetSource then
    P.SetSourceUndoable(NewSource);
end;

procedure TAppBuilder.StructGotoLine(Sender: TObject; Line, Col: Integer);
var
  P: TEditorPage;
begin
  P := ActivePage;
  if P = nil then
    Exit;
  NavMark;
  P.ShowDesign(False);
  P.GotoLine(Line, Col);
  if P.Editor.CanFocus then
    P.Editor.SetFocus;
end;

procedure TAppBuilder.StructAddItem;
var
  D: TFormDesigner;
  Obj: TPersistent;
  Item: TCollectionItem;
  MI, ParentItem: TMenuItem;
begin
  D := ActiveDesigner;
  Obj := FObjTree.SelectedObject;
  if (D = nil) or (Obj = nil) then
    Exit;
  if Obj is TCollectionItem then
    Obj := TCollectionItem(Obj).Collection;
  if Obj is TCollection then
  begin
    Item := TCollection(Obj).Add;
    D.Modified;
    RefreshObjTree(True);
    D.Select(Item);
  end
  else if (Obj is TMenu) or (Obj is TMenuItem) then
  begin
    { a placed frame's menu takes no new item }
    if not D.MayAddTo(TComponent(Obj)) then
      Exit;
    if Obj is TMenu then
      ParentItem := TMenu(Obj).Items
    else
      ParentItem := TMenuItem(Obj);
    MI := TMenuItem.Create(D.Root);
    MI.Name := D.UniqueName('TMenuItem');
    MI.Caption := MI.Name;
    ParentItem.Add(MI);
    D.Bridge.ComponentAdded(MI);
    D.Modified;
    RefreshObjTree(True);
    D.Select(MI);
  end;
end;

{ the Object TreeView's Add Item and Delete (Del) }
procedure TAppBuilder.ObjTreeCommand(Sender: TObject);
begin
  if Sender = FObjTree.aObjTreeAdd then
    StructAddItem
  else if Sender = FObjTree.aObjTreeDelete then
    StructDeleteItem;
end;

procedure TAppBuilder.StructDeleteItem;
var
  D: TFormDesigner;
  Obj: TPersistent;
begin
  D := ActiveDesigner;
  Obj := FObjTree.SelectedObject;
  if (D = nil) or (Obj = nil) then
    Exit;
  if Obj is TCollectionItem then
  begin
    D.Select(D.Root);
    Obj.Free;
    D.Modified;
    RefreshObjTree(True);
  end
  else if (Obj is TComponent) and (Obj <> D.Root) then
  begin
    D.Select(Obj);
    D.DeleteSelected;
  end;
end;

{ ---------------------------------------------------------------- search }

{ Find / Replace closed with OK. Scope Selected text: the search stays within the selection as
  it is now (taken once: the found matches take the selection's place) - without a selection it
  is the whole file. Origin Entire scope, and always within a selection: the search starts at
  the range's start (backwards at its end); From cursor: at the caret }
procedure TAppBuilder.BeginSearch(Ed: TSciEdit);
var
  Lo, Hi, L: Integer;
begin
  FFindSkipEd := nil;
  if FFind.SelectedOnly and (Ed.SelEnd > Ed.SelStart) then
  begin
    FFindRangeEd := Ed;
    FFindLo := Ed.SelStart;
    FFindHi := Ed.SelEnd;
    { lines selected whole end at the start of the next one: that line is not taken in (^
      would match there) }
    L := Ed.LineFromPos(FFindHi);
    if (L > Ed.LineFromPos(FFindLo)) and (Ed.PosFromLine(L) = FFindHi) then
      FFindHi := Ed.LineEndPos(L - 1);
  end
  else
    FFindRangeEd := nil;
  if FFind.EntireScope or (FFindRangeEd <> nil) then
  begin
    SearchRange(Ed, Lo, Hi);
    if FFind.Backward then
      Ed.GotoPos(Hi)
    else
      Ed.GotoPos(Lo);
  end;
end;

{ where Find, Replace and Search Again look in Ed: the range of Selected text, else all of it }
procedure TAppBuilder.SearchRange(Ed: TSciEdit; out Lo, Hi: Integer);
begin
  Lo := 0;
  Hi := Ed.TextLength;
  if not FFind.SelectedOnly or (FFindRangeEd <> Ed) then
    Exit;
  if FFindLo < Hi then
    Lo := FFindLo
  else
    Lo := Hi; // the text may have become shorter
  if FFindHi < Hi then
    Hi := FFindHi;
  if Hi < Lo then
    Hi := Lo;
end;

function TAppBuilder.FindNextMatch(ShowNotFound: Boolean): Boolean;
var
  Ed: TSciEdit;
  Lo, Hi, Skip: Integer;
begin
  Result := False;
  Ed := ActiveEditor;
  if (Ed = nil) or (FFind.FindText = '') then
    Exit;
  SearchRange(Ed, Lo, Hi);
  { an empty match (^, x*) found or replaced last, where the caret still is: the next one }
  Skip := -1;
  if (FFindSkipEd = Ed) and (Ed.SelStart = FFindSkip) and (Ed.SelEnd = FFindSkip) then
    Skip := FFindSkip;
  Result := Ed.FindInRange(FFind.FindText, FFind.MatchCase, FFind.WholeWord, FFind.RegExp, not FFind.Backward,
    False, Lo, Hi, Skip);
  if Result and (Ed.SelStart = Ed.SelEnd) then
  begin
    FFindSkipEd := Ed;
    FFindSkip := Ed.SelStart;
  end
  else
    FFindSkipEd := nil;
  if not Result and ShowNotFound then
    MessageBox(Handle, PChar(Format('Search string ''%s'' not found', [FFind.FindText])), 'Information',
      MB_OK or MB_ICONINFORMATION);
end;

{ the replace part of Replace (BeginSearch has run): every match of the range after the caret
  in the direction chosen - unprompted Replace All at once, else one by one }
procedure TAppBuilder.DoReplace;
var
  Ed: TSciEdit;
  N, Res, Lo, Hi, OldHi, Len, At: Integer;
  Empty: Boolean;
begin
  Ed := ActiveEditor;
  if Ed = nil then
    Exit;
  if FFind.ReplaceAll and not FFind.PromptOnReplace then
  begin
    { from the caret on (backwards: up to it) within the range }
    SearchRange(Ed, Lo, Hi);
    if FFind.Backward then
    begin
      if Ed.SelStart < Hi then
        Hi := Ed.SelStart;
    end
    else if Ed.SelEnd > Lo then
      Lo := Ed.SelEnd;
    if Hi < Lo then
      Hi := Lo;
    OldHi := Hi;
    N := Ed.ReplaceAll(FFind.FindText, FFind.ReplaceText, FFind.MatchCase, FFind.WholeWord, FFind.RegExp, Lo, Hi);
    if FFindRangeEd = Ed then
      Inc(FFindHi, Hi - OldHi);
    StatusBar.Panels[spMessage].Text := Format('%d occurrences replaced.', [N]);
    Exit;
  end;
  N := 0;
  while FindNextMatch(N = 0) do
  begin
    Inc(N);
    if not FFind.PromptOnReplace then
      Res := IDYES
    else
      Res := MessageBox(Handle, PChar(Format('Replace this occurrence of ''%s''?', [FFind.FindText])),
        'Confirm', MB_YESNOCANCEL or MB_ICONQUESTION);
    if Res = IDCANCEL then
      Break;
    if Res = IDYES then
    begin
      Len := Ed.TextLength;
      At := Ed.SelStart;
      Empty := Ed.SelEnd = At;
      if Ed.ReplaceCurrent(FFind.FindText, FFind.ReplaceText, FFind.MatchCase, FFind.WholeWord, FFind.RegExp) then
      begin
        { the range's end moves with the text; backwards the search goes on before the
          replacement (it may match again), after an empty match a character further }
        if FFindRangeEd = Ed then
          Inc(FFindHi, Ed.TextLength - Len);
        if FFind.Backward then
          Ed.SetSel(At, At);
        if Empty then
        begin
          FFindSkipEd := Ed;
          FFindSkip := Ed.SelStart;
        end
        else
          FFindSkipEd := nil;
      end;
    end;
    if not FFind.ReplaceAll then
      Break;
  end;
end;

{ a row of Search Results opened (its double click): that file at that line }
procedure TAppBuilder.SearchOpen(Sender: TObject; const FileName: string; Line: Integer);
begin
  ShowFileLine(FileName, Line, 1);
end;

{ Project | Metrics and the Metrics view's Run: the code metrics of the active project's files - or
  of the Pascal file shown (UnitOnly) - with the settings of Environment Options | Metrics, shown in
  the Metrics view; the view's status line tells how far the run is, Esc stops it }
procedure TAppBuilder.MetricsRun(Sender: TObject; UnitOnly: Boolean);
var
  Files: TStringList;
  Run: TMetricsRun;
  Root: TMetricNode;
  Page: TEditorPage;
  T0: Cardinal;
  Title, S: string;
begin
  Files := TStringList.Create;
  Run := TMetricsRun.Create(FCodeInsight);
  try
    if UnitOnly then
    begin
      Page := ActivePage;
      if (Page = nil) or not Page.IsPascal then
        Exit;
      Files.Add(Page.FileName);
      Title := ExtractFileName(Page.FileName);
    end
    else
    begin
      if FProject = nil then
        Exit;
      AddProjectFiles(FProject, Files, True);
      Title := FProject.Name;
    end;
    ViewDockPanel(FMetricsPanel);
    FMetricsCancel := False;
    T0 := GetTickCount;
    Screen.Cursor := crHourGlass;
    try
      Root := Run.Run(Files, Title, EnvOptions.Metrics, EnvOptions.MetricOpts, MetricsProgress);
    finally
      Screen.Cursor := crDefault;
    end;
    if Root = nil then
    begin
      FMetricsPanel.StatusText := 'Stopped';
      Exit;
    end;
    FMetricsView.ShowResults(Root, EnvOptions.Metrics);
    S := FMetricsView.Summary + Format(' (%.1f s)', [(GetTickCount - T0) / 1000]);
    if Run.Errors > 0 then
      S := S + Format('; %d not analysed: %s', [Run.Errors, Run.LastError]);
    FMetricsPanel.StatusText := S;
  finally
    Run.Free;
    Files.Free;
  end;
end;

{ a step of the metrics' run: the keys pressed meanwhile are taken from the queue - Esc stops the
  run, the others would reach the editor afterwards -, the status line says where it is }
procedure TAppBuilder.MetricsProgress(Done, Total: Integer; const UnitName: string; var Cancel: Boolean);
var
  Msg: TMsg;
begin
  while PeekMessage(Msg, 0, WM_KEYFIRST, WM_KEYLAST, PM_REMOVE) do
    if (Msg.Message = WM_KEYDOWN) and (Msg.wParam = VK_ESCAPE) then
      FMetricsCancel := True;
  Cancel := FMetricsCancel;
  if UnitName <> '' then
    FMetricsPanel.StatusText := Format('Unit %d of %d: %s - Esc stops', [Done + 1, Total, UnitName])
  else
    FMetricsPanel.StatusText := 'The classes'' ancestors - Esc stops';
  UIPaintNow(Self);
end;

procedure TAppBuilder.MetricsOptions(Sender: TObject);
begin
  ShowOptions(osEnvironment, EnvOptionsMetricsPage);
end;

{ ---------------------------------------------------------------- the Test Explorer (SdTestExplorer) }

procedure TAppBuilder.TestTimerTick(Sender: TObject);
begin
  FTests.TimerTick;
end;

procedure TAppBuilder.WMTestNext(var Message: TMessage);
begin
  FTests.Next;
end;

procedure TAppBuilder.WMEncRun(var Message: TMessage);
begin
  UpdateActionStates;
  if RunRunCommand.Enabled then
    RunRunCommand.Execute;
end;

procedure TAppBuilder.ShowStatus(const Text: string);
begin
  StatusBar.Panels[spMessage].Text := Text;
  StatusBar.Update;
end;

{ ---------------------------------------------------------------- SQL of the .sql pages (SdDataTools) }

procedure TAppBuilder.SqlConnectionChange(Sender: TObject);
begin
  FData.ConnectionChanged;
end;

procedure TAppBuilder.ActSql(Sender: TObject);
begin
  FData.Run(Sender = aSqlRunScript);
end;

{ a line of Messages' Tests group: where its test failed }
procedure TAppBuilder.MsgGroupDblClick(Sender: TObject);
var
  L: TListBox;
  M: TCompilerMessage;
  P: TEditorPage;
begin
  L := Sender as TListBox;
  if L.ItemIndex < 0 then
    Exit;
  M := TCompilerMessage(L.Items.Objects[L.ItemIndex]);
  if (M = nil) or (M.FileName = '') then
    Exit;
  if M.Line > 0 then
    P := ShowFileLine(M.FileName, M.Line, 1)
  else
    P := ShowFileLine(M.FileName, 1, 1);
  if (P <> nil) and (M.Line > 0) then
    MarkErrorLine(P, M.Line);
end;

procedure TAppBuilder.ActTests(Sender: TObject);
begin
  FTests.Act(Sender);
end;

{ a character of a word for Whole word (Find in Files): a letter or digit of any script, '_' }
function IsWordCharW(C: WideChar): Boolean;
begin
  Result := (C = '_') or IsCharAlphaNumericW(C);
end;

{ the files of Find / Replace in Files (FFindFiles): the project's, the open ones, or a folder's by its masks }
procedure TAppBuilder.FindFilesOf(Files: TStrings);
var
  I: Integer;
begin
  case FFindFiles.Where of
    0:
      AddProjectFiles(FProject, Files);
    1:
      for I := 0 to FPages.Count - 1 do
        Files.Add(Pages[I].FileName);
    2:
      FindFilesU(FFindFiles.Directory, FFindFiles.Mask, FFindFiles.Recurse, Files);
  end;
end;

{ the matches of Find / Replace in Files (FFindFiles) in Text, editor text of encoding E: a TSciMatch each in Matches -
  Replace: with its replacement. The code editor's search does it (case, whole words, regular expressions as the
  Replace dialog's), on a text of its own that no window shows }
function TAppBuilder.MatchText(const Text: string; const E: TSdEncoding; Replace: Boolean; Matches: TList): Integer;
var
  Hi: Integer;
begin
  if FMatchEdit = nil then
    FMatchEdit := TSciEdit.Create(Self);
  FMatchEdit.LoadFromStringAs(Text, E);
  Hi := -1;
  Result := FMatchEdit.FindMatches(FFindFiles.FindText, FFindFiles.ReplaceText, FFindFiles.MatchCase,
    FFindFiles.WholeWord, FFindFiles.RegExp, Replace, 0, Hi, Matches);
end;

procedure TAppBuilder.DoFindInFiles;
var
  Files, Unread: TStringList;
  Found: TList;
  I, K, Hits, Line, Last, LS, LE: Integer;
  E: TSdEncoding;
  Text, S: string;
  Shown: WideString;

  { a line of Search Results: the item keeps the usable name (the view's double click opens it),
    its Unicode form is shown }
  procedure AddResult(const Item: string; const Shown: WideString);
  begin
    FSearchView.AddResult(Item, Shown);
  end;

begin
  InitialFindText(FFindFiles.FindText);
  if (FFindFiles.Directory = '') and (FProject <> nil) then
    FFindFiles.Directory := ExcludeTrailingPathDelimiter(FProject.Dir);
  FFindFiles.Replace := False;
  if not FindInFilesDialog(Self, FFindFiles) then
    Exit;
  Files := TStringList.Create;
  Unread := TStringList.Create;
  Found := TList.Create;
  Screen.Cursor := crHourGlass;
  try
    FindFilesOf(Files);
    FSearchView.BeginResults;
    try
      Hits := 0;
      for I := 0 to Files.Count - 1 do
      begin
        try
          { an open file as the editor has it, any other as the editor would open it }
          Text := SourceAndEncoding(Files[I], E);
          MatchText(Text, E, False, Found);
        except
          { a file that is missing or cannot be read (locked, no access) is named, not skipped }
          Unread.Add(Files[I]);
          Continue;
        end;
        { a line each that has a match; the file's real name (a lookup on the disk) once for all of them }
        Last := -1;
        if Found.Count > 0 then
          Shown := DisplayPath(Files[I]);
        for K := 0 to Found.Count - 1 do
        begin
          Line := FMatchEdit.LineFromPos(TSciMatch(Found[K]).Start);
          if Line = Last then
            Continue;
          Last := Line;
          LS := LineStartOf(Text, TSciMatch(Found[K]).Start);
          LE := LineEndOf(Text, LS);
          S := Trim(Copy(Text, LS + 1, LE - LS));
          AddResult(Format('%s(%d): %s', [Files[I], Line + 1, EditorToAnsi(S, E)]),
            Shown + WideString(Format('(%d): ', [Line + 1])) + EditorToWide(S, E));
          Inc(Hits);
        end;
        for K := 0 to Found.Count - 1 do
          TObject(Found[K]).Free;
        Found.Clear;
      end;
      for I := 0 to Unread.Count - 1 do
        AddResult(Unread[I] + ': could not be read', DisplayPath(Unread[I]) + ': could not be read');
    finally
      FSearchView.EndResults;
    end;
    Text := Format('%d matches of ''%s'' in %d files.', [Hits, FFindFiles.FindText, Files.Count - Unread.Count]);
    if Unread.Count = 1 then
      Text := Text + ' 1 file could not be read.'
    else if Unread.Count > 1 then
      Text := Text + Format(' %d files could not be read.', [Unread.Count]);
    StatusBar.Panels[spMessage].Text := Text;
  finally
    Screen.Cursor := crDefault;
    Found.Free;
    Unread.Free;
    Files.Free;
  end;
  ShowBottom(BT_SEARCH);
end;

{ Search | Replace in Files: every match a change of a refactoring, shown in the Refactorings view - each with its
  box, nothing changed before Apply (open files then as one undo step each, the others written in their encodings,
  their texts before in the History tab) }
procedure TAppBuilder.DoReplaceInFiles;
var
  Files: TStringList;
  Found: TList;
  R: TRefactoring;
  I, K: Integer;
  Text: string;
begin
  InitialFindText(FFindFiles.FindText);
  if (FFindFiles.Directory = '') and (FProject <> nil) then
    FFindFiles.Directory := ExcludeTrailingPathDelimiter(FProject.Dir);
  FFindFiles.Replace := True;
  if not FindInFilesDialog(Self, FFindFiles) then
    Exit;
  Files := TStringList.Create;
  Found := TList.Create;
  R := nil;
  Screen.Cursor := crHourGlass;
  try
    R := TRefactoring.Create(FRefs.RefGetSource);
    R.Title := Format('Replace ''%s'' with ''%s''', [FFindFiles.FindText, FFindFiles.ReplaceText]);
    FindFilesOf(Files);
    for I := 0 to Files.Count - 1 do
    begin
      { the text Apply checks again (a form file's as text) }
      if not FRefs.RefCurrentText(Files[I], Text) then
      begin
        R.Notes.Add(DisplayPath(Files[I]) + ': could not be read');
        Continue;
      end;
      R.SetSource(Files[I], Text);
      MatchText(Text, SourceEncoding(Files[I]), True, Found);
      for K := 0 to Found.Count - 1 do
      begin
        with TSciMatch(Found[K]) do
          R.AddEdit(Files[I], Start, Len, Text);
        TObject(Found[K]).Free;
      end;
      Found.Clear;
    end;
    R.Finish;
    Screen.Cursor := crDefault;
    if R.EditCount = 0 then
      MessageBox(Handle, PChar(Format('''%s'' was not found.', [FFindFiles.FindText])), 'Replace in Files',
        MB_OK or MB_ICONINFORMATION)
    else
    begin
      FRefs.RefShow(R);
      R := nil; // the view's now
    end;
  finally
    Screen.Cursor := crDefault;
    R.Free;
    Found.Free;
    Files.Free;
  end;
end;

{ ---------------------------------------------------------------- action handlers: file }

{ a file's name without its folder and extension: byte by byte, as UTF-8 and the system code page keep
  '\' (0x5C) only as a separator - ExtractFileName walks a CJK string by ByteType and splits it wrong }
function PathNameNoExt(const Path: string): string;
var
  I: Integer;
begin
  Result := Path;
  for I := Length(Result) downto 1 do
    if Result[I] = '\' then
    begin
      Result := Copy(Result, I + 1, MaxInt);
      Break;
    end;
  for I := Length(Result) downto 1 do
    if Result[I] = '.' then
    begin
      Result := Copy(Result, 1, I - 1);
      Break;
    end;
end;
{ The file of a new project, asked as Delphi does (Save Project As): the name must be an
  identifier, then the group before is closed - not when the project joins it (Add New Project:
  FNewProjectMode), nor when a new package opens beside it (File | New | Package). }
function TAppBuilder.AskNewProject(const Kind, Ext: string; var FileName, ProjName: string): Boolean;
var
  I, J: Integer;
begin
  Result := False;
  if Ext = 'dpk' then
    FileName := 'Package1.dpk'
  else if Ext = 'bpr' then
    FileName := 'Project1.bpr'
  else
    FileName := 'Project1.dpr';
  if not AskSaveName('New ' + Kind + ' - Save Project As', ProjectFilter(Ext = 'dpk', Ext = 'bpr'), Ext, FileName) then
    Exit;
  ProjName := PathNameNoExt(FileName);
  if IsUnicodePath(FileName) then
    MessageBox(Handle, 'The folder of a project must have a name Delphi 6 can use (the characters of ' +
      'the system code page, or a drive with short names).', AppTitle, MB_OK or MB_ICONERROR)
  else if not IsValidIdent(ProjName) then
    MessageBox(Handle, 'The project name must be a valid identifier.', AppTitle, MB_OK or MB_ICONERROR)
  else if (FNewProjectMode = omAddToGroup) or OpensBeside(FileName, FNewProjectMode) then
    Result := True
  else
    Result := CloseForProject(FileName, FNewProjectMode);
end;

procedure TAppBuilder.ActNewApp(Sender: TObject);
var
  FileName, ProjName: string;
  Def: string;
begin
  { the repository's New Project: that project copied }
  Def := RepositoryDefault('DefaultProject');
  if Def <> '' then
  begin
    CopyProjectTemplate(Def);
    Exit;
  end;
  {$IFDEF RAD6}
  if AskNewProject('Delphi Application', 'dpr', FileName, ProjName) then NewApplication(FileName);
  {$ELSE}
  if AskNewProject('Windows Application', 'dpr', FileName, ProjName) then NewApplication(FileName);
  {$ENDIF}
end;

{$IFDEF RAD6}
procedure TAppBuilder.ActNewCppApp(Sender: TObject);
var
  FileName, ProjName: string;
begin
  if AskNewProject('C++ Application', 'bpr', FileName, ProjName) then
    NewCppApplication(FileName);
end;

{ a console application of C++Builder 6's Console Wizard: the .bpr (no VCL)
  and the project's .cpp, then the project open }
procedure TAppBuilder.ActNewCppConsole(Sender: TObject);
var
  FileName, ProjName, Dir: string;
begin
  if AskNewProject('C++ Console Application', 'bpr', FileName, ProjName) then
  begin
    Dir := ExtractFilePath(FileName);
    WriteCppConsoleApplication(Dir, ProjName);
    NewCppProjectRes(Dir + ProjName + '.bpr');
    OpenProject(Dir + ProjName + '.bpr', FNewProjectMode);
  end;
end;

{ a DLL of C++Builder 6's DLL Wizard: the .bpr and the project's .cpp (with
  DllEntryPoint), then the project open }
procedure TAppBuilder.ActNewCppDll(Sender: TObject);
var
  FileName, ProjName, Dir: string;
begin
  if AskNewProject('C++ Dynamic-link Library', 'bpr', FileName, ProjName) then
  begin
    Dir := ExtractFilePath(FileName);
    WriteCppDllApplication(Dir, ProjName);
    NewCppProjectRes(Dir + ProjName + '.bpr');
    OpenProject(Dir + ProjName + '.bpr', FNewProjectMode);
  end;
end;

procedure TAppBuilder.AddCppNewItem;
var
  A: TAction;
  It: TMenuItem;
  I: Integer;
begin
  { the Delphi items name Delphi, as this IDE is C++Builder's }
  FileNewVCLApplicationCommand.Caption := '&Delphi Application';
  FileNewVCLApplicationCommand.Hint := 'New Delphi Application';
  A := TAction.Create(Self);
  A.Name := 'FileNewCppApplicationCommand';
  A.Caption := 'C++ &Application';
  A.Hint := 'New C++ Application';
  A.OnExecute := ActNewCppApp;
  It := TMenuItem.Create(Self);
  It.Name := 'FileNewCppApplicationItem';
  It.Action := A;
  I := New1.IndexOf(FileNewVCLApplicationItem);
  if I >= 0 then New1.Insert(I + 1, It) else New1.Add(It);
  { the settings the import takes are C++Builder 6's }
  aImportDelphiSettings.Caption := '&Import C++Builder 6 Settings...';
  aImportDelphiSettings.Hint := 'Import the settings of C++Builder 6 that RAD Studio keeps apart';
end;
{$ENDIF}

{ the template the repository has for Key (DefaultNewForm, DefaultMainForm, DefaultProject): its
  files without extension, '' none (or gone) }
function TAppBuilder.RepositoryDefault(const Key: string): string;
var
  Repo: TRepository;
  It: TRepoItem;
begin
  Result := '';
  Repo := TRepository.Create;
  try
    Repo.Load;
    It := Repo.Default(Key);
    if (It <> nil) and (FileExistsU(It.Path + '.pas') or FileExistsU(It.Path + '.dpr')) then
      Result := It.Path;
  finally
    Repo.Free;
  end;
end;

{ File | New | Windows Application at FileName (the project is closed already): the .dpr, a form unit and
  the project's .res; the project is opened, for Platform (Android Application: Android, the .res's
  icon its launcher icon) }
procedure TAppBuilder.NewApplication(const FileName: string; Platform: TSdPlatform);
var
  Dir, ProjName, UnitName, FormName, Def, Pas, Dfm, Cls, Src: string;
  E: TSdEncoding;
begin
  Dir := ExtractFilePath(FileName);
  ProjName := PathNameNoExt(FileName);
  { never over a unit the folder has already (Unit1.pas of another project) }
  UnitName := UniqueUnitName('Unit', Dir);
  FormName := 'Form1';
  { the repository's Main Form: a copy of it is the main form }
  Def := RepositoryDefault('DefaultMainForm');
  if Def <> '' then
  begin
    Pas := ReadSourceFile(Def + '.pas', E);
    FSRenameUnit(Pas, UnitName);
    if not ReadFormHeader(Def + '.dfm', Dfm, FormName, Cls) then
      Def := '';
  end;
  { the repository's unit: the copy keeps its encoding }
  if Def <> '' then
  begin
    WriteSourceFile(Dir + UnitName + '.pas', Pas, E);
    WriteFileU(Dir + UnitName + '.dfm', Dfm);
  end
  else
  begin
    FormName := 'Form1';
    WriteFileU(Dir + UnitName + '.pas', NewFormUnitSource(UnitName, 'Form1'));
    WriteFileU(Dir + UnitName + '.dfm', FormFileText(NewFormDfm('Form1', Platform = spAndroid))); // New forms as text
  end;
  FFormMapStale := True;
  Src := NewApplicationSource(ProjName, UnitName, FormName);
  { the repository's form keeps its class (not always T + its name) }
  if Def <> '' then
    DprRenameCreateForm(Src, '', FormName, Cls, FormName);
  WriteFileU(Dir + ProjName + '.dpr', Src);
  NewProjectRes(Dir + ProjName + '.dpr');
  OpenNewProject(Dir + ProjName + '.dpr', Platform);
end;

{$IFDEF RAD6}
{ File | New | C++Builder Application at FileName (the project is closed
  already): the .bpr, the project's .cpp and one form unit (.h/.cpp/.dfm), made
  by SdCppNew as the IDE's C++ templates; the project is opened }
procedure TAppBuilder.NewCppApplication(const FileName: string);
var
  Dir, ProjName, UnitName: string;
begin
  Dir := ExtractFilePath(FileName);
  ProjName := PathNameNoExt(FileName);
  UnitName := UniqueUnitName('Unit', Dir);
  WriteCppApplication(Dir, ProjName, UnitName, 'Form1');
  NewCppProjectRes(Dir + ProjName + '.bpr');
  OpenProject(Dir + ProjName + '.bpr', FNewProjectMode);
end;

{ File | New | C++ Android Application at BprFileName: the .bpr C++Builder project (Target platform Android), the C++
  form program <Proj>.cpp and the blank form <Proj>.dfm beside it, as New Items' C++ Android Application saves them; the
  project is opened, so Build and Run build the .apk from its form (CompileCppProject's Android path). }
function TAppBuilder.NewCppAndroidProject(const BprFileName: string; out Err: string): Boolean;
var
  Bpr, Dir, ProjName, UnitName, FormName: string;
  U: TProjectUnit;
begin
  Result := False;
  Err := '';
  Bpr := ChangeFileExt(ExpandFileName(BprFileName), '.bpr');
  Dir := ExtractFilePath(Bpr);
  ProjName := ChangeFileExt(ExtractFileName(Bpr), '');
  UnitName := 'Unit1';
  FormName := 'Form1';
  { a C++Builder VCL project: the .bpr, the project source <Proj>.cpp (int main with the three Application lines), and
    the form unit Unit1.h/.cpp/.dfm - as a Win32 C++Builder form project, its form edited in Unit1 }
  WriteCppAndroidVclApplication(Dir, ProjName, UnitName, FormName);
  NewCppProjectRes(Bpr);
  OpenNewProject(Bpr, spAndroid);
  { the form unit open, so its designer is there to work on }
  if FProject <> nil then
  begin
    U := FProject.FindUnit(Dir + UnitName + '.cpp');
    if U <> nil then OpenProjectUnit(U);
  end;
  Result := True;
end;
{$ENDIF}

procedure TAppBuilder.ActNewConsole(Sender: TObject);
begin
  NewProjectOfKind(npConsole);
end;

{ File | New | Android Application (New Items' too): a new application whose target platform is Android }
procedure TAppBuilder.ActNewAndroidApp(Sender: TObject);
var
  FileName, ProjName: string;
begin
  if AskNewProject('Android Application', 'dpr', FileName, ProjName) then
    NewApplication(FileName, spAndroid);
end;

{ File | New | Package: a .dpk without units (New Unit, New Form, Add to Project fill its
  contains clause) }
procedure TAppBuilder.ActNewPackage(Sender: TObject);
begin
  NewProjectOfKind(npPackage);
end;

{ a new project of one file - a console application, a package, a DLL (New Items): its name
  asked as Delphi asks it, the file written, the project opened }
procedure TAppBuilder.NewProjectOfKind(Kind: TNewProjectKind);
const
  KindNames: array[TNewProjectKind] of string = (
    'Console Application',
    'Package',
    'DLL',
    'Test Project',
    'Android Library'
  );
  Exts: array[TNewProjectKind] of string = (
    'dpr',
    'dpk',
    'dpr',
    'dpr',
    'dpr'
  );
  DllSource =
    '{ Important note about DLL memory management: ShareMem must be the'#13#10 +
    '  first unit in your library''s USES clause AND your project''s (select'#13#10 +
    '  Project-View Source) USES clause if your DLL exports any procedures or'#13#10 +
    '  functions that pass strings as parameters or function results. This'#13#10 +
    '  applies to all strings passed to and from your DLL--even those that'#13#10 +
    '  are nested in records and classes. ShareMem is the interface unit to'#13#10 +
    '  the BORLNDMM.DLL shared memory manager, which must be deployed along'#13#10 +
    '  with your DLL. To avoid using BORLNDMM.DLL, pass string information'#13#10 +
    '  using PChar or ShortString parameters. }'#13#10#13#10 +
    'uses'#13#10 +
    '  SysUtils,'#13#10 +
    '  Classes;'#13#10#13#10 +
    '{$R *.res}'#13#10#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
  AndroidLibrarySource =
    '{ An Android library: the routines its exports clause names are the static methods of the Java class'#13#10 +
    '  <package>.<this library''s name> in its package (.aar), for the apps Android Studio makes. Java passes'#13#10 +
    '  Integer, Int64, Boolean, Char, Double, Single and string. }'#13#10#13#10 +
    'uses'#13#10 +
    '  SysUtils;'#13#10#13#10 +
    'function Add(A, B: Integer): Integer;'#13#10 +
    'begin'#13#10 +
    '  Result := A + B;'#13#10 +
    'end;'#13#10#13#10 +
    'exports'#13#10 +
    '  Add;'#13#10#13#10 +
    'begin'#13#10 +
    'end.'#13#10;
var
  FileName, ProjName: string;
begin
  if not AskNewProject(KindNames[Kind], Exts[Kind], FileName, ProjName) then
    Exit;
  case Kind of
    npConsole, npTests:
      begin
        { with its .res, as a new application: the program's manifest goes there }
        if Kind = npConsole then
          WriteFileU(FileName, NewConsoleSource(ProjName, True))
        else
          WriteFileU(FileName, NewTestProjectSource(ProjName));
        NewProjectRes(FileName);
      end;
    npPackage:
      WriteFileU(FileName, NewPackageSource(ProjName));
    npAndroidLibrary:
      begin
        WriteFileU(FileName, 'library ' + ProjName + ';'#13#10#13#10 + AndroidLibrarySource);
        NewProjectRes(FileName);
      end;
  else
    WriteFileU(FileName, 'library ' + ProjName + ';'#13#10#13#10 + DllSource);
  end;
  if Kind = npAndroidLibrary then OpenNewProject(FileName, spAndroid) else OpenNewProject(FileName);
end;

procedure TAppBuilder.ActNewUnit(Sender: TObject);
var
  Name, FileName: string;
begin
  Name := UniqueUnitName('Unit');
{$IFDEF RAD6}
  { a C++Builder project gets a .h/.cpp pair and a .bpr entry }
  if (FProject <> nil) and FProject.IsCpp then
  begin
    FileName := FProject.Dir + Name + '.cpp';
    WriteCppPlainUnit(FProject.Dir, Name);
    FProject.AddCppUnit(Name, '');
    RefreshProjectTree;
    OpenFile(FileName, True);
    Exit;
  end;
{$ENDIF}
  NewProjectUnit(Name, NewUnitSource(Name));
end;

{ a new unit: in the project's folder and its uses clause, without a project an untitled page }
{ the bytes of a new file made from IDE text (a name or a text the user typed in it): the system
  code page, as every new file; a character that code page lacks keeps the text UTF-8 }
function NewFileBytes(const Text: string): string;
var
  Lost: Boolean;
begin
  Result := IdeToSystem(Text, Lost);
  if Lost then
    Result := Text;
end;

procedure TAppBuilder.NewProjectUnit(const Name, Source: string);
var
  FileName, Src: string;
begin
  if FProject <> nil then
  begin
    FileName := FProject.Dir + Name + '.pas';
    WriteFileU(FileName, NewFileBytes(Source));
    Src := ProjectSource;
    DprAddUnit(Src, Name, Name + '.pas', '');
    ProjectSourceChanged(Src);
    OpenFile(FileName, True);
  end
  else
    NewUntitledPage(Name + '.pas', Source);
end;

procedure TAppBuilder.NewUntitledPage(const Name, Text: string; const Dfm: string; Named: Boolean);
var
  P: TEditorPage;
begin
  P := TEditorPage.Create(Self);
  AddPageTab(P);
  P.NewFile(Name, Text, Dfm, Named);
  AddDoc(P);
  ActivatePage(P);
end;

{ File | New | Other: Delphi's New Items }
procedure TAppBuilder.NewItems;
var
  It: TNewItem;
  Mode: TNewItemMode;
  Cls, TName, N, Err: string;
  Forms: TStringList;
  I: Integer;
begin
  { the project's page: its forms (name, class, unit) }
  Forms := TStringList.Create;
  try
    if FProject <> nil then
      for I := 0 to FProject.UnitCount - 1 do
        if ReadFormClass(ChangeFileExt(FProject.Units[I].FileName, '.dfm'), N, Cls) and (Cls <> '') then
          Forms.Add(N + '|' + Cls + '|' + ChangeFileExt(FProject.Units[I].FileName, ''));
    if FProject <> nil then
      N := FProject.Name
    else
      N := '';
    if not TNewItemsDlg.Execute(Self, N, Forms, It, Mode) then
      Exit;
  finally
    Forms.Free;
  end;
  try
    if (It.Kind in [nkDataModule, nkForm, nkFrame, nkFormTemplate, nkProjectForm]) and (FProject = nil) then
    begin
      MessageBox(Handle, PChar(It.Name + ' needs a project: open or create one first.'), 'New Items',
        MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
{$IFDEF RAD6}
    if (It.Kind in [nkCppForm, nkCppDataModule, nkCppUnit]) and
      ((FProject = nil) or not FProject.IsCpp) then
    begin
      MessageBox(Handle, PChar(It.Name + ' needs an open C++Builder project: open or create one first.'),
        'New Items', MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
{$ENDIF}
    case It.Kind of
      nkWizard:
        OtaExecuteWizard(It.Wizard); // an expert's repository wizard
{$IFDEF RAD6}
      nkCppApplication:
        ActNewCppApp(nil);
      nkCppConsole:
        ActNewCppConsole(nil);
      nkCppDll:
        ActNewCppDll(nil);
      nkCppForm:
        ActNewForm(FileNewVclFormCommand);
      nkCppDataModule:
        ActNewForm(FileNewVclDataModuleCommand);
      nkCppUnit:
        ActNewUnit(nil);
      nkCppAndroidApplication:
        if AskNewProject('C++ Android Application', 'bpr', N, TName) then
        begin
          if not NewCppAndroidProject(N, Err) then
            MessageBox(Handle, PChar('The project could not be written: ' + Err), 'New Items',
              MB_OK or MB_ICONWARNING);
        end;
{$ENDIF}
      nkApplication:
        ActNewApp(FileNewVclApplicationCommand);
      nkAndroidApplication:
        ActNewAndroidApp(aNewAndroidApp);
      nkAndroidLibrary:
        NewProjectOfKind(npAndroidLibrary);
      nkConsole:
        ActNewConsole(aNewConsole);
      nkPackage:
        ActNewPackage(aNewPackage);
      nkDataModule:
        ActNewForm(FileNewVclDataModuleCommand);
      nkForm:
        ActNewForm(FileNewVclFormCommand);
      nkFrame:
        ActNewForm(FileNewVclFrameCommand);
      nkUnit:
        ActNewUnit(FileNewUnitCommand);
      nkComponent:
        NewComponent;
      nkDll:
        NewProjectOfKind(npDll);
      nkTestProject:
        NewProjectOfKind(npTests);
      nkTestCase:
        FTests.NewTestCase;
      nkText:
        NewUntitledPage(UniqueUnitName('File', '', '.txt') + '.txt', '');
      nkBatchFile:
        NewUntitledPage(UniqueUnitName('Batch', '', '.bat') + '.bat', '');
      nkThread:
        if TNewThreadDlg.Execute(Self, Cls, TName) then
        begin
          N := UniqueUnitName('Unit');
          NewProjectUnit(N, NewThreadSource(N, Cls, TName));
        end;
      nkFormTemplate:
        if Mode = nmInherit then
        begin
          { the template's class, from its form }
          if ReadFormClass(It.Path + '.dfm', N, Cls) then
            AddInheritedForm(It.Path, Cls);
        end
        else
          AddFormTemplate(It.Path, Mode = nmUse);
      nkProjectForm:
        AddInheritedForm(It.Path, It.FormClass);
      nkProjectTemplate:
        CopyProjectTemplate(It.Path);
    end;
  finally
    It.Free;
  end;
end;

{ a form of the repository: Copy - its unit and form under a new unit name in the project's
  folder, the form under a free name when the project has its name already (Form1 -> Form4, its
  class T + the name, as Delphi does); Use - the repository's own files in the project (changes
  go to the repository) }
procedure TAppBuilder.AddFormTemplate(const Path: string; Use: Boolean);
var
  Src, Pas, Dfm, Text, N, C, NewN, NewC, UnitName, FileName, Rel: string;
  I: Integer;
  E: TSdEncoding;
begin
  if not FileExists(Path + '.pas') then
    Exit;
  Dfm := '';
  if FileExists(Path + '.dfm') then
    Dfm := ReadFileU(Path + '.dfm');
  DfmTextAndHeader(Dfm, Text, N, C);
  if Use then
  begin
    UnitName := ChangeFileExt(ExtractFileName(Path), '');
    FileName := Path + '.pas';
  end
  else
  begin
    UnitName := UniqueUnitName('Unit');
    FileName := FProject.Dir + UnitName + '.pas';
    Pas := ReadSourceFile(Path + '.pas', E);
    FSRenameUnit(Pas, UnitName);
    if (N <> '') and RootNameUsed(N) then
    begin
      I := Length(N);
      while (I > 1) and (N[I] in ['0' .. '9']) do
        Dec(I);
      NewN := UniqueRootName(Copy(N, 1, I));
      NewC := 'T' + NewN;
      FSRenameClass(Pas, C, NewC);
      FSRenameFormVar(Pas, NewC, N, NewN);
      if DfmIsBinary(Dfm) then
        Dfm := DfmTextToBinary(DfmRenameRoot(Text, NewN, NewC))
      else
        Dfm := DfmRenameRoot(Text, NewN, NewC);
      N := NewN;
      C := NewC;
    end;
    WriteSourceFile(FileName, Pas, E); // the copy keeps the encoding of the repository's unit
    if Dfm <> '' then
      WriteFileU(ChangeFileExt(FileName, '.dfm'), Dfm);
    FFormMapStale := True;
  end;
  Src := ProjectSource;
  if ProjectSourceName(FProject, FileName, Rel) then
  begin
    DprAddUnit(Src, UnitName, Rel, N);
    if (N <> '') and EnvOptions.AutoCreateForms then
      DprAddCreateForm(Src, C, N);
    ProjectSourceChanged(Src);
  end;
  OpenFile(FileName, True);
end;

{ a project of the repository: its folder copied to one the user chooses, then opened }
procedure TAppBuilder.CopyProjectTemplate(const Path: string);
var
  Dir, Src, Failed: string;
  SR: TSearchRec;
  Names, There: TStringList;
  I: Integer;
begin
  Dir := '';
  if not SelectDirectory('Select Directory', '', Dir) then
    Exit;
  Dir := IncludeTrailingPathDelimiter(Dir);
  Src := ExtractFilePath(Path);
  Names := TStringList.Create;
  There := TStringList.Create;
  try
    if FindFirst(Src + '*.*', faAnyFile and not faDirectory, SR) = 0 then
    begin
      repeat
        Names.Add(SR.Name);
        if FileExists(Dir + SR.Name) then
          There.Add(SR.Name);
      until FindNext(SR) <> 0;
      FindClose(SR);
    end;
    { files of the template the folder has already: asked (No copies nothing - the old project
      would open as if it were the new one) }
    if (There.Count > 0) and (MessageBox(Handle, PChar(Format('%s has these files of the template already:'#13#10'%s'#13#10 +
      'Overwrite them?', [Dir, There.Text])), 'Confirm', MB_YESNO or MB_ICONWARNING) <> IDYES) then
      Exit;
    Failed := '';
    for I := 0 to Names.Count - 1 do
      if not CopyFile(PChar(Src + Names[I]), PChar(Dir + Names[I]), False) then
        Failed := Failed + #13#10 + Names[I] + ': ' + SysErrorMessage(GetLastError);
    if Failed <> '' then
    begin
      MessageBox(Handle, PChar('These files of the template could not be copied:' + Failed), AppTitle,
        MB_OK or MB_ICONERROR);
      Exit;
    end;
  finally
    There.Free;
    Names.Free;
  end;
  if FileExists(Dir + ExtractFileName(Path) + '.dpr') then
    OpenNewProject(Dir + ExtractFileName(Path) + '.dpr');
end;

{ the .dfm of a new form, data module or frame: text, or binary when Environment Options |
  Designer | New forms as text is off }
function FormFileText(const Dfm: string): string;
begin
  if EnvOptions.NewFormsAsText then
    Result := Dfm
  else
    Result := DfmTextToBinary(Dfm);
end;

{ Add to Repository: a form of the project (the designer's menu: the active page's form chosen
  in the dialog's list) or the project (Project | Add to Repository) - an item of the repository
  that names its files where they are (saved first) }
procedure TAppBuilder.AddToRepository(Project: Boolean);
var
  Repo: TRepository;
  Item: TRepoItem;
  Info: TRepoInfo;
  Forms, Paths: TStringList;
  Idx, I: Integer;
  Path, N, C: string;
  P: TEditorPage;
begin
  if FProject = nil then
    Exit;
  Repo := TRepository.Create;
  Forms := TStringList.Create;
  Paths := TStringList.Create;
  try
    Repo.Load;
    Info.Title := '';
    Info.Description := '';
    Info.Author := '';
    Info.Icon := '';
    Idx := -1;
    P := ActivePage;
    if Project then
    begin
      Info.Page := 'Projects';
      if not AddRepositoryDialog(Self, '', nil, Repo.Pages, Idx, Info) or not SaveAllPages then
        Exit;
      Path := ChangeFileExt(FProject.FileName, '');
    end
    else
    begin
      for I := 0 to FProject.UnitCount - 1 do
      begin
        if not ReadFormClass(ChangeFileExt(FProject.Units[I].FileName, '.dfm'), N, C) then
          Continue;
        if (P <> nil) and SameText(P.FileName, FProject.Units[I].FileName) then
          Idx := Forms.Count;
        Forms.Add(N);
        Paths.Add(ChangeFileExt(FProject.Units[I].FileName, ''));
      end;
      Info.Page := 'Forms';
      if not AddRepositoryDialog(Self, '', Forms, Repo.Pages, Idx, Info) or (Idx < 0) then
        Exit;
      Path := Paths[Idx];
      for I := 0 to FPages.Count - 1 do
        if SameText(ChangeFileExt(Pages[I].FileName, ''), Path) and Pages[I].Modified and not SavePage(Pages[I]) then
          Exit;
    end;
    Item := Repo.Add(Path, Project);
    Item.Values['Name'] := Info.Title;
    Item.Values['Page'] := Info.Page;
    Item.Values['Icon'] := Info.Icon;
    Item.Values['Description'] := Info.Description;
    Item.Values['Author'] := Info.Author;
    if Project then
      Item.flags['DefaultProject'] := Item.flags['DefaultProject']
    else
    begin
      Item.flags['DefaultMainForm'] := Item.flags['DefaultMainForm'];
      Item.flags['DefaultNewForm'] := Item.flags['DefaultNewForm'];
    end;
    if Repo.Pages.IndexOf(Info.Page) < 0 then
      Repo.Pages.Add(Info.Page);
    Repo.Save;
  finally
    Paths.Free;
    Forms.Free;
    Repo.Free;
  end;
end;

{ Tools | Repository: Delphi's dialog on a copy, kept with OK }
procedure TAppBuilder.EditRepository;
var
  Repo: TRepository;
begin
  Repo := TRepository.Create;
  try
    Repo.Load;
    if RepositoryDialog(Self, Repo) then
      Repo.Save;
  finally
    Repo.Free;
  end;
end;

{ the component templates onto the palette (the Components view): Delphi 6's VCL templates (a CLX
  one stays in its file), their components' streams as one template text }
procedure TAppBuilder.LoadCompTemplates;
var
  T: TCompTemplates;
  I, K: Integer;
  Text: string;
begin
  if DesignHost = nil then
    Exit;
  DesignHost.ClearTemplates;
  T := TCompTemplates.Create;
  try
    T.Load;
    for I := 0 to T.Count - 1 do
    begin
      if not SameText(T[I].Kind, VclTemplateKind) then
        Continue;
      Text := '';
      for K := 0 to High(T[I].Streams) do
        Text := Text + DfmBinaryToText(T[I].Streams[K]);
      DesignHost.AddTemplate(T[I].Name, T[I].Page, DesignHost.FindComponentClass(T[I].ClassName),
        MakeTemplateText(Text), T[I].Icon);
    end;
  finally
    T.Free;
  end;
  DesignHost.TemplatesChanged;
end;

{ a template's icon as Delphi 6 keeps it, a .bmp file's bytes: the bitmap file the user chose,
  else the palette's bitmap of its first component's class }
function TemplateIcon(const IconFile: string; Cls: TClass): string;
var
  B: TBitmap;
  S: TStringStream;
begin
  Result := '';
  if (IconFile <> '') and FileExistsU(IconFile) then
  begin
    Result := ReadFileU(IconFile);
    Exit;
  end;
  B := DesignHost.ComponentBitmap(Cls);
  if B = nil then
    Exit;
  S := TStringStream.Create('');
  try
    B.SaveToStream(S);
    Result := S.DataString;
  finally
    S.Free;
  end;
end;

{ Component | Create Component Template: the selected components (with what they contain) as a
  template - Delphi's dialog: its name, its page, its icon - into Delphi 6's file, its form: a
  stream per top-level component, the extent, the icon }
procedure TAppBuilder.CreateCompTemplate;
var
  D: TFormDesigner;
  Text, Name, Page, Icon, Cls: string;
  T: TCompTemplates;
  Tpl: TCompTemplate;
  Pages, Parts: TStringList;
  I: Integer;
begin
  D := ActiveDesigner;
  if (D = nil) or (D.SelectionCount = 0) or (D.Selections[0] = D.Root) then
    Exit;
  Text := D.SelectionText;
  if Text = '' then
    Exit;
  Cls := D.Selections[0].ClassName;
  Name := Cls + 'Template';
  Page := 'Templates';
  Icon := '';
  Pages := TStringList.Create;
  T := TCompTemplates.Create;
  try
    for I := 0 to DesignHost.PageCount - 1 do
      Pages.Add(DesignHost.Pages[I].Name);
    if Pages.IndexOf(Page) < 0 then
      Pages.Add(Page);
    if not CompTemplateDialog(Self, Pages, DesignHost.ComponentBitmap(D.Selections[0].ClassType), Name, Page, Icon) then
      Exit;
    T.Load;
    Tpl := T.Add(Name);
    Tpl.Raw := '';
    Tpl.Kind := VclTemplateKind;
    Tpl.Page := Page;
    Tpl.ClassName := Cls;
    Tpl.Icon := TemplateIcon(Icon, D.Selections[0].ClassType);
    Tpl.Bounds := SelectionExtent(D);
    Parts := TStringList.Create;
    try
      TemplateParts(MakeTemplateText(Text), Parts);
      SetLength(Tpl.Streams, Parts.Count);
      for I := 0 to Parts.Count - 1 do
        Tpl.Streams[I] := DfmTextToStream(Parts[I]);
    finally
      Parts.Free;
    end;
    T.Save;
  finally
    T.Free;
    Pages.Free;
  end;
  LoadCompTemplates;
end;

{ File | New | Other: a form inherited from another (the project's, or one of the repository's
  - its unit then joins the project): its unit derives the class, its .dfm says what it changes }
{ a new unit and its form file in the project's folder, into the project (Src: the project's
  source, Comment: its uses entry's comment; the form auto-created when CanCreate and Environment
  Options say so), shown in the designer }
procedure TAppBuilder.AddFormUnit(Src: string; const UnitName, RootName, Code, Dfm, Comment: string;
  CanCreate: Boolean);
var
  FileName: string;
begin
  FileName := FProject.Dir + UnitName + '.pas';
  WriteFileU(FileName, Code);
  WriteFileU(ChangeFileExt(FileName, '.dfm'), FormFileText(Dfm));
  FFormMapStale := True;
  DprAddUnit(Src, UnitName, UnitName + '.pas', Comment);
  if CanCreate and EnvOptions.AutoCreateForms then
    DprAddCreateForm(Src, 'T' + RootName, RootName);
  ProjectSourceChanged(Src);
  OpenFileView(FileName, True, True);
end;

procedure TAppBuilder.AddInheritedForm(const AncestorFile, AncestorClass: string);
var
  UnitName, RootName, Src, AncUnit, Rel: string;
begin
  if FProject = nil then
    Exit;
  { the ancestor's unit goes into the project first: a source that cannot name it gets no form }
  if not ProjectSourceName(FProject, ChangeFileExt(AncestorFile, '.pas'), Rel) then
    Exit;
  Src := ProjectSource;
  AncUnit := ChangeFileExt(ExtractFileName(AncestorFile), '');
  DprAddUnit(Src, AncUnit, Rel, '');
  UnitName := UniqueUnitName('Unit');
  RootName := UniqueRootName('Form');
  AddFormUnit(Src, UnitName, RootName, NewFormUnitSource(UnitName, RootName, AncestorClass, AncUnit),
    NewInheritedFormDfm(RootName), RootName, True);
end;

procedure TAppBuilder.ActNewForm(Sender: TObject);
var
  UnitName, RootName, Src, Code, Dfm, Comment, Def: string;
begin
  { a form, a data module or a frame: a unit with a .dfm, added to the project }
  if FProject = nil then Exit;
{$IFDEF RAD6}
  { a C++Builder project: C++ form units; its .bpr gets the unit }
  if FProject.IsCpp then
  begin
    NewCppForm(Sender);
    Exit;
  end;
{$ENDIF}
  { the repository's New Form: a copy of it }
  if Sender = FileNewVclFormCommand then
  begin
    Def := RepositoryDefault('DefaultNewForm');
    if Def <> '' then
    begin
      AddFormTemplate(Def, False);
      Exit;
    end;
  end;
  UnitName := UniqueUnitName('Unit');
  Src := ProjectSource;
  { the .dpr's comment names a data module's and a frame's type; a frame is never auto-created }
  if Sender = FileNewVclDataModuleCommand then
  begin
    RootName := UniqueRootName('DataModule');
    Code := NewDataModuleSource(UnitName, RootName);
    Dfm := NewDataModuleDfm(RootName);
    Comment := RootName + ': TDataModule';
  end
  else if Sender = FileNewVclFrameCommand then
  begin
    RootName := UniqueRootName('Frame');
    Code := NewFrameSource(UnitName, RootName);
    Dfm := NewFrameDfm(RootName);
    Comment := RootName + ': TFrame';
  end
  else
  begin
    RootName := UniqueRootName('Form');
    Code := NewFormUnitSource(UnitName, RootName);
    Dfm := NewFormDfm(RootName, IsAndroid(FProject));
    Comment := RootName;
  end;
  AddFormUnit(Src, UnitName, RootName, Code, Dfm, Comment, Sender <> FileNewVclFrameCommand);
end;

{$IFDEF RAD6}
{ File | New | Form or Data Module of an open C++Builder project: the unit's
  .h/.cpp/.dfm from the C++ templates, its line in the .bpr, then the unit open
  in the editor }
procedure TAppBuilder.NewCppForm(Sender: TObject);
var
  Dir, UnitName, FormName, ClassName: string;
  U: TProjectUnit;
begin
  if (Sender <> FileNewVclFormCommand) and (Sender <> FileNewVclDataModuleCommand) then
  begin
    { the frame of a C++ project has no template yet }
    MessageBox(Handle, PChar('A C++Builder project has forms and data modules so far.'), AppTitle,
      MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  Dir := FProject.OutputDir;
  UnitName := UniqueUnitName('Unit');
  if Sender = FileNewVclDataModuleCommand then
  begin
    FormName := UniqueRootName('DataModule');
    ClassName := 'T' + FormName;
    WriteCppDataModuleUnit(Dir, UnitName, FormName, ClassName);
  end
  else
  begin
    FormName := UniqueRootName('Form');
    ClassName := 'T' + FormName;
    WriteCppFormUnit(Dir, UnitName, FormName, ClassName, IsAndroid(FProject));
  end;
  FProject.AddCppUnit(UnitName, FormName);
  RefreshProjectTree;
  U := FProject.FindUnit(Dir + UnitName + '.cpp');
  if U <> nil then OpenProjectUnit(U);
end;
{$ENDIF}

procedure TAppBuilder.ActOpen(Sender: TObject);
var
  Files: TStringList;
  I: Integer;
begin
  Files := TStringList.Create;
  try
{$IFDEF RAD6}
    { C++Builder's sources and projects beside Delphi's }
    if BrowseFiles('', 'Delphi and C++Builder files (*.pas;*.dpr;*.dpk;*.inc;*.dfm;*.bpr;*.cpp;*.c;*.h;*.hpp;*.rc)|' +
      '*.pas;*.dpr;*.dpk;*.inc;*.dfm;*.bpr;*.cpp;*.c;*.h;*.hpp;*.rc|' +
      'Delphi files (*.pas;*.dpr;*.dpk;*.inc;*.dfm)|*.pas;*.dpr;*.dpk;*.inc;*.dfm|' +
      'C++Builder files (*.bpr;*.cpp;*.c;*.h;*.hpp;*.rc)|*.bpr;*.cpp;*.c;*.h;*.hpp;*.rc|' +
      'Delphi projects (*.dpr;*.dpk;*.bpg)|*.dpr;*.dpk;*.bpg|Delphi units (*.pas)|*.pas|Any file (*.*)|*.*', Files) then
{$ELSE}
    if BrowseFiles('', 'Delphi files (*.pas;*.dpr;*.dpk;*.inc;*.dfm)|*.pas;*.dpr;*.dpk;*.inc;*.dfm|' +
      'Delphi projects (*.dpr;*.dpk;*.bpg)|*.dpr;*.dpk;*.bpg|Delphi units (*.pas)|*.pas|Any file (*.*)|*.*', Files) then
{$ENDIF}
      for I := 0 to Files.Count - 1 do OpenAny(Files[I]);
  finally
    Files.Free;
  end;
end;

procedure TAppBuilder.ActOpenProject(Sender: TObject);
var
  F: string;
begin
  if AskProjectFile(True, F) then
    OpenProject(F);
end;

procedure TAppBuilder.ActSave(Sender: TObject);
begin
  if ActiveDoc <> nil then
    SaveDoc(ActiveDoc);
end;

{ every project of the group whose unit the page is (a unit of two projects: both) follows: the
  unit's entry in its uses clause under the new name and path. Write: Save As; else the page and
  the projects' sources are renamed unsaved (Delphi 6's IOTAModule.FileName) }
function TAppBuilder.RenamePage(P: TEditorPage; const FileName: string; Write: Boolean): Boolean;
var
  Src, Rel, Full: string;
  U: TProjectUnit;
  L, Owners: TList;
  Names, Rels: TStringList;
  I: Integer;
  Prj: TSdProject;
begin
  Result := False;
  Full := ExpandPathU(FileName);
  L := TList.Create;
  Owners := TList.Create;
  Names := TStringList.Create;
  Rels := TStringList.Create;
  try
    FGroup.OwnersOf(P.FileName, L);
    for I := 0 to L.Count - 1 do
    begin
      Prj := TSdProject(L[I]);
      U := Prj.FindUnit(P.FileName);
      if U = nil then
        Continue;
      { the new name as each project source writes it: one that cannot name it saves nothing }
      if not ProjectSourceName(Prj, Full, Rel) then
        Exit;
      Owners.Add(Prj);
      Names.Add(U.Name);
      Rels.Add(Rel);
    end;
    if Write then
      Result := SavePageAs(P, FileName)
    else
    begin
      RenamePageOnly(P, FileName);
      Result := True;
    end;
    if not Result then
      Exit;
    UpdatePageTab(P);
    for I := 0 to Owners.Count - 1 do
    begin
      Prj := TSdProject(Owners[I]);
      Src := SourceOf(Prj.FileName);
      DprRenameUnit(Src, Names[I], P.UnitName, Rels[I]);
      SetProjectSourceOf(Prj, Src);
    end;
    if Owners.Count > 0 then
    begin
      RefreshProjectTree;
      ConfigureCodeInsight;
    end;
  finally
    Rels.Free;
    Names.Free;
    Owners.Free;
    L.Free;
  end;
end;

function TAppBuilder.SaveDocAs(P: TEditorPage): Boolean;
var
  FileName: string;
begin
  FileName := P.FileName;
  Result := AskSaveName('', UnitFilter, Copy(ExtractFileExt(P.FileName), 2, MaxInt), FileName) and
    RenamePage(P, FileName, True);
end;

procedure TAppBuilder.ActSaveAs(Sender: TObject);
begin
  if ActivePage <> nil then
    SaveDocAs(ActivePage);
end;

procedure TAppBuilder.ActSaveAll(Sender: TObject);
begin
  SaveAllFiles;
end;

{ File | Save All (Delphi's Modules.SaveModifiedModules): every modified page, the active
  project's options and every other project's that are modified (of the group and beside it), and the
  project group when it has more than one project and changed - a group without a file asks for its name }
function TAppBuilder.SaveAllFiles: Boolean;
var
  I: Integer;
  P: TSdProject;
begin
  FlushOtaOptions;
  Result := SaveAllPages;
  for I := 0 to FGroup.AllCount - 1 do
  begin
    P := FGroup.AllProject(I);
    if (P <> nil) and ((P = FProject) or P.OptionsModified) and not SaveProjectOptions(P) then
      Result := False;
  end;
  if (FGroup.Count > 1) and FGroup.Modified and not SaveGroup(FGroup.FileName = '') then
    Result := False;
end;

{ what a compile saves first (Preferences | Autosave options | Editor files): every modified page,
  and the .dof and .res of the projects whose options or resources changed - so that the files on
  disk agree with what the compile used, also for a build from the command line. A group without a
  file keeps asking for its name at Save All or at close. }
function TAppBuilder.AutosaveFiles: Boolean;
var
  I: Integer;
  P: TSdProject;
begin
  Result := SaveAllPages;
  for I := 0 to FGroup.AllCount - 1 do
  begin
    P := FGroup.AllProject(I);
    if (P <> nil) and P.OptionsNeedSave and not SaveProjectOptions(P) then
      Result := False;
  end;
  if (FGroup.Count > 1) and FGroup.Modified and (FGroup.FileName <> '') and
    not SaveGroup(False) then
    Result := False;
end;

procedure TAppBuilder.ActClose(Sender: TObject);
begin
  if ActiveDoc <> nil then
    CloseDoc(ActiveDoc, True);
end;

function TAppBuilder.CloseAllFiles: Boolean;
begin
  if FGroup.AllCount > 0 then
  begin
    { the group with its projects, the packages beside it and every file }
    Result := ConfirmSaveGroup and CloseGroup;
    if Result then
      RefreshProjectTree;
  end
  else
    Result := CloseAllDocs(True);
end;

procedure TAppBuilder.ActCloseAll(Sender: TObject);
begin
  CloseAllFiles;
end;

procedure TAppBuilder.ActExit(Sender: TObject);
begin
  Close;
end;

{ ---------------------------------------------------------------- action handlers: edit / design }

{ True when Wnd is Ctl's window or one of its child windows }
function WindowIn(Ctl: TWinControl; Wnd: HWND): Boolean;
begin
  Result := (Ctl <> nil) and Ctl.HandleAllocated and ((Wnd = Ctl.Handle) or IsChild(Ctl.Handle, Wnd));
end;

function TAppBuilder.EditCommandWindow(out IsEdit: Boolean): HWND;
var
  Child: HWND;
  D: TFormDesigner;
begin
  IsEdit := False;
  Result := Windows.GetFocus;
  if (Result = 0) and (Screen.ActiveControl <> nil) and Screen.ActiveControl.HandleAllocated then
    Result := Screen.ActiveControl.Handle;
  D := ActiveDesigner;
  { (the page's code is in the file area's window, which lies over the page) }
  if (Result = 0) or (Result = Handle) or WindowIn(ActivePage, Result) or WindowIn(FEditWindow, Result) or
    (WindowIn(FObjTree, Result) and (D <> nil) and (FObjTree.Designer = D)) then
  begin
    Result := 0;
    Exit;
  end;
  IsEdit := SendMessage(Result, WM_GETDLGCODE, 0, 0) and DLGC_HASSETSEL <> 0;
  if not IsEdit then
  begin
    Child := FindWindowEx(Result, 0, 'Edit', nil); // a combo box: its edit
    if Child <> 0 then
    begin
      Result := Child;
      IsEdit := True;
    end;
  end;
end;

procedure TAppBuilder.ActEdit(Sender: TObject);
var
  Ed: TSciEdit;
  D: TFormDesigner;
  R: TSdResPage;
  A: TCustomAction;
  Focus: HWND;
  IsEdit: Boolean;
begin
  Ed := ActiveEditor;
  D := ActiveDesigner;
  { The edit commands' keys are shortcuts of the main form and arrive whatever has the keyboard
    (a floating group's window too). They act on the editor or the designer when the keyboard
    is in the active page - or in the Object TreeView showing its designer, as in Delphi's Object
    TreeView; any other window gets the command as its own message (an inspector or dialog
    edit, the edit of a view's combo box), a window that has no such command ignores it. }
  Focus := EditCommandWindow(IsEdit);
  { a resource page: its editor's command of the same name (an edit box of the page - the find
    box, a cell's edit - has none: it gets the command as its own message, below) }
  R := ActiveResPage;
  if (R <> nil) and ((Focus = 0) or WindowIn(R, Focus)) then
  begin
    A := R.EditAction(TComponent(Sender).Name);
    if A <> nil then
    begin
      A.Execute;
      Exit;
    end;
  end;
  if Focus <> 0 then
  begin
    if Sender = EditCutCommand then
      SendMessage(Focus, WM_CUT, 0, 0)
    else if Sender = EditCopyCommand then
      SendMessage(Focus, WM_COPY, 0, 0)
    else if Sender = EditPasteCommand then
      SendMessage(Focus, WM_PASTE, 0, 0)
    else if Sender = EditDeleteCommand then
      SendMessage(Focus, WM_CLEAR, 0, 0)
    else if IsEdit and (Sender = EditSelectAllCommand) then
      SendMessage(Focus, EM_SETSEL, 0, -1)
    else if IsEdit and (Sender = EditUndoCommand) then
      SendMessage(Focus, EM_UNDO, 0, 0);
    Exit;
  end;
  if Ed <> nil then
  begin
    if Sender = EditUndoCommand then
      Ed.Undo
    else if Sender = EditRedoCommand then
      Ed.Redo
    else if Sender = EditCutCommand then
      Ed.Cut
    else if Sender = EditCopyCommand then
      Ed.Copy
    else if Sender = EditPasteCommand then
      Ed.Paste
    else if Sender = EditDeleteCommand then
      Ed.ReplaceSel('')
    else if Sender = EditSelectAllCommand then
      Ed.SelectAll
    else if Sender = aToggleComment then
      Ed.ToggleComment
    else if Sender = aIndent then
      Ed.IndentSelection(False)
    else if Sender = aUnindent then
      Ed.IndentSelection(True);
  end
  else if D <> nil then
  begin
    if Sender = EditUndoCommand then
      ActivePage.DesignUndo
    else if Sender = EditRedoCommand then
      ActivePage.DesignRedo
    else if Sender = EditCutCommand then
      D.CutSelected
    else if Sender = EditCopyCommand then
      D.CopySelected
    else if Sender = EditPasteCommand then
      D.PasteFromClipboard
    else if Sender = EditDeleteCommand then
      D.DeleteSelected
    else if Sender = EditSelectAllCommand then
      D.SelectAll;
  end
  else if ActivePreview <> nil then
  begin
    if Sender = EditCopyCommand then
      ActivePreview.CopySelection
    else if Sender = EditSelectAllCommand then
      ActivePreview.SelectAll;
  end;
end;

{ the editor's own commands: lines, carets, the selection, folding }
procedure TAppBuilder.ActEditor(Sender: TObject);
var
  Ed: TSciEdit;
  FA: TSciFoldAction;
begin
  Ed := ActiveEditor;
  if Ed = nil then
    Exit;
  if Sender = aDuplicateLine then
    Ed.DuplicateSelection
  else if Sender = aMoveLinesUp then
    Ed.MoveLines(True)
  else if Sender = aMoveLinesDown then
    Ed.MoveLines(False)
  else if Sender = aJoinLines then
    Ed.JoinLines
  else if Sender = aUpperCase then
    Ed.ChangeCase(0)
  else if Sender = aLowerCase then
    Ed.ChangeCase(1)
  else if Sender = aToggleCase then
    Ed.ChangeCase(2)
  else if Sender = aSortLines then
    Ed.SortLines
  else if Sender = aSurroundBegin then
    Ed.Surround(ssBeginEnd)
  else if Sender = aSurroundFinally then
    Ed.Surround(ssTryFinally)
  else if Sender = aSurroundExcept then
    Ed.Surround(ssTryExcept)
  else if Sender = aSelectNextOccurrence then
    Ed.SelectNextOccurrence
  else if Sender = aSelectAllOccurrences then
    Ed.SelectAllOccurrences
  else if Sender = aAddCaretAbove then
    Ed.AddCaret(False)
  else if Sender = aAddCaretBelow then
    Ed.AddCaret(True)
  else if Sender = aExpandSelection then
    Ed.ExpandSelection
  else if Sender = aShrinkSelection then
    Ed.ShrinkSelection
  else
    for FA := Low(TSciFoldAction) to High(TSciFoldAction) do
      if Sender = FoldAction(FA) then
        Ed.Fold(FA);
end;

{ the action of a folding command (Edit | Folding) }
function TAppBuilder.FoldAction(FA: TSciFoldAction): TAction;
begin
  case FA of
    sfFoldAll:
      Result := aFoldAll;
    sfUnfoldAll:
      Result := aUnfoldAll;
    sfFold:
      Result := aFold;
    sfUnfold:
      Result := aUnfold;
    sfToggle:
      Result := aFoldToggle;
    sfFoldMethods:
      Result := aFoldMethods;
    sfFoldClasses:
      Result := aFoldClasses;
    sfFoldSections:
      Result := aFoldSections;
    sfFoldUnit:
      Result := aFoldUnit;
    sfFoldNested:
      Result := aFoldNested;
  else
    Result := aFoldRegions;
  end;
end;

{ an editor option a command turns on or off, kept in the settings and applied to every editor: Edit |
  Folding | Code Folding - Editor Options' Code folding (off: everything folded is shown) -,
  aStickyScroll - its Sticky scroll (an action of no menu) }
procedure TAppBuilder.ActEditorSwitch(Sender: TObject);
begin
  if Sender = aCodeFolding then
    EditorOptions.ShowFolding := not EditorOptions.ShowFolding
  else if Sender = aStickyScroll then
    EditorOptions.StickyScroll := not EditorOptions.StickyScroll
  else if Sender = aInlineSuggestions then
  begin
    EditorOptions.InlineSuggestions := not EditorOptions.InlineSuggestions;
    UpdateInlineStatus;
  end
  else
    Exit;
  EditorOptionChanged;
end;

{ Alt+\ (aInlineSuggest): an expert's inline completion asked for at the caret of the page shown, now }
procedure TAppBuilder.ActInlineSuggest(Sender: TObject);
begin
  if (ActivePage <> nil) and ActivePage.CodeView then ActivePage.TriggerInlineCompletion;
end;

{ the status bar's inline completion while an expert offers it: Inline completion on or off (Editor Options'
  switch); none without such an expert. A click turns it on or off }
procedure TAppBuilder.UpdateInlineStatus;
var
  S: string;
begin
  if not OtaEditorFollowed then S := ''
  else if EditorOptions.InlineSuggestions then S := 'Inline completion on'
  else S := 'Inline completion off';
  SetStatusPanel(spInline, S);
end;

{ a sticky line clicked (TSciWindow.OnStickyJump): Back returns to where the caret was }
procedure TAppBuilder.StickyJumped(Sender: TObject);
begin
  NavMark;
end;

{ an editor option a command changed: into the settings, then applied as the Options dialog's OK applies
  the options - every editor, the minimap, the experts told }
procedure TAppBuilder.EditorOptionChanged;
begin
  SaveEditorOptions(Settings);
  SaveSettings;
  ApplyEditorOptions;
end;

{ the minimap's menu (the code view's page bar): Editor Options' Minimap shown or not (shown again as it was, else Enabled +
  preview), with or without its tip, Layout's whole text, its large cells }
procedure TAppBuilder.ActMinimap(Sender: TObject);
begin
  if Sender = aMinimapShow then
  begin
    if EditorOptions.Minimap <> MinimapNone then
    begin
      FMinimapShown := EditorOptions.Minimap;
      EditorOptions.Minimap := MinimapNone;
    end
    else if FMinimapShown <> MinimapNone then
      EditorOptions.Minimap := FMinimapShown
    else
      EditorOptions.Minimap := MinimapPreview;
  end
  else if Sender = aMinimapPreview then
  begin
    if EditorOptions.Minimap = MinimapPreview then
      EditorOptions.Minimap := MinimapOn
    else
      EditorOptions.Minimap := MinimapPreview;
    if FEditWindow.Map <> nil then
      FEditWindow.Map.HideTip;
  end
  else if Sender = aMinimapLarge then
    EditorOptions.MinimapLarge := not EditorOptions.MinimapLarge
  else
    EditorOptions.MinimapEntire := not EditorOptions.MinimapEntire;
  EditorOptionChanged;
end;

{ View | Zoom and the zoom bar's buttons: the zoom of the view shown (SdZoom) - the editors' (one for
  every editor), the designer's, the diagram's, a resource editor's }
procedure TAppBuilder.ActZoom(Sender: TObject);
var
  V: ISdZoomView;
begin
  V := DocZoomView(ActiveDoc);
  if V = nil then
    Exit;
  if Sender = aZoomIn then
    V.ZoomStep(1, False, Point(0, 0))
  else if Sender = aZoomOut then
    V.ZoomStep(-1, False, Point(0, 0))
  else if Sender = aZoomFit then
    V.ZoomFit
  else
    V.ZoomTo(100);
  UpdateStatus;
end;

procedure TAppBuilder.ApplyZoom;
begin
  SciApplyZoom;
  UpdateStatus;
end;

procedure TAppBuilder.ToggleNonVisual;
var
  I: Integer;
begin
  DesignEnv.ShowNonVisual := not DesignEnv.ShowNonVisual;
  for I := 0 to FPages.Count - 1 do
    if Pages[I].Designer <> nil then
      Pages[I].Designer.UpdateHelpers;
end;

procedure TAppBuilder.UpdateProgramIcons;
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do
    if Pages[I].Designer <> nil then
      Pages[I].Designer.UpdateProgramIcon;
end;

procedure TAppBuilder.ActDesign(Sender: TObject);
var
  D: TFormDesigner;
begin
  D := ActiveDesigner;
  if D = nil then
    Exit;
  if Sender = EditAlignGridCommand then
    D.AlignSelectedToGrid
  else if Sender = EditFrontCommand then
    D.BringSelectedToFront
  else if Sender = EditBackCommand then
    D.SendSelectedToBack
  else if Sender = EditLockControlsCommand then
    D.Locked := not D.Locked
  else if Sender = aHideNonVisual then
    ToggleNonVisual
  else if (Sender = EditFlipChildrenAllCommand) or (Sender = EditFlipChildrenSelectedCommand) then
    FlipDesignChildren(D, Sender = EditFlipChildrenAllCommand)
  else if Sender = EditAlignCommand then
    AlignSelection(D)
  else if Sender = EditSizeCommand then
    SizeSelection(D)
  else if Sender = EditScaleCommand then
    ScaleRoot(D)
  else if Sender = EditTabOrderCommand then
    EditTabOrder(D)
  else if Sender = EditCreationOrderCommand then
    EditCreationOrder(D);
end;

{ the palette bar's menu: the commands of the button it opened on (FPaletteBar.MenuItem), its categories as a list
  or as tabs (the action's Tag) and the bar hidden - Environment Options | Designer | Categories shown as and Show
  palette bar, kept with the designer's options -, its options }
procedure TAppBuilder.ActPaletteBar(Sender: TObject);
begin
  if Sender = aPaletteAdd then
    FPalette.Add(FPaletteBar.MenuItem)
  else if Sender = aPaletteFavourite then
    FPalette.ToggleFavourite(FPaletteBar.MenuItem)
  else if (Sender = aPaletteList) or (Sender = aPaletteTabs) then
  begin
    DesignEnv.PaletteCategories := TComponent(Sender).Tag;
    ArrangePageBar(ActiveDoc);
  end
  else if Sender = aPaletteHide then
  begin
    DesignEnv.ShowPaletteBar := False;
    ArrangePageBar(ActiveDoc);
    { the Components view takes over the bar's work: shown, its tab chosen, the keyboard in it }
    aViewComponents.Execute;
  end
  else if Sender = aPaletteProperties then
    ShowOptions(osEnvironment, EnvOptionsDesignerPage);
end;

{ the menu opens: the button's commands named for its component and enabled with one (Add to Form while a form is
  designed); Category the bar's categories, the one shown checked; how the categories show, the one in use checked }
procedure TAppBuilder.PaletteBarPopupPopup(Sender: TObject);
var
  It: TPaletteItem;
  I: Integer;
  A: TAction;
begin
  It := FPaletteBar.MenuItem;
  FPalette.PrepareItemActions(It, aPaletteAdd, aPaletteFavourite);
  aPaletteList.Checked := PaletteCategoryStyle = pgList;
  aPaletteTabs.Checked := PaletteCategoryStyle = pgTabs;
  pbCategory.Clear;
  for I := 0 to FPaletteBar.CategoryActions.ActionCount - 1 do
  begin
    A := TAction(FPaletteBar.CategoryActions.Actions[I]);
    A.Checked := SameText(A.Caption, UINoAccel(FPaletteBar.Shown));
    NewActionItem(pbCategory, A).RadioItem := True;
  end;
  pbCategory.Enabled := pbCategory.Count > 0;
end;

{ View as Text / View as Form (Alt+F12, Delphi's): the form of the unit being designed as its
  .dfm text in a page of its own (its designer goes); from that page back into the form - also
  when the page is closed. The experts are told as Delphi 6 tells them (measured): the text opens
  as a module of its own and the unit's module closes; back, the unit's module opens and the
  text's closes }
procedure TAppBuilder.ActFormText(Sender: TObject);
var
  P, T: TEditorPage;
begin
  P := ActivePage;
  if P = nil then
    Exit;
  if P.FormOwner <> nil then
  begin
    T := P;
    P := T.FormOwner;
    if not OtaFileNotification(ofnFileOpening, P.FileName) then
      Exit;
    if not T.ApplyFormText then
      Exit;
    OtaFileNotification(ofnFileOpened, P.FileName);
    OtaFileNotification(ofnFileClosing, T.FileName);
    { the form comes up in its design view, made while it is hidden, over the text, which goes
      then (SwapPage; shown in the code view and switched, the code showed first) }
    P.ShowDesign(True, False);
    SwapPage(P, T);
    ActivatePage(P);
    P.ShowDesign(True); // the designer takes the focus
    UpdatePageTab(P);
    OtaModules.PageOpened(P);
  end
  else if P.DesignView and P.HasForm then
  begin
    if not OtaFileNotification(ofnFileOpening, P.FormFileName) then
      Exit;
    ForgetDesigner(P); // DropDesigner frees the designer
    T := TEditorPage.Create(Self);
    AddPageTab(T);
    T.ShowFormText(P);
    AddDoc(T);
    { the text comes up over the form before the designer goes and the unit shows its code }
    SwapPage(T, nil);
    P.DropDesigner;
    ActivatePage(T);
    OtaFileNotification(ofnFileOpened, T.FileName);
    OtaModules.PageOpened(T);
    OtaFileNotification(ofnFileClosing, P.FileName);
    OtaModules.ModuleClosed(P.FileName);
  end;
end;

{ the designer's page bar: Delphi's ten alignments of the selected controls (TFormDesigner.
  AlignSelected); the edges and centers need two controls, spacing three, centering one. False
  for an action that is none of the ten }
function TAppBuilder.AlignActionKind(A: TObject; out Kind: TAlignKind; out Need: Integer): Boolean;
begin
  Result := True;
  if A = aAlignLeftEdges then
    Kind := akLeftEdges
  else if A = aAlignHCenters then
    Kind := akHCenters
  else if A = aAlignHWinCenter then
    Kind := akCenterInWindowH
  else if A = aAlignHSpace then
    Kind := akSpaceEquallyH
  else if A = aAlignRightEdges then
    Kind := akRightEdges
  else if A = aAlignTops then
    Kind := akTopEdges
  else if A = aAlignVCenters then
    Kind := akVCenters
  else if A = aAlignVWinCenter then
    Kind := akCenterInWindowV
  else if A = aAlignVSpace then
    Kind := akSpaceEquallyV
  else if A = aAlignBottoms then
    Kind := akBottomEdges
  else
  begin
    Kind := akLeftEdges;
    Need := 0;
    Result := False;
    Exit;
  end;
  case Kind of
    akCenterInWindowH, akCenterInWindowV:
      Need := 1;
    akSpaceEquallyH, akSpaceEquallyV:
      Need := 3;
  else
    Need := 2;
  end;
end;

procedure TAppBuilder.ActAlign(Sender: TObject);
var
  Kind: TAlignKind;
  Need: Integer;
begin
  if AlignActionKind(Sender, Kind, Need) and (ActiveDesigner <> nil) then
    ActiveDesigner.AlignSelected(Kind);
end;

{ Edit | Align: Delphi's Alignment dialog on the designer's alignments }
procedure TAppBuilder.AlignSelection(D: TFormDesigner);
const
  HKinds: array[1 .. 5] of TAlignKind = (
    akLeftEdges,
    akHCenters,
    akRightEdges,
    akSpaceEquallyH,
    akCenterInWindowH
  );
  VKinds: array[1 .. 5] of TAlignKind = (
    akTopEdges,
    akVCenters,
    akBottomEdges,
    akSpaceEquallyV,
    akCenterInWindowV
  );
var
  H, V: Integer;
begin
  H := 0;
  V := 0;
  if not AlignDialog(Self, H, V) then
    Exit;
  if H > 0 then
    D.AlignSelected(HKinds[H]);
  if V > 0 then
    D.AlignSelected(VKinds[V]);
end;

{ the selected controls of the designer (not the form itself) }
procedure SelectedControls(D: TFormDesigner; L: TList);
var
  I: Integer;
begin
  for I := 0 to D.SelectionCount - 1 do
    if (D.Selections[I] is TControl) and (D.Selections[I] <> D.Root) then
      L.Add(D.Selections[I]);
end;

{ Edit | Form Designer | Size: the width and height of the selected controls }
procedure TAppBuilder.SizeSelection(D: TFormDesigner);
var
  L: TList;
  I, HMode, VMode, W, H, MinW, MaxW, MinH, MaxH: Integer;
  C: TControl;
begin
  L := TList.Create;
  try
    SelectedControls(D, L);
    if L.Count = 0 then
      Exit;
    C := TControl(L[0]);
    W := C.Width;
    H := C.Height;
    HMode := 0;
    VMode := 0;
    if not SizeDialog(Self, HMode, VMode, W, H) then
      Exit;
    MinW := MaxInt;
    MaxW := 0;
    MinH := MaxInt;
    MaxH := 0;
    for I := 0 to L.Count - 1 do
    begin
      C := TControl(L[I]);
      if C.Width < MinW then
        MinW := C.Width;
      if C.Width > MaxW then
        MaxW := C.Width;
      if C.Height < MinH then
        MinH := C.Height;
      if C.Height > MaxH then
        MaxH := C.Height;
    end;
    D.BeginPlace(L);
    try
      for I := 0 to L.Count - 1 do
      begin
        C := TControl(L[I]);
        case HMode of
          1:
            C.Width := MinW;
          2:
            C.Width := MaxW;
          3:
            C.Width := W;
        end;
        case VMode of
          1:
            C.Height := MinH;
          2:
            C.Height := MaxH;
          3:
            C.Height := H;
        end;
      end;
    finally
      D.EndPlace;
    end;
  finally
    L.Free;
  end;
  D.Modified;
  D.UpdateHelpers;
end;

{ Edit | Form Designer | Scale: the form and everything on it, in percent }
procedure TAppBuilder.ScaleRoot(D: TFormDesigner);
var
  N: Integer;
begin
  if not(D.Root is TWinControl) then
    Exit;
  N := 100;
  if not ScaleDialog(Self, N) or (N = 100) then
    Exit;
  TWinControl(D.Root).ScaleBy(N, 100);
  D.Modified;
  D.UpdateHelpers;
end;

{ Edit | Form Designer | Tab Order: the windowed controls of the parent of the selection (of the form when the
  form is selected), in tab order - a placed frame's own as well (a change of TabOrder) }
procedure TAppBuilder.EditTabOrder(D: TFormDesigner);
var
  P: TWinControl;
  L: TStringList;
  I, J: Integer;
  C: TWinControl;
begin
  if not(D.Root is TWinControl) then
    Exit;
  P := TWinControl(D.Root);
  if (D.SelectionCount = 1) and (D.Selections[0] is TControl) and (D.Selections[0] <> D.Root) then
    P := TControl(D.Selections[0]).Parent;
  if P = nil then
    Exit;
  L := TStringList.Create;
  try
    for I := 0 to P.ControlCount - 1 do
      if (P.Controls[I] is TWinControl) and D.IsDesigned(P.Controls[I]) then
      begin
        C := TWinControl(P.Controls[I]);
        J := 0;
        while (J < L.Count) and (TWinControl(L.Objects[J]).TabOrder < C.TabOrder) do
          Inc(J);
        L.InsertObject(J, C.Name + ': ' + C.ClassName, C);
      end;
    if L.Count = 0 then
      Exit;
    if not TabOrderDialog(Self, L) then
      Exit;
    for I := 0 to L.Count - 1 do
      TWinControl(L.Objects[I]).TabOrder := I;
  finally
    L.Free;
  end;
  D.Modified;
end;

{ Edit | Form Designer | Creation Order: the non-visual components of the form in the order they are created;
  they are moved to the end of the form's components in the new order (a form writes its
  non-visual components before its controls, so nothing else changes) }
procedure TAppBuilder.EditCreationOrder(D: TFormDesigner);
var
  L: TStringList;
  I: Integer;
  C: TComponent;
begin
  L := TStringList.Create;
  try
    for I := 0 to D.Root.ComponentCount - 1 do
    begin
      C := D.Root.Components[I];
      if not(C is TControl) then
        L.AddObject(C.Name + ': ' + C.ClassName, C);
    end;
    if L.Count = 0 then
      Exit;
    if not TabOrderDialog(Self, L, True) then
      Exit;
    for I := 0 to L.Count - 1 do
      TComponent(L.Objects[I]).ComponentIndex := D.Root.ComponentCount - 1;
  finally
    L.Free;
  end;
  D.Modified;
end;

{ View | To-Do List: the TODO and DONE comments of the project's files (Current project source
  files), of the open files (Open source files) - as the editor has them - and of the project's
  To-Do file (Project To-Do file: the items of Add...; SdTodo). A file is read and scanned again only
  when its text changed since the list scanned it (SdTodo's KeepFile): the list is the same as if
  every file were read }
procedure TAppBuilder.RefreshTodoList;
var
  Files: TStringList;
  Seen: TTextMap;
  Ext: TList;
  I, OldLine: Integer;
  F, OldFile: string;
  OldExt: IInterface;

  { a file's items: kept while its text is the one they were found in - an open page's version, a
    closed file's stamp, taken before the file is read, so that a change while it is read reads it
    again the next time -, else its text as the list shows its items (TodoSource: the system code page
    when it can) scanned; none for a file that is not there. The To-Do file is never one with a view. }
  procedure Collect(const FileName: string; InProject, Todo: Boolean);
  var
    P: TEditorPage;
    Key, Text: string;
    E: TSdEncoding;
    Ansi: Boolean;
  begin
    if FileName = '' then
      Exit;
    P := FindPage(FileName);
    if P <> nil then
      Key := Format('page %d.%d', [P.Serial, P.TextVersion])
    else
    begin
      Key := FileStampKey(FileName);
      if Key = '' then
        Exit;
    end;
    if FTodo.KeepFile(FileName, Key, InProject, (P <> nil) and not Todo, Todo) then
      Exit;
    try
      Text := TodoSource(FileName, E, Ansi);
    except
      Exit;
    end;
    FTodo.Scan(FileName, Text, InProject, (P <> nil) and not Todo, Todo, Key);
  end;

begin
  { while the view is in a call to an expert or a dialog has an item: after it }
  if FTodoLock > 0 then
  begin
    FTodoPending := True;
    FTodoPendingFull := True;
    Exit;
  end;
  FTodoEditsSeen := FTodoEdits;
  { the chosen item by its place (an expert's by its interface): the items are made anew }
  FTodoView.SelectionKey(OldFile, OldLine, OldExt);
  { the experts' items first (SdOtaToDo): nothing of the list is freed while experts run }
  Ext := TList.Create;
  try
    Inc(FTodoLock);
    try
      OtaTodoCollect(Ext);
    finally
      Dec(FTodoLock);
    end;
    FTodoPendingFull := False;
    if FTodoPending then
      TodoRefreshLater;
    FTodo.ClearExternal; // the view's rows show the list's items until FTodoView.Fill: no messages here
    for I := 0 to Ext.Count - 1 do
      FTodo.AddExternal(TSdTodoItem(Ext[I]));
    Ext.Clear;
  finally
    for I := 0 to Ext.Count - 1 do
      TObject(Ext[I]).Free;
    Ext.Free;
  end;
  { the files' items: those of a text that changed made anew, the others kept; the files no longer
    listed let go (EndFiles) }
  FTodo.BeginFiles;
  Files := TStringList.Create;
  Seen := TTextMap.Create(256);
  try
    AddProjectFiles(FProject, Files, False, Seen);
    for I := 0 to Files.Count - 1 do
      Files.Objects[I] := Pointer(1); // in the project
    for I := 0 to PageCount - 1 do
      if not SameText(ExtractFileExt(Pages[I].FileName), TodoExt) and Seen.Add(Pages[I].FileName) then
        Files.Add(Pages[I].FileName);
    for I := 0 to Files.Count - 1 do
      Collect(Files[I], Files.Objects[I] <> nil, False);
    { the project's To-Do file (its source may be gone from the disk meanwhile) }
    if FProject <> nil then
      try
        F := TodoFileOf(ProjectSource, FProject.Dir);
        Collect(F, False, True);
      except
      end;
  finally
    Seen.Free;
    Files.Free;
    FTodo.EndFiles;
    FTodo.Collate;
    FTodoView.Fill(OldFile, OldLine, OldExt);
  end;
end;

{ IOTAToDoServices.UpdateList: the experts' items collected again (the files are not read again)
  and shown - at once, so that the expert's GetItemCount right after it sees them. Nothing before
  the view was first shown: Delphi 6's list collects only once its window was made }
procedure TAppBuilder.TodoExpertsChanged;
var
  Ext: TList;
  I, OldLine: Integer;
  OldFile: string;
  OldExt: IInterface;
begin
  if not FTodoShown then
    Exit;
  if FTodoLock > 0 then
  begin
    FTodoPending := True;
    Exit;
  end;
  FTodoView.SelectionKey(OldFile, OldLine, OldExt);
  Ext := TList.Create;
  try
    Inc(FTodoLock);
    try
      OtaTodoCollect(Ext);
    finally
      Dec(FTodoLock);
    end;
    if FTodoPending then
      TodoRefreshLater;
    FTodo.ClearExternal; // the view's rows point to them until FTodoView.Fill: no messages here
    for I := 0 to Ext.Count - 1 do
      FTodo.AddExternal(TSdTodoItem(Ext[I]));
    Ext.Clear;
    FTodo.Collate;
    FTodoView.Fill(OldFile, OldLine, OldExt);
  finally
    for I := 0 to Ext.Count - 1 do
      TObject(Ext[I]).Free;
    Ext.Free;
  end;
end;

{ a package goes (Module), or the IDE ends (0): the experts' items of its code out at once - their
  interfaces released while the code is still there -, the rows made anew without asking any
  expert }
procedure TAppBuilder.TodoDropModule(Module: HMODULE);
var
  I, OldLine: Integer;
  It: TSdTodoItem;
  OldFile: string;
  OldExt: IInterface;
  Changed: Boolean;
begin
  FTodoView.DropExpertModule(Module);
  FTodoView.SelectionKey(OldFile, OldLine, OldExt);
  if (OldExt <> nil) and ((Module = 0) or (InterfaceModule(OldExt) = Module)) then
    OldExt := nil;
  Changed := False;
  for I := FTodo.ExternalCount - 1 downto 0 do
  begin
    It := FTodo.ExternalItem(I);
    if (Module = 0) or (InterfaceModule(It.Ext) = Module) then
    begin
      FTodo.RemoveExternal(It);
      Changed := True;
    end;
  end;
  if not Changed then
    Exit;
  FTodo.Collate;
  FTodoView.Fill(OldFile, OldLine, OldExt);
end;

procedure TAppBuilder.TodoUnlock;
begin
  Dec(FTodoLock);
  if (FTodoLock = 0) and FTodoPending then
    TodoRefreshLater;
end;

{ the list made anew after what runs now }
procedure TAppBuilder.TodoRefreshLater;
begin
  FTodoPending := False;
  if FTodoPosted or not HandleAllocated then
    Exit;
  FTodoPosted := True;
  PostMessage(Handle, WM_SDTODOREFRESH, 0, 0);
end;

{ the files read again when a refresh of the view asked for it, else the experts' items }
procedure TAppBuilder.WMTodoRefresh(var Message: TMessage);
var
  Full: Boolean;
begin
  FTodoPosted := False;
  Full := FTodoPendingFull;
  FTodoPendingFull := False;
  if FClosing then
    Exit;
  if Full and FBottomPanels[BT_TODO].Showing then
    RefreshTodoList
  else
    TodoExpertsChanged;
end;

{ the active project changed (opened, closed, another of the group): the experts' To-Do managers
  are asked for their items once the change is over - not told IOTAToDoManager.ProjectChanged, which
  Delphi 6 calls on no expert's manager }
procedure TAppBuilder.TodoProjectLater;
begin
  if FTodoProjectPosted or not HandleAllocated then
    Exit;
  FTodoProjectPosted := True;
  PostMessage(Handle, WM_SDTODOPROJECT, 0, 0);
end;

procedure TAppBuilder.WMTodoProject(var Message: TMessage);
var
  F: string;
begin
  FTodoProjectPosted := False;
  if FClosing then
    Exit;
  if FProject <> nil then
    F := FProject.FileName
  else
    F := '';
  FTodoProject := F;
  TodoExpertsChanged; // the views were emptied with the project
end;

{ Delphi collects the list again after each pause in typing while its window shows: here the
  files and the experts' items, when a text changed since the list was made }
procedure TAppBuilder.TodoTypingPause;
begin
  if (FTodoEdits <> FTodoEditsSeen) and not FClosing and FBottomPanels[BT_TODO].Showing then
    RefreshTodoList;
end;

procedure TAppBuilder.TodoExpertCommand(Item: TSdTodoItem; Action: TSdTodoAction);
begin
  if (Item = nil) or (Item.Ext = nil) then
    Exit;
  Inc(FTodoLock);
  try
    OtaTodoAction(Item, Action);
  finally
    Dec(FTodoLock);
  end;
  { the expert's items may have changed (Delete, Edit ...): collected again after the call }
  TodoRefreshLater;
end;

{ the palette's components by name (without their T), sorted, once each; the objects their
  palette items }
procedure TAppBuilder.PaletteComponents(L: TStringList);
var
  I, J: Integer;
  Item: TPaletteItem;
begin
  L.Clear;
  L.Sorted := True;
  L.Duplicates := dupIgnore;
  for I := 0 to DesignHost.PageCount - 1 do
    for J := 0 to DesignHost.Pages[I].Items.Count - 1 do
    begin
      Item := TPaletteItem(DesignHost.Pages[I].Items[J]);
      { the Frames tool is no component class }
      if Item.Offered and not Item.IsFrames then
        L.AddObject(ComponentDisplayName(Item.ComponentClass.ClassName), Item);
    end;
end;

{ View | Component List: the palette's components, each with its icon; the one chosen goes onto
  the form being designed }
procedure TAppBuilder.ShowComponentList;
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    PaletteComponents(L);
    for I := 0 to L.Count - 1 do
      L.Objects[I] := TObject(TPaletteItem(L.Objects[I]).ComponentClass);
    PlaceComponent(ComponentListDialog(Self, 'Components', L, 'Add to form'));
  finally
    L.Free;
  end;
end;

{ View | IDE Insight: the commands - the main menu's, then those only the code editor's menu, the
  page bar's buttons and drop-downs and the page's tabs have -, the files (open, the project group's,
  recent), the Options pages and their settings, the palette's components while a form is designed,
  the desktops; the one chosen is done (RunInsightEntry) and kept first among those chosen before }
procedure TAppBuilder.ShowInsight;
const
  CodeEditor = 'Code Editor';
var
  Entries, Seen: TList;
begin
  Entries := TList.Create;
  Seen := TList.Create;
  try
    UpdateToolsMenu;
    InsightCommands(Entries, Seen, MainMenu.Items, '');
    InsightCommands(Entries, Seen, EditorLocalMenu.Items, CodeEditor);
    InsightBar(Entries, Seen, CodeBar, CodeEditor);
    InsightBar(Entries, Seen, MinimapBar, CodeEditor);
    InsightBar(Entries, Seen, DesignerBar, 'Form Designer');
    InsightBar(Entries, Seen, DiagramBar, StripHotkey(aViewDiagram.Caption));
    InsightBar(Entries, Seen, FileHistoryBar, StripHotkey(aViewHistory.Caption));
    InsightAction(Entries, Seen, aViewDiagram, 'Tab');
    InsightAction(Entries, Seen, aViewHistory, 'Tab');
    InsightFiles(Entries);
    InsightOptions(Entries);
    if ViewCompListCommand.Enabled then
      InsightComponents(Entries);
    InsightDesktops(Entries);
    ChooseInsightEntry(Entries, InsightSection, InsightCue);
  finally
    FreeInsightEntries(Entries);
    Seen.Free;
  end;
end;

{ IDE Insight's pop-up over Entries; the one chosen is done (RunInsightEntry) and kept first among those
  chosen before (the settings' list Section) }
procedure TAppBuilder.ChooseInsightEntry(Entries: TList; const Section, Cue: string);
var
  Recent: TStringList;
  E: TInsightEntry;
begin
  Recent := TStringList.Create;
  try
    GetRecent(Section, Recent, InsightRecentMax);
    E := TInsightForm.Execute(Self, Entries, Icons, Recent, Section, Cue);
    if E <> nil then
    begin
      AddRecent(Section, E.Key, InsightRecentMax);
      RunInsightEntry(E);
    end;
  finally
    Recent.Free;
  end;
end;

{ a command's entry - Target, a menu item or an action, is what runs it; A its action (nil: none) -
  unless Seen, the commands listed already, has its command: A, or the command A is a menu's twin of
  (Cut of the editor's menu is Edit | Cut) }
procedure TAppBuilder.InsightCommand(Entries, Seen: TList; Target: TComponent; A: TBasicAction; const Name, Path: string;
  ShortCut: TShortCut; ImageIndex: Integer);
var
  E: TInsightEntry;
begin
  if A <> nil then
  begin
    if TwinCommand(A) <> nil then
      A := TwinCommand(A);
    if Seen.IndexOf(A) >= 0 then
      Exit;
    Seen.Add(A);
  end;
  E := AddInsightEntry(Entries, ikCommand, Name, Path, 'C:' + UIPathText(Path, Name));
  if ShortCut <> 0 then
    E.ShortCut := ShortCutToText(ShortCut);
  E.ImageIndex := ImageIndex;
  E.Data := Target;
end;

{ an action's entry, when it can run now: a tool bar's button, a page's tab }
procedure TAppBuilder.InsightAction(Entries, Seen: TList; A: TBasicAction; const Path: string);
var
  Name: string;
begin
  if not(A is TCustomAction) or not TCustomAction(A).Visible or not TCustomAction(A).Enabled then
    Exit;
  Name := StripHotkey(TCustomAction(A).Caption);
  if Name = '' then
    Name := GetShortHint(TCustomAction(A).Hint);
  if Name <> '' then
    InsightCommand(Entries, Seen, A, A, Name, Path, TCustomAction(A).ShortCut, TCustomAction(A).ImageIndex);
end;

{ the commands of a menu and its submenus that can run now - not the lists that IDE Insight has as
  files (Reopen, the open files of the Tabs menu), nor Quick Fix of the editor's menu (its fixes
  are made as it opens) -, each with the path of menus above it }
procedure TAppBuilder.InsightCommands(Entries, Seen: TList; Menu: TMenuItem; const Path: string);
var
  I: Integer;
  Item: TMenuItem;
  Name: string;
begin
  for I := 0 to Menu.Count - 1 do
  begin
    Item := Menu[I];
    if not Item.Visible or not Item.Enabled or Item.IsLine or (Item = FileClosedFilesItem) or
      (Item = pmEdQuickFix) or (Item.Parent = WindowsMenu) and (Item.Action is TCustomAction) and
      (TCustomAction(Item.Action).ActionList = WindowActions) then
      Continue;
    Name := StripHotkey(Item.Caption);
    if Name = '' then
      Continue;
    if Item.Count > 0 then
      InsightCommands(Entries, Seen, Item, UIPathText(Path, Name))
    else
      InsightCommand(Entries, Seen, Item, Item.Action, Name, Path, Item.ShortCut, Item.ImageIndex);
  end;
end;

{ the commands of a page bar's tool bar: its buttons' and those of their drop-downs (under the
  button's name) }
procedure TAppBuilder.InsightBar(Entries, Seen: TList; Bar: TToolBar; const Path: string);
var
  I: Integer;
  B: TToolButton;
begin
  for I := 0 to Bar.ButtonCount - 1 do
  begin
    B := Bar.Buttons[I];
    if not B.Visible or (B.Style in [tbsSeparator, tbsDivider]) then
      Continue;
    if B.DropdownMenu <> nil then
      InsightCommands(Entries, Seen, B.DropdownMenu.Items, UIPathText(Path, StripHotkey(B.Caption)))
    else
      InsightAction(Entries, Seen, B.Action, Path);
  end;
end;

{ the open files, the project group's projects and units, the recent projects and files: once
  each }
procedure TAppBuilder.InsightFiles(Entries: TList);
var
  Seen, L: TStringList;
  I, J: Integer;
  P: TSdProject;

  procedure Add(const FileName: string);
  var
    E: TInsightEntry;
  begin
    if (FileName = '') or (Seen.IndexOf(FileName) >= 0) then
      Exit;
    Seen.Add(FileName);
    E := AddInsightEntry(Entries, ikFile, ExtractFileName(FileName), ExtractFileDir(FileName),
      'F:' + AnsiLowerCase(FileName));
    E.ImageIndex := IconIndex(FileIcon(FileName));
    E.Text := FileName;
  end;

begin
  Seen := TStringList.Create;
  L := TStringList.Create;
  try
    Seen.Sorted := True;
    for I := 0 to PageCount - 1 do
      Add(Pages[I].FileName);
    if FGroup <> nil then
      for I := 0 to FGroup.AllCount - 1 do
      begin
        Add(FGroup.AllFile(I));
        P := FGroup.AllProject(I);
        if P <> nil then
          for J := 0 to P.UnitCount - 1 do
            Add(P.Units[J].FileName);
      end;
    GetRecent('RecentProjects', L);
    for I := 0 to L.Count - 1 do
      Add(L[I]);
    GetRecent('RecentFiles', L);
    for I := 0 to L.Count - 1 do
      Add(L[I]);
  finally
    L.Free;
    Seen.Free;
  end;
end;

{ every page of Environment, Editor, Debugger, Formatter and Project Options, and the settings on
  them (Text: the control that gets the keyboard) }
procedure TAppBuilder.InsightOptions(Entries: TList);
var
  S: TOptionsSection;
  Pages, Settings, Controls: TStringList;
  I: Integer;
  Page: string;

  function Add(Kind: TInsightKind; const Name, Detail, Key: string; PageIndex: Integer): TInsightEntry;
  begin
    Result := AddInsightEntry(Entries, Kind, Name, Detail, Key);
    Result.ImageIndex := ToolsOptionsCommand.ImageIndex;
    Result.Tag := PageIndex;
    Result.Data := TObject(Ord(S));
  end;

begin
  Pages := TStringList.Create;
  Settings := TStringList.Create;
  Controls := TStringList.Create;
  try
    for S := Low(S) to High(S) do
    begin
      OptionsPageNames(S, Pages, Settings, Controls);
      for I := 0 to Pages.Count - 1 do
        if Pages[I] <> '' then
          Add(ikOption, Pages[I], SectionCaptions[S], 'O:' + SectionCaptions[S] + ':' + Pages[I], I);
      for I := 0 to Settings.Count - 1 do
      begin
        Page := Pages[Integer(Settings.Objects[I])];
        Add(ikSetting, Settings[I], UIPathText(SectionCaptions[S], Page),
          'S:' + SectionCaptions[S] + ':' + Page + ':' + Controls[I], Integer(Settings.Objects[I])).Text := Controls[I];
      end;
    end;
  finally
    Controls.Free;
    Settings.Free;
    Pages.Free;
  end;
end;

{ the palette's components, with their pages }
procedure TAppBuilder.InsightComponents(Entries: TList);
var
  L: TStringList;
  I: Integer;
  Item: TPaletteItem;
  E: TInsightEntry;
begin
  L := TStringList.Create;
  try
    PaletteComponents(L);
    for I := 0 to L.Count - 1 do
    begin
      Item := TPaletteItem(L.Objects[I]);
      E := AddInsightEntry(Entries, ikComponent, L[I], Item.Page, 'P:' + Item.ComponentClass.ClassName);
      E.ComponentClass := Item.ComponentClass;
    end;
  finally
    L.Free;
  end;
end;

{ the saved desktops }
procedure TAppBuilder.InsightDesktops(Entries: TList);
var
  L: TStringList;
  I: Integer;
  E: TInsightEntry;
begin
  L := TStringList.Create;
  try
    FDesktops.Names(L);
    for I := 0 to L.Count - 1 do
    begin
      E := AddInsightEntry(Entries, ikDesktop, L[I], 'Desktop', 'D:' + L[I]);
      E.ImageIndex := aDesktops.ImageIndex;
      E.Text := L[I];
    end;
  finally
    L.Free;
  end;
end;

{ what an entry of IDE Insight stands for: a command runs (its menu item, or its action), a file
  opens, the Options dialog opens at the page - at the setting's control -, the component goes onto
  the form, the desktop is loaded }
procedure TAppBuilder.RunInsightEntry(E: TInsightEntry);
begin
  case E.Kind of
    ikCommand:
      if E.Data is TMenuItem then
        TMenuItem(E.Data).Click
      else
        TBasicAction(E.Data).Execute;
    ikFile:
      OpenAny(E.Text);
    ikOption, ikSetting:
      begin
        if E.Kind = ikSetting then
          OptionsFocusControl := E.Text;
        if TOptionsSection(Integer(E.Data)) = osProject then
          ShowProjectOptions(E.Tag)
        else
          ShowOptions(TOptionsSection(Integer(E.Data)), E.Tag);
      end;
    ikComponent:
      PlaceComponent(TComponentClass(E.ComponentClass));
    ikDesktop:
      FDesktops.Load(E.Text);
    ikSymbol:
      FServices.OpenFileAt(E.Text, E.Tag, Integer(E.Data));
  end;
end;

{ Search | Go to Symbol (Ctrl+T): the types, routines, constants and variables of the files a
  refactoring reaches - the project group's units, the packages beside it, the open Pascal files - and
  the members of their classes, interfaces and records, as the Browser has them (TCodeInsight.Browse),
  in IDE Insight's pop-up; the one chosen is opened at its declaration and kept first among those chosen
  before }
procedure TAppBuilder.GotoSymbol;
var
  Files: TStringList;
  Model: TCIBrowseModel;
  Entries: TList;
  U: TCIBrowseUnit;
  I, J: Integer;

  procedure Add(S: TCIBrowseSym);
  var
    K: Integer;
    X: TInsightEntry;
  begin
    X := AddInsightEntry(Entries, ikSymbol, S.Name, '', 'Y:' + AnsiLowerCase(U.FileName) + ':' + S.QualifiedName);
    if S.Owner <> nil then
      X.Detail := S.Owner.Name;
    X.ShortCut := Format('%s:%d', [ExtractFileName(U.FileName), S.Line]);
    X.ImageIndex := IconIndex(KindIcon(S.Kind));
    X.Text := U.FileName;
    X.Tag := S.Line;
    X.Data := TObject(S.Col);
    for K := 0 to S.Members.Count - 1 do
      Add(TCIBrowseSym(S.Members[K]));
  end;

begin
  if FCodeInsight = nil then
    Exit;
  Files := TStringList.Create;
  Entries := TList.Create;
  Model := nil;
  try
    FRefs.RefactorFiles(Files);
    Screen.Cursor := crHourGlass;
    try
      Model := FCodeInsight.Browse(Files, False);
    finally
      Screen.Cursor := crDefault;
    end;
    for I := 0 to Model.Units.Count - 1 do
    begin
      U := TCIBrowseUnit(Model.Units[I]);
      if U.InProject then
        for J := 0 to U.Syms.Count - 1 do
          Add(TCIBrowseSym(U.Syms[J]));
    end;
    ChooseInsightEntry(Entries, GotoSymbolSection, GotoSymbolCue);
  finally
    FreeInsightEntries(Entries);
    Model.Free;
    Files.Free;
  end;
end;

{ New Component's ancestor types (the base classes and every registered component class) and
  palette pages }
procedure TAppBuilder.GetComponentClasses(Classes, Pages: TStrings);
const
  BaseClasses: array[0 .. 5] of string = (
    'TComponent',
    'TControl',
    'TWinControl',
    'TGraphicControl',
    'TCustomControl',
    'TCustomPanel'
  );
var
  L: TStringList;
  I, J: Integer;
begin
  L := TStringList.Create;
  try
    L.Sorted := True;
    L.Duplicates := dupIgnore;
    for I := Low(BaseClasses) to High(BaseClasses) do
      L.Add(BaseClasses[I]);
    for I := 0 to DesignHost.PageCount - 1 do
    begin
      Pages.Add(DesignHost.Pages[I].Name);
      for J := 0 to DesignHost.Pages[I].Items.Count - 1 do
        if not TPaletteItem(DesignHost.Pages[I].Items[J]).IsFrames and
          TPaletteItem(DesignHost.Pages[I].Items[J]).InFormGroup then
          L.Add(TPaletteItem(DesignHost.Pages[I].Items[J]).ComponentClass.ClassName);
    end;
    Classes.Assign(L);
  finally
    L.Free;
  end;
end;

{ the unit of a new component (New Component, the package editor's Add), written and opened:
  its uses are SysUtils, Classes, Controls for a control and the ancestor's own unit }
procedure TAppBuilder.WriteNewComponent(const Info: TNewCompInfo);
var
  Units: TStringList;
  Cls: TPersistentClass;
  U: string;
begin
  Units := TStringList.Create;
  try
    Units.Add('SysUtils');
    Units.Add('Classes');
    Cls := GetClass(Info.Ancestor);
    if (Cls <> nil) and Cls.InheritsFrom(TControl) then
      Units.Add('Controls');
    if (Cls <> nil) and (Cls.ClassInfo <> nil) then
    begin
      U := GetTypeData(PTypeInfo(Cls.ClassInfo))^.UnitName;
      if (U <> '') and (Units.IndexOf(U) < 0) then
        Units.Add(U);
    end;
    WriteFileU(Info.UnitFile, NewFileBytes(NewComponentSource(ChangeFileExt(ExtractFileName(Info.UnitFile), ''),
      Info.NewClass, Info.Ancestor, Info.Page, StringReplace(Trim(Units.CommaText), ',', ', ', [rfReplaceAll]))));
    OpenFile(Info.UnitFile, True);
  finally
    Units.Free;
  end;
end;

{ Component | New Component: Delphi's wizard; the unit is written and opened, Install... then
  installs it into a package (Install Component) }
procedure TAppBuilder.NewComponent;
var
  Classes, Pages: TStringList;
  Info: TNewCompInfo;
  Dir: string;
begin
  Classes := TStringList.Create;
  Pages := TStringList.Create;
  try
    GetComponentClasses(Classes, Pages);
    if FProject <> nil then
      Dir := FProject.Dir
    else
      Dir := GetCurrentDir;
    FillChar(Info, SizeOf(Info), 0);
    Info.Page := 'Samples';
    Info.SearchPath := EnvOptions.LibraryPath;
    if not TNewCompDlg.Execute(Self, Classes, Pages, Dir, Info) then
      Exit;
    WriteNewComponent(Info);
    if Info.Install then
      InstallComponent;
  finally
    Pages.Free;
    Classes.Free;
  end;
end;

{ Search | Find Error: the source line of a run-time error address ("Access violation at
  address 00452A1C") in the project's program, from its TD32 debug information or its detailed
  map file (Project Options | Linker) }
procedure TAppBuilder.FindErrorAddress;
var
  S, Src: string;
  Addr: Cardinal;
  A64: Int64;
  Info: TTD32Info;
  L: TTDLine;
  Found: Boolean;
  U: TProjectUnit;
begin
  if FProject = nil then
    Exit;
  S := '';
  if not FindErrorDialog(Self, S) then
    Exit;
  S := Trim(S);
  if (S <> '') and (S[1] = '$') then
    Delete(S, 1, 1);
  if UpperCase(Copy(S, 1, 2)) = '0X' then
    Delete(S, 1, 2);
  A64 := StrToInt64Def('$' + S, -1);
  if (S = '') or (A64 < 0) or (A64 > High(Cardinal)) then
  begin
    MessageBox(Handle, PChar('''' + S + ''' is not a valid address.'), 'Find Error', MB_OK or MB_ICONERROR);
    Exit;
  end;
  Addr := A64;
  Info := TTD32Info.Create;
  try
    Found := Info.LoadAny(FProject.ExeName);
    if not Found then
    begin
      MessageBox(Handle, PChar(Format('%s has no debug information: compile it with TD32 debug information or a ' +
        'detailed map file (Project | Options | Linker).', [ExtractFileName(FProject.ExeName)])), 'Find Error',
        MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    { an address of the running program: the image base off; a small number is an RVA }
    if Addr >= Info.ImageBase then
      Dec(Addr, Info.ImageBase);
    if not Info.AddrToLine(Addr, L) then
    begin
      MessageBox(Handle, PChar(Format('Address %s is not in the source of %s.', [S, ExtractFileName(FProject.ExeName)])),
        'Find Error', MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    Src := Info.SrcName[L.Src];
  finally
    Info.Free;
  end;
  { the unit of the project, else a file next to the project }
  U := FProject.FindUnitByName(ChangeFileExt(ExtractFileName(Src), ''));
  if U <> nil then
    Src := U.FileName
  else if not FileExists(Src) then
    Src := FProject.Dir + ExtractFileName(Src);
  FServices.OpenFileAt(Src, L.Line, 1);
end;

{ Search | Browse Symbol: a symbol - "Unit", "TClass", "TClass.Member", "Unit.Ident" - found by
  code insight as from a unit that uses the project's units, shown in the Browser (else its
  declaration) }
procedure TAppBuilder.BrowseSymbol;
const
  Common = 'Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls';
var
  S, Src, UsesList, Dir: string;
  I, P: Integer;
  Item: TCIItem;
begin
  S := '';
  if (ActivePage <> nil) and ActivePage.CodeView then
    S := ActivePage.WordAtCaret;
  if not BrowseSymbolDialog(Self, S) then
    Exit;
  UsesList := Common;
  if FProject <> nil then
    for I := 0 to FProject.UnitCount - 1 do
      UsesList := UsesList + ', ' + FProject.Units[I].Name;
  Src := 'unit SdBrowseSymbol;'#13#10'interface'#13#10'uses ' + UsesList + ';'#13#10'implementation'#13#10 +
    'procedure Browse;'#13#10'begin'#13#10'  ';
  P := Length(Src) + Length(S) - 1; // 0-based offset of the last character of the symbol
  Src := Src + S + ';'#13#10'end;'#13#10'end.'#13#10;
  if FProject <> nil then
    Dir := FProject.Dir
  else
    Dir := IncludeTrailingPathDelimiter(GetCurrentDir);
  if (FCodeInsight <> nil) and FCodeInsight.FindDeclaration(Dir + 'SdBrowseSymbol.pas', Src, P, Item) and
    (Item.Line > 0) and (Item.FileName <> '') then
    ShowBrowsedSymbol(Item)
  else
    MessageBox(Handle, PChar(Format('Symbol ''%s'' not found.', [S])), 'Browse Symbol', MB_OK or MB_ICONINFORMATION);
end;

{ a symbol code insight found: in the Browser, as Delphi shows it; one the Browser does not have
  (outside its scope): its declaration }
procedure TAppBuilder.ShowBrowsedSymbol(const Item: TCIItem);
begin
  if FProject <> nil then
  begin
    RebuildBrowser;
    if FBrowser.ShowSymbol(FBrowser.FindSym(Item.FileName, Item.Line)) then
    begin
      FBrowserFresh := True;
      ShowDockPanel(FBrowserPanel);
      FBrowserFresh := False;
      Exit;
    end;
  end;
  FServices.OpenFileAt(Item.FileName, Item.Line, Item.Col);
end;

{ the editor's Browse Symbol at Cursor: the declaration of the name at the caret, as Find
  Declaration finds it, in the Browser }
procedure TAppBuilder.BrowseSymbolAtCursor;
var
  P: TEditorPage;
  Item: TCIItem;
begin
  P := ActivePage;
  if (P = nil) or not P.CodeView or not P.IsPascal or (FCodeInsight = nil) then
    Exit;
  if P.DeclarationAt(P.Editor.CaretPos, Item) then
    ShowBrowsedSymbol(Item)
  else
    MessageBeep(MB_ICONASTERISK);
end;

{ Help in the menus of the Object Inspector and the Object TreeView }
procedure TAppBuilder.ViewHelp;
begin
  PropertyHelp(FMenuPanel = FInspPanel);
end;

{ Delphi 6's VCL help at the inspector's chosen property, else at the Object TreeView's chosen
  component's class: their menus' Help and F1 }
procedure TAppBuilder.PropertyHelp(FromInspector: Boolean);
var
  G: TPropGrid;
  O: TPersistent;
  K: string;
begin
  K := '';
  if FromInspector then
  begin
    G := FInspector.Grid;
    if (G.SelectedRow >= 0) and (G.SelectedRow < G.RowCount) then
      K := G.Rows[G.SelectedRow].Name;
  end
  else
  begin
    O := FObjTree.SelectedObject;
    if O <> nil then
      K := O.ClassName;
  end;
  OpenHelpFile(DelphiRoot + HelpVclFile, K);
end;

{ Project | Information: Delphi's figures from the last compile }
procedure TAppBuilder.ShowProjectInfo;
var
  Info: TCompileInfo;
  S: string;
  SR: TSearchRec;

  { the number before Tail in the compiler's summary ("1234 lines, 0.5 seconds, 5678 bytes code") }
  function Num(const Tail: string): Integer;
  var
    E, B: Integer;
  begin
    Result := -1;
    E := Pos(Tail, S);
    if E = 0 then
      Exit;
    B := E - 1;
    while (B > 0) and (S[B] in ['0' .. '9', ',', '.']) do
      Dec(B);
    Result := StrToIntDef(StringReplace(StringReplace(Copy(S, B + 1, E - B - 1), ',', '', [rfReplaceAll]), '.', '',
      [rfReplaceAll]), -1);
  end;

begin
  if FProject = nil then
    Exit;
  S := FCompiler.Summary;
  Info.Lines := Num(' lines');
  Info.CodeSize := Num(' bytes code');
  Info.DataSize := Num(' bytes data');
  Info.StackSize := FProject.OptInt('Linker', 'MaxStackSize', 1048576);
  Info.FileSize := -1;
  if FindFirst(FProject.ExeName, faAnyFile, SR) = 0 then
  begin
    Info.FileSize := SR.Size;
    FindClose(SR);
  end;
  if S = '' then
    Info.Status := 'Not compiled.'
  else if FCompiler.Errors > 0 then
    Info.Status := 'Compile failed.'
  else
    Info.Status := 'Compiled.';
  if FProject.OptInt('Directories', 'UsePackages', 0) <> 0 then
    Info.Packages := FProject.OptStr('Directories', 'Packages', '')
  else
    Info.Packages := '';
  CompileInfoDialog(Self, 'Information for ' + FProject.Name, Info);
end;

{ Edit | Form Designer | Flip Children: the controls mirrored right to left, as TControl.FlipChildren does it -
  All: every control of the form, Selected: the selected controls and what they contain }
procedure TAppBuilder.FlipDesignChildren(D: TFormDesigner; All: Boolean);
var
  I: Integer;
  L: TList;
begin
  L := TList.Create;
  try
    if not All then
      SelectedControls(D, L);
    { one batch: the parents align once, the form's controls over the moved ones paint once
      (TWinControl.FlipChildren holds the alignment of what it flips itself) }
    D.BeginPlace(L);
    try
      if All then
      begin
        if D.Root is TWinControl then
          TWinControl(D.Root).FlipChildren(True);
      end
      else
        for I := 0 to L.Count - 1 do
          with TControl(L[I]) do
            if Parent <> nil then
            begin
              Left := Parent.ClientWidth - Left - Width;
              if TObject(L[I]) is TWinControl then
                TWinControl(L[I]).FlipChildren(True);
            end;
    finally
      D.EndPlace;
    end;
  finally
    L.Free;
  end;
  D.Modified;
end;

{ ---------------------------------------------------------------- action handlers: search / view }

{ the text Find, Replace and Find in Files start with (the dialogs hold text of the system code
  page, the editor its file's encoding): the selection of the code editor when it is one line,
  else, with Editor Options | Find text at cursor, the word at the caret; else FindText stays }
procedure TAppBuilder.InitialFindText(var FindText: string);
var
  P: TEditorPage;
  Sel: string;
begin
  P := ActivePage;
  if (P = nil) or not P.CodeView then
    Exit;
  if P.Editor.SelEnd > P.Editor.SelStart then
  begin
    Sel := P.Editor.SelText;
    if (Pos(#10, Sel) = 0) and (Pos(#13, Sel) = 0) then
      FindText := EditorToAnsi(Sel, P.Editor.Encoding);
  end
  else if EditorOptions.FindTextAtCursor and (P.WordAtCaret <> '') then
    FindText := P.WordAtCaret; // ANSI already
end;

procedure TAppBuilder.ActSearch(Sender: TObject);
var
  P: TEditorPage;
  Line: Integer;
begin
  P := ActivePage;
  if Sender = SearchFileFindCommand then
  begin
    DoFindInFiles;
    Exit;
  end;
  if Sender = aReplaceInFiles then
  begin
    DoReplaceInFiles;
    Exit;
  end;
  if (Sender = aFindInForms) or (Sender = aReplaceInForms) then
  begin
    FForms.FindInForms(Sender = aReplaceInForms);
    Exit;
  end;
  if (Sender = aStructSearch) or (Sender = aStructReplace) then
  begin
    FStruct.Search(Sender = aStructReplace);
    Exit;
  end;
  if Sender = SearchFindErrCommand then
  begin
    FindErrorAddress;
    Exit;
  end;
  if Sender = SearchSymbolCommand then
  begin
    BrowseSymbol;
    Exit;
  end;
  if Sender = aGotoSymbol then
  begin
    GotoSymbol;
    Exit;
  end;
  if (P = nil) or not P.CodeView then
    Exit;
  if (Sender = SearchFindCommand) or (Sender = SearchReplaceCommand) then
  begin
    InitialFindText(FFind.FindText);
    if FindDialog(Self, FFind, Sender = SearchReplaceCommand) then
    begin
      BeginSearch(P.Editor);
      if Sender = SearchReplaceCommand then
        DoReplace
      else
        FindNextMatch(True);
      { Highlighting | Find matches: every place of the text searched for }
      P.Editor.MarkMatches(FFind.FindText, FFind.MatchCase, FFind.WholeWord, FFind.RegExp);
    end;
  end
  else if Sender = SearchAgainCommand then
  begin
    FindNextMatch(True);
    P.Editor.MarkMatches(FFind.FindText, FFind.MatchCase, FFind.WholeWord, FFind.RegExp);
  end
  else if Sender = SearchIncrementalCommand then
    P.IncrementalSearch
  else if Sender = SearchGoToCommand then
  begin
    Line := P.Editor.CaretLine + 1;
    if GotoLineDialog(Self, P.Editor.LineCount, Line) then
    begin
      NavMark;
      P.GotoLine(Line, 1);
    end;
  end
  else if Sender = aFindDecl then
    P.FindDeclarationAtCaret
  else if Sender = aComplete then
    P.ShowCompletion
  else if Sender = aTemplates then
    P.ShowCodeTemplates
  else if Sender = aParams then
    P.ShowParamHint;
end;

{ the History tab's commands (SdHistoryFrame) on the page shown's tab; its switches on every page's -
  kept in the settings (SaveState) }
procedure TAppBuilder.ActHistory(Sender: TObject);
var
  P: TEditorPage;
  Hv: TSdHistoryView;
  S: string;
  I: Integer;
begin
  P := ActivePage;
  if P = nil then
    Exit;
  if Sender = aHistRoutine then
  begin
    { the routine at the caret: its versions alone (none there: every version) }
    S := RoutineAt(P.GetSource, P.Editor.CaretLine);
    P.ShowHistory(True);
    if P.History <> nil then
      P.History.ShowRoutine(S);
    Exit;
  end;
  if (Sender = aHistSideBySide) or (Sender = aHistIgnoreBlanks) or (Sender = aHistComparePrev) then
  begin
    if Sender = aHistSideBySide then
      HistorySideBySide := not HistorySideBySide
    else if Sender = aHistIgnoreBlanks then
      HistoryIgnoreBlanks := not HistoryIgnoreBlanks
    else
      HistoryComparePrevious := not HistoryComparePrevious;
    for I := 0 to PageCount - 1 do
      if Pages[I].History <> nil then
        Pages[I].History.SwitchesChanged;
    UpdateActionStates;
    Exit;
  end;
  if not P.HistoryView or (P.History = nil) then
    Exit;
  Hv := P.History;
  if Sender = aHistPrevChange then
    Hv.GotoChange(False)
  else if Sender = aHistNextChange then
    Hv.GotoChange(True)
  else if Sender = aHistRestore then
    Hv.Restore
  else if Sender = aHistRestoreChange then
    Hv.RestoreChange
  else if Sender = aHistGotoCode then
    Hv.GotoCode
  else if Sender = aHistCopy then
    Hv.CopySelection
  else if Sender = aHistRemoveLabel then
    Hv.RemoveLabel
  else if Sender = aHistLabel then
  begin
    S := Hv.LabelOfChoice;
    if InputDialog(Self, 'Label', 'A name for the version (it is kept for good):', S) then
      Hv.LabelChoice(S);
  end;
  UpdateActionStates;
end;

{ the History tab's menu: the timeline's commands on its list (Tag 1), the diff's on its windows
  (Tag 2), the switches on both - every one when it opens on neither (a command of its own) }
procedure TAppBuilder.HistoryMenuPopup(Sender: TObject);
var
  I: Integer;
  OnList, OnDiff: Boolean;
begin
  OnList := HistoryMenu.PopupComponent is TListBox;
  OnDiff := HistoryMenu.PopupComponent is TSciWindow;
  for I := 0 to HistoryMenu.Items.Count - 1 do
    with HistoryMenu.Items[I] do
      Visible := (Tag = 0) or (Tag = 1) and not OnDiff or (Tag = 2) and not OnList;
  UpdateActionStates;
end;

{ the Preview tab's menu: the link's commands only when it opens on a link }
procedure TAppBuilder.PreviewMenuPopup(Sender: TObject);
var
  OnLink: Boolean;
begin
  OnLink := (ActivePreview <> nil) and (ActivePreview.ContextLink <> '');
  pmPreviewOpenLink.Visible := OnLink;
  pmPreviewCopyLink.Visible := OnLink;
  pmPreviewSep1.Visible := OnLink;
  UpdateActionStates;
end;

{ the Diagram tab's menu: Why Does It Use It? with the two units it would answer for (Units mode only) }
procedure TAppBuilder.DiagramPopupPopup(Sender: TObject);
var
  FromName, ToName: string;
  Units: Boolean;
begin
  Units := (ActivePage <> nil) and ActivePage.DiagramUnits;
  pmDiagWhyUses.Visible := Units;
  pmDiagSep1.Visible := Units;
  if Units and (ActivePage.Diagram <> nil) and ActivePage.Diagram.LinkPair(FromName, ToName) then
    aDiagWhyUses.Caption := Format('&Why Does %s Use %s?', [FromName, ToName])
  else
    aDiagWhyUses.Caption := '&Why Does It Use It?';
  UpdateActionStates;
end;

{ the Preview tab's commands, at the place its menu opened on }
procedure TAppBuilder.ActPreview(Sender: TObject);
var
  V: TSdRichView;
begin
  V := ActivePreview;
  if V = nil then
    Exit;
  if Sender = aPreviewOpenLink then
    V.FollowTarget(V.ContextLink)
  else if Sender = aPreviewCopyLink then
    V.CopyText(V.ContextLink)
  else if Sender = aPreviewShowCode then
    ActivePage.ShowSourceLine(V.ContextLine);
end;

{ every few minutes: the unsaved text of each page, when it changed since its last version (one
  Unsaved version per file, replaced each time, gone with the save) }
procedure TAppBuilder.HistoryTimerTick(Sender: TObject);
var
  I: Integer;
begin
  if FClosing then
    Exit;
  for I := 0 to PageCount - 1 do
    if Pages[I].Modified then
      Pages[I].KeepVersion(hkUnsaved);
end;

{ the versions of a file changed (SdHistory): the History tab of its page - the unit's or its form's }
procedure TAppBuilder.HistoryFileChanged(const FileName: string);
var
  I: Integer;
begin
  if FClosing then
    Exit;
  for I := 0 to PageCount - 1 do
    if SameText(Pages[I].FileName, FileName) or SameText(Pages[I].FormFileName, FileName) then
      Pages[I].HistoryChanged;
end;

{ Editor Options | Display | Keep file history and the versions kept per file }
procedure TAppBuilder.ApplyHistoryOptions;
begin
  SdHistory.HistoryEnabled := EditorOptions.KeepHistory;
  if EditorOptions.HistoryLimit < 1 then
    SdHistory.HistoryLimit := 1
  else
    SdHistory.HistoryLimit := EditorOptions.HistoryLimit;
  HistoryTimer.Enabled := SdHistory.HistoryEnabled;
end;

procedure TAppBuilder.ActView(Sender: TObject);
var
  L: TStringList;
  I, Idx: Integer;
  P: TEditorPage;
begin
  if Sender = ViewPrjMgrCommand then
    ViewDockPanel(FProjPanel)
  else if Sender = aViewPackage then
    FPkgs.ShowEditor(FProject, True) // the active package's editor
  else if Sender = aViewResources then
    ViewDockPanel(FRes.Panel)
  else if Sender = ViewObjTreeViewCommand then
    ViewDockPanel(FObjTreePanel)
  else if (Sender = ViewCodeExplorerCommand) or (Sender = ecViewExplorer) then
  begin
    { the editor's View Explorer (Ctrl+Shift+E) back to the editor from the explorer (Delphi's help:
      it toggles) }
    if (Sender = ecViewExplorer) and FCodeExp.Tree.Focused and (ActivePage <> nil) then
      ExpViewEditor(Sender)
    else
      ViewDockPanel(FCodeExpPanel);
  end
  else if Sender = ViewWindowListCommand then
  begin
    L := TStringList.Create;
    try
      for I := 0 to FDocs.Count - 1 do
        L.Add(DocTitle(TWinControl(FDocs[I])));
      Idx := FDocs.IndexOf(ActiveDoc);
      if WindowListDialog(Self, L, Idx) then
        ActivatePage(TWinControl(FDocs[Idx]));
    finally
      L.Free;
    end;
  end
  else if Sender = ViewCompListCommand then
    ShowComponentList
  else if Sender = aViewInsight then
    ShowInsight
  else if Sender = ViewToDoListCommand then
    ViewDockPanel(FBottomPanels[BT_TODO])
  else if Sender = DebugThreadsCommand then
    ViewDockPanel(FMachinePanels[0])
  else if Sender = DebugModulesCommand then
    ViewDockPanel(FMachinePanels[1])
  else if Sender = DebugCPUCommand then
    ViewDockPanel(FMachinePanels[2])
  else if Sender = DebugFPUCommand then
    ViewDockPanel(FMachinePanels[3])
  else if (Sender = ViewNextWindow) or (Sender = aPreviousTab) then
  begin
    { the tab after (before) the shown one in the row, round from the last to the first }
    if Sender = ViewNextWindow then
      I := 1
    else
      I := FDocs.Count - 1;
    if FDocs.Count > 1 then
      ActivatePage(TWinControl(FDocs[(FDocs.IndexOf(ActiveDoc) + I) mod FDocs.Count]));
  end
  else if (Sender = aDesktops) or (Sender = aResetLayout) or (Sender = ViewSaveDesktopCommand) or
    (Sender = aSaveCurrentDesktop) or (Sender = ViewDeleteDesktopCommand) or (Sender = ViewRuntimeDesktopCommand) then
    FDesktops.Act(Sender)
  else if Sender = aViewComponents then
    ViewDockPanel(FCompPanel)
  else if Sender = ViewObjInspCommand then
    ViewDockPanel(FInspPanel)
  else if Sender = aViewMessages then
    ViewDockPanel(FBottomPanels[BT_MESSAGES])
  else if Sender = aViewRefactorings then
    ViewDockPanel(FRefs.Panel)
  else if Sender = aViewMacros then
    ViewDockPanel(FMacroPanel)
  else if Sender = aViewFileExplorer then
    ViewDockPanel(FFileExpPanel)
  else if Sender = aViewDataExplorer then
    ViewDockPanel(FData.ExplorerPanel)
  else if Sender = aViewQueryResults then
    ViewDockPanel(FData.ResultsPanel)
  else if Sender = aViewMetrics then
    ViewDockPanel(FMetricsPanel)
  else if Sender = aViewProfiler then
    ViewDockPanel(FRun.ProfPanel)
  else if Sender = aViewLeaks then
    ViewDockPanel(FRun.LeaksPanel)
  else if Sender = aViewCrashReports then
  begin
    ViewDockPanel(FRun.CrashPanel);
    FRun.CrashView.Refresh;
  end
  else if Sender = aViewHeap then
    ViewDockPanel(FRun.HeapPanel)
  else if Sender = aViewDiagTools then
    ViewDockPanel(FRun.DiagPanel)
  else if Sender = aViewBookmarks then
    ViewDockPanel(FBookmarkPanel)
  else if Sender = aViewLogcat then
    ViewDockPanel(FLogcatPanel)
  else if Sender = aViewErrorList then
    ViewDockPanel(FBottomPanels[BT_ERRORS])
  else if Sender = aViewSearchResults then
    ViewDockPanel(FBottomPanels[BT_SEARCH])
  else if Sender = aViewCallHierarchy then
    ViewDockPanel(FCallPanel)
  else if Sender = aViewTypeHierarchy then
    ViewDockPanel(FTypePanel)
  else if Sender = DebugBreakPointsCommand then
    ViewDockPanel(FBottomPanels[BT_BREAKS])
  else if Sender = DebugCallStackCommand then
    ViewDockPanel(FBottomPanels[BT_STACK])
  else if Sender = DebugWatchesCommand then
    ViewDockPanel(FBottomPanels[BT_WATCHES])
  else if Sender = DebugLocalVariablesCommand then
    ViewDockPanel(FBottomPanels[BT_LOCALS])
  else if Sender = DebugEventLogCommand then
    ViewDockPanel(FBottomPanels[BT_LOG])
  else if Sender = ViewToggleFormCommand then
  begin
    if ActivePage <> nil then
      ActivePage.ToggleView;
  end
  else if Sender = aViewDiagram then
  begin
    { the page's Diagram tab, or back to its code }
    if ActivePage <> nil then
      ActivePage.ShowDiagram(not ActivePage.DiagramView);
  end
  else if Sender = aViewHistory then
  begin
    { the page's History tab, or back to its code }
    if ActivePage <> nil then
      ActivePage.ShowHistory(not ActivePage.HistoryView);
  end
  else if (Sender = aDiagExpandAll) or (Sender = aDiagCollapseAll) or (Sender = aDiagReset) then
  begin
    if (ActivePage = nil) or not ActivePage.DiagramView or (ActivePage.Diagram = nil) then
      Exit;
    with ActivePage.Diagram do
      if Sender = aDiagExpandAll then
        ExpandAll(True)
      else if Sender = aDiagCollapseAll then
        ExpandAll(False)
      else
        ResetView;
  end
  else if (Sender = aDiagClasses) or (Sender = aDiagUnits) then
  begin
    if (ActivePage <> nil) and ActivePage.DiagramView then
      ActivePage.DiagramUnits := Sender = aDiagUnits;
  end
  else if Sender = aDiagForeign then
  begin
    { every page's Units mode follows; the one shown is drawn again }
    FDiagramForeign := not FDiagramForeign;
    if (ActivePage <> nil) and ActivePage.DiagramView and ActivePage.DiagramUnits then
      ActivePage.ShowDiagram(True, False);
  end
  else if Sender = aDiagWhyUses then
    DiagramWhyUses
  else if (Sender = ViewUnitCommand) or (Sender = ViewFormCommand) then
  begin
    if FProject = nil then
      Exit;
    L := TStringList.Create;
    try
      if Sender = ViewUnitCommand then
        L.AddObject(FProject.Name, nil);
      for I := 0 to FProject.UnitCount - 1 do
        if Sender = ViewUnitCommand then
          L.AddObject(FProject.Units[I].Name, FProject.Units[I])
        else if FProject.Units[I].HasForm then
          L.AddObject(FProject.Units[I].FormName, FProject.Units[I]);
      { by name, case-insensitive, the project among the units: Delphi 6's TViewDialog has a sorted list }
      L.Sort;
      Idx := 0;
      if Sender = ViewUnitCommand then
      begin
        if ListDialog(Self, 'View Unit', L, Idx) then
          if L.Objects[Idx] = nil then
            OpenFile(FProject.FileName, True)
          else
          begin
            P := OpenFile(TProjectUnit(L.Objects[Idx]).FileName, True);
            if P <> nil then
              P.ShowDesign(False);
          end;
      end
      else if ListDialog(Self, 'View Form', L, Idx) then
      begin
        OpenFileView(TProjectUnit(L.Objects[Idx]).FileName, True, True);
      end;
    finally
      L.Free;
    end;
  end;
end;

{ ---------------------------------------------------------------- action handlers: project / run / tools }

{ ---------------------------------------------------------------- packages and the package editors (SdPackageTools) }

procedure TAppBuilder.WMCloseBeside(var Message: TMessage);
begin
  FPkgs.CloseBeside(TSdPackageView(Message.LPARAM));
end;

{ an expert's View as Text / View as Form (TOtaMainHost.SwapSourceFormLater): on its page, if it is
  still open }
procedure TAppBuilder.WMSwapForm(var Message: TMessage);
var
  P: TEditorPage;
begin
  P := TEditorPage(Message.LPARAM);
  if (FPages.IndexOf(P) < 0) or (FOtaHost = nil) then
    Exit;
  ActivatePage(P);
  FOtaHost.ExecuteAction(ViewSwapSourceFormCommand.Name);
end;

{ a right click chooses the item first: its menu is about it (the tree's RightClickSelect only
  pretends while the menu is open, and the menu's command runs after it closed) - the Project
  Manager's, the package editor's, the resources', the Code Explorer's and the Object TreeView's
  trees }
procedure TAppBuilder.PkgTreeMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  N: TTreeNode;
begin
  if Button <> mbRight then
    Exit;
  N := TTreeView(Sender).GetNodeAt(X, Y);
  if N <> nil then
    TTreeView(Sender).Selected := N;
end;

{ a unit of the project in the editor, its form in the designer }
procedure TAppBuilder.OpenProjectUnit(U: TProjectUnit);
begin
  OpenFileView(U.FileName, True, True);
end;

{ ---------------------------------------------------------------- the Resources view and the resources' pages
  (SdResTools) }

procedure TAppBuilder.ActResources(Sender: TObject);
begin
  FRes.Act(Sender);
end;

function TAppBuilder.ProjectAddUnit(const FileName: string): Boolean;
begin
  Result := ProjectAddUnitTo(FProject, FileName, UnitFormName(FileName));
end;

procedure TAppBuilder.AddFileToProject(const FileName: string);
begin
  if SameText(ExtractFileExt(FileName), '.rc') then
    ProjectAddResScriptTo(FProject, FileName)
  else
    ProjectAddUnit(FileName);
end;

procedure TAppBuilder.ProjFilesDropped(Control: TControl; Files: TStrings);
var
  I: Integer;
begin
  for I := 0 to Files.Count - 1 do
    if (FProject <> nil) and IsProjectAddable(Files[I]) then
      AddFileToProject(Files[I])
    else
      OpenAny(Files[I]);
end;

{ a project file, a unit or its form, a resource script of a project of the group, or the group's
  file; its page, and that page's unsaved changes }
function TAppBuilder.FileExpState(const FileName: string): TFxFileStates;
var
  P: TEditorPage;
  Ext: string;
  I: Integer;
begin
  Result := [];
  Ext := ExtractFileExt(FileName);
  if FileOfGroup(FileName) or ProjectIsOpen(FileName) or
    (SameText(Ext, '.dfm') and FileOfGroup(ChangeFileExt(FileName, '.pas'))) then
    Include(Result, fxInGroup)
  else if SameText(Ext, '.rc') then
    for I := 0 to FGroup.AllCount - 1 do
      if (FGroup.AllProject(I) <> nil) and (FGroup.AllProject(I).FindResScript(FileName) <> nil) then
      begin
        Include(Result, fxInGroup);
        Break;
      end;
  P := FindPage(FileName);
  if P <> nil then
  begin
    Include(Result, fxOpen);
    if P.Modified then
      Include(Result, fxModified);
  end;
end;

{ a file or folder renamed in the File Explorer: the pages of its files take the new names }
procedure TAppBuilder.FileExpRenamed(const OldName, NewName: string; Folder: Boolean);
var
  I: Integer;
  F: string;
begin
  for I := FPages.Count - 1 downto 0 do
  begin
    F := Pages[I].FileName;
    if SameText(F, OldName) then
      RenamePageOnly(Pages[I], NewName)
    else if Folder and PathIsUnder(F, OldName) then
      RenamePageOnly(Pages[I], NewName + Copy(F, Length(OldName) + 1, MaxInt));
  end;
end;

{ a unit into P, a project of the group (the active one, or another: the Open Tools API's
  IOTAProject.AddFile, a creator's owner) - its uses clause, a package's contains clause }
function TAppBuilder.ProjectAddUnitTo(P: TSdProject; const FileName, FormName: string): Boolean;
var
  Src, Rel: string;
begin
  Result := False;
  if P = nil then
    Exit;
  if P.IsPackage then
  begin
    Result := FPkgs.AddUnit(P, FileName, P.SearchPathList);
    if Result then
      OtaProjectFileChanged(FileName, True);
    Exit;
  end;
{$IFDEF RAD6}
  { a C++Builder project: the file's entry in the .bpr, named as the file is
    relative to the project }
  if P.IsCpp then
  begin
    if not FileExistsU(FileName) or not IsCppSource(FileName) then Exit;
    Rel := ExtractRelativePath(IncludeTrailingPathDelimiter(P.Dir), ExpandPathU(FileName));
    P.AddCppFile(Rel, ChangeFileExt(ExtractFileName(FileName), ''), UnitFormName(FileName));
    RefreshProjectTree;
    OtaProjectFileChanged(FileName, True);
    Result := True;
    Exit;
  end;
{$ENDIF}
  if not ProjectSourceName(P, FileName, Rel) then Exit;
  Src := SourceOf(P.FileName);
  Result := DprAddUnit(Src, ChangeFileExt(ExtractFileName(FileName), ''), Rel, FormName);
  if Result then
  begin
    ProjectSourceChangedOf(P, Src);
    OtaProjectFileChanged(FileName, True);
  end;
end;

function TAppBuilder.ProjectAddResScriptTo(P: TSdProject; const FileName: string): Boolean;
var
  Src, Old, Rel: string;
begin
  Result := False;
  if P = nil then Exit;
{$IFDEF RAD6}
  { a C++Builder project: the .res (its .rc beside it) in RESFILES, FILELIST }
  if P.IsCpp then
  begin
    if not FileExistsU(FileName) then Exit;
    Rel := ExtractRelativePath(IncludeTrailingPathDelimiter(P.Dir), ExpandPathU(FileName));
    P.AddCppRes(ChangeFileExt(Rel, '.res'));
    RefreshProjectTree;
    OtaProjectFileChanged(FileName, True);
    Result := True;
    Exit;
  end;
{$ENDIF}
  if not ProjectSourceName(P, FileName, Rel) then Exit;
  Src := SourceOf(P.FileName);
  Old := Src;
  Result := DprAddResScript(Src, ChangeFileExt(Rel, '.res'), Rel);
  if Result and (Src <> Old) then
  begin
    ProjectSourceChangedOf(P, Src);
    OtaProjectFileChanged(FileName, True);
  end;
end;

{ a unit out of the active project (its file stays): its entry and its form's CreateForm }
procedure TAppBuilder.RemoveProjectUnit(U: TProjectUnit);
begin
  RemoveProjectUnitOf(FProject, U);
end;

{ ... out of P, the project U is a unit of; a resource script (TProjectResScript): its $R }
procedure TAppBuilder.RemoveProjectUnitOf(P: TSdProject; U: TProjectUnit);
var
  Src, UnitName, FormName, FileName: string;
begin
  if (P = nil) or (U = nil) then
    Exit;
  UnitName := U.Name; // U goes when the source is parsed again
  FormName := U.FormName;
  FileName := U.FileName;
{$IFDEF RAD6}
  { a C++Builder project: the unit's entries leave the .bpr (the main source
    stays - the program's name and WinMain are its) }
  if P.IsCpp then
  begin
    if U is TProjectResScript then
    begin
      P.RemoveCppRes(TProjectResScript(U).RelRes);
      RefreshProjectTree;
      OtaProjectFileChanged(FileName, False);
      Exit;
    end;
    if SameText(ExtractFileName(FileName), ExtractFileName(P.CppMacro('MAINSOURCE'))) then Exit;
    P.RemoveCppFile(ExtractRelativePath(IncludeTrailingPathDelimiter(P.Dir), FileName));
    RefreshProjectTree;
    OtaProjectFileChanged(FileName, False);
    Exit;
  end;
{$ENDIF}
  Src := SourceOf(P.FileName);
  if U is TProjectResScript then
    DprRemoveResScript(Src, TProjectResScript(U).RelRc)
  else
  begin
    DprRemoveUnit(Src, UnitName);
    if FormName <> '' then
      DprRemoveCreateForm(Src, FormName);
  end;
  ProjectSourceChangedOf(P, Src);
  OtaProjectFileChanged(FileName, False);
end;

function TAppBuilder.ConfirmRemoveFrom(P: TSdProject; const What: string): Boolean;
begin
  Result := MessageBox(Handle, PChar(Format('Remove %s from %s?', [What, ExtractFileName(P.FileName)])), 'Confirm',
    MB_YESNO or MB_ICONQUESTION) = IDYES;
end;

{ the Project Manager's Save on a project (Delphi's TStdProjectContainer.SaveProject, the project
  active or not): its modified pages - its project file, its units, its resources' - and its
  options }
function TAppBuilder.SaveProject(P: TSdProject): Boolean;
var
  I: Integer;
  D: TWinControl;
  F: string;
  L: TList;
begin
  Result := True;
  L := TList.Create;
  try
    for I := 0 to AllDocCount - 1 do
    begin
      D := AllDoc(I);
      if not DocModified(D) then
        Continue;
      if D is TSdResPage then
      begin
        if SameText(TSdResPage(D).ProjectFile, P.FileName) then
          L.Add(D);
        Continue;
      end;
      if TEditorPage(D).FormOwner <> nil then
        F := TEditorPage(D).FormOwner.FileName
      else
        F := TEditorPage(D).FileName;
      if SameText(F, P.FileName) or (P.FindUnit(F) <> nil) or (P.FindResScript(F) <> nil) then
        L.Add(D);
    end;
    for I := 0 to L.Count - 1 do
      if DocOpen(TWinControl(L[I])) and DocModified(TWinControl(L[I])) and not SaveDoc(TWinControl(L[I])) then
        Result := False;
  finally
    L.Free;
  end;
  if not SaveProjectOptions(P) then
    Result := False;
end;

function TAppBuilder.SaveProjectOptions(P: TSdProject): Boolean;
begin
  Result := True;
  try
{$IFDEF RAD6}
    { a C++Builder project: the packages of the components its forms have }
    if P.IsCpp then SyncCppPackages(P);
{$ENDIF}
    P.SaveOptions;
  except
    { the .dof or the .cfg (EInOutError), or the icon of the .res }
    on E: Exception do
    begin
      OptionsNotSaved(Self, E);
      Result := False;
    end;
  end;
end;

function TAppBuilder.AskSaveProject(const FileName: string): Integer;
begin
  Result := MessageBox(Handle, PChar(Format('Save changes to project %s?', [ChangeFileExt(ExtractFileName(FileName),
    '')])), 'Confirm', MB_YESNOCANCEL or MB_ICONQUESTION);
end;

function TAppBuilder.ConfirmSaveOptions(P: TSdProject): Boolean;
begin
  Result := True;
  if (P = nil) or not P.OptionsModified then
    Exit;
  case AskSaveProject(P.FileName) of
    IDYES:
      Result := SaveProjectOptions(P);
    IDNO: ;
  else
    Result := False;
  end;
end;

{ a project's source in the code editor (Project | View Source, the Project Manager's) }
procedure TAppBuilder.ViewProjectSource(P: TSdProject);
var
  Page: TEditorPage;
  Main: string;
{$IFDEF RAD6}
  I: Integer;
{$ENDIF}
begin
  if P = nil then Exit;
  Main := P.FileName;
{$IFDEF RAD6}
  { a C++Builder project: Project | View Source shows its main source, the .cpp the .bpr's
    MAINSOURCE names (the .bpr itself is XML), else its first C++ source }
  if P.IsCpp then
  begin
    Main := P.CppMacro('MAINSOURCE');
    if Main <> '' then Main := ExpandFileName(ExtractFilePath(P.FileName) + Main);
    if (Main = '') or not FileExistsU(Main) then
    begin
      Main := '';
      for I := 0 to P.UnitCount - 1 do
        if IsCppSource(P.Units[I].FileName) then
        begin
          Main := P.Units[I].FileName;
          Break;
        end;
    end;
    if Main = '' then Main := P.FileName;
  end;
{$ENDIF}
  Page := OpenFile(Main, True);
  if Page <> nil then Page.ShowDesign(False);
end;

procedure TAppBuilder.ActProject(Sender: TObject);
var
  I, Idx: Integer;
  L: TStringList;
begin
  { Options without a project: the default options, as Delphi 6's }
  if Sender = ProjectOptionsCommand then
  begin
    ShowProjectOptions(0);
    Exit;
  end;
  if FProject = nil then
    Exit;
  if Sender = ProjectAddCommand then
  begin
    L := TStringList.Create;
    try
{$IFDEF RAD6}
      { a C++Builder project takes C++ sources }
      if FProject.IsCpp then
      begin
        if not BrowseFiles('Add to Project',
          'C++ source (*.cpp;*.c;*.cc;*.cxx)|*.cpp;*.c;*.cc;*.cxx|Resource script (*.rc)|*.rc|All files (*.*)|*.*', L,
          FProject.Dir) then Exit;
      end
      else
{$ENDIF}
      if not BrowseFiles('Add to Project', 'Delphi unit (*.pas)|*.pas|Resource script (*.rc)|*.rc', L,
        FProject.Dir) then
        Exit;
      for I := 0 to L.Count - 1 do
        AddFileToProject(L[I]);
    finally
      L.Free;
    end;
  end
  else if Sender = ProjectRemoveCommand then
  begin
    { the units, then the resource scripts by their file names }
    L := TStringList.Create;
    try
      for I := 0 to FProject.UnitCount - 1 do
        L.AddObject(FProject.Units[I].Name, FProject.Units[I]);
      for I := 0 to FProject.ResScriptCount - 1 do
        L.AddObject(FProject.ResScripts[I].Name, FProject.ResScripts[I]);
      Idx := 0;
      if FProjView.SelectedUnit <> nil then
        Idx := L.IndexOfObject(FProjView.SelectedUnit);
      if (L.Count > 0) and ListDialog(Self, 'Remove From Project', L, Idx) then
        RemoveProjectUnit(TProjectUnit(L.Objects[Idx]));
    finally
      L.Free;
    end;
  end
  else if Sender = ProjectViewSourceCommand then
    ViewProjectSource(FProject)
  else if Sender = ProjectCompileCommand then
    DoCompile(False, False, False)
  else if Sender = ProjectBuildCommand then
    DoCompile(True, False, False)
  else if (Sender = ProjectCompileAllCommand) or (Sender = ProjectBuildAllCommand) then
    CompileAllProjects(Sender = ProjectBuildAllCommand)
  else if Sender = ProjectSyntaxCommand then
    DoCompile(False, False, True)
  else if Sender = aProjectMetrics then
    MetricsRun(Self, False)
  else if Sender = aCheckSpelling then
    CheckProjectSpelling
  else if Sender = aUnitDependencies then
    ShowUnitDependencies
  else if Sender = ProjectInformationCommand then
    ShowProjectInfo
  else if Sender = aInstallPackage then
    FPkgs.Install(FProject)
  else if Sender = aUninstallPackage then
    FPkgs.Uninstall(FProject)
  else if Sender = aBuildAllConfigs then
    BuildAllConfigsOf(FProject)
  else if Sender = aBuildConfigManager then
    ShowBuildConfigs(FProject);
end;

{ the lists of a project's build configurations - the Project menu's Build Configuration and the status bar's
  (P the active project), the Project Manager's (P the project of the node chosen): P's configurations, the
  active one checked. They share their actions (BuildConfigActions; FBuildConfigFile: P's file, which choosing
  one acts on): the menu that opens gets the items - kept where they are the same (SyncDataItems) -, the others
  lose them and are made again when they open }
procedure TAppBuilder.UpdateBuildConfigItems(Menu: TMenuItem; P: TSdProject);
var
  L: TStringList;
  I: Integer;
  Active: string;
  Items: TDataItems;
begin
  if Menu <> miBuildConfigs then
    ClearDataItems(miBuildConfigs, BuildConfigActions);
  if Menu <> FProjView.pmProjConfigs then
    ClearDataItems(FProjView.pmProjConfigs, BuildConfigActions);
  if Menu <> StatusConfigMenu.Items then
    ClearDataItems(StatusConfigMenu.Items, BuildConfigActions);
  FBuildConfigFile := '';
  if P <> nil then
  begin
    FBuildConfigFile := P.FileName;
    Active := ActiveBuildConfig(P);
    L := TStringList.Create;
    try
      BuildConfigNames(P, L);
      for I := 0 to L.Count - 1 do
        AddDataItem(Items, UINoAccel(L[I]), L[I], I, BuildConfigExecute, L[I] = Active, not FCompiler.Running);
    finally
      L.Free;
    end;
  end;
  SyncDataItems([Menu], 0, BuildConfigActions, Items);
end;

procedure TAppBuilder.BuildConfigExecute(Sender: TObject);
var
  S: string;
begin
  { a copy of the name: activating makes the Project Manager's tree anew }
  S := TAction(Sender).Hint;
  ActivateBuildConfigOf(FGroup.LoadedProjectOf(FBuildConfigFile), S);
end;

{ the project I of the group: the one loaded, else one read from its file (Temp: the caller frees it) - a
  project closed in the group (IOTAModule.CloseModule) too; nil when it cannot be read (said) }
function TAppBuilder.GroupProject(I: Integer; out Temp: Boolean): TSdProject;
begin
  Result := FGroup.Project(I);
  Temp := Result = nil;
  if Temp then
    Result := LoadProjectOrSay(FGroup.Projects[I]);
end;

{ Name becomes the active configuration of P (a project of the group, or a package beside it) - not while
  a compile reads the options; code insight takes its conditional defines, the Project Manager shows it,
  the status bar names it }
procedure TAppBuilder.ActivateBuildConfigOf(P: TSdProject; const Name: string);
begin
  if (P = nil) or CompileBusy then
    Exit;
  try
    ActivateBuildConfig(P, Name);
  except
    on E: EInOutError do
      OptionsNotSaved(Self, E);
  end;
  BuildConfigChanged;
  StatusBar.Panels[spMessage].Text := Format('Build configuration of %s: %s', [ExtractFileName(P.FileName),
    ActiveBuildConfig(P)]);
end;

{ Project | Configuration Manager and the Project Manager's: the configurations of P; code insight takes
  the conditional defines of one activated, the Project Manager names it }
procedure TAppBuilder.ShowBuildConfigs(P: TSdProject);
var
  Old: string;
begin
  if (P = nil) or CompileBusy then
    Exit;
  Old := ActiveBuildConfig(P);
  BuildConfigsDialog(Self, P);
  if Old <> ActiveBuildConfig(P) then
    BuildConfigChanged
  else
    RefreshProjectTree;
end;

{ a project's active build configuration changed: code insight takes its conditional defines and search
  path (when it is the project code insight works for), the Project Manager names it }
procedure TAppBuilder.BuildConfigChanged;
begin
  ConfigureCodeInsight;
  RefreshProjectTree;
end;

{ a project File | New made (New Application, a project of one file, a project template of the
  repository), opened as FNewProjectMode says, for Platform; its Target Windows written into its .dof
  (TSdProject.InitNewProject); with Environment Options | Preferences | New projects get Debug and Release
  configurations it gets them }
procedure TAppBuilder.OpenNewProject(const FileName: string; Platform: TSdPlatform);
var
  P: TSdProject;
begin
  OpenProject(FileName, FNewProjectMode);
  P := FGroup.LoadedProjectOf(FileName);
  if P = nil then
    Exit;
  try
    if Platform <> spWin32 then
      P.SetPlatform(Platform);
    P.InitNewProject;
    if EnvOptions.NewProjectConfigs then
      AddDebugAndRelease(P);
  except
    on E: EInOutError do
      OptionsNotSaved(Self, E);
  end;
  { the code insight of the platform's units, its program's name at the project and in the title bar }
  if EnvOptions.NewProjectConfigs or (Platform <> spWin32) then
    BuildConfigChanged;
  if Platform <> spWin32 then
    UpdateCaption;
end;

{ Build All Configurations - of the Project menu (the active project) and of the Project Manager (the
  project of the node chosen): P built in each of its configurations - the active one last, so that the
  units are its own afterwards -, the active one active again at the end. It stops at the first build
  that fails, whose messages stay in Messages. The switches change no option of the user's: a project
  that was not modified is saved again at the end, with the folders' records the builds made }
function TAppBuilder.BuildAllConfigsOf(P: TSdProject): Boolean;
var
  L: TStringList;
  I: Integer;
  Active, Failed: string;
  Batch, WasModified: Boolean;
begin
  Result := False;
  if (P = nil) or CompileBusy then
    Exit;
  Failed := '';
  Active := ActiveBuildConfig(P);
  WasModified := P.OptionsModified;
  L := TStringList.Create;
  try
    BuildConfigNames(P, L);
    L.Delete(L.IndexOf(Active));
    L.Add(Active);
    Batch := BeginCompileBatch(L.Count);
    try
      try
        for I := 0 to L.Count - 1 do
        begin
          ActivateBuildConfig(P, L[I]);
          Result := CompileProject(P, True, False, False, False);
          if not Result then
          begin
            Failed := L[I];
            Break;
          end;
        end;
      finally
        EndCompileBatch(Batch);
        ActivateBuildConfig(P, Active);
        if not WasModified then
          P.SaveOptions;
      end;
    except
      on E: EInOutError do
      begin
        Result := False;
        OptionsNotSaved(Self, E);
      end;
    end;
    if Result then
    begin
      StatusBar.Panels[spMessage].Text := Format('Built %s in %d build configurations.', [ExtractFileName(P.FileName),
        L.Count]);
      CompileBatchSucceeded(Batch, 'Build All Configurations', Format('%s was built in each of its %d build configurations ' +
        'without errors.', [ExtractFileName(P.FileName), L.Count]));
    end
    else if Failed <> '' then
      StatusBar.Panels[spMessage].Text := Format('The build of %s failed in the configuration %s.',
        [ExtractFileName(P.FileName), Failed]);
  finally
    L.Free;
  end;
end;

{ Project | Options (and Component | Install Packages: its Packages page); without a project
  the default options }
procedure TAppBuilder.ShowProjectOptions(Page: Integer);
begin
  ShowProjectOptionsOf(FProject, Page);
end;

{$IFDEF RAD6}
{ a C++Builder project's main source: the .cpp the .bpr's MAINSOURCE names, else its first C++ source,
  else the .bpr (ViewProjectSource and the Options dialog's Forms and Application pages edit it) }
function CppMainFileOf(P: TSdProject): string;
var
  I: Integer;
begin
  Result := P.CppMacro('MAINSOURCE');
  if Result <> '' then Result := ExpandFileName(ExtractFilePath(P.FileName) + Result);
  if (Result = '') or not FileExistsU(Result) then
  begin
    Result := '';
    for I := 0 to P.UnitCount - 1 do
      if IsCppSource(P.Units[I].FileName) then
      begin
        Result := P.Units[I].FileName;
        Break;
      end;
  end;
  if Result = '' then Result := P.FileName;
end;
{$ENDIF}

{ the options of P, a project of the group - the active one, or another (the Project Manager's
  Options, an expert's IOTAProjectOptions.EditOptions); nil: the default options }
procedure TAppBuilder.ShowProjectOptionsOf(P: TSdProject; Page: Integer);
var
  Src, Old, OldVersion: string;
  Cpp: Boolean;
begin
  Cpp := (P <> nil) and P.IsCpp;
{$IFDEF RAD6}
  { a C++Builder project shows the same pages as a Delphi one; its options that the .bpr keeps as
    macros are put into the in-memory options first and taken back after OK }
  if Cpp then SeedCppOptions(P);
{$ENDIF}
  { Version Info shows the version resource the program gets (an expert may have changed it) - not while
    a change made there waits for the .res (TSdProject.VersionPending); a compile keeps the one the .res has }
  if P <> nil then
    try
      VersionInfoFromRes(P);
    except
      on EInOutError do;
    end;
  OldVersion := VersionOptionsText(P);
  { a C++Builder project's main source (the .bpr's MAINSOURCE): the Forms and Application pages
    edit it - the CreateForm calls, Application->Title and Application->HelpFile }
  if Cpp then
    Src := SourceOf(CppMainFileOf(P))
  else if P <> nil then
    Src := SourceOf(P.FileName)
  else
    Src := '';
  Old := Src;
  if not ProjectOptionsDialog(Self, P, Page, Src) then
  begin
    { Packages | Edit: the package opens as File | Open opens it (Delphi's TPackageInstall.
      EditButtonClick: beside an open group) }
    if PackageToEdit <> '' then
      OpenProject(PackageToEdit);
  end
  else if P <> nil then
  begin
    { the .res takes the version with the options, when the project is saved or compiled }
    if VersionOptionsText(P) <> OldVersion then
    if VersionOptionsText(P) <> OldVersion then
      P.VersionChanged;
    if Cpp then
    begin
{$IFDEF RAD6}
      if Src <> Old then SetSourceOf(CppMainFileOf(P), Src);
      SyncCppOptions(P);
{$ENDIF}
    end
    { the Forms page edits the Application.CreateForm lines of the project source }
    else if Src <> Old then
      SetProjectSourceOf(P, Src);
    ConfigureCodeInsight;
    RefreshProjectTree; // the target platform is shown at the project
    UpdateCaption; // ... and in the title bar
    UpdateProgramIcons; // Application | Icon
  end;
end;

{$IFDEF RAD6}
{ S with every Old replaced by New, ignoring case }
function CppReplaceTextCI(const S, Old, New: string): string;
var
  I, N: Integer;
begin
  if Old = '' then
  begin
    Result := S;
    Exit;
  end;
  Result := '';
  I := 1;
  N := Length(S) - Length(Old) + 1;
  while I <= N do
    if SameText(Copy(S, I, Length(Old)), Old) then
    begin
      Result := Result + New;
      Inc(I, Length(Old));
    end
    else
    begin
      Result := Result + S[I];
      Inc(I);
    end;
  if I <= Length(S) then Result := Result + Copy(S, I, Length(S) - I + 1);
end;

{ the SPARELIBS macro with Lib added when it does not name it yet }
function CppSpareLibsWith(const Libs, Lib: string): string;
var
  L: TStringList;
  I: Integer;
begin
  Result := Libs;
  { the list's names one by one: "dsnap.lib" is not in it by "webdsnap.lib" }
  L := TStringList.Create;
  try
    L.Text := StringReplace(Trim(Libs), ' ', #13#10, [rfReplaceAll]);
    for I := 0 to L.Count - 1 do
      if SameText(Trim(L[I]), Lib) then Exit;
  finally
    L.Free;
  end;
  if Trim(Result) <> '' then Result := Trim(Result) + ' ';
  Result := Result + Lib;
end;

{ whether the .bpr links the C++ RTL as a DLL (cc3260mt.dll through cp32mti.lib,
  or for a console program cc3260.dll through cw32mti.lib) }
function CppHasDynamicRtl(P: TSdProject): Boolean;
var
  Libs, Defs: string;
begin
  Libs := UpperCase(P.CppMacro('ALLLIB'));
  Defs := UpperCase(P.CppMacro('SYSDEFINES'));
  Result := (Pos('CP32MTI.LIB', Libs) > 0) or (Pos('CW32MTI.LIB', Libs) > 0) or
    (Pos('_RTLDLL', Defs) > 0);
  { a .bpr that keeps neither: C++Builder's default is the dynamic RTL }
  if (Libs = '') and (Defs = '') then Result := True;
end;

{ whether the linker searches the debug libraries ($(BCB)\lib\debug, or the root's own) }
function CppHasDebugLibraries(P: TSdProject; const Root: string): Boolean;
var
  S: string;
begin
  S := UpperCase(P.CppMacro('LIBPATH'));
  Result := (Pos('$(BCB)\LIB\DEBUG', S) > 0) or
    ((Root <> '') and (Pos(UpperCase(Root + 'lib\debug'), S) > 0));
end;

{ the values the .bpr keeps as macros, into the in-memory options the dialog shows }
procedure TAppBuilder.SeedCppOptions(P: TSdProject);
begin
  P.SetOptStr('Directories', 'IncludePath', P.CppMacro('INCLUDEPATH'));
  P.SetOptStr('Directories', 'LibraryPath', P.CppMacro('LIBPATH'));
  P.SetOptStr('Directories', 'Conditionals', P.CppMacro('USERDEFINES'));
  P.SetOptStr('Directories', 'Packages', P.CppMacro('PACKAGES'));
  P.SetOptInt('Directories', 'UsePackages', Ord(Trim(P.CppMacro('PACKAGES')) <> ''));
  P.SetOptInt('Linker', 'UseDynamicRTL', Ord(CppHasDynamicRtl(P)));
  P.SetOptInt('Linker', 'UseDebugLibraries', Ord(CppHasDebugLibraries(P, DelphiRoot)));
end;

{ the runtime packages' and Linking switches into the .bpr: PACKAGES and
  USEPACKAGES, _RTLDLL, cp32mti.lib against cp32mt.lib, Memmgr.Lib,
  SPARELIBS (rtl.lib and vcl.lib when no packages), and the debug library
  path - so Use dynamic RTL off and Build with runtime packages off links
  the RTL and the VCL statically, as C++Builder's own Project Options do }
procedure TAppBuilder.SyncCppLinking(P: TSdProject; Dynamic, Packages, Debug: Boolean);
var
  Libs, Obj, Spare, U: string;
  VclProgram, Changed: Boolean;
begin
  { the program's kind: c0w32.obj (VCL EXE) or c0d32.obj (VCL DLL) }
  Obj := P.CppMacro('ALLOBJ');
  VclProgram := (Pos('C0W32.OBJ', UpperCase(Obj)) > 0) or
    (Pos('C0D32.OBJ', UpperCase(Obj)) > 0);
  { without runtime packages bpr2mak links SPARELIBS only when ALLLIB names it:
    rtl.lib is what brings SYSTEM.OBJ, vcl.lib the VCL }
  if VclProgram and not Packages then
  begin
    Spare := P.CppMacro('SPARELIBS');
    Spare := CppSpareLibsWith(Spare, 'rtl.lib');
    Spare := CppSpareLibsWith(Spare, 'vcl.lib');
    if Spare <> P.CppMacro('SPARELIBS') then P.SetCppMacro('SPARELIBS', Spare);
  end;
  { cp32mti.lib imports cc3260mt.dll; cp32mt.lib is the static C++ RTL (a console
    program's cw32mti.lib and cw32mt.lib likewise) }
  Libs := P.CppMacro('ALLLIB');
  if Dynamic then
  begin
    Libs := CppReplaceTextCI(Libs, 'cp32mt.lib', 'cp32mti.lib');
    Libs := CppReplaceTextCI(Libs, 'cw32mt.lib', 'cw32mti.lib');
  end
  else
  begin
    Libs := CppReplaceTextCI(Libs, 'cp32mti.lib', 'cp32mt.lib');
    Libs := CppReplaceTextCI(Libs, 'cw32mti.lib', 'cw32mt.lib');
  end;
  if VclProgram and not Packages then
  begin
    if Pos('$(SPARELIBS)', UpperCase(Libs)) = 0 then
      if Pos('IMPORT32.LIB', UpperCase(Libs)) > 0 then
        Libs := CppReplaceTextCI(Libs, 'import32.lib', '$(SPARELIBS) import32.lib')
      else
        Libs := Trim(Libs + ' $(SPARELIBS)');
  end
  else if Pos('$(SPARELIBS)', UpperCase(Libs)) > 0 then
  begin
    Libs := CppReplaceTextCI(Libs, '$(SPARELIBS) ', '');
    Libs := CppReplaceTextCI(Libs, ' $(SPARELIBS)', '');
    while Pos('  ', Libs) > 0 do Libs := CppReplaceTextCI(Libs, '  ', ' ');
    Libs := Trim(Libs);
  end;
  if Libs <> P.CppMacro('ALLLIB') then P.SetCppMacro('ALLLIB', Libs);
  { Memmgr.Lib is the dynamic RTL's memory manager; the static RTL has its own }
  if VclProgram then
  begin
    if Dynamic then
    begin
      if Pos('MEMMGR.LIB', UpperCase(Obj)) = 0 then
      begin
        if Pos('$(PACKAGES)', Obj) > 0 then
          Obj := CppReplaceTextCI(Obj, '$(PACKAGES)', '$(PACKAGES) Memmgr.Lib')
        else if Pos('SYSINIT.OBJ', UpperCase(Obj)) > 0 then
          Obj := CppReplaceTextCI(Obj, 'sysinit.obj', 'Memmgr.Lib sysinit.obj')
        else
          Obj := CppReplaceTextCI(Obj, '$(OBJFILES)', 'Memmgr.Lib $(OBJFILES)');
      end;
    end
    else if Pos('MEMMGR.LIB', UpperCase(Obj)) > 0 then
    begin
      Obj := CppReplaceTextCI(Obj, 'Memmgr.Lib ', '');
      Obj := CppReplaceTextCI(Obj, ' Memmgr.Lib', '');
      while Pos('  ', Obj) > 0 do Obj := CppReplaceTextCI(Obj, '  ', ' ');
      Obj := Trim(Obj);
    end;
    if Obj <> P.CppMacro('ALLOBJ') then P.SetCppMacro('ALLOBJ', Obj);
  end;
  { Use debug libraries: the linker searches $(BCB)\lib\debug, not \release }
  Libs := P.CppMacro('LIBPATH');
  U := UpperCase(Libs);
  if Debug then
  begin
    Changed := False;
    if Pos('$(BCB)\LIB\RELEASE', U) > 0 then
    begin
      Libs := CppReplaceTextCI(Libs, '$(BCB)\lib\release', '$(BCB)\lib\debug');
      Changed := True;
    end;
    if (DelphiRoot <> '') and (Pos(UpperCase(DelphiRoot + 'lib\release'), U) > 0) then
    begin
      Libs := CppReplaceTextCI(Libs, DelphiRoot + 'lib\release', DelphiRoot + 'lib\debug');
      Changed := True;
    end;
    if not Changed and (Pos('$(BCB)\LIB\DEBUG', U) = 0) and
      ((DelphiRoot = '') or (Pos(UpperCase(DelphiRoot + 'lib\debug'), U) = 0)) then
      Libs := '$(BCB)\lib\debug;' + Libs;
  end
  else
  begin
    Changed := False;
    if Pos('$(BCB)\LIB\DEBUG', U) > 0 then
    begin
      Libs := CppReplaceTextCI(Libs, '$(BCB)\lib\debug', '$(BCB)\lib\release');
      Changed := True;
    end;
    if (DelphiRoot <> '') and (Pos(UpperCase(DelphiRoot + 'lib\debug'), U) > 0) then
    begin
      Libs := CppReplaceTextCI(Libs, DelphiRoot + 'lib\debug', DelphiRoot + 'lib\release');
      Changed := True;
    end;
    if not Changed and (Libs = '') then
      Libs := '$(BCB)\lib\obj;$(BCB)\lib\release'
    else if not Changed and (Pos('$(BCB)\LIB\RELEASE', U) = 0) and
      ((DelphiRoot = '') or (Pos(UpperCase(DelphiRoot + 'lib\release'), U) = 0)) and
      (Pos('$(BCB)\LIB\OBJ', U) > 0) then
      Libs := Libs + ';$(BCB)\lib\release';
  end;
  if Libs <> P.CppMacro('LIBPATH') then P.SetCppMacro('LIBPATH', Libs);
end;

{ ... and back: the four macros, the Linking switches and the runtime packages' switch }
procedure TAppBuilder.SyncCppOptions(P: TSdProject);
var
  S: string;
  Use, Dynamic, DebugLibs: Boolean;
begin
  S := P.OptStr('Directories', 'IncludePath', '');
  if S <> P.CppMacro('INCLUDEPATH') then P.SetCppMacro('INCLUDEPATH', S);
  S := P.OptStr('Directories', 'LibraryPath', '');
  if S <> P.CppMacro('LIBPATH') then P.SetCppMacro('LIBPATH', S);
  S := P.OptStr('Directories', 'Conditionals', '');
  if S <> P.CppMacro('USERDEFINES') then P.SetCppMacro('USERDEFINES', S);
  Use := P.OptInt('Directories', 'UsePackages', 0) <> 0;
  Dynamic := P.OptInt('Linker', 'UseDynamicRTL', 1) <> 0;
  DebugLibs := P.OptInt('Linker', 'UseDebugLibraries', 0) <> 0;
  S := Trim(P.OptStr('Directories', 'Packages', ''));
  if not Use then S := '';
  if S <> P.CppMacro('PACKAGES') then P.SetCppMacro('PACKAGES', S);
  SyncCppDefine(P, 'USEPACKAGES', Use);
  SyncCppDefine(P, '_RTLDLL', Dynamic);
  SyncCppLinking(P, Dynamic, Use, DebugLibs);
end;

{ the ;-separated SYSDEFINES of the .bpr, with Name added or taken out }
procedure TAppBuilder.SyncCppDefine(P: TSdProject; const Name: string; Add: Boolean);
var
  Defs, S, Item: string;
  I, J: Integer;
  Found: Boolean;
begin
  Defs := P.CppMacro('SYSDEFINES');
  S := '';
  Found := False;
  I := 1;
  while I <= Length(Defs) do
  begin
    while (I <= Length(Defs)) and (Defs[I] = ';') do Inc(I);
    J := I;
    while (J <= Length(Defs)) and (Defs[J] <> ';') do Inc(J);
    Item := Trim(Copy(Defs, I, J - I));
    if SameText(Item, Name) then Found := True
    else if Item <> '' then S := S + Item + ';';
    I := J;
  end;
  if Add and not Found then S := S + Name + ';';
  if (S <> '') and (S[Length(S)] = ';') then SetLength(S, Length(S) - 1);
  if S <> Defs then P.SetCppMacro('SYSDEFINES', S);
end;

{ the folders a C++ unit's header is looked for in: the project's, the project's
  INCLUDEPATH, Environment Options' C++ include path, C++Builder's own include folders }
procedure TAppBuilder.CppIncludeDirs(P: TSdProject; Dirs: TStrings);
var
  Base: string;

  procedure AddPaths(const Paths: string);
  var
    S: string;
  begin
    S := StringReplace(Paths, '$(BCB)', ExcludeTrailingPathDelimiter(DelphiRoot),
      [rfReplaceAll, rfIgnoreCase]);
    AddPathList(Dirs, S, Base);
  end;

begin
  Dirs.Clear;
  Base := '';
  if P <> nil then
  begin
    Base := ExtractFilePath(P.FileName);
    if Base <> '' then Dirs.Add(ExcludeTrailingPathDelimiter(Base));
    AddPaths(P.CppMacro('INCLUDEPATH'));
  end;
  AddPaths(EnvOptions.CppIncludePath);
  AddPaths('$(BCB)\include;$(BCB)\include\vcl');
end;

{ The run-time packages of the C++Builder classes the project's sources include: a
  TChart brings Chart.hpp in, and Chart lives in tee.bpi, so PACKAGES gets tee.bpi and
  SPARELIBS tee.lib - as C++Builder 6's IDE does when the component is put on a form.
  Without which the link stops at "Unresolved external 'Chart::TChart::'". Read at
  every build and save: a project made before gets its packages too. }
procedure TAppBuilder.SyncCppPackages(P: TSdProject);
var
  Names, Files, Map, Dirs, Req: TStringList;
  I, K, N: Integer;
  Bpi, Libs, NewLibs, Pkgs, NewPkgs, S: string;

  { the units the file includes - the editor's text when it is open, else the file's }
  procedure AddIncludesOf(const FileName: string);
  var
    L: TStringList;
    J: Integer;
  begin
    if (FileName = '') or not FileExistsU(FileName) then Exit;
    L := TStringList.Create;
    try
      CppIncludedUnits(SourceOf(FileName), L);
      for J := 0 to L.Count - 1 do
        if Names.IndexOf(L[J]) < 0 then Names.Add(L[J]);
    finally
      L.Free;
    end;
  end;

  { a header of a project made before the sample components' .h were known: the unit is
    included by a .hpp the install does not have, the .h it does - corrected before its
    includes are read }
  procedure HealHeader(const FileName: string);
  var
    H, S, N: string;
    Page: TEditorPage;
  begin
    H := ChangeFileExt(FileName, '.h');
    if not FileExistsU(H) then Exit;
    Page := FindPage(FileName);
    if Page <> nil then
      Page.HealCppHeader(Dirs)
    else
    begin
      S := SourceOf(H);
      N := CppFixIncludes(S, Dirs);
      if N <> S then WriteSourceFile(H, N, SourceEncoding(H));
    end;
  end;

begin
  if (P = nil) or not P.IsCpp then Exit;
  Names := TStringList.Create;
  Files := TStringList.Create;
  Map := TStringList.Create;
  Dirs := TStringList.Create;
  try
    Names.CaseSensitive := False;
    Files.CaseSensitive := False;
    CppIncludeDirs(P, Dirs);
    for I := 0 to P.UnitCount - 1 do
    begin
      if Files.IndexOf(P.Units[I].FileName) >= 0 then Continue;
      Files.Add(P.Units[I].FileName);
      HealHeader(P.Units[I].FileName);
      AddIncludesOf(P.Units[I].FileName);
      { the form's or unit's own header, where the designer writes the includes }
      if FileExistsU(ChangeFileExt(P.Units[I].FileName, '.h')) then
        AddIncludesOf(ChangeFileExt(P.Units[I].FileName, '.h'));
      if FileExistsU(ChangeFileExt(P.Units[I].FileName, '.hpp')) then
        AddIncludesOf(ChangeFileExt(P.Units[I].FileName, '.hpp'));
    end;
    if Names.Count = 0 then Exit;
    CppRuntimePackageUnits(Map);
    Pkgs := P.CppMacro('PACKAGES');
    Libs := P.CppMacro('SPARELIBS');
    NewPkgs := Pkgs;
    NewLibs := Libs;
    for I := 0 to Names.Count - 1 do
    begin
      K := Map.IndexOfName(Names[I]);
      if K < 0 then Continue;
      Bpi := ValueFromIndex(Map, K);
      NewLibs := CppSpareLibsWith(NewLibs, ChangeFileExt(Bpi, '.lib'));
      if Trim(Pkgs) <> '' then NewPkgs := CppSpareLibsWith(NewPkgs, Bpi);
    end;
    { the packages those need themselves: webdsnap imports WebConst from inet, which its
      inetdb requirement brings - as C++Builder's IDE links them too }
    if (Trim(Pkgs) <> '') and (NewPkgs <> '') then
    begin
      Req := TStringList.Create;
      try
        Req.Text := StringReplace(NewPkgs, ' ', #13#10, [rfReplaceAll]);
        N := Req.Count;
        CppAddRequiredPackages(Req);
        for I := N to Req.Count - 1 do
          NewLibs := CppSpareLibsWith(NewLibs, ChangeFileExt(Req[I], '.lib'));
        if Req.Count > N then
        begin
          S := '';
          for I := 0 to Req.Count - 1 do
            if Trim(Req[I]) <> '' then S := S + Trim(Req[I]) + ' ';
          NewPkgs := Trim(S);
        end;
      finally
        Req.Free;
      end;
    end
    else if Trim(NewLibs) <> '' then
    begin
      { linked statically, the .lib of a package brings its own requirements' .lib: bcbsmp.lib's
        TCDirectoryOutline is built on vclx's Outline, so vclx.lib goes beside it }
      Req := TStringList.Create;
      try
        Req.Text := StringReplace(NewLibs, ' ', #13#10, [rfReplaceAll]);
        for I := 0 to Req.Count - 1 do
          if SameText(ExtractFileExt(Trim(Req[I])), '.lib') then
            Req[I] := ChangeFileExt(Trim(Req[I]), '.bpi')
          else
            Req[I] := '';
        N := Req.Count;
        CppAddRequiredPackages(Req);
        for I := N to Req.Count - 1 do
          if Trim(Req[I]) <> '' then
            NewLibs := CppSpareLibsWith(NewLibs, ChangeFileExt(Trim(Req[I]), '.lib'));
      finally
        Req.Free;
      end;
    end;
    if NewPkgs <> Pkgs then P.SetCppMacro('PACKAGES', NewPkgs);
    if NewLibs <> Libs then P.SetCppMacro('SPARELIBS', NewLibs);
  finally
    Map.Free;
    Files.Free;
    Names.Free;
    Dirs.Free;
  end;
end;
{$ENDIF}

{ The program Run starts: the project's own, or for a library or package the host application
  of Run | Parameters (asked for before anything is compiled) }
function TAppBuilder.RunTarget(var Exe: string): Boolean;
var
  Kind: string;
begin
  Exe := FProject.OptStr('Parameters', 'HostApplication', '');
  Result := (Exe <> '') or not(FProject.IsLibrary or FProject.IsPackage);
  if not Result then
  begin
    if FProject.IsPackage then
      Kind := 'package'
    else
      Kind := 'library';
    MessageBox(Handle, PChar(Format('Cannot run a %s project without a host application (Run | Parameters).',
      [Kind])), AppTitle, MB_OK or MB_ICONINFORMATION);
  end
  else if Exe = '' then
    Exe := FProject.ExeName;
end;

{ the program Exe (project P's or its host application) started as P's Run | Parameters say - its parameters, its
  folder, the project's environment (Env: another environment block) -, without the debugger; Process: its handle (the
  caller closes it). A program that asks for administrator rights in its manifest gets Windows' question
  (ShellExecuteEx); one with an environment of its own is made by CreateProcess - Hidden: without a window of a
  console; Dir: the folder it starts in (else Run | Parameters'). Says why when it cannot start }
function TAppBuilder.StartProgram(P: TSdProject; const Exe: string; out Process: THandle; const Env: string = '';
  Hidden: Boolean = False; const Dir: string = ''): Boolean;
var
  Params, WorkDir, Block: string;
  SEI: TShellExecuteInfo;
begin
  Process := 0;
  ProgramStartInfo(P, Exe, Dir, Params, WorkDir);
  Block := Env;
  if Block = '' then
    Block := ProjectEnvironment(P);
  if Block = '' then
  begin
    FillChar(SEI, SizeOf(SEI), 0);
    SEI.cbSize := SizeOf(SEI);
    SEI.fMask := SEE_MASK_NOCLOSEPROCESS or SEE_MASK_FLAG_NO_UI;
    SEI.Wnd := Handle;
    SEI.lpVerb := 'open';
    SEI.lpFile := PChar(Exe);
    SEI.lpParameters := PChar(Params);
    SEI.lpDirectory := PChar(WorkDir);
    SEI.nShow := SW_SHOWNORMAL;
    Result := ShellExecuteEx(@SEI);
    if Result then
      Process := SEI.hProcess;
  end
  else
  begin
    { an environment of its own: CreateProcess (ShellExecute passes the IDE's) }
    Result := StartProgramWith(Exe, Params, WorkDir, Block, Hidden, Process);
  end;
  if not Result then
    MessageBox(Handle, PChar('Cannot run ' + Exe + BlockedExeHint(Exe, SysErrorMessage(GetLastError))),
      AppTitle, MB_OK or MB_ICONERROR)
  else if Process <> 0 then
    DiagStart(GetProcessId(Process), ExtractFileName(Exe));
end;

{ a Win64 program built with run-time packages finds them in RAD Studio's bin64 and the Win64 BPL output folder: they go
  onto the PATH of the IDE, which the program inherits - or the environment block made from it }
procedure TAppBuilder.ProgramStartInfo(P: TSdProject; const Exe, Dir: string; out Params, WorkDir: string);
begin
  Params := P.OptStr('Parameters', 'RunParams', '');
  if (P.Platform = spWin64) and (P.OptInt('Directories', 'UsePackages', 0) <> 0) then
  begin
    AddToPath(Win64PackageDir);
    AddToPath(ExcludeTrailingPathDelimiter(P.PackageOutputDir));
  end;
  WorkDir := Dir;
  if WorkDir = '' then
    WorkDir := P.OptStr('Parameters', 'DebugCWD', '');
  if WorkDir = '' then
    WorkDir := ExtractFilePath(Exe);
end;

{ Run | Run Without Debugging: compiles, then starts the program (or the host application) }
function TAppBuilder.RunWithoutDebugging: Boolean;
var
  Exe: string;
  Process: THandle;
begin
  Result := False;
  if IsAndroid(FProject) then
  begin
    Result := RunOnDevice(False);
    Exit;
  end;
  if (FProject = nil) or not RunTarget(Exe) or not DoCompile(False, False, False, True) then
    Exit;
  Result := StartProgram(FProject, Exe, Process);
  if Process <> 0 then
    CloseHandle(Process);
end;

{ an Android project's Run: its package built and deployed in the compile's dialog (DeployToDevice, the job's
  AfterBuild) }
function TAppBuilder.RunOnDevice(Debug: Boolean): Boolean;
var
  P: TSdProject;
begin
  P := FProject;
  Result := False;
  if P = nil then
    Exit;
  { an Android library runs in an app: built, its .aar is what an app made with Android Studio takes }
  if P.IsLibrary then
  begin
    if DoCompile(False, False, False, True) then
      MessageBox(Handle, PChar(Format('An Android library does not run by itself: an app made with Android Studio ' +
        'uses its package, %s.', [P.ExeName])), AppTitle, MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  FDeployProject := P;
  FDeployDebug := Debug;
  try
    Result := DoCompile(False, Debug, False, True) and (FProject = P);
  finally
    FDeployProject := nil;
  end;
end;

{ the device a Run goes to: adb's, and the one chosen in Run | Android Device, else the one attached }
function TAppBuilder.DeviceAdb(out Adb, Error: string): Boolean;
var
  Serial: string;
begin
  Result := False;
  Adb := AdbExe;
  if Adb = '' then
  begin
    Error := 'Android''s adb.exe was found neither on the PATH nor in the Android SDK''s platform-tools: install ' +
      'Android''s platform tools to run the program on a device';
    Exit;
  end;
  { the device chosen in Run | Android Device, else the one attached: every adb the IDE starts goes to it }
  Serial := AdbTarget(Adb, Settings.ReadString('Android', 'Device', ''), Error);
  if Serial = '' then
    Exit;
  SetEnvironmentVariable('ANDROID_SERIAL', PChar(Serial));
  Result := True;
end;

function TAppBuilder.RunDeviceSteps(P: TSdProject; Commands, Titles: TStrings): Boolean;
var
  One, Lines: TStringList;
  Dir: string;
  I: Integer;
begin
  Result := False;
  Dir := FolderArg(P.Dir);
  One := TStringList.Create;
  Lines := TStringList.Create;
  try
    for I := 0 to Commands.Count - 1 do
    begin
      if not FCompiler.Stage('Deploying:', Titles[I]) then
        Exit;
      One.Clear;
      One.Add(Commands[I]);
      if not FCompiler.RunCommands('Run on device', One, Dir, Lines) then
      begin
        FCompiler.Append(Lines, Dir);
        Exit;
      end;
    end;
    FCompiler.Append(Lines, Dir);
    Result := True;
  finally
    Lines.Free;
    One.Free;
  end;
end;

{ an Android Run's steps after its compile, in the Compiling dialog: the package installed on the device adb reaches,
  its activity started - Debug: the session attaches (TDebugController.RunAndroid) - a C++ program's Run starts the app
  normally and attaches to the running process (am start -D's wait-for-debugger is unreliable on some devices), a Pascal
  program's still uses am start -D; adb's lines are the compile's messages, a command that fails fails it; Cancel stops
  it between the steps }
function TAppBuilder.DeployToDevice: Boolean;
var
  P: TSdProject;
  Adb, Error: string;
  Commands, Titles, Lines, Dirs: TStringList;
begin
  Result := False;
  P := FDeployProject;
  Commands := TStringList.Create;
  Titles := TStringList.Create;
  Lines := TStringList.Create;
  try
    if not DeviceAdb(Adb, Error) then
    begin
      Lines.Add('Fatal: ' + Error + ' (the package is ' + P.ExeName + ')');
      FCompiler.Append(Lines, FolderArg(P.Dir));
      Exit;
    end;
    AdbRunCommands(Adb, P.ExeName, AndroidPackage(P), FDeployDebug and not P.IsCpp, Commands, Titles);
    if not RunDeviceSteps(P, Commands, Titles) then
      Exit;
    DroidProgramStarted(P.ExeName);
    FLogcatView.ProgramStarted;
    if not FDeployDebug then
    begin
      Result := True;
      Exit;
    end;
    if not FCompiler.Stage('Deploying:', 'Attaching the debugger') then
      Exit;
    FDebugProject := P;
    Dirs := TStringList.Create;
    try
      SourceSearchDirs(P, Dirs);
      Result := FDebug.RunAndroid(Adb, AndroidPackage(P), ExtractFileName(P.ExeName), Dirs, P.IsCpp);
    finally
      Dirs.Free;
    end;
  finally
    Lines.Free;
    Titles.Free;
    Commands.Free;
  end;
end;
procedure TAppBuilder.ActRun(Sender: TObject);
var
  P: TEditorPage;
  Kind: TDbgBPKind;
  Added: Boolean;
  S: string;
begin
  P := ActivePage;
  { a command given in the CPU view's disassembly keeps the keyboard there when the program
    stops (Delphi's CPU window stays active; the stop shows the source line all the same) }
  FCpuStepping := FDebug.Paused and FCpuView.DisasmFocused;
  { Edit and Continue: the code changed while the program stands applied before it runs or steps (Debugger Options |
    Apply code changes before run or step) }
  if FDebug.Paused and not FDebug.DroidActive and DebuggerOptions.ApplyOnRun and ((Sender = RunRunCommand) or (Sender = RunStepOverCommand) or
    (Sender = RunTraceIntoCommand) or (Sender = RunTraceToSourceCommand) or (Sender = RunGotoCursorCommand) or
    (Sender = RunUntilReturnCommand)) and FEnc.CodeChanged and not FEnc.Apply(True) then
    Exit;
  if Sender = RunRunCommand then
  begin
    if FDebug.Paused then
      FDebug.Resume
    else if not FDebug.Active then
      StartDebug(False);
  end
  else if Sender = RunRunNoDebugCommand then
    RunWithoutDebugging
  else if Sender = aRunProfile then
    FRun.ProfileRun(Self)
  else if Sender = RunAttachCommand then
    AttachToProcess
  else if Sender = RunDetachCommand then
    FDebug.Detach
  else if Sender = RunParametersCommand then
  begin
    { Run | Parameters; Load starts the program under the debugger, stopped at its entry }
    if (FProject <> nil) and (RunParamsDialog(Self, FProject) = rpLoad) and not FDebug.Active then
      StartDebug(True);
  end
  else if ((Sender = RunStepOverCommand) or (Sender = RunTraceIntoCommand)) and FDebug.Paused and FCpuView.DisasmFocused then
    { in the CPU view's disassembly: one machine instruction (Delphi's) }
    FDebug.StepInstruction(Sender = RunStepOverCommand)
  else if Sender = RunTraceToSourceCommand then
  begin
    if FDebug.Paused then
      FDebug.TraceToSource
    else if not FDebug.Active then
      StartDebug(True);
  end
  else if Sender = aGotoAddress then
    CpuGotoAddress(nil)
  else if Sender = RunStepOverCommand then
  begin
    if FDebug.Paused then
      FDebug.StepOver
    else if not FDebug.Active then
      StartDebug(True);
  end
  else if Sender = RunTraceIntoCommand then
  begin
    if FDebug.Paused then
      FDebug.StepInto
    else if not FDebug.Active then
      StartDebug(True);
  end
  else if Sender = RunGotoCursorCommand then
  begin
    if (P <> nil) and FDebug.Paused then
    begin
      ClearExecMarkers;
      FDebug.RunToLine(P.FileName, P.Editor.CaretLine + 1);
    end;
  end
  else if Sender = RunUntilReturnCommand then
    FDebug.StepOut
  else if Sender = RunPauseCommand then
    FDebug.Pause
  else if Sender = RunResetCommand then
    FDebug.Stop
  else if Sender = aApplyCodeChanges then
    FEnc.Apply(False)
  else if Sender = aApplyFormChanges then
    FReload.Apply
  else if Sender = aRestartRoutine then
    FEnc.RestartRoutine
  else if Sender = RunEvalModCommand then
    FDebug.EvaluateDialog(CursorExpression(P))
  else if Sender = RunAddWatchCommand then
  begin
    FDebug.AddWatch(CursorExpression(P));
    ShowBottom(BT_WATCHES);
  end
  else if Sender = RunInspectCommand then
  begin
    S := CursorExpression(P);
    if InputDialog(Self, 'Inspect', '&Expression:', S) and (Trim(S) <> '') then
      InspectExpression(Trim(S));
  end
  else if Sender = aToggleBreak then
  begin
    { in the CPU view's disassembly: an address breakpoint on the chosen instruction (Delphi's) }
    if FDebug.Paused and FCpuView.DisasmFocused then
      FDebug.ToggleAddressBreakpoint(FCpuView.SelectedAddress)
{$IFDEF RAD6}
    { the code's line, or the .h tab's line of a C++ page - its file, its editor }
    else if (P <> nil) and (P.CodeView or P.HeaderView) then
      FServices.ToggleBreakpoint(P, P.CodeEditor.CaretLine + 1);
{$ELSE}
    else if (P <> nil) and P.CodeView then
      FServices.ToggleBreakpoint(P, P.Editor.CaretLine + 1);
{$ENDIF}
  end
  else if Sender = RunShowCSIPCommand then
  begin
    if FDebug.Paused and (FDebug.ExecFile <> '') then
      FServices.OpenFileAt(FDebug.ExecFile, FDebug.ExecLine, 1);
  end
  else if (Sender = RunAddSourceBreakpointCommand) or (Sender = RunAddAddressBreakpointCommand) or (Sender = RunAddDataBreakpointCommand) or (Sender = RunAddModuleLoadBreakpointCommand) then
  begin
    if Sender = RunAddSourceBreakpointCommand then
      Kind := bkSource
    else if Sender = RunAddAddressBreakpointCommand then
      Kind := bkAddress
    else if Sender = RunAddDataBreakpointCommand then
      Kind := bkData
    else
      Kind := bkModule;
{$IFDEF RAD6}
    { the code's line, or the .h tab's line of a C++ page }
    if (P <> nil) and (P.CodeView or P.HeaderView) then
      Added := FDebug.AddBreakpointDialog(Kind, P.CodeFile, P.CodeEditor.CaretLine + 1)
{$ELSE}
    if (P <> nil) and P.CodeView then
      Added := FDebug.AddBreakpointDialog(Kind, P.FileName, P.Editor.CaretLine + 1)
{$ENDIF}
    else
      Added := FDebug.AddBreakpointDialog(Kind, '', 0);
    if Added then
      ShowBottom(BT_BREAKS);
  end
  else if Sender = RunRegisterComCommand then
    RegisterServer(False)
  else if Sender = RunUnregisterComCommand then
    RegisterServer(True)
  else if Sender = FWatchView.aWatchNew then
    FDebug.AddWatch('')
  else if Sender = FWatchView.aWatchDelete then
    FDebug.DeleteSelectedWatch;
end;

{ Component | Install Component, as in Delphi 6: the unit goes into the contains clause of an
  existing package or of a new one, which is then built and installed. Offered
  packages: the recent ones of this command, the open project when it is a package, Delphi's
  own Lib\dclusr.dpk ("Borland User Components", its default). UnitFile: the unit offered (an
  import's), else the active page's. The package opens first, as Delphi 6 opens its package
  editor: it joins the group (a group of its own when none is open) as the active project - a
  package open beside the group becomes the active project where it is -, its package editor shows
  it, and it stays open whatever the build does. }
procedure TAppBuilder.InstallComponent(const UnitFile: string);
const
  Section = 'Install Component';
var
  Info: TInstallCompInfo;
  L: TStringList;
  P: TSdProject;
  I: Integer;
begin
  L := TStringList.Create;
  try
    GetRecent(Section, L);
    if (FProject <> nil) and FProject.IsPackage then
      L.Add(FProject.FileName);
    L.Add(DelphiRoot + 'Lib\dclusr.dpk');
    for I := L.Count - 1 downto 0 do
      if not FileExists(L[I]) or (L.IndexOf(L[I]) < I) then
        L.Delete(I);
    FillChar(Info, SizeOf(Info), 0);
    if L.Count > 0 then
      Info.PackageFile := L[0];
    if UnitFile <> '' then
      Info.UnitFile := UnitFile
    else if (ActivePage <> nil) and SameText(ExtractFileExt(ActivePage.FileName), '.pas') then
      Info.UnitFile := ActivePage.FileName;
    if not InstallComponentDialog(Self, L, Info) then
      Exit;
  finally
    L.Free;
  end;
  { nothing written or opened when the package's folder takes no files (Delphi 6's Lib\dclusr.dpk
    without administrator rights) }
  if not PackageFolderWritable(Handle, Info.PackageFile) then
    Exit;
  if Info.NewPackage then
    WriteFileU(Info.PackageFile, NewFileBytes(NewPackageSource(ChangeFileExt(ExtractFileName(Info.PackageFile), ''),
      Info.Description, 'rtl,vcl')));
  AddRecent(Section, Info.PackageFile);
  { not opened or not activated (a compile runs, the file cannot be read, an expert refused it):
    OpenProject has said why. A package open beside the group is activated where it is }
  if FGroup.IndexOfBeside(Info.PackageFile) >= 0 then
    ActivateProject(Info.PackageFile)
  else
    OpenProject(Info.PackageFile, omAddToGroup);
  P := FGroup.LoadedProjectOf(Info.PackageFile);
  if (P = nil) or (P <> FProject) then
    Exit;
  FPkgs.ShowEditor(P);
  if not FPkgs.AddUnit(P, Info.UnitFile, Info.SearchPath) then
    Exit;
  if MessageBox(Handle, PChar(Format('Package %s will be built then installed. Continue?',
    [ExtractFileName(P.ExeName)])), 'Confirm', MB_YESNO or MB_ICONQUESTION) = IDYES then
    FPkgs.Install(P);
end;

const
  ImportSection = 'Import Type Library';

function ImportPageKey(ActiveX: Boolean): string;
begin
  if ActiveX then
    Result := 'OcxPage'
  else
    Result := 'ServerPage';
end;

{ Import Type Library's and Import ActiveX's values of the last time (unit folder, palette page,
  search path, wrappers), the palette pages and the library files added with Add... }
procedure TAppBuilder.LoadImportInfo(ActiveX: Boolean; var Info: TImportTLBInfo; Pages, Added: TStrings);
var
  I: Integer;
  Dir: string;
begin
  if FProject <> nil then
    Dir := ExcludeTrailingPathDelimiter(FProject.Dir)
  else
    Dir := SettingsDir + 'Imports';
  Info.Name := '';
  Info.FileName := '';
  Info.UnitDir := Settings.ReadString(ImportSection, 'UnitDir', Dir);
  if ActiveX then
    Info.PalettePage := Settings.ReadString(ImportSection, ImportPageKey(ActiveX), 'ActiveX')
  else
    Info.PalettePage := Settings.ReadString(ImportSection, ImportPageKey(ActiveX), 'Servers');
  Info.SearchPath := Settings.ReadString(ImportSection, 'SearchPath', '');
  Info.Wrappers := Settings.ReadBool(ImportSection, 'Wrappers', True);
  Info.Install := False;
  for I := 0 to DesignHost.PageCount - 1 do
    Pages.Add(DesignHost.Pages[I].Name);
  if Pages.IndexOf(Info.PalettePage) < 0 then
    Pages.Add(Info.PalettePage);
  Added.Text := StringReplace(Settings.ReadString(ImportSection, 'Added', ''), ';', #13#10, [rfReplaceAll]);
end;

{ ... kept for the next time: the files added, and the values when one was Chosen (the search
  path is Import's own: the caller keeps it) }
procedure TAppBuilder.SaveImportInfo(ActiveX: Boolean; const Info: TImportTLBInfo; Added: TStrings; Chosen: Boolean);
begin
  Settings.WriteString(ImportSection, 'Added', StringReplace(Trim(Added.Text), #13#10, ';', [rfReplaceAll]));
  if not Chosen then
    Exit;
  Settings.WriteString(ImportSection, 'UnitDir', Info.UnitDir);
  Settings.WriteString(ImportSection, ImportPageKey(ActiveX), Info.PalettePage);
  if not ActiveX then
    Settings.WriteBool(ImportSection, 'Wrappers', Info.Wrappers);
end;

{ the units of the library chosen and of the libraries it needs, written to the unit folder;
  the library's unit, '' when nothing was written }
function TAppBuilder.ImportTypeLibUnit(ActiveX: Boolean; const Info: TImportTLBInfo): string;
var
  Ref: TTypeLibRef;
  TL: ITypeLib;
  O: TTLBOptions;
begin
  Ref := TTypeLibRef.Create;
  try
    Ref.Guid := Info.Guid;
    Ref.Major := Info.Major;
    Ref.Minor := Info.Minor;
    Ref.Lcid := Info.Lcid;
    Ref.FileName := Info.FileName;
    TL := LoadTypeLibraryRef(Ref);
  finally
    Ref.Free;
  end;
  O.Wrappers := Info.Wrappers and not ActiveX;
  O.ControlsOnly := ActiveX;
  O.PalettePage := Info.PalettePage;
  O.Safecall := EnvOptions.TLSafeCall;
  Result := WriteTypeLibUnits(TL, O, Info.UnitDir);
end;

{ Project | Import Type Library, Component | Import ActiveX Control: the units of the library chosen and
  of the libraries it needs go to the unit
  folder (SdTypeLib); Create Unit adds the library's unit to the open project and shows it,
  Install... puts it into a package as Component | Install Component does }
procedure TAppBuilder.ImportTypeLibrary(ActiveX: Boolean);
var
  Info: TImportTLBInfo;
  Pages, Added: TStringList;
  OK: Boolean;
  Main, F, Src, Rel: string;
begin
  Pages := TStringList.Create;
  Added := TStringList.Create;
  try
    LoadImportInfo(ActiveX, Info, Pages, Added);
    OK := ImportTypeLibDialog(Self, ActiveX, Pages, Added, Info);
    SaveImportInfo(ActiveX, Info, Added, OK);
    if not OK then
      Exit;
    Settings.WriteString(ImportSection, 'SearchPath', Info.SearchPath);
    F := ImportTypeLibUnit(ActiveX, Info);
    if F = '' then
      Exit;
    Main := ChangeFileExt(ExtractFileName(F), '');
    if Info.Install then
      InstallComponent(F)
    else
    begin
      if (FProject <> nil) and (FProject.FindUnitByName(Main) = nil) then
      begin
        Src := ProjectSource;
        if ProjectSourceName(FProject, F, Rel) and DprAddUnit(Src, Main, Rel, '') then
          ProjectSourceChanged(Src);
      end;
      OpenFile(F, True);
    end;
  finally
    Added.Free;
    Pages.Free;
  end;
end;

{ the units of a type library and of the libraries it needs, written to UnitDir (asked first
  when some are there already); the library's unit, '' when nothing was written }
function TAppBuilder.WriteTypeLibUnits(TL: ITypeLib; const Options: TTLBOptions; const UnitDir: string): string;
var
  Imp: TTLBImport;
  Existing: TStringList;
  Dir, Main: string;
  I: Integer;
begin
  Result := '';
  Imp := TTLBImport.Create(Options);
  Existing := TStringList.Create;
  try
    Screen.Cursor := crHourGlass;
    try
      Main := Imp.Import(TL);
    finally
      Screen.Cursor := crDefault;
    end;
    Dir := IncludeTrailingPathDelimiter(UnitDir);
    ForceDirectories(Dir);
    for I := 0 to Imp.Count - 1 do
      if FileExistsU(Dir + Imp.UnitName(I) + '.pas') then
        Existing.Add(Imp.UnitName(I) + '.pas');
    if (Existing.Count > 0) and (MessageBox(Handle, PChar(Format('%s already in %s. Overwrite?',
      [StringReplace(Trim(Existing.Text), #13#10, ', ', [rfReplaceAll]), Dir])), 'Confirm',
      MB_YESNO or MB_ICONQUESTION) <> IDYES) then
      Exit;
    for I := 0 to Imp.Count - 1 do
      WriteFileU(Dir + Imp.UnitName(I) + '.pas', Imp.Source(I));
    Result := Dir + Main + '.pas';
  finally
    Existing.Free;
    Imp.Free;
  end;
end;

{ a type library in the Type Library view (its file holds none: a message). The view's library
  is a module of the Open Tools API: the experts hear it open, and the library shown before close
  (its module goes) }
function TAppBuilder.OpenTypeLibrary(const FileName: string): Boolean;
var
  Old: string;
  Same: Boolean;
begin
  Result := False;
  Old := FTypeLibView.FileName;
  Same := SameText(Old, FileName);
  if not Same and not OtaFileNotification(ofnFileOpening, FileName) then
    Exit;
  try
    FTypeLibView.Open(FileName);
  except
    on E: Exception do
    begin
      FUnreadable := FileName;
      MessageBox(Handle, PChar(Format('%s holds no type library (%s).', [FileName, E.Message])),
        'Type Library', MB_OK or MB_ICONERROR);
      Exit;
    end;
  end;
  if not Same then
  begin
    if Old <> '' then
    begin
      OtaFileNotification(ofnFileClosing, Old);
      OtaModules.Forget(Old);
    end;
    OtaFileNotification(ofnFileOpened, FileName);
  end;
  ShowDockPanel(FTypeLibPanel);
  Result := True;
end;

{ View | Type Library: the library shown, else the project's (<project>.tlb), else one chosen;
  the view's Open, Save as Unit (the units, as Import Type Library writes them), Refresh }
procedure TAppBuilder.ActTypeLib(Sender: TObject);
var
  F, Dir: string;
  O: TTLBOptions;
begin
  F := '';
  if (Sender = ViewTypeLibraryCommand) and (FTypeLibView.FileName <> '') then
  begin
    ViewDockPanel(FTypeLibPanel);
    Exit;
  end;
  if (Sender = ViewTypeLibraryCommand) and (FProject <> nil) and FileExists(ChangeFileExt(FProject.FileName, '.tlb')) then
    F := ChangeFileExt(FProject.FileName, '.tlb')
  else if (Sender = ViewTypeLibraryCommand) or (Sender = FTypeLibView.aTlOpen) then
  begin
    if not BrowseFile('Open Type Library',
      'Type Library (*.tlb;*.olb;*.dll;*.ocx;*.exe)|*.tlb;*.olb;*.dll;*.ocx;*.exe|Any File (*.*)|*.*', F) then
      Exit;
  end
  else if Sender = FTypeLibView.aTlRefresh then
    F := FTypeLibView.FileName
  else if Sender = FTypeLibView.aTlExport then
  begin
    if FTypeLibView.TypeLib = nil then
      Exit;
    if FProject <> nil then
      Dir := FProject.Dir
    else
      Dir := ExtractFilePath(FTypeLibView.FileName);
    Dir := Settings.ReadString(ImportSection, 'UnitDir', ExcludeTrailingPathDelimiter(Dir));
    if not BrowseFolder('Save as Unit', '', Dir) then
      Exit;
    O.Wrappers := Settings.ReadBool(ImportSection, 'Wrappers', True);
    O.ControlsOnly := False;
    O.PalettePage := Settings.ReadString(ImportSection, ImportPageKey(False), 'Servers');
    O.Safecall := EnvOptions.TLSafeCall;
    F := WriteTypeLibUnits(FTypeLibView.TypeLib, O, Dir);
    if F <> '' then
      OpenFile(F, True);
    Exit;
  end;
  { OpenTypeLibrary shows the view; View | Type Library gives it the keyboard too }
  if (F <> '') and OpenTypeLibrary(F) and (Sender = ViewTypeLibraryCommand) then
    FDock.FocusPanel(FTypeLibPanel);
end;

procedure TAppBuilder.ActImport(Sender: TObject);
begin
  ImportTypeLibrary(Sender = ComponentImportAXCCommand);
end;

procedure TAppBuilder.ActTools(Sender: TObject);
begin
  if Sender = ComponentAddtoPackageCommand then
    InstallComponent
  else if Sender = ComponentInstallPackagesCommand then
    ShowProjectOptions(ProjOptionsPackagesPage)
  else if Sender = ToolsOptionsCommand then
    ShowOptions(osEnvironment)
  else if Sender = ComponentPaletteCommand then
    ShowOptions(osEnvironment, EnvOptionsPalettePage) // Environment Options | Palette
  else if Sender = ToolsEditorOptionsCommand then
    ShowOptions(osEditor)
  else if Sender = ToolsDebuggerOptionsCommand then
    ShowOptions(osDebugger)
  else if Sender = aFormatterOptions then
    ShowOptions(osFormatter)
  else if Sender = aImportDelphiSettings then
    ImportDelphiSettings
  else if Sender = ToolsToolsCommand then
    ConfigureToolsDialog(Self)
  else if Sender = ComponentNewCommand then
    NewComponent
  else if Sender = HelpAboutCommand then
    AboutDialog(Self)
  else if Sender = aCheckUpdates then
    CheckForUpdates(True)
  else if Sender = aBugReport then
    CreateBugReport
  else if Sender = aReleaseNotes then
    OpenReleaseNotes
  else if Sender = aFeatures then
    OpenGuide('FEATURES.md')
  else if Sender = aAndroidGuide then
    OpenGuide('ANDROID.md');
end;

{ Edit | Format Source (Ctrl+D) and Project | Format Project Sources }
procedure TAppBuilder.ActFormat(Sender: TObject);
var
  P: TEditorPage;
  Msg: string;
begin
  if Sender = aFormatProject then
  begin
    FormatProjectSources;
    Exit;
  end;
  P := ActivePage;
  if (P = nil) or not P.CodeView then
    Exit;
  Msg := P.FormatSource(True);
  if Msg <> '' then
    MessageBox(Handle, PChar(Msg), AppTitle, MB_OK or MB_ICONWARNING);
  UpdateStatus;
end;

{ the Spelling page's languages and dictionary given to SdSpell; every open file and the Object Inspector checked
  again }
procedure TAppBuilder.SpellOptionsChanged;
var
  I: Integer;
begin
  SetSpellOptions(EditorOptions.SpellLanguages, EditorOptions.SpellWords);
  for I := 0 to FPages.Count - 1 do
    Pages[I].SpellingChanged;
  if FInspector <> nil then
    FInspector.SpellingChanged;
end;

{ Project | Check Spelling: the misspelled words of the active project's files - the project's source, its units
  and their forms, as the IDE has them (an open file's text in its editor) - in Search Results. Each file is read
  by an editor without a window in its language, as the code editor checks it }
procedure TAppBuilder.CheckProjectSpelling;
var
  Files: TStringList;
  Ed: TSciEdit;
  List: TCIErrors;
  I, K, N, Total: Integer;
  F, Text, Line: string;
  E: TSdEncoding;
  P: TEditorPage;
begin
  if (FProject = nil) or not SpellAvailable then
  begin
    if FProject <> nil then
      MessageBox(Handle, 'Windows has no spell checker for the languages of Editor Options | Spelling.', AppTitle,
        MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  Files := TStringList.Create;
  Ed := TSciEdit.Create(nil);
  Screen.Cursor := crHourGlass;
  try
    Files.Add(FProject.FileName);
    for I := 0 to FProject.UnitCount - 1 do
    begin
      Files.Add(FProject.Units[I].FileName);
      if FProject.Units[I].HasForm then
        Files.AddObject(FProject.Units[I].FormFileName, Files); // a form
    end;
    Total := 0;
    FSearchView.BeginResults;
    try
      for I := 0 to Files.Count - 1 do
      begin
        F := Files[I];
        P := FindPage(F);
        if P <> nil then
        begin
          Text := P.GetSource;
          E := P.Encoding;
        end
        else if not FileExistsU(F) then
          Continue
        else if Files.Objects[I] <> nil then
        begin
          Text := FormTextOfBytes(ReadFileU(F));
          E := IdeEncoding;
        end
        else
          Text := ReadSourceFile(F, E);
        Ed.SetLanguageFromFile(F);
        Ed.LoadFromStringAs(Text, E);
        N := EditorSpelling(Ed, E, List);
        for K := 0 to N - 1 do
        begin
          Line := EditorToAnsi(Trim(StringReplace(Ed.GetLineText(List[K].Line - 1), #9, ' ', [rfReplaceAll])), E);
          FSearchView.AddResult(Format('%s(%d): %s', [F, List[K].Line, Line]),
            DisplayPath(F) + WideString(Format('(%d): %s - %s', [List[K].Line, EditorToAnsi(List[K].Msg, E), Line])));
        end;
        Inc(Total, N);
      end;
    finally
      FSearchView.EndResults;
    end;
  finally
    Screen.Cursor := crDefault;
    Ed.Free;
    Files.Free;
  end;
  if Total = 0 then
    StatusBar.Panels[spMessage].Text := Format('No misspelled words in %s.', [ExtractFileName(FProject.FileName)])
  else
    StatusBar.Panels[spMessage].Text := Format('%d misspelled words in %s.', [Total, ExtractFileName(FProject.FileName)]);
  ShowBottom(BT_SEARCH);
end;

procedure TAppBuilder.FormatProjectSources;
var
  Files, Problems: TStringList;
  I, Changed: Integer;
  F, Text, Bytes, Msg: string;
  P: TEditorPage;
  Kind: TFmtFileKind;
  R: TFmtResult;
  E: TSdEncoding;
begin
  if FProject = nil then
    Exit;
  Files := TStringList.Create;
  Problems := TStringList.Create;
  try
    Files.Add(FProject.FileName);
    for I := 0 to FProject.UnitCount - 1 do
    begin
      Files.Add(FProject.Units[I].FileName);
      { a form is its unit's while the unit is open (the designer writes it in Delphi's layout) }
      if FormatterOptions.FormFiles and FProject.Units[I].HasForm and (FindPage(FProject.Units[I].FileName) = nil) and
        FileExistsU(FProject.Units[I].FormFileName) then
        Files.Add(FProject.Units[I].FormFileName);
    end;
    if FormatterOptions.Confirm and (MessageBox(Handle, PChar(Format('Format the %d source files of %s with ' +
      'the formatter options? Files open in the editor are formatted there; the others are written now.',
      [Files.Count, ExtractFileName(FProject.FileName)])), AppTitle, MB_YESNO or MB_ICONQUESTION) <> IDYES) then
      Exit;
    Changed := 0;
    for I := 0 to Files.Count - 1 do
    begin
      F := Files[I];
      Kind := FmtFileKind(F);
      if Kind = ffNone then
        Continue;
      P := FindPage(F);
      if P <> nil then
      begin
        if not P.CanFormat then
          Continue;
        Msg := P.FormatSource(False);
        if Msg <> '' then
          Problems.Add(ExtractFileName(F) + ': ' + Msg);
        Continue;
      end;
      if not FileExistsU(F) then
        Continue;
      try
        Bytes := ReadFileU(F);
        if (Kind = ffForm) and DfmIsBinary(Bytes) then
          Continue; // binary: nothing to lay out
        E := FileEncoding(F, Bytes);
        Text := DecodeFile(Bytes, E, False);
        if not FormatText(Kind, Text, -1, -1, R, Msg) then
        begin
          Problems.Add(ExtractFileName(F) + ': ' + Msg);
          Continue;
        end;
        if R.Output = Text then
          Continue;
        RewriteSourceFile(F, R.Output, E, 'Format Project');
        Inc(Changed);
        if FCodeInsight <> nil then
          FCodeInsight.InvalidateFile(F);
      except
        on Ex: Exception do
        begin
          ReportCaughtError('Format Project Sources: ' + ExtractFileName(F), Ex);
          Problems.Add(ExtractFileName(F) + ': ' + Ex.Message);
        end;
      end;
    end;
    Msg := Format('%d of %d files formatted on the disk; open files were formatted in their editors.',
      [Changed, Files.Count]);
    if Problems.Count > 0 then
      Msg := Msg + #13#10#13#10 + Problems.Text;
    if Problems.Count > 0 then
      MessageBox(Handle, PChar(Msg), AppTitle, MB_OK or MB_ICONWARNING)
    else
      MessageBox(Handle, PChar(Msg), AppTitle, MB_OK or MB_ICONINFORMATION);
  finally
    Problems.Free;
    Files.Free;
  end;
  UpdateStatus;
end;

{ File | Reopen with Encoding (the bytes read again) and Convert to Encoding (the text kept,
  written in the new encoding) }
procedure TAppBuilder.ActEncoding(Sender: TObject);
var
  P: TEditorPage;
  L, Names: TStringList;
  I, Idx: Integer;
  E: TSdEncoding;
  Title: string;
  Lost: Boolean;
begin
  P := ActivePage;
  if P = nil then
    Exit;
  L := TStringList.Create;
  Names := TStringList.Create;
  try
    GetEncodingList(L);
    Idx := 0;
    for I := 0 to L.Count - 1 do
    begin
      Names.Add(L.Names[I]);
      if SameEncoding(EncodingFromListValue(ValueFromIndex(L, I)), P.Encoding) then Idx := I;
    end;
    if Sender = aReopenEncoding then Title := 'Reopen with Encoding' else Title := 'Convert to Encoding';
    if not ListDialog(Self, Title, Names, Idx) then Exit;
    E := EncodingFromListValue(ValueFromIndex(L, Idx));
    if Sender = aReopenEncoding then
    begin
      if P.Modified and (MessageBox(Handle, PChar(Format('%s has unsaved changes. Read it again from ' +
        'the disk as %s and lose them?', [ExtractFileName(P.FileName), EncodingName(E)])), AppTitle,
        MB_YESNO or MB_ICONWARNING) <> IDYES) then
        Exit;
      { the page is read again, its markers with it: the breakpoints come back from the engine
        (as ReloadPage does) }
      SyncBreakpoints(P);
      P.ReopenWithEncoding(E);
      RefreshBreakMarkers(P);
    end
    else
    begin
      if SameEncoding(E, P.Encoding) then
        Exit;
      if not P.Editor.ConversionLoss(E, Lost) then
      begin
        MessageBox(Handle, PChar(Format('Windows cannot convert %s to %s; it stays as it is.',
          [ExtractFileName(P.FileName), EncodingName(E)])), AppTitle, MB_OK or MB_ICONERROR);
        Exit;
      end;
      if Lost and (MessageBox(Handle, PChar(Format('Some characters of %s cannot be ' +
        'written as %s and will become "?". Convert anyway?', [ExtractFileName(P.FileName), EncodingName(E)])),
        AppTitle, MB_YESNO or MB_ICONWARNING) <> IDYES) then
        Exit;
      P.ConvertToEncoding(E);
    end;
    UpdatePageTab(P);
    UpdateStatus;
  finally
    Names.Free;
    L.Free;
  end;
end;

end.
