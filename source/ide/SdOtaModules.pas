{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdOtaModules;

{ D6 Studio - the modules of the Open Tools API: the open files, the project and
  the project group as Delphi 6's IOTAModule, with their editors.

  * A module is a file the IDE has open: a page (a unit with its form, a text file), a project of
    the group, the group itself. TSdOtaModuleManager (OtaModules) makes one object per file when
    an expert asks, and keeps it while the file is open: the notifiers an expert registers stay
    with it, and are told Destroyed when the file closes. A page that shows a form as text is no
    module of its own (its unit is).
  * Editors and views are made when asked for and hold their module (the module holds none of
    them: no reference cycle); what has to last - the notifiers of an editor, the saved
    positions and the marked block, a line tracker - lives in the module.
  * The editors are units of their own: the source editor with its views, positions, blocks,
    readers, writers and options SdOtaEditors, the form editor and its components
    SdOtaFormEditor, a project's resource file (IOTAProjectResource, kept by the manager)
    SdOtaResources. }

interface

uses
  SdCompat,
  { ActiveX before TypInfo: both declare TTypeKind, the API means TypInfo's }
  ActiveX, SysUtils, Classes, Controls, TypInfo, Variants, ToolsAPI,
  DesignIntf, SdOtaCore, SdEditorPage, SdProject, SdProjectGroup, SdFormDesigner, SdFileNames;

type
  TSdOtaModule = class;

  { our editors and views tell their file: SameView, buffers compared }
  ISdOtaFile = interface
    ['{5A0C7B21-6D3E-4F8A-9B2C-1E4D7F6A8B31}']
    function OtaFileName: string;
  end;

  { the saved state of a file's editing: what lives longer than one IOTAEditPosition / Block (the
    block itself is the editor's: TSciEdit's buffer block) }
  TSdOtaEditState = class
  public
    Positions: TList;            // Save / Restore of IOTAEditPosition: row and column, two items each
    Blocks: TList;               // Save / Restore of IOTAEditBlock: the blocks saved (TSdOtaSavedBlock)
    LastEdit: TOTAEditPos;       // where the last change of the text was
    ChangedAt: TDateTime;        // when (0: not since the module was made or saved)
    constructor Create;
    destructor Destroy; override;
  end;

  TSdOtaModule = class(TInterfacedObject, IOTAModule40, IOTAModule50, IOTAModule, IOTAModuleData,
    IOTAAdditionalModuleFiles)
  private
    FFileName: string;
    FNotifiers: TSdNotifierList;        // IOTAModuleNotifier / IOTANotifier
    FSourceNotifiers: TSdNotifierList;  // its source editor's: IOTANotifier / IOTAEditorNotifier
    FFormNotifiers: TSdNotifierList;    // its form editor's: IOTANotifier / IOTAFormNotifier
    FTracker: IOTAEditLineTracker;      // made when asked for
    FTrackerObj: TObject;               // ... the object behind it (TSdOtaLineTracker)
    FState: TSdOtaEditState;
    FAdditional: TStringList;           // its additional files (IOTAAdditionalModuleFiles)
    FEditorNames: TStringList;          // the files of its source editors (Objects: TSdOtaSourceEditor) ...
    FEditorRefs: TInterfaceList;        // ... and their references, in the same order
    FFormEditorRef: IOTAFormEditor;     // its form editor, made when first asked for
    FForgotten: Boolean;                // the module was forgotten: no editor is kept any more
    FRealKey: string;                   // the manager's name of its file that FRealName is of ...
    FRealName: WideString;              // ... its real name (TSdOtaModuleManager.KnownName)
    function EditorObject(const AFileName: string; out Ref: IOTASourceEditor): TObject;
  protected
    { the projects that own the file (TSdProject) in the group's order: every loaded project whose
      unit it is (Delphi's TDocModule owner list, shared by the projects) }
    procedure GetOwners(L: TList); virtual;
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    function Page: TEditorPage;
    function HasForm: Boolean;
    function FormFileName: string;
    function SourceEditor: IOTASourceEditor; virtual;
    function FormEditor: IOTAFormEditor;
    { The source editor of one of its files - the same object each time while the module is
      known, as Delphi's buffers live as long as their file is open: experts keep them without
      counting references (GExperts). EditorsGone lets them go when the module is forgotten
      (editor and module refer to each other); EditorsRenamed follows a rename. }
    function EditorOf(const AFileName: string): IOTASourceEditor;
    function ViewOf(const AFileName: string): IOTAEditView;
    procedure EditorsGone;
    procedure EditorsRenamed(const OldFileName, NewFileName: string);
    function Tracker: IOTAEditLineTracker;
    procedure DropModule(Module: HMODULE);
    (* the additional files of a unit, Delphi's: those its creator made (AddAdditionalFile) and
       those its text names - after the directive {$R *.dfm} (or *.xfm) each comment {*.ext}
       names the file of the unit's name with that extension. Scanned when the module is made. *)
    procedure ScanAdditionalFiles;
    procedure AddAdditionalFile(const AFileName: string);
    { the page of a file of the module for its source editor, opened when it is not: shown with its tab (Activate),
      else without a tab until it is shown }
    function OpenEditorPage(const AFileName: string; Activate: Boolean): TEditorPage; virtual;
    { the text of a file of the module that is not open (its source editor's reader); raises when it
      cannot be read }
    function ClosedFileText(const AFileName: string): string; virtual;
    { IOTAModuleData: a unit with a form - its page has one, or a form file is next to it }
    function HasObjects: Boolean; virtual;
    { IOTAAdditionalModuleFiles: their source editors, of the unit's module }
    function GetAdditionalModuleFileCount: Integer; virtual;
    function GetAdditionalModuleFileEditor(Index: Integer): IOTAEditor; virtual;
    property FileName: string read FFileName write FFileName;
    property Notifiers: TSdNotifierList read FNotifiers;
    property SourceNotifiers: TSdNotifierList read FSourceNotifiers;
    property FormNotifiers: TSdNotifierList read FFormNotifiers;
    property State: TSdOtaEditState read FState;
    property Forgotten: Boolean read FForgotten;
    { IOTAModule40 }
    function AddNotifier(const ANotifier: IOTAModuleNotifier): Integer;
    procedure AddToInterface;
    function Close: Boolean; virtual;
    function GetFileName: string;
    function GetFileSystem: string;
    function GetModuleFileCount: Integer; virtual;
    function GetModuleFileEditor(Index: Integer): IOTAEditor; virtual;
    function GetOwnerCount: Integer;
    function GetOwner(Index: Integer): IOTAProject;
    function HasCoClasses: Boolean;
    procedure RemoveNotifier(Index: Integer);
    function Save(ChangeName, ForceSave: Boolean): Boolean; virtual;
    procedure SetFileName(const AFileName: string); virtual;
    procedure SetFileSystem(const AFileSystem: string);
    { IOTAModule50 }
    function CloseModule(ForceClosed: Boolean): Boolean; virtual;
    { IOTAModule }
    function GetCurrentEditor: IOTAEditor; virtual;
    function GetOwnerModuleCount: Integer; virtual;
    function GetOwnerModule(Index: Integer): IOTAModule; virtual;
    procedure MarkModified; virtual;
  end;

  TSdOtaProject = class(TSdOtaModule, IOTAProject40, IOTAProject, IOTAProjectBuilder40, IOTAProjectBuilder)
  private
    { one for the project, made when first asked for: an expert's Keys list and the modified
      state stay what they were at the next ProjectOptions }
    FOptions: IOTAProjectOptions;
    FOptionsObj: TObject;           // ... the object behind it (TSdOtaProjectOptions: it follows a rename)
    FShouldBuild: Boolean;          // an expert changed its options since the last build
  protected
    procedure GetOwners(L: TList); override;
  public
    function Project: TSdProject;
    function IsActive: Boolean;
    function CloseModule(ForceClosed: Boolean): Boolean; override;
    function GetModuleFileCount: Integer; override;
    function GetModuleFileEditor(Index: Integer): IOTAEditor; override;
    function GetOwnerModuleCount: Integer; override;
    function GetOwnerModule(Index: Integer): IOTAModule; override;
    function Save(ChangeName, ForceSave: Boolean): Boolean; override;
    procedure SetFileName(const AFileName: string); override;
    { IOTAProject40 }
    function GetModuleCount: Integer;
    function GetModule(Index: Integer): IOTAModuleInfo;
    function GetProjectOptions: IOTAProjectOptions;
    function GetProjectBuilder: IOTAProjectBuilder;
    { IOTAProject }
    procedure AddFile(const AFileName: string; IsUnitOrForm: Boolean);
    procedure RemoveFile(const AFileName: string);
    { IOTAProjectBuilder40 / IOTAProjectBuilder }
    function GetShouldBuild: Boolean;
    function BuildProject(CompileMode: TOTACompileMode; Wait: Boolean): Boolean; overload;
    function BuildProject(CompileMode: TOTACompileMode; Wait, ClearMessages: Boolean): Boolean; overload;
  end;

  TSdOtaProjectGroup = class(TSdOtaModule, IOTAProjectGroup)
  public
    function CloseModule(ForceClosed: Boolean): Boolean; override;
    function GetOwnerModuleCount: Integer; override;
    function Save(ChangeName, ForceSave: Boolean): Boolean; override;
    { IOTAProjectGroup }
    procedure AddNewProject;
    procedure AddExistingProject;
    function GetActiveProject: IOTAProject;
    function GetProjectCount: Integer;
    function GetProject(Index: Integer): IOTAProject;
    procedure RemoveProject(const AProject: IOTAProject);
    procedure SetActiveProject(const AProject: IOTAProject);
  end;

  { the library of the Type Library view: as Delphi 6's
    (measured), one editor, the source editor of the library's unit in the library's folder
    (Library_TLB.pas) - its "buffer of the generated unit": the importer's text, not modified, made
    a page when an expert reads or shows it (a page of that file open already is the editor's) -,
    and no current editor; nothing to save (the view shows the library only); CloseModule empties
    the view. Its owners are the loaded projects whose library it is (<project>.tlb). }
  TSdOtaTypeLibModule = class(TSdOtaModule, IOTATypeLibModule)
  private
    function UnitFile: string;
    function IsUnit(const AFileName: string): Boolean;
  protected
    procedure GetOwners(L: TList); override;
  public
    function OpenEditorPage(const AFileName: string; Activate: Boolean): TEditorPage; override;
    function ClosedFileText(const AFileName: string): string; override;
    function CloseModule(ForceClosed: Boolean): Boolean; override;
    function GetModuleFileCount: Integer; override;
    function GetModuleFileEditor(Index: Integer): IOTAEditor; override;
    function GetCurrentEditor: IOTAEditor; override;
    function Save(ChangeName, ForceSave: Boolean): Boolean; override;
    procedure SetFileName(const AFileName: string); override;
    procedure MarkModified; override;
    function GetAdditionalModuleFileCount: Integer; override;
  end;

  { the .res file a project resource holds, as it would be written (also a copy's, which is never
    written: ProjectResourceCopy) }
  ISdResFile = interface
    ['{8E3B5C17-2A4F-4D69-B0E8-6F1C9A2D7E43}']
    function ResFileBytes: string;
    { the changes between them (several entries of one command) are written once, at the last
      EndUpdate - not at each entry }
    procedure BeginUpdate;
    procedure EndUpdate;
  end;

  { the IDE's modules (OtaModules) and the events of the pages for their notifiers }
  TSdOtaModuleManager = class
  private
    FNames: TStringList;            // the modules' files; Objects: the TSdOtaModule
    FRefs: TInterfaceList;          // ... their references, in the same order
    FResNames: TStringList;         // the project resources' files
    FResRefs: TInterfaceList;
    FSearch: IOTAReplaceOptions;    // the search and replace options of every edit position
    FDesignPage: TEditorPage;       // the page whose designer was activated last (compared only)
    FDesignNotes: IDesignNotification;   // the designers' insertions, deletions and changes
    function KindOf(const FileName: string): TClass;
    function KnownName(const FileName: string; ModulesOnly: Boolean): string;
    function ModuleOfDesigner(const D: IDesigner): TSdOtaModule;
    procedure ComponentCameOrWent(const D: IDesigner; Item: TPersistent; Came: Boolean);
    procedure FlushResource(Index: Integer);
    procedure DropResource(const ProjectFile: string);
  public
    constructor Create;
    destructor Destroy; override;
    { the module of a file (Make: made when the file is open in the IDE); nil: none }
    function Find(const FileName: string; Make: Boolean = True): TSdOtaModule;
    function ModuleIntf(const FileName: string): IOTAModule;
    { the project group's module name: its file, or its name when it has none yet }
    function GroupKey: string;
    { the project group's module: a module while the IDE runs, with projects or none (Delphi's
      workspace, ProjectGroup1 when empty) }
    function GroupModule: IOTAModule;
    { the open modules in Delphi's order: the group, its projects, the packages beside it, the open
      files }
    procedure List(L: TInterfaceList);
    function CurrentModule: IOTAModule;
    function FindFormModule(const FormName: string): IOTAModule;
    function ProjectResource(const ProjectFile: string): IOTAProjectResource;
    { a copy of the entries of a project's resource that is never written - the file's own
      entries are not touched by its changes; ISdResFile gives the .res it holds (a compile takes
      the unsaved resource pages through it, SdResPage) }
    function ProjectResourceCopy(const ProjectFile: string): IOTAProjectResource;
    { the resources of a project written when they changed (before a compile, when it closes) }
    procedure FlushResources;
    function SearchOptions: IOTAReplaceOptions;
    { a file closes: its module's notifiers are told, the module forgotten }
    procedure Forget(const FileName: string);
    { the group closes or empties: every project's module and the group's go (their resources
      written) - not those of the packages open beside the group, which stay open; the next group
      module is made when it is asked for (GroupModule) }
    procedure ForgetProjects;
    { a project leaves the group or is closed in it, a package beside the group closes: its
      resource written and dropped, its module forgotten (its notifiers told Destroyed) - the other
      projects' modules stay }
    procedure ForgetProject(const ProjectFile: string);
    procedure DropModule(Module: HMODULE);
    { the events of the pages. PageOpened: the page's view came - it was opened with its tab, or one opened without
      a tab (OpenFileBehind) got it; ModuleClosed's ViewGoes: the module had a view (a tab) }
    procedure PageOpened(Page: TEditorPage);
    procedure PageClosing(Page: TEditorPage);
    procedure ModuleClosed(const FileName: string; ViewGoes: Boolean = True);
    procedure PageActivated(Page: TEditorPage);
    { the designer of Page came up - or a desktop opened its form in the designer, as Delphi 6 tells the form
      notifiers of every form its desktop shows: FormActivated of its module's form notifiers, once until another
      page's designer does }
    procedure DesignShown(Page: TEditorPage);
    procedure PageEdited(Page: TEditorPage; Position, LinesAdded: Integer);
    procedure PageSaving(Page: TEditorPage);
    procedure PageSaved(Page: TEditorPage);
    procedure PageRenamed(Page: TEditorPage; const OldFileName: string);
    { a file under another name (a project's: Save Project As), open or not: its module follows,
      its notifiers hear ModuleRenamed }
    procedure Renamed(const OldFileName, NewFileName: string);
    procedure ComponentRenamed(Page: TEditorPage; const OldName, NewName: string);
    { the active page shows another view (F12: its designer, IOTAFormNotifier.FormActivated) }
    procedure PageViewChanged(Page: TEditorPage);
    { a compile streams the forms out: IOTAFormNotifier.FormSaving (no BeforeSave) }
    procedure FormsStreamed;
    { the designers report to the forms' notifiers from the first notifier on }
    procedure NeedDesignNotes;
    { the events of the designers (IDesignNotification) }
    procedure ItemInserted(const D: IDesigner; Item: TPersistent);
    procedure ItemDeleted(const D: IDesigner; Item: TPersistent);
    procedure ItemsModified(const D: IDesigner);
  end;

var
  OtaModules: TSdOtaModuleManager;

{ the source editor of a page (its view: GetEditView(0)); nil without a page }
function OtaPageBuffer(Page: TEditorPage): IOTAEditBuffer;
{ the open page of a file (nil: none) }
function OtaPageOf(const FileName: string): TEditorPage;
{ Delphi's names of the project options (IOTAProjectOptions) }
function OtaProjectOptionNames: TOTAOptionNameArray;

implementation

uses
  Dialogs, SdDesignHost, SdFormSrc, SdPasLex, SdPageFileSystem, SdOtaServices, SdOtaEditors, SdOtaFormEditor,
  SdOtaResources;

type
  { the designers' insertions, deletions and changes for the forms' notifiers (the module manager,
    from its first form or module notifier on) }
  TSdOtaDesignNotes = class(TInterfacedObject, IDesignNotification)
  public
    procedure ItemDeleted(const ADesigner: IDesigner; AItem: TPersistent);
    procedure ItemInserted(const ADesigner: IDesigner; AItem: TPersistent);
    procedure ItemsModified(const ADesigner: IDesigner);
    procedure SelectionChanged(const ADesigner: IDesigner; const ASelection: IDesignerSelections);
    procedure DesignerOpened(const ADesigner: IDesigner; AResurrecting: Boolean);
    procedure DesignerClosed(const ADesigner: IDesigner; AGoingDormant: Boolean);
  end;

  TSdOtaModuleInfo = class(TInterfacedObject, IOTAModuleInfo50, IOTAModuleInfo)
  private
    FType: TOTAModuleType;
    FName, FFileName, FFormName, FDesignClass: string;
    FFormFile: string;                 // a form unit's .dfm, its class not looked at yet ('' done)
    procedure NeedFormClass;
  public
    constructor Create(AType: TOTAModuleType; const AName, AFileName, AFormName, ADesignClass: string);
    function GetModuleType: TOTAModuleType;
    function GetName: string;
    function GetFileName: string;
    function GetFormName: string;
    function GetDesignClass: string;
    procedure GetCoClasses(CoClasses: TStrings);
    function OpenModule: IOTAModule;
    function GetCustomId: string;
    procedure GetAdditionalFiles(Files: TStrings);
  end;

  TSdOtaProjectOptions = class(TInterfacedObject, IOTAOptions, IOTAProjectOptions40, IOTAProjectOptions)
  private
    FFileName: string;
    FKeys: TStringList;
    FModified: Boolean;
    function Project: TSdProject;
    procedure WriteKeys(P: TSdProject; L: TStrings);
    procedure KeysChanged(Sender: TObject);
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    procedure EditOptions;
    function GetOptionValue(const ValueName: string): Variant;
    procedure SetOptionValue(const ValueName: string; const Value: Variant);
    function GetOptionNames: TOTAOptionNameArray;
    procedure SetModifiedState(State: Boolean);
    function GetModifiedState: Boolean;
  end;

{ ---------------------------------------------------------------- helpers }

function SameFile(const A, B: string): Boolean;
begin
  Result := (A <> '') and SameText(A, B);
end;

{ the calls of the notifiers (TSdNotifierList.Each: Data their arguments) }
type
  TNotifyKind = (nkBeforeSave, nkAfterSave, nkDestroyed, nkModified);

procedure NotifyOne(const N: IInterface; Data: Pointer);
begin
  case TNotifyKind(Integer(Data)) of
    nkBeforeSave: IOTANotifier(N).BeforeSave;
    nkAfterSave: IOTANotifier(N).AfterSave;
    nkDestroyed: IOTANotifier(N).Destroyed;
    nkModified: IOTANotifier(N).Modified;
  end;
end;

{ every notifier of a list (a snapshot: one may remove itself), each in its own try }
procedure CallNotifiers(L: TSdNotifierList; Kind: TNotifyKind);
begin
  if L <> nil then L.Each(IOTANotifier, NotifyOne, Pointer(Ord(Kind)), 'notifier');
end;

type
  PViewCall = ^TViewCall;
  TViewCall = record
    View: IOTAEditView;
    Activated: Boolean;
    Op: TOperation;
  end;

procedure ViewNotifyOne(const N: IInterface; Data: Pointer);
begin
  with PViewCall(Data)^ do
    if Activated then IOTAEditorNotifier(N).ViewActivated(View)
    else IOTAEditorNotifier(N).ViewNotification(View, Op);
end;

procedure FormActivatedOne(const N: IInterface; Data: Pointer);
begin
  IOTAFormNotifier(N).FormActivated;
end;

procedure FormSavingOne(const N: IInterface; Data: Pointer);
begin
  IOTAFormNotifier(N).FormSaving;
end;

procedure ModuleRenamedOne(const N: IInterface; Data: Pointer);
begin
  IOTAModuleNotifier(N).ModuleRenamed(PString(Data)^);
end;

type
  PRenameCall = ^TRenameCall;
  TRenameCall = record
    Component: Pointer;
    OldName, NewName: string;
  end;

procedure ComponentRenamedOne(const N: IInterface; Data: Pointer);
begin
  with PRenameCall(Data)^ do IOTAFormNotifier(N).ComponentRenamed(Component, OldName, NewName);
end;

function OtaPageOf(const FileName: string): TEditorPage;
begin
  if OtaHost = nil then Result := nil else Result := OtaHost.FindPage(FileName);
end;

{ the buffer of a page. A form shown as text (View as Text) is a module of its own, as in Delphi 6
  (measured), and its unit has none while it is: Delphi closes the unit's module then }
function OtaPageBuffer(Page: TEditorPage): IOTAEditBuffer;
var
  M: TSdOtaModule;
begin
  Result := nil;
  if (Page = nil) or (OtaModules = nil) or (Page.FormTextPage <> nil) then Exit;
  M := OtaModules.Find(Page.FileName);
  if M <> nil then Supports(M.SourceEditor, IOTAEditBuffer, Result);
end;

{ ---------------------------------------------------------------- TSdOtaEditState }

constructor TSdOtaEditState.Create;
begin
  inherited Create;
  Positions := TList.Create;
  Blocks := TList.Create;
  LastEdit := OtaEditPos(1, 1);
end;

destructor TSdOtaEditState.Destroy;
var
  I: Integer;
begin
  Positions.Free;
  for I := 0 to Blocks.Count - 1 do TObject(Blocks[I]).Free;
  Blocks.Free;
  inherited;
end;

{ ---------------------------------------------------------------- TSdOtaModule }

constructor TSdOtaModule.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FNotifiers := TSdNotifierList.Create;
  FSourceNotifiers := TSdNotifierList.Create;
  FFormNotifiers := TSdNotifierList.Create;
  FState := TSdOtaEditState.Create;
  FAdditional := TStringList.Create;
  FEditorNames := TStringList.Create;
  FEditorRefs := TInterfaceList.Create;
end;

destructor TSdOtaModule.Destroy;
begin
  if FTrackerObj <> nil then TSdOtaLineTracker(FTrackerObj).Module := nil;
  FTracker := nil;
  EditorsGone;
  FEditorRefs.Free;
  FEditorNames.Free;
  FAdditional.Free;
  FState.Free;
  FFormNotifiers.Free;
  FSourceNotifiers.Free;
  FNotifiers.Free;
  inherited;
end;

function TSdOtaModule.Page: TEditorPage;
begin
  Result := OtaPageOf(FFileName);
end;

function TSdOtaModule.HasForm: Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (P <> nil) and P.HasForm;
end;

function TSdOtaModule.FormFileName: string;
begin
  Result := ChangeFileExt(FFileName, '.dfm');
end;

function TSdOtaModule.SourceEditor: IOTASourceEditor;
begin
  Result := EditorOf(FFileName);
end;

function TSdOtaModule.FormEditor: IOTAFormEditor;
begin
  Result := nil;
  if not HasForm then Exit;
  if FForgotten then
  begin
    Result := TSdOtaFormEditor.Create(Self);
    Exit;
  end;
  if FFormEditorRef = nil then FFormEditorRef := TSdOtaFormEditor.Create(Self);
  Result := FFormEditorRef;
end;

{ the source editor object of a file of the module (Ref holds it while the caller uses it) }
function TSdOtaModule.EditorObject(const AFileName: string; out Ref: IOTASourceEditor): TObject;
var
  I: Integer;
  E: TSdOtaSourceEditor;
begin
  for I := 0 to FEditorNames.Count - 1 do
    if SameFileName(FEditorNames[I], AFileName) then
    begin
      Result := FEditorNames.Objects[I];
      Ref := TSdOtaSourceEditor(Result);
      Exit;
    end;
  E := TSdOtaSourceEditor.Create(Self, AFileName);
  Result := E;
  Ref := E;
  if FForgotten then Exit;
  FEditorNames.AddObject(AFileName, E);
  FEditorRefs.Add(Ref);
end;

function TSdOtaModule.EditorOf(const AFileName: string): IOTASourceEditor;
begin
  EditorObject(AFileName, Result);
end;

function TSdOtaModule.ViewOf(const AFileName: string): IOTAEditView;
var
  Ref: IOTASourceEditor;
begin
  Result := TSdOtaSourceEditor(EditorObject(AFileName, Ref)).View;
end;

procedure TSdOtaModule.EditorsGone;
var
  I: Integer;
begin
  FForgotten := True;
  for I := 0 to FEditorNames.Count - 1 do TSdOtaSourceEditor(FEditorNames.Objects[I]).ViewGone;
  FEditorNames.Clear;
  FEditorRefs.Clear;
  FFormEditorRef := nil;
end;

{ the unit's file and its form's text (View as Text) follow a rename of the unit }
procedure TSdOtaModule.EditorsRenamed(const OldFileName, NewFileName: string);
var
  I: Integer;
  E: TSdOtaSourceEditor;
  N: string;
begin
  for I := 0 to FEditorNames.Count - 1 do
  begin
    E := TSdOtaSourceEditor(FEditorNames.Objects[I]);
    if SameFileName(FEditorNames[I], OldFileName) then N := NewFileName
    else if SameFileName(FEditorNames[I], ChangeFileExt(OldFileName, '.dfm')) then N := ChangeFileExt(NewFileName, '.dfm')
    else Continue;
    FEditorNames[I] := N;
    E.FileName := N;
  end;
end;

function TSdOtaModule.Tracker: IOTAEditLineTracker;
var
  T: TSdOtaLineTracker;
begin
  if FTracker = nil then
  begin
    T := TSdOtaLineTracker.Create(Self);
    FTrackerObj := T;
    FTracker := T;
  end;
  Result := FTracker;
end;

procedure TSdOtaModule.DropModule(Module: HMODULE);
begin
  FNotifiers.DropModule(Module);
  FSourceNotifiers.DropModule(Module);
  FFormNotifiers.DropModule(Module);
  { the line tracker's IOTAEditLineNotifiers too: they would be called at the next edit }
  if FTrackerObj <> nil then TSdOtaLineTracker(FTrackerObj).Notifiers.DropModule(Module);
end;

procedure TSdOtaModule.GetOwners(L: TList);
var
  G: TSdProjectGroup;
  I: Integer;
begin
  L.Clear;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if G = nil then Exit;
  G.OwnersOf(FFileName, L);
  { a unit's owners: not the project whose source the file is }
  for I := L.Count - 1 downto 0 do
    if SameFile(TSdProject(L[I]).FileName, FFileName) then L.Delete(I);
end;

function TSdOtaModule.AddNotifier(const ANotifier: IOTAModuleNotifier): Integer;
begin
  Result := FNotifiers.Add(ANotifier);
  OtaModules.NeedDesignNotes;          // the form's changes are the module's too
end;

procedure TSdOtaModule.AddToInterface;
begin
end;

function TSdOtaModule.Close: Boolean;
begin
  Result := CloseModule(False);
end;

function TSdOtaModule.CloseModule(ForceClosed: Boolean): Boolean;
var
  P: TEditorPage;
begin
  P := Page;
  Result := (P = nil) or OtaHost.ClosePage(P, not ForceClosed);
end;

function TSdOtaModule.GetFileName: string;
begin
  Result := FFileName;
end;

{ the expert's file system the page reads and writes through ('' the disk) }
function TSdOtaModule.GetFileSystem: string;
var
  P: TEditorPage;
begin
  P := Page;
  if P <> nil then Result := P.FileSystem else Result := '';
end;

(* the text of a unit as Delphi 6's code manager reads it (Pasmgr.TPascalCodeManager.
   GetAdditionalFileExt): after the directive {$R *.dfm} or {$R *.xfm} each comment {*.ext} names an
   extension (with its dot; each once) - comments and strings elsewhere are no such comment *)
procedure AdditionalFileExts(const Source: string; Exts: TStrings);
var
  R: TRawToks;
  I, K: Integer;
  T, E: string;
  After, Ok: Boolean;
begin
  Exts.Clear;
  R := TRawToks.Create(Source, True);
  try
    After := False;
    for I := 0 to R.N - 1 do
    begin
      if R.T[I].Kind <> tkComment then Continue;
      T := R.Txt(I);
      if not After then
        After := SameText(T, '{$R *.dfm}') or SameText(T, '{$R *.xfm}')
      else if (Length(T) > 4) and (Copy(T, 1, 3) = '{*.') and (T[Length(T)] = '}') then
      begin
        E := Copy(T, 3, Length(T) - 3);
        Ok := True;
        for K := 2 to Length(E) do
          if not (E[K] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then Ok := False;
        if Ok and (Exts.IndexOf(E) < 0) then Exts.Add(E);
      end;
    end;
  finally
    R.Free;
  end;
end;

procedure TSdOtaModule.ScanAdditionalFiles;
var
  Exts: TStringList;
  Src: string;
  I: Integer;
begin
  if (OtaHost = nil) or not SameText(ExtractFileExt(FFileName), '.pas') then Exit;
  try
    Src := OtaHost.SourceOf(FFileName);
  except
    Exit;
  end;
  Exts := TStringList.Create;
  try
    AdditionalFileExts(Src, Exts);
    for I := 0 to Exts.Count - 1 do AddAdditionalFile(ChangeFileExt(FFileName, Exts[I]));
  finally
    Exts.Free;
  end;
end;

function TSdOtaModule.OpenEditorPage(const AFileName: string; Activate: Boolean): TEditorPage;
begin
  if Activate then Result := OtaHost.OpenFile(AFileName, True)
  else Result := OtaHost.OpenFileBehind(AFileName);
end;

function TSdOtaModule.ClosedFileText(const AFileName: string): string;
begin
  Result := OtaHost.SourceOf(AFileName);
end;

procedure TSdOtaModule.AddAdditionalFile(const AFileName: string);
var
  I: Integer;
begin
  if AFileName = '' then Exit;
  for I := 0 to FAdditional.Count - 1 do
    if SameText(FAdditional[I], AFileName) then Exit;
  FAdditional.Add(AFileName);
end;

{ Delphi's TUnitModule.HasForm: the form loaded, or a form file of the unit (.dfm, .xfm, .nfm);
  other files have no objects (TDocModule) }
function TSdOtaModule.HasObjects: Boolean;
var
  P: TEditorPage;
  Base: string;
begin
  Result := False;
  if not SameText(ExtractFileExt(FFileName), '.pas') then Exit;
  P := Page;
  if (P <> nil) and P.HasForm then
  begin
    Result := True;
    Exit;
  end;
  Base := ChangeFileExt(FFileName, '');
  Result := FileExistsU(Base + '.dfm') or FileExistsU(Base + '.xfm') or FileExistsU(Base + '.nfm');
end;

function TSdOtaModule.GetAdditionalModuleFileCount: Integer;
begin
  Result := FAdditional.Count;
end;

{ the file's source editor: its page when it is open, else the file's text (opened hidden to be
  written) - of this module, as Delphi's buffer belongs to the unit's module }
function TSdOtaModule.GetAdditionalModuleFileEditor(Index: Integer): IOTAEditor;
begin
  if (Index >= 0) and (Index < FAdditional.Count) then
    Result := EditorOf(FAdditional[Index])
  else
    Result := nil;
end;

function TSdOtaModule.GetModuleFileCount: Integer;
begin
  if HasForm then Result := 2 else Result := 1;
end;

{ 0 the unit's source, 1 its form. A form shown as text is a module of its own: its text is its
  source }
function TSdOtaModule.GetModuleFileEditor(Index: Integer): IOTAEditor;
begin
  case Index of
    0: Result := SourceEditor;
    1: Result := FormEditor;
  else
    Result := nil;
  end;
end;

function TSdOtaModule.GetOwnerCount: Integer;
var
  L: TList;
begin
  L := TList.Create;
  try
    GetOwners(L);
    Result := L.Count;
  finally
    L.Free;
  end;
end;

function TSdOtaModule.GetOwner(Index: Integer): IOTAProject;
var
  L: TList;
begin
  Result := nil;
  L := TList.Create;
  try
    GetOwners(L);
    if (Index >= 0) and (Index < L.Count) then
      Supports(OtaModules.ModuleIntf(TSdProject(L[Index]).FileName), IOTAProject, Result);
  finally
    L.Free;
  end;
end;

function TSdOtaModule.HasCoClasses: Boolean;
begin
  Result := False;
end;

procedure TSdOtaModule.RemoveNotifier(Index: Integer);
begin
  FNotifiers.Remove(Index);
end;

{ ForceSave: written even when nothing changed. The pages of its additional files that are
  modified are written with it, as Delphi 6's module writes its files (a creator's new ones) }
function TSdOtaModule.Save(ChangeName, ForceSave: Boolean): Boolean;
var
  P, A: TEditorPage;
  I: Integer;
begin
  P := Page;
  if (P <> nil) and ForceSave and not P.Modified then P.MarkModified;
  Result := (P <> nil) and OtaHost.SavePage(P, ChangeName);
  if not Result or ChangeName then Exit;
  for I := 0 to FAdditional.Count - 1 do
  begin
    A := OtaPageOf(FAdditional[I]);
    if (A <> nil) and A.Modified then OtaHost.SavePage(A, False);
  end;
end;

{ Delphi 6's (measured): renamed, nothing written - the module is modified, Save writes it there }
procedure TSdOtaModule.SetFileName(const AFileName: string);
var
  P: TEditorPage;
begin
  P := Page;
  if P <> nil then OtaHost.RenamePage(P, AFileName);
end;

{ Delphi's TEditBuffer.SetFileSystem: '' the disk again, an unknown one raises Delphi's
  exception; the next save writes through it }
procedure TSdOtaModule.SetFileSystem(const AFileSystem: string);
var
  P: TEditorPage;
begin
  if AFileSystem <> '' then NeedPageFileSystem(AFileSystem).Free;
  P := Page;
  if P <> nil then P.FileSystem := AFileSystem;
end;

{ the editor the user works in: the form or the source }
function TSdOtaModule.GetCurrentEditor: IOTAEditor;
var
  P: TEditorPage;
begin
  P := Page;
  if (P <> nil) and P.DesignView and P.HasForm then Result := FormEditor
  else Result := SourceEditor;
end;

function TSdOtaModule.GetOwnerModuleCount: Integer;
begin
  Result := GetOwnerCount;
end;

function TSdOtaModule.GetOwnerModule(Index: Integer): IOTAModule;
begin
  Result := GetOwner(Index);
end;

procedure TSdOtaModule.MarkModified;
var
  P: TEditorPage;
begin
  P := Page;
  if P <> nil then P.MarkModified;
end;

{ ---------------------------------------------------------------- TSdOtaProject }

function TSdOtaProject.Project: TSdProject;
begin
  if OtaHost = nil then Result := nil else Result := OtaHost.GroupProject(FFileName);
end;

function TSdOtaProject.IsActive: Boolean;
begin
  Result := (OtaHost <> nil) and (OtaHost.Project <> nil) and SameFile(OtaHost.Project.FileName, FFileName);
end;

{ a project is owned by no project (its owner module is the group's: GetOwnerModule) }
procedure TSdOtaProject.GetOwners(L: TList);
begin
  L.Clear;
end;

{ Delphi's TWorkspace.CloseProject / HideOrClose: the project's own files close (asked about), it
  stays in the group closed - active or not; the user is asked about unsaved files also when an
  expert forces the close }
function TSdOtaProject.CloseModule(ForceClosed: Boolean): Boolean;
begin
  Result := (OtaHost = nil) or OtaHost.CloseGroupProject(FFileName, ForceClosed);
end;

{ the project source, then its resource file (Delphi's order) }
function TSdOtaProject.GetModuleFileCount: Integer;
begin
  Result := 2;
end;

function TSdOtaProject.GetModuleFileEditor(Index: Integer): IOTAEditor;
begin
  case Index of
    0: Result := SourceEditor;
    1: Result := OtaModules.ProjectResource(FFileName);
  else
    Result := nil;
  end;
end;

{ the group; none for a package open beside it, which is no project of the group (Delphi's
  ToolsAPI: a package project outside the open project group may have no owner) }
function TSdOtaProject.GetOwnerModuleCount: Integer;
var
  G: TSdProjectGroup;
begin
  Result := 0;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if (G <> nil) and (G.IndexOfBeside(FFileName) < 0) then Result := 1;
end;

function TSdOtaProject.GetOwnerModule(Index: Integer): IOTAModule;
begin
  if (Index = 0) and (GetOwnerModuleCount > 0) then Result := OtaModules.GroupModule else Result := nil;
end;

{ ChangeName: the IDE's Save Project As (the group's entry follows the new name) }
function TSdOtaProject.Save(ChangeName, ForceSave: Boolean): Boolean;
var
  P: TEditorPage;
  Prj: TSdProject;
begin
  Prj := Project;
  if ChangeName and (Prj <> nil) then
  begin
    Result := OtaHost.SaveProjectAs(Prj, '');
    Exit;
  end;
  Result := True;
  P := Page;
  if P <> nil then Result := OtaHost.SavePage(P, ChangeName);
  if Prj <> nil then
    try
      Prj.SaveOptions;
    except
      on E: Exception do
      begin
        OtaError(E, 'IOTAProject.Save');
        Result := False;
      end;
    end;
  OtaModules.FlushResources;
end;

{ a project of the group or beside it: renamed, nothing written (Delphi 6's: measured) - its entry,
  its source's page and its module follow; Save writes the source, its options and its .res there }
procedure TSdOtaProject.SetFileName(const AFileName: string);
var
  Prj: TSdProject;
begin
  Prj := Project;
  if AFileName = '' then Exit;
  if Prj <> nil then OtaHost.RenameProject(Prj, AFileName)
  else inherited;
end;

function TSdOtaProject.GetModuleCount: Integer;
var
  P: TSdProject;
begin
  P := Project;
  if P = nil then Result := 0
  else if P.IsPackage then Result := P.UnitCount + P.Requires.Count
  else Result := P.UnitCount;
end;

{ the class a unit's form descends from (TForm, TDataModule, TFrame, a form of the project ...; ''
  unknown): its .dfm names the form's class (its header: nothing converted), the unit's source its
  ancestor }
function FormAncestor(const UnitFile, FormFile: string): string;
var
  N, C: string;
begin
  Result := '';
  try
    if DfmHeader(ReadFileU(FormFile), N, C) and (C <> '') then
      Result := FSGetAncestorName(OtaHost.SourceOf(UnitFile), C);
  except
    Result := '';
  end;
end;

{ a data module is Delphi's omtDataModule; a module that is no plain form names its design class -
  both found when they are asked for (TSdOtaModuleInfo.NeedFormClass): a loop over the modules for
  their names and files reads no form file and no unit }
function TSdOtaProject.GetModule(Index: Integer): IOTAModuleInfo;
var
  P: TSdProject;
  U: TProjectUnit;
  Info: TSdOtaModuleInfo;
begin
  Result := nil;
  P := Project;
  if (P = nil) or (Index < 0) then Exit;
  if Index < P.UnitCount then
  begin
    U := P.Units[Index];
    if U.HasForm then
    begin
      Info := TSdOtaModuleInfo.Create(omtForm, U.Name, U.FileName, U.FormName, '');
      Info.FFormFile := U.FormFileName;
    end
    else
      Info := TSdOtaModuleInfo.Create(omtUnit, U.Name, U.FileName, U.FormName, '');
    Result := Info;
  end
  else if P.IsPackage and (Index - P.UnitCount < P.Requires.Count) then
    Result := TSdOtaModuleInfo.Create(omtPackageImport, P.Requires[Index - P.UnitCount],
      P.Requires[Index - P.UnitCount] + '.dcp', '', '');
end;

function TSdOtaProject.GetProjectOptions: IOTAProjectOptions;
begin
  if FOptions = nil then
  begin
    FOptionsObj := TSdOtaProjectOptions.Create(FFileName);
    FOptions := TSdOtaProjectOptions(FOptionsObj);
  end;
  Result := FOptions;
end;

function TSdOtaProject.GetProjectBuilder: IOTAProjectBuilder;
begin
  Result := Self;
end;

{ into / out of this project, active or not (Delphi's TProject.AddFile: the project's own) }
procedure TSdOtaProject.AddFile(const AFileName: string; IsUnitOrForm: Boolean);
var
  P: TSdProject;
begin
  P := Project;
  if P <> nil then OtaHost.ProjectAddFileTo(P, AFileName);
end;

{ Delphi 6's RemoveFile (measured): it asks first, then closes the unit's module - also one another
  project has; a modified one asks whether to save it }
procedure TSdOtaProject.RemoveFile(const AFileName: string);
var
  P: TSdProject;
  M: IOTAModule;
begin
  P := Project;
  if (P = nil) or (DelphiMessageDlg(Format('Remove %s?', [AFileName]), mtConfirmation, [mbYes, mbNo]) <> mrYes) then
    Exit;
  OtaHost.ProjectRemoveFileFrom(P, AFileName);
  M := OtaModules.ModuleIntf(AFileName);
  if M <> nil then M.CloseModule(False);
end;

{ Delphi's flag: the options were changed through the API since the last build }
function TSdOtaProject.GetShouldBuild: Boolean;
begin
  Result := FShouldBuild;
end;

function TSdOtaProject.BuildProject(CompileMode: TOTACompileMode; Wait: Boolean): Boolean;
begin
  Result := BuildProject(CompileMode, Wait, True);
end;

function TSdOtaProject.BuildProject(CompileMode: TOTACompileMode; Wait, ClearMessages: Boolean): Boolean;
var
  P: TSdProject;
begin
  P := Project;
  Result := (P <> nil) and OtaHost.CompileProject(P, CompileMode, Wait, ClearMessages);
  if Result and (CompileMode = cmOTABuild) then FShouldBuild := False;
end;

{ ---------------------------------------------------------------- TSdOtaProjectGroup }

function TSdOtaProjectGroup.CloseModule(ForceClosed: Boolean): Boolean;
begin
  Result := OtaHost.CloseProject(ForceClosed);
end;

function TSdOtaProjectGroup.GetOwnerModuleCount: Integer;
begin
  Result := 0;
end;

function TSdOtaProjectGroup.Save(ChangeName, ForceSave: Boolean): Boolean;
begin
  Result := OtaHost.ExecuteAction('aSaveGroup');
end;

procedure TSdOtaProjectGroup.AddNewProject;
begin
  OtaHost.AddNewProject;
end;

procedure TSdOtaProjectGroup.AddExistingProject;
begin
  OtaHost.AddExistingProject;
end;

function TSdOtaProjectGroup.GetActiveProject: IOTAProject;
begin
  Result := nil;
  if (OtaHost <> nil) and (OtaHost.Project <> nil) then
    Supports(OtaModules.ModuleIntf(OtaHost.Project.FileName), IOTAProject, Result);
end;

{ the group's projects, closed ones too; the packages open beside the group are none of them, also
  while one is the active project }
function TSdOtaProjectGroup.GetProjectCount: Integer;
var
  G: TSdProjectGroup;
begin
  Result := 0;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if G <> nil then Result := G.Projects.Count;
end;

{ a closed project's place gives the group's first project, as Delphi 6's does (measured: its
  ProjectCount counts the closed one, its Projects gives none of its own) }
function TSdOtaProjectGroup.GetProject(Index: Integer): IOTAProject;
var
  G: TSdProjectGroup;
begin
  Result := nil;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if (G <> nil) and (Index >= 0) and (Index < G.Projects.Count) then
  begin
    if (Index > 0) and (G.LoadedProjectOf(G.Projects[Index]) = nil) then Index := 0;
    Supports(OtaModules.ModuleIntf(G.Projects[Index]), IOTAProject, Result);
  end;
end;

procedure TSdOtaProjectGroup.RemoveProject(const AProject: IOTAProject);
begin
  if AProject <> nil then OtaHost.RemoveGroupProject(AProject.FileName);
end;

{ Delphi 6's SetActiveProject (measured): a project of the group - the active one again, the IDE
  notifiers are told once more; a package beside the group it does not take (the Project Manager's
  Activate does) }
procedure TSdOtaProjectGroup.SetActiveProject(const AProject: IOTAProject);
var
  G: TSdProjectGroup;
begin
  if (AProject = nil) or (OtaHost = nil) then Exit;
  G := OtaHost.ProjectGroup;
  if (G = nil) or (G.Projects.IndexOf(AProject.FileName) < 0) then Exit;
  if (OtaHost.Project <> nil) and SameText(OtaHost.Project.FileName, AProject.FileName) then
    OtaFileNotification(ofnActiveProjectChanged, AProject.FileName)
  else
    OtaHost.ActivateProject(AProject.FileName);
end;

{ ---------------------------------------------------------------- TSdOtaTypeLibModule }

{ the library's unit in the library's folder (the name the importer gives it); '' while the module
  is not the view's library }
function TSdOtaTypeLibModule.UnitFile: string;
var
  U: string;
begin
  Result := '';
  if (OtaHost = nil) or not SameFile(OtaHost.TypeLibraryFile, FFileName) then Exit;
  U := OtaHost.TypeLibraryUnit;
  if U <> '' then Result := ExtractFilePath(FFileName) + U + '.pas';
end;

{ AFileName is the library's unit (UnitFile) }
function TSdOtaTypeLibModule.IsUnit(const AFileName: string): Boolean;
var
  U: string;
begin
  U := UnitFile;
  Result := (U <> '') and SameFile(AFileName, U);
end;

{ the unit's text, the importer's, while no page of it is open }
function TSdOtaTypeLibModule.ClosedFileText(const AFileName: string): string;
begin
  if IsUnit(AFileName) then Result := OtaHost.TypeLibraryUnitText
  else Result := inherited ClosedFileText(AFileName);
end;

{ the unit's page: in memory with the importer's text (written only when saved) }
function TSdOtaTypeLibModule.OpenEditorPage(const AFileName: string; Activate: Boolean): TEditorPage;
begin
  if IsUnit(AFileName) then
    Result := OtaHost.OpenWithText(AFileName, '', OtaHost.TypeLibraryUnitText, Activate)
  else
    Result := inherited OpenEditorPage(AFileName, Activate);
end;

{ the loaded projects whose type library it is (<project>.tlb): the group's, the packages beside it }
procedure TSdOtaTypeLibModule.GetOwners(L: TList);
var
  G: TSdProjectGroup;
  I: Integer;
begin
  L.Clear;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if G = nil then Exit;
  for I := 0 to G.AllCount - 1 do
    if (G.AllProject(I) <> nil) and SameFile(ChangeFileExt(G.AllFile(I), '.tlb'), FFileName) then
      L.Add(G.AllProject(I));
end;

{ the view emptied; the page of its unit, when one was made for an expert, goes with it }
function TSdOtaTypeLibModule.CloseModule(ForceClosed: Boolean): Boolean;
var
  U: string;
  P: TEditorPage;
begin
  U := UnitFile;
  Result := (OtaHost = nil) or not SameFile(OtaHost.TypeLibraryFile, FFileName) or OtaHost.CloseTypeLibrary;
  if not Result or (U = '') then Exit;
  P := OtaPageOf(U);
  if P <> nil then Result := OtaHost.ClosePage(P, not ForceClosed);
end;

function TSdOtaTypeLibModule.GetModuleFileCount: Integer;
begin
  if UnitFile <> '' then Result := 1 else Result := 0;
end;

function TSdOtaTypeLibModule.GetModuleFileEditor(Index: Integer): IOTAEditor;
var
  U: string;
begin
  Result := nil;
  U := UnitFile;
  if (Index = 0) and (U <> '') then Result := EditorOf(U);
end;

{ Delphi 6's: none (the library's editor is not the source editor) }
function TSdOtaTypeLibModule.GetCurrentEditor: IOTAEditor;
begin
  Result := nil;
end;

function TSdOtaTypeLibModule.Save(ChangeName, ForceSave: Boolean): Boolean;
begin
  Result := True;
end;

procedure TSdOtaTypeLibModule.SetFileName(const AFileName: string);
begin
end;

procedure TSdOtaTypeLibModule.MarkModified;
begin
end;

function TSdOtaTypeLibModule.GetAdditionalModuleFileCount: Integer;
begin
  Result := 0;
end;

{ ---------------------------------------------------------------- TSdOtaModuleInfo }

constructor TSdOtaModuleInfo.Create(AType: TOTAModuleType; const AName, AFileName, AFormName,
  ADesignClass: string);
begin
  inherited Create;
  FType := AType;
  FName := AName;
  FFileName := AFileName;
  FFormName := AFormName;
  FDesignClass := ADesignClass;
end;

{ a form unit's kind (a data module) and design class, from its form file and its unit, once }
procedure TSdOtaModuleInfo.NeedFormClass;
var
  Anc: string;
begin
  if FFormFile = '' then Exit;
  Anc := FormAncestor(FFileName, FFormFile);
  FFormFile := '';
  if SameText(Anc, 'TDataModule') then FType := omtDataModule;
  if (Anc <> '') and not SameText(Anc, 'TForm') then FDesignClass := Anc;
end;

function TSdOtaModuleInfo.GetModuleType: TOTAModuleType;
begin
  NeedFormClass;
  Result := FType;
end;

function TSdOtaModuleInfo.GetName: string; begin Result := FName; end;
function TSdOtaModuleInfo.GetFileName: string; begin Result := FFileName; end;
function TSdOtaModuleInfo.GetFormName: string; begin Result := FFormName; end;

function TSdOtaModuleInfo.GetDesignClass: string;
begin
  NeedFormClass;
  Result := FDesignClass;
end;

procedure TSdOtaModuleInfo.GetCoClasses(CoClasses: TStrings); begin end;
function TSdOtaModuleInfo.GetCustomId: string; begin Result := ''; end;
{ the unit's additional files: its module's, when it is open (a creator's files too), else the
  ones its text names }
procedure TSdOtaModuleInfo.GetAdditionalFiles(Files: TStrings);
var
  M: TSdOtaModule;
  I: Integer;
begin
  if (Files = nil) or (OtaModules = nil) then Exit;
  M := OtaModules.Find(FFileName, False);
  if M <> nil then
  begin
    for I := 0 to M.FAdditional.Count - 1 do Files.Add(M.FAdditional[I]);
    Exit;
  end;
  M := TSdOtaModule.Create(FFileName);
  try
    M.ScanAdditionalFiles;
    for I := 0 to M.FAdditional.Count - 1 do Files.Add(M.FAdditional[I]);
  finally
    M.Free;
  end;
end;

{ the module without opening its file: its source editor reads the file from the disk, a page comes only when an
  expert writes to it (without a tab) or shows it. Devart's DataSet Manager calls it for every unit of a project that
  opens: no file is opened for it }
function TSdOtaModuleInfo.OpenModule: IOTAModule;
begin
  Result := nil;
  if (OtaHost = nil) or (FFileName = '') then Exit;
  if (OtaHost.FindPage(FFileName) <> nil) or FileExistsU(FFileName) then Result := OtaModules.ModuleIntf(FFileName);
end;

{ ---------------------------------------------------------------- TSdOtaProjectOptions }

type
  { where an option is kept: a compiler switch (its letter), a number, a string, a flag (0 / 1),
    the version keys; or nowhere - an option of Delphi's C++, Kylix and assembler pages, read as
    its type's default, set to nothing }
  TOptKind = (okSwitch, okInt, okStr, okBool, okKeys, okNone);
  TOptDef = record
    Name, Section, Key: string;
    Kind: TOptKind;
    TypeKind: TTypeKind;          // what GetOptionNames says (Delphi's property type)
    Default: Integer;             // a number's when the .dof has none
    Listed: Boolean;              // in GetOptionNames (else a name of D6 Studio's before)
    NoneType: Char;               // okNone: its type's letter (b, f, i, t, e, l, z)
  end;

const
  { Delphi 6's option names, as its IOTAProjectOptions.GetOptionNames gives them - the published
    properties of coreide70's OptIntf.TCompilerOptions, VerInf.TVersionInfo and delphide70's
    PasProjOpts.TProjOptsManager, in that order -, and where the .dof keeps them:
    "Name=kind|section|key|default". Kinds: s switch (Byte), w warning (Byte), i number, t string,
    f flag (Boolean), e enumeration (a number), k the version keys (TStringList); n + b/f/i/t/e/l/z:
    not kept (Byte, Boolean, Integer, string, enumeration, TStringList, set). A name with "-" first
    is not listed (D6 Studio's name before Delphi's was found). }
  OptTable: array[0..246] of string = (
    'Align=s|Compiler|A', 'BoolEval=s|Compiler|B', 'Assertions=s|Compiler|C', 'UnitDebugInfo=s|Compiler|D',
    'ImportedData=s|Compiler|G', 'LongStrings=s|Compiler|H', 'IOChecks=s|Compiler|I', 'WriteableConst=s|Compiler|J',
    'LocalSymbols=s|Compiler|L', 'TypeInfo=s|Compiler|M', 'Optimization=s|Compiler|O', 'OpenStrings=s|Compiler|P',
    'OverflowChecks=s|Compiler|Q', 'RangeChecks=s|Compiler|R', 'StackChecks=s|Compiler|S', 'TypedAddress=s|Compiler|T',
    'SafeDivide=s|Compiler|U', 'VarStringChecks=s|Compiler|V', 'StackFrames=s|Compiler|W', 'ExtendedSyntax=s|Compiler|X',
    'ReferenceInfo=s|Compiler|Y', 'MinEnumSize=s|Compiler|Z',
    'DebugInfo=f|Linker|DebugInfo', 'RemoteSymbols=f|Linker|RemoteSymbols', 'OutputObj=e|Linker|OutputObjs',
    'HintFlag=f|Compiler|ShowHints|1', 'WarnFlag=f|Compiler|ShowWarnings|1', 'StackSize=i|Linker|MinStackSize|16384',
    'MaxStackSize=i|Linker|MaxStackSize|1048576', 'ResourceReserve=ni', 'ImageBase=i|Linker|ImageBase|4194304',
    'Target=ne', 'MapFile=e|Linker|MapFile', 'GenDRC=nf', 'GenDUI=nf', 'CompileName=nt',
    'Defines=t|Directories|Conditionals', 'SysDefines=nt', 'OutputDir=t|Directories|OutputDir',
    'UnitOutputDir=t|Directories|UnitOutputDir', 'UnitDir=t|Directories|SearchPath', 'ObjDir=t|Directories|SearchPath',
    'SrcDir=t|Directories|SearchPath', 'ResDir=t|Directories|SearchPath', 'NamespacePrefix=t|Compiler|NamespacePrefix',
    'PkgDllDir=t|Directories|PackageDLLOutputDir', 'OptionsString=nt', 'SOName=nt', 'SOPrefix=nt', 'SOPrefixDefined=nf',
    'SOSuffix=nt', 'SOVersion=nt', 'DynamicLoader=nt',
    'WarnSymbolDeprecated=w|Compiler|SymbolDeprecated|1', 'WarnSymbolLibrary=w|Compiler|SymbolLibrary|1',
    'WarnSymbolPlatform=w|Compiler|SymbolPlatform|1', 'WarnUnitLibrary=w|Compiler|UnitLibrary|1',
    'WarnUnitPlatform=w|Compiler|UnitPlatform|1', 'WarnUnitDeprecated=w|Compiler|UnitDeprecated|1',
    'WarnHresultCompat=w|Compiler|HResultCompat|1', 'WarnHidingMember=w|Compiler|HidingMember|1',
    'WarnHiddenVirtual=w|Compiler|HiddenVirtual|1', 'WarnGarbage=w|Compiler|Garbage|1',
    'WarnBoundsError=w|Compiler|BoundsError|1', 'WarnZeroNilCompat=w|Compiler|ZeroNilCompat|1',
    'WarnStringConstTrunced=w|Compiler|StringConstTruncated|1', 'WarnForLoopVarVarpar=w|Compiler|ForLoopVarVarPar|1',
    'WarnTypedConstVarpar=w|Compiler|TypedConstVarPar|1', 'WarnAsgToTypedConst=w|Compiler|AsgToTypedConst|1',
    'WarnCaseLabelRange=w|Compiler|CaseLabelRange|1', 'WarnForVariable=w|Compiler|ForVariable|1',
    'WarnConstructingAbstract=w|Compiler|ConstructingAbstract|1', 'WarnComparisonFalse=w|Compiler|ComparisonFalse|1',
    'WarnComparisonTrue=w|Compiler|ComparisonTrue|1', 'WarnComparingSignedUnsigned=w|Compiler|ComparingSignedUnsigned|1',
    'WarnCombiningSignedUnsigned=w|Compiler|CombiningSignedUnsigned|1',
    'WarnUnsupportedConstruct=w|Compiler|UnsupportedConstruct|1', 'WarnFileOpen=w|Compiler|FileOpen|1',
    'WarnFileOpenUnitsrc=w|Compiler|FileOpenUnitSrc|1', 'WarnBadGlobalSymbol=w|Compiler|BadGlobalSymbol|1',
    'WarnDuplicateCtorDtor=w|Compiler|DuplicateConstructorDestructor|1',
    'WarnInvalidDirective=w|Compiler|InvalidDirective|1', 'WarnPackageNoLink=w|Compiler|PackageNoLink|1',
    'WarnPackagedThreadvar=w|Compiler|PackageThreadVar|1', 'WarnImplicitImport=w|Compiler|ImplicitImport|1',
    'WarnHppemitIgnored=w|Compiler|HPPEMITIgnored|1', 'WarnNoRetval=w|Compiler|NoRetVal|1',
    'WarnUseBeforeDef=w|Compiler|UseBeforeDef|1', 'WarnForLoopVarUndef=w|Compiler|ForLoopVarUndef|1',
    'WarnUnitNameMismatch=w|Compiler|UnitNameMismatch|1', 'WarnNoCfgFileFound=w|Compiler|NoCFGFileFound|1',
    'WarnMessageDirective=w|Compiler|MessageDirective|1', 'WarnImplicitVariants=w|Compiler|ImplicitVariants|1',
    'WarnUnicodeToLocale=w|Compiler|UnicodeToLocale|1', 'WarnLocaleToUnicode=w|Compiler|LocaleToUnicode|1',
    'WarnImagebaseMultiple=w|Compiler|ImagebaseMultiple|1', 'WarnSuspiciousTypecast=w|Compiler|SuspiciousTypecast|1',
    'WarnPrivatePropaccessor=w|Compiler|PrivatePropAccessor|1', 'WarnUnsafeType=w|Compiler|UnsafeType',
    'WarnUnsafeCode=w|Compiler|UnsafeCode', 'WarnUnsafeCast=w|Compiler|UnsafeCast',
    'PkgDcpDir=t|Directories|PackageDCPOutputDir', 'UsePackages=f|Directories|UsePackages',
    'Packages=t|Directories|Packages', 'UnitAliases=t|Compiler|UnitAliases', 'ExeDescription=t|Linker|ExeDescription',
    'ImplicitBuild=nf', 'RuntimeOnly=nf', 'DesigntimeOnly=nf', 'DebugSourcePath=t|Directories|DebugSourceDirs',
    'ImageDebugInfo=nf', 'HeapSize=ni', 'MaxHeapSize=ni', 'LinkMaxErrors=ni', 'LinkShowMangle=nf', 'LinkGenImportLib=nf',
    'LinkGenLib=nf', 'LinkNoStateFiles=nf', 'LinkSubsysMajor=ni', 'LinkSubsysMinor=ni', 'LinkCaseSensitiveLink=nf',
    'LinkCalculateChecksum=nf', 'LinkFastTLS=nf', 'LinkReplaceResources=nf', 'LinkUserMajor=ni', 'LinkUserMinor=ni',
    'LinkImageComment=nt', 'LinkDelayLoad=nt', 'CppDebugInfo=nf', 'LineNumbers=nf', 'AutoRegVars=nf',
    'MergeDupStrs=nf', 'EnableInLines=nf', 'ShowWarnings=ne', 'StdStackFrame=nf', 'TreatEnumsAsInts=nf', 'PCH=ne',
    'ShowInfoMsgs=nf', 'ShowExtendedMsgs=nf', 'GenDll=nf', 'GenConsoleApp=nf', 'GenPackage=nf', 'GenStaticLibrary=nf',
    'ShowLinkerWarnings=nf', 'LinkDebugVcl=nf', 'InstructionSet=ne', 'Alignment=ne', 'CallingConvention=ne',
    'RegisterVars=ne', 'Ansi=ne', 'AutoDep=nf', 'Underscore=nf', 'PICCodeGen=nf', 'FastFloat=nf', 'PentiumFloat=nf',
    'NestedComments=nf', 'MFCCompat=nf', 'IdentLen=ni', 'MemberPrecision=nf', 'ForLoops=nf', 'TwoChar=nf',
    'CodeModifiers=nf', 'EnableRTTI=nf', 'EnableExceptions=nf', 'EHLocalInfo=nf', 'EHDtor=nf', 'EHPrologs=nf',
    'ZeroBaseClass=nf', 'ZeroClassFunction=nf', 'ForceCppCompile=nf', 'MemberPointer=ne', 'VTables=ne', 'Templates=ne',
    'PchPath=nt', 'PchStopAfter=nt', 'UseDynamicRtl=nf', 'MultiThreaded=nf', 'ATLMultiUse=nf', 'ATLDebugQI=nf',
    'ATLCoinitMultiThreaded=nf', 'ATLAutoRegisterInproc=nf', 'ATLDebugRefCount=nf', 'ATLDebug=nf', 'ATLThreading=ne',
    'CodeOpt=ne', 'FloatSupport=ne', 'IncludePath=nt', 'LibPath=nt', 'DebugPath=nt', 'ReleasePath=nt', 'LibraryList=nt',
    'TasmViaCppOpts=nt', 'ClearPackageCache=nf', 'ClearUnitCache=nf', 'MarkModified=nf', 'CaseSensitive=nf',
    'ExtendedDictionary=nf', 'PurgeComment=nf', 'PageSize=ni', 'ListFile=nt', 'TasmCrossReference=nf',
    'TasmSymbolTables=nf', 'TasmGenerateListing=nf', 'TasmIncludeConditionals=nf', 'TasmIncludeErrors=nf',
    'TasmExpanded=nf', 'TasmCaseCheckingOn=nf', 'TasmAllCase=nf', 'TasmDebugOn=nf', 'TasmFullDebug=nf',
    'TasmWarningsOn=nf', 'TasmWarningsLevel1=nf', 'TasmHashTable=ni', 'TasmPasses=ni', 'TasmSymbolLength=ni',
    'TasmDirective=nt', 'NoAskLibs=nf', 'CGGlobalStackAccesses=nf', 'CGThisPointer=nf', 'CGInlinePointer=nf',
    'CGLinkCGLib=nf',
    'AutoIncBuildNum=f|Version Info|AutoIncBuild', 'Build=i|Version Info|Build', 'CodePage=i|Version Info|CodePage|1252',
    'IncludeVersionInfo=f|Version Info|IncludeVerInfo', 'Keys=k|Version Info Keys', 'Locale=i|Version Info|Locale|1033',
    'MajorVersion=i|Version Info|MajorVer|1', 'MinorVersion=i|Version Info|MinorVer', 'ModuleAttribs=nz',
    'Release=i|Version Info|Release',
    'HostApplication=t|Parameters|HostApplication', 'RunParams=t|Parameters|RunParams', 'EnvVars=nl', 'SysVars=nl',
    'Launcher=t|Parameters|Launcher', 'UseLauncher=f|Parameters|UseLauncher', 'DebugCWD=t|Parameters|DebugCWD',
    'RemoteHost=t|Parameters|RemoteHost', 'RemotePath=t|Parameters|RemotePath',
    'RemoteLauncher=t|Parameters|RemoteLauncher', 'RemoteCWD=t|Parameters|RemoteCWD',
    'RemoteDebug=f|Parameters|RemoteDebug',
    '-ShowHints=f|Compiler|ShowHints|1', '-ConsoleApp=i|Linker|ConsoleApp|1', '-MinStackSize=i|Linker|MinStackSize|16384',
    '-OutputObjs=i|Linker|OutputObjs');
  KeysSection = 'Version Info Keys';

{ OptTable's entry I }
function OptDef(I: Integer): TOptDef;
var
  S, K: string;
  P: Integer;

  function Part: string;
  begin
    P := Pos('|', S);
    if P = 0 then P := Length(S) + 1;
    Result := Copy(S, 1, P - 1);
    Delete(S, 1, P);
  end;

begin
  S := OptTable[I];
  Result.Listed := S[1] <> '-';
  if not Result.Listed then Delete(S, 1, 1);
  P := Pos('=', S);
  Result.Name := Copy(S, 1, P - 1);
  Delete(S, 1, P);
  K := Part;
  Result.Section := Part;
  Result.Key := Part;
  Result.Default := StrToIntDef(Part, 0);
  case K[1] of
    's', 'w':
      begin
        Result.Kind := okSwitch;
        if K[1] = 'w' then Result.Kind := okInt;
        Result.TypeKind := tkInteger;
      end;
    'i':
      begin
        Result.Kind := okInt;
        Result.TypeKind := tkInteger;
      end;
    'e':
      begin
        Result.Kind := okInt;
        Result.TypeKind := tkEnumeration;
      end;
    't':
      begin
        Result.Kind := okStr;
        Result.TypeKind := tkLString;
      end;
    'f':
      begin
        Result.Kind := okBool;
        Result.TypeKind := tkEnumeration;
      end;
    'k':
      begin
        Result.Kind := okKeys;
        Result.TypeKind := tkClass;
      end;
  else
    begin
      Result.Kind := okNone;
      Result.NoneType := K[2];
      case K[2] of
        'f', 'e': Result.TypeKind := tkEnumeration;
        't': Result.TypeKind := tkLString;
        'l': Result.TypeKind := tkClass;
        'z': Result.TypeKind := tkSet;
      else
        Result.TypeKind := tkInteger;
      end;
    end;
  end;
end;

function OptIndex(const Name: string): Integer;
var
  I, P, Q: Integer;
begin
  for I := Low(OptTable) to High(OptTable) do
  begin
    P := Pos('=', OptTable[I]);
    if OptTable[I][1] = '-' then Q := 2 else Q := 1;
    if (P - Q = Length(Name)) and (StrLIComp(PChar(OptTable[I]) + Q - 1, PChar(Name), Length(Name)) = 0) then
    begin
      Result := I;
      Exit;
    end;
  end;
  Result := -1;
end;

function OtaProjectOptionNames: TOTAOptionNameArray;
var
  I, N: Integer;
  D: TOptDef;
begin
  SetLength(Result, Length(OptTable));
  N := 0;
  for I := Low(OptTable) to High(OptTable) do
  begin
    D := OptDef(I);
    if not D.Listed then Continue;
    Result[N].Name := D.Name;
    Result[N].Kind := D.TypeKind;
    Inc(N);
  end;
  SetLength(Result, N);
end;

constructor TSdOtaProjectOptions.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FKeys := TStringList.Create;
end;

destructor TSdOtaProjectOptions.Destroy;
begin
  FKeys.Free;
  inherited;
end;

function TSdOtaProjectOptions.Project: TSdProject;
begin
  if OtaHost = nil then Result := nil else Result := OtaHost.GroupProject(FFileName);
end;

{ Project | Options of this project, active or not (Delphi's TProjectOptions.EditOptions) }
procedure TSdOtaProjectOptions.EditOptions;
var
  P: TSdProject;
begin
  P := Project;
  if P <> nil then OtaHost.EditProjectOptions(P);
end;

function TSdOtaProjectOptions.GetOptionValue(const ValueName: string): Variant;
var
  P: TSdProject;
  I: Integer;
  D: TOptDef;
begin
  Result := Unassigned;
  P := Project;
  if P = nil then Exit;
  I := OptIndex(ValueName);
  if I < 0 then Exit;
  D := OptDef(I);
  case D.Kind of
    { the project's version keys: the list experts change in place - each change is written back
      (KeysChanged), and the list is read again, a change made in Project | Options too }
    okKeys:
      begin
        FKeys.OnChange := nil;
        FKeys.Clear;
        P.Dof.ReadSectionValues(KeysSection, FKeys);
        FKeys.OnChange := KeysChanged;
        Result := Integer(FKeys);
      end;
    okStr: Result := P.OptStr(D.Section, D.Key, '');
    okBool: Result := P.OptInt(D.Section, D.Key, D.Default) <> 0;
    okSwitch: Result := P.OptInt(D.Section, D.Key, CompilerSwitchDefault(D.Key[1]));
    okInt: Result := P.OptInt(D.Section, D.Key, D.Default);
  else
    { an option no page of D6 Studio has: its type's default }
    case D.NoneType of
      't': Result := '';
      'f': Result := False;
    else
      Result := 0;
    end;
  end;
end;

procedure TSdOtaProjectOptions.SetOptionValue(const ValueName: string; const Value: Variant);
var
  P: TSdProject;
  I: Integer;
  D: TOptDef;
  L: TStrings;
  M: TSdOtaModule;
begin
  P := Project;
  if P = nil then Exit;
  I := OptIndex(ValueName);
  if I < 0 then Exit;
  D := OptDef(I);
  case D.Kind of
    okKeys:
      begin
        L := TStrings(Integer(Value));
        if L = nil then Exit;
        WriteKeys(P, L);
      end;
    okStr: P.SetOptStr(D.Section, D.Key, VarToStr(Value));
    okBool: P.SetOptInt(D.Section, D.Key, Ord(Boolean(Value)));
    okSwitch, okInt: P.SetOptInt(D.Section, D.Key, Integer(Value));
  else
    Exit;
  end;
  FModified := True;
  { what the compiler is told: the next compile should build everything }
  if SameText(D.Section, 'Compiler') or SameText(D.Section, 'Linker') or SameText(D.Section, 'Directories') then
  begin
    M := OtaModules.Find(FFileName, False);
    if M is TSdOtaProject then TSdOtaProject(M).FShouldBuild := True;
  end;
  OtaHost.ProjectOptionsChanged(P);
end;

procedure TSdOtaProjectOptions.WriteKeys(P: TSdProject; L: TStrings);
var
  I: Integer;
begin
  P.Dof.EraseSection(KeysSection);
  for I := 0 to L.Count - 1 do P.SetOptStr(KeysSection, L.Names[I], ValueFromIndex(L, I));
end;

{ an expert changed the list of Values['Keys'] in place }
procedure TSdOtaProjectOptions.KeysChanged(Sender: TObject);
var
  P: TSdProject;
begin
  P := Project;
  if P = nil then Exit;
  WriteKeys(P, FKeys);
  FModified := True;
  OtaHost.ProjectOptionsChanged(P);
end;

function TSdOtaProjectOptions.GetOptionNames: TOTAOptionNameArray;
begin
  Result := OtaProjectOptionNames;
end;

procedure TSdOtaProjectOptions.SetModifiedState(State: Boolean);
begin
  FModified := State;
end;

{ also the project's options changed in the IDE and not saved (TSdProject.OptionsModified) }
function TSdOtaProjectOptions.GetModifiedState: Boolean;
var
  P: TSdProject;
begin
  P := Project;
  Result := FModified or ((P <> nil) and P.OptionsModified);
end;

{ ---------------------------------------------------------------- TSdOtaModuleManager }

constructor TSdOtaModuleManager.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FRefs := TInterfaceList.Create;
  FResNames := TStringList.Create;
  FResRefs := TInterfaceList.Create;
  FSearch := TSdOtaSearchOptions.Create;
end;

destructor TSdOtaModuleManager.Destroy;
begin
  FSearch := nil;
  FResRefs.Free;
  FResNames.Free;
  FRefs.Free;
  FNames.Free;
  inherited;
end;

{ the project group's module: its file, or its name when it has none yet; none for the empty group
  Close All leaves - no project, no file -, as Delphi 6 lists no module then (measured) }
function TSdOtaModuleManager.GroupKey: string;
var
  G: TSdProjectGroup;
begin
  Result := '';
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if (G = nil) or ((G.FileName = '') and (G.Count = 0)) then Exit;
  if G.FileName <> '' then Result := G.FileName else Result := G.Name + '.bpg';
end;

{ a group module of another name is one of a group before (closed, another one opened, or none
  now): it goes first - its notifiers told Destroyed, as of Delphi's workspace before -; a Save
  Project Group As renames the module instead (Renamed) }
function TSdOtaModuleManager.GroupModule: IOTAModule;
var
  I: Integer;
  Key, Stale: string;
begin
  Result := nil;
  Key := GroupKey;
  repeat
    Stale := '';
    for I := 0 to FNames.Count - 1 do
      if (FNames.Objects[I] is TSdOtaProjectGroup) and not SameText(FNames[I], Key) then Stale := FNames[I];
    { a notifier told may change the modules: looked for again }
    if Stale <> '' then Forget(Stale);
  until Stale = '';
  if Key <> '' then Result := ModuleIntf(Key);
end;

function TSdOtaModuleManager.KindOf(const FileName: string): TClass;
var
  G: TSdProjectGroup;
begin
  Result := nil;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  if (G <> nil) and SameFile(FileName, GroupKey) then
  begin
    Result := TSdOtaProjectGroup;
    Exit;
  end;
  if (OtaHost.Project <> nil) and SameFile(FileName, OtaHost.Project.FileName) then
  begin
    Result := TSdOtaProject;
    Exit;
  end;
  { a project of the group - loaded, or closed in it (IOTAProjectGroup.Projects lists it) -, or a
    package open beside the group (a module, in no project group: Delphi's misc projects) }
  if (G <> nil) and ((G.IndexOf(FileName) >= 0) or (G.IndexOfBeside(FileName) >= 0)) then
  begin
    Result := TSdOtaProject;
    Exit;
  end;
  if SameFile(FileName, OtaHost.TypeLibraryFile) then
  begin
    Result := TSdOtaTypeLibModule;
    Exit;
  end;
  if OtaPageOf(FileName) <> nil then Result := TSdOtaModule;
end;

{ a name that names its file whatever the current folder is: with a drive and its root, a network
  name, a marked Unicode name }
function FullPath(const Name: string): Boolean;
begin
  Result := IsUnicodePath(Name) or
    ((Length(Name) >= 3) and (Name[1] in ['A'..'Z', 'a'..'z']) and (Name[2] = ':') and (Name[3] in ['\', '/'])) or
    ((Length(Name) >= 2) and (Name[1] in ['\', '/']) and (Name[2] in ['\', '/']));
end;

{ the name the IDE knows a file by - a module's, a page's, the project's, a project of the
  group's, the group's -, also when an expert writes it otherwise: relative, with forward
  slashes, its 8.3 name (one module per file). The name itself when the IDE does not know the
  file; a bare name (an untitled file's) only as it is written. ModulesOnly: a module's name or
  the name itself - all a look for an existing module needs: a module named as a page or a
  project is found by that name's real name as well. The real name of a file looks at the disk
  (its long name): a module keeps the one of its full name. }
function TSdOtaModuleManager.KnownName(const FileName: string; ModulesOnly: Boolean): string;
var
  Wanted: WideString;
  Found: string;
  I: Integer;
  G: TSdProjectGroup;

  function RealName(const Name: string): WideString;
  begin
    Result := DisplayPath(ExpandPathU(StringReplace(Name, '/', '\', [rfReplaceAll])));
  end;

  function Known(const Name: string): Boolean;
  begin
    Result := (Name <> '') and (SameText(Name, FileName) or WideSameText(RealName(Name), Wanted));
    if Result then Found := Name;
  end;

  { Known for module I, with the real name the module keeps }
  function KnownModule(I: Integer): Boolean;
  var
    M: TSdOtaModule;
    Name: string;
  begin
    Name := FNames[I];
    if (Name = '') or SameText(Name, FileName) or not FullPath(Name) then
    begin
      Result := Known(Name);
      Exit;
    end;
    M := TSdOtaModule(FNames.Objects[I]);
    if M.FRealKey <> Name then
    begin
      M.FRealName := RealName(Name);
      M.FRealKey := Name;
    end;
    Result := WideSameText(M.FRealName, Wanted);
    if Result then Found := Name;
  end;

begin
  Result := FileName;
  if (OtaHost = nil) or (FileName = '') then Exit;
  if (Pos('\', FileName) = 0) and (Pos('/', FileName) = 0) and (Pos(':', FileName) = 0) then Exit;
  Wanted := RealName(FileName);
  Found := '';
  for I := 0 to FNames.Count - 1 do
    if KnownModule(I) then Break;
  if not ModulesOnly then
  begin
    if Found = '' then
      for I := 0 to OtaHost.PageCount - 1 do
        if Known(OtaHost.Pages(I).FileName) then Break;
    if (Found = '') and (OtaHost.Project <> nil) then Known(OtaHost.Project.FileName);
    G := OtaHost.ProjectGroup;
    if (Found = '') and (G <> nil) then
      for I := 0 to G.AllCount - 1 do
        if Known(G.AllFile(I)) then Break;
    if Found = '' then Known(GroupKey);
    if Found = '' then Known(OtaHost.TypeLibraryFile);
  end;
  if Found <> '' then Result := Found;
end;

function TSdOtaModuleManager.Find(const FileName: string; Make: Boolean): TSdOtaModule;
var
  I: Integer;
  K: TClass;
  Name: string;
begin
  Result := nil;
  if FileName = '' then Exit;
  Name := FileName;
  I := FNames.IndexOf(Name);
  { the module of another name of the file; a look that makes none needs only the modules' names
    - none at all without modules (a page's edits ask at each change) }
  if (I < 0) and (Make or (FNames.Count > 0)) then
  begin
    Name := KnownName(FileName, not Make);
    if Name <> FileName then I := FNames.IndexOf(Name);
  end;
  if I >= 0 then
  begin
    Result := TSdOtaModule(FNames.Objects[I]);
    { a project or group file opened as text before it was one (a module creator of the file):
      its file's module is the project's or the group's now - one module per file }
    if not Make or (Result.ClassType <> TSdOtaModule) or
      not (IsProjectFile(Name) or IsProjectGroupFile(Name)) or (KindOf(Name) = TSdOtaModule) then Exit;
    Forget(Name);
    Result := nil;
  end;
  if not Make then Exit;
  K := KindOf(Name);
  if K = TSdOtaProjectGroup then Result := TSdOtaProjectGroup.Create(Name)
  else if K = TSdOtaProject then Result := TSdOtaProject.Create(Name)
  else if K = TSdOtaTypeLibModule then Result := TSdOtaTypeLibModule.Create(Name)
  else if K = TSdOtaModule then Result := TSdOtaModule.Create(Name)
  else Exit;
  FNames.AddObject(Name, Result);
  FRefs.Add(IOTAModule(Result));
  if K = TSdOtaModule then Result.ScanAdditionalFiles;
end;

function TSdOtaModuleManager.ModuleIntf(const FileName: string): IOTAModule;
var
  M: TSdOtaModule;
begin
  M := Find(FileName);
  if M = nil then Result := nil else Result := M;
end;

procedure TSdOtaModuleManager.List(L: TInterfaceList);
var
  G: TSdProjectGroup;
  I: Integer;
  P: TEditorPage;
  F: string;

  procedure AddModule(const M: IOTAModule);
  begin
    if (M <> nil) and (L.IndexOf(M) < 0) then L.Add(M);
  end;

begin
  L.Clear;
  if OtaHost = nil then Exit;
  G := OtaHost.ProjectGroup;
  { the group - also without projects, as Delphi's workspace -, its loaded projects (every one, the
    active one or not), then the packages open beside the group }
  if G <> nil then
  begin
    AddModule(GroupModule);
    for I := 0 to G.AllCount - 1 do
      if G.AllProject(I) <> nil then AddModule(ModuleIntf(G.AllFile(I)));
  end;
  for I := 0 to OtaHost.PageCount - 1 do
  begin
    P := OtaHost.Pages(I);
    if P.FormTextPage <> nil then Continue;      // its form's text is the module (View as Text)
    F := P.FileName;
    if (OtaHost.Project <> nil) and SameFile(F, OtaHost.Project.FileName) then Continue;
    if (G <> nil) and (G.IndexOf(F) >= 0) then Continue;
    AddModule(ModuleIntf(F));
  end;
  { the Type Library view's library: a file's module, after the pages }
  if OtaHost.TypeLibraryFile <> '' then AddModule(ModuleIntf(OtaHost.TypeLibraryFile));
end;

function TSdOtaModuleManager.CurrentModule: IOTAModule;
var
  P: TEditorPage;
begin
  Result := nil;
  if OtaHost = nil then Exit;
  P := OtaHost.ActivePage;
  if P <> nil then
  begin
    if P.FormTextPage <> nil then P := P.FormTextPage;
    Result := ModuleIntf(P.FileName);
  end
  else if OtaHost.Project <> nil then
    Result := ModuleIntf(OtaHost.Project.FileName);
end;

function TSdOtaModuleManager.FindFormModule(const FormName: string): IOTAModule;
var
  I, K: Integer;
  Page: TEditorPage;
  U: TProjectUnit;
  G: TSdProjectGroup;
  P: TSdProject;
begin
  Result := nil;
  if OtaHost = nil then Exit;
  for I := 0 to OtaHost.PageCount - 1 do
  begin
    Page := OtaHost.Pages(I);
    if Page.HasForm and (Page.FormOwner = nil) and (Page.Designer <> nil) and (Page.Designer.Root <> nil) and
      SameText(Page.Designer.Root.Name, FormName) then
    begin
      Result := ModuleIntf(Page.FileName);
      Exit;
    end;
  end;
  { an open unit of a project by the form its project source names: the active project's first,
    then the other loaded projects' - the group's, the packages beside it }
  G := OtaHost.ProjectGroup;
  if G = nil then Exit;
  for K := -1 to G.AllCount - 1 do
  begin
    if K < 0 then P := OtaHost.Project else P := G.AllProject(K);
    if (P = nil) or ((K >= 0) and (P = OtaHost.Project)) then Continue;
    for I := 0 to P.UnitCount - 1 do
    begin
      U := P.Units[I];
      if SameText(U.FormName, FormName) and (OtaPageOf(U.FileName) <> nil) and
        (OtaPageOf(U.FileName).FormTextPage = nil) then
      begin
        Result := ModuleIntf(U.FileName);
        Exit;
      end;
    end;
  end;
end;

function TSdOtaModuleManager.ProjectResource(const ProjectFile: string): IOTAProjectResource;
var
  I: Integer;
  R: TSdOtaProjectResource;
begin
  Result := nil;
  if ProjectFile = '' then Exit;
  I := FResNames.IndexOf(ProjectFile);
  if I < 0 then
  begin
    R := TSdOtaProjectResource.Create(ProjectFile);
    FResNames.AddObject(ProjectFile, R);
    I := FResRefs.Add(IOTAProjectResource(R));
  end;
  Result := IOTAProjectResource(FResRefs[I]);
end;

function TSdOtaModuleManager.ProjectResourceCopy(const ProjectFile: string): IOTAProjectResource;
var
  I: Integer;
begin
  Result := nil;
  if ProjectResource(ProjectFile) = nil then Exit;
  I := FResNames.IndexOf(ProjectFile);
  Result := TSdOtaProjectResource.CreateCopy(TSdOtaProjectResource(FResNames.Objects[I]));
end;

procedure TSdOtaModuleManager.FlushResources;
var
  I: Integer;
begin
  for I := 0 to FResNames.Count - 1 do FlushResource(I);
end;

{ the resource object Index written when it changed; a failure is reported (OtaError) }
procedure TSdOtaModuleManager.FlushResource(Index: Integer);
begin
  try
    TSdOtaProjectResource(FResNames.Objects[Index]).Flush;
  except
    on E: Exception do OtaError(E, 'project resource');
  end;
end;

{ the resource object of a project written and let go (an expert's reference keeps it alive) }
procedure TSdOtaModuleManager.DropResource(const ProjectFile: string);
var
  I: Integer;
begin
  I := FResNames.IndexOf(ProjectFile);
  if I < 0 then Exit;
  FlushResource(I);
  FResNames.Delete(I);
  FResRefs.Delete(I);
end;

function TSdOtaModuleManager.SearchOptions: IOTAReplaceOptions;
begin
  Result := FSearch;
end;

procedure TSdOtaModuleManager.Forget(const FileName: string);
var
  I: Integer;
  M: TSdOtaModule;
  Keep: IOTAModule;
begin
  I := FNames.IndexOf(FileName);
  if I < 0 then Exit;
  M := TSdOtaModule(FNames.Objects[I]);
  Keep := M;
  FNames.Delete(I);
  FRefs.Delete(I);
  { as a module goes in Delphi: its own notifiers first, while its editors are still there - an
    expert's module notifier takes its editor notifiers off then (GExperts asserts that they are
    still registered) -, then its editors' notifiers and its line tracker's }
  CallNotifiers(M.Notifiers, nkDestroyed);
  CallNotifiers(M.SourceNotifiers, nkDestroyed);
  CallNotifiers(M.FormNotifiers, nkDestroyed);
  if M.FTrackerObj <> nil then
    CallNotifiers(TSdOtaLineTracker(M.FTrackerObj).Notifiers, nkDestroyed);
  M.EditorsGone;
end;

procedure TSdOtaModuleManager.ForgetProjects;
var
  I: Integer;
  G: TSdProjectGroup;

  { a package open beside the group: its module stays (the group's going leaves it open) }
  function Beside(const FileName: string): Boolean;
  begin
    Result := (G <> nil) and (G.IndexOfBeside(FileName) >= 0);
  end;

begin
  if OtaHost <> nil then G := OtaHost.ProjectGroup else G := nil;
  FlushResources;
  for I := FNames.Count - 1 downto 0 do
    if ((FNames.Objects[I] is TSdOtaProject) and not Beside(FNames[I])) or (FNames.Objects[I] is TSdOtaProjectGroup) then
      Forget(FNames[I]);
  for I := FResNames.Count - 1 downto 0 do
    if not Beside(FResNames[I]) then
    begin
      FResRefs.Delete(I);
      FResNames.Delete(I);
    end;
end;

procedure TSdOtaModuleManager.ForgetProject(const ProjectFile: string);
var
  I: Integer;
begin
  DropResource(ProjectFile);
  I := FNames.IndexOf(ProjectFile);
  if (I >= 0) and (FNames.Objects[I] is TSdOtaProject) then Forget(FNames[I]);
end;

procedure TSdOtaModuleManager.DropModule(Module: HMODULE);
var
  I: Integer;
begin
  for I := 0 to FNames.Count - 1 do TSdOtaModule(FNames.Objects[I]).DropModule(Module);
end;

{ a page's module: none for a unit whose form is shown as text, whose text is a module of its own }
function ModuleOfPage(Page: TEditorPage; Make: Boolean): TSdOtaModule;
begin
  Result := nil;
  if (Page = nil) or (OtaModules = nil) or (Page.FormTextPage <> nil) then Exit;
  Result := OtaModules.Find(Page.FileName, Make);
end;

{ the editor notifiers of a module that are IOTAEditorNotifier: told of a view }
procedure CallViewNotifiers(M: TSdOtaModule; Activated: Boolean; Op: TOperation);
var
  C: TViewCall;
begin
  if (M = nil) or (M.SourceNotifiers.Active = 0) then Exit;
  C.View := M.ViewOf(M.FileName);
  C.Activated := Activated;
  C.Op := Op;
  M.SourceNotifiers.Each(IOTAEditorNotifier, ViewNotifyOne, @C, 'IOTAEditorNotifier');
end;

procedure TSdOtaModuleManager.PageOpened(Page: TEditorPage);
begin
  CallViewNotifiers(ModuleOfPage(Page, False), False, opInsert);
end;

procedure TSdOtaModuleManager.PageClosing(Page: TEditorPage);
begin
  if FDesignPage = Page then FDesignPage := nil;
  if (Page <> nil) and (Page.FormTextPage = nil) then ModuleClosed(Page.FileName, OtaHost.PageHasTab(Page));
end;

{ a module's page closes, or a unit's module goes while its page stays - its form shown as text,
  which Delphi 6 opens as a module of its own as it closes the unit's (measured): the editor
  notifiers are told the view goes (one it had: ViewGoes), the module goes; a project's source page closes, the
  project stays }
procedure TSdOtaModuleManager.ModuleClosed(const FileName: string; ViewGoes: Boolean);
var
  M: TSdOtaModule;
begin
  M := Find(FileName, False);
  if M = nil then Exit;
  if ViewGoes then CallViewNotifiers(M, False, opRemove);
  if (M is TSdOtaProject) or (M is TSdOtaProjectGroup) then Exit;
  Forget(M.FileName);
end;

procedure TSdOtaModuleManager.PageActivated(Page: TEditorPage);
var
  M: TSdOtaModule;
begin
  M := ModuleOfPage(Page, False);
  if M = nil then Exit;
  CallViewNotifiers(M, True, opInsert);
  DesignShown(Page);
end;

procedure TSdOtaModuleManager.PageEdited(Page: TEditorPage; Position, LinesAdded: Integer);
var
  M: TSdOtaModule;
  L: Integer;
begin
  M := ModuleOfPage(Page, False);
  if M = nil then Exit;
  M.State.LastEdit := OffsetToEditPos(Page.Editor, Position);
  M.State.ChangedAt := Now;
  if (LinesAdded <> 0) and (M.FTrackerObj <> nil) then
  begin
    L := Page.Editor.LineFromPos(Position) + 1;
    { lines inserted at a line's start push that line down too: its text moves }
    if (LinesAdded > 0) and (Position = Page.Editor.PosFromLine(L - 1)) then Dec(L);
    TSdOtaLineTracker(M.FTrackerObj).Edited(L, LinesAdded);
  end;
  CallNotifiers(M.SourceNotifiers, nkModified);
  CallNotifiers(M.Notifiers, nkModified);
end;

procedure TSdOtaModuleManager.PageSaving(Page: TEditorPage);
var
  M: TSdOtaModule;
begin
  M := ModuleOfPage(Page, False);
  if M = nil then Exit;
  CallNotifiers(M.Notifiers, nkBeforeSave);
  CallNotifiers(M.SourceNotifiers, nkBeforeSave);
  M.FormNotifiers.Each(IOTAFormNotifier, FormSavingOne, nil, 'IOTAFormNotifier.FormSaving');
  CallNotifiers(M.FormNotifiers, nkBeforeSave);
end;

procedure TSdOtaModuleManager.PageSaved(Page: TEditorPage);
var
  M: TSdOtaModule;
begin
  M := ModuleOfPage(Page, False);
  if M = nil then Exit;
  M.State.ChangedAt := 0;
  CallNotifiers(M.SourceNotifiers, nkAfterSave);
  CallNotifiers(M.FormNotifiers, nkAfterSave);
  CallNotifiers(M.Notifiers, nkAfterSave);
end;

procedure TSdOtaModuleManager.PageRenamed(Page: TEditorPage; const OldFileName: string);
begin
  Renamed(OldFileName, Page.FileName);
end;

procedure TSdOtaModuleManager.Renamed(const OldFileName, NewFileName: string);
var
  I: Integer;
  M: TSdOtaModule;
  NewName: string;
begin
  { a project's resource object follows its project: made again for the new name when asked for }
  DropResource(OldFileName);
  { one module per file: one the new name has already (the file open as a page of its own) goes }
  if not SameText(OldFileName, NewFileName) then Forget(NewFileName);
  I := FNames.IndexOf(OldFileName);
  if I < 0 then Exit;
  M := TSdOtaModule(FNames.Objects[I]);
  NewName := NewFileName;
  M.FileName := NewName;
  M.EditorsRenamed(OldFileName, NewName);
  FNames[I] := NewName;
  if (M is TSdOtaProject) and (TSdOtaProject(M).FOptionsObj <> nil) then
    TSdOtaProjectOptions(TSdOtaProject(M).FOptionsObj).FFileName := NewName;
  M.Notifiers.Each(IOTAModuleNotifier, ModuleRenamedOne, @NewName, 'IOTAModuleNotifier.ModuleRenamed');
end;

{ a component of a page's form renamed - the designer tells it before the name changes, so it is
  found by either name; the form itself too }
procedure TSdOtaModuleManager.ComponentRenamed(Page: TEditorPage; const OldName, NewName: string);
var
  M: TSdOtaModule;
  C: TRenameCall;
  Root: TComponent;
begin
  M := ModuleOfPage(Page, False);
  if (M = nil) or (M.FormNotifiers.Active = 0) then Exit;
  C.Component := nil;
  if (Page.Designer <> nil) and (Page.Designer.Root <> nil) then
  begin
    Root := Page.Designer.Root;
    if NewName <> '' then C.Component := Pointer(Root.FindComponent(NewName));
    if (C.Component = nil) and (OldName <> '') then C.Component := Pointer(Root.FindComponent(OldName));
    if (C.Component = nil) and (SameText(Root.Name, OldName) or SameText(Root.Name, NewName)) then
      C.Component := Pointer(Root);
  end;
  C.OldName := OldName;
  C.NewName := NewName;
  M.FormNotifiers.Each(IOTAFormNotifier, ComponentRenamedOne, @C, 'IOTAFormNotifier.ComponentRenamed');
end;

{ the module of the page a designer works on }
function TSdOtaModuleManager.ModuleOfDesigner(const D: IDesigner): TSdOtaModule;
var
  I: Integer;
  P: TEditorPage;
  Root: TComponent;
begin
  Result := nil;
  if (D = nil) or (OtaHost = nil) then Exit;
  Root := D.Root;
  if Root = nil then Exit;
  for I := 0 to OtaHost.PageCount - 1 do
  begin
    P := OtaHost.Pages(I);
    if (P.Designer <> nil) and (P.Designer.Root = Root) then
    begin
      Result := ModuleOfPage(P, False);
      Exit;
    end;
  end;
end;

{ a component placed or pasted on a form (Came), or deleted from it: ComponentRenamed with no old
  name, or with no new name - Delphi's form notifiers learn of new and deleted components so }
procedure TSdOtaModuleManager.ComponentCameOrWent(const D: IDesigner; Item: TPersistent; Came: Boolean);
var
  M: TSdOtaModule;
  C: TRenameCall;
begin
  if not (Item is TComponent) or (TComponent(Item).Name = '') then Exit;
  M := ModuleOfDesigner(D);
  if (M = nil) or (M.FormNotifiers.Active = 0) then Exit;
  C.Component := Pointer(Item);
  if Came then C.NewName := TComponent(Item).Name else C.OldName := TComponent(Item).Name;
  M.FormNotifiers.Each(IOTAFormNotifier, ComponentRenamedOne, @C, 'IOTAFormNotifier.ComponentRenamed');
end;

procedure TSdOtaModuleManager.ItemInserted(const D: IDesigner; Item: TPersistent);
begin
  ComponentCameOrWent(D, Item, True);
end;

procedure TSdOtaModuleManager.ItemDeleted(const D: IDesigner; Item: TPersistent);
begin
  ComponentCameOrWent(D, Item, False);
end;

{ the form changed in its designer: the form editor's notifiers and the module's are told
  Modified, as an edit of the text tells the source editor's }
procedure TSdOtaModuleManager.ItemsModified(const D: IDesigner);
var
  M: TSdOtaModule;
begin
  M := ModuleOfDesigner(D);
  if M = nil then Exit;
  CallNotifiers(M.FormNotifiers, nkModified);
  CallNotifiers(M.Notifiers, nkModified);
end;

procedure TSdOtaModuleManager.NeedDesignNotes;
begin
  if (FDesignNotes <> nil) or (DesignHost = nil) then Exit;
  FDesignNotes := TSdOtaDesignNotes.Create;
  DesignHost.AddNotification(FDesignNotes);
end;

procedure TSdOtaModuleManager.PageViewChanged(Page: TEditorPage);
begin
  DesignShown(Page);
end;

{ the forms of the open pages streamed out by a compile }
procedure TSdOtaModuleManager.FormsStreamed;
var
  L: TList;
  Keep: TInterfaceList;
  I: Integer;
  M: TSdOtaModule;
begin
  L := TList.Create;
  Keep := TInterfaceList.Create;
  try
    for I := 0 to FNames.Count - 1 do
    begin
      M := TSdOtaModule(FNames.Objects[I]);
      if (M.FormNotifiers.Active > 0) and M.HasForm then
      begin
        L.Add(M);
        Keep.Add(IOTAModule(M));
      end;
    end;
    for I := 0 to L.Count - 1 do
      TSdOtaModule(L[I]).FormNotifiers.Each(IOTAFormNotifier, FormSavingOne, nil, 'IOTAFormNotifier.FormSaving');
  finally
    Keep.Free;
    L.Free;
  end;
end;

{ the designer of a page became the one the user works in - its page activated, or F12 on the
  active page: IOTAFormNotifier.FormActivated, once until another page or view comes }
procedure TSdOtaModuleManager.DesignShown(Page: TEditorPage);
var
  M: TSdOtaModule;
begin
  if (Page = nil) or not Page.DesignView then
  begin
    FDesignPage := nil;
    Exit;
  end;
  if FDesignPage = Page then Exit;
  FDesignPage := Page;
  M := ModuleOfPage(Page, False);
  if M <> nil then
    M.FormNotifiers.Each(IOTAFormNotifier, FormActivatedOne, nil, 'IOTAFormNotifier.FormActivated');
end;

{ ---------------------------------------------------------------- TSdOtaDesignNotes }

procedure TSdOtaDesignNotes.ItemDeleted(const ADesigner: IDesigner; AItem: TPersistent);
begin
  if OtaModules <> nil then OtaModules.ItemDeleted(ADesigner, AItem);
end;

procedure TSdOtaDesignNotes.ItemInserted(const ADesigner: IDesigner; AItem: TPersistent);
begin
  if OtaModules <> nil then OtaModules.ItemInserted(ADesigner, AItem);
end;

procedure TSdOtaDesignNotes.ItemsModified(const ADesigner: IDesigner);
begin
  if OtaModules <> nil then OtaModules.ItemsModified(ADesigner);
end;

procedure TSdOtaDesignNotes.SelectionChanged(const ADesigner: IDesigner; const ASelection: IDesignerSelections);
begin
end;

procedure TSdOtaDesignNotes.DesignerOpened(const ADesigner: IDesigner; AResurrecting: Boolean);
begin
end;

procedure TSdOtaDesignNotes.DesignerClosed(const ADesigner: IDesigner; AGoingDormant: Boolean);
begin
end;

initialization
  OtaModules := TSdOtaModuleManager.Create;
end.