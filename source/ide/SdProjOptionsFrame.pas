{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdProjOptionsFrame;

{ D6 Studio - Project | Options: Delphi 6's dialog:
  Forms, Application, Compiler, Compiler Messages, Linker,
  Directories/Conditionals, Build Events, Version Info, Packages, and Default. The options live in the .dof
  with Delphi's keys (D6 Studio's own ones in its section); the Forms page and the title and help
  file of the Application page edit the project source; the icon and the version information go
  into the project's .res. The Packages page is also Component | Install Packages (as in Delphi):
  its design packages are loaded and unloaded at once. Without a project the dialog edits the
  default options. A frame, shown by the Options dialog as Project Options (SdOptionsDlg:
  TOptionsDlg.ExecuteProject): its pages without tabs, Default in its footer. }

interface

uses
  SdCompat,
  Windows, SysUtils, Classes, Controls, Forms, StdCtrls, ComCtrls, ExtCtrls,
  CheckLst, Grids, Mask, Buttons, ActnList, Menus, SdProject;

type
  TProjOptionsFrame = class(TFrame)
    PageControl: TPageControl;
    tsForms: TTabSheet;
    fmLabel11: TLabel;
    fmLabel6: TLabel;
    fmLabel12: TLabel;
    AddSelected: TSpeedButton;
    AddAll: TSpeedButton;
    RemoveSelected: TSpeedButton;
    RemoveAll: TSpeedButton;
    AvailableForms: TListBox;
    AutoCreateForms: TListBox;
    cbMainForm: TComboBox;
    tsApplication: TTabSheet;
    apGroupBox13: TGroupBox;
    AppHelpFileLbl: TLabel;
    AppTitleLbl: TLabel;
    AppIconLbl: TLabel;
    IconPanel: TPanel;
    shpIcon: TShape;
    IconImage: TImage;
    LoadIconBtn: TButton;
    bpBrowseHelp: TButton;
    AppHelpFile: TEdit;
    AppTitle: TEdit;
    chkThemes: TCheckBox;
    apGroupBox15: TGroupBox;
    apLabel19: TLabel;
    AppFileExt: TEdit;
    lblPlatform: TLabel;
    cbPlatform: TComboBox;
    lblTargetWindows: TLabel;
    cbTargetWindows: TComboBox;
    lblDpiAwareness: TLabel;
    cbDpiAwareness: TComboBox;
    lblExecLevel: TLabel;
    cbExecLevel: TComboBox;
    tsCompiler: TTabSheet;
    cpGroupBox4: TGroupBox;
    cbDebugInfo: TCheckBox;
    cbLocalSymbols: TCheckBox;
    cbSymbolInfo: TCheckBox;
    cbAssertions: TCheckBox;
    cbDefinitionsOnly: TCheckBox;
    cbDebugDCU: TCheckBox;
    cbReportLeaks: TCheckBox;
    cpGroupBox3: TGroupBox;
    cbVarStrCheck: TCheckBox;
    cbFullBoolEval: TCheckBox;
    cbExtSyntax: TCheckBox;
    cbTypedPointers: TCheckBox;
    cbOpenParameters: TCheckBox;
    cbHugeStrings: TCheckBox;
    cbAssignConst: TCheckBox;
    cpGroupBox2: TGroupBox;
    cbRangeCheck: TCheckBox;
    cbInOutCheck: TCheckBox;
    cbOverflowCheck: TCheckBox;
    cpGroupBox1: TGroupBox;
    cpLabel1: TLabel;
    cbOptimization: TCheckBox;
    cbStackFrames: TCheckBox;
    cbPentiumSafe: TCheckBox;
    cbRecordAlign: TComboBox;
    tsMessages: TTabSheet;
    gbGeneral: TGroupBox;
    cbShowHints: TCheckBox;
    cbShowWarnings: TCheckBox;
    gbWarnings: TGroupBox;
    WarningsList: TCheckListBox;
    tsLinker: TTabSheet;
    lkGroupBox9: TGroupBox;
    lkLabel1: TLabel;
    lkLabel2: TLabel;
    lkLabel13: TLabel;
    ecStackSize: TEdit;
    ecImageBase: TEdit;
    ecMaxStackSize: TEdit;
    lkGroupBox8: TGroupBox;
    cbExtDebug: TCheckBox;
    cbConsoleApp: TCheckBox;
    cbRemoteDebug: TCheckBox;
    chkModernHeader: TCheckBox;
    chkExceptReports: TCheckBox;
    chkEncRoom: TCheckBox;
    lkGroupLinking: TGroupBox;
    cbDynamicRTL: TCheckBox;
    cbDebugLibraries: TCheckBox;
    lkGroupBox7: TGroupBox;
    rbGenerateBPUs: TRadioButton;
    rbGenerateCObjs: TRadioButton;
    rbGenerateCPPObjs: TRadioButton;
    cbIncludeNamespaces: TCheckBox;
    cbExportAllSymbols: TCheckBox;
    lkGroupBox6: TGroupBox;
    rbMapFileOff: TRadioButton;
    rbMapSegOnly: TRadioButton;
    rbMapSegPubs: TRadioButton;
    rbMapDetailed: TRadioButton;
    lkGroupBox14: TGroupBox;
    lkLabel14: TLabel;
    ecExeDescription: TEdit;
    tsDirectories: TTabSheet;
    drGroupBox11: TGroupBox;
    drLabel8: TLabel;
    ddConditionals: TComboBox;
    bConditionals: TButton;
    drGroupBox10: TGroupBox;
    drLabel3: TLabel;
    drLabel4: TLabel;
    drLabel16: TLabel;
    drLabel15: TLabel;
    drLabel1: TLabel;
    drLabel2: TLabel;
    ddOutputDir: TComboBox;
    ddSearchPath: TComboBox;
    ddUnitOutput: TComboBox;
    ddDebugSourcePath: TComboBox;
    ddDPLOutputDir: TComboBox;
    ddDCPOutputDir: TComboBox;
    bDirSearch: TButton;
    bDirDebugSource: TButton;
    bUnitOutputDir: TButton;
    bOutputDir: TButton;
    bDPLOutputDir: TButton;
    bDCPOutputDir: TButton;
    drGroupBox12: TGroupBox;
    drLabel10: TLabel;
    ddUnitAliases: TComboBox;
    bUnitAliases: TButton;
    drLabel17: TLabel;
    ddUnitScopes: TComboBox;
    bUnitScopes: TButton;
    tsVersionInfo: TTabSheet;
    viPanel1: TPanel;
    ModVerGroup: TGroupBox;
    viLabel1: TLabel;
    viLabel2: TLabel;
    viLabel3: TLabel;
    viLabel4: TLabel;
    MVN1: TMaskEdit;
    MVN2: TMaskEdit;
    MVN3: TMaskEdit;
    MVN4: TMaskEdit;
    UD4: TUpDown;
    UD3: TUpDown;
    UD2: TUpDown;
    UD1: TUpDown;
    cbIncBuildNum: TCheckBox;
    ModAttrGroup: TGroupBox;
    DebugBuild: TCheckBox;
    PreRelease: TCheckBox;
    PrivateBuild: TCheckBox;
    SpecialBuild: TCheckBox;
    DLL: TCheckBox;
    ValueGrid: TStringGrid;
    LangGroup: TGroupBox;
    LangIDLbl: TLabel;
    LocaleLabel: TLabel;
    LangID: TComboBox;
    cbIncludeVerInfo: TCheckBox;
    tsPackages: TTabSheet;
    pkGroupBox1: TGroupBox;
    DesignPackageList: TCheckListBox;
    pkPanel1: TPanel;
    shpPackageFile: TShape;
    LabelPackageFile: TLabel;
    AddButton: TButton;
    RemoveButton: TButton;
    ButtonComponents: TButton;
    ButtonShowFolder: TButton;
    EditButton: TButton;
    pkGroupBox2: TGroupBox;
    EditPackages: TEdit;
    ModifyRuntimeButton: TButton;
    RuntimePackages: TCheckBox;
    tsBuildEvents: TTabSheet;
    lblBuildEvents: TLabel;
    beGroupBox1: TGroupBox;
    mmPreBuild: TMemo;
    beGroupBox2: TGroupBox;
    mmPostBuild: TMemo;
    Footer: TPanel;
    chkDefault: TCheckBox;
    Actions: TActionList;
    aToAuto: TAction;
    aToAvail: TAction;
    aAllToAuto: TAction;
    aAllToAvail: TAction;
    aLoadIcon: TAction;
    aBrowseHelp: TAction;
    aDirOutput: TAction;
    aDirUnitOutput: TAction;
    aDirBpl: TAction;
    aDirDcp: TAction;
    aListSearch: TAction;
    aListDebugSource: TAction;
    aListConditionals: TAction;
    aListAliases: TAction;
    aListScopes: TAction;
    aPkgAdd: TAction;
    aPkgRemove: TAction;
    aPkgEdit: TAction;
    aPkgComponents: TAction;
    aPkgFolder: TAction;
    aRuntimeAdd: TAction;
    aKeyAdd: TAction;
    aKeyDelete: TAction;
    aKeyRename: TAction;
    KeyPopup: TPopupMenu;
    miKeyAdd: TMenuItem;
    miKeyRename: TMenuItem;
    miKeyDelete: TMenuItem;
    tsAndroid: TTabSheet;
    tsAndroidAppearance: TTabSheet;
    abGroupTheme: TGroupBox;
    abGroupAppBar: TGroupBox;
    lblAppBar: TLabel;
    lblAppBarTitle: TLabel;
    lblAppBarSubtitle: TLabel;
    lblAppBarElevation: TLabel;
    lblAppBarElevationNote: TLabel;
    lblAppBarBackNote: TLabel;
    cbAppBar: TComboBox;
    clrAppBar: TColorBox;
    cbAppBarTitle: TComboBox;
    clrAppBarTitle: TColorBox;
    edAppBarSubtitle: TEdit;
    edAppBarElevation: TEdit;
    anGroupBox1: TGroupBox;
    lblAndroidPackage: TLabel;
    lblAndroidLabel: TLabel;
    lblAndroidVersionCode: TLabel;
    lblAndroidVersionName: TLabel;
    lblAndroidMinSdk: TLabel;
    lblAndroidTargetSdk: TLabel;
    edAndroidPackage: TEdit;
    edAndroidLabel: TEdit;
    edAndroidVersionCode: TEdit;
    edAndroidVersionName: TEdit;
    edAndroidMinSdk: TEdit;
    edAndroidTargetSdk: TEdit;
    chkAndroidDebuggable: TCheckBox;
    anGroupBox2: TGroupBox;
    mmAndroidPermissions: TMemo;
    anGroupBox3: TGroupBox;
    lblAndroidKeystore: TLabel;
    lblAndroidKeystoreNote: TLabel;
    edAndroidKeystore: TEdit;
    chkAndroidBundle: TCheckBox;
    lblAndroidTheme: TLabel;
    cbAndroidTheme: TComboBox;
    lblAndroidControls: TLabel;
    cbAndroidControls: TComboBox;
    bpBrowseKeystore: TButton;
    aBrowseKeystore: TAction;
    procedure FormsMoveExecute(Sender: TObject);
    procedure FormsMoveUpdate(Sender: TObject);
    procedure aLoadIconExecute(Sender: TObject);
    procedure aBrowseHelpExecute(Sender: TObject);
    procedure aBrowseKeystoreExecute(Sender: TObject);
    procedure BrowseDirExecute(Sender: TObject);
    procedure EditListExecute(Sender: TObject);
    procedure aPkgAddExecute(Sender: TObject);
    procedure aPkgRemoveExecute(Sender: TObject);
    procedure aPkgEditExecute(Sender: TObject);
    procedure aPkgComponentsExecute(Sender: TObject);
    procedure aPkgFolderExecute(Sender: TObject);
    procedure PkgSelectedUpdate(Sender: TObject);
    procedure aRuntimeAddExecute(Sender: TObject);
    procedure RuntimeUpdate(Sender: TObject);
    procedure aKeyAddExecute(Sender: TObject);
    procedure aKeyDeleteExecute(Sender: TObject);
    procedure aKeyRenameExecute(Sender: TObject);
    procedure KeyDeleteUpdate(Sender: TObject);
    procedure ValueGridDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure cbPlatformChange(Sender: TObject);
    procedure cbAppBarChange(Sender: TObject);
    procedure FormListDblClick(Sender: TObject);
    procedure MainFormChange(Sender: TObject);
    procedure PackageClick(Sender: TObject);
    procedure PackageClickCheck(Sender: TObject);
    procedure PackageDblClick(Sender: TObject);
    procedure IncludeVerInfoClick(Sender: TObject);
    procedure SymbolInfoClick(Sender: TObject);
    procedure VersionChange(Sender: TObject);
  private
    FProject: TSdProject;
    FIcon: TMemoryStream;             // a new icon (Load Icon), the project's on OK (TSdProject.IconChanged)
    FUpdating: Boolean;
    FTitle: string;
    FVersionNums: string;             // the version numbers FileVersion last followed
    function VersionNums: string;
    function KeyNameFree(const Name: string; Row: Integer): Boolean;
    procedure FillLists;
    procedure SyncMain;
    procedure MoveForm(Src, Dst: TListBox; All: Boolean);
    procedure FillPackages(Select: TObject);
    procedure LayoutDirectories;
    procedure SaveAndroid(P: TSdProject);
    function ProjectBase: string;
    function DirCombo(Sender: TObject): TComboBox;
    procedure LoadValues(const DprSource: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the options of Project (nil: none) with DprSource, the project source, once, when the dialog
      opens - its pages: 0 Forms, 1 Application, 2 Compiler, 3 Compiler Messages, 4 Linker,
      5 Directories/Conditionals, 6 Build Events, 7 Version Info, 8 Packages, 9 Android; after OK the values
      into the project and DprSource }
    procedure LoadOptions(Project: TSdProject; const DprSource: string);
    procedure SaveOptions(var DprSource: string);
    { Sheet is one of Project's pages: the default options (Project.IsDefaults, Project | Options without a
      project) have Application, Compiler, Compiler Messages, Linker, Directories/Conditionals and Packages, not
      the pages that hold only a program's own (Forms, Build Events, Version Info); Application's title, help file
      and icon, which are the project source's and the .res's, are greyed there, and so are the Android General page's
      package name and label: the Android pages are the new Android programs' defaults }
    function PageShown(Sheet: TTabSheet; Project: TSdProject): Boolean;
    { the dialog's caption: Project Options for <program> (with ' - <name> configuration' when the project
      has build configurations of its own), Default Project Options }
    property Title: string read FTitle;
  end;

var
  { Packages | Edit: the package source to open after the dialog ('' = none) }
  PackageToEdit: string;

implementation

uses
  {$WARN UNIT_PLATFORM OFF} FileCtrl, {$WARN UNIT_PLATFORM ON}
  Graphics, SdUI, SdFormSrc, SdCppSrc, SdSettings, SdDiag, SdFileNames, SdDesignHost, SdDelphiDir, SdDialogs, SdEnvOptions,
  SdFormDesigner, SdBuildConfigs, SdBuildRun, SdDroidBuild;

{$R *.dfm}

const
  { the switches of the Compiler page: check box, letter of the .dof [Compiler] section }
  SwitchBoxes: array[0..15] of array[0..1] of string = (
    ('cbOptimization', 'O'), ('cbStackFrames', 'W'), ('cbPentiumSafe', 'U'), ('cbRangeCheck', 'R'),
    ('cbInOutCheck', 'I'), ('cbOverflowCheck', 'Q'), ('cbVarStrCheck', 'V'), ('cbFullBoolEval', 'B'),
    ('cbExtSyntax', 'X'), ('cbTypedPointers', 'T'), ('cbOpenParameters', 'P'), ('cbHugeStrings', 'H'),
    ('cbAssignConst', 'J'), ('cbDebugInfo', 'D'), ('cbLocalSymbols', 'L'), ('cbAssertions', 'C'));
  { the other check boxes that are an option each (checked: not 0); the D6 Studio section's in the
    order they are first written into a .dof }
  CheckBoxes: array[0..17] of TOptionCheck = (
    (Name: 'cbDebugDCU'; Section: ThemeSection; Key: 'DebugDCUs'; Default: 0),
    (Name: 'cbReportLeaks'; Section: ThemeSection; Key: ReportLeaksKey; Default: 1),
    (Name: 'cbShowHints'; Section: 'Compiler'; Key: 'ShowHints'; Default: 1),
    (Name: 'cbShowWarnings'; Section: 'Compiler'; Key: 'ShowWarnings'; Default: 1),
    (Name: 'cbIncludeNamespaces'; Section: ThemeSection; Key: 'ObjNamespaces'; Default: 0),
    (Name: 'cbExportAllSymbols'; Section: ThemeSection; Key: 'ObjExportAll'; Default: 0),
    (Name: 'cbExtDebug'; Section: 'Linker'; Key: 'DebugInfo'; Default: 0),
    (Name: 'cbRemoteDebug'; Section: 'Linker'; Key: 'RemoteSymbols'; Default: 0),
    (Name: 'cbIncludeVerInfo'; Section: 'Version Info'; Key: 'IncludeVerInfo'; Default: 0),
    (Name: 'cbIncBuildNum'; Section: 'Version Info'; Key: 'AutoIncBuild'; Default: 0),
    (Name: 'DebugBuild'; Section: 'Version Info'; Key: 'Debug'; Default: 0),
    (Name: 'PreRelease'; Section: 'Version Info'; Key: 'PreRelease'; Default: 0),
    (Name: 'SpecialBuild'; Section: 'Version Info'; Key: 'Special'; Default: 0),
    (Name: 'PrivateBuild'; Section: 'Version Info'; Key: 'Private'; Default: 0),
    (Name: 'DLL'; Section: 'Version Info'; Key: 'DLL'; Default: 0),
    (Name: 'RuntimePackages'; Section: 'Directories'; Key: 'UsePackages'; Default: 0),
    (Name: 'chkExceptReports'; Section: ThemeSection; Key: ExceptReportsKey; Default: 0),
    (Name: 'chkEncRoom'; Section: ThemeSection; Key: EncRoomKey; Default: 1));
  { the folders and lists of Directories/Conditionals: combo box, .dof section and key, history list }
  DirCombos: array[0..7] of TOptionCombo = (
    ('ddOutputDir', 'Directories', 'OutputDir', 'hlOutputDirectorry'),
    ('ddUnitOutput', 'Directories', 'UnitOutputDir', 'hlUnitOutputDirectory'),
    ('ddSearchPath', 'Directories', 'SearchPath', 'hlSearchPath'),
    ('ddDebugSourcePath', 'Directories', 'DebugSourceDirs', 'hlDebugSourcePath'),
    ('ddDPLOutputDir', 'Directories', 'PackageDLLOutputDir', 'hlBPLOutput'),
    ('ddDCPOutputDir', 'Directories', 'PackageDCPOutputDir', 'hlDCPOutput'),
    ('ddConditionals', 'Directories', 'Conditionals', 'hlConditionals'),
    ('ddUnitAliases', 'Compiler', 'UnitAliases', 'hlUnitAliases'));
  { the history list of Unit scope names (a D6 Studio option: not in DirCombos, its default follows the environment's) }
  ScopesHistory = 'hlUnitScopes';
  { the keys of the version information that Delphi puts there }
  DefaultVersionKeys: array[0..9] of string = ('CompanyName', 'FileDescription', 'FileVersion',
    'InternalName', 'LegalCopyright', 'LegalTrademarks', 'OriginalFilename', 'ProductName',
    'ProductVersion', 'Comments');

{ ---------------------------------------------------------------- setup }

{ laid out for the UI font only: LoadOptions fills it when the dialog opens }
constructor TProjOptionsFrame.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  UIPrepareFrame(Self);
  FIcon := TMemoryStream.Create;
  { the version keys' grid flat: its frame one line (its title cells have no raised edges, as
    the .dfm leaves the fixed lines out) }
  UIFlatBorder(ValueGrid);
  PathBox(ddOutputDir, True);
  PathBox(ddUnitOutput, True);
  PathBox(ddDPLOutputDir, True);
  PathBox(ddDCPOutputDir, True);
  PathBox(AppHelpFile, False);
end;

destructor TProjOptionsFrame.Destroy;
begin
  FIcon.Free;
  inherited Destroy;
end;

{ what Delphi fills in when its pages are created }
procedure TProjOptionsFrame.FillLists;
var
  I: Integer;
begin
  for I := Low(CompilerWarnings) to High(CompilerWarnings) do WarningsList.Items.Add(CompilerWarnings[I].Text);
  { the languages of Windows, as in Delphi's Locale ID list }
  for I := 0 to Languages.Count - 1 do LangID.Items.AddObject(Languages.Name[I], TObject(Languages.LocaleID[I]));
  ValueGrid.Cells[0, 0] := 'Key';
  ValueGrid.Cells[1, 0] := 'Value';
end;

{ ---------------------------------------------------------------- Forms }

procedure TProjOptionsFrame.SyncMain;
begin
  cbMainForm.Items.Assign(AutoCreateForms.Items);
  if AutoCreateForms.Items.Count > 0 then cbMainForm.ItemIndex := 0 else cbMainForm.ItemIndex := -1;
end;

{ a form of List chosen (Delphi's lists are multi-select: ItemIndex is only the caret there) }
function AnySelected(List: TListBox): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to List.Items.Count - 1 do
    if List.Selected[I] then
    begin
      Result := True;
      Exit;
    end;
end;

{ the chosen forms, or all, to the other list - chosen there }
procedure TProjOptionsFrame.MoveForm(Src, Dst: TListBox; All: Boolean);
var
  I: Integer;
begin
  Src.Items.BeginUpdate;
  Dst.Items.BeginUpdate;
  try
    Dst.ClearSelection;
    for I := 0 to Src.Items.Count - 1 do
      if All or Src.Selected[I] then Dst.Selected[Dst.Items.Add(Src.Items[I])] := True;
    for I := Src.Items.Count - 1 downto 0 do
      if All or Src.Selected[I] then Src.Items.Delete(I);
  finally
    Dst.Items.EndUpdate;
    Src.Items.EndUpdate;
  end;
  SyncMain;
end;

procedure TProjOptionsFrame.FormsMoveExecute(Sender: TObject);
begin
  if Sender = aToAvail then MoveForm(AutoCreateForms, AvailableForms, False)
  else if Sender = aAllToAvail then MoveForm(AutoCreateForms, AvailableForms, True)
  else if Sender = aToAuto then MoveForm(AvailableForms, AutoCreateForms, False)
  else if Sender = aAllToAuto then MoveForm(AvailableForms, AutoCreateForms, True);
end;

{ a list gives away its chosen forms, or all it has }
procedure TProjOptionsFrame.FormsMoveUpdate(Sender: TObject);
begin
  if Sender = aToAvail then TAction(Sender).Enabled := AnySelected(AutoCreateForms)
  else if Sender = aAllToAvail then TAction(Sender).Enabled := AutoCreateForms.Items.Count > 0
  else if Sender = aToAuto then TAction(Sender).Enabled := AnySelected(AvailableForms)
  else TAction(Sender).Enabled := AvailableForms.Items.Count > 0;
end;

{ a double click moves the form to the other list: the arrow button's action }
procedure TProjOptionsFrame.FormListDblClick(Sender: TObject);
begin
  if Sender = AutoCreateForms then aToAvail.Execute else aToAuto.Execute;
end;

{ the main form is the first form the program creates }
procedure TProjOptionsFrame.MainFormChange(Sender: TObject);
var
  I: Integer;
begin
  I := cbMainForm.ItemIndex;
  if I > 0 then
  begin
    AutoCreateForms.Items.Move(I, 0);
    SyncMain;
  end;
end;

{ ---------------------------------------------------------------- Application }

procedure TProjOptionsFrame.aLoadIconExecute(Sender: TObject);
var
  F: string;
begin
  F := '';
  if not BrowseFile('Application Icon', 'Icons (*.ico)|*.ico', F) then Exit;
  FIcon.Clear;
  FIcon.LoadFromFile(UsablePath(F));
  FIcon.Position := 0;
  IconImage.Picture.Icon.LoadFromStream(FIcon);
end;

{ the project's folder: where the dialog starts, a help file below it relative to it }
procedure TProjOptionsFrame.aBrowseHelpExecute(Sender: TObject);
begin
  BrowseFile(AppHelpFile, 'Application Help File', 'Help files (*.hlp;*.chm)|*.hlp;*.chm|All files (*.*)|*.*',
    bfOpenAny, '', '', ProjectBase);
end;

{ an Android release keystore, relative to the project's folder when it lies below it }
procedure TProjOptionsFrame.aBrowseKeystoreExecute(Sender: TObject);
begin
  BrowseFile(edAndroidKeystore, 'Android Keystore', 'PKCS #12 keystores (*.p12;*.pfx;*.keystore;*.jks)|' +
    '*.p12;*.pfx;*.keystore;*.jks|All files (*.*)|*.*', bfOpenAny, '', '', ProjectBase);
end;

{ a colour box only with its 'This colour:'; the title's colour and the shadow only with an app bar }
procedure TProjOptionsFrame.cbAppBarChange(Sender: TObject);
var
  Bar: Boolean;
begin
  Bar := cbAppBar.ItemIndex <> 3;
  clrAppBar.Enabled := cbAppBar.Enabled and (cbAppBar.ItemIndex = 2);
  cbAppBarTitle.Enabled := cbAppBar.Enabled and Bar;
  lblAppBarTitle.Enabled := cbAppBarTitle.Enabled;
  clrAppBarTitle.Enabled := cbAppBarTitle.Enabled and (cbAppBarTitle.ItemIndex = 1);
  edAppBarSubtitle.Enabled := cbAppBar.Enabled and Bar;
  lblAppBarSubtitle.Enabled := edAppBarSubtitle.Enabled;
  edAppBarElevation.Enabled := cbAppBar.Enabled and Bar;
  lblAppBarElevation.Enabled := edAppBarElevation.Enabled;
  lblAppBarElevationNote.Enabled := edAppBarElevation.Enabled;
end;

{ the folder relative names of the project's options start from ('' for the default options) }
function TProjOptionsFrame.PageShown(Sheet: TTabSheet; Project: TSdProject): Boolean;
begin
  Result := (Project = nil) or not Project.IsDefaults or
    ((Sheet <> tsForms) and (Sheet <> tsBuildEvents) and (Sheet <> tsVersionInfo));
end;

function TProjOptionsFrame.ProjectBase: string;
begin
  if (FProject <> nil) and not FProject.IsDefaults then Result := FProject.Dir else Result := '';
end;

{ Target Windows is a Win32 program's: greyed for Win64 (a Win64 program is Unicode already); the extension, the
  manifest's options and the execution level are a Windows program's: greyed for Android. A library or a package
  runs in its host's process, whose manifest decides the DPI awareness and the execution level. The Android pages
  stay enabled for every platform: a project's Android options can be set before it is switched to Android }
procedure TProjOptionsFrame.cbPlatformChange(Sender: TObject);
var
  Why: string;
  Windows: Boolean;
begin
  cbTargetWindows.Enabled := cbPlatform.ItemIndex = Ord(spWin32);
  Windows := cbPlatform.ItemIndex <> Ord(spAndroid);
  UIEnableChildren(tsAndroid, True);
  UIEnableChildren(tsAndroidAppearance, True);
  cbAppBarChange(nil);
  { the default options name no program }
  if (FProject <> nil) and FProject.IsDefaults then
  begin
    edAndroidPackage.Enabled := False;
    lblAndroidPackage.Enabled := False;
    edAndroidLabel.Enabled := False;
    lblAndroidLabel.Enabled := False;
  end;
  AppFileExt.Enabled := Windows;
  chkThemes.Enabled := Windows;
  cbDpiAwareness.Enabled := Windows and ((FProject = nil) or not FProject.IsLibrary and not FProject.IsPackage);
  lblDpiAwareness.Enabled := cbDpiAwareness.Enabled;
  cbExecLevel.Enabled := cbDpiAwareness.Enabled;
  lblExecLevel.Enabled := cbDpiAwareness.Enabled;
  if (cbPlatform.ItemIndex = Ord(spWin64)) and (Dcc64Exe = '') and not FUpdating then
  begin
    Why := RadStudioMissing;
    Why[1] := UpCase(Why[1]);
    MessageBox(GetParentForm(Self).Handle, PChar(Why + '. A Win64 build cannot be compiled.'), PChar(FTitle),
      MB_OK or MB_ICONINFORMATION);
  end;
end;

{ ---------------------------------------------------------------- Directories/Conditionals }

function TProjOptionsFrame.DirCombo(Sender: TObject): TComboBox;
begin
  if Sender = aDirOutput then Result := ddOutputDir
  else if Sender = aDirUnitOutput then Result := ddUnitOutput
  else if Sender = aDirBpl then Result := ddDPLOutputDir
  else if Sender = aDirDcp then Result := ddDCPOutputDir
  else if Sender = aListSearch then Result := ddSearchPath
  else if Sender = aListDebugSource then Result := ddDebugSourcePath
  else if Sender = aListConditionals then Result := ddConditionals
  else if Sender = aListScopes then Result := ddUnitScopes
  else Result := ddUnitAliases;
end;

procedure TProjOptionsFrame.BrowseDirExecute(Sender: TObject);
begin
  BrowseFolder(DirCombo(Sender), 'Directory', ProjectBase);
end;

procedure TProjOptionsFrame.EditListExecute(Sender: TObject);
var
  Title: string;
begin
  if Sender = aListConditionals then Title := 'Conditional defines'
  else if Sender = aListAliases then Title := 'Unit aliases'
  else if Sender = aListScopes then Title := 'Unit scope names'
  else Title := 'Directories';
  EditPathListText(DirCombo(Sender), Title, (Sender = aListSearch) or (Sender = aListDebugSource), ProjectBase);
end;

{ a package: Delphi's package variant of the page - the BPL output folder takes the place of
  the output folder (a package makes no program) }
procedure TProjOptionsFrame.LayoutDirectories;
var
  DY: Integer;
begin
  if (FProject = nil) or not FProject.IsPackage then Exit;
  DY := ddDCPOutputDir.Top - ddDPLOutputDir.Top;
  ddDCPOutputDir.Top := ddDPLOutputDir.Top;
  bDCPOutputDir.Top := bDPLOutputDir.Top;
  drLabel2.Top := drLabel1.Top;
  ddDPLOutputDir.Top := ddOutputDir.Top;
  bDPLOutputDir.Top := bOutputDir.Top;
  drLabel1.Top := drLabel3.Top;
  { the BPL row is now the first: first in the tab order too (the others move down by one) }
  ddDPLOutputDir.TabOrder := 0;
  bDPLOutputDir.TabOrder := 1;
  ddOutputDir.Visible := False;
  bOutputDir.Visible := False;
  drLabel3.Visible := False;
  drGroupBox10.Height := drGroupBox10.Height - DY;
  drGroupBox11.Top := drGroupBox11.Top - DY;
  drGroupBox12.Top := drGroupBox12.Top - DY;
end;

{ ---------------------------------------------------------------- Compiler }

{ Definitions only is a kind of reference info ($Y): without it there is none to limit }
procedure TProjOptionsFrame.SymbolInfoClick(Sender: TObject);
begin
  cbDefinitionsOnly.Enabled := cbSymbolInfo.Checked;
end;

{ ---------------------------------------------------------------- Version Info }

procedure TProjOptionsFrame.IncludeVerInfoClick(Sender: TObject);
begin
  { everything of the page but the check box itself }
  UIEnableChildren(tsVersionInfo, cbIncludeVerInfo.Checked, cbIncludeVerInfo);
end;

function TProjOptionsFrame.VersionNums: string;
begin
  Result := Format('%d.%d.%d.%d', [StrToIntDef(Trim(MVN1.Text), 0), StrToIntDef(Trim(MVN2.Text), 0),
    StrToIntDef(Trim(MVN3.Text), 0), StrToIntDef(Trim(MVN4.Text), 0)]);
end;

{ the FileVersion key follows the version numbers, as in Delphi - when they change: the up-down
  controls set their edits' text again when their windows are made, and a FileVersion that differs
  from the numbers (an expert's) stays until the numbers are edited }
procedure TProjOptionsFrame.VersionChange(Sender: TObject);
var
  R: Integer;
  S: string;
begin
  if FUpdating then Exit;
  S := VersionNums;
  if S = FVersionNums then Exit;
  FVersionNums := S;
  for R := 1 to ValueGrid.RowCount - 1 do
    if SameText(ValueGrid.Cells[0, R], 'FileVersion') then
      ValueGrid.Cells[1, R] := S;
end;

{ Rename and Delete: Delete leaves one key (the grid keeps a row below its title) }
procedure TProjOptionsFrame.KeyDeleteUpdate(Sender: TObject);
begin
  TAction(Sender).Enabled := cbIncludeVerInfo.Checked and (ValueGrid.Row >= 1) and
    ((Sender = aKeyRename) or (ValueGrid.RowCount > 2));
end;

{ a version information's key no other row (than Row; 0 none) has }
function TProjOptionsFrame.KeyNameFree(const Name: string; Row: Integer): Boolean;
var
  L: TStringList;
  R: Integer;
begin
  L := TStringList.Create;
  try
    for R := 1 to ValueGrid.RowCount - 1 do L.Add(ValueGrid.Cells[0, R]);
    Result := PageNameFree(TForm(GetParentForm(Self)), L, Name, Row - 1, 'key');
  finally
    L.Free;
  end;
end;

procedure TProjOptionsFrame.aKeyAddExecute(Sender: TObject);
var
  S: string;
begin
  S := '';
  if not InputDialog(Self, 'Add Key', 'Key name:', S) or (Trim(S) = '') or not KeyNameFree(Trim(S), 0) then Exit;
  ValueGrid.RowCount := ValueGrid.RowCount + 1;
  ValueGrid.Cells[0, ValueGrid.RowCount - 1] := Trim(S);
  ValueGrid.Cells[1, ValueGrid.RowCount - 1] := '';
  ValueGrid.Row := ValueGrid.RowCount - 1;
end;

procedure TProjOptionsFrame.aKeyRenameExecute(Sender: TObject);
var
  S: string;
begin
  S := ValueGrid.Cells[0, ValueGrid.Row];
  if InputDialog(Self, 'Rename Key', 'Key name:', S) and (Trim(S) <> '') and KeyNameFree(Trim(S), ValueGrid.Row) then
    ValueGrid.Cells[0, ValueGrid.Row] := Trim(S);
end;

procedure TProjOptionsFrame.aKeyDeleteExecute(Sender: TObject);
var
  R, C: Integer;
begin
  for R := ValueGrid.Row to ValueGrid.RowCount - 2 do
    for C := 0 to 1 do ValueGrid.Cells[C, R] := ValueGrid.Cells[C, R + 1];
  ValueGrid.RowCount := ValueGrid.RowCount - 1;
end;

{ the column separators grey, in the title row too, and a grey line under the title row: the
  grid draws its lines in silver (and none around the title cells, whose fixed lines are left
  out), before its cells - the line right of each cell is drawn again over it, down through the
  row line below, and under a title cell the line below it }
procedure TProjOptionsFrame.ValueGridDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect;
  State: TGridDrawState);
var
  DC: HDC;
  W: Integer;
begin
  DC := ValueGrid.Canvas.Handle;
  W := ValueGrid.GridLineWidth;
  UIVLine(DC, Rect.Right, Rect.Top, Rect.Bottom + W, clBtnShadow);
  if ARow < ValueGrid.FixedRows then UIHLine(DC, Rect.Left, Rect.Right + W, Rect.Bottom, clBtnShadow);
end;

{ ---------------------------------------------------------------- Packages }

{ the name of a package without the version suffix of its .bpl (vcl70.bpl -> vcl, dclusr70.bpl
  -> dclusr): the run-time package's name, the name of its source }
function PackageBaseName(const BplFile: string): string;
begin
  Result := ChangeFileExt(ExtractFileName(BplFile), '');
  if (Length(Result) > 2) and (Result[Length(Result)] in ['0'..'9']) and (Result[Length(Result) - 1] in ['0'..'9']) then
    SetLength(Result, Length(Result) - 2);
end;

function PackageCaption(E: TPackageEntry): string;
begin
  Result := E.Description;
  if Result = '' then Result := ExtractFileName(E.FileName);
  if E.Enabled and not E.Loaded and (E.Error <> '') then Result := Result + '  (' + E.Error + ')';
end;

{ the list is filled again in place: its scroll position is kept, so a refill after a check box,
  Add or Remove does not move it; the chosen package is scrolled into view only when it is not }
procedure TProjOptionsFrame.FillPackages(Select: TObject);
var
  I, N, Top: Integer;
  E: TPackageEntry;
begin
  Top := DesignPackageList.TopIndex;
  DesignPackageList.Items.BeginUpdate;
  try
    DesignPackageList.Items.Clear;
    for I := 0 to DesignHost.PackageCount - 1 do
    begin
      E := DesignHost.Packages[I];
      if E.BuiltIn then Continue;
      N := DesignPackageList.Items.AddObject(PackageCaption(E), E);
      DesignPackageList.Checked[N] := E.Enabled;
    end;
    if Top >= DesignPackageList.Items.Count then Top := DesignPackageList.Items.Count - 1;
    if Top > 0 then DesignPackageList.TopIndex := Top;
    N := DesignPackageList.Items.IndexOfObject(Select);
    if (N < 0) and (DesignPackageList.Items.Count > 0) then N := 0;
    DesignPackageList.ItemIndex := N;
  finally
    DesignPackageList.Items.EndUpdate;
  end;
  PackageClick(nil);
end;

{ the package chosen in the design packages' list; nil when none is }
function SelectedPackage(List: TCheckListBox): TPackageEntry;
begin
  if List.ItemIndex >= 0 then Result := TPackageEntry(List.Items.Objects[List.ItemIndex])
  else Result := nil;
end;

procedure TProjOptionsFrame.PackageClick(Sender: TObject);
var
  E: TPackageEntry;
begin
  LabelPackageFile.Canvas.Font := LabelPackageFile.Font;       // measured as it is shown
  E := SelectedPackage(DesignPackageList);
  if E <> nil then
    LabelPackageFile.Caption := MinimizeName(E.FileName, LabelPackageFile.Canvas, LabelPackageFile.Width)
  else
    LabelPackageFile.Caption := '';
end;

{ the check box loads or unloads the package at once; the list keeps it either way }
procedure TProjOptionsFrame.PackageClickCheck(Sender: TObject);
var
  E: TPackageEntry;
  Err: string;
begin
  E := SelectedPackage(DesignPackageList);
  if E = nil then Exit;
  Screen.Cursor := crHourGlass;
  try
    { no Error: the user cancelled closing the forms that use it }
    if not DesignHost.EnablePackage(E, DesignPackageList.Checked[DesignPackageList.ItemIndex], Err) and
      (Err <> '') then
    begin
      Screen.Cursor := crDefault;
      MessageBox(GetParentForm(Self).Handle, PChar(Err), PChar(FTitle), MB_OK or MB_ICONERROR);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  DesignHost.SavePackageList;
  FillPackages(E);
end;

{ a double click edits the package: Edit's action }
procedure TProjOptionsFrame.PackageDblClick(Sender: TObject);
begin
  aPkgEdit.Execute;
end;

{ Enabled is assigned once: a value set and taken back at every update repaints the buttons each
  time the application goes idle (every mouse move) }
procedure TProjOptionsFrame.PkgSelectedUpdate(Sender: TObject);
var
  E: TPackageEntry;
begin
  E := SelectedPackage(DesignPackageList);
  TAction(Sender).Enabled := (E <> nil) and ((Sender <> aPkgComponents) or E.Loaded);
end;

procedure TProjOptionsFrame.aPkgFolderExecute(Sender: TObject);
var
  E: TPackageEntry;
begin
  E := SelectedPackage(DesignPackageList);
  if E <> nil then ShowInExplorer(ExpandDelphiMacros(E.FileName));
end;

procedure TProjOptionsFrame.aPkgAddExecute(Sender: TObject);
var
  F, Err: string;
  E: TPackageEntry;
begin
  F := '';
  if not BrowseFile('Add Design Package', 'Design packages (*.bpl)|*.bpl|All files (*.*)|*.*', F, bfOpen, '',
    Settings.ReadString('Design Packages', 'LastDir', DelphiRoot + 'Projects\Bpl')) then Exit;
  Settings.WriteString('Design Packages', 'LastDir', ExtractFilePath(F));
  Screen.Cursor := crHourGlass;
  try
    E := DesignHost.InstallPackage(ExpandFileName(F), Err);
  finally
    Screen.Cursor := crDefault;
  end;
  DesignHost.SavePackageList;
  FillPackages(E);
  if (E = nil) or (Err <> '') then
    MessageBox(GetParentForm(Self).Handle, PChar(Format('%s cannot be installed.'#13#10#13#10'%s', [ExtractFileName(F), Err])),
      PChar(FTitle), MB_OK or MB_ICONERROR)
  else
    MessageBox(GetParentForm(Self).Handle, PChar(DesignHost.InstallReport(E)), PChar(FTitle), MB_OK or MB_ICONINFORMATION);
end;

procedure TProjOptionsFrame.aPkgRemoveExecute(Sender: TObject);
var
  E: TPackageEntry;
  Err: string;
begin
  E := SelectedPackage(DesignPackageList);
  if E = nil then Exit;
  if MessageBox(GetParentForm(Self).Handle, PChar(Format('Remove %s?', [PackageCaption(E)])), PChar(FTitle),
    MB_YESNO or MB_ICONQUESTION) <> IDYES then Exit;
  Screen.Cursor := crHourGlass;
  try
    if not DesignHost.RemovePackage(E, Err) then
    begin
      Screen.Cursor := crDefault;
      if Err <> '' then
        MessageBox(GetParentForm(Self).Handle, PChar(Err), PChar(FTitle), MB_OK or MB_ICONERROR);
      FillPackages(E);
      Exit;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  DesignHost.SavePackageList;
  FillPackages(nil);
end;

{ Edit: the package's source, when it can be found (next to the .bpl, in the folders of the
  library path, in Delphi's Lib), is opened as the project after the dialog, as in Delphi }
procedure TProjOptionsFrame.aPkgEditExecute(Sender: TObject);
var
  E: TPackageEntry;
  Base, D, Found: string;
  L: TStringList;
  I: Integer;
begin
  E := SelectedPackage(DesignPackageList);
  if E = nil then Exit;
  Base := PackageBaseName(E.FileName);
  Found := '';
  L := TStringList.Create;
  try
    AddPathList(L, ExtractFilePath(E.FileName) + ';' + EnvOptions.LibraryPath + ';' + DelphiRoot + 'Lib');
    for I := 0 to L.Count - 1 do
    begin
      D := IncludeTrailingPathDelimiter(L[I]) + Base + '.dpk';
      if FileExists(D) then
      begin
        Found := D;
        Break;
      end;
    end;
  finally
    L.Free;
  end;
  if Found = '' then
  begin
    MessageBox(GetParentForm(Self).Handle, PChar(Format('The source of %s (%s.dpk) was not found.', [ExtractFileName(E.FileName), Base])),
      PChar(FTitle), MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  PackageToEdit := Found;
  GetParentForm(Self).ModalResult := mrCancel;
end;

procedure TProjOptionsFrame.aPkgComponentsExecute(Sender: TObject);
var
  E: TPackageEntry;
  L: TStringList;
  I: Integer;
begin
  E := SelectedPackage(DesignPackageList);
  if E = nil then Exit;
  L := TStringList.Create;
  try
    DesignHost.GetPackageComponents(E, L);
    if L.Count = 0 then
    begin
      MessageBox(GetParentForm(Self).Handle, 'This package registers no components.', PChar(FTitle), MB_OK or MB_ICONINFORMATION);
      Exit;
    end;
    for I := 0 to L.Count - 1 do L[I] := L.Names[I] + '   (' + ValueFromIndex(L, I) + ')';
    ComponentListDialog(Self, PackageCaption(E) + ' Components', L, '');
  finally
    L.Free;
  end;
end;

procedure TProjOptionsFrame.RuntimeUpdate(Sender: TObject);
begin
  aRuntimeAdd.Enabled := RuntimePackages.Checked;
  EditPackages.Enabled := RuntimePackages.Checked;
end;

{ Add...: run-time packages by their .dcp (or .bpl) }
procedure TProjOptionsFrame.aRuntimeAddExecute(Sender: TObject);
var
  Files: TStringList;
  I: Integer;
  S, N: string;
begin
  Files := TStringList.Create;
  try
    if not BrowseFiles('Add Runtime Package', 'Packages (*.dcp;*.bpl)|*.dcp;*.bpl', Files, DelphiRoot + 'Lib') then Exit;
    S := Trim(EditPackages.Text);
    for I := 0 to Files.Count - 1 do
    begin
      if SameText(ExtractFileExt(Files[I]), '.bpl') then N := PackageBaseName(Files[I])
      else N := ChangeFileExt(ExtractFileName(Files[I]), '');
      if Pos(';' + LowerCase(N) + ';', ';' + LowerCase(S) + ';') > 0 then Continue;
      if S <> '' then S := S + ';';
      S := S + N;
    end;
    EditPackages.Text := S;
  finally
    Files.Free;
  end;
end;

{ ---------------------------------------------------------------- load and save }

procedure TProjOptionsFrame.LoadOptions(Project: TSdProject; const DprSource: string);
begin
  FProject := Project;
  PathListBox(ddSearchPath, ProjectBase);
  PathListBox(ddDebugSourcePath, ProjectBase);
  FillLists;
  LoadValues(DprSource);
end;

{ a part of the version into its edit and up-down: an up-down holds 0 ... 32767 (a SmallInt) and
  writes its position into its edit when it gets its window - a larger part (a build number up to
  65535) keeps its edit to itself }
procedure VersionPart(UD: TUpDown; E: TMaskEdit; V: Integer);
begin
  E.Text := IntToStr(V);
  if (V >= UD.Min) and (V <= UD.Max) then UD.Position := V else UD.Associate := nil;
end;

{ the text of a C++Builder unit's header: Unit1.h, or Unit1.hpp for a unit that has only that }
function CppUnitHeaderText(const FileName: string): string;
var
  H: string;
begin
  H := ChangeFileExt(FileName, '.h');
  if not FileExistsU(H) then H := ChangeFileExt(FileName, '.hpp');
  if FileExistsU(H) then Result := ReadFileU(H) else Result := '';
end;

{ the class a C++Builder header declares and its base: "class TForm1 : public TForm" gives TForm1, TForm }
function CppClassAndBase(const Header: string; out Cls, Base: string): Boolean;
var
  A, K: Integer;
  S: string;
begin
  Result := False;
  Cls := '';
  Base := '';
  A := Pos('class ', Header);
  while A > 0 do
  begin
    S := Copy(Header, A + 6, MaxInt);
    K := 1;
    while (K <= Length(S)) and (S[K] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(K);
    Cls := Copy(S, 1, K - 1);
    S := TrimLeft(Copy(S, K, MaxInt));
    if (Length(S) > 0) and (S[1] = ':') then
    begin
      K := Pos('public', S);
      if (K > 0) and (K <= 12) then
      begin
        S := TrimLeft(Copy(S, K + 6, MaxInt));
        K := 1;
        while (K <= Length(S)) and (S[K] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(K);
        Base := Copy(S, 1, K - 1);
        Result := Base <> '';
        Exit;
      end;
    end;
    A := A + 6;
    K := Pos('class ', Copy(Header, A, MaxInt));
    if K = 0 then Exit;
    A := A + K - 1;
  end;
end;

{ the class of a C++Builder project derives from TFrame: a frame, which a program cannot create at
  start (its header says "class TFrame2 : public TFrame", or names a frame of the project as the base) }
function CppClassIsFrame(P: TSdProject; const ClassName: string; Depth: Integer): Boolean;
var
  I: Integer;
  Cls, Base: string;
  Found: Boolean;
begin
  Result := False;
  if (P = nil) or (ClassName = '') or (Depth > 8) then Exit;
  Base := '';
  Found := False;
  for I := 0 to P.UnitCount - 1 do
    if CppClassAndBase(CppUnitHeaderText(P.Units[I].FileName), Cls, Base) and SameText(Cls, ClassName) then
    begin
      Found := True;
      Break;
    end;
  if not Found then Exit;
  if SameText(Base, 'TFrame') then Result := True
  else Result := CppClassIsFrame(P, Base, Depth + 1);
end;

{ P's form FormName is a frame }
function UnitIsCppFrame(P: TSdProject; const FormName: string): Boolean;
var
  I: Integer;
  Cls, Base: string;
begin
  Result := False;
  if P = nil then Exit;
  for I := 0 to P.UnitCount - 1 do
    if SameText(P.Units[I].FormName, FormName) then
    begin
      if CppClassAndBase(CppUnitHeaderText(P.Units[I].FileName), Cls, Base) then
        Result := CppClassIsFrame(P, Cls, 0);
      Exit;
    end;
end;

procedure TProjOptionsFrame.LoadValues(const DprSource: string);
var
  P: TSdProject;
  OldClasses, OldVars, Keys: TStringList;
  I, K, V: Integer;
  HasSource: Boolean;
  Android: TDroidBuildOptions;
begin
  P := FProject;
  chkExceptReports.Enabled := not P.IsCpp;
  { Edit and Continue is the Delphi compiler's: a C++Builder project has none }
  chkEncRoom.Visible := not P.IsCpp;
  chkEncRoom.Enabled := not P.IsCpp;
  FUpdating := True;
  OldClasses := TStringList.Create;
  OldVars := TStringList.Create;
  Keys := TStringList.Create;
  try
    { a C++Builder project's source is its main .cpp, which the Forms and Application pages edit }
    HasSource := not P.IsDefaults;
    { a C++Builder project is not the default options even though its .bpr is no Pascal source }
    if not P.IsDefaults then FTitle := 'Project Options for ' + ExtractFileName(P.ExeName)
    else FTitle := 'Default Project Options';
    { the default options are what Default makes of a project's: checked and greyed, as Delphi 6 shows them }
    chkDefault.Checked := not HasSource;
    chkDefault.Enabled := HasSource;
    { the Compiler, Compiler Messages, Linker, Directories/Conditionals and Build Events pages are the
      active build configuration's }
    if HasBuildConfigs(P) then FTitle := FTitle + ' - ' + ActiveBuildConfig(P) + ' configuration';
    { Forms }
    if HasSource then
    begin
      if P.IsCpp then CppGetCreateForms(DprSource, OldClasses, OldVars)
      else DprGetCreateForms(DprSource, OldClasses, OldVars);
      AutoCreateForms.Items.Assign(OldVars);
      for I := 0 to P.UnitCount - 1 do
        if (P.Units[I].FormName <> '') and (OldVars.IndexOf(P.Units[I].FormName) < 0) and
          (Pos(LowerCase('{' + P.Units[I].FormName + ': tframe}'), LowerCase(DprSource)) = 0) and
          { a C++Builder frame is a form in the .bpr too, but the program cannot create one at start }
          not (P.IsCpp and UnitIsCppFrame(P, P.Units[I].FormName)) then
          AvailableForms.Items.Add(P.Units[I].FormName);
    end;
    if AutoCreateForms.Items.Count > 0 then AutoCreateForms.Selected[0] := True;     // multi-select lists
    if AvailableForms.Items.Count > 0 then AvailableForms.Selected[0] := True;
    SyncMain;
    { Application }
    if HasSource then
    begin
      if P.IsCpp then
      begin
        AppTitle.Text := CppGetAppProp(DprSource, 'Title');
        AppHelpFile.Text := CppGetAppProp(DprSource, 'HelpFile');
      end
      else
      begin
        AppTitle.Text := DprGetAppProp(DprSource, 'Title');
        AppHelpFile.Text := DprGetAppProp(DprSource, 'HelpFile');
      end;
      if P.ReadIcon(FIcon) then
      begin
        IconImage.Picture.Icon.LoadFromStream(FIcon);
        FIcon.Clear;                    // only a new icon is written back
      end;
    end;
    { the title, help file and icon are the project source's and the .res's: none in the default options }
    AppTitle.Enabled := HasSource;
    AppTitleLbl.Enabled := HasSource;
    AppHelpFile.Enabled := HasSource;
    AppHelpFileLbl.Enabled := HasSource;
    AppIconLbl.Enabled := HasSource;
    aLoadIcon.Enabled := HasSource;
    aBrowseHelp.Enabled := HasSource;
    AppFileExt.Text := P.OptStr(ThemeSection, 'TargetExt', '');
    cbPlatform.ItemIndex := Ord(P.Platform);
    chkThemes.Checked := P.OptInt(ThemeSection, ThemeKey, 1) <> 0;
    cbTargetWindows.ItemIndex := Ord(P.TargetWindows);
    cbDpiAwareness.ItemIndex := Ord(P.DpiAwareness);
    cbExecLevel.ItemIndex := Ord(P.ExecutionLevel);
    cbPlatformChange(nil);
    chkModernHeader.Checked := P.OptInt(ThemeSection, ModernHeaderKey, 1) <> 0;
    { Compiler }
    for I := Low(SwitchBoxes) to High(SwitchBoxes) do
      TCheckBox(FindComponent(SwitchBoxes[I][0])).Checked :=
        P.OptInt('Compiler', SwitchBoxes[I][1], CompilerSwitchDefault(SwitchBoxes[I][1][1])) <> 0;
    V := P.OptInt('Compiler', 'Y', CompilerSwitchDefault('Y'));     // 0 off, 1 definitions only, 2 full
    cbSymbolInfo.Checked := V <> 0;
    cbDefinitionsOnly.Checked := V = 1;
    SymbolInfoClick(nil);
    { the check boxes of every page that are an option each }
    LoadCheckTable(Self, P, CheckBoxes);
    cbRecordAlign.ItemIndex := cbRecordAlign.Items.IndexOf(IntToStr(P.OptInt('Compiler', 'A', CompilerSwitchDefault('A'))));
    { Compiler Messages }
    for I := Low(CompilerWarnings) to High(CompilerWarnings) do
      WarningsList.Checked[I] := P.OptInt('Compiler', CompilerWarnings[I].Key, Ord(WarningOnByDefault(CompilerWarnings[I]))) <> 0;
    { Linker }
    case P.OptInt('Linker', 'MapFile', 0) of
      1: rbMapSegOnly.Checked := True;
      2: rbMapSegPubs.Checked := True;
      3: rbMapDetailed.Checked := True;
    else
      rbMapFileOff.Checked := True;
    end;
    case P.OptInt('Linker', 'OutputObjs', 0) of
      1: rbGenerateCObjs.Checked := True;
      2: rbGenerateCPPObjs.Checked := True;
    else
      rbGenerateBPUs.Checked := True;
    end;
    cbConsoleApp.Checked := P.OptInt('Linker', 'ConsoleApp', 1) = 0;
    { Linking: C++Builder's Use dynamic RTL and Use debug libraries (a Delphi project
      has these in its .dof; the group takes the room, Description under it) }
    lkGroupLinking.Visible := P.IsCpp;
    lkGroupLinking.Enabled := P.IsCpp;
    { the frame may have been scaled for the UI font: Description follows the group
      in the scaled coordinates, not by a .dfm's number }
    if P.IsCpp then
      lkGroupBox14.Top := lkGroupLinking.Top + lkGroupLinking.Height + 8;
    cbDynamicRTL.Checked := P.OptInt('Linker', 'UseDynamicRTL', 1) <> 0;
    cbDebugLibraries.Checked := P.OptInt('Linker', 'UseDebugLibraries', 0) <> 0;
    ecStackSize.Text := IntToStr(P.OptInt('Linker', 'MinStackSize', 16384));
    ecMaxStackSize.Text := IntToStr(P.OptInt('Linker', 'MaxStackSize', 1048576));
    ecImageBase.Text := '$' + IntToHex(P.OptInt('Linker', 'ImageBase', $400000), 8);
    ecExeDescription.Text := P.OptStr('Linker', 'ExeDescription', '');
    { Directories/Conditionals }
    LoadComboTable(Self, P, DirCombos);
    LoadHistory(P.Dof, ScopesHistory, ddUnitScopes.Items);
    ShowBoxValue(ddUnitScopes, P.OptStr(ThemeSection, UnitScopesKey, ''), EnvOptions.Win64Option(woScopes));
    LayoutDirectories;
    { Version Info }
    VersionPart(UD1, MVN1, P.OptInt('Version Info', 'MajorVer', 1));
    VersionPart(UD2, MVN2, P.OptInt('Version Info', 'MinorVer', 0));
    VersionPart(UD3, MVN3, P.OptInt('Version Info', 'Release', 0));
    VersionPart(UD4, MVN4, P.OptInt('Version Info', 'Build', 0));
    FVersionNums := VersionNums;
    K := LangID.Items.IndexOfObject(TObject(P.OptInt('Version Info', 'Locale', 1033)));
    LangID.ItemIndex := K;
    if P.Dof <> nil then P.Dof.ReadSectionValues('Version Info Keys', Keys);
    if Keys.Count = 0 then
      for I := Low(DefaultVersionKeys) to High(DefaultVersionKeys) do
      begin
        if DefaultVersionKeys[I] = 'FileVersion' then Keys.Add('FileVersion=' + VersionString(P))
        else if DefaultVersionKeys[I] = 'ProductVersion' then Keys.Add('ProductVersion=1.0.0.0')
        else Keys.Add(DefaultVersionKeys[I] + '=');
      end;
    ValueGrid.RowCount := Keys.Count + 1;
    for I := 0 to Keys.Count - 1 do
    begin
      ValueGrid.Cells[0, I + 1] := Keys.Names[I];
      ValueGrid.Cells[1, I + 1] := ValueFromIndex(Keys, I);
    end;
    IncludeVerInfoClick(nil);
    { Packages }
    FillPackages(nil);
    EditPackages.Text := P.OptStr('Directories', 'Packages', 'vcl;rtl');
    { Build Events: a project's own - the default options have none }
    mmPreBuild.Lines.Text := P.BuildEvents(bePreBuild);
    mmPostBuild.Lines.Text := P.BuildEvents(bePostBuild);
    UIEnableChildren(tsBuildEvents, HasSource);
    { Android: the project's own, for every platform (a non-Android project keeps them only when changed: SaveAndroid) }
    ReadAndroidOptions(P, Android);
    if P.IsDefaults then
    begin
      edAndroidPackage.Text := '';
      edAndroidLabel.Text := '';
    end
    else
    begin
      edAndroidPackage.Text := Android.Package;
      edAndroidLabel.Text := Android.AppLabel;
    end;
    edAndroidVersionCode.Text := IntToStr(Android.VersionCode);
    edAndroidVersionName.Text := Android.VersionName;
    edAndroidMinSdk.Text := IntToStr(Android.MinSdk);
    edAndroidTargetSdk.Text := IntToStr(Android.TargetSdk);
    chkAndroidDebuggable.Checked := Android.Debuggable;
    mmAndroidPermissions.Lines.Text := Android.Permissions;
    edAndroidKeystore.Text := Android.Keystore;
    chkAndroidBundle.Checked := Android.Bundle;
    cbAndroidTheme.ItemIndex := Android.Theme;
    cbAndroidControls.ItemIndex := Android.Controls;
    cbAppBar.ItemIndex := Android.AppBar;
    if Android.AppBar = 2 then clrAppBar.Selected := TColor(Android.AppBarColor) else clrAppBar.Selected := clNavy;
    cbAppBarTitle.ItemIndex := Ord(Android.AppBarTitleColor <> clDefault);
    if Android.AppBarTitleColor <> clDefault then clrAppBarTitle.Selected := TColor(Android.AppBarTitleColor)
    else clrAppBarTitle.Selected := clWhite;
    edAppBarSubtitle.Text := Android.AppBarSubtitle;
    if Android.AppBarElevation >= 0 then edAppBarElevation.Text := IntToStr(Android.AppBarElevation)
    else edAppBarElevation.Text := '';
    cbAppBarChange(nil);
  finally
    Keys.Free;
    OldClasses.Free;
    OldVars.Free;
    FUpdating := False;
  end;
end;

{ the class of P's form FormName as its .dfm declares it; 'T' + the name when the .dfm cannot tell }
function FormClassOf(P: TSdProject; const FormName: string): string;
var
  I: Integer;
  N, C: string;
begin
  Result := 'T' + FormName;
  for I := 0 to P.UnitCount - 1 do
    if SameText(P.Units[I].FormName, FormName) then
    begin
      if ReadFormClass(P.Units[I].FormFileName, N, C) and (C <> '') then Result := C;
      Exit;
    end;
end;

{ the .dof's Android section as text: what the options there are }
function AndroidSectionText(P: TSdProject): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    P.Dof.ReadSectionValues(AndroidSection, L);
    Result := L.Text;
  finally
    L.Free;
  end;
end;

{ the Android pages into the options: an Android project's, the default options' (for the Android programs to come),
  and another platform's only when the pages differ from what they showed - a Windows program's .dof gets no Android
  section of the values it was shown }
procedure TProjOptionsFrame.SaveAndroid(P: TSdProject);
var
  Android: TDroidBuildOptions;
  Saved: TStringList;
  Shown: string;
begin
  if P.Dof = nil then Exit;
  ReadAndroidOptions(P, Android);
  Saved := nil;
  try
    if (P.Platform <> spAndroid) and not P.IsDefaults then
    begin
      { the whole .dof kept, so that putting it back leaves its sections in their order }
      Saved := TStringList.Create;
      P.Dof.GetStrings(Saved);
      WriteAndroidOptions(P, Android);
      Shown := AndroidSectionText(P);
    end;
    Android.Package := Trim(edAndroidPackage.Text);
    Android.AppLabel := Trim(edAndroidLabel.Text);
    Android.VersionCode := StrToIntDef(Trim(edAndroidVersionCode.Text), Android.VersionCode);
    Android.VersionName := Trim(edAndroidVersionName.Text);
    Android.MinSdk := StrToIntDef(Trim(edAndroidMinSdk.Text), Android.MinSdk);
    Android.TargetSdk := StrToIntDef(Trim(edAndroidTargetSdk.Text), Android.TargetSdk);
    Android.Debuggable := chkAndroidDebuggable.Checked;
    Android.Permissions := mmAndroidPermissions.Lines.Text;
    Android.Keystore := Trim(edAndroidKeystore.Text);
    Android.Bundle := chkAndroidBundle.Checked;
    if cbAndroidTheme.ItemIndex >= 0 then Android.Theme := cbAndroidTheme.ItemIndex;
    if cbAndroidControls.ItemIndex >= 0 then Android.Controls := cbAndroidControls.ItemIndex;
    if cbAppBar.ItemIndex >= 0 then Android.AppBar := cbAppBar.ItemIndex;
    { the colour box holds a colour of its own (navy) unless the bar is 'This colour:' }
    if cbAppBar.ItemIndex = 2 then Android.AppBarColor := ColorToRGB(clrAppBar.Selected);
    if cbAppBarTitle.ItemIndex = 1 then Android.AppBarTitleColor := ColorToRGB(clrAppBarTitle.Selected)
    else Android.AppBarTitleColor := clDefault;
    Android.AppBarSubtitle := Trim(edAppBarSubtitle.Text);
    Android.AppBarElevation := StrToIntDef(Trim(edAppBarElevation.Text), -1);
    WriteAndroidOptions(P, Android);
    if (Saved <> nil) and (AndroidSectionText(P) = Shown) then P.Dof.SetStrings(Saved);
  finally
    Saved.Free;
  end;
end;

procedure TProjOptionsFrame.SaveOptions(var DprSource: string);
var
  P: TSdProject;
  OldClasses, OldVars: TStringList;
  NewClasses, NewVars: TStringList;
  I, K, Map, Objs: Integer;
  Src, Cls, S, Old: string;
begin
  P := FProject;
  Old := P.OptionsText;
  { Compiler }
  for I := Low(SwitchBoxes) to High(SwitchBoxes) do
    P.SetOptInt('Compiler', SwitchBoxes[I][1], Ord(TCheckBox(FindComponent(SwitchBoxes[I][0])).Checked));
  if not cbSymbolInfo.Checked then P.SetOptInt('Compiler', 'Y', 0)
  else if cbDefinitionsOnly.Checked then P.SetOptInt('Compiler', 'Y', 1)
  else P.SetOptInt('Compiler', 'Y', 2);
  SaveCheckTable(Self, P, CheckBoxes);
  if cbRecordAlign.ItemIndex >= 0 then P.SetOptInt('Compiler', 'A', StrToInt(cbRecordAlign.Items[cbRecordAlign.ItemIndex]));
  { Compiler Messages }
  for I := Low(CompilerWarnings) to High(CompilerWarnings) do
    P.SetOptInt('Compiler', CompilerWarnings[I].Key, Ord(WarningsList.Checked[I]));
  { Linker }
  if rbMapSegOnly.Checked then Map := 1 else if rbMapSegPubs.Checked then Map := 2
  else if rbMapDetailed.Checked then Map := 3 else Map := 0;
  P.SetOptInt('Linker', 'MapFile', Map);
  if rbGenerateCObjs.Checked then Objs := 1 else if rbGenerateCPPObjs.Checked then Objs := 2 else Objs := 0;
  P.SetOptInt('Linker', 'OutputObjs', Objs);
  P.SetOptInt('Linker', 'ConsoleApp', Ord(not cbConsoleApp.Checked));
  if P.IsCpp then
  begin
    P.SetOptInt('Linker', 'UseDynamicRTL', Ord(cbDynamicRTL.Checked));
    P.SetOptInt('Linker', 'UseDebugLibraries', Ord(cbDebugLibraries.Checked));
  end;
  P.SetOptInt('Linker', 'MinStackSize', StrToIntDef(Trim(ecStackSize.Text), 16384));
  P.SetOptInt('Linker', 'MaxStackSize', StrToIntDef(Trim(ecMaxStackSize.Text), 1048576));
  P.SetOptInt('Linker', 'ImageBase', StrToIntDef(Trim(ecImageBase.Text), $400000));
  P.SetOptStr('Linker', 'ExeDescription', Trim(ecExeDescription.Text));
  { Application (D6 Studio's own: themes, target extension, platform, Target Windows) and Linker's
    Modern program header }
  P.SetOptStr(ThemeSection, 'TargetExt', Trim(AppFileExt.Text));
  P.SetPlatform(TSdPlatform(cbPlatform.ItemIndex));
  SaveAndroid(P);
  P.SetOptInt(ThemeSection, ThemeKey, Ord(chkThemes.Checked));
  P.SetTargetWindows(TSdTargetWindows(cbTargetWindows.ItemIndex));
  if cbDpiAwareness.Enabled then
  begin
    P.SetDpiAwareness(TSdDpiAwareness(cbDpiAwareness.ItemIndex));
    P.SetExecutionLevel(TSdExecutionLevel(cbExecLevel.ItemIndex));
  end;
  P.SetOptInt(ThemeSection, ModernHeaderKey, Ord(chkModernHeader.Checked));
  { Directories/Conditionals }
  SaveComboTable(Self, P, DirCombos);
  S := BoxValue(ddUnitScopes, EnvOptions.Win64Option(woScopes));
  if S <> '' then P.SetOptStr(ThemeSection, UnitScopesKey, S)
  else if P.Dof <> nil then P.Dof.DeleteKey(ThemeSection, UnitScopesKey);
  AddHistory(P.Dof, ScopesHistory, S);
  { Version Info }
  P.SetOptInt('Version Info', 'MajorVer', StrToIntDef(Trim(MVN1.Text), 1));
  P.SetOptInt('Version Info', 'MinorVer', StrToIntDef(Trim(MVN2.Text), 0));
  P.SetOptInt('Version Info', 'Release', StrToIntDef(Trim(MVN3.Text), 0));
  P.SetOptInt('Version Info', 'Build', StrToIntDef(Trim(MVN4.Text), 0));
  if LangID.ItemIndex >= 0 then
  begin
    K := Integer(LangID.Items.Objects[LangID.ItemIndex]);
    P.SetOptInt('Version Info', 'Locale', K);
    { the code page of the language's ANSI texts }
    P.SetOptInt('Version Info', 'CodePage', StrToIntDef(GetLocaleStr(K, LOCALE_IDEFAULTANSICODEPAGE, '1252'), 1252));
  end;
  if P.Dof <> nil then
  begin
    P.Dof.EraseSection('Version Info Keys');
    for I := 1 to ValueGrid.RowCount - 1 do
      if Trim(ValueGrid.Cells[0, I]) <> '' then P.Dof.WriteString('Version Info Keys', Trim(ValueGrid.Cells[0, I]), ValueGrid.Cells[1, I]);
  end;
  { Packages (the design packages took effect at once) }
  P.SetOptStr('Directories', 'Packages', Trim(EditPackages.Text));
  { Build Events }
  if not P.IsDefaults then
  begin
    P.SetBuildEvents(bePreBuild, mmPreBuild.Lines.Text);
    P.SetBuildEvents(bePostBuild, mmPostBuild.Lines.Text);
  end;
  { the project modified, written when it is saved; the default options are written at once }
  if P.IsDefaults or (P.OptionsText <> Old) then P.OptionsChanged;
  if chkDefault.Checked and not P.IsDefaults then P.SaveAsDefaults;
  if P.IsDefaults then Exit;
  { the icon (Load Icon): the .res takes it with the options }
  if FIcon.Size > 0 then
  begin
    P.IconChanged(FIcon);
    P.OptionsChanged;
  end;
  { the project source: the forms it creates, the title and help file of the application - a
    C++Builder project's in its main source (the .bpr's MAINSOURCE), a Delphi one's in the .dpr }
  if P.IsCpp then
  begin
    Src := DprSource;
    OldClasses := TStringList.Create;
    OldVars := TStringList.Create;
    NewClasses := TStringList.Create;
    NewVars := TStringList.Create;
    try
      CppGetCreateForms(Src, OldClasses, OldVars);
      if AutoCreateForms.Items.Text <> OldVars.Text then
      begin
        for I := 0 to AutoCreateForms.Items.Count - 1 do
        begin
          K := OldVars.IndexOf(AutoCreateForms.Items[I]);
          if K >= 0 then Cls := OldClasses[K] else Cls := FormClassOf(P, AutoCreateForms.Items[I]);
          NewClasses.Add(Cls);
          NewVars.Add(AutoCreateForms.Items[I]);
        end;
        Src := CppSetCreateForms(Src, NewClasses, NewVars);
      end;
    finally
      OldClasses.Free;
      OldVars.Free;
      NewClasses.Free;
      NewVars.Free;
    end;
    if CppGetAppProp(Src, 'Title') <> AppTitle.Text then
      Src := CppSetAppProp(Src, 'Title', AppTitle.Text);
    if CppGetAppProp(Src, 'HelpFile') <> AppHelpFile.Text then
      Src := CppSetAppProp(Src, 'HelpFile', AppHelpFile.Text);
    DprSource := Src;
    Exit;
  end;
  Src := DprSource;
  OldClasses := TStringList.Create;
  OldVars := TStringList.Create;
  try
    DprGetCreateForms(Src, OldClasses, OldVars);
    if AutoCreateForms.Items.Text <> OldVars.Text then
    begin
      for I := 0 to OldVars.Count - 1 do DprRemoveCreateForm(Src, OldVars[I]);
      for I := 0 to AutoCreateForms.Items.Count - 1 do
      begin
        K := OldVars.IndexOf(AutoCreateForms.Items[I]);
        if K >= 0 then Cls := OldClasses[K] else Cls := FormClassOf(P, AutoCreateForms.Items[I]);
        DprAddCreateForm(Src, Cls, AutoCreateForms.Items[I]);
      end;
    end;
  finally
    OldClasses.Free;
    OldVars.Free;
  end;
  if DprGetAppProp(Src, 'Title') <> AppTitle.Text then DprSetAppProp(Src, 'Title', AppTitle.Text);
  if DprGetAppProp(Src, 'HelpFile') <> AppHelpFile.Text then DprSetAppProp(Src, 'HelpFile', AppHelpFile.Text);
  DprSource := Src;
end;

end.