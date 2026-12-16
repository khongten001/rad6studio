{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdOtaEditors;

{ D6 Studio - the source editors of the Open Tools API: a module's source editor (IOTASourceEditor,
  IOTAEditBuffer) with its views, edit positions and blocks, its readers and writers, the search
  options, the buffer and editor options of the file types, and the line trackers.

  * They work on the page's Scintilla editor; a file that is not open is read from the IDE's text
    of it (OtaHost.SourceOf) and opened, hidden, for writing.
  * Readers and writers see the buffer's bytes (SdOtaCore); the string methods of
    IOTAEditPosition and IOTAEditBlock take and give the IDE's strings and convert.
  * The module (SdOtaModules) makes the source editor and keeps what has to last: its notifiers,
    the saved positions and blocks, a line tracker. }

interface

uses
  Windows, SysUtils, Classes, Forms, ComCtrls, ToolsAPI, SdOtaCore, SdSciEdit, SdEditorPage, SdOtaModules;

type
  { the source editor of a module's source file }
  TSdOtaSourceEditor = class(TInterfacedObject, IOTAEditor, IOTASourceEditor, IOTAEditBuffer, ISdOtaFile)
  private
    FModule: TSdOtaModule;
    FModuleRef: IOTAModule;
    FFileName: string;
    FViewRef: IOTAEditView;              // its view, made when first asked for (kept with the editor)
    function BlockEnd(First: Boolean): TOTACharPos;
    procedure SetBlockEnd(First: Boolean; const Value: TOTACharPos);
  public
    constructor Create(AModule: TSdOtaModule; const AFileName: string);
    { the edit view of the buffer: the same object each time, as Delphi's view lives while its
      window does (experts keep it without counting references); ViewGone lets it go with the
      module (view and buffer refer to each other) }
    function View: IOTAEditView;
    { the module follows a rename of its file (TSdOtaModule.EditorsRenamed) }
    property FileName: string read FFileName write FFileName;
    procedure ViewGone;
    function Page: TEditorPage;
    function Ed: TSciEdit;               // nil: the file is not open
    function NeedEd: TSciEdit;           // opened (hidden) when it is not
    property Module: TSdOtaModule read FModule;
    { ISdOtaFile }
    function OtaFileName: string;
    { IOTAEditor }
    function AddNotifier(const ANotifier: IOTANotifier): Integer;
    function GetFileName: string;
    function GetModified: Boolean;
    function GetModule: IOTAModule;
    function MarkModified: Boolean;
    procedure RemoveNotifier(Index: Integer);
    procedure Show;
    { IOTASourceEditor }
    function CreateReader: IOTAEditReader;
    function CreateWriter: IOTAEditWriter;
    function CreateUndoableWriter: IOTAEditWriter;
    function GetEditViewCount: Integer;
    function GetEditView(Index: Integer): IOTAEditView;
    function GetLinesInBuffer: Longint;
    function SetSyntaxHighlighter(SyntaxHighlighter: TOTASyntaxHighlighter): TOTASyntaxHighlighter;
    function GetBlockAfter: TOTACharPos;
    function GetBlockStart: TOTACharPos;
    function GetBlockType: TOTABlockType;
    function GetBlockVisible: Boolean;
    procedure SetBlockAfter(const Value: TOTACharPos);
    procedure SetBlockStart(const Value: TOTACharPos);
    procedure SetBlockType(Value: TOTABlockType);
    procedure SetBlockVisible(Value: Boolean);
    { IOTAEditBuffer60 }
    procedure ClearUndo;
    function GetBufferOptions: IOTABufferOptions;
    function GetCurrentDate: TDateTime;
    function GetEditBlock: IOTAEditBlock;
    function GetEditLineTracker: IOTAEditLineTracker;
    function GetEditPosition: IOTAEditPosition;
    function GetInitialDate: TDateTime;
    function GetIsModified: Boolean;
    function GetIsReadOnly: Boolean;
    function GetTopView: IOTAEditView;
    function Print: Boolean;
    function Redo: Boolean;
    procedure SetIsReadOnly(Value: Boolean);
    function Undo: Boolean;
    { IOTAEditBuffer }
    function GetEditOptions: IOTAEditOptions;
  end;

  TSdOtaEditWindow = class(TInterfacedObject, INTAEditWindow)
  public
    function GetForm: TCustomForm;
    function GetStatusBar: TStatusBar;
  end;

  TSdOtaEditView = class(TInterfacedObject, IOTAEditView40, IOTAEditView, IOTAEditActions, ISdOtaFile)
  private
    FBuffer: TSdOtaSourceEditor;
    FBufferRef: IOTAEditBuffer;
    function Ed: TSciEdit;
    function Page: TEditorPage;
    function CharWidth: Integer;
    procedure Act(const Name: string);
    procedure OtherPage(Delta: Integer);
    procedure CursorCommand(Msg: Cardinal);
  public
    constructor Create(ABuffer: TSdOtaSourceEditor);
    property Buffer: TSdOtaSourceEditor read FBuffer;
    function OtaFileName: string;
    { IOTAEditView40 }
    function GetCursorPos: TOTAEditPos;
    procedure SetCursorPos(const Value: TOTAEditPos);
    function GetTopPos: TOTAEditPos;
    procedure SetTopPos(const Value: TOTAEditPos);
    function GetViewSize: TSize;
    function PosToCharPos(Pos: Longint): TOTACharPos;
    function CharPosToPos(CharPos: TOTACharPos): Longint;
    procedure ConvertPos(EdPosToCharPos: Boolean; var EditPos: TOTAEditPos; var CharPos: TOTACharPos);
    procedure GetAttributeAtPos(const EdPos: TOTAEditPos; IncludeMargin: Boolean;
      var Element, LineFlag: Integer);
    function SameView(EditView: IOTAEditView): Boolean;
    { IOTAEditView }
    function BookmarkGoto(BookmarkID: Integer): Boolean;
    function BookmarkRecord(BookmarkID: Integer): Boolean;
    function BookmarkToggle(BookmarkID: Integer): Boolean;
    procedure Center(Row, Col: Integer);
    function GetBlock: IOTAEditBlock;
    function GetBookmarkPos(BookmarkID: Integer): TOTACharPos;
    function GetBottomRow: Integer;
    function GetBuffer: IOTAEditBuffer;
    function GetEditWindow: INTAEditWindow;
    function GetLastEditColumn: Integer;
    function GetLastEditRow: Integer;
    function GetLeftColumn: Integer;
    function GetPosition: IOTAEditPosition;
    function GetRightColumn: Integer;
    function GetTopRow: Integer;
    procedure MoveCursorToView;
    procedure MoveViewToCursor;
    procedure PageDown;
    procedure PageUp;
    procedure Paint;
    function Scroll(DeltaRow: Integer; DeltaCol: Integer): Integer;
    procedure SetTopLeft(TopRow, LeftCol: Integer);
    procedure SetTempMsg(const Msg: string);
    { IOTAEditActions60 }
    procedure AddWatch;
    procedure AddWatchAtCursor;
    procedure BrowseSymbolAtCursor;
    procedure ClassComplete;
    procedure ClassNavigate(Reserved: TClassNavigateStyle);
    procedure ClosePage;
    procedure CodeTemplate;
    procedure CodeCompletion(Style: TCodeCompleteStyle);
    procedure EvaluateModify;
    procedure HelpKeyword;
    procedure IncrementalSearch;
    procedure InsertCompilerOptions;
    procedure InsertNewGUID;
    procedure InspectAtCursor;
    procedure CompileProject;
    procedure NextError;
    procedure NextPage;
    procedure OpenFile;
    procedure OpenFileAtCursor;
    procedure PriorError;
    procedure PriorPage;
    procedure ProgramReset;
    procedure RunProgram;
    procedure RunToCursor;
    procedure SaveAll;
    procedure Save;
    procedure SaveAs;
    procedure StepOver;
    procedure SwapSourceFormView;
    procedure SwapCPPHeader;
    procedure ToggleFormUnit;
    procedure TraceInto;
    procedure TraceToSource;
    procedure ViewExplorer;
    procedure ViewForms;
    procedure ViewObjectInspector;
    procedure ViewUnits;
    procedure WindowList;
    procedure ZoomWindow;
    { IOTAEditActions }
    procedure NextBufferView;
    procedure PreviousBufferView;
  end;

  TSdOtaEditPosition = class(TInterfacedObject, IOTAEditPosition)
  private
    FView: TSdOtaEditView;
    FViewRef: IOTAEditView;
    function Ed: TSciEdit;
    function Page: TEditorPage;
    function Caret: Integer;
    procedure CaretTo(E: TSciEdit; P: Integer);
    function CharacterOf(E: TSciEdit): Char;
    function ColumnOf(E: TSciEdit): Integer;
    function KernelMove(P: Integer): Boolean;
    function CharClass(C: Char): Integer;
    function SearchRange(E: TSciEdit; const Pattern: string; Selected: Boolean; var ErrorCode, Lo,
      Hi: Integer): Boolean;
    function FindMatch(const Pattern: string; CaseSensitive, RegExp, Selected, FromCursor, Forward: Boolean;
      var ErrorCode, MatchStart, MatchEnd: Integer): Boolean;
    function SearchWithOptions(FromCursor: Boolean): Boolean;
    function ReplaceWithOptions(FromCursor: Boolean): Integer;
    function SetSearchOptions(const Pattern: string; CaseSensitive, RegularExpression, WholeFile: Boolean;
      Direction: TSearchDirection): IOTAReplaceOptions;
    function Find(const Pattern: string; CaseSensitive, RegExp, Selected, FromCursor, Forward: Boolean;
      var ErrorCode: Integer): Boolean;
    function DoReplace(const Pattern, ReplaceText: string; CaseSensitive, RegExp, Selected, FromCursor: Boolean;
      Direction: TSearchDirection; All: Boolean; var ErrorCode: Integer): Integer;
    function Rip(const Valid: TSysCharSet; RipFlags: Integer): string;
    function InsertEditorText(const S: string): Integer;
    procedure MarkInserted(P: Integer);
  public
    constructor Create(AView: TSdOtaEditView);
    procedure Align(Magnitude: Integer);
    function BackspaceDelete(HowMany: Integer): Boolean;
    function DeleteChars(HowMany: Integer): Boolean;
    function IOTAEditPosition.Delete = DeleteChars;
    function DistanceToTab(Direction: TSearchDirection): Integer;
    function GetCharacter: Char;
    function GetColumn: Integer;
    function GetIsSpecialCharacter: Boolean;
    function GetIsWhitespace: Boolean;
    function GetIsWordCharacter: Boolean;
    function GetLastRow: Integer;
    function GetReplaceOptions: IOTAReplaceOptions;
    function GetRow: Integer;
    function GetSearchErrorString(ErrorCode: Integer): string;
    function GetSearchOptions: IOTASearchOptions;
    function GotoLine(LineNumber: Integer): Boolean;
    procedure InsertBlock(const Block: IOTAEditBlock);
    procedure InsertCharacter(Character: Char);
    procedure InsertFile(const FileName: string);
    procedure InsertText(const Text: string);
    function MoveTo(Row, Col: Integer): Boolean;
    function IOTAEditPosition.Move = MoveTo;
    function MoveBOL: Boolean;
    function MoveCursor(MoveMask: TMoveCursorMasks): Boolean;
    function MoveEOF: Boolean;
    function MoveEOL: Boolean;
    function MoveReal(Row, Col: Integer): Boolean;
    function MoveRelative(Row, Col: Integer): Boolean;
    procedure Paste;
    function ReadChars(NumberOfCharacters: Integer): string;
    function IOTAEditPosition.Read = ReadChars;
    function RepeatLastSearchOrReplace: Boolean;
    function Replace(const Pattern, ReplaceText: string; CaseSensitive, RegularExpression,
      WholeFile: Boolean; Direction: TSearchDirection; var ErrorCode: Integer): Integer; overload;
    function Replace: Integer; overload;
    function ReplaceAgain: Integer;
    procedure Restore;
    function RipText(const ValidChars: TSysCharSet; RipFlags: Integer): string; overload;
    function RipText(const ValidChars: string; RipFlags: Integer): string; overload;
    procedure Save;
    function Search(const Pattern: string; CaseSensitive, RegularExpression, WholeFile: Boolean;
      Direction: TSearchDirection; var ErrorCode: Integer): Boolean; overload;
    function Search: Boolean; overload;
    function SearchAgain: Boolean;
    procedure Tab(Magnitude: Integer);
  end;

  TSdOtaEditBlock = class(TInterfacedObject, IOTAEditBlock)
  private
    FView: TSdOtaEditView;
    FViewRef: IOTAEditView;
    function Ed: TSciEdit;
    function State: TSdOtaEditState;
    function Corner(Last: Boolean): TOTACharPos;
    function ExtendPage(Down: Boolean): Boolean;
  public
    constructor Create(AView: TSdOtaEditView);
    procedure BeginBlock;
    procedure BlockCopy(Append: Boolean);
    procedure IOTAEditBlock.Copy = BlockCopy;
    procedure Cut(Append: Boolean);
    function BlockDelete: Boolean;
    function IOTAEditBlock.Delete = BlockDelete;
    procedure EndBlock;
    function Extend(NewRow, NewCol: Integer): Boolean;
    function ExtendPageUp: Boolean;
    function ExtendPageDown: Boolean;
    function ExtendReal(NewRow, NewCol: Integer): Boolean;
    function ExtendRelative(DeltaRow, DeltaCol: Integer): Boolean;
    function GetEndingColumn: Integer;
    function GetEndingRow: Integer;
    function GetIsValid: Boolean;
    function GetSize: Integer;
    function GetStartingColumn: Integer;
    function GetStartingRow: Integer;
    function GetStyle: TOTABlockType;
    function GetText: string;
    function GetVisible: Boolean;
    procedure Indent(Magnitude: Integer);
    procedure BlockLowerCase;
    procedure IOTAEditBlock.LowerCase = BlockLowerCase;
    function Print: Boolean;
    procedure Reset;
    procedure Restore;
    procedure Save;
    function SaveToFile(const FileName: string): Boolean;
    procedure SetStyle(Value: TOTABlockType);
    procedure SetVisible(Value: Boolean);
    procedure ToggleCase;
    procedure BlockUpperCase;
    procedure IOTAEditBlock.UpperCase = BlockUpperCase;
  end;

  TSdOtaReader = class(TInterfacedObject, IOTAEditReader)
  private
    FText: string;
  public
    constructor Create(const AText: string);
    function GetText(Position: Longint; Buffer: PChar; Count: Longint): Longint;
  end;

  TSdOtaWriter = class(TInterfacedObject, IOTAEditWriter)
  private
    FBufferRef: IOTAEditBuffer;
    FBuffer: TSdOtaSourceEditor;
    FEd: TSciEdit;                   // the page's editor when the writer was made
    FOrig, FDelta, FOrigLen: Integer;
    FUndoable, FChanged: Boolean;
    FUndoBefore, FCaretBefore: Integer;  // the undo history's current action and the caret before the write
    function Ed: TSciEdit;
  public
    constructor Create(ABuffer: TSdOtaSourceEditor; Undoable: Boolean);
    destructor Destroy; override;
    procedure CopyTo(Pos: Longint);
    procedure DeleteTo(Pos: Longint);
    procedure InsertText(Text: PChar);
    procedure IOTAEditWriter.Insert = InsertText;
    function Position: Longint;
    function GetCurrentPos: TOTACharPos;
  end;

  TSdOtaSearchOptions = class(TInterfacedObject, IOTASearchOptions, IOTAReplaceOptions)
  private
    FCase, FFromCursor, FRegExp, FWholeFile, FWord, FPrompt, FAll: Boolean;
    FDirection: TSearchDirection;
    FText, FReplace: string;
  public
    function GetCaseSensitive: Boolean;
    function GetDirection: TSearchDirection;
    function GetFromCursor: Boolean;
    function GetRegularExpression: Boolean;
    function GetSearchText: string;
    function GetWholeFile: Boolean;
    function GetWordBoundary: Boolean;
    procedure SetCaseSensitive(Value: Boolean);
    procedure SetDirection(Value: TSearchDirection);
    procedure SetFromCursor(Value: Boolean);
    procedure SetRegularExpression(Value: Boolean);
    procedure SetSearchText(const Value: string);
    procedure SetWholeFile(Value: Boolean);
    procedure SetWordBoundary(Value: Boolean);
    function GetPromptOnReplace: Boolean;
    function GetReplaceAll: Boolean;
    function GetReplaceText: string;
    procedure SetPromptOnReplace(Value: Boolean);
    procedure SetReplaceAll(Value: Boolean);
    procedure SetReplaceText(const Value: string);
  end;

  { the options of a file type of Tools | Editor Options, kept by its ID }
  TSdOtaFileTypeOptions = class(TInterfacedObject)
  private
    FID: string;                       // the file type's ID: its index changes when a type goes
  protected
    function FT: Integer;
  public
    constructor Create(AIndex: Integer);
  end;

  { the options of a source file type (Tools | Editor Options | Source Options) and the general ones }
  TSdOtaBufferOptions = class(TSdOtaFileTypeOptions, IOTABufferOptions)
  private
    procedure Changed;
  public
    function GetAutoIndent: Boolean;
    function GetBackspaceUnindents: Boolean;
    function GetCreateBackupFile: Boolean;
    function GetCursorThroughTabs: Boolean;
    function GetInsertMode: Boolean;
    function GetGroupUndo: Boolean;
    function GetKeepTrailingBlanks: Boolean;
    function GetLeftGutterWidth: Integer;
    function GetRightMargin: Integer;
    function GetOverwriteBlocks: Boolean;
    function GetPersistentBlocks: Boolean;
    function GetPreserveLineEnds: Boolean;
    function GetSmartTab: Boolean;
    function GetSyntaxHighlight: Boolean;
    function GetTabStops: string;
    function GetUndoAfterSave: Boolean;
    function GetUndoLimit: Integer;
    function GetUseTabCharacter: Boolean;
    procedure SetAutoIndent(Value: Boolean);
    procedure SetBackspaceUnindents(Value: Boolean);
    procedure SetCreateBackupFile(Value: Boolean);
    procedure SetCursorThroughTabs(Value: Boolean);
    procedure SetInsertMode(Value: Boolean);
    procedure SetGroupUndo(Value: Boolean);
    procedure SetKeepTrailingBlanks(Value: Boolean);
    procedure SetLeftGutterWidth(Value: Integer);
    procedure SetRightMargin(Value: Integer);
    procedure SetOverwriteBlocks(Value: Boolean);
    procedure SetPersistentBlocks(Value: Boolean);
    procedure SetPreserveLineEnds(Value: Boolean);
    procedure SetSmartTab(Value: Boolean);
    procedure SetSyntaxHighlight(Value: Boolean);
    procedure SetTabStops(const Value: string);
    procedure SetUndoAfterSave(Value: Boolean);
    procedure SetUndoLimit(Value: Integer);
    procedure SetUseTabCharacter(Value: Boolean);
    function GetShowSpace: Boolean;
    function GetShowTab: Boolean;
    procedure SetShowSpace(Value: Boolean);
    procedure SetShowTab(Value: Boolean);
  end;

  TSdOtaEditOptions = class(TSdOtaFileTypeOptions, IOTAEditOptions)
  private
    FUpdating: Integer;
    procedure Changed;
  public
    function AddSpeedSetting(const SpeedSetting: IOTASpeedSetting): Integer;
    procedure BeginUpdate;
    procedure EndUpdate;
    function GetBlockIndent: Integer;
    function GetBufferOptions: IOTABufferOptions;
    function GetFontName: string;
    function GetFontSize: Integer;
    function GetForceCutCopyEnabled: Boolean;
    function GetSpeedSettingCount: Integer;
    function GetSpeedSetting(Index: Integer): IOTASpeedSetting;
    function GetSyntaxHighlightTypes(Index: TOTASyntaxHighlighter): string;
    function GetUseBriefCursorShapes: Boolean;
    function GetUseBriefRegularExpressions: Boolean;
    procedure RemoveSpeedSetting(Index: Integer);
    procedure SetBlockIndent(Value: Integer);
    procedure SetFontName(const Value: string);
    procedure SetFontSize(Value: Integer);
    procedure SetForceCutCopyEnabled(Value: Boolean);
    procedure SetSpeedSetting(const Name: string);
    procedure SetSyntaxHighlightTypes(Index: TOTASyntaxHighlighter; const Value: string);
    procedure SetUseBriefCursorShapes(Value: Boolean);
    procedure SetUseBriefRegularExpressions(Value: Boolean);
    function GetExtensions: string;
    function GetOptionsName: string;
    function GetOptionsIDString: string;
    function GetOptionsIndex: Integer;
    procedure SetExtensions(const Value: string);
    procedure SetOptionsName(const Value: string);
  end;

  { the lines an expert follows through the edits of a buffer }
  TSdOtaLineTracker = class(TInterfacedObject, IOTAEditLineTracker)
  private
    FModule: TSdOtaModule;               // the module owns the tracker: no reference back
    FLines, FData: TList;
    FNotifiers: TSdNotifierList;
  public
    constructor Create(AModule: TSdOtaModule);
    destructor Destroy; override;
    procedure Edited(Line0, LinesAdded: Integer);
    function AddNotifier(const Notifier: IOTAEditLineNotifier): Integer;
    procedure AddLine(Line: Integer; Data: Integer);
    procedure DeleteLine(Index: Integer);
    procedure IOTAEditLineTracker.Delete = DeleteLine;
    function GetCount: Integer;
    function GetData(Index: Integer): Integer;
    function GetEditBuffer: IOTAEditBuffer;
    function GetLineNum(Index: Integer): Integer;
    function IndexOfLine(Line: Integer): Integer;
    function IndexOfData(Data: Integer): Integer;
    procedure RemoveNotifier(Index: Integer);
    procedure SetData(Index: Integer; Value: Integer);
    procedure SetLineNum(Index: Integer; Value: Integer);
    { nil when the module goes before the tracker (TSdOtaModule.Destroy) }
    property Module: TSdOtaModule read FModule write FModule;
    property Notifiers: TSdNotifierList read FNotifiers;
  end;

{ Delphi's syntax element of the text at an editor's offset (atComment, atIdentifier, atString
  ...; atWhiteSpace for blanks and the line's end) }
function OtaAttributeAt(Ed: TSciEdit; P: Integer): Integer;
{ the editor options of a file type (Borland.EditOptions.Pascal ...) / of a file }
function OtaEditOptionsIndex(Index: Integer): IOTAEditOptions;
function OtaEditOptionsCount: Integer;
function OtaEditOptionsOf(const FileName: string): IOTAEditOptions;

implementation

uses
  SdProject, SdFileNames, SdSciDefs, SdSciLexDefs, SdEditorOptions, SdOtaSpeedSettings, SdKeymaps,
  SdOtaEditWindow;

var
  { the last search or replace of an edit position was a replace (RepeatLastSearchOrReplace) -
    for every position object: each View.Position is a new one }
  LastWasReplace: Boolean;

type
  { a block IOTAEditBlock.Save kept: values - a stream block's ends as character positions (Line 0:
    none), a column block's corners -, as Delphi's TBlockPreserver: later edits do not move them }
  TSdOtaSavedBlock = class
  public
    Mode: TSciBlockMode;
    A, B: TOTACharPos;
    Rows: TRect;
  end;

{ ---------------------------------------------------------------- helpers }

procedure LineChangedOne(const N: IInterface; Data: Pointer);
begin
  { Data: the old line, the new line, the line's data }
  IOTAEditLineNotifier(N).LineChanged(PIntegerArray(Data)^[0], PIntegerArray(Data)^[1], PIntegerArray(Data)^[2]);
end;

function FileTypeIndexOf(const FileName: string): Integer;
begin
  Result := EditorFileTypeIndex(FileName);
  if (Result < 0) and (Length(EditorOptions.FileTypes) > 0) then Result := 0;
end;

function OtaEditOptionsIndex(Index: Integer): IOTAEditOptions;
begin
  if (Index < 0) or (Index > High(EditorOptions.FileTypes)) then Result := nil
  else Result := TSdOtaEditOptions.Create(Index);
end;

function OtaEditOptionsCount: Integer;
begin
  Result := Length(EditorOptions.FileTypes);
end;

function OtaEditOptionsOf(const FileName: string): IOTAEditOptions;
begin
  Result := OtaEditOptionsIndex(FileTypeIndexOf(FileName));
end;

{ ---------------------------------------------------------------- TSdOtaSourceEditor }

constructor TSdOtaSourceEditor.Create(AModule: TSdOtaModule; const AFileName: string);
begin
  inherited Create;
  FModule := AModule;
  FModuleRef := AModule;
  FFileName := AFileName;
end;

function TSdOtaSourceEditor.Page: TEditorPage;
begin
  Result := OtaPageOf(FFileName);
end;

function TSdOtaSourceEditor.Ed: TSciEdit;
var
  P: TEditorPage;
begin
  P := Page;
  if (P <> nil) and P.Editor.Ready then Result := P.Editor else Result := nil;
end;

function TSdOtaSourceEditor.NeedEd: TSciEdit;
var
  P: TEditorPage;
begin
  Result := Ed;
  if (Result <> nil) or (OtaHost = nil) then Exit;
  P := FModule.OpenEditorPage(FFileName, False);
  if (P <> nil) and P.Editor.Ready then Result := P.Editor;
end;

function TSdOtaSourceEditor.OtaFileName: string;
begin
  Result := FFileName;
end;

function TSdOtaSourceEditor.AddNotifier(const ANotifier: IOTANotifier): Integer;
begin
  Result := FModule.SourceNotifiers.Add(ANotifier);
end;

function TSdOtaSourceEditor.GetFileName: string;
begin
  Result := FFileName;
end;

{ the text changed since it was saved, or never saved (an untitled page) }
{ the text's own state: its changes, an expert's MarkModified, a new encoding, no file yet }
function TSdOtaSourceEditor.GetModified: Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (Ed <> nil) and (P <> nil) and P.SourceModified;
end;

function TSdOtaSourceEditor.GetModule: IOTAModule;
begin
  Result := FModuleRef;
end;

function TSdOtaSourceEditor.MarkModified: Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := P <> nil;
  if not Result then Exit;
  P.MarkModified;
  FModule.State.ChangedAt := Now;
end;

procedure TSdOtaSourceEditor.RemoveNotifier(Index: Integer);
begin
  FModule.SourceNotifiers.Remove(Index);
end;

procedure TSdOtaSourceEditor.Show;
var
  P: TEditorPage;
begin
  if OtaHost = nil then Exit;
  P := FModule.OpenEditorPage(FFileName, True);
  if P <> nil then P.ShowDesign(False);
end;

function TSdOtaSourceEditor.CreateReader: IOTAEditReader;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then Result := TSdOtaReader.Create(E.GetText)
  else if OtaHost <> nil then
    try
      Result := TSdOtaReader.Create(FModule.ClosedFileText(FFileName));
    except
      Result := TSdOtaReader.Create('');
    end
  else
    Result := TSdOtaReader.Create('');
end;

function TSdOtaSourceEditor.CreateWriter: IOTAEditWriter;
begin
  Result := TSdOtaWriter.Create(Self, False);
end;

function TSdOtaSourceEditor.CreateUndoableWriter: IOTAEditWriter;
begin
  Result := TSdOtaWriter.Create(Self, True);
end;

{ a page without a tab has no view, as Delphi 6's module opened without one }
function TSdOtaSourceEditor.GetEditViewCount: Integer;
begin
  if (Ed <> nil) and OtaHost.PageHasTab(Page) then Result := 1 else Result := 0;
end;

function TSdOtaSourceEditor.GetEditView(Index: Integer): IOTAEditView;
begin
  if (Index = 0) and (GetEditViewCount = 1) then Result := View else Result := nil;
end;

function TSdOtaSourceEditor.View: IOTAEditView;
begin
  if FModule.Forgotten then
  begin
    Result := TSdOtaEditView.Create(Self);
    Exit;
  end;
  if FViewRef = nil then FViewRef := TSdOtaEditView.Create(Self);
  Result := FViewRef;
end;

procedure TSdOtaSourceEditor.ViewGone;
begin
  FViewRef := nil;
end;

{ a file that is not open: the lines of the IDE's text of it }
function TSdOtaSourceEditor.GetLinesInBuffer: Longint;
var
  E: TSciEdit;
  S: string;
  I: Integer;
begin
  E := Ed;
  if E <> nil then
  begin
    Result := E.LineCount;
    Exit;
  end;
  Result := 0;
  if OtaHost = nil then Exit;
  try
    S := FModule.ClosedFileText(FFileName);
  except
    Exit;
  end;
  Result := 1;
  for I := 1 to Length(S) do
    if S[I] = #10 then Inc(Result);
end;

{ Delphi's TEditSource.SetSyntaxHighlighter: shQuery tells the buffer's highlighter, the others
  give the buffer that one (until the file is read again) - the one before is the result }
function TSdOtaSourceEditor.SetSyntaxHighlighter(SyntaxHighlighter: TOTASyntaxHighlighter): TOTASyntaxHighlighter;
const
  { Delphi's highlighters and the editor's languages (the editor's others answer shNone) }
  Highlighters: array[0..4] of record Sh: TOTASyntaxHighlighter; Lang: TSciLanguage end = (
    (Sh: shNone; Lang: slNone), (Sh: shPascal; Lang: slPascal), (Sh: shC; Lang: slCpp),
    (Sh: shSQL; Lang: slSql), (Sh: shIDL; Lang: slIdl));
var
  E: TSciEdit;
  I, Target: Integer;
begin
  Result := shNone;
  E := Ed;
  if E = nil then Exit;
  Target := -1;
  for I := Low(Highlighters) to High(Highlighters) do
  begin
    if Highlighters[I].Lang = E.Language then Result := Highlighters[I].Sh;
    if Highlighters[I].Sh = SyntaxHighlighter then Target := I;
  end;
  if Target >= 0 then E.SetLanguage(Highlighters[Target].Lang);
end;

{ The block is the editor's buffer block (TSciEdit.GetBufferBlock, Delphi 6's).
  BlockStart / BlockAfter are its ends as they were set - in no order, also while it is hidden -:
  a stream block's character positions, a column block's corners as edit positions in a
  TOTACharPos (CharIndex the 1-based column, as EditIntf documents); (0, 0) for none. Setting
  them moves neither the cursor nor the other end and leaves the block hidden or shown. }
function TSdOtaSourceEditor.BlockEnd(First: Boolean): TOTACharPos;
var
  E: TSciEdit;
  Blk: TSciBlock;
  P: Integer;
begin
  Result := OtaCharPos(0, 0);
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  if Blk.Mode = sbColumn then
  begin
    if First then Result := OtaCharPos(Blk.Rows.Top + 1, Blk.Rows.Left + 1)
    else Result := OtaCharPos(Blk.Rows.Bottom + 1, Blk.Rows.Right + 1);
    if (Result.Line <= 0) or (Result.CharIndex <= 0) then Result := OtaCharPos(0, 0);
  end
  else
  begin
    if First then P := Blk.A else P := Blk.B;
    if P >= 0 then Result := OffsetToCharPos(E, P);
  end;
end;

procedure TSdOtaSourceEditor.SetBlockEnd(First: Boolean; const Value: TOTACharPos);
var
  E: TSciEdit;
  Blk: TSciBlock;
  P: Integer;
begin
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  if Blk.Mode = sbColumn then
  begin
    if First then
    begin
      Blk.Rows.Left := Value.CharIndex - 1;
      Blk.Rows.Top := Value.Line - 1;
    end
    else
    begin
      Blk.Rows.Right := Value.CharIndex - 1;
      Blk.Rows.Bottom := Value.Line - 1;
    end;
  end
  else
  begin
    if Value.Line < 1 then P := -1 else P := CharPosToOffset(E, Value);
    if First then Blk.A := P else Blk.B := P;
  end;
  E.SetBufferBlock(Blk);
end;

function TSdOtaSourceEditor.GetBlockAfter: TOTACharPos;
begin
  Result := BlockEnd(False);
end;

function TSdOtaSourceEditor.GetBlockStart: TOTACharPos;
begin
  Result := BlockEnd(True);
end;

{ the kind: ToolsAPI's TOTABlockType is the order of TSciBlockMode (a rectangle the user selected
  is btColumn) }
function TSdOtaSourceEditor.GetBlockType: TOTABlockType;
var
  E: TSciEdit;
  Blk: TSciBlock;
begin
  Result := btUnknown;
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  Result := TOTABlockType(Ord(Blk.Mode));
end;

{ Delphi's: not hidden, and marked - or an empty non-inclusive block that has its ends }
function TSdOtaSourceEditor.GetBlockVisible: Boolean;
var
  E: TSciEdit;
  Blk: TSciBlock;
begin
  Result := False;
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  { Delphi 6's (measured): a marked block only with Persistent blocks - without them its block is the
    selection's and BlockVisible False -, or an empty block that is not hidden }
  Result := not Blk.Hidden and ((EditorOptions.PersistentBlocks and E.BlockMarked) or
    ((Blk.Mode = sbNonInclusive) and (Blk.A = Blk.B) and (Blk.A >= 0)));
end;

procedure TSdOtaSourceEditor.SetBlockAfter(const Value: TOTACharPos);
begin
  SetBlockEnd(False, Value);
end;

procedure TSdOtaSourceEditor.SetBlockStart(const Value: TOTACharPos);
begin
  SetBlockEnd(True, Value);
end;

{ Delphi's TEditSource.SetBlockType: the kind changes; a marked block keeps its place (a stream
  block's ends become the corners and back), another is not reset }
procedure TSdOtaSourceEditor.SetBlockType(Value: TOTABlockType);
var
  E: TSciEdit;
begin
  E := Ed;
  if (E <> nil) and (Value < btUnknown) then E.BlockSetMode(TSciBlockMode(Ord(Value)), False);
end;

procedure TSdOtaSourceEditor.SetBlockVisible(Value: Boolean);
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockSetHidden(not Value);
end;

procedure TSdOtaSourceEditor.ClearUndo;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.Sci(SCI_EMPTYUNDOBUFFER);
end;

function TSdOtaSourceEditor.GetBufferOptions: IOTABufferOptions;
begin
  Result := TSdOtaBufferOptions.Create(FileTypeIndexOf(FFileName));
end;

function FileTime(const FileName: string): TDateTime;
var
  A: Integer;
begin
  A := FileAgeU(FileName);                 // marked Unicode names too
  if A = -1 then Result := Now else Result := FileDateToDateTime(A);
end;

{ while the text is modified: the time of its last change - experts compare it with the time of
  their last look, so it stays put between changes (one modified without a known change gets the
  time of the first question); else the file's time }
function TSdOtaSourceEditor.GetCurrentDate: TDateTime;
begin
  if GetModified then
  begin
    if FModule.State.ChangedAt = 0 then FModule.State.ChangedAt := Now;
    Result := FModule.State.ChangedAt;
  end
  else
    Result := FileTime(FFileName);
end;

{ the file's time when the IDE read it or last wrote it - not a change made outside since }
function TSdOtaSourceEditor.GetInitialDate: TDateTime;
var
  P: TEditorPage;
  Local: TFileTime;
  ST: TSystemTime;
begin
  P := Page;
  if (P <> nil) and P.FileStamp.Exists and FileTimeToLocalFileTime(P.FileStamp.Time, Local) and
    FileTimeToSystemTime(Local, ST) then
    Result := SystemTimeToDateTime(ST)
  else
    Result := FileTime(FFileName);
end;

function TSdOtaSourceEditor.GetEditBlock: IOTAEditBlock;
var
  V: IOTAEditView;
begin
  V := GetTopView;
  if V <> nil then Result := V.Block else Result := nil;
end;

function TSdOtaSourceEditor.GetEditLineTracker: IOTAEditLineTracker;
begin
  Result := FModule.Tracker;
end;

function TSdOtaSourceEditor.GetEditPosition: IOTAEditPosition;
var
  V: IOTAEditView;
begin
  V := GetTopView;
  if V <> nil then Result := V.Position else Result := nil;
end;

function TSdOtaSourceEditor.GetIsModified: Boolean;
begin
  Result := GetModified;
end;

function TSdOtaSourceEditor.GetIsReadOnly: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.ReadOnly;
end;

function TSdOtaSourceEditor.GetTopView: IOTAEditView;
begin
  Result := GetEditView(0);
end;

function TSdOtaSourceEditor.Print: Boolean;
begin
  Show;
  Result := OtaHost.ExecuteAction('FilePrintCommand');
end;

function TSdOtaSourceEditor.Redo: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.CanRedo;
  if Result then E.Redo;
end;

procedure TSdOtaSourceEditor.SetIsReadOnly(Value: Boolean);
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.ReadOnly := Value;
end;

function TSdOtaSourceEditor.Undo: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.CanUndo;
  if Result then E.Undo;
end;

function TSdOtaSourceEditor.GetEditOptions: IOTAEditOptions;
begin
  Result := OtaEditOptionsOf(FFileName);
end;

{ ---------------------------------------------------------------- TSdOtaEditWindow }

{ Delphi's edit window is a form of its own: here the stand-in that SdOtaEditWindow makes (class
  TEditWindow, named EditWindow_0), with what experts look up on it by name - the stand-in editor
  control Editor, the popup menus EditorLocalMenu, BackMenu and ForwardMenu, TabControl. Without
  it (no IDE around the services, or coreide70's routines could not be answered) the main
  window, which holds the menus otherwise. The status bar is the main window's. }
function TSdOtaEditWindow.GetForm: TCustomForm;
begin
  Result := EditWindowForm;
  if (Result = nil) and (OtaHost <> nil) then Result := OtaHost.MainForm;
end;

function TSdOtaEditWindow.GetStatusBar: TStatusBar;
begin
  if OtaHost = nil then Result := nil else Result := OtaHost.StatusBar;
end;

{ ---------------------------------------------------------------- TSdOtaEditView }

constructor TSdOtaEditView.Create(ABuffer: TSdOtaSourceEditor);
begin
  inherited Create;
  FBuffer := ABuffer;
  FBufferRef := ABuffer;
end;

function TSdOtaEditView.Ed: TSciEdit;
begin
  Result := FBuffer.Ed;
end;

function TSdOtaEditView.Page: TEditorPage;
begin
  Result := FBuffer.Page;
end;

function TSdOtaEditView.OtaFileName: string;
begin
  Result := FBuffer.OtaFileName;
end;

{ the width of a column in pixels (the editor's font is fixed-pitch) }
function TSdOtaEditView.CharWidth: Integer;
var
  E: TSciEdit;
begin
  Result := 8;
  E := Ed;
  if E <> nil then Result := E.SciS(SCI_TEXTWIDTH, STYLE_DEFAULT, 'M');
  if Result <= 0 then Result := 8;
end;

function TSdOtaEditView.GetCursorPos: TOTAEditPos;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then
  begin
    Result := OtaEditPos(1, 1);
    Exit;
  end;
  Result := OffsetToEditPos(E, E.CaretPos);
  Inc(Result.Col, E.Sci(SCI_GETSELECTIONNCARETVIRTUALSPACE, 0));
end;

{ an edit position's place on the editor: the offset of its column (a line beyond the text: the
  last line) and the columns of virtual space past the line's end - Delphi's cursor goes there }
procedure EditPosPlace(E: TSciEdit; const Pos: TOTAEditPos; out P, V: Integer);
var
  L, C: Integer;
begin
  L := Pos.Line - 1;
  if L > E.LineCount - 1 then L := E.LineCount - 1;
  if L < 0 then L := 0;
  C := Pos.Col - 1;
  if C < 0 then C := 0;
  E.ColumnPlace(L, C, P, V);
end;

{ Delphi's TOTAEditView.SetCursorPos writes the view's cursor: no editor command - the block stays
  (without Persistent blocks it is the selection again when the cursor comes to one of its ends) }
procedure TSdOtaEditView.SetCursorPos(const Value: TOTAEditPos);
var
  E: TSciEdit;
  P, V: Integer;
begin
  E := Ed;
  if E = nil then Exit;
  EditPosPlace(E, Value, P, V);
  E.MoveCaretRaw(P, V);
end;

function TSdOtaEditView.GetTopPos: TOTAEditPos;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then
  begin
    Result := OtaEditPos(1, 1);
    Exit;
  end;
  Result.Line := E.Sci(SCI_DOCLINEFROMVISIBLE, E.Sci(SCI_GETFIRSTVISIBLELINE)) + 1;
  Result.Col := E.Sci(SCI_GETXOFFSET) div CharWidth + 1;
end;

procedure TSdOtaEditView.SetTopPos(const Value: TOTAEditPos);
var
  E: TSciEdit;
  L, C: Integer;
begin
  E := Ed;
  if E = nil then Exit;
  L := Value.Line - 1;
  if L < 0 then L := 0;
  E.Sci(SCI_SETFIRSTVISIBLELINE, E.Sci(SCI_VISIBLEFROMDOCLINE, L));
  C := Value.Col - 1;
  if C < 0 then C := 0;
  E.Sci(SCI_SETXOFFSET, C * CharWidth);
end;

function TSdOtaEditView.GetViewSize: TSize;
var
  E: TSciEdit;
begin
  Result.cx := 0;
  Result.cy := 0;
  E := Ed;
  if E = nil then Exit;
  Result.cx := E.ClientWidth div CharWidth;
  Result.cy := E.Sci(SCI_LINESONSCREEN);
end;

function TSdOtaEditView.PosToCharPos(Pos: Longint): TOTACharPos;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := OtaCharPos(1, 0) else Result := OffsetToCharPos(E, Pos);
end;

function TSdOtaEditView.CharPosToPos(CharPos: TOTACharPos): Longint;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := 0 else Result := CharPosToOffset(E, CharPos);
end;

procedure TSdOtaEditView.ConvertPos(EdPosToCharPos: Boolean; var EditPos: TOTAEditPos;
  var CharPos: TOTACharPos);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  if EdPosToCharPos then CharPos := OffsetToCharPos(E, EditPosToOffset(E, EditPos))
  else EditPos := OffsetToEditPos(E, CharPosToOffset(E, CharPos));
end;

{ Delphi's attribute of the text at a place (atComment, atReservedWord ...) and the line's marks }
procedure TSdOtaEditView.GetAttributeAtPos(const EdPos: TOTAEditPos; IncludeMargin: Boolean;
  var Element, LineFlag: Integer);
var
  E: TSciEdit;
  P, L, M: Integer;
begin
  Element := atWhiteSpace;
  LineFlag := 0;
  E := Ed;
  if E = nil then Exit;
  P := EditPosToOffset(E, EdPos);
  L := E.LineFromPos(P);
  M := E.MarkerGet(L);
  if M and (1 shl MK_EXEC) <> 0 then LineFlag := LineFlag or lfCurrentEIP;
  if M and (1 shl MK_BREAK) <> 0 then LineFlag := LineFlag or lfBreakpointEnabled;
  if M and (1 shl MK_BREAK_DISABLED) <> 0 then LineFlag := LineFlag or lfBreakpointDisabled;
  if M and (1 shl MK_BREAK_INVALID) <> 0 then LineFlag := LineFlag or lfBreakpointInvalid;
  if M and (1 shl MK_ERROR_LINE) <> 0 then LineFlag := LineFlag or lfErrorLine;
  if IncludeMargin and EditorOptions.ShowRightMargin and (EdPos.Col = EditorOptions.RightMargin + 1) then
  begin
    Element := RightMargin;
    Exit;
  end;
  { the token's attribute - Delphi 6's gives no MarkedBlock inside the block (measured) }
  Element := OtaAttributeAt(E, P);
end;

function OtaAttributeAt(Ed: TSciEdit; P: Integer): Integer;
var
  C: Char;
begin
  Result := atWhiteSpace;
  if (Ed = nil) or not Ed.Ready then Exit;
  { a file without highlighting: SyntaxOff everywhere, as Delphi 6's (measured) }
  if Ed.Language = slNone then
  begin
    Result := SyntaxOff;
    Exit;
  end;
  if (P < 0) or (P >= Ed.TextLength) then Exit;
  if P >= Ed.LineEndPos(Ed.LineFromPos(P)) then Exit;
  { an expert's highlighter: the code it gave the byte - styled first when it is not yet (the
    lines are styled as they are shown) }
  if Ed.Language = slExpert then
  begin
    Ed.StyleTo(P + 1);
    Result := Ed.StyleAt(P);
    Exit;
  end;
  C := Ed.CharAt(P);
  if C in [' ', #9, #13, #10, #0] then Exit;
  if Ed.Language = slPascal then
    case Ed.StyleAt(P) of
      SCE_PAS_IDENTIFIER: Result := atIdentifier;
      SCE_PAS_COMMENT, SCE_PAS_COMMENT2, SCE_PAS_COMMENTLINE: Result := atComment;
      SCE_PAS_PREPROCESSOR, SCE_PAS_PREPROCESSOR2: Result := atPreproc;
      SCE_PAS_NUMBER: Result := atNumber;
      SCE_PAS_HEXNUMBER: Result := atHex;
      SCE_PAS_WORD: Result := atReservedWord;
      SCE_PAS_STRING, SCE_PAS_STRINGEOL, SCE_PAS_CHARACTER, SCE_PAS_MULTILINESTRING: Result := atString;
      SCE_PAS_OPERATOR: Result := atSymbol;
      SCE_PAS_ASM: Result := atAssembler;
    else
      Result := atIdentifier;
    end
  else if Ed.IsIdentChar(C) then Result := atIdentifier
  else Result := atSymbol;
end;

function TSdOtaEditView.SameView(EditView: IOTAEditView): Boolean;
var
  F: ISdOtaFile;
begin
  Result := Supports(EditView, ISdOtaFile, F) and SameText(F.OtaFileName, OtaFileName);
end;

{ a cursor command of Delphi's editor (BlockMoveBegin) }
function TSdOtaEditView.BookmarkGoto(BookmarkID: Integer): Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (P <> nil) and (P.BookmarkLine(BookmarkID) >= 0);
  if not Result then Exit;
  P.Editor.BlockMoveBegin(True);
  P.GotoBookmark(BookmarkID);
  P.Editor.BlockMoveEnd;
end;

function TSdOtaEditView.BookmarkRecord(BookmarkID: Integer): Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (P <> nil) and (Ed <> nil) and (BookmarkID in [0..9]);
  if Result then P.SetBookmark(BookmarkID);
end;

function TSdOtaEditView.BookmarkToggle(BookmarkID: Integer): Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (P <> nil) and (BookmarkID in [0..9]);
  if Result then P.ToggleBookmark(BookmarkID);
end;

procedure TSdOtaEditView.Center(Row, Col: Integer);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  E.BlockMoveBegin(True);
  E.GotoLineCol(Row - 1, Col - 1, True);
  E.BlockMoveEnd;
end;

function TSdOtaEditView.GetBlock: IOTAEditBlock;
begin
  Result := TSdOtaEditBlock.Create(Self);
end;

function TSdOtaEditView.GetBookmarkPos(BookmarkID: Integer): TOTACharPos;
var
  L: Integer;
begin
  Result := OtaCharPos(0, 0);
  if Ed = nil then Exit;
  L := Page.BookmarkLine(BookmarkID);
  if L >= 0 then Result := OtaCharPos(L + 1, Page.BookmarkCol(BookmarkID));
end;

function TSdOtaEditView.GetBottomRow: Integer;
begin
  Result := GetTopRow + GetViewSize.cy;
end;

function TSdOtaEditView.GetBuffer: IOTAEditBuffer;
begin
  Result := FBufferRef;
end;

function TSdOtaEditView.GetEditWindow: INTAEditWindow;
begin
  Result := TSdOtaEditWindow.Create;
end;

function TSdOtaEditView.GetLastEditColumn: Integer;
begin
  Result := FBuffer.Module.State.LastEdit.Col;
end;

function TSdOtaEditView.GetLastEditRow: Integer;
begin
  Result := FBuffer.Module.State.LastEdit.Line;
end;

function TSdOtaEditView.GetLeftColumn: Integer;
begin
  Result := GetTopPos.Col;
end;

function TSdOtaEditView.GetPosition: IOTAEditPosition;
begin
  Result := TSdOtaEditPosition.Create(Self);
end;

function TSdOtaEditView.GetRightColumn: Integer;
begin
  Result := GetLeftColumn + GetViewSize.cx - 1;
end;

function TSdOtaEditView.GetTopRow: Integer;
begin
  Result := GetTopPos.Line;
end;

procedure TSdOtaEditView.MoveCursorToView;
var
  E: TSciEdit;
  Top, Bottom, L: Integer;
begin
  E := Ed;
  if E = nil then Exit;
  Top := GetTopRow - 1;
  Bottom := Top + E.Sci(SCI_LINESONSCREEN) - 1;
  L := E.CaretLine;
  if L < Top then E.MoveCaretKernel(E.PosFromLine(Top), 0)
  else if L > Bottom then E.MoveCaretKernel(E.PosFromLine(Bottom), 0);
end;

procedure TSdOtaEditView.MoveViewToCursor;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.Sci(SCI_SCROLLCARET);
end;

{ an editor command that moves the cursor: a cursor command of Delphi's editor (the block first) }
procedure TSdOtaEditView.CursorCommand(Msg: Cardinal);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  E.BlockMoveBegin(True);
  E.Sci(Msg);
  E.BlockMoveEnd;
end;

procedure TSdOtaEditView.PageDown;
begin
  CursorCommand(SCI_PAGEDOWN);
end;

procedure TSdOtaEditView.PageUp;
begin
  CursorCommand(SCI_PAGEUP);
end;

procedure TSdOtaEditView.Paint;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.Invalidate;
end;

function TSdOtaEditView.Scroll(DeltaRow: Integer; DeltaCol: Integer): Integer;
var
  E: TSciEdit;
  Before: Integer;
begin
  Result := 0;
  E := Ed;
  if E = nil then Exit;
  Before := E.Sci(SCI_GETFIRSTVISIBLELINE);
  E.Sci(SCI_LINESCROLL, DeltaCol, DeltaRow);
  Result := E.Sci(SCI_GETFIRSTVISIBLELINE) - Before;
end;

procedure TSdOtaEditView.SetTopLeft(TopRow, LeftCol: Integer);
var
  P: TOTAEditPos;
begin
  P := GetTopPos;
  if TopRow > 0 then P.Line := TopRow;
  if LeftCol > 0 then P.Col := LeftCol;
  SetTopPos(P);
end;

procedure TSdOtaEditView.SetTempMsg(const Msg: string);
begin
  if IDE <> nil then IDE.ShowStatus(Msg);
end;

{ the edit actions: the main window's commands, run on this view's file }
procedure TSdOtaEditView.Act(const Name: string);
begin
  if OtaHost = nil then Exit;
  if Page <> nil then OtaHost.ShowPage(Page);
  OtaHost.ExecuteAction(Name);
end;

{ the next or the previous page with a tab }
procedure TSdOtaEditView.OtherPage(Delta: Integer);
var
  I, K, N: Integer;
begin
  if OtaHost = nil then Exit;
  N := OtaHost.PageCount;
  if N = 0 then Exit;
  for I := 0 to N - 1 do
    if OtaHost.Pages(I) = OtaHost.ActivePage then
    begin
      K := I;
      repeat
        K := (K + Delta + N) mod N;
      until (K = I) or OtaHost.PageHasTab(OtaHost.Pages(K));
      OtaHost.ShowPage(OtaHost.Pages(K));
      Exit;
    end;
end;

procedure TSdOtaEditView.AddWatch; begin Act('RunAddWatchCommand'); end;
procedure TSdOtaEditView.AddWatchAtCursor; begin Act('RunAddWatchCommand'); end;
procedure TSdOtaEditView.BrowseSymbolAtCursor; begin Act('aBrowseSymbolAtCursor'); end;
procedure TSdOtaEditView.ClassComplete; begin Act('ecCompleteClass'); end;

procedure TSdOtaEditView.ClassNavigate(Reserved: TClassNavigateStyle);
var
  P: TEditorPage;
begin
  P := Page;
  if P <> nil then P.SimulateKey(VK_UP, [ssCtrl, ssShift]);
end;

procedure TSdOtaEditView.ClosePage; begin Act('FileCloseCommand'); end;
procedure TSdOtaEditView.CodeTemplate; begin Act('aTemplates'); end;

{ Delphi's: a message to the editor with the key code completion takes - the list (#0 with
  csManual, '.' without: its delay), the parameters (#1 with csManual, '(' without) -, handled
  when the expert's call is over }
procedure TSdOtaEditView.CodeCompletion(Style: TCodeCompleteStyle);
var
  P: TEditorPage;
  Key: Char;
begin
  P := Page;
  if (P = nil) or not P.HandleAllocated then Exit;
  if Style and csParamList <> 0 then
  begin
    if Style and csManual <> 0 then Key := #1 else Key := '(';
  end
  else if Style and csManual <> 0 then
    Key := #0
  else
    Key := '.';
  PostMessage(P.Handle, CM_SD_CODEINSIGHT, Ord(Key), 0);
end;

procedure TSdOtaEditView.EvaluateModify; begin Act('RunEvalModCommand'); end;
procedure TSdOtaEditView.HelpKeyword; begin Act('aTopicSearch'); end;
procedure TSdOtaEditView.IncrementalSearch; begin Act('SearchIncrementalCommand'); end;
{ Delphi's Ctrl+O O: the project's compiler options as directives at the caret - the switches,
  the stack sizes and image base, the application type, the warnings }
procedure TSdOtaEditView.InsertCompilerOptions;
const
  Letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  OnOff: array[Boolean] of string = ('OFF', 'ON');
var
  E: TSciEdit;
  P: TSdProject;
  S: string;
  C: Char;
  I, V: Integer;
begin
  E := Ed;
  if (E = nil) or (OtaHost = nil) or (OtaHost.Project = nil) then Exit;
  P := OtaHost.Project;
  S := '{$';
  for I := 1 to Length(Letters) do
  begin
    C := Letters[I];
    V := P.OptInt('Compiler', C, CompilerSwitchDefault(C));
    if I > 1 then S := S + ',';
    case C of
      'A', 'Z': S := S + C + IntToStr(V);
      'Y':
        case V of
          0: S := S + 'Y-';
          1: S := S + 'YD';
        else
          S := S + 'Y+';
        end;
    else
      if V <> 0 then S := S + C + '+' else S := S + C + '-';
    end;
  end;
  S := S + '}'#13#10 + Format('{$MINSTACKSIZE $%.8x}'#13#10'{$MAXSTACKSIZE $%.8x}'#13#10'{$IMAGEBASE $%.8x}'#13#10,
    [P.OptInt('Linker', 'MinStackSize', 16384), P.OptInt('Linker', 'MaxStackSize', 1048576),
     P.OptInt('Linker', 'ImageBase', $400000)]);
  if not P.IsPackage then
    if P.OptInt('Linker', 'ConsoleApp', 1) = 0 then S := S + '{$APPTYPE CONSOLE}'#13#10
    else S := S + '{$APPTYPE GUI}'#13#10;
  for I := Low(CompilerWarnings) to High(CompilerWarnings) do
    S := S + Format('{$WARN %s %s}'#13#10, [CompilerWarnings[I].Ident,
      OnOff[P.OptInt('Compiler', CompilerWarnings[I].Key, Ord(WarningOnByDefault(CompilerWarnings[I]))) <> 0]]);
  E.ReplaceSel(OtaToEditor(Page, S));
end;

{ Delphi's Shift+Ctrl+G: a new GUID in brackets and quotes at the caret }
procedure TSdOtaEditView.InsertNewGUID;
var
  G: TGUID;
  E: TSciEdit;
  S: string;
begin
  E := Ed;
  if (E = nil) or (CreateGUID(G) <> S_OK) then Exit;
  S := '[''' + GUIDToString(G) + ''']';
  E.ReplaceSel(S);
end;

procedure TSdOtaEditView.InspectAtCursor; begin Act('RunInspectCommand'); end;
procedure TSdOtaEditView.CompileProject; begin Act('ProjectCompileCommand'); end;
procedure TSdOtaEditView.NextError; begin if OtaHost <> nil then OtaHost.StepMessage(1); end;
procedure TSdOtaEditView.NextPage; begin OtherPage(1); end;
procedure TSdOtaEditView.OpenFile; begin Act('FileOpenCommand'); end;
procedure TSdOtaEditView.OpenFileAtCursor; begin Act('aOpenFileAtCursor'); end;
procedure TSdOtaEditView.PriorError; begin if OtaHost <> nil then OtaHost.StepMessage(-1); end;
procedure TSdOtaEditView.PriorPage; begin OtherPage(-1); end;
procedure TSdOtaEditView.ProgramReset; begin Act('RunResetCommand'); end;
procedure TSdOtaEditView.RunProgram; begin Act('RunRunCommand'); end;
procedure TSdOtaEditView.RunToCursor; begin Act('RunGotoCursorCommand'); end;
procedure TSdOtaEditView.SaveAll; begin Act('FileSaveAllCommand'); end;
procedure TSdOtaEditView.Save; begin Act('FileSaveCommand'); end;
procedure TSdOtaEditView.SaveAs; begin Act('FileSaveAsCommand'); end;
procedure TSdOtaEditView.StepOver; begin Act('RunStepOverCommand'); end;
{ Delphi 6 swaps later (measured): the request is posted - by the time it runs, an expert has let go
  of the editors it replaces (Delphi 6 raises an exception for one still held) }
procedure TSdOtaEditView.SwapSourceFormView;
begin
  if OtaHost <> nil then OtaHost.SwapSourceFormLater(Page);
end;
procedure TSdOtaEditView.SwapCPPHeader; begin end;
procedure TSdOtaEditView.ToggleFormUnit; begin Act('ViewToggleFormCommand'); end;
procedure TSdOtaEditView.TraceInto; begin Act('RunTraceIntoCommand'); end;
procedure TSdOtaEditView.TraceToSource; begin Act('RunTraceToSourceCommand'); end;
procedure TSdOtaEditView.ViewExplorer; begin Act('ViewCodeExplorerCommand'); end;
procedure TSdOtaEditView.ViewForms; begin Act('ViewFormCommand'); end;
procedure TSdOtaEditView.ViewObjectInspector; begin Act('ViewObjInspCommand'); end;
procedure TSdOtaEditView.ViewUnits; begin Act('ViewUnitCommand'); end;
procedure TSdOtaEditView.WindowList; begin Act('ViewWindowListCommand'); end;
procedure TSdOtaEditView.ZoomWindow; begin end;
procedure TSdOtaEditView.NextBufferView; begin OtherPage(1); end;
procedure TSdOtaEditView.PreviousBufferView; begin OtherPage(-1); end;

{ ---------------------------------------------------------------- TSdOtaEditPosition }

constructor TSdOtaEditPosition.Create(AView: TSdOtaEditView);
begin
  inherited Create;
  FView := AView;
  FViewRef := AView;
end;

function TSdOtaEditPosition.Ed: TSciEdit;
begin
  Result := FView.Ed;
end;

function TSdOtaEditPosition.Page: TEditorPage;
begin
  Result := FView.Page;
end;

function TSdOtaEditPosition.Caret: Integer;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := 0 else Result := E.CaretPos;
end;

{ CaretTo, CharacterOf and ColumnOf work on the editor E (not nil) the caller has found already:
  a loop of MoveCursor asks them for every character (GetCharacter and GetColumn find it first).
  CaretTo: the caret put at P, nothing else - inside a cursor command bracketed by the block's
  BlockMoveBegin / BlockMoveEnd }
procedure TSdOtaEditPosition.CaretTo(E: TSciEdit; P: Integer);
begin
  if P < 0 then P := 0;
  if P > E.TextLength then P := E.TextLength;
  E.Sci(SCI_SETEMPTYSELECTION, P);
  E.Sci(SCI_CHOOSECARETX);
end;

function TSdOtaEditPosition.CharacterOf(E: TSciEdit): Char;
var
  P: Integer;
begin
  P := E.CaretPos;
  if P >= E.TextLength then Result := #0
  else if P >= E.LineEndPos(E.LineFromPos(P)) then Result := #13
  else Result := E.CharAt(P);
end;

function TSdOtaEditPosition.ColumnOf(E: TSciEdit): Integer;
begin
  Result := OffsetColumn(E, E.CaretPos) + E.Sci(SCI_GETSELECTIONNCARETVIRTUALSPACE, 0);
end;

{ a cursor command of Delphi's editor: without Persistent blocks it collapses the block first (the
  user's moves alike: their block calls see it) }
function TSdOtaEditPosition.KernelMove(P: Integer): Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := E <> nil;
  if Result then E.MoveCaretKernel(P, 0);
end;

{ Delphi 6's classes of its editor (the callbacks coreide70 gives its kernel: EkIsWordChar,
  EkIsWhiteSpace, EkIsSpecialChar): 0 a word character - a letter, a digit, '_', a byte of a
  character beyond ASCII -, 1 white space - a tab or a space only -, 2 anything else (special),
  the line end (#13) and the file's end (#0) too }
function TSdOtaEditPosition.CharClass(C: Char): Integer;
begin
  if C in ['A'..'Z', 'a'..'z', '0'..'9', '_', #128..#255] then Result := 0
  else if C in [' ', #9] then Result := 1
  else Result := 2;
end;

procedure TSdOtaEditPosition.Align(Magnitude: Integer);
var
  E: TSciEdit;
  Col: Integer;
begin
  E := Ed;
  if (E = nil) or (Magnitude < 1) then Exit;
  Col := GetColumn;
  if Col < Magnitude then InsertEditorText(StringOfChar(' ', Magnitude - Col));
end;

{ Delphi's Backspace and Delete: before the first character the typing rule of the block
  (BlockBeforeTyping) - a marked block it deletes counts as that character }
function TSdOtaEditPosition.BackspaceDelete(HowMany: Integer): Boolean;
var
  E: TSciEdit;
  P, A: Integer;
begin
  E := Ed;
  Result := (E <> nil) and (HowMany > 0);
  if not Result then Exit;
  if E.BlockBeforeTyping then Dec(HowMany);
  P := Caret;
  A := P;
  while (HowMany > 0) and (A > 0) do
  begin
    A := E.Sci(SCI_POSITIONBEFORE, A);
    Dec(HowMany);
  end;
  if A < P then E.DeleteRange(A, P - A);
  E.MoveCaretRaw(A, 0);
end;

function TSdOtaEditPosition.DeleteChars(HowMany: Integer): Boolean;
var
  E: TSciEdit;
  P, B: Integer;
begin
  E := Ed;
  Result := (E <> nil) and (HowMany > 0);
  if not Result then Exit;
  if E.BlockBeforeTyping then Dec(HowMany);
  P := Caret;
  B := P;
  while (HowMany > 0) and (B < E.TextLength) do
  begin
    B := E.Sci(SCI_POSITIONAFTER, B);
    Dec(HowMany);
  end;
  if B > P then E.DeleteRange(P, B - P);
end;

function TSdOtaEditPosition.DistanceToTab(Direction: TSearchDirection): Integer;
var
  E: TSciEdit;
  W, Col: Integer;
begin
  Result := 0;
  E := Ed;
  if E = nil then Exit;
  W := E.Sci(SCI_GETTABWIDTH);
  if W <= 0 then W := 8;
  Col := GetColumn - 1;
  if Direction = sdForward then Result := W - Col mod W
  else
  begin
    Result := Col mod W;
    if (Result = 0) and (Col > 0) then Result := W;
  end;
end;

{ the byte at the cursor, as Delphi's buffer has it: #13 at a line's end (Delphi keeps CR LF,
  whatever the file has), #0 at the file's end }
function TSdOtaEditPosition.GetCharacter: Char;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := #0 else Result := CharacterOf(E);
end;

function TSdOtaEditPosition.GetColumn: Integer;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := 1 else Result := ColumnOf(E);
end;

function TSdOtaEditPosition.GetIsSpecialCharacter: Boolean;
begin
  Result := CharClass(GetCharacter) = 2;
end;

function TSdOtaEditPosition.GetIsWhitespace: Boolean;
begin
  Result := CharClass(GetCharacter) = 1;
end;

function TSdOtaEditPosition.GetIsWordCharacter: Boolean;
begin
  Result := CharClass(GetCharacter) = 0;
end;

function TSdOtaEditPosition.GetLastRow: Integer;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := 0 else Result := E.LineCount;
end;

function TSdOtaEditPosition.GetReplaceOptions: IOTAReplaceOptions;
begin
  Result := OtaModules.SearchOptions;
end;

function TSdOtaEditPosition.GetRow: Integer;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := 1 else Result := E.CaretLine + 1;
end;

{ Delphi 6's texts of the search's error codes (measured) - 0 is none: a pattern not found is no
  error }
function TSdOtaEditPosition.GetSearchErrorString(ErrorCode: Integer): string;
const
  Texts: array[0..14] of string = ('',
    'Tried to search selected text from cursor but cursor is outside selected text',
    'Tried to search selected text but no text is selected',
    'Tried to search selected text but no text is selected',
    'The search string cannot be blank.',
    'Search pattern too big',
    'Too many {}s',
    'Unmatched ()s',
    'Unmatched {}s',
    'A * or + operand could be empty',
    'Cannot nest the a *, +, or ? operator',
    'Invalid [] range',
    'Unmatched []s',
    'A ?, +, or * should follow a character',
    'Trailing ''\''');
begin
  if (ErrorCode >= Low(Texts)) and (ErrorCode <= High(Texts)) then Result := Texts[ErrorCode]
  else Result := 'Internal error';
end;

function TSdOtaEditPosition.GetSearchOptions: IOTASearchOptions;
begin
  Result := OtaModules.SearchOptions;
end;

{ Delphi's GotoLine: a line of 0 or less opens the Go to Line Number dialog }
function TSdOtaEditPosition.GotoLine(LineNumber: Integer): Boolean;
var
  E: TSciEdit;
begin
  Result := False;
  E := Ed;
  if E = nil then Exit;
  if LineNumber <= 0 then
  begin
    if OtaHost = nil then Exit;
    if Page <> nil then OtaHost.ShowPage(Page);
    Result := OtaHost.ExecuteAction('SearchGoToCommand');
    Exit;
  end;
  Result := LineNumber <= E.LineCount;
  if Result then KernelMove(E.PosFromLine(LineNumber - 1));
end;

procedure TSdOtaEditPosition.InsertBlock(const Block: IOTAEditBlock);
begin
  if Block <> nil then InsertText(Block.Text);
end;

{ Delphi's InsertCharacter is a key press (the edit control's HandleKeyPress): after the block's
  typing rule the character is typed - the page's handlers, Auto-close pairs and the insert mode
  see it -, a line break and a tab as their keys, a backspace as BackspaceDelete. A byte beyond
  ASCII goes in as text: in UTF-8 mode, the IDE's code page, it is no character of its own. }
procedure TSdOtaEditPosition.InsertCharacter(Character: Char);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  if Character = #8 then
  begin
    BackspaceDelete(1);
    Exit;
  end;
  E.BlockBeforeTyping;
  case Character of
    #13, #10: E.PlayKey(VK_RETURN, []);
    #9: E.PlayKey(VK_TAB, []);
    #32..#126: E.PlayChar(Character);
  else
    InsertEditorText(OtaToEditor(Page, Character));
  end;
end;

{ Delphi's InsertFile: the file in its own encoding (as Read Block from File; no name: that
  command's dialog), after the block's typing rule; with Persistent blocks the text read becomes
  the block, without them the block is collapsed (hidden) at the cursor after it }
procedure TSdOtaEditPosition.InsertFile(const FileName: string);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  if FileName = '' then
  begin
    E.ExecCommand(ecBlockRead, 0);
    Exit;
  end;
  if not FileExistsU(FileName) then Exit;
  E.BlockBeforeTyping;
  MarkInserted(InsertEditorText(ReadSourceFileAs(FileName, E.Encoding)));
end;

{ Delphi's InsertText: after the block's typing rule, the text at the cursor (virtual space
  filled with blanks first), the cursor after it; with Persistent blocks the block follows }
procedure TSdOtaEditPosition.InsertText(const Text: string);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  E.BlockBeforeTyping(True);
  InsertEditorText(OtaToEditor(Page, Text));
end;

{ editor text at the caret, after the virtual space there (filled with blanks); the caret after
  it. The result: where the text starts }
function TSdOtaEditPosition.InsertEditorText(const S: string): Integer;
var
  E: TSciEdit;
  P, V: Integer;
  T: string;
begin
  Result := 0;
  E := Ed;
  if E = nil then Exit;
  P := Caret;
  V := E.Sci(SCI_GETSELECTIONNCARETVIRTUALSPACE, 0);
  T := S;
  if V > 0 then T := StringOfChar(' ', V) + T;
  E.InsertText(P, T);
  E.MoveCaretRaw(P + Length(T), 0);
  Result := P + V;
end;

{ Delphi's Move: a row or a column of 0 or less is the cursor's, the column at most 1024, the row
  at most the last; a cursor command of the editor (KernelMove). True when the cursor moved. }
function TSdOtaEditPosition.MoveTo(Row, Col: Integer): Boolean;
var
  E: TSciEdit;
  Before, After: TOTAEditPos;
  P, V: Integer;
begin
  Result := False;
  E := Ed;
  if E = nil then Exit;
  Before := FView.GetCursorPos;
  if Row <= 0 then Row := Before.Line;
  if Col <= 0 then Col := Before.Col;
  if Col > 1024 then Col := 1024;
  if Row > E.LineCount then Row := E.LineCount;
  EditPosPlace(E, OtaEditPos(Row, Col), P, V);
  E.MoveCaretKernel(P, V);
  After := FView.GetCursorPos;
  Result := (After.Line <> Before.Line) or (After.Col <> Before.Col);
end;

function TSdOtaEditPosition.MoveBOL: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and KernelMove(E.PosFromLine(E.CaretLine));
end;

function TSdOtaEditPosition.MoveEOL: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and KernelMove(E.LineEndPos(E.CaretLine));
end;

function TSdOtaEditPosition.MoveEOF: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and KernelMove(E.TextLength);
end;

{ IOTAEditPosition.MoveCursor as Delphi 6 does it (TOTAEditView.MoveCursor and its editor
  kernel's cursor skip, dfwedit.dll): the class of the mask - word, non-word, white, non-white,
  special, non-special characters - is skipped OVER, the cursor moving while the character in its
  direction is of the class, inside its line; ToolsAPI's comment ("skip to the next ...") says it
  otherwise. Across line ends, with mmSkipStream only (without it a skip stays in its line, measured
  in Delphi 6): a word skip to the left that cannot move at a line's start goes to the end of the
  line above, a word or white skip to the right at a line's end goes to the start of the next line,
  a white skip to the left at a line's start goes on from the end of the line above, and a white
  skip goes on over the white space and line ends around it (TOTAEditView's loop over GetCharacter
  in tab, CR and space). }
function TSdOtaEditPosition.MoveCursor(MoveMask: TMoveCursorMasks): Boolean;
var
  E: TSciEdit;
  Kind: Integer;
  Right, Stream: Boolean;
  C, Prev: Char;

  function InClass(Ch: Char): Boolean;
  var
    K: Integer;
  begin
    K := CharClass(Ch);
    case Kind of
      mmSkipWord: Result := K = 0;
      mmSkipNonWord: Result := K <> 0;
      mmSkipWhite: Result := K = 1;
      mmSkipNonWhite: Result := K <> 1;
      mmSkipSpecial: Result := K = 2;
      mmSkipNonSpecial: Result := K <> 2;
    else
      Result := False;
    end;
  end;

  { one skip of the kernel }
  procedure Skip;
  var
    P, Start, Line, LineStart, LineEnd: Integer;
  begin
    P := E.CaretPos;
    Line := E.LineFromPos(P);
    LineStart := E.PosFromLine(Line);
    LineEnd := E.LineEndPos(Line);
    if P > LineEnd then P := LineEnd;
    if Right then
    begin
      if Stream and ((Kind = mmSkipWord) or (Kind = mmSkipWhite)) and (P >= LineEnd) then
      begin
        if Line + 1 < E.LineCount then CaretTo(E, E.PosFromLine(Line + 1));
        Exit;
      end;
      while (P < LineEnd) and InClass(E.CharAt(P)) do Inc(P);
    end
    else
    begin
      if Stream and (Kind = mmSkipWhite) and (P <= LineStart) and (Line > 0) then
      begin
        Dec(Line);
        LineStart := E.PosFromLine(Line);
        P := E.LineEndPos(Line);
      end;
      Start := P;
      while (P > LineStart) and InClass(E.CharAt(P - 1)) do Dec(P);
      if Stream and (Kind = mmSkipWord) and (P = Start) and (P = LineStart) and (Line > 0) then
        P := E.LineEndPos(Line - 1);
    end;
    CaretTo(E, P);
  end;

  function White(Ch: Char): Boolean;
  begin
    Result := Ch in [#9, #13, ' '];
  end;

  { the cursor's row (GetRow) }
  function Row: Integer;
  begin
    Result := E.CaretLine + 1;
  end;

  { one more skip of the white loop: False when it could not move (the file's end) }
  function SkipOn: Boolean;
  var
    Before: Integer;
  begin
    Before := E.CaretPos;
    Prev := C;
    Skip;
    C := CharacterOf(E);
    Result := E.CaretPos <> Before;
  end;

begin
  E := Ed;
  Result := (E <> nil) and (Row <= E.LineCount);
  if not Result then Exit;
  Kind := MoveMask and $0F;
  Right := MoveMask and mmSkipRight <> 0;
  Stream := MoveMask and mmSkipStream <> 0;
  { a cursor command of the editor (the skip): the block first, as KernelMove }
  E.BlockMoveBegin(True);
  try
    Skip;
    if Stream and (MoveMask and $07 = mmSkipWhite) then
    begin
      C := CharacterOf(E);
      Prev := C;
      repeat
        while (Row < E.LineCount) and (Row <> 1) and (ColumnOf(E) = 1) and White(C) do
          if not SkipOn then Break;
        if not (Right and (ColumnOf(E) <> 1) and White(Prev) and White(C)) then Break;
      until not SkipOn;
    end;
    E.Sci(SCI_SCROLLCARET);
  finally
    E.BlockMoveEnd;
  end;
end;

{ Delphi's MoveReal is Move on the line number frozen by the edits (D6 Studio has none of them:
  the line now), the column a screen column }
function TSdOtaEditPosition.MoveReal(Row, Col: Integer): Boolean;
begin
  Result := MoveTo(Row, Col);
end;

{ Delphi 6's MoveRelative (measured): a Move by the distances - past a line's end into virtual
  space, never across a line's end, the row and the column 1 at least }
function TSdOtaEditPosition.MoveRelative(Row, Col: Integer): Boolean;
var
  R, C: Integer;
begin
  R := GetRow + Row;
  if R < 1 then R := 1;
  C := GetColumn + Col;
  if C < 1 then C := 1;
  Result := MoveTo(R, C);
end;

{ Delphi's Paste (Edkrnl.ClipPaste): without Persistent blocks a marked block is deleted first
  (Overwrite blocks) and the block is collapsed at the cursor afterwards; with them the text
  pasted becomes the block }
procedure TSdOtaEditPosition.Paste;
var
  E: TSciEdit;
  P: Integer;
begin
  E := Ed;
  if E = nil then Exit;
  E.BlockBeforeTyping;
  P := Caret;
  E.Paste;
  MarkInserted(P);
end;

{ Delphi's insertion from a callback (InsertFile, Paste): the text from P to the cursor becomes the
  block - of the kind the block has - with Persistent blocks; without them the block is collapsed
  (hidden) at the cursor }
procedure TSdOtaEditPosition.MarkInserted(P: Integer);
var
  E: TSciEdit;
  Blk: TSciBlock;
  M: TSciBlockMode;
begin
  E := Ed;
  if E = nil then Exit;
  if not EditorOptions.PersistentBlocks then
  begin
    E.BlockCollapse;
    Exit;
  end;
  E.GetBufferBlock(Blk);
  M := Blk.Mode;
  Blk.Mode := sbNonInclusive;
  Blk.A := P;
  Blk.B := Caret;
  Blk.Hidden := False;
  E.SetBufferBlock(Blk);
  if M <> sbNonInclusive then E.BlockSetMode(M, False);
end;

function TSdOtaEditPosition.ReadChars(NumberOfCharacters: Integer): string;
var
  E: TSciEdit;
  P, B, Len: Integer;
begin
  Result := '';
  E := Ed;
  if (E = nil) or (NumberOfCharacters <= 0) then Exit;
  P := E.CaretPos;
  B := P;
  Len := E.TextLength;
  while (NumberOfCharacters > 0) and (B < Len) do
  begin
    B := E.Sci(SCI_POSITIONAFTER, B);
    Dec(NumberOfCharacters);
  end;
  Result := OtaFromEditor(Page, E.GetRange(P, B));
end;

{ the range of a search or a replacement as Delphi 6's editor has it (measured): Selected, the
  marked block (none: error 2), else the whole text; an empty pattern: error 4 }
function TSdOtaEditPosition.SearchRange(E: TSciEdit; const Pattern: string; Selected: Boolean;
  var ErrorCode, Lo, Hi: Integer): Boolean;
begin
  Result := False;
  if Pattern = '' then
  begin
    ErrorCode := 4;
    Exit;
  end;
  Lo := 0;
  Hi := E.TextLength;
  if Selected and not E.BlockMarkedSpan(Lo, Hi) then
  begin
    ErrorCode := 2;
    Exit;
  end;
  Result := True;
end;

{ the search's range (SearchRange); FromCursor, from the cursor (error 1 when it lies outside the
  block), else from the range's start - its end backward }
function TSdOtaEditPosition.FindMatch(const Pattern: string; CaseSensitive, RegExp, Selected, FromCursor,
  Forward: Boolean; var ErrorCode, MatchStart, MatchEnd: Integer): Boolean;
var
  E: TSciEdit;
  Lo, Hi, From: Integer;
begin
  Result := False;
  ErrorCode := 0;
  E := Ed;
  if (E = nil) or not SearchRange(E, Pattern, Selected, ErrorCode, Lo, Hi) then Exit;
  if FromCursor then
  begin
    From := E.CaretPos;
    if (From < Lo) or (From > Hi) then
    begin
      ErrorCode := 1;
      Exit;
    end;
  end
  else if Forward then From := Lo
  else From := Hi;
  if Forward then
    Result := E.FindSpan(Pattern, CaseSensitive, OtaModules.SearchOptions.WordBoundary, RegExp, From, Hi,
      MatchStart, MatchEnd)
  else
    Result := E.FindSpan(Pattern, CaseSensitive, OtaModules.SearchOptions.WordBoundary, RegExp, From, Lo,
      MatchStart, MatchEnd);
end;

{ a match: the cursor after it - backward before it, so that the next search goes on from there -,
  no block left (Delphi 6's editor moves its cursor so, measured); not found: the cursor stays }
function TSdOtaEditPosition.Find(const Pattern: string; CaseSensitive, RegExp, Selected, FromCursor,
  Forward: Boolean; var ErrorCode: Integer): Boolean;
var
  S, F: Integer;
begin
  Result := FindMatch(Pattern, CaseSensitive, RegExp, Selected, FromCursor, Forward, ErrorCode, S, F);
  if not Result then Exit;
  if Forward then Ed.MoveCaretKernel(F, 0) else Ed.MoveCaretKernel(S, 0);
  Ed.Sci(SCI_SCROLLCARET);
end;

{ All: every match of the range at once; else the next match, the cursor after the replacement.
  The error codes are Find's }
function TSdOtaEditPosition.DoReplace(const Pattern, ReplaceText: string; CaseSensitive, RegExp, Selected,
  FromCursor: Boolean; Direction: TSearchDirection; All: Boolean; var ErrorCode: Integer): Integer;
var
  E: TSciEdit;
  Lo, Hi, S, F: Integer;
  O: IOTAReplaceOptions;
begin
  Result := 0;
  ErrorCode := 0;
  LastWasReplace := True;
  E := Ed;
  if E = nil then Exit;
  O := OtaModules.SearchOptions;
  if All then
  begin
    if not SearchRange(E, Pattern, Selected, ErrorCode, Lo, Hi) then Exit;
    { the whole text: to its end as the replacements change it }
    if not Selected then Hi := -1;
    if FromCursor then
      if Direction = sdForward then Lo := E.CaretPos else Hi := E.CaretPos;
    { the editor's search takes the IDE's strings (TSciEdit converts them) }
    Result := E.ReplaceAll(Pattern, ReplaceText, CaseSensitive, O.WordBoundary, RegExp, Lo, Hi);
  end
  else if FindMatch(Pattern, CaseSensitive, RegExp, Selected, FromCursor, Direction = sdForward, ErrorCode, S, F) then
  begin
    E.SetSel(S, F);
    if E.ReplaceCurrent(Pattern, ReplaceText, CaseSensitive, O.WordBoundary, RegExp) then Result := 1;
    E.MoveCaretKernel(E.CaretPos, 0);
  end;
end;

function TSdOtaEditPosition.RepeatLastSearchOrReplace: Boolean;
begin
  if LastWasReplace then Result := ReplaceAgain > 0 else Result := SearchAgain;
end;

{ as Search: the options are these alone - one match replaced (Delphi 6's, measured); WholeFile False,
  in the marked block }
function TSdOtaEditPosition.Replace(const Pattern, ReplaceText: string; CaseSensitive,
  RegularExpression, WholeFile: Boolean; Direction: TSearchDirection; var ErrorCode: Integer): Integer;
var
  O: IOTAReplaceOptions;
begin
  O := SetSearchOptions(Pattern, CaseSensitive, RegularExpression, WholeFile, Direction);
  O.ReplaceText := ReplaceText;
  O.ReplaceAll := False;
  Result := DoReplace(Pattern, ReplaceText, CaseSensitive, RegularExpression, not WholeFile, False, Direction,
    False, ErrorCode);
end;

{ the replacement the options say; FromCursor, the options' own or from the cursor }
function TSdOtaEditPosition.ReplaceWithOptions(FromCursor: Boolean): Integer;
var
  O: IOTAReplaceOptions;
  Err: Integer;
begin
  O := OtaModules.SearchOptions;
  Result := DoReplace(O.SearchText, O.ReplaceText, O.CaseSensitive, O.RegularExpression, not O.WholeFile,
    FromCursor, O.Direction, O.ReplaceAll, Err);
end;

function TSdOtaEditPosition.Replace: Integer;
begin
  Result := ReplaceWithOptions(OtaModules.SearchOptions.FromCursor);
end;

{ the next match from the cursor (Delphi 6's, measured) }
function TSdOtaEditPosition.ReplaceAgain: Integer;
begin
  Result := ReplaceWithOptions(True);
end;

{ Delphi's TCursorPreserver: the row and the column (values - later edits do not move them);
  Restore is a Move there }
procedure TSdOtaEditPosition.Save;
var
  P: TOTAEditPos;
begin
  if Ed = nil then Exit;
  P := FView.GetCursorPos;
  FView.Buffer.Module.State.Positions.Add(Pointer(P.Line));
  FView.Buffer.Module.State.Positions.Add(Pointer(P.Col));
end;

procedure TSdOtaEditPosition.Restore;
var
  L: TList;
  Row, Col: Integer;
begin
  L := FView.Buffer.Module.State.Positions;
  if L.Count < 2 then Exit;
  Row := Integer(L[L.Count - 2]);
  Col := Integer(L[L.Count - 1]);
  L.Count := L.Count - 2;
  MoveTo(Row, Col);
end;

{ the characters from the cursor on (rfBackward: before it) that belong to Valid }
function TSdOtaEditPosition.Rip(const Valid: TSysCharSet; RipFlags: Integer): string;
var
  E: TSciEdit;
  S: TSysCharSet;
  P: Integer;
  C: Char;
  Ok: Boolean;
begin
  Result := '';
  E := Ed;
  if E = nil then Exit;
  S := Valid;
  if RipFlags and rfIncludeUpperAlphaChars <> 0 then S := S + ['A'..'Z'];
  if RipFlags and rfIncludeLowerAlphaChars <> 0 then S := S + ['a'..'z'];
  if RipFlags and rfIncludeNumericChars <> 0 then S := S + ['0'..'9'];
  if RipFlags and rfIncludeSpecialChars <> 0 then
    S := S + ['!'..'/', ':'..'@', '['..'`', '{'..'~'];
  C := #0;
  P := Caret;
  repeat
    if RipFlags and rfBackward <> 0 then
    begin
      if P <= 0 then Break;
      C := E.CharAt(P - 1);
    end
    else
    begin
      if P >= E.TextLength then Break;
      C := E.CharAt(P);
    end;
    if C in [#13, #10] then Break;
    Ok := C in S;
    if RipFlags and rfInvertLegalChars <> 0 then Ok := not Ok;
    if not Ok then Break;
    if RipFlags and rfBackward <> 0 then
    begin
      Result := C + Result;
      Dec(P);
    end
    else
    begin
      Result := Result + C;
      Inc(P);
    end;
  until False;
  Result := OtaFromEditor(Page, Result);
end;

function TSdOtaEditPosition.RipText(const ValidChars: TSysCharSet; RipFlags: Integer): string;
begin
  Result := Rip(ValidChars, RipFlags);
end;

function TSdOtaEditPosition.RipText(const ValidChars: string; RipFlags: Integer): string;
var
  S: TSysCharSet;
  I: Integer;
begin
  S := [];
  for I := 1 to Length(ValidChars) do Include(S, ValidChars[I]);
  Result := Rip(S, RipFlags);
end;

{ the options are these alone (Delphi's TOTAEditView.Search makes its search record anew: no whole
  words, not from the cursor); SearchAgain goes on with them. As Delphi 6's (measured): WholeFile
  False searches the marked block (none: error 2), True the whole file - from its start, the end
  backward; a pattern not found is no error (0). Delphi 6's finds nothing backward; D6 Studio's
  does. }
function TSdOtaEditPosition.Search(const Pattern: string; CaseSensitive, RegularExpression,
  WholeFile: Boolean; Direction: TSearchDirection; var ErrorCode: Integer): Boolean;
begin
  SetSearchOptions(Pattern, CaseSensitive, RegularExpression, WholeFile, Direction);
  LastWasReplace := False;
  Result := Find(Pattern, CaseSensitive, RegularExpression, not WholeFile, False, Direction = sdForward, ErrorCode);
end;

{ the explicit Search's and Replace's options: these alone, from the range's start, no whole words }
function TSdOtaEditPosition.SetSearchOptions(const Pattern: string; CaseSensitive, RegularExpression,
  WholeFile: Boolean; Direction: TSearchDirection): IOTAReplaceOptions;
begin
  Result := OtaModules.SearchOptions;
  Result.SearchText := Pattern;
  Result.CaseSensitive := CaseSensitive;
  Result.RegularExpression := RegularExpression;
  Result.WholeFile := WholeFile;
  Result.Direction := Direction;
  Result.WordBoundary := False;
  Result.FromCursor := False;
end;

{ the search the options say; FromCursor, the options' own or from the cursor }
function TSdOtaEditPosition.SearchWithOptions(FromCursor: Boolean): Boolean;
var
  O: IOTAReplaceOptions;
  Err: Integer;
begin
  O := OtaModules.SearchOptions;
  LastWasReplace := False;
  Result := Find(O.SearchText, O.CaseSensitive, O.RegularExpression, not O.WholeFile, FromCursor,
    O.Direction = sdForward, Err);
end;

function TSdOtaEditPosition.Search: Boolean;
begin
  Result := SearchWithOptions(OtaModules.SearchOptions.FromCursor);
end;

{ the next match from the cursor (Delphi 6's, measured) }
function TSdOtaEditPosition.SearchAgain: Boolean;
begin
  Result := SearchWithOptions(True);
end;

{ Delphi's Tab moves the cursor by Magnitude tab stops - back for a negative one -, its column kept
  between 1 and 1024; nothing is inserted, the block stays (a write of the cursor) }
procedure TSdOtaEditPosition.Tab(Magnitude: Integer);
var
  I, Col: Integer;
  P: TOTAEditPos;
begin
  if Ed = nil then Exit;
  for I := 1 to Abs(Magnitude) do
  begin
    P := FView.GetCursorPos;
    if Magnitude > 0 then Col := P.Col + DistanceToTab(sdForward)
    else Col := P.Col - DistanceToTab(sdBackward);
    if Col < 1 then Col := 1;
    if Col > 1024 then Col := 1024;
    FView.SetCursorPos(OtaEditPos(P.Line, Col));
  end;
end;

{ ---------------------------------------------------------------- TSdOtaEditBlock }

constructor TSdOtaEditBlock.Create(AView: TSdOtaEditView);
begin
  inherited Create;
  FView := AView;
  FViewRef := AView;
end;

function TSdOtaEditBlock.Ed: TSciEdit;
begin
  Result := FView.Ed;
end;

function TSdOtaEditBlock.State: TSdOtaEditState;
begin
  Result := FView.Buffer.Module.State;
end;

{ an end of the block as Delphi's Starting / Ending Row and Column give it: a stream block's first
  or second end as it is (row, character index + 1 - in no order), a column block's top-left or
  bottom-right corner (row, column) whichever way it was made; (0, 0) without one }
function TSdOtaEditBlock.Corner(Last: Boolean): TOTACharPos;
var
  E: TSciEdit;
  Blk: TSciBlock;
  P, Row, Col: Integer;
begin
  Result := OtaCharPos(0, 0);
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  if Blk.Mode = sbColumn then
  begin
    if (Blk.Rows.Left < 0) or (Blk.Rows.Top < 0) or (Blk.Rows.Right < 0) or (Blk.Rows.Bottom < 0) then Exit;
    Row := Blk.Rows.Top;
    Col := Blk.Rows.Left;
    if Last = (Blk.Rows.Bottom > Row) then Row := Blk.Rows.Bottom;
    if Last = (Blk.Rows.Right > Col) then Col := Blk.Rows.Right;
    Result := OtaCharPos(Row + 1, Col + 1);
  end
  else
  begin
    if Last then P := Blk.B else P := Blk.A;
    if P < 0 then Exit;
    Result := OffsetToCharPos(E, P);
    Inc(Result.CharIndex);
  end;
end;

{ Delphi's BeginBlock / EndBlock: an end of the block (a column block's corner) at the cursor, in
  no order; the block shown, the cursor where it is }
procedure TSdOtaEditBlock.BeginBlock;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockSetEnd(True);
end;

procedure TSdOtaEditBlock.EndBlock;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockSetEnd(False);
end;

{ Delphi's Copy: the marked block's text with its kind ("Borland IDE Block Type"); Append: after the
  clipboard's text, as text only }
procedure TSdOtaEditBlock.BlockCopy(Append: Boolean);
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockToClipboard(Append);
end;

procedure TSdOtaEditBlock.Cut(Append: Boolean);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  E.BlockToClipboard(Append);
  E.BlockDelete;
end;

function TSdOtaEditBlock.BlockDelete: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.BlockDelete;
end;

{ Delphi's Extend: the cursor to the row and column (the row within the text), the block from its
  anchor - the end opposite the cursor when the block is marked and the cursor at it - to there,
  ordered; True when the cursor got there }
function TSdOtaEditBlock.Extend(NewRow, NewCol: Integer): Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.BlockExtend(NewRow - 1, NewCol - 1);
end;

{ ... a screen up or down: the rows on the screen but two, within the text }
function TSdOtaEditBlock.ExtendPage(Down: Boolean): Boolean;
var
  E: TSciEdit;
  P: TOTAEditPos;
  N, Row: Integer;
begin
  Result := False;
  E := Ed;
  if E = nil then Exit;
  P := FView.GetCursorPos;
  N := E.Sci(SCI_LINESONSCREEN) - 2;
  if N < 1 then N := 1;
  if Down then
  begin
    Row := P.Line + N;
    if Row > E.LineCount then Row := E.LineCount;
  end
  else
  begin
    Row := P.Line - N;
    if Row < 1 then Row := 1;
  end;
  Result := Extend(Row, P.Col);
end;

function TSdOtaEditBlock.ExtendPageUp: Boolean;
begin
  Result := ExtendPage(False);
end;

function TSdOtaEditBlock.ExtendPageDown: Boolean;
begin
  Result := ExtendPage(True);
end;

{ Delphi's ExtendReal is Extend on the line number frozen by the edits (D6 Studio has none: the
  line now) }
function TSdOtaEditBlock.ExtendReal(NewRow, NewCol: Integer): Boolean;
begin
  Result := Extend(NewRow, NewCol);
end;

function TSdOtaEditBlock.ExtendRelative(DeltaRow, DeltaCol: Integer): Boolean;
var
  P: TOTAEditPos;
begin
  Result := False;
  if Ed = nil then Exit;
  P := FView.GetCursorPos;
  Result := Extend(P.Line + DeltaRow, P.Col + DeltaCol);
end;

function TSdOtaEditBlock.GetEndingColumn: Integer;
begin
  Result := Corner(True).CharIndex;
end;

function TSdOtaEditBlock.GetEndingRow: Integer;
begin
  Result := Corner(True).Line;
end;

{ Delphi's: the block is marked - valid, not hidden, and Persistent blocks or the cursor at one of
  its ends }
function TSdOtaEditBlock.GetIsValid: Boolean;
var
  E: TSciEdit;
begin
  E := Ed;
  Result := (E <> nil) and E.BlockMarked;
end;

function TSdOtaEditBlock.GetSize: Integer;
begin
  Result := Length(GetText);
end;

function TSdOtaEditBlock.GetStartingColumn: Integer;
begin
  Result := Corner(False).CharIndex;
end;

function TSdOtaEditBlock.GetStartingRow: Integer;
begin
  Result := Corner(False).Line;
end;

function TSdOtaEditBlock.GetStyle: TOTABlockType;
begin
  Result := FView.Buffer.GetBlockType;
end;

{ the marked block's text ('' when none): a column block's rows each with CR LF after it }
function TSdOtaEditBlock.GetText: string;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Result := '' else Result := OtaFromEditor(FView.Page, E.BlockText);
end;

function TSdOtaEditBlock.GetVisible: Boolean;
begin
  Result := GetIsValid;
end;

{ Delphi's Indent: a stream block's lines, a column block's rows at its left column, by Magnitude
  blanks (negative: out) }
procedure TSdOtaEditBlock.Indent(Magnitude: Integer);
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockIndent(Magnitude);
end;

{ Delphi's case commands: the marked block only - a column block's rectangle -, toggled by
  Windows' case mapping of the characters }
procedure TSdOtaEditBlock.BlockLowerCase;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockCase(1);
end;

procedure TSdOtaEditBlock.BlockUpperCase;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockCase(0);
end;

procedure TSdOtaEditBlock.ToggleCase;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockCase(2);
end;

function TSdOtaEditBlock.Print: Boolean;
begin
  Result := False;
end;

{ Delphi's Reset: both ends and both corners at the cursor, shown }
procedure TSdOtaEditBlock.Reset;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then E.BlockReset;
end;

{ Delphi's TBlockPreserver: the block as values (kind, ends, corners) on the module's stack;
  Restore takes the last one back and shows it - an empty stack does nothing }
procedure TSdOtaEditBlock.Save;
var
  E: TSciEdit;
  Blk: TSciBlock;
  S: TSdOtaSavedBlock;
begin
  E := Ed;
  if E = nil then Exit;
  E.GetBufferBlock(Blk);
  S := TSdOtaSavedBlock.Create;
  S.Mode := Blk.Mode;
  if Blk.A >= 0 then S.A := OffsetToCharPos(E, Blk.A) else S.A := OtaCharPos(0, 0);
  if Blk.B >= 0 then S.B := OffsetToCharPos(E, Blk.B) else S.B := OtaCharPos(0, 0);
  S.Rows := Blk.Rows;
  State.Blocks.Add(S);
end;

procedure TSdOtaEditBlock.Restore;
var
  E: TSciEdit;
  L: TList;
  S: TSdOtaSavedBlock;
  Blk: TSciBlock;
begin
  E := Ed;
  L := State.Blocks;
  if (E = nil) or (L.Count = 0) then Exit;
  S := TSdOtaSavedBlock(L[L.Count - 1]);
  L.Delete(L.Count - 1);
  try
    Blk.Mode := S.Mode;
    if S.A.Line > 0 then Blk.A := CharPosToOffset(E, S.A) else Blk.A := -1;
    if S.B.Line > 0 then Blk.B := CharPosToOffset(E, S.B) else Blk.B := -1;
    Blk.Rows := S.Rows;
    Blk.Hidden := False;
    E.SetBufferBlock(Blk);
  finally
    S.Free;
  end;
end;

{ Delphi's SaveToFile: the marked block in the page's encoding (as Write Block to File; no name:
  that command's dialog); False when no block is marked }
function TSdOtaEditBlock.SaveToFile(const FileName: string): Boolean;
var
  E: TSciEdit;
begin
  Result := False;
  E := Ed;
  if (E = nil) or not E.BlockMarked then Exit;
  if FileName = '' then
  begin
    E.ExecCommand(ecBlockWrite, 0);
    Result := True;
    Exit;
  end;
  try
    WriteSourceFile(FileName, E.BlockText, E.Encoding);
    Result := True;
  except
    Result := False;
  end;
end;

{ Delphi's SetStyle: a block that is not marked is reset to the cursor first, then the kind changes
  (a marked block keeps its place) }
procedure TSdOtaEditBlock.SetStyle(Value: TOTABlockType);
var
  E: TSciEdit;
begin
  E := Ed;
  if (E <> nil) and (Value < btUnknown) then E.BlockSetMode(TSciBlockMode(Ord(Value)), True);
end;

{ Delphi's SetVisible: the block hidden or shown again (its ends stay) when it is not as asked }
procedure TSdOtaEditBlock.SetVisible(Value: Boolean);
var
  E: TSciEdit;
begin
  E := Ed;
  if (E <> nil) and (Value <> E.BlockMarked) then E.BlockSetHidden(not Value);
end;

{ ---------------------------------------------------------------- reader and writer }

constructor TSdOtaReader.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
end;

function TSdOtaReader.GetText(Position: Longint; Buffer: PChar; Count: Longint): Longint;
begin
  Result := 0;
  if (Buffer = nil) or (Count <= 0) or (Position < 0) or (Position >= Length(FText)) then Exit;
  Result := Length(FText) - Position;
  if Result > Count then Result := Count;
  System.Move(FText[Position + 1], Buffer^, Result);
end;

{ ABuffer's editor (nil: the file could not be opened - the writer then writes nothing, as an
  expert never gets nil from Delphi) }
constructor TSdOtaWriter.Create(ABuffer: TSdOtaSourceEditor; Undoable: Boolean);
begin
  inherited Create;
  FBufferRef := ABuffer;
  FBuffer := ABuffer;
  FEd := ABuffer.NeedEd;
  FUndoable := Undoable;
  if FEd = nil then Exit;
  FOrigLen := FEd.TextLength;
  FUndoBefore := FEd.UndoCurrent;
  FCaretBefore := FEd.CaretPos;
  FEd.BeginUndo;
end;

{ the editor the writer works in while its page still has it: a page closed meanwhile takes it
  along (its pointer is compared, never used) }
function TSdOtaWriter.Ed: TSciEdit;
begin
  if (FEd <> nil) and (FBuffer.Ed = FEd) then Result := FEd else Result := nil;
end;

{ released: one undo step, after which Delphi 6's editor has one that takes back no text (TSciEdit.
  WriterStep); a writer that was not asked to be undoable empties the undo buffer, as Delphi's does -
  and the file stays modified: Scintilla's EmptyUndoBuffer would take its save point along (the
  page's mark keeps it until the file is saved) }
destructor TSdOtaWriter.Destroy;
var
  E: TSciEdit;
begin
  E := Ed;
  if E <> nil then
    try
      E.EndUndo;
      if not FUndoable then
      begin
        E.Sci(SCI_EMPTYUNDOBUFFER);
        if FChanged and (FBuffer.Page <> nil) then FBuffer.Page.MarkModified;
      end
      else if FChanged then
        E.WriterStep(FUndoBefore, FCaretBefore);
    except
    end;
  inherited;
end;

procedure TSdOtaWriter.CopyTo(Pos: Longint);
begin
  if Pos > FOrigLen then Pos := FOrigLen;
  if Pos > FOrig then FOrig := Pos;
end;

procedure TSdOtaWriter.DeleteTo(Pos: Longint);
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  if Pos > FOrigLen then Pos := FOrigLen;
  if Pos <= FOrig then Exit;
  E.DeleteRange(FOrig + FDelta, Pos - FOrig);
  Dec(FDelta, Pos - FOrig);
  FOrig := Pos;
  FChanged := True;
end;

procedure TSdOtaWriter.InsertText(Text: PChar);
var
  S: string;
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then Exit;
  S := StrPas(Text);
  if S = '' then Exit;
  E.InsertText(FOrig + FDelta, S);
  Inc(FDelta, Length(S));
  FChanged := True;
end;

function TSdOtaWriter.Position: Longint;
begin
  Result := FOrig;
end;

function TSdOtaWriter.GetCurrentPos: TOTACharPos;
var
  E: TSciEdit;
begin
  E := Ed;
  if E = nil then
  begin
    Result.CharIndex := 0;
    Result.Line := 0;
  end
  else
    Result := OffsetToCharPos(E, FOrig + FDelta);
end;

{ ---------------------------------------------------------------- TSdOtaSearchOptions }

function TSdOtaSearchOptions.GetCaseSensitive: Boolean; begin Result := FCase; end;
function TSdOtaSearchOptions.GetDirection: TSearchDirection; begin Result := FDirection; end;
function TSdOtaSearchOptions.GetFromCursor: Boolean; begin Result := FFromCursor; end;
function TSdOtaSearchOptions.GetRegularExpression: Boolean; begin Result := FRegExp; end;
function TSdOtaSearchOptions.GetSearchText: string; begin Result := FText; end;
function TSdOtaSearchOptions.GetWholeFile: Boolean; begin Result := FWholeFile; end;
function TSdOtaSearchOptions.GetWordBoundary: Boolean; begin Result := FWord; end;
procedure TSdOtaSearchOptions.SetCaseSensitive(Value: Boolean); begin FCase := Value; end;
procedure TSdOtaSearchOptions.SetDirection(Value: TSearchDirection); begin FDirection := Value; end;
procedure TSdOtaSearchOptions.SetFromCursor(Value: Boolean); begin FFromCursor := Value; end;
procedure TSdOtaSearchOptions.SetRegularExpression(Value: Boolean); begin FRegExp := Value; end;
procedure TSdOtaSearchOptions.SetSearchText(const Value: string); begin FText := Value; end;
procedure TSdOtaSearchOptions.SetWholeFile(Value: Boolean); begin FWholeFile := Value; end;
procedure TSdOtaSearchOptions.SetWordBoundary(Value: Boolean); begin FWord := Value; end;
function TSdOtaSearchOptions.GetPromptOnReplace: Boolean; begin Result := FPrompt; end;
function TSdOtaSearchOptions.GetReplaceAll: Boolean; begin Result := FAll; end;
function TSdOtaSearchOptions.GetReplaceText: string; begin Result := FReplace; end;
procedure TSdOtaSearchOptions.SetPromptOnReplace(Value: Boolean); begin FPrompt := Value; end;
procedure TSdOtaSearchOptions.SetReplaceAll(Value: Boolean); begin FAll := Value; end;
procedure TSdOtaSearchOptions.SetReplaceText(const Value: string); begin FReplace := Value; end;

{ ---------------------------------------------------------------- options }

{ the ID of file type Index ('': none) and the index of a file type's ID now (-1: none, or gone
  from Tools | Editor Options since) }
function FileTypeID(Index: Integer): string;
begin
  if (Index >= 0) and (Index <= High(EditorOptions.FileTypes)) then Result := EditorOptions.FileTypes[Index].ID
  else Result := '';
end;

constructor TSdOtaFileTypeOptions.Create(AIndex: Integer);
begin
  inherited Create;
  FID := FileTypeID(AIndex);
end;

{ the file type, or -1 (none: the general options only) }
function TSdOtaFileTypeOptions.FT: Integer;
begin
  Result := EditorFileTypeOfID(FID);
end;

procedure TSdOtaBufferOptions.Changed;
begin
  if OtaHost <> nil then OtaHost.EditorOptionsChanged;
end;

function TSdOtaBufferOptions.GetAutoIndent: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].AutoIndent;
end;

function TSdOtaBufferOptions.GetBackspaceUnindents: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].BackspaceUnindents;
end;

function TSdOtaBufferOptions.GetCreateBackupFile: Boolean;
begin
  Result := EditorOptions.CreateBackup;
end;

function TSdOtaBufferOptions.GetCursorThroughTabs: Boolean;
begin
  Result := EditorOptions.CursorThroughTabs;
end;

function TSdOtaBufferOptions.GetInsertMode: Boolean;
begin
  Result := EditorOptions.InsertMode;
end;

function TSdOtaBufferOptions.GetGroupUndo: Boolean;
begin
  Result := EditorOptions.GroupUndo;
end;

function TSdOtaBufferOptions.GetKeepTrailingBlanks: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].KeepTrailingBlanks;
end;

function TSdOtaBufferOptions.GetLeftGutterWidth: Integer;
begin
  Result := EditorOptions.GutterWidth;
end;

function TSdOtaBufferOptions.GetRightMargin: Integer;
begin
  Result := EditorOptions.RightMargin;
end;

function TSdOtaBufferOptions.GetOverwriteBlocks: Boolean;
begin
  Result := EditorOptions.OverwriteBlocks;
end;

function TSdOtaBufferOptions.GetPersistentBlocks: Boolean;
begin
  Result := EditorOptions.PersistentBlocks;
end;

function TSdOtaBufferOptions.GetPreserveLineEnds: Boolean;
begin
  Result := EditorOptions.PreserveLineEnds;
end;

function TSdOtaBufferOptions.GetSmartTab: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].SmartTab;
end;

function TSdOtaBufferOptions.GetSyntaxHighlight: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].UseSyntaxHighlight;
end;

function TSdOtaBufferOptions.GetTabStops: string;
begin
  if FT >= 0 then Result := EditorOptions.FileTypes[FT].TabStops else Result := '8';
end;

function TSdOtaBufferOptions.GetUndoAfterSave: Boolean;
begin
  Result := EditorOptions.UndoAfterSave;
end;

function TSdOtaBufferOptions.GetUndoLimit: Integer;
begin
  Result := EditorOptions.UndoLimit;
end;

function TSdOtaBufferOptions.GetUseTabCharacter: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].UseTabChar;
end;

function TSdOtaBufferOptions.GetShowSpace: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].ShowSpaceChar;
end;

function TSdOtaBufferOptions.GetShowTab: Boolean;
begin
  Result := (FT >= 0) and EditorOptions.FileTypes[FT].ShowTabChar;
end;

procedure TSdOtaBufferOptions.SetAutoIndent(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].AutoIndent := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetBackspaceUnindents(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].BackspaceUnindents := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetCreateBackupFile(Value: Boolean);
begin
  EditorOptions.CreateBackup := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetCursorThroughTabs(Value: Boolean);
begin
  EditorOptions.CursorThroughTabs := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetInsertMode(Value: Boolean);
begin
  EditorOptions.InsertMode := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetGroupUndo(Value: Boolean);
begin
  EditorOptions.GroupUndo := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetKeepTrailingBlanks(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].KeepTrailingBlanks := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetLeftGutterWidth(Value: Integer);
begin
  EditorOptions.GutterWidth := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetRightMargin(Value: Integer);
begin
  EditorOptions.RightMargin := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetOverwriteBlocks(Value: Boolean);
begin
  EditorOptions.OverwriteBlocks := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetPersistentBlocks(Value: Boolean);
begin
  EditorOptions.PersistentBlocks := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetPreserveLineEnds(Value: Boolean);
begin
  EditorOptions.PreserveLineEnds := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetSmartTab(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].SmartTab := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetSyntaxHighlight(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].UseSyntaxHighlight := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetTabStops(const Value: string);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].TabStops := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetUndoAfterSave(Value: Boolean);
begin
  EditorOptions.UndoAfterSave := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetUndoLimit(Value: Integer);
begin
  EditorOptions.UndoLimit := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetUseTabCharacter(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].UseTabChar := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetShowSpace(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].ShowSpaceChar := Value;
  Changed;
end;

procedure TSdOtaBufferOptions.SetShowTab(Value: Boolean);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].ShowTabChar := Value;
  Changed;
end;

procedure TSdOtaEditOptions.Changed;
begin
  if (FUpdating = 0) and (OtaHost <> nil) then OtaHost.EditorOptionsChanged;
end;

{ the speed settings: one list of the editor services, whichever options are asked (SdOtaSpeedSettings) }
function TSdOtaEditOptions.AddSpeedSetting(const SpeedSetting: IOTASpeedSetting): Integer;
begin
  Result := SpeedSettings.Add(SpeedSetting);
end;

procedure TSdOtaEditOptions.BeginUpdate;
begin
  Inc(FUpdating);
end;

procedure TSdOtaEditOptions.EndUpdate;
begin
  if FUpdating > 0 then Dec(FUpdating);
  Changed;
end;

function TSdOtaEditOptions.GetBlockIndent: Integer;
begin
  if FT >= 0 then Result := EditorOptions.FileTypes[FT].BlockIndent else Result := 2;
end;

function TSdOtaEditOptions.GetBufferOptions: IOTABufferOptions;
begin
  Result := TSdOtaBufferOptions.Create(FT);
end;

function TSdOtaEditOptions.GetFontName: string;
begin
  Result := EditorOptions.FontName;
end;

function TSdOtaEditOptions.GetFontSize: Integer;
begin
  Result := EditorOptions.FontSize;
end;

function TSdOtaEditOptions.GetForceCutCopyEnabled: Boolean;
begin
  Result := EditorOptions.ForceCutCopy;
end;

function TSdOtaEditOptions.GetSpeedSettingCount: Integer;
begin
  Result := SpeedSettings.Count;
end;

function TSdOtaEditOptions.GetSpeedSetting(Index: Integer): IOTASpeedSetting;
begin
  Result := SpeedSettings.Get(Index);
end;

function TSdOtaEditOptions.GetSyntaxHighlightTypes(Index: TOTASyntaxHighlighter): string;
begin
  Result := '';
end;

function TSdOtaEditOptions.GetUseBriefCursorShapes: Boolean;
begin
  Result := EditorOptions.BriefCursors;
end;

function TSdOtaEditOptions.GetUseBriefRegularExpressions: Boolean;
begin
  Result := EditorOptions.BriefRegExp;
end;

procedure TSdOtaEditOptions.RemoveSpeedSetting(Index: Integer);
begin
  SpeedSettings.Remove(Index);
end;

procedure TSdOtaEditOptions.SetBlockIndent(Value: Integer);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].BlockIndent := Value;
  Changed;
end;

procedure TSdOtaEditOptions.SetFontName(const Value: string);
begin
  EditorOptions.FontName := Value;
  Changed;
end;

procedure TSdOtaEditOptions.SetFontSize(Value: Integer);
begin
  EditorOptions.FontSize := Value;
  Changed;
end;

procedure TSdOtaEditOptions.SetForceCutCopyEnabled(Value: Boolean);
begin
  EditorOptions.ForceCutCopy := Value;
  Changed;
end;

{ Delphi's: the setting of the name (none raises), run with these options }
procedure TSdOtaEditOptions.SetSpeedSetting(const Name: string);
begin
  SpeedSettings.Execute(Name, Self);
end;

procedure TSdOtaEditOptions.SetSyntaxHighlightTypes(Index: TOTASyntaxHighlighter; const Value: string);
begin
end;

procedure TSdOtaEditOptions.SetUseBriefCursorShapes(Value: Boolean);
begin
  EditorOptions.BriefCursors := Value;
  Changed;
end;

procedure TSdOtaEditOptions.SetUseBriefRegularExpressions(Value: Boolean);
begin
  EditorOptions.BriefRegExp := Value;
  Changed;
end;

function TSdOtaEditOptions.GetExtensions: string;
begin
  if FT >= 0 then Result := EditorOptions.FileTypes[FT].Extensions else Result := '';
end;

function TSdOtaEditOptions.GetOptionsName: string;
begin
  if FT >= 0 then Result := EditorOptions.FileTypes[FT].Name else Result := '';
end;

function TSdOtaEditOptions.GetOptionsIDString: string;
begin
  Result := FID;
end;

function TSdOtaEditOptions.GetOptionsIndex: Integer;
begin
  Result := FT;
end;

procedure TSdOtaEditOptions.SetExtensions(const Value: string);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].Extensions := Value;
  Changed;
end;

procedure TSdOtaEditOptions.SetOptionsName(const Value: string);
begin
  if FT < 0 then Exit;
  EditorOptions.FileTypes[FT].Name := Value;
  Changed;
end;

{ ---------------------------------------------------------------- TSdOtaLineTracker }

constructor TSdOtaLineTracker.Create(AModule: TSdOtaModule);
begin
  inherited Create;
  FModule := AModule;
  FLines := TList.Create;
  FData := TList.Create;
  FNotifiers := TSdNotifierList.Create;
end;

destructor TSdOtaLineTracker.Destroy;
begin
  FNotifiers.Free;
  FData.Free;
  FLines.Free;
  inherited;
end;

{ lines were inserted (LinesAdded > 0) or deleted after line Line0 (1-based): the tracked lines
  below follow; a deleted line goes to the line of the change }
procedure TSdOtaLineTracker.Edited(Line0, LinesAdded: Integer);
var
  I, K, Old, New: Integer;
  Moved: array of Integer;             // per moved line: its old line, its new line, its data
begin
  if LinesAdded = 0 then Exit;
  { every line first, then the notifiers: a notifier may change the tracker (Delete) }
  SetLength(Moved, 3 * FLines.Count);
  K := 0;
  for I := 0 to FLines.Count - 1 do
  begin
    Old := Integer(FLines[I]);
    if Old <= Line0 then Continue;
    New := Old + LinesAdded;
    if New < Line0 then New := Line0;
    if New = Old then Continue;
    FLines[I] := Pointer(New);
    Moved[K] := Old;
    Moved[K + 1] := New;
    Moved[K + 2] := Integer(FData[I]);
    Inc(K, 3);
  end;
  I := 0;
  while I < K do
  begin
    FNotifiers.Each(IOTAEditLineNotifier, LineChangedOne, @Moved[I], 'IOTAEditLineNotifier.LineChanged');
    Inc(I, 3);
  end;
end;

function TSdOtaLineTracker.AddNotifier(const Notifier: IOTAEditLineNotifier): Integer;
begin
  Result := FNotifiers.Add(Notifier);
end;

procedure TSdOtaLineTracker.AddLine(Line: Integer; Data: Integer);
begin
  FLines.Add(Pointer(Line));
  FData.Add(Pointer(Data));
end;

procedure TSdOtaLineTracker.DeleteLine(Index: Integer);
begin
  if (Index < 0) or (Index >= FLines.Count) then Exit;
  FLines.Delete(Index);
  FData.Delete(Index);
end;

function TSdOtaLineTracker.GetCount: Integer;
begin
  Result := FLines.Count;
end;

function TSdOtaLineTracker.GetData(Index: Integer): Integer;
begin
  if (Index < 0) or (Index >= FData.Count) then Result := 0 else Result := Integer(FData[Index]);
end;

function TSdOtaLineTracker.GetEditBuffer: IOTAEditBuffer;
begin
  Result := nil;
  if FModule <> nil then Supports(FModule.SourceEditor, IOTAEditBuffer, Result);
end;

function TSdOtaLineTracker.GetLineNum(Index: Integer): Integer;
begin
  if (Index < 0) or (Index >= FLines.Count) then Result := 0 else Result := Integer(FLines[Index]);
end;

function TSdOtaLineTracker.IndexOfLine(Line: Integer): Integer;
begin
  Result := FLines.IndexOf(Pointer(Line));
end;

function TSdOtaLineTracker.IndexOfData(Data: Integer): Integer;
begin
  Result := FData.IndexOf(Pointer(Data));
end;

procedure TSdOtaLineTracker.RemoveNotifier(Index: Integer);
begin
  FNotifiers.Remove(Index);
end;

procedure TSdOtaLineTracker.SetData(Index: Integer; Value: Integer);
begin
  if (Index >= 0) and (Index < FData.Count) then FData[Index] := Pointer(Value);
end;

procedure TSdOtaLineTracker.SetLineNum(Index: Integer; Value: Integer);
begin
  if (Index >= 0) and (Index < FLines.Count) then FLines[Index] := Pointer(Value);
end;

end.
