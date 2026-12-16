{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdDesignHost;

{ D6 Studio - host for the Delphi design-time packages.

  Loads designide-based packages (dcl*.bpl) into the process, captures their component
  registrations (palette pages), keeps the list of IDesignNotification sinks, and provides the
  24 x 24 palette bitmaps stored in the packages. }

interface

uses SdTarget,
  SdCompat,
  Windows, SysUtils, Classes, Graphics, Controls, Forms, ActnList, DB,
  TypInfo, DesignIntf, DesignEditors, VCLEditors, ToolsAPI, ExptIntf, PicEdit, SdDesignEnv;

type
  { which projects' components a palette item is for: any project's (plAny), a C++Builder project's
    only (plCpp), or a Delphi project's only (plDelphi) - the sample controls, whose two sets differ:
    C++Builder's TCCalendar, TCColorGrid ... (C++ units) against Delphi's TCalendar, TColorGrid ...
    (Pascal units) }
  TPaletteLanguage = (plAny, plCpp, plDelphi);

  TPaletteItem = class
  public
    ComponentClass: TComponentClass;
    Lang: TPaletteLanguage;            // plAny: both; else the project language it is offered for
    Page: string;                      // the page it is on
    RegPage: string;                   // the page it was registered on
    Module: HMODULE;
    Hidden: Boolean;                   // taken off the palette (Environment Options | Palette)
    { a component template (Component | Create Component Template): its name, its components
      as .dfm text, its own icon (owned; nil: ComponentClass's) }
    Caption: string;
    Template: string;
    Bitmap: TBitmap;
    { Delphi 6's Frames tool: no component of a package - placing it inserts a frame of the
      project ("Select frame to insert"). ComponentClass is TFrame, Caption 'Frames', Bitmap
      Delphi 6's image of it (else the icon iiFrameTool) }
    IsFrames: Boolean;
    destructor Destroy; override;
    { its name in the palette's layout (Environment Options | Palette): the class name, 'Frames'
      for the Frames tool }
    function LayoutName: string;
    { its class can go onto the forms D6 Studio designs, VCL forms: the class group of its class
      (ClassGroupOf) is the VCL's or none's - not CLX's, whose components Delphi 6's palette shows
      for CLX forms only. Asked each time: a package's GroupDescendentsWith may move a class into
      another group after it registered }
    function InFormGroup: Boolean;
    { offered on the palette (the Components view, the Open Tools API's palette, the component
      list): not taken off it, InFormGroup, and for the project language it is for (a sample
      component: C++Builder's in a C++Builder project, Delphi's in a Delphi one), and among the
      classes of SetPaletteOnly while it limits them }
    function Offered: Boolean;
  end;

  TPalettePage = class
  public
    Name: string;
    Items: TList;                      // of TPaletteItem
    constructor Create(const AName: string);
    destructor Destroy; override;
    function AnyOffered: Boolean;      // an item of the page is Offered
  end;

  TPackageEntry = class
  public
    FileName: string;
    Description: string;
    Module: HMODULE;
    Loaded: Boolean;
    Enabled: Boolean;                  // the user wants it loaded (the check box of the list)
    BuiltIn: Boolean;                  // part of the designer itself: not in the package list
    Group: Integer;                    // editor group of everything it registered
    Error: string;
    Deferred: Boolean;                 // an IDE expert waiting for the main window (LoadDeferredPackages)
    { the components it registered as TDesignHost.PackageComponents last listed them, for the
      host's palette version and the module they were listed for }
    Components: TStringList;
    ComponentsVersion: Integer;
    ComponentsModule: HMODULE;
    destructor Destroy; override;
  end;

  THostLogEvent = procedure(const Text: string) of object;
  { a design-time window (a form of a package that registered as a design notification) is
    being constructed (Appearing) or destroyed }
  TDesignWindowEvent = procedure(Form: TCustomForm; Appearing: Boolean) of object;
  { False: the user kept something that uses E (a cancelled question) }
  TPackageFormsEvent = function(E: TPackageEntry): Boolean of object;

  TDesignHost = class
  private
    FPages: TList;
    FTemplates: TList;               // the component templates' items (not in FItems)
    FItems: TStringList;
    FPaletteVersion: Integer;          // raised whenever FItems or an item's page or module changes
    FPackages: TList;
    FRemovedPackages: TStringList;     // files taken out of the list since it was saved (SavePackageList)
    FBitmaps: TStringList;
    FNotifications: TInterfaceList;
    FCurModule: HMODULE;
    FCurLang: TPaletteLanguage;        // the project language of the package registering now
    FDefaultBitmap: TBitmap;
    FInitialized: Boolean;
    FOnLog: THostLogEvent;
    FOnLoading: THostLogEvent;
    FOnPaletteChanged: TNotifyEvent;
    FOnDesignWindow: TDesignWindowEvent;
    FOnSyncDesignWindows: TNotifyEvent;
    FOnPackageUnloading: TNotifyEvent;
    FOnPackageUnloaded: TNotifyEvent;
    FOnClosePackageForms: TPackageFormsEvent;
    FDesigners: TInterfaceList;        // the open form designers
    FIdeReady: Boolean;                // the IDE's main window is there: experts load at once
    FCustomModules: TList;             // TCustomModuleEntry: RegisterCustomModule's classes
    FPaletteBatch: Integer;            // BeginPaletteUpdate's depth
    FPaletteDirty: Boolean;            // the palette changed during the batch: OnPaletteChanged again at its end
    FItemsGone: Boolean;               // OnPaletteChanged for items freed: no listener may wait (PaletteUpdating)
    function LoadEntry(E: TPackageEntry): Boolean;
    function UnloadEntry(E: TPackageEntry; var Error: string): Boolean;
    function CloseFormsOf(E: TPackageEntry): Boolean;
    procedure SeedPackages(Names: TStrings);
    { a Delphi 6 installed beside this build: its sample components into the palette, once }
    procedure EnsureDelphiSamples;
    function GetPage(Index: Integer): TPalettePage;
    function GetPackage(Index: Integer): TPackageEntry;
    function FindPage(const AName: string): TPalettePage;
    function NeedPage(const AName: string): TPalettePage;
    procedure RemovePaletteItem(Item: TPaletteItem);
    function HiddenOn(const PageName: string): string;
    function AddEntry(const FileName, Description: string; Enabled: Boolean): TPackageEntry;
    procedure AddFramesItem;
    function ClassOfModule(C: TClass; M: HMODULE): Boolean;
    procedure ForgetMissingBitmaps;
    procedure ForgetBitmap(const AClassName: string);   // the class's bitmap, read again when asked
    procedure Log(const S: string);
    { a package that does not load or register: into error.log - E with its stack when the error is
      an exception -, and to OnLog as "Context: Text" }
    procedure LogError(const Context, Text: string; E: Exception);
    procedure FreeGroupOf(E: TPackageEntry; const Base: string);
    procedure CallRegister(Module: HMODULE; const PackageName: string);
    procedure ReadPaletteSettings(Cfg: TStrings);
    procedure WritePaletteSettings(const Text: string);
    procedure PaletteChanged(ItemsGone: Boolean = False);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Initialize;
    procedure LoadInstalledPackages;
    { the IDE experts among the installed packages (they use BorlandIDEServices: an expert makes
      its menus while it registers) - once the main window is there; from then on every package
      loads at once }
    procedure LoadDeferredPackages;
    { packages loaded between the two: OnPaletteChanged after each, as always (whoever keeps pages lets go of
      them), and once more at the end; a listener that keeps items, no pages, skips while PaletteUpdating - not
      when items were freed (a package unloaded, the templates made again) }
    procedure BeginPaletteUpdate;
    procedure EndPaletteUpdate;
    function PaletteUpdating: Boolean;
    { the active project is a C++Builder one (RAD Studio's own) or a Delphi one: the palette offers
      the project language's sample components (SetProjectKind; the IDE tells it when the active
      project changes). A Delphi project's samples come from a Delphi 6 installed beside this build
      (LoadInstalledPackages' dclsmp), C++Builder's from its own dclbcbsmp }
    procedure SetProjectKind(Cpp: Boolean);
    { the package list of D6 Studio (Component | Install Packages) }
    function FindPackage(const FileName: string): TPackageEntry;
    function InstallPackage(const FileName: string; var Error: string): TPackageEntry;
    function RemovePackage(E: TPackageEntry; var Error: string): Boolean;
    function EnablePackage(E: TPackageEntry; Enable: Boolean; var Error: string): Boolean;
    { the IDE ends: the loaded packages whose module is in Modules (the experts') taken out, the last
      loaded first - their finalization runs, as when Delphi unloads its packages at exit; what
      loads at the next start is not changed, and nothing is told (palette, the Open Tools API's
      package notifications) }
    procedure UnloadAtExit(Modules: TList);
    function PackageInUse(E: TPackageEntry): string;
    { what of the package D's form holds ('' nothing): a component of one of its classes, or the
      form is a custom module it registered }
    function DesignerUses(const D: IDesigner; E: TPackageEntry): string;
    { the components a loaded package registered: "TClass=Page", the objects their classes }
    procedure GetPackageComponents(E: TPackageEntry; List: TStrings);
    { the same list, the package's own: made again only after the palette changed, so that asking
      for one component after another costs no scan of the palette each time (the Open Tools API's
      GetComponentCount / GetComponentName, which experts call for every installed component);
      valid until the palette changes next }
    function PackageComponents(E: TPackageEntry): TStrings;
    { Environment Options | Palette, kept as Delphi keeps it: "<page>=TClass;TClass;..." per page
      in palette order (the Frames tool as Frames: TPaletteItem.LayoutName), "<page>.Hidden=..."
      for components taken off it ([Palette] of the
      settings). PaletteLayout is the current arrangement in that form; SetPaletteLayout stores
      and applies one, '' returns to the registered pages. }
    function PaletteLayout: string;
    procedure SetPaletteLayout(const Text: string);
    procedure ArrangePalette;
    procedure ArrangeFrom(Cfg: TStrings);
    function DefaultPaletteLayout: string;      // the registered arrangement, nothing changed
    function ItemPackageName(Item: TPaletteItem): string;
    { what Delphi says after installing: the package and the components it registered }
    function InstallReport(E: TPackageEntry): string;
    procedure SavePackageList;
    procedure SyncDesignWindows;       // call when a component or property editor has returned
    procedure AddComponents(const Page: string; const Classes: array of TComponentClass);
    procedure AddNoIcon(const Classes: array of TComponentClass);
    function PageCount: Integer;
    function PackageCount: Integer;
    function FindItem(const AClassName: string): TPaletteItem;
    function FindComponentClass(const AClassName: string): TComponentClass;
    function ComponentBitmap(AClass: TClass): TBitmap;        // 24 x 24, owned by the host
    { a palette item's icon: its own (a component template's, the Frames tool's), else its class's }
    function ItemBitmap(Item: TPaletteItem): TBitmap;
    { the component templates on the palette (the Components view): all of them taken off, one
      put on (Cls: its first component's class; Icon: its bitmap, a .bmp file's bytes, '' none),
      then TemplatesChanged: the palette arranged again, the views told }
    procedure ClearTemplates;
    procedure AddTemplate(const AName, APage: string; Cls: TComponentClass; const Text, Icon: string);
    procedure TemplatesChanged;
    { design notifications }
    procedure AddNotification(const N: IDesignNotification);
    procedure RemoveNotification(const N: IDesignNotification);
    procedure NotifyItemDeleted(const D: IDesigner; Item: TPersistent);
    procedure NotifyItemInserted(const D: IDesigner; Item: TPersistent);
    procedure NotifyItemsModified(const D: IDesigner);
    procedure NotifySelectionChanged(const D: IDesigner; const Sel: IDesignerSelections);
    procedure NotifyDesignerOpened(const D: IDesigner);
    procedure NotifyDesignerClosed(const D: IDesigner);
    { the custom modules the packages registered (RegisterCustomModule: TService ...): a base
      class of designed modules, by its class name (nil: none of that name); a package that goes
      takes its own away }
    procedure AddCustomModule(Group: Integer; ComponentBaseClass: TComponentClass);
    function CustomModuleClass(const AClassName: string): TComponentClass;
    property Pages[Index: Integer]: TPalettePage read GetPage;
    property Packages[Index: Integer]: TPackageEntry read GetPackage;
    property OnLog: THostLogEvent read FOnLog write FOnLog;
    { a package is about to be loaded (its file name): the start-up screen names it }
    property OnLoading: THostLogEvent read FOnLoading write FOnLoading;
    property OnPaletteChanged: TNotifyEvent read FOnPaletteChanged write FOnPaletteChanged;
    property OnDesignWindow: TDesignWindowEvent read FOnDesignWindow write FOnDesignWindow;
    property OnSyncDesignWindows: TNotifyEvent read FOnSyncDesignWindows write FOnSyncDesignWindows;
    { a package goes: before, the property editors made of its classes must go (the Object
      Inspector lets go of its rows); after it, they may come again }
    property OnPackageUnloading: TNotifyEvent read FOnPackageUnloading write FOnPackageUnloading;
    property OnPackageUnloaded: TNotifyEvent read FOnPackageUnloaded write FOnPackageUnloaded;
    { a package goes for good (RemovePackage, EnablePackage off) while an open form holds something of
      it: the IDE closes those forms; one it keeps makes the unload refuse, naming it - a cancel of the
      user's refuses with no Error }
    property OnClosePackageForms: TPackageFormsEvent read FOnClosePackageForms write FOnClosePackageForms;
  end;

const
  { the Frames tool's name: its caption, its name in the palette's layout and on Delphi's palette
    (SelectedToolName) }
  FramesToolName = 'Frames';
  { a palette layout's name of the components taken off a page: "<page>.Hidden" }
  HiddenSuffix = '.Hidden';

{ a palette layout's list "a;b;c;" as lines (TStrings.Text) }
function LayoutItems(const S: string): string;
{ the page of a palette layout's name "<page>.Hidden"; '' when Name is a page's own }
function LayoutHiddenPage(const Name: string): string;

var
  DesignHost: TDesignHost;
  { the palette offers a C++Builder project's components (RAD Studio's own: plCpp items); a Delphi
    project opened here gets Delphi's own instead (TDesignHost.SetProjectKind) }
  CppProject: Boolean;
  { the Open Tools API (SdOtaServices): a wizard a package registers (RegisterPackageWizard); a
    package that is about to be unloaded (its wizards, notifiers and key bindings go first, while
    its code is there); a package that was loaded or unloaded (the IDE notifiers hear it) }
  OtaWizardHook: TWizardRegisterProc;
  OtaPackageUnloading: procedure(Module: HMODULE);
  OtaPackageChanged: procedure(const FileName: string; Loaded: Boolean);
  { the experts' interface of Delphi 1-3 (SdOtaLegacy): an expert a package registers
    (RegisterLibraryExpert) }
  OtaExpertHook: TExpertRegisterProc;

function ClassUnitName(AClass: TClass): string;
{ a class name as Delphi shows components (palette, Components view and window, default names,
  file names): without its leading T - TButton -> Button }
function ComponentDisplayName(const ClassName: string): string;

{ D6 Studio's answers to what packages call the IDE through - the procedure variables of Classes,
  ActnList, DesignIntf, ExptIntf (registration) and of designide's DeskUtil / DeskForm (desktop
  forms) - set, again after every package or DLL loaded: a module that brings Delphi 6's IDE core
  (coreide70.bpl, which the Translation Environment's dclite70 requires) runs that package's
  initialization, which points several of them at the IDE core, never set up here - components
  registered later went past the palette, an expert's desktop form read nil in it; and the VCL's
  class group active again, which a CLX package's initialization replaces with CLX's }
procedure InstallIdeHooks;

{ the palette offers only the components of these class names (a platform's: Android's runtime) and those that descend
  from a class named in Bases (its bases for components of one's own) - nil, every one; True when that changed what it
  offers }
function SetPaletteOnly(ClassNames: TStrings; Bases: TStrings = nil): Boolean;

implementation

uses
  SysConst, ExtCtrls, SdIcons, SdSettings, SdDelphiDir, SdCrashLog, Utf8Mode, SdOtaDesktop, SdDiag, SdUI;

const
  { units whose Register procedure needs Borland IDE services }
  SkipUnits: array[0..1] of string = ('dbexpt', 'ddereg');

var
  CbtHook: HHOOK;
  SuppressedDialogs: Integer;
  PaletteOnly: TStringList;           // sorted; nil: every class
  PaletteBases: TStringList;          // sorted: the classes whose descendants PaletteOnly lets through too

type
  { what of the IDE a package imports: nothing, the Open Tools API (BorlandIDEServices), or the
    experts' interface of Delphi 1-3 (ExptIntf, ToolIntf, EditIntf, FileIntf: SdOtaLegacy) }
  TIdeImports = (iiNone, iiOpenTools, iiOldExpert);

  { a custom module a package registered: the base class of the modules designed with it }
  TCustomModuleEntry = class
  public
    BaseClass: TComponentClass;
    Group: Integer;                    // the editor group of the package that registered it
    Module: HMODULE;                   // ... that package
  end;

{ the flags of a package file's information (pfDesignOnly, pfRunOnly ...), read from its resource
  without loading it; False when it has none }
function PackageFileFlags(const FileName: string; out Flags: Cardinal): Boolean;
var
  M: HMODULE;
  Res: HRSRC;
  Data: THandle;
  P: PCardinal;
begin
  Result := False;
  Flags := 0;
  M := LoadLibraryEx(PChar(FileName), 0, LOAD_LIBRARY_AS_DATAFILE);
  if M = 0 then Exit;
  try
    Res := FindResource(M, 'PACKAGEINFO', RT_RCDATA);
    if (Res = 0) or (SizeofResource(M, Res) < SizeOf(Cardinal)) then Exit;
    Data := LoadResource(M, Res);
    if Data = 0 then Exit;
    P := LockResource(Data);
    if P = nil then Exit;
    Flags := P^;
    Result := True;
  finally
    FreeLibrary(M);
  end;
end;

{ Borland's CLX (Qt) design packages (dclclxstd60, dclclxdb60): their Register registers the
  CLX actions into visualclx's action lists, which a VCL program cannot take
  (ERegisterActionsException), and CLX forms are not what this IDE designs. Left out of the
  list it loads, and refused when a user adds one }
function IsClxPackage(const FileName: string): Boolean;
begin
  Result := Copy(LowerCase(ExtractFileName(FileName)), 1, 6) = 'dclclx';
end;

{ SysUtils' InitializePackage refused the package for a unit another loaded package contains
  (EPackageError, SDuplicatePackageUnit): raised before any of its units ran. Told by the
  resource string's fixed parts, in order, so a translated RTL is matched too }
function IsDuplicateUnitError(E: Exception): Boolean;
var
  Fmt, Msg, Part: string;
  P, At: Integer;
begin
  Result := False;
  if not (E is EPackageError) then Exit;
  Fmt := SDuplicatePackageUnit;
  Msg := E.Message;
  At := 1;
  repeat
    P := Pos('%s', Fmt);
    if P > 0 then Part := Copy(Fmt, 1, P - 1) else Part := Fmt;
    if Part <> '' then
    begin
      if Pos(Part, Copy(Msg, At, MaxInt)) = 0 then Exit;
      At := At + Pos(Part, Copy(Msg, At, MaxInt)) - 1 + Length(Part);
    end;
    if P > 0 then Delete(Fmt, 1, P + 1);
  until P = 0;
  Result := True;
end;

function FileIdeImports(const FileName: string): TIdeImports;
var
  FS: TFileStream;
  S: string;
begin
  Result := iiNone;
  try
    FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(S, FS.Size);
      if FS.Size > 0 then FS.ReadBuffer(S[1], FS.Size);
    finally
      FS.Free;
    end;
    if (Pos('@Exptintf@', S) > 0) or (Pos('@Toolintf@', S) > 0) or (Pos('@Editintf@', S) > 0) or
      (Pos('@Fileintf@', S) > 0) then
      Result := iiOldExpert
    else if Pos('@Toolsapi@BorlandIDEServices', S) > 0 then Result := iiOpenTools;
  except
  end;
end;

type
  { an import table's descriptor (IMAGE_IMPORT_DESCRIPTOR; Windows.pas declares no type for it) }
  TImportDescriptor = packed record
    Characteristics: DWORD;
    TimeDateStamp: DWORD;
    ForwarderChain: DWORD;
    Name: DWORD;
    FirstThunk: DWORD;
  end;

{ the DLLs a module imports, from its PE import table: a package's required packages among them (rtl60.bpl,
  designide60.bpl, dcldac60.bpl ...). Empty for a file that is no module, or when it cannot be read. }
function ModuleImports(const FileName: string): TStrings;
var
  FS: TFileStream;
  S: string;
  Base: PChar;
  Dos: PImageDosHeader;
  Nt: PImageNtHeaders;
  Sections: PImageSectionHeader;
  Desc: ^TImportDescriptor;
  Count, I, Off, NameOff, EndPos, ImpRva: Integer;
  Name: string;

  function RvaToOffset(Rva: DWORD): Integer;
  var
    J: Integer;
    SH: PImageSectionHeader;
  begin
    Result := -1;
    SH := Sections;
    for J := 0 to Count - 1 do
    begin
      if (Rva >= SH.VirtualAddress) and (Rva < SH.VirtualAddress + SH.Misc.VirtualSize) then
      begin
        Result := SH.PointerToRawData + Integer(Rva - SH.VirtualAddress);
        Exit;
      end;
      Inc(SH);
    end;
  end;

begin
  Result := TStringList.Create;
  TStringList(Result).CaseSensitive := False;
  try
    try
      FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
      try
        SetLength(S, FS.Size);
        if FS.Size > 0 then FS.ReadBuffer(S[1], FS.Size);
      finally
        FS.Free;
      end;
    except
      Exit;
    end;
    if Length(S) < SizeOf(TImageDosHeader) then Exit;
    Base := PChar(S);
    Dos := PImageDosHeader(Base);
    if (Dos.e_magic <> IMAGE_DOS_SIGNATURE) or (Dos._lfanew <= 0) or
      (Dos._lfanew + SizeOf(TImageNtHeaders) > Length(S)) then Exit;
    Nt := PImageNtHeaders(Base + Dos._lfanew);
    if Nt.Signature <> IMAGE_NT_SIGNATURE then Exit;
    Count := Nt.FileHeader.NumberOfSections;
    { the section table follows the NT headers: the signature, the file header and the optional header the file
      header's SizeOfOptionalHeader gives (not SizeOf(TImageOptionalHeader), a PE32 one) }
    Sections := PImageSectionHeader(PChar(Nt) + SizeOf(DWORD) + SizeOf(TImageFileHeader) +
      Nt.FileHeader.SizeOfOptionalHeader);
    if (Count <= 0) or (Integer(Sections) + Count * SizeOf(TImageSectionHeader) >
      Integer(Base) + Length(S)) then Exit;
    ImpRva := Integer(Nt.OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress);
    if ImpRva = 0 then Exit;
    Off := RvaToOffset(ImpRva);
    while Off >= 0 do
    begin
      if Off + SizeOf(TImportDescriptor) > Length(S) then Break;
      Desc := Pointer(Base + Off);
      if Desc.Name = 0 then Break;
      NameOff := RvaToOffset(Desc.Name);
      if NameOff < 0 then Break;
      EndPos := NameOff;
      while (EndPos < Length(S)) and (Base[EndPos] <> #0) do Inc(EndPos);
      Name := Copy(S, NameOff + 1, EndPos - NameOff);
      if (Name <> '') and (Result.IndexOf(Name) < 0) then Result.Add(Name);
      Inc(Off, SizeOf(TImportDescriptor));
    end;
  except
  end;
end;

{ True when the package FileName is built on one that is an IDE expert: its import table names the packages it
  requires, and one of those - or one of theirs, in turn - imports the IDE's services. Such a package runs that
  package's code while it initialises (Devart's TDAMenu builds its menu item then, in dcldac60.bpl), so it has to
  load with the main window just as the expert does, although FileIdeImports finds nothing in the package itself.
  The IDE's own design packages (designide) import the services by nature and are not such a dependency. }
function NeedsIdeExpert(const FileName: string; Seen: TStrings): Boolean;
var
  Imports: TStrings;
  I: Integer;
  Name, Path: string;
begin
  Result := False;
  if Seen.IndexOf(ExpandFileName(FileName)) >= 0 then Exit;
  Seen.Add(ExpandFileName(FileName));
  Imports := ModuleImports(FileName);
  try
    for I := 0 to Imports.Count - 1 do
    begin
      Name := Imports[I];
      if not SameText(ExtractFileExt(Name), '.bpl') or
        (Pos('designide', LowerCase(Name)) = 1) then Continue;
      Path := ExtractFilePath(FileName) + Name;
      if not FileExists(Path) then Path := DelphiBin + Name;
      if not FileExists(Path) then Continue;
      if (FileIdeImports(Path) <> iiNone) or NeedsIdeExpert(Path, Seen) then
      begin
        Result := True;
        Exit;
      end;
    end;
  finally
    Imports.Free;
  end;
end;


function ComponentDisplayName(const ClassName: string): string;
begin
  Result := ClassName;
  if (Length(Result) > 1) and (UpCase(Result[1]) = 'T') then Delete(Result, 1, 1);
end;

function ClassUnitName(AClass: TClass): string;
begin
  Result := '';
  if (AClass <> nil) and (AClass.ClassInfo <> nil) then
    Result := GetTypeData(AClass.ClassInfo)^.UnitName;
end;

{ --- registration hooks (plain procedures required by the RTL/VCL) --- }

procedure HookRegisterComponents(const Page: string; ComponentClasses: array of TComponentClass);
begin
  if DesignHost <> nil then DesignHost.AddComponents(Page, ComponentClasses);
end;

procedure HookRegisterNoIcon(ComponentClasses: array of TComponentClass);
begin
  if DesignHost <> nil then DesignHost.AddNoIcon(ComponentClasses);
end;

procedure HookRegisterNonActiveX(ComponentClasses: array of TComponentClass; AxRegType: TActiveXRegType);
begin
end;

procedure HookRegisterFields(const FieldClasses: array of TFieldClass);
var
  I: Integer;
begin
  for I := Low(FieldClasses) to High(FieldClasses) do
    try
      RegisterClass(FieldClasses[I]);
    except
    end;
end;

function HookLibraryExpert(Expert: TIExpert): Boolean;
begin
  if Assigned(OtaExpertHook) then Result := OtaExpertHook(Expert) else Result := True;
end;

function HookLibraryWizard(const Wizard: IOTAWizard): Boolean;
begin
  if Assigned(OtaWizardHook) then Result := OtaWizardHook(Wizard) else Result := True;
end;

{ the custom module class itself (the designer's behaviour for such modules: menu verbs, the
  validation of components) has no counterpart in D6 Studio's designer: the base class is kept -
  a module that descends from it is designed as the data module or form it is }
procedure HookRegisterCustomModule(Group: Integer; ComponentBaseClass: TComponentClass;
  CustomModuleClass: TCustomModuleClass);
begin
  if DesignHost <> nil then DesignHost.AddCustomModule(Group, ComponentBaseClass);
end;

{ the form behind a design notification, when it is one (TDesignWindow and its descendants) }
function NotificationForm(const DesignNotification: IDesignNotification): TCustomForm;
var
  Ref: IInterfaceComponentReference;
  C: TComponent;
begin
  Result := nil;
  if Supports(DesignNotification, IInterfaceComponentReference, Ref) then
  begin
    C := Ref.GetComponent;
    if C is TCustomForm then Result := TCustomForm(C);
  end;
end;

{ a design notification registered or unregistered; the shell hears of a design window's form
  (OnDesignWindow: appearing, or being destroyed) }
procedure DesignNotificationChanged(const DesignNotification: IDesignNotification; Registered: Boolean);
var
  F: TCustomForm;
begin
  if DesignHost = nil then Exit;
  if Registered then DesignHost.AddNotification(DesignNotification)
  else DesignHost.RemoveNotification(DesignNotification);
  if Assigned(DesignHost.FOnDesignWindow) then
  begin
    F := NotificationForm(DesignNotification);
    if F <> nil then DesignHost.FOnDesignWindow(F, Registered);
  end;
end;

procedure HookRegisterDesignNotification(const DesignNotification: IDesignNotification);
begin
  DesignNotificationChanged(DesignNotification, True);
end;

procedure HookUnregisterDesignNotification(const DesignNotification: IDesignNotification);
begin
  DesignNotificationChanged(DesignNotification, False);
end;

procedure HookRegisterDragTarget(const SourceName: string; TargetClass: TDragTargetClass);
begin
end;

procedure HookRegisterDesignDragObject(DragObjectClass: TDragObjectClass);
begin
end;

function CbtProc(Code: Integer; W: WPARAM; L: LPARAM): LRESULT; stdcall;
var
  Cls: array[0..63] of Char;
begin
  if Code = HCBT_CREATEWND then
  begin
    GetClassName(HWND(W), Cls, SizeOf(Cls));
    if StrComp(Cls, '#32770') = 0 then
    begin
      Inc(SuppressedDialogs);
      Result := 1;    // veto message boxes raised by expert registration code
      Exit;
    end;
  end;
  Result := CallNextHookEx(CbtHook, Code, W, L);
end;

{ package code that runs between these two calls (initialisation, Register) cannot show a
  message box: it is vetoed and counted in SuppressedDialogs }
procedure HookDialogs;
begin
  SuppressedDialogs := 0;
  CbtHook := SetWindowsHookEx(WH_CBT, @CbtProc, 0, GetCurrentThreadId);
end;

procedure UnhookDialogs;
begin
  UnhookWindowsHookEx(CbtHook);
  CbtHook := 0;
end;

type
  TNotifyKind = (nkItemDeleted, nkItemInserted, nkItemsModified, nkSelectionChanged,
    nkDesignerOpened, nkDesignerClosed);

{ Every design notification hears of it; one that fails keeps none of the others from it. The
  newest hear first, and a window that unregisters (closes) meanwhile shifts nothing not yet
  called. }
procedure Broadcast(List: TInterfaceList; Kind: TNotifyKind; const D: IDesigner; Item: TPersistent;
  const Sel: IDesignerSelections);
var
  I: Integer;
  N: IDesignNotification;
begin
  for I := List.Count - 1 downto 0 do
    try
      if I >= List.Count then Continue;
      N := IDesignNotification(List[I]);
      case Kind of
        nkItemDeleted: N.ItemDeleted(D, Item);
        nkItemInserted: N.ItemInserted(D, Item);
        nkItemsModified: N.ItemsModified(D);
        nkSelectionChanged: N.SelectionChanged(D, Sel);
        nkDesignerOpened: N.DesignerOpened(D, False);
        nkDesignerClosed: N.DesignerClosed(D, False);
      end;
    except
      ReportCaughtError('design notifier of a package');
    end;
end;

{ TPalettePage }

destructor TPaletteItem.Destroy;
begin
  Bitmap.Free;
  inherited Destroy;
end;

function TPaletteItem.LayoutName: string;
begin
  if IsFrames then Result := Caption else Result := ComponentClass.ClassName;
end;

{ a class of one of the VCL's class groups - TPersistent's (the first group of Classes) and the
  one Controls.pas starts for its TControl - and not of CLX's, started by QControls for its own
  TControl, whose components a VCL form cannot take. Delphi 6's ClassGroupOf answers with the
  first class registered in the class's group (TMenuItem, TComponent ...), not with the group's
  own class as Delphi 6's did, so the groups' own answers are compared with }
function ClassInFormGroup(C: TClass): Boolean;
var
  G: TPersistentClass;
begin
  Result := True;
  if (C = nil) or not C.InheritsFrom(TPersistent) then Exit;
  G := ClassGroupOf(TPersistentClass(C));
  Result := (G = nil) or (G = ClassGroupOf(TPersistent)) or
    (G = ClassGroupOf(TPersistentClass(Controls.TControl)));
end;

function TPaletteItem.InFormGroup: Boolean;
begin
  Result := IsFrames or ClassInFormGroup(ComponentClass);
end;

{ C or one of its ancestors named in PaletteBases }
function DescendsFromBase(C: TClass): Boolean;
begin
  Result := True;
  while C <> nil do
  begin
    if (PaletteBases <> nil) and (PaletteBases.IndexOf(C.ClassName) >= 0) then Exit;
    C := C.ClassParent;
  end;
  Result := False;
end;

function TPaletteItem.Offered: Boolean;
begin
  Result := not Hidden and InFormGroup and ((PaletteOnly = nil) or
    (not IsFrames and ((PaletteOnly.IndexOf(ComponentClass.ClassName) >= 0) or DescendsFromBase(ComponentClass))));
  if Result then
    case Lang of
      plCpp: Result := CppProject;
      plDelphi: Result := not CppProject;
    end;
end;

{ List (made when nil) holding Names sorted: True when that changed it }
function SetSortedNames(var List: TStringList; Names: TStrings): Boolean;
var
  Old: string;
begin
  Result := List = nil;
  if Result then
  begin
    List := TStringList.Create;
    List.Sorted := True;
    List.Duplicates := dupIgnore;
    List.CaseSensitive := False;
  end;
  Old := List.Text;
  if Names <> nil then List.Assign(Names) else List.Clear;
  Result := Result or (List.Text <> Old);
end;

function SetPaletteOnly(ClassNames: TStrings; Bases: TStrings = nil): Boolean;
begin
  if ClassNames = nil then
  begin
    Result := PaletteOnly <> nil;
    FreeAndNil(PaletteOnly);
    FreeAndNil(PaletteBases);
    Exit;
  end;
  Result := SetSortedNames(PaletteOnly, ClassNames);
  if SetSortedNames(PaletteBases, Bases) then Result := True;
end;

function TPalettePage.AnyOffered: Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to Items.Count - 1 do
    if TPaletteItem(Items[I]).Offered then Exit;
  Result := False;
end;

constructor TPalettePage.Create(const AName: string);
begin
  inherited Create;
  Name := AName;
  Items := TList.Create;
end;

destructor TPalettePage.Destroy;
begin
  Items.Free;
  inherited;
end;

{ TPackageEntry }

destructor TPackageEntry.Destroy;
begin
  Components.Free;
  inherited;
end;

{ TDesignHost }

constructor TDesignHost.Create;
begin
  inherited Create;
  { RAD Studio designs C++Builder projects: their sample controls are the palette's until a Delphi
    project is active (SetProjectKind) }
  CppProject := True;
  FCurLang := plAny;
  FPages := TList.Create;
  FTemplates := TList.Create;
  FItems := TStringList.Create;
  FItems.Sorted := True;
  FItems.Duplicates := dupIgnore;
  FPackages := TList.Create;
  FRemovedPackages := TStringList.Create;
  FBitmaps := TStringList.Create;
  FBitmaps.Sorted := True;
  FNotifications := TInterfaceList.Create;
  FDesigners := TInterfaceList.Create;
  FCustomModules := TList.Create;
end;

destructor TDesignHost.Destroy;
var
  I: Integer;
begin
  ClearTemplates;                     // before the pages go
  for I := 0 to FCustomModules.Count - 1 do TObject(FCustomModules[I]).Free;
  FCustomModules.Free;
  FDesigners.Free;
  FNotifications.Free;
  for I := 0 to FBitmaps.Count - 1 do FBitmaps.Objects[I].Free;
  FBitmaps.Free;
  for I := 0 to FItems.Count - 1 do FItems.Objects[I].Free;
  FItems.Free;
  for I := 0 to FPages.Count - 1 do TObject(FPages[I]).Free;
  FTemplates.Free;
  FPages.Free;
  for I := 0 to FPackages.Count - 1 do TObject(FPackages[I]).Free;
  FPackages.Free;
  FRemovedPackages.Free;
  FDefaultBitmap.Free;
  inherited;
end;

procedure TDesignHost.Log(const S: string);
begin
  if Assigned(FOnLog) then FOnLog(S);
end;

procedure TDesignHost.LogError(const Context, Text: string; E: Exception);
begin
  ReportCaughtError('design package ' + Context, E, Text);
  Log(Context + ': ' + Text);
end;

{ the editors the entry's package registered go (its editor group); a failure is logged }
procedure TDesignHost.FreeGroupOf(E: TPackageEntry; const Base: string);
begin
  try
    FreeEditorGroup(E.Group);
  except
    on Ex: Exception do LogError(Base, 'its editors were not released (' + Ex.Message + ')', Ex);
  end;
end;

procedure InstallIdeHooks;
begin
  { registration hooks normally provided by the Borland IDE }
  RegisterComponentsProc := HookRegisterComponents;
  RegisterNoIconProc := HookRegisterNoIcon;
  RegisterNonActiveXProc := HookRegisterNonActiveX;
  RegisterFieldsProc := HookRegisterFields;
  RegisterActionsProc := RegActions;
  UnRegisterActionsProc := UnRegActions;
  EnumRegisteredActionsProc := EnumActions;
  CreateActionProc := CreateAction;
  LibraryExpertProc := HookLibraryExpert;
  LibraryWizardProc := HookLibraryWizard;
  RegisterCustomModuleProc := HookRegisterCustomModule;
  RegisterDesignNotificationProc := HookRegisterDesignNotification;
  UnregisterDesignNotificationProc := HookUnregisterDesignNotification;
  RegisterDragTargetProc := HookRegisterDragTarget;
  RegisterDesignDragObjectProc := HookRegisterDesignDragObject;
  { designide's desktop forms }
  InstallDeskHooks;
  { the VCL's class group: CLX's QControls activates its own as it initializes (with a CLX design
    package), and GetClass / FindClass would then find CLX's class where both have one of the
    name - a component editor's VCL code called a CLX TSpinEdit's methods }
  ActivateClassGroup(Controls.TControl);
end;

{ TApplication.GetExeName for Delphi 7's IDE core and the Translation Environment, which take the EXE's
  folder for Delphi's Bin (Appstrs.fnBinDir, ITE's translators): D6 Studio's EXE in Delphi's Bin, where
  an installation puts it - from another folder ITE found no translator }
function ExeNameInDelphiBin(Self: TApplication): string;
begin
  Result := DelphiBin + ExtractFileName(ParamStr(0));
end;

{ coreide70 and itecore70, once loaded, call ExeNameInDelphiBin while the EXE is not in Delphi's Bin:
  set before their initialization, as both keep the folder they find }
procedure RedirectExeName;
var
  Target: Pointer;
begin
  if SameText(ExtractFilePath(ParamStr(0)), DelphiBin) then Exit;
  Target := GetProcAddress(GetModuleHandle('vcl70.bpl'), '@Forms@TApplication@GetExeName$qqrv');
  RedirectImport(GetModuleHandle('coreide70.bpl'), Target, @ExeNameInDelphiBin);
  RedirectImport(GetModuleHandle('itecore70.bpl'), Target, @ExeNameInDelphiBin);
end;

procedure TDesignHost.Initialize;
var
  Path, Base: string;
begin
  if FInitialized then Exit;
  FInitialized := True;
  { dependent packages of design packages are resolved through the search path }
  Path := GetEnvironmentVariable('PATH');
  SetEnvironmentVariable('PATH', PChar(ExcludeTrailingPathDelimiter(DelphiBin) + ';' + DelphiRoot + 'Projects\Bpl;' + Path));
  InstallIdeHooks;
  BaseRegistryKey := '\' + DelphiRegKey;
  { The component designer and its environment: Borland's design-time windows (action list
    editor, collection editor, menu designer ...) ask ComponentDesigner.ActiveDesigner for
    them. Their own files are Delphi 6's, which D6 Studio shares: the menu templates are
    delphi32.dmt of its Bin (SdDelphiDir.DelphiSharedDir); their window settings are under D6
    Studio's registry key - the test instance uses a key of its own. }
  Base := DelphiSharedDir + 'delphi32';
  InstallComponentDesigner(Base, DelphiRegKey);
  { standard VCL property editors (registered by the IDE core in Delphi itself) }
  RegisterPropertyEditor(TypeInfo(TComponentName), TComponent, 'Name', TComponentNameProperty);
  RegisterPropertyEditor(TypeInfo(TFontName), TFont, 'Name', TFontNameProperty);
  RegisterPropertyEditor(TypeInfo(TFontCharset), TFont, 'Charset', TFontCharsetProperty);
  RegisterPropertyEditor(TypeInfo(TImeName), nil, '', TImeNameProperty);
  RegisterPropertyEditor(TypeInfo(TColor), nil, '', TColorProperty);
  RegisterPropertyEditor(TypeInfo(TBrushStyle), nil, '', TBrushStyleProperty);
  RegisterPropertyEditor(TypeInfo(TPenStyle), nil, '', TPenStyleProperty);
  RegisterPropertyEditor(TypeInfo(TCursor), nil, '', TCursorProperty);
  RegisterPropertyEditor(TypeInfo(TFont), nil, '', TFontProperty);
  RegisterPropertyEditor(TypeInfo(TModalResult), nil, '', TModalResultProperty);
  RegisterPropertyEditor(TypeInfo(TShortCut), nil, '', TShortCutProperty);
  RegisterPropertyEditor(TypeInfo(TTabOrder), nil, '', TTabOrderProperty);
  RegisterPropertyEditor(TypeInfo(TCaption), nil, '', TCaptionProperty);
  RegisterPropertyEditor(TypeInfo(TDate), nil, '', TDateProperty);
  RegisterPropertyEditor(TypeInfo(TTime), nil, '', TTimeProperty);
  RegisterPropertyEditor(TypeInfo(TDateTime), nil, '', TDateTimeProperty);
  { pictures: the Picture Editor for TPicture and for every TGraphic (bitmaps, icons), and as
    the component editor of TImage (PicEdit has the classes, the IDE registers them) }
  RegisterPropertyEditor(TypeInfo(TPicture), nil, '', TPictureProperty);
  RegisterPropertyEditor(TypeInfo(TGraphic), nil, '', TGraphicProperty);
  RegisterComponentEditor(TImage, TGraphicEditor);
  AddFramesItem;
end;

const
  DefaultPageOrder: array[0..32] of string = (
    'Standard', 'Additional', 'Win32', 'System', 'Data Access', 'Data Controls', 'dbExpress',
    'DataSnap', 'BDE', 'ADO', 'InterBase', 'WebServices', 'InternetExpress', 'Internet',
    'WebSnap', 'Decision Cube', 'Dialogs', 'Win 3.1', 'Samples', 'ActiveX', 'Rave',
    'Indy Clients', 'Indy Servers', 'Indy Intercepts', 'Indy I/O Handlers', 'Indy Misc', 'COM+',
    'InterBase Admin', 'IW Standard', 'IW Data', 'IW Client Side', 'IW Control', 'Servers');

function PageRank(const AName: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := Low(DefaultPageOrder) to High(DefaultPageOrder) do
    if SameText(DefaultPageOrder[I], AName) then
    begin
      Result := I;
      Exit;
    end;
end;

{ an item off every page, and freed. A page it leaves empty stays until the palette is arranged
  again (ArrangePalette): the layout may keep it, or components hidden on it }
procedure TDesignHost.RemovePaletteItem(Item: TPaletteItem);
var
  J: Integer;
begin
  for J := 0 to FPages.Count - 1 do TPalettePage(FPages[J]).Items.Remove(Item);
  Item.Free;
end;

{ the templates off the palette (the pages are arranged again by TemplatesChanged, after the new
  ones are on) }
procedure TDesignHost.ClearTemplates;
var
  I: Integer;
begin
  for I := 0 to FTemplates.Count - 1 do RemovePaletteItem(TPaletteItem(FTemplates[I]));
  FTemplates.Clear;
end;

procedure TDesignHost.AddTemplate(const AName, APage: string; Cls: TComponentClass; const Text, Icon: string);
var
  Item: TPaletteItem;
  S: TStringStream;
begin
  if Cls = nil then Exit;
  Item := TPaletteItem.Create;
  Item.ComponentClass := Cls;
  Item.Page := APage;
  Item.RegPage := APage;
  Item.Caption := AName;
  Item.Template := Text;
  if Icon <> '' then
  begin
    Item.Bitmap := TBitmap.Create;
    S := TStringStream.Create(Icon);
    try
      try
        Item.Bitmap.LoadFromStream(S);
      except
        FreeAndNil(Item.Bitmap);
      end;
    finally
      S.Free;
    end;
  end;
  FTemplates.Add(Item);
  NeedPage(APage).Items.Add(Item);
end;

{ the palette arranged again with the templates now on it: a page they left empty goes unless
  the layout keeps it }
procedure TDesignHost.TemplatesChanged;
begin
  ArrangePalette;
  PaletteChanged(True);                 // the old templates' items are freed (ClearTemplates)
end;

function TDesignHost.FindPage(const AName: string): TPalettePage;
var
  I: Integer;
begin
  for I := 0 to FPages.Count - 1 do
  begin
    Result := TPalettePage(FPages[I]);
    if SameText(Result.Name, AName) then Exit;
  end;
  Result := nil;
end;

function TDesignHost.NeedPage(const AName: string): TPalettePage;
var
  I, Rank: Integer;
begin
  Result := FindPage(AName);
  if Result <> nil then Exit;
  Result := TPalettePage.Create(AName);
  { the page order of the Delphi 6 palette; unknown pages follow in registration order }
  Rank := PageRank(AName);
  I := FPages.Count;
  if Rank >= 0 then
  begin
    I := 0;
    while (I < FPages.Count) and (PageRank(TPalettePage(FPages[I]).Name) >= 0) and
      (PageRank(TPalettePage(FPages[I]).Name) < Rank) do Inc(I);
  end;
  FPages.Insert(I, Result);
end;

procedure TDesignHost.AddComponents(const Page: string; const Classes: array of TComponentClass);
var
  I, K: Integer;
  Item: TPaletteItem;
  P: TPalettePage;
begin
  P := NeedPage(Page);
  Inc(FPaletteVersion);
  for I := Low(Classes) to High(Classes) do
  begin
    if Classes[I] = nil then Continue;
    try
      RegisterClass(Classes[I]);
    except
      { a class of that name is registered already: keep the first one }
    end;
    K := FItems.IndexOf(Classes[I].ClassName);
    if K >= 0 then
    begin
      { the item of a class of another group (CLX's TSpinEdit) becomes this VCL class's, on its
        page; otherwise the first class of the name keeps it }
      Item := TPaletteItem(FItems.Objects[K]);
      if Item.InFormGroup or not ClassInFormGroup(Classes[I]) then Continue;
      Item.ComponentClass := Classes[I];
      Item.Module := FCurModule;
      Item.Lang := FCurLang;
      ForgetBitmap(Classes[I].ClassName);
      if not SameText(Item.Page, P.Name) then
      begin
        Item.Hidden := False;
        if FindPage(Item.Page) <> nil then FindPage(Item.Page).Items.Remove(Item);
        P.Items.Add(Item);
      end;
      Item.Page := P.Name;
      Item.RegPage := P.Name;
      Continue;
    end;
    Item := TPaletteItem.Create;
    Item.ComponentClass := Classes[I];
    Item.Lang := FCurLang;
    Item.Page := P.Name;
    Item.RegPage := P.Name;
    Item.Module := FCurModule;
    FItems.AddObject(Classes[I].ClassName, Item);
    P.Items.Add(Item);
  end;
end;

function TDesignHost.ItemPackageName(Item: TPaletteItem): string;
var
  I: Integer;
  E: TPackageEntry;
begin
  Result := '';
  for I := 0 to FPackages.Count - 1 do
  begin
    E := TPackageEntry(FPackages[I]);
    if E.Loaded and (E.Module = Item.Module) then
    begin
      Result := ChangeFileExt(ExtractFileName(E.FileName), '');
      Exit;
    end;
  end;
end;

{ the components taken off page PageName, in the layout's form ("TClass;TClass;"; '' none) }
function TDesignHost.HiddenOn(const PageName: string): string;
var
  J: Integer;
  Item: TPaletteItem;
begin
  Result := '';
  for J := 0 to FItems.Count - 1 do
  begin
    Item := TPaletteItem(FItems.Objects[J]);
    if Item.Hidden and SameText(Item.Page, PageName) then Result := Result + Item.LayoutName + ';';
  end;
end;

const
  { Delphi 6's key of the palette's arrangement, which D6 Studio shares: a value per page (in the
    pages' order) - its components as "Unit.TClass;" (".TClass" without a unit, ".Frames" the Frames
    tool) -, and "<page>.Hidden" the components taken off it }
  PaletteKey = 'Palette';

function LayoutItems(const S: string): string;
begin
  Result := StringReplace(S, ';', #13#10, [rfReplaceAll]);
end;

{ a layout's list "a;b;c;" as lines }
function SplitLayout(const S: string): TStringList;
begin
  Result := TStringList.Create;
  Result.Text := LayoutItems(S);
end;

function LayoutHiddenPage(const Name: string): string;
var
  K: Integer;
begin
  Result := '';
  K := Length(Name) - Length(HiddenSuffix) + 1;
  if (K > 1) and SameText(Copy(Name, K, MaxInt), HiddenSuffix) then Result := Copy(Name, 1, K - 1);
end;

{ the layout's name of an entry of Delphi 6's palette: the class ("Unit.TClass", ".TClass"), Frames
  (".Frames") }
function PaletteEntryName(const Entry: string): string;
var
  D: Integer;
begin
  Result := Trim(Entry);
  D := LastDelimiter('.', Result);
  if D > 0 then Delete(Result, 1, D);
end;

{ the entries of a value of Delphi 6's palette ("Unit.TClass;...") as lines "TClass=Unit.TClass": the
  layout's name and the entry as Delphi 6 wrote it, in order; an entry without a name left out }
function PaletteEntries(const Value: string): TStringList;
var
  Items: TStringList;
  I: Integer;
  C: string;
begin
  Result := TStringList.Create;
  Items := SplitLayout(Value);
  try
    for I := 0 to Items.Count - 1 do
    begin
      C := PaletteEntryName(Items[I]);
      if C <> '' then Result.Add(C + '=' + Trim(Items[I]));
    end;
  finally
    Items.Free;
  end;
end;

{ Delphi 6's palette arrangement as a layout (".Order=pages;", "page=classes;", "page.Hidden=..."):
  its pages in its order. A page whose value names no components - as Delphi 6 keeps its own pages
  until they are rearranged - still has its place in the order, its components as their packages
  register them; it has no line of its own }
procedure TDesignHost.ReadPaletteSettings(Cfg: TStrings);
var
  Vals, Items: TStringList;
  I, K: Integer;
  Classes, Order: string;
begin
  Cfg.Clear;
  Vals := TStringList.Create;
  try
    ReadDelphiValues(PaletteKey, Vals);
    Order := '';
    for I := 0 to Vals.Count - 1 do
    begin
      Classes := '';
      Items := PaletteEntries(ValueFromIndex(Vals, I));
      try
        for K := 0 to Items.Count - 1 do Classes := Classes + Items.Names[K] + ';';
      finally
        Items.Free;
      end;
      if LayoutHiddenPage(Vals.Names[I]) = '' then Order := Order + Vals.Names[I] + ';';
      if Classes <> '' then Cfg.Add(Vals.Names[I] + '=' + Classes);
    end;
    if Order <> '' then Cfg.Insert(0, '.Order=' + Order);
  finally
    Vals.Free;
  end;
end;

{ a layout (PaletteLayout's text; '' none: Delphi 6's palette as its packages register it) written
  as Delphi 6's arrangement: each component as Delphi 6 wrote it, else "Unit.TClass" of its class;
  the components and pages of Delphi 6's that D6 Studio does not know - their packages not loaded
  here - stay where they were }
procedure TDesignHost.WritePaletteSettings(const Text: string);
var
  Lay, Old, New, Entries, Items, Pages: TStringList;
  I, K: Integer;
  Item: TPaletteItem;

  { Delphi 6's entry of the layout's name C }
  function EntryOf(const C: string): string;
  begin
    Result := Entries.Values[C];
    if Result <> '' then Exit;
    Item := FindItem(C);
    if SameText(C, FramesToolName) then Result := '.' + FramesToolName
    else if (Item <> nil) and (Item.ComponentClass <> nil) then
      Result := GetTypeData(PTypeInfo(Item.ComponentClass.ClassInfo))^.UnitName + '.' + C
    else Result := '.' + C;
  end;

  { a component of Delphi 6's that D6 Studio knows (the layout places it, or not) }
  function Known(const C: string): Boolean;
  begin
    Result := SameText(C, FramesToolName) or (FindItem(C) <> nil);
  end;

  { the layout's list Name (a page, or "<page>.Hidden") as Delphi 6's value, followed by the
    components of Delphi 6's list of that name that D6 Studio does not know }
  procedure AddPage(const Name: string);
  var
    J: Integer;
    Value: string;
    Items: TStringList;
  begin
    Value := '';
    Items := SplitLayout(Lay.Values[Name]);
    try
      for J := 0 to Items.Count - 1 do
        if Trim(Items[J]) <> '' then Value := Value + EntryOf(Trim(Items[J])) + ';';
    finally
      Items.Free;
    end;
    Items := PaletteEntries(Old.Values[Name]);
    try
      for J := 0 to Items.Count - 1 do
        if not Known(Items.Names[J]) then Value := Value + ValueFromIndex(Items, J) + ';';
    finally
      Items.Free;
    end;
    New.Add(Name + '=' + Value);
  end;

begin
  Lay := TStringList.Create;
  Old := TStringList.Create;
  New := TStringList.Create;
  Entries := TStringList.Create;    // "TClass=Unit.TClass" of Delphi 6's entries
  try
    if Text <> '' then
    begin
      Lay.Text := Text;
      ReadDelphiValues(PaletteKey, Old);
      for I := 0 to Old.Count - 1 do
      begin
        Items := PaletteEntries(ValueFromIndex(Old, I));
        try
          for K := 0 to Items.Count - 1 do
            if Entries.IndexOfName(Items.Names[K]) < 0 then Entries.Add(Items[K]);
        finally
          Items.Free;
        end;
      end;
      { the layout's pages in the order of its .Order (then any other it names), each followed by
        its hidden list }
      Pages := SplitLayout(Lay.Values['.Order']);
      try
        for I := 0 to Lay.Count - 1 do
          if (Lay.Names[I] <> '') and (Lay.Names[I][1] <> '.') and (LayoutHiddenPage(Lay.Names[I]) = '') and
            (Pages.IndexOf(Lay.Names[I]) < 0) then Pages.Add(Lay.Names[I]);
        for I := 0 to Pages.Count - 1 do
          if Trim(Pages[I]) <> '' then
          begin
            AddPage(Trim(Pages[I]));
            if Lay.IndexOfName(Trim(Pages[I]) + HiddenSuffix) >= 0 then AddPage(Trim(Pages[I]) + HiddenSuffix);
          end;
        { a hidden list of a page the layout does not otherwise name }
        for I := 0 to Lay.Count - 1 do
          if (LayoutHiddenPage(Lay.Names[I]) <> '') and (New.IndexOfName(Lay.Names[I]) < 0) then AddPage(Lay.Names[I]);
      finally
        Pages.Free;
      end;
      { Delphi 6's pages the layout does not name, as they were }
      for I := 0 to Old.Count - 1 do
        if New.IndexOfName(Old.Names[I]) < 0 then New.Add(Old[I]);
    end;
    WriteDelphiValues(PaletteKey, New);
  finally
    Entries.Free;
    New.Free;
    Old.Free;
    Lay.Free;
  end;
end;

function TDesignHost.PaletteLayout: string;
var
  I, J: Integer;
  P: TPalettePage;
  Order, Classes, Hidden: string;
begin
  Result := '';
  Order := '';
  for I := 0 to FPages.Count - 1 do
  begin
    P := TPalettePage(FPages[I]);
    Order := Order + P.Name + ';';
    Classes := '';
    { the components, not the templates on the page: a template would be written as the class of
      its first component, and the layout would move or hide that component }
    for J := 0 to P.Items.Count - 1 do
      if TPaletteItem(P.Items[J]).Template = '' then
        Classes := Classes + TPaletteItem(P.Items[J]).LayoutName + ';';
    Result := Result + P.Name + '=' + Classes + #13#10;
    Hidden := HiddenOn(P.Name);
    if Hidden <> '' then Result := Result + P.Name + HiddenSuffix + '=' + Hidden + #13#10;
  end;
  Result := '.Order=' + Order + #13#10 + Result;
end;

procedure TDesignHost.SetPaletteLayout(const Text: string);
begin
  WritePaletteSettings(Text);
  ArrangePalette;
  PaletteChanged;
end;

{ the pages and their components as Delphi 6's arrangement says }
procedure TDesignHost.ArrangePalette;
var
  Cfg: TStringList;
begin
  Cfg := TStringList.Create;
  try
    ReadPaletteSettings(Cfg);
    ArrangeFrom(Cfg);
  finally
    Cfg.Free;
  end;
end;

{ Environment Options | Palette | Default Pages: the arrangement without a layout of the user's
  - arranged so, read, and the user's made again; the settings and the views are not touched
  (they change only with OK) }
function TDesignHost.DefaultPaletteLayout: string;
var
  Empty: TStringList;
begin
  Empty := TStringList.Create;
  try
    ArrangeFrom(Empty);
    Result := PaletteLayout;
  finally
    Empty.Free;
    ArrangePalette;
    { the user's own pages were made again as new objects: whoever keeps pages lets go of them }
    PaletteChanged;
  end;
end;

{ the pages and their components as a layout says (lines "page=classes;", "page.Hidden=...",
  ".Order=pages;"); components it does not name stay on the page they were registered on,
  after the ones it names }
procedure TDesignHost.ArrangeFrom(Cfg: TStrings);
var
  Names: TStringList;
  I, J: Integer;
  Item: TPaletteItem;
  P: TPalettePage;
  Order: TList;
  Hidden: string;

  { a page the layout names: at the end, the order of the layout comes later }
  function PageOf(const AName: string): TPalettePage;
  begin
    Result := FindPage(AName);
    if Result <> nil then Exit;
    Result := TPalettePage.Create(AName);
    FPages.Add(Result);
  end;

begin
  Inc(FPaletteVersion);
  Order := TList.Create;
  try
    { every component back to its registered page, shown }
    for I := 0 to FPages.Count - 1 do TPalettePage(FPages[I]).Items.Clear;
    for I := 0 to FItems.Count - 1 do
    begin
      Item := TPaletteItem(FItems.Objects[I]);
      Item.Hidden := False;
      Item.Page := '';
    end;
    if Cfg.Count > 0 then
    begin
      { the pages of the layout in its order }
      Names := SplitLayout(Cfg.Values['.Order']);
      try
        for I := 0 to Names.Count - 1 do
          if Trim(Names[I]) <> '' then Order.Add(PageOf(Trim(Names[I])));
      finally
        Names.Free;
      end;
      for I := 0 to Cfg.Count - 1 do
      begin
        if (Cfg.Names[I] = '') or (Cfg.Names[I][1] = '.') then Continue;
        Names := SplitLayout(ValueFromIndex(Cfg, I));
        try
          Hidden := LayoutHiddenPage(Cfg.Names[I]);
          if Hidden <> '' then
          begin
            P := PageOf(Hidden);
            for J := 0 to Names.Count - 1 do
            begin
              Item := FindItem(Trim(Names[J]));
              if Item <> nil then
              begin
                Item.Page := P.Name;
                Item.Hidden := True;
              end;
            end;
          end
          else
          begin
            P := PageOf(Cfg.Names[I]);
            for J := 0 to Names.Count - 1 do
            begin
              Item := FindItem(Trim(Names[J]));
              if (Item <> nil) and (Item.Page = '') then
              begin
                Item.Page := P.Name;
                P.Items.Add(Item);
              end;
            end;
          end;
        finally
          Names.Free;
        end;
      end;
    end;
    { the component templates: on their pages }
    for I := 0 to FTemplates.Count - 1 do
    begin
      Item := TPaletteItem(FTemplates[I]);
      NeedPage(Item.RegPage).Items.Add(Item);
    end;
    { what the layout does not name: on its registered page - the Frames tool first there, its
      place in Delphi 6 }
    for I := 0 to FItems.Count - 1 do
    begin
      Item := TPaletteItem(FItems.Objects[I]);
      if Item.Page = '' then
      begin
        P := NeedPage(Item.RegPage);
        Item.Page := P.Name;
        if Item.IsFrames then P.Items.Insert(0, Item) else P.Items.Add(Item);
      end;
    end;
    { the page order: the layout's first, then the others as they were }
    for I := Order.Count - 1 downto 0 do
    begin
      FPages.Remove(Order[I]);
      FPages.Insert(0, Order[I]);
    end;
    { pages left empty that the layout does not keep go away - not one that has hidden components; a
      page the layout names only in its order (no components of its own) keeps no empty page }
    for I := FPages.Count - 1 downto 0 do
    begin
      P := TPalettePage(FPages[I]);
      if (P.Items.Count = 0) and ((Order.IndexOf(P) < 0) or (Cfg.IndexOfName(P.Name) < 0)) and
        (HiddenOn(P.Name) = '') then
      begin
        FPages.Delete(I);
        P.Free;
      end;
    end;
  finally
    Order.Free;
  end;
end;

procedure TDesignHost.AddNoIcon(const Classes: array of TComponentClass);
var
  I: Integer;
begin
  for I := Low(Classes) to High(Classes) do
    if Classes[I] <> nil then
      try
        RegisterClass(Classes[I]);
      except
      end;
end;

type
  TRegProc = procedure;
  TEnumCtx = record
    Host: TDesignHost;
    Module: HMODULE;
    Units: TStringList;
  end;
  PEnumCtx = ^TEnumCtx;

procedure PackageInfoProc(const Name: string; NameType: TNameType; Flags: Byte; Param: Pointer);
begin
  if NameType = ntContainsUnit then PEnumCtx(Param)^.Units.Add(Name);
end;

procedure TDesignHost.CallRegister(Module: HMODULE; const PackageName: string);
var
  Ctx: TEnumCtx;
  Flags, I, J: Integer;
  Mangled, U, Where: string;
  P: Pointer;
  Skip: Boolean;
begin
  Ctx.Host := Self;
  Ctx.Module := Module;
  Ctx.Units := TStringList.Create;
  try
    Flags := 0;
    GetPackageInfo(Module, @Ctx, Flags, PackageInfoProc);
    for I := 0 to Ctx.Units.Count - 1 do
    begin
      U := Ctx.Units[I];
      Skip := False;
      for J := Low(SkipUnits) to High(SkipUnits) do
        if SameText(U, SkipUnits[J]) then Skip := True;
      if Skip then Continue;
      Mangled := '@' + UpperCase(Copy(U, 1, 1)) + LowerCase(Copy(U, 2, MaxInt)) + '@Register$qqrv';
      P := GetProcAddress(Module, PChar(Mangled));
      if P = nil then Continue;
      Where := PackageName + ', ' + U + '.Register';
      HookDialogs;
      try
        try
          TRegProc(P);
        except
          on E: Exception do LogError(Where, 'failed (' + E.Message + ')', E);
        end;
      finally
        UnhookDialogs;
      end;
      if SuppressedDialogs > 0 then
        LogError(Where, 'showed a message box, which was suppressed: it may need Borland IDE services', nil);
    end;
  finally
    Ctx.Units.Free;
  end;
end;

function TDesignHost.FindPackage(const FileName: string): TPackageEntry;
var
  I: Integer;
begin
  for I := 0 to FPackages.Count - 1 do
  begin
    Result := TPackageEntry(FPackages[I]);
    if SameText(Result.FileName, FileName) then Exit;
  end;
  Result := nil;
end;

{ a new entry at the end of the package list }
function TDesignHost.AddEntry(const FileName, Description: string; Enabled: Boolean): TPackageEntry;
begin
  Result := TPackageEntry.Create;
  Result.FileName := FileName;
  Result.Description := Description;
  Result.Enabled := Enabled;
  FPackages.Add(Result);
end;

{ Maps the package, runs its initialisation and the Register procedures of its units. Every
  editor it registers belongs to the entry's editor group, so that it can be taken out again. }
function TDesignHost.LoadEntry(E: TPackageEntry): Boolean;
var
  Base, FileName: string;
  Deferred: Boolean;
  Seen: TStringList;
begin
  Result := False;
  FileName := E.FileName;
  E.Error := '';
  E.Module := 0;
  Base := ChangeFileExt(ExtractFileName(FileName), '');
  if not FileExists(FileName) then
  begin
    E.Error := 'File not found';
    LogError(Base, 'file not found: ' + FileName, nil);
    Exit;
  end;
  if Assigned(FOnLoading) then FOnLoading(FileName);
  { run-time packages that live next to the design package }
  AddToPath(ExtractFilePath(FileName));
  { IDE experts (as opposed to component packages) talk to the IDE while they initialise and
    register - they look for its main menu then -, and are recognised by their imports. Experts of
    the Open Tools API and of Delphi 1-3 (ExptIntf, ToolIntf: SdOtaLegacy) load once the main window
    is there, as Delphi 6 loads every design package after its main window: those in Delphi's Bin
    too - Borland's own (the Translation Environment's menu expert) and the ones installers put
    there (a vendor's menu built in a unit's initialization). The file is read for its imports only
    while the main window is not there. }
  E.Deferred := False;
  if not FIdeReady then
  begin
    Deferred := FileIdeImports(FileName) <> iiNone;
    if Deferred then
      Log(Base + ': IDE expert - loaded with the main window')
    else
    begin
      Seen := TStringList.Create;
      try
        Seen.CaseSensitive := False;
        Deferred := NeedsIdeExpert(FileName, Seen);
      finally
        Seen.Free;
      end;
      if Deferred then
        Log(Base + ': it requires an IDE expert - loaded with the main window');
    end;
    if Deferred then
    begin
      E.Deferred := True;
      Exit;
    end;
  end;
  try
    HookDialogs;
    try
      E.Module := SafeLoadLibrary(FileName);
      if E.Module = 0 then
        E.Error := SysErrorMessage(GetLastError)
      else
      begin
        { the package's editor group and module are current from before its units initialise
          until its Register procedures have run: what a unit's initialization registers (a custom
          module, a property editor, components) is the package's and goes when it is unloaded -
          not the run-time package its class lives in or the group of the package loaded before }
        FCurModule := E.Module;
        { the sample controls are two sets: C++Builder's (a C++ unit's, dclbcbsmp) and Delphi's
          (dclsmp, a Delphi 6 installed beside this build) - each offered in its own project }
        FCurLang := plAny;
        if Pos('bcbsmp', LowerCase(Base)) > 0 then FCurLang := plCpp
        else if SameText(Base, 'dclsmp' + DelphiLibSuffix) then FCurLang := plDelphi;
        E.Group := NewEditorGroup;
        try
          { UTF-8 mode: the package and the ones it brought along draw their text through the
            RTL's UTF-8 shims, as SysUtils.LoadPackage would set them (Utf8Mode) }
          InstallUtf8ShimsForModules;
          RedirectExeName;
          { its menus' drawing on the desktop goes off the screen (and that of what it brought along) }
          UIMenusOffDesktop;
          try
            InitializePackage(E.Module);
          finally
            { the IDE core, which this package may have brought along, has set its own }
            InstallIdeHooks;
          end;
        except
          on Ex: Exception do
          begin
            E.Error := Ex.Message;
            if IsDuplicateUnitError(Ex) then
            begin
              { refused before any of its units ran (a second copy of a run-time package that is
                loaded already, from another folder): nothing points into it, and kept it would
                stand in for that package when later ones are loaded }
              FreeLibrary(E.Module);
              E.Module := 0;
              FreeGroupOf(E, Base);
              E.Group := 0;
            end
            else
              { the module stays mapped on purpose: units that did initialise may have left
                pointers into it behind }
              LogError(Base, 'its initialization failed (' + Ex.Message + ')', Ex);
          end;
        end;
      end;
    finally
      UnhookDialogs;
    end;
    if E.Module = 0 then
      LogError(Base, 'cannot be loaded (' + E.Error + '): ' + FileName, nil);
    if (E.Module = 0) or (E.Error <> '') then Exit;
    CallRegister(E.Module, Base);
  finally
    FCurModule := 0;
    FCurLang := plAny;
  end;
  E.Loaded := True;
  Result := True;
  ForgetMissingBitmaps;
  ArrangePalette;                  // the user's palette layout (Environment Options | Palette)
  if DesignEnvironment <> nil then
    try
      DesignEnvironment.PackagesInstalled.Send(Self);
    except
      ReportCaughtError('design package ' + Base + ' installed, a listener');
    end;
  PaletteChanged;
  if Assigned(OtaPackageChanged) then OtaPackageChanged(FileName, True);
end;

procedure TDesignHost.LoadDeferredPackages;
var
  I: Integer;
  E: TPackageEntry;
begin
  FIdeReady := True;
  BeginPaletteUpdate;
  try
    for I := 0 to FPackages.Count - 1 do
    begin
      E := TPackageEntry(FPackages[I]);
      if E.Deferred and E.Enabled and not E.Loaded then LoadEntry(E);
    end;
  finally
    EndPaletteUpdate;
  end;
end;

procedure TDesignHost.BeginPaletteUpdate;
begin
  Inc(FPaletteBatch);
end;

procedure TDesignHost.EndPaletteUpdate;
begin
  if FPaletteBatch > 0 then Dec(FPaletteBatch);
  if (FPaletteBatch = 0) and FPaletteDirty then PaletteChanged;
end;

function TDesignHost.PaletteUpdating: Boolean;
begin
  Result := (FPaletteBatch > 0) and not FItemsGone;
end;

{ the palette changed: OnPaletteChanged - in a batch noted for one more at its end }
procedure TDesignHost.PaletteChanged(ItemsGone: Boolean = False);
begin
  FPaletteDirty := PaletteUpdating;
  FItemsGone := ItemsGone;
  try
    if Assigned(FOnPaletteChanged) then FOnPaletteChanged(Self);
  finally
    FItemsGone := False;
  end;
end;

type
  TRequireCtx = record
    Wanted: string;
    Found: Boolean;
  end;
  PRequireCtx = ^TRequireCtx;

procedure RequireInfoProc(const Name: string; NameType: TNameType; Flags: Byte; Param: Pointer);
begin
  if (NameType = ntRequiresPackage) and
    SameText(ChangeFileExt(ExtractFileName(Name), ''), PRequireCtx(Param)^.Wanted) then
    PRequireCtx(Param)^.Found := True;
end;

{ True when the loaded package Module was built on the package FileName. }
function PackageRequires(Module: HMODULE; const FileName: string): Boolean;
var
  Ctx: TRequireCtx;
  Flags: Integer;
begin
  Ctx.Wanted := ChangeFileExt(ExtractFileName(FileName), '');
  Ctx.Found := False;
  Flags := 0;
  try
    GetPackageInfo(Module, @Ctx, Flags, RequireInfoProc);
  except
  end;
  Result := Ctx.Found;
end;

{ C belongs to the package of module M: its code is there, or the package put it on the palette -
  a design package's components often live in a run-time package it requires, which goes with it }
function TDesignHost.ClassOfModule(C: TClass; M: HMODULE): Boolean;
var
  Item: TPaletteItem;
begin
  Result := HMODULE(FindClassHInstance(C)) = M;
  if not Result and (C <> nil) then
  begin
    Item := FindItem(C.ClassName);
    Result := (Item <> nil) and (Item.Module = M);
  end;
end;

{ '' when nothing that is open was made by the package; otherwise what uses it. }
function TDesignHost.PackageInUse(E: TPackageEntry): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FDesigners.Count - 1 do
  begin
    Result := DesignerUses(IDesigner(FDesigners[I]), E);
    if Result <> '' then Exit;
  end;
end;

function TDesignHost.DesignerUses(const D: IDesigner; E: TPackageEntry): string;
var
  J: Integer;
  Root, C: TComponent;
  M: TCustomModuleEntry;
begin
  Result := '';
  if (D = nil) or not E.Loaded or (E.Module = 0) then Exit;
  Root := D.Root;
  if Root = nil then Exit;
  { a custom module the package registered: its designer holds an instance of the class (the
    root class name is the class's then) }
  for J := 0 to FCustomModules.Count - 1 do
  begin
    M := TCustomModuleEntry(FCustomModules[J]);
    if (M.Module = E.Module) and SameText(M.BaseClass.ClassName, D.GetRootClassName) then
    begin
      Result := Format('%s is a %s module', [Root.Name, M.BaseClass.ClassName]);
      Exit;
    end;
  end;
  for J := 0 to Root.ComponentCount - 1 do
  begin
    C := Root.Components[J];
    if ClassOfModule(C.ClassType, E.Module) then
    begin
      Result := Format('%s uses %s (%s)', [Root.Name, C.ClassName, C.Name]);
      Exit;
    end;
  end;
end;

procedure TDesignHost.GetPackageComponents(E: TPackageEntry; List: TStrings);
begin
  List.Assign(PackageComponents(E));
end;

function TDesignHost.PackageComponents(E: TPackageEntry): TStrings;
var
  I: Integer;
  Item: TPaletteItem;
begin
  if E.Components = nil then E.Components := TStringList.Create
  else if E.Loaded and (E.ComponentsVersion = FPaletteVersion) and (E.ComponentsModule = E.Module) then
  begin
    Result := E.Components;
    Exit;
  end;
  E.Components.Clear;
  if E.Loaded then
    for I := 0 to FItems.Count - 1 do
    begin
      Item := TPaletteItem(FItems.Objects[I]);
      if Item.Module = E.Module then
        E.Components.AddObject(Item.ComponentClass.ClassName + '=' + Item.Page, TObject(Item.ComponentClass));
    end;
  E.ComponentsVersion := FPaletteVersion;
  E.ComponentsModule := E.Module;
  Result := E.Components;
end;

function TDesignHost.InstallReport(E: TPackageEntry): string;
var
  L: TStringList;
  I: Integer;
begin
  L := TStringList.Create;
  try
    GetPackageComponents(E, L);
    Result := Format('Package %s has been installed.', [E.FileName]);
    if L.Count = 0 then
      Result := Result + #13#10 + 'No new components were registered.'
    else
    begin
      Result := Result + #13#10 + 'The following new component(s) have been registered: ';
      for I := 0 to L.Count - 1 do
      begin
        if I > 0 then Result := Result + ', ';
        if I = 12 then
        begin
          Result := Result + '...';
          Break;
        end;
        Result := Result + L.Names[I];
      end;
      Result := Result + '.';
    end;
  finally
    L.Free;
  end;
end;

{ Takes a package out of the process: its design windows, its palette entries, its editors,
  then the code itself (finalization and FreeLibrary, which also releases the file). Refused
  while a form that is open contains one of its components or another package is built on it. }
function TDesignHost.UnloadEntry(E: TPackageEntry; var Error: string): Boolean;
var
  I: Integer;
  Item: TPaletteItem;
  Other: TPackageEntry;
  M: HMODULE;
  Base: string;
begin
  Result := True;
  Error := '';
  if not E.Loaded then Exit;
  Result := False;
  Base := ExtractFileName(E.FileName);
  Error := PackageInUse(E);
  if Error <> '' then
  begin
    Error := Format('%s cannot be removed: %s. Close the form first.', [Base, Error]);
    Exit;
  end;
  for I := 0 to FPackages.Count - 1 do
  begin
    Other := TPackageEntry(FPackages[I]);
    if (Other <> E) and Other.Loaded and PackageRequires(Other.Module, E.FileName) then
    begin
      Error := Format('%s cannot be removed: %s is built on it. Remove that package first.',
        [Base, ExtractFileName(Other.FileName)]);
      Exit;
    end;
  end;
  M := E.Module;
  if Assigned(FOnPackageUnloading) then FOnPackageUnloading(Self);
  if DesignEnvironment <> nil then
    try
      DesignEnvironment.PackagesUninstalling.Send(Self);
    except
      ReportCaughtError('design package ' + Base + ' uninstalling, a listener');
    end;
  { its design windows, before its palette and editors go }
  UIFreeModuleForms(M, 'design package ' + Base + ', its design window freed');
  { the component templates of its classes go along (their class goes) - while its palette items
    are there to tell its classes }
  for I := FTemplates.Count - 1 downto 0 do
  begin
    Item := TPaletteItem(FTemplates[I]);
    if not ClassOfModule(Item.ComponentClass, M) then Continue;
    FTemplates.Delete(I);
    RemovePaletteItem(Item);
  end;
  { palette }
  Inc(FPaletteVersion);
  for I := FItems.Count - 1 downto 0 do
  begin
    Item := TPaletteItem(FItems.Objects[I]);
    if Item.Module <> M then Continue;
    ForgetBitmap(FItems[I]);
    FItems.Delete(I);
    RemovePaletteItem(Item);
  end;
  { the palette must forget the items before the code goes away (the pages left empty go,
    unless the layout keeps them) }
  ArrangePalette;
  PaletteChanged(True);
  { property, component and selection editors of the package, its custom modules }
  FreeGroupOf(E, Base);
  for I := FCustomModules.Count - 1 downto 0 do
    if (TCustomModuleEntry(FCustomModules[I]).Module = M) or (TCustomModuleEntry(FCustomModules[I]).Group = E.Group) then
    begin
      TObject(FCustomModules[I]).Free;
      FCustomModules.Delete(I);
    end;
  { the Open Tools API lets go of the package's wizards, notifiers and key bindings }
  if Assigned(OtaPackageUnloading) then
    try
      OtaPackageUnloading(M);
    except
      on Ex: Exception do LogError(Base, 'its wizards were not released (' + Ex.Message + ')', Ex);
    end;
  { finalization sections, class registrations (module unload procedures), the module; then the
    windows that still lead into it }
  try
    UIUnloadModule(M, True);
  except
    on Ex: Exception do LogError(Base, 'its finalization failed while it was unloaded (' + Ex.Message + ')', Ex);
  end;
  E.Module := 0;
  E.Loaded := False;
  Result := True;
  if Assigned(FOnPackageUnloaded) then FOnPackageUnloaded(Self);
  if Assigned(OtaPackageChanged) then OtaPackageChanged(E.FileName, False);
end;

procedure TDesignHost.UnloadAtExit(Modules: TList);
var
  I: Integer;
  E: TPackageEntry;
  Err: string;
  Changed: procedure(const FileName: string; Loaded: Boolean);
begin
  if (Modules = nil) or (Modules.Count = 0) then Exit;
  FOnPaletteChanged := nil;
  FOnPackageUnloaded := nil;
  Changed := OtaPackageChanged;
  OtaPackageChanged := nil;
  try
    for I := FPackages.Count - 1 downto 0 do
    begin
      E := TPackageEntry(FPackages[I]);
      if not E.Loaded or (Modules.IndexOf(Pointer(E.Module)) < 0) then Continue;
      try
        { a refusal (a package another one still loaded is built on) is no error at exit }
        if not UnloadEntry(E, Err) then Log(Err);
      except
        on Ex: Exception do LogError(ExtractFileName(E.FileName), 'not unloaded at exit (' + Ex.Message + ')', Ex);
      end;
    end;
  finally
    OtaPackageChanged := Changed;
  end;
end;

function TDesignHost.InstallPackage(const FileName: string; var Error: string): TPackageEntry;
var
  I: Integer;
  Flags: Cardinal;
begin
  Error := '';
  Initialize;
  Result := FindPackage(FileName);
  if (Result <> nil) and not Result.BuiltIn then
  begin
    Result.Enabled := True;
    if not Result.Loaded and not LoadEntry(Result) then Error := Result.Error;
    Exit;
  end;
  if IsClxPackage(FileName) then
  begin
    Error := ExtractFileName(FileName) + ' is a CLX (Qt) package: this IDE designs VCL forms ' +
      'and cannot register its actions.';
    Result := nil;
    Exit;
  end;
  if IsSkippedPackage(FileName) then
  begin
    Error := ExtractFileName(FileName) + ' extends the Borland IDE itself and cannot work in D6 Studio.';
    Result := nil;
    Exit;
  end;
  { a package programs use, not the IDE: refused before it is loaded }
  if PackageFileFlags(FileName, Flags) and (Flags and pfRunOnly <> 0) and (Flags and pfDesignOnly = 0) then
  begin
    Error := 'It is a run-time only package ({$RUNONLY}): the IDE installs design-time packages.';
    Result := nil;
    Exit;
  end;
  Result := AddEntry(FileName, PackageDescription(FileName, ''), True);
  I := FRemovedPackages.IndexOf(FileName);
  if I >= 0 then FRemovedPackages.Delete(I);
  if not LoadEntry(Result) then
  begin
    { not a design package of this Delphi, or it needs something that is missing: forget it }
    Error := Result.Error;
    FPackages.Remove(Result);
    Result.Free;
    Result := nil;
  end;
end;

function TDesignHost.CloseFormsOf(E: TPackageEntry): Boolean;
begin
  Result := not Assigned(FOnClosePackageForms) or not E.Loaded or (PackageInUse(E) = '') or FOnClosePackageForms(E);
end;

function TDesignHost.RemovePackage(E: TPackageEntry; var Error: string): Boolean;
begin
  Error := '';
  Result := CloseFormsOf(E) and UnloadEntry(E, Error);
  if Result then
  begin
    FRemovedPackages.Add(E.FileName);
    FPackages.Remove(E);
    E.Free;
  end;
end;

function TDesignHost.EnablePackage(E: TPackageEntry; Enable: Boolean; var Error: string): Boolean;
begin
  Error := '';
  if Enable then
  begin
    Result := E.Loaded or LoadEntry(E);
    if not Result then Error := E.Error;
    E.Enabled := True;
  end
  else
  begin
    Result := CloseFormsOf(E) and UnloadEntry(E, Error);
    if Result then E.Enabled := False;
  end;
end;

{ The list is Delphi 6's (SdSettings.SettingsPackages): D6 Studio's packages, their states and
  descriptions, and the ones taken out are merged into it (WritePackages) - what Delphi 6's IDE or
  an installer changed in it meanwhile stays }
procedure TDesignHost.SavePackageList;
var
  I: Integer;
  E: TPackageEntry;
  Entries: TStringList;
  S: string;
begin
  Entries := TStringList.Create;
  try
    for I := 0 to FPackages.Count - 1 do
    begin
      E := TPackageEntry(FPackages[I]);
      if E.BuiltIn then Continue;
      S := E.FileName + '=' + E.Description;
      if not E.Enabled then S := '-' + S;
      Entries.Add(S);
    end;
    WritePackages(Entries, FRemovedPackages);
    FRemovedPackages.Clear;
  finally
    Entries.Free;
  end;
end;

{ The first start on a Delphi 6 without a package list: Borland's standard packages
  ("file=description") }
procedure TDesignHost.SeedPackages(Names: TStrings);
var
  I: Integer;
  FileName: string;
begin
  Names.Clear;
  Names.Add(DelphiBin + 'dclstd' + DelphiLibSuffix + '.bpl=Borland Standard Components');
  Names.Add(DelphiBin + 'dcldb' + DelphiLibSuffix + '.bpl=Borland Database Components');
  Names.Add(DelphiBin + 'dclsmp' + DelphiLibSuffix + '.bpl=Borland Sample Components');
  for I := Names.Count - 1 downto 0 do
  begin
    FileName := ExpandDelphiMacros(Names.Names[I]);
    if IsSkippedPackage(FileName) or IsClxPackage(FileName) then Names.Delete(I)
    else Names[I] := FileName + '=' + ValueFromIndex(Names, I);
  end;
end;

procedure TDesignHost.LoadInstalledPackages;
var
  Names: TStringList;
  I: Integer;
  FileName: string;
  E: TPackageEntry;
  Enabled: Boolean;
begin
  Initialize;
  { Delphi's VCL designer package: the Menu Designer and its component and property editors.
    It belongs to the designer and is not part of the list the user manages. }
  FileName := DelphiBin + 'vcldesigner' + DelphiLibSuffix + '.bpl';
  if FileExists(FileName) and (FindPackage(FileName) = nil) then
  begin
    E := AddEntry(FileName, 'Delphi VCL Designer', True);
    E.BuiltIn := True;
    LoadEntry(E);
  end;
  Names := TStringList.Create;
  BeginPaletteUpdate;
  try
    { "file=description", a leading '-' when disabled }
    if not SettingsPackages(Names) then
      SeedPackages(Names);
    { the standard package first: other packages depend on its registrations }
    for I := 0 to Names.Count - 1 do
      if Pos('dclstd' + DelphiLibSuffix, LowerCase(Names.Names[I])) > 0 then
      begin
        Names.Move(I, 0);
        Break;
      end;
    for I := 0 to Names.Count - 1 do
    begin
      FileName := Names.Names[I];
      if FileName = '' then Continue;
      Enabled := FileName[1] <> '-';
      if not Enabled then Delete(FileName, 1, 1);
      if IsClxPackage(FileName) then
      begin
        { in Delphi's list, but this IDE designs VCL forms: its registration would raise }
        Log(ExtractFileName(FileName) + ': a CLX package, not loaded');
        Continue;
      end;
      if FindPackage(FileName) <> nil then Continue;
      E := AddEntry(FileName, ValueFromIndex(Names, I), Enabled);
      if Enabled then LoadEntry(E);
    end;
  finally
    EndPaletteUpdate;
    Names.Free;
  end;
end;

{ a Delphi 6 installed beside this build: the sample components its Bin holds (TCalendar,
  TColorGrid, TGauge, TDirectoryOutline ...), which a Delphi project opened here designs with. A
  C++Builder project gets C++Builder's own samples instead (TPaletteItem.Offered): the same page,
  the classes of the project language only. Loaded once; a package that cannot load is logged and
  the project keeps what the palette has. }
procedure TDesignHost.EnsureDelphiSamples;
{$IFDEF RAD6}
var
  Dir, FileName: string;
  E: TPackageEntry;
begin
  Dir := InstalledDelphi6;
  if Dir = '' then Exit;
  FileName := Dir + 'Bin\dclsmp' + DelphiLibSuffix + '.bpl';
  if not FileExists(FileName) or (FindPackage(FileName) <> nil) then Exit;
  BeginPaletteUpdate;
  try
    E := AddEntry(FileName, 'Delphi Sample Components', True);
    E.BuiltIn := True;
    LoadEntry(E);
  finally
    EndPaletteUpdate;
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

{ the active project changed its language: the palette offers the sample components of Delphi
  projects or of C++Builder ones (TPaletteItem.Offered), and a Delphi project brings Delphi's
  samples in, once (EnsureDelphiSamples) }
procedure TDesignHost.SetProjectKind(Cpp: Boolean);
begin
  if CppProject = Cpp then Exit;
  CppProject := Cpp;
  if not Cpp then EnsureDelphiSamples;
  PaletteChanged;
end;

function TDesignHost.GetPage(Index: Integer): TPalettePage;
begin
  Result := TPalettePage(FPages[Index]);
end;

function TDesignHost.GetPackage(Index: Integer): TPackageEntry;
begin
  Result := TPackageEntry(FPackages[Index]);
end;

function TDesignHost.PageCount: Integer;
begin
  Result := FPages.Count;
end;

function TDesignHost.PackageCount: Integer;
begin
  Result := FPackages.Count;
end;

function TDesignHost.FindItem(const AClassName: string): TPaletteItem;
var
  I: Integer;
begin
  I := FItems.IndexOf(AClassName);
  if I >= 0 then Result := TPaletteItem(FItems.Objects[I]) else Result := nil;
end;

function TDesignHost.FindComponentClass(const AClassName: string): TComponentClass;
var
  Item: TPaletteItem;
  C: TPersistentClass;
begin
  Result := nil;
  Item := FindItem(AClassName);
  { the Frames tool is no class of that name; a class of another group (CLX's) is no component of
    a VCL form }
  if (Item <> nil) and not Item.IsFrames and Item.InFormGroup then
  begin
    Result := Item.ComponentClass;
    Exit;
  end;
  C := GetClass(AClassName);
  if (C <> nil) and C.InheritsFrom(TComponent) and ClassInFormGroup(C) then Result := TComponentClass(C);
end;

{ the palette bitmap of a component without one of its own: a component's icon }
function LoadDefaultComponentBitmap: TBitmap;
begin
  Result := IconTile(iiNonVisual, 24, clWindow);
end;

const
  FramesBitmapModule = CoreIdePackage;
  FramesBitmapName = 'NESTEDFRAME';

{ The Frames tool's image as Delphi 6 shows it: its bitmap in the installed Delphi 6's IDE
  package, read as the components' images are read from their packages - from the module when it
  is loaded, else from its file as data (nil: not there) }
function LoadDelphiFramesBitmap: TBitmap;
var
  M: HMODULE;
  H: HBITMAP;
  Loaded: Boolean;
begin
  Result := nil;
  M := GetModuleHandle(FramesBitmapModule);
  Loaded := M = 0;
  if Loaded then M := LoadLibraryEx(PChar(DelphiBin + FramesBitmapModule), 0, LOAD_LIBRARY_AS_DATAFILE);
  if M = 0 then Exit;
  try
    if FindResource(M, FramesBitmapName, RT_BITMAP) = 0 then Exit;
    H := LoadBitmap(M, FramesBitmapName);
    if H = 0 then Exit;
    Result := TBitmap.Create;
    Result.Handle := H;
    Result.Transparent := True;
    Result.TransparentMode := tmAuto;      // bottom-left pixel, the Delphi convention
  finally
    if Loaded then FreeLibrary(M);
  end;
end;

{ Delphi 6's Frames tool on the Standard page (ArrangeFrom puts it first there unless the layout
  says otherwise), with Delphi 6's image of it - the icon iiFrameTool when that is not there }
procedure TDesignHost.AddFramesItem;
var
  Item: TPaletteItem;
begin
  if FindItem(FramesToolName) <> nil then Exit;
  Item := TPaletteItem.Create;
  Item.ComponentClass := TFrame;
  Item.Caption := FramesToolName;
  Item.IsFrames := True;
  Item.Page := 'Standard';
  Item.RegPage := Item.Page;
  Item.Bitmap := LoadDelphiFramesBitmap;
  if Item.Bitmap = nil then Item.Bitmap := IconTile(iiFrameTool, 24, clWindow);
  Inc(FPaletteVersion);
  FItems.AddObject(FramesToolName, Item);
  NeedPage(Item.Page).Items.Insert(0, Item);
end;

{ As Delphi 6: the bitmap named after the class - in the module that registered it, or in any
  loaded package -, else the nearest ancestor's the same way; an ancestor TCustomX without one
  also lends TX's (TCustomImageList: TImageList's), as the published class of a VCL base has the
  image its descendants resemble; a class none of whose ancestors has one shows the default
  component image }
function TDesignHost.ComponentBitmap(AClass: TClass): TBitmap;
const
  CustomPrefix = 'TCustom';
var
  I: Integer;
  ResName, CName: string;
  H: HBITMAP;
  C: TClass;
  Item: TPaletteItem;

  function TryModule(Module: HMODULE): Boolean;
  begin
    Result := False;
    if Module = 0 then Exit;
    if FindResource(Module, PChar(ResName), RT_BITMAP) = 0 then Exit;
    H := LoadBitmap(Module, PChar(ResName));
    Result := H <> 0;
  end;

  function TryName(AOwner: TClass; const AName: string): Boolean;
  var
    J: Integer;
    M: HMODULE;
  begin
    ResName := UpperCase(AName);
    Item := FindItem(AName);
    Result := (Item <> nil) and TryModule(Item.Module);
    if not Result and (AOwner <> nil) then
    begin
      { a design package's components often live in the run-time package it requires, and
        their images are there: the samples' in bcbsmp60.bpl, FastNet's in nmfast60.bpl }
      M := HMODULE(FindClassHInstance(AOwner));
      if (M <> 0) and ((Item = nil) or (M <> Item.Module)) then Result := TryModule(M);
    end;
    if not Result then
      for J := 0 to FPackages.Count - 1 do
        if TryModule(TPackageEntry(FPackages[J]).Module) then Break;
    Result := H <> 0;
  end;

begin
  Result := nil;
  if AClass = nil then Exit;
  I := FBitmaps.IndexOf(AClass.ClassName);
  if I >= 0 then
    Result := TBitmap(FBitmaps.Objects[I])        // nil: looked for before, in vain
  else
  begin
    H := 0;
    { each class its own TBitmap, also when it is an ancestor's image: ForgetBitmap frees it }
    C := AClass;
    while (H = 0) and (C <> nil) and (C <> TComponent) do
    begin
      CName := C.ClassName;
      if not TryName(C, CName) and (Length(CName) > Length(CustomPrefix))
        and SameText(Copy(CName, 1, Length(CustomPrefix)), CustomPrefix) then
        TryName(C, 'T' + Copy(CName, Length(CustomPrefix) + 1, MaxInt));
      C := C.ClassParent;
    end;
    if H <> 0 then
    begin
      Result := TBitmap.Create;
      Result.Handle := H;
      Result.Transparent := True;
      Result.TransparentMode := tmAuto;      // bottom-left pixel, the Delphi convention
    end;
    { a miss is noted too - every paint of a tile asks - until another package is loaded
      (ForgetMissingBitmaps) }
    FBitmaps.AddObject(AClass.ClassName, Result);
  end;
  if Result = nil then
  begin
    { the shared default image }
    if FDefaultBitmap = nil then FDefaultBitmap := LoadDefaultComponentBitmap;
    Result := FDefaultBitmap;
  end;
end;

function TDesignHost.ItemBitmap(Item: TPaletteItem): TBitmap;
begin
  if Item.Bitmap <> nil then Result := Item.Bitmap else Result := ComponentBitmap(Item.ComponentClass);
end;

{ the classes noted without a bitmap: a package loaded now may have one for them }
procedure TDesignHost.ForgetMissingBitmaps;
var
  I: Integer;
begin
  for I := FBitmaps.Count - 1 downto 0 do
    if FBitmaps.Objects[I] = nil then FBitmaps.Delete(I);
end;

procedure TDesignHost.ForgetBitmap(const AClassName: string);
var
  K: Integer;
begin
  K := FBitmaps.IndexOf(AClassName);
  if K < 0 then Exit;
  FBitmaps.Objects[K].Free;
  FBitmaps.Delete(K);
end;

procedure TDesignHost.SyncDesignWindows;
begin
  if Assigned(FOnSyncDesignWindows) then FOnSyncDesignWindows(Self);
end;

{ --- design notifications --- }

procedure TDesignHost.AddNotification(const N: IDesignNotification);
begin
  if FNotifications.IndexOf(N) < 0 then FNotifications.Add(N);
end;

procedure TDesignHost.RemoveNotification(const N: IDesignNotification);
begin
  FNotifications.Remove(N);
end;

procedure TDesignHost.NotifyItemDeleted(const D: IDesigner; Item: TPersistent);
begin
  Broadcast(FNotifications, nkItemDeleted, D, Item, nil);
end;

procedure TDesignHost.NotifyItemInserted(const D: IDesigner; Item: TPersistent);
begin
  Broadcast(FNotifications, nkItemInserted, D, Item, nil);
end;

procedure TDesignHost.NotifyItemsModified(const D: IDesigner);
begin
  Broadcast(FNotifications, nkItemsModified, D, nil, nil);
end;

procedure TDesignHost.NotifySelectionChanged(const D: IDesigner; const Sel: IDesignerSelections);
begin
  Broadcast(FNotifications, nkSelectionChanged, D, nil, Sel);
end;

procedure TDesignHost.NotifyDesignerOpened(const D: IDesigner);
begin
  if FDesigners.IndexOf(D) < 0 then FDesigners.Add(D);
  Broadcast(FNotifications, nkDesignerOpened, D, nil, nil);
end;

procedure TDesignHost.NotifyDesignerClosed(const D: IDesigner);
begin
  FDesigners.Remove(D);
  Broadcast(FNotifications, nkDesignerClosed, D, nil, nil);
end;

{ the package registering now (its Register: FCurModule), else the base class's own module }
procedure TDesignHost.AddCustomModule(Group: Integer; ComponentBaseClass: TComponentClass);
var
  E: TCustomModuleEntry;
begin
  if ComponentBaseClass = nil then Exit;
  E := TCustomModuleEntry.Create;
  E.BaseClass := ComponentBaseClass;
  E.Group := Group;
  if FCurModule <> 0 then E.Module := FCurModule
  else E.Module := FindClassHInstance(ComponentBaseClass);
  FCustomModules.Add(E);
end;

function TDesignHost.CustomModuleClass(const AClassName: string): TComponentClass;
var
  I: Integer;
begin
  for I := FCustomModules.Count - 1 downto 0 do
  begin
    Result := TCustomModuleEntry(FCustomModules[I]).BaseClass;
    if SameText(Result.ClassName, AClassName) then Exit;
  end;
  Result := nil;
end;

initialization
  DesignHost := TDesignHost.Create;

finalization
  { packages stay loaded until the process ends; see SdMain for the shutdown sequence }
  FreeAndNil(DesignHost);
  FreeAndNil(PaletteOnly);

end.