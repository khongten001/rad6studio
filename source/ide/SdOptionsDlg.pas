{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdOptionsDlg;

{ D6 Studio - Tools | Environment Options, Editor Options, Debugger Options, Formatter Options:
  one dialog, as RAD Studio's Tools | Options: a tree of every page on the left, the page on the
  right, OK and Cancel in the band at its foot. Its four
  sections are frames: SdEnvOptionsFrame, SdEditorOptionsFrame, SdDebuggerOptionsFrame,
  SdFormatterFrame - a page control whose pages have no tabs (TPlainPages: no frame either), and
  what belongs to all of a section's pages in a footer below them (Integrated debugging, the
  Formatter's presets and Preview). Every page is laid out on one grid, the size of PageArea
  (LayoutSection). A section is made when it is first needed - shown, or
  opened in the tree -: a frame loads in a few hundred milliseconds (its colour boxes make their
  windows while it loads), so the dialog opens as fast as one section; only a section that was
  made is saved.
  Project | Options is this dialog too, with one section, SdProjOptionsFrame, its pages the
  tree's nodes: ExecuteProject. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ComCtrls, ExtCtrls,
  SdProject, SdHelp;

type
  { the sections of Tools | Options, and Project | Options }
  TOptionsSection = (osEnvironment, osEditor, osDebugger, osFormatter, osProject);

  { the Options dialog's tree of pages, the same for Tools | Options and Project | Options. A container - a section's
    node, or a group's that a page's caption 'Group\Page' asks for - holds no page: chosen, it opens and shows its first
    page; a group is closed until it is chosen or opened. A page's node holds its sheet. The top nodes show their buttons only when one of
    them is a container. Owned by the tree }
  TOptionsTree = class(TComponent)
  private
    FTree: TTreeView;
  public
    constructor CreateFor(Tree: TTreeView);
    { a container under Parent (nil: at the top); Later: its pages come when it is first opened }
    function AddContainer(Parent: TTreeNode; const Text: string; Later: Boolean): TTreeNode;
    { Sheet's node under Parent - under its group's when its caption names one -, its text the page's own name }
    procedure AddPage(Parent: TTreeNode; Sheet: TTabSheet);
    { a page's node (nil: not in the tree) }
    function NodeOf(Sheet: TTabSheet): TTreeNode;
    { the page Node shows: its own, a container's first one (nil: none there yet) }
    function SheetOf(Node: TTreeNode): TTabSheet;
    function IsContainer(Node: TTreeNode): Boolean;
    procedure ShowButtons;
  end;

  TOptionsDlg = class(TForm, ISdHelpKey)
    pnlTree: TPanel;
    PageTree: TTreeView;
    lnTree: TShape;
    pnlTitle: TPanel;
    lblSection: TLabel;
    lblPage: TLabel;
    lnTitle: TShape;
    PageArea: TPanel;
    pnlFooter: TPanel;
    lnFooter: TShape;
    btnOK: TButton;
    btnCancel: TButton;
    btnHelp: TButton;
    procedure FormCreate(Sender: TObject);
    procedure PageTreeChange(Sender: TObject; Node: TTreeNode);
    procedure PageTreeExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
  private
    FFrames: array[TOptionsSection] of TCustomFrame;   // nil: the section is not made yet
    FRoots: array[TOptionsSection] of TTreeNode;      // nil: its pages are the tree's top nodes
    FPages: TOptionsTree;
    FShown: TOptionsSection;
    FAnyShown: Boolean;
    FReady: Boolean;
    FProject: TSdProject;                // Project | Options: the project and its source
    FDprSource: string;
    function Section(S: TOptionsSection): TCustomFrame;
    function NodeSection(Node: TTreeNode): TOptionsSection;
    procedure Grow(W, H: Integer);
    procedure ShowPage(S: TOptionsSection; Sheet: TTabSheet);
    procedure Choose(S: TOptionsSection; Page: Integer);
    procedure FocusSetting(S: TOptionsSection);
    procedure SaveSections;
    { F1 (SdHelp): the page shown - its frame's class and its sheet's name }
    function HelpKey: string;
  public
    { Section, Page: the page shown first - an index of the section's pages (SdDialogs'
      EnvOptionsPalettePage ...) }
    class function Execute(AOwner: TComponent; Section: TOptionsSection; Page: Integer = 0): Boolean;
    { Project | Options of Project (nil: the default options), DprSource its source - changed on OK;
      Page: the page shown first (TProjOptionsFrame.LoadOptions). Packages | Edit sets
      SdProjOptionsFrame.PackageToEdit and cancels. }
    class function ExecuteProject(AOwner: TComponent; Project: TSdProject; Page: Integer;
      var DprSource: string): Boolean;
  end;

{ test support (writedlg env | editor | debugger | formatter | project): a section's frame laid out for
  the UI font and for the size of the dialog's pages, in a dialog made for that (UILayoutPass);
  the caller frees Dialog (the frame with it). nil: no section of that name. }
function LayoutSection(const Name: string; out Dialog: TForm): TCustomFrame;

{ the names of a section's pages, in the order of its pages (the Page of Execute / ExecuteProject),
  read from its frame's form resource: the frame is not made. Settings (nil: not wanted) gets the
  settings on the pages - the captions of their check boxes, radio buttons, group boxes and of the
  labels of a box -, each with its page's index as its object, and Controls the name of the control
  each one gives the keyboard to (OptionsFocusControl) }
procedure OptionsPageNames(S: TOptionsSection; Names: TStrings; Settings: TStrings = nil;
  Controls: TStrings = nil);

const
  SectionCaptions: array[TOptionsSection] of string = ('Environment Options', 'Editor Options',
    'Debugger Options', 'Formatter Options', 'Project Options');

var
  { a control of the section the next Options dialog opens at (its name in the section's frame, from
    OptionsPageNames' Controls): it gets the keyboard; the dialog clears it }
  OptionsFocusControl: string;

implementation

{$R *.dfm}

uses
  Math, CommCtrl, Menus, StrUtils, SdUI, SdEncoding, SdEnvOptionsFrame, SdEditorOptionsFrame, SdDebuggerOptionsFrame,
  SdFormatterFrame, SdProjOptionsFrame;

const
  { the names of the test command writedlg }
  SectionKeys: array[TOptionsSection] of string = ('env', 'editor', 'debugger', 'formatter', 'project');
  SectionClasses: array[TOptionsSection] of TWinControlClass = (TEnvOptionsFrame,
    TEditorOptionsFrame, TDebuggerOptionsFrame, TFormatterFrame, TProjOptionsFrame);

type
  TColorBoxAccess = class(TCustomColorBox);   // PopulateList

  { a section's page control without tabs and frame: its pages fill it, and what they ask their
    parent to paint under their controls - the theme's body of a tab otherwise
    (DrawThemeParentBackground: WM_ERASEBKGND, then WM_PRINTCLIENT) - is the dialogs' body colour (clWindow) }
  TPlainPages = class(TUIWindowHook)
  protected
    procedure Hook(var Message: TMessage); override;
  end;

procedure TPlainPages.Hook(var Message: TMessage);
var
  PS: TPaintStruct;
  DC: HDC;
  R: TRect;
begin
  case Message.Msg of
    TCM_ADJUSTRECT:
      if Message.WParam = 0 then
      begin
        { the pages' area is the whole control: the client rectangle as it came (the VCL adds
          2 px above the pages of a page control with its tabs on top: taken off here) }
        Dec(PRect(Message.LParam)^.Top, 2);
        Exit;
      end;
    WM_ERASEBKGND:
      begin
        Message.Result := 1;          // the page shown covers it
        Exit;
      end;
    WM_PRINTCLIENT:
      begin
        GetClientRect(FControl.Handle, R);
        UIFill(HDC(Message.WParam), R, clWindow);
        Message.Result := 0;
        Exit;
      end;
    WM_PAINT:
      begin
        { what no page covers (nothing while one is shown: the pages are clipped away) }
        DC := HDC(Message.WParam);
        if DC = 0 then DC := BeginPaint(FControl.Handle, PS);
        GetClientRect(FControl.Handle, R);
        UIFill(DC, R, clWindow);
        if Message.WParam = 0 then EndPaint(FControl.Handle, PS);
        Message.Result := 0;
        Exit;
      end;
  end;
  FOldProc(Message);
end;

function PagesOf(F: TCustomFrame): TPageControl;
begin
  Result := F.FindComponent('PageControl') as TPageControl;
end;

{ a page's caption 'Group\Page' puts it under a node Group of its section (GroupOf), the page's own name after the last \
  (PageOf); its title shows both (PageTitle) }
function GroupOf(const Caption: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Length(Caption) downto 1 do
    if Caption[I] = '\' then
    begin
      Result := Copy(Caption, 1, I - 1);
      Exit;
    end;
end;

function PageOf(const Caption: string): string;
var
  G: string;
begin
  G := GroupOf(Caption);
  if G = '' then Result := Caption else Result := Copy(Caption, Length(G) + 2, MaxInt);
end;

function PageTitle(const Caption: string): string;
begin
  Result := UIPathText(GroupOf(StripHotkey(Caption)), PageOf(StripHotkey(Caption)));
end;

{ ---- TOptionsTree ---- }

constructor TOptionsTree.CreateFor(Tree: TTreeView);
begin
  inherited Create(Tree);
  FTree := Tree;
end;

function TOptionsTree.AddContainer(Parent: TTreeNode; const Text: string; Later: Boolean): TTreeNode;
begin
  Result := FTree.Items.AddChild(Parent, Text);
  Result.HasChildren := Later;
end;

procedure TOptionsTree.AddPage(Parent: TTreeNode; Sheet: TTabSheet);
var
  G: string;
  Under: TTreeNode;
begin
  G := GroupOf(StripHotkey(Sheet.Caption));
  Under := Parent;
  if G <> '' then
  begin
    if Parent = nil then Under := FTree.Items.GetFirstNode else Under := Parent.getFirstChild;
    while (Under <> nil) and not (IsContainer(Under) and (Under.Text = G)) do Under := Under.getNextSibling;
    if Under = nil then Under := AddContainer(Parent, G, False);
  end;
  FTree.Items.AddChildObject(Under, PageOf(StripHotkey(Sheet.Caption)), Sheet);
end;

function TOptionsTree.NodeOf(Sheet: TTabSheet): TTreeNode;
begin
  Result := FTree.Items.GetFirstNode;
  while (Result <> nil) and ((Sheet = nil) or (Result.Data <> Sheet)) do Result := Result.GetNext;
end;

function TOptionsTree.SheetOf(Node: TTreeNode): TTabSheet;
begin
  while (Node <> nil) and IsContainer(Node) do Node := Node.getFirstChild;
  if Node = nil then Result := nil else Result := TTabSheet(Node.Data);
end;

function TOptionsTree.IsContainer(Node: TTreeNode): Boolean;
begin
  Result := Node.Data = nil;
end;

procedure TOptionsTree.ShowButtons;
var
  N: TTreeNode;
  Any: Boolean;
begin
  Any := False;
  N := FTree.Items.GetFirstNode;
  while N <> nil do
  begin
    if N.HasChildren then Any := True;
    N := N.getNextSibling;
  end;
  FTree.ShowRoot := Any;
end;

{ The frame's form resource as text: its PageControl's tab sheets are the objects one level below
  it, each sheet's Caption a line one level below the sheet (Delphi's form text indents a level by
  two spaces). TTabSheet does not store PageIndex: the sheets come in the pages' order. The controls
  on a sheet are the objects below it at any level; an object's properties are the lines one level
  below it that come before its first child or its end. }
procedure OptionsPageNames(S: TOptionsSection; Names, Settings, Controls: TStrings);
var
  Res: TResourceStream;
  Txt: TStringStream;
  Lines, Seen: TStringList;
  I, Level, Sheet, Sheets, Obj, P: Integer;
  Line, T, Caption: string;
  InSheet, IsObject: Boolean;
  { the control whose properties are being read (Obj: its level, -1 none) }
  ObjName, ObjClass, ObjCaption, ObjFocus: string;
  ObjHidden: Boolean;

  function Indent(const L: string): Integer;
  begin
    Result := 0;
    while (Result < Length(L)) and (L[Result + 1] = ' ') do Inc(Result);
  end;

  { what a property line gives after its = }
  function Value(const L: string): string;
  begin
    Result := Trim(Copy(L, Pos('=', L) + 1, MaxInt));
  end;

  { the string a Caption line gives: its literal decoded as Delphi's parser decodes it }
  function CaptionValue(const L: string): string;
  var
    V: TStringStream;
    P: TParser;
  begin
    Result := '';
    V := TStringStream.Create(Value(L));
    try
      P := TParser.Create(V);
      try
        if P.Token = toString then Result := P.TokenString;
      finally
        P.Free;
      end;
    finally
      V.Free;
    end;
  end;

  procedure AddSheet;
  begin
    if InSheet and (Names <> nil) then Names.Add(PageTitle(Caption));
    InSheet := False;
  end;

  { the control read, a setting when it is one: a check box, a radio button, a group box, or a label
    of a box (its FocusControl) or that asks for a value (its caption ends with a colon); hidden ones
    and those without a caption are not }
  procedure AddSetting;
  var
    Text, Target, Key: string;
  begin
    if (Obj < 0) or (Settings = nil) or ObjHidden then Exit;
    Text := Trim(StripHotkey(ObjCaption));
    Target := ObjName;
    if SameText(ObjClass, 'TLabel') then
    begin
      if ObjFocus <> '' then Target := ObjFocus
      else if not AnsiEndsStr(':', Text) then Exit;
    end
    else if not (SameText(ObjClass, 'TCheckBox') or SameText(ObjClass, 'TRadioButton') or
      SameText(ObjClass, 'TGroupBox')) then Exit;
    while (Text <> '') and (Text[Length(Text)] in [':', '.']) do Delete(Text, Length(Text), 1);
    Text := Trim(Text);
    { once a page: Formatter's pages repeat their captions in each group }
    Key := IntToStr(Sheet) + #9 + Text;
    if (Text = '') or (Seen.IndexOf(Key) >= 0) then Exit;
    Seen.Add(Key);
    Settings.AddObject(Text, TObject(Sheet));
    if Controls <> nil then Controls.Add(Target);
  end;

begin
  if Names <> nil then Names.Clear;
  if Settings <> nil then Settings.Clear;
  if Controls <> nil then Controls.Clear;
  Lines := TStringList.Create;
  Seen := TStringList.Create;
  try
    Seen.Sorted := True;
    Seen.CaseSensitive := False;
    Res := TResourceStream.Create(FindResourceHInstance(FindClassHInstance(SectionClasses[S])),
      UpperCase(SectionClasses[S].ClassName), RT_RCDATA);
    try
      Txt := TStringStream.Create('');
      try
        ObjectBinaryToText(Res, Txt);
        Lines.Text := Txt.DataString;
      finally
        Txt.Free;
      end;
    finally
      Res.Free;
    end;
    Level := -1;
    InSheet := False;
    Sheet := -1;
    Sheets := 0;
    Obj := -1;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      T := Trim(Line);
      if Level < 0 then
      begin
        if SameText(T, 'object PageControl: TPageControl') then Level := Indent(Line);
        Continue;
      end;
      IsObject := AnsiStartsText('object ', T);
      { an object or an end: the properties of the control read before it are complete }
      if IsObject or AnsiStartsText('inherited ', T) or AnsiStartsText('inline ', T) or SameText(T, 'end') then
      begin
        AddSetting;
        Obj := -1;
      end;
      if Indent(Line) = Level then Break;                  // the PageControl's end
      if Indent(Line) = Level + 2 then
      begin
        if IsObject then
        begin
          AddSheet;
          InSheet := AnsiEndsText(': TTabSheet', T);
          Caption := '';
          if InSheet then
          begin
            Sheet := Sheets;
            Inc(Sheets);
          end;
        end;
      end
      else if not InSheet then
        Continue
      else if IsObject then
      begin
        { "object Name: TClass" }
        Obj := Indent(Line);
        ObjName := Trim(Copy(T, 8, MaxInt));
        P := Pos(':', ObjName);
        ObjClass := Trim(Copy(ObjName, P + 1, MaxInt));
        ObjName := Trim(Copy(ObjName, 1, P - 1));
        ObjCaption := '';
        ObjFocus := '';
        ObjHidden := False;
      end
      else if Obj >= 0 then
      begin
        if Indent(Line) <> Obj + 2 then Continue;
        if AnsiStartsText('Caption = ', T) then ObjCaption := CaptionValue(Line)
        else if AnsiStartsText('FocusControl = ', T) then ObjFocus := Value(Line)
        else if SameText(T, 'Visible = False') then ObjHidden := True;
      end
      else if (Indent(Line) = Level + 4) and AnsiStartsText('Caption = ', T) then
        Caption := CaptionValue(Line);
    end;
    AddSheet;
  finally
    Seen.Free;
    Lines.Free;
  end;
end;

{ a section's frame in Host, hidden, its pages plain. A frame loads its .dfm in its constructor,
  before it has a parent, and some of its controls make their windows meanwhile (the colour boxes
  of Editor Options' Color page: in the Application's window, TCustomFrame.CreateParams); when it gets its
  parent, TCustomFrame.SetParent destroys them all. Most controls keep what they had (a combo box
  its items and index, a list view its items) and get their windows again when they are shown. A
  colour box would take back the item it had, not a colour the section sets meanwhile - every
  colour box showed Black -: it is told to fill its list again (PopulateList without a window),
  and that applies the colour set when its window comes. Making their windows again at once cost
  Editor Options a quarter of a second. All (the test command writedlg): every window that was there made
  again - a combo box writes its ItemHeight from its window. Then the flicker measures
  (UIReduceFlicker). }
function MakeFrame(S: TOptionsSection; Host: TWinControl; All: Boolean): TCustomFrame;
var
  Made: TList;
  P: TPageControl;
  I: Integer;

  { the controls in C that have their windows (All) or its colour boxes that have, parents first }
  procedure WithWindows(C: TControl);
  var
    I: Integer;
  begin
    if not (C is TWinControl) or not TWinControl(C).HandleAllocated then Exit;
    if All or (C is TCustomColorBox) then Made.Add(C);
    for I := 0 to TWinControl(C).ControlCount - 1 do WithWindows(TWinControl(C).Controls[I]);
  end;

begin
  Result := TCustomFrame(SectionClasses[S].Create(nil));
  Result.Visible := False;
  Made := TList.Create;
  try
    WithWindows(Result);
    Result.Parent := Host;
    for I := 0 to Made.Count - 1 do
      if All then TWinControl(Made[I]).HandleNeeded
      else TColorBoxAccess(Made[I]).PopulateList;
  finally
    Made.Free;
  end;
  P := PagesOf(Result);
  TPlainPages.Create(P, True);
  P.Realign;
  UIReduceFlicker(Result);
end;

{ Delphi's pages set boxes in two columns; the layout for the wider page (TLayoutScaler) kept a
  box narrower than half the page at its width at the side it is nearer to - a gap opened between
  the columns. Two columns share the width instead: when the page has such boxes (group boxes,
  radio groups, panels) on both sides, each gets half of the width between the page's margins
  (Delphi's gap of 14 between them) and its content is laid out for it - unless a box would cover
  another control then (a third column: OS Exceptions' buttons). A page laid out so stays as it
  is. }
procedure ShareColumns(Page: TWinControl);
const
  Gap = 14;
var
  I, J, Half, L, R, ColW, X: Integer;
  C: TControl;
  Lefts, Rights: Boolean;
  N, T: TRect;

  function Column(C: TControl): Boolean;
  begin
    Result := C.Visible and (C.Width < Half) and
      ((C is TCustomGroupBox) or (C is TCustomPanel));
  end;

  function NewBounds(C: TControl): TRect;
  begin
    if C.Left + C.Width div 2 < Half then X := L else X := R - ColW;
    Result := Bounds(X, C.Top, ColW, C.Height);
  end;

begin
  Half := Page.ClientWidth div 2;
  L := MaxInt;
  R := 0;
  Lefts := False;
  Rights := False;
  for I := 0 to Page.ControlCount - 1 do
  begin
    C := Page.Controls[I];
    if not C.Visible then Continue;
    L := Min(L, C.Left);
    R := Max(R, C.Left + C.Width);
    if Column(C) then
      if C.Left + C.Width div 2 < Half then Lefts := True else Rights := True;
  end;
  if not (Lefts and Rights) then Exit;
  ColW := (R - L - Gap) div 2;
  for I := 0 to Page.ControlCount - 1 do
    if Column(Page.Controls[I]) then
    begin
      N := NewBounds(Page.Controls[I]);
      for J := 0 to Page.ControlCount - 1 do
      begin
        C := Page.Controls[J];
        if C.Visible and not Column(C) and IntersectRect(T, N, C.BoundsRect) then Exit;
      end;
    end;
  for I := 0 to Page.ControlCount - 1 do
  begin
    C := Page.Controls[I];
    if not Column(C) then Continue;
    C.Left := NewBounds(C).Left;
    UILayoutTo(TWinControl(C), ColW - (C.Width - TWinControl(C).ClientWidth), TWinControl(C).ClientHeight);
  end;
end;

function LayoutSection(const Name: string; out Dialog: TForm): TCustomFrame;
var
  S: TOptionsSection;
  D: TOptionsDlg;
  P: TPageControl;
  I: Integer;
begin
  Result := nil;
  Dialog := nil;
  for S := Low(S) to High(S) do
    if SameText(SectionKeys[S], Name) then
    begin
      UILayoutPass := True;
      try
        D := TOptionsDlg.Create(nil);
        Dialog := D;
        Result := MakeFrame(S, D.PageArea, True);
        Result.Visible := True;           // as its .dfm has it
      finally
        UILayoutPass := False;
      end;
      UILayoutTo(Result, D.PageArea.Width, D.PageArea.Height);
      P := PagesOf(Result);
      for I := 0 to P.PageCount - 1 do ShareColumns(P.Pages[I]);
      Exit;
    end;
end;

{ ---------------------------------------------------------------- the dialog }

{ the sections of the Tools menu in the tree, each with its pages to come (made when it is first
  needed) }
class function TOptionsDlg.Execute(AOwner: TComponent; Section: TOptionsSection; Page: Integer): Boolean;
var
  D: TOptionsDlg;
  S: TOptionsSection;
begin
  D := TOptionsDlg.Create(AOwner);
  try
    for S := osEnvironment to osFormatter do
      D.FRoots[S] := D.FPages.AddContainer(nil, SectionCaptions[S], True);
    D.FReady := True;
    D.Choose(Section, Page);
    D.FPages.ShowButtons;
    Result := D.ShowModal = mrOK;
    if Result then D.SaveSections;
  finally
    D.Free;
  end;
end;

{ one section: the project's pages are the tree's nodes; the caption names the program }
class function TOptionsDlg.ExecuteProject(AOwner: TComponent; Project: TSdProject; Page: Integer;
  var DprSource: string): Boolean;
var
  D: TOptionsDlg;
  Own: Boolean;
begin
  PackageToEdit := '';
  { without a project: the default options (Delphi does the same) }
  Own := Project = nil;
  if Own then
  begin
    Project := TSdProject.Create;
    Project.LoadDefaults;
  end;
  D := TOptionsDlg.Create(AOwner);
  try
    D.FProject := Project;
    D.FDprSource := DprSource;
    D.FReady := True;
    D.Choose(osProject, Page);
    D.FPages.ShowButtons;
    D.Caption := TProjOptionsFrame(D.FFrames[osProject]).Title;
    Result := D.ShowModal = mrOK;
    if Result then
    begin
      D.SaveSections;
      DprSource := D.FDprSource;
    end;
  finally
    D.Free;
    if Own then Project.Free;
  end;
end;

procedure TOptionsDlg.FormCreate(Sender: TObject);
begin
  UIPrepareForm(Self);
  FPages := TOptionsTree.CreateFor(PageTree);
  { the title's two parts at 5/3 of the UI font, which UIPrepareForm gives every label }
  lblSection.Font.Height := MulDiv(Font.Height, 5, 3);
  lblPage.Font.Height := lblSection.Font.Height;
end;

{ a section, made when it is first needed: its frame in PageArea (the dialog grows when it is
  larger - another UI font), its pages in the tree, its lists filled and its values shown }
function TOptionsDlg.Section(S: TOptionsSection): TCustomFrame;
var
  P: TPageControl;
  I: Integer;
begin
  Result := FFrames[S];
  if Result <> nil then Exit;
  Screen.Cursor := crHourGlass;
  try
    Result := MakeFrame(S, PageArea, False);
    FFrames[S] := Result;
    Grow(Result.Width, Result.Height);
    Result.Align := alClient;
    P := PagesOf(Result);
    { under the section's node; the project's pages at the top - the default options' without the pages of a
      program (TProjOptionsFrame.PageShown) }
    for I := 0 to P.PageCount - 1 do
      if (S <> osProject) or TProjOptionsFrame(Result).PageShown(P.Pages[I], FProject) then
        FPages.AddPage(FRoots[S], P.Pages[I]);
    case S of
      osEnvironment: TEnvOptionsFrame(Result).LoadOptions;
      osEditor: TEditorOptionsFrame(Result).LoadOptions;
      osDebugger: TDebuggerOptionsFrame(Result).LoadOptions;
      osFormatter: TFormatterFrame(Result).LoadOptions;
      osProject: TProjOptionsFrame(Result).LoadOptions(FProject, FDprSource);
    end;
  finally
    Screen.Cursor := crDefault;
  end;
end;

{ PageArea at least W x H: the dialog grows by what it lacks, the tree with it; the band of OK and
  Cancel follows by itself (anchored to the dialog's sides and bottom) }
procedure TOptionsDlg.Grow(W, H: Integer);
var
  DW, DH: Integer;
begin
  DW := Max(0, W - PageArea.Width);
  DH := Max(0, H - PageArea.Height);
  if (DW = 0) and (DH = 0) then Exit;
  ClientWidth := ClientWidth + DW;
  ClientHeight := ClientHeight + DH;
  PageArea.SetBounds(PageArea.Left, PageArea.Top, PageArea.Width + DW, PageArea.Height + DH);
  PageTree.Height := PageTree.Height + DH;
end;

{ a page of a section that is made: shown - another section in one repaint }
procedure TOptionsDlg.ShowPage(S: TOptionsSection; Sheet: TTabSheet);
var
  T: TOptionsSection;
  Other: Boolean;
begin
  Other := not FAnyShown or (S <> FShown);
  if Other then UIFreezeRedraw(Self, True);
  try
    PagesOf(FFrames[S]).ActivePage := Sheet;
    { the title above the page, one line: its section in grey, then the page }
    lblSection.Caption := TrimRight(UIPathText(SectionCaptions[S], ''));
    lblPage.Caption := PageTitle(Sheet.Caption);
    lblPage.Left := lblSection.Left + lblSection.Width + lblSection.Canvas.TextWidth(' ');
    if Other then
    begin
      FFrames[S].Visible := True;
      for T := Low(T) to High(T) do
        if (T <> S) and (FFrames[T] <> nil) then FFrames[T].Visible := False;
      FShown := S;
      FAnyShown := True;
    end;
  finally
    if Other then UIFreezeRedraw(Self, False);
  end;
end;

function TOptionsDlg.HelpKey: string;
var
  P: TTabSheet;
begin
  Result := '';
  if not FAnyShown or (FFrames[FShown] = nil) then Exit;
  P := PagesOf(FFrames[FShown]).ActivePage;
  if P <> nil then Result := FFrames[FShown].ClassName + '.' + P.Name;
end;

{ the section of a node: a section's node, or the frame that owns the page it shows }
function TOptionsDlg.NodeSection(Node: TTreeNode): TOptionsSection;
var
  S: TOptionsSection;
  Sheet: TTabSheet;
begin
  Result := FShown;
  Sheet := FPages.SheetOf(Node);
  for S := Low(S) to High(S) do
    if (Node = FRoots[S]) or ((Sheet <> nil) and (FFrames[S] <> nil) and (Sheet.Owner = FFrames[S])) then Result := S;
end;

{ a page's node shows it; a container - a section's, a group's - opens and shows its first page }
procedure TOptionsDlg.PageTreeChange(Sender: TObject; Node: TTreeNode);
var
  S: TOptionsSection;
  Sheet: TTabSheet;
begin
  if not FReady or (Node = nil) then Exit;
  S := NodeSection(Node);
  Section(S);
  if FPages.IsContainer(Node) then Node.Expand(False);
  Sheet := FPages.SheetOf(Node);
  if Sheet <> nil then ShowPage(S, Sheet);
end;

{ a section opened in the tree is made: its pages are its nodes }
procedure TOptionsDlg.PageTreeExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
begin
  if FReady and FPages.IsContainer(Node) then Section(NodeSection(Node));
end;

procedure TOptionsDlg.Choose(S: TOptionsSection; Page: Integer);
var
  P: TPageControl;
  N: TTreeNode;
begin
  P := PagesOf(Section(S));
  if (Page < 0) or (Page >= P.PageCount) then Page := 0;
  N := FPages.NodeOf(P.Pages[Page]);
  { a page not shown (the default options have no Forms page): the section's first page }
  if N = nil then N := FPages.NodeOf(FPages.SheetOf(FRoots[S]));
  if N = nil then N := FPages.NodeOf(FPages.SheetOf(PageTree.Items.GetFirstNode));
  if FRoots[S] <> nil then FRoots[S].Expand(False);
  PageTree.Selected := N;
  ShowPage(S, FPages.SheetOf(N));
  FocusSetting(S);
end;

{ OptionsFocusControl, a control of section S, gets the keyboard when the dialog shows: a label's box,
  a group box's first control in the tab order; one that is disabled or not there does not }
procedure TOptionsDlg.FocusSetting(S: TOptionsSection);
var
  C: TComponent;
begin
  if OptionsFocusControl = '' then Exit;
  C := FFrames[S].FindComponent(OptionsFocusControl);
  OptionsFocusControl := '';
  if C is TLabel then C := TLabel(C).FocusControl;
  if C is TGroupBox then C := UIFirstControl(TGroupBox(C));
  if (C is TWinControl) and TWinControl(C).CanFocus then ActiveControl := TWinControl(C);
end;

procedure TOptionsDlg.SaveSections;
begin
  if FFrames[osEnvironment] <> nil then TEnvOptionsFrame(FFrames[osEnvironment]).SaveOptions;
  if FFrames[osEditor] <> nil then TEditorOptionsFrame(FFrames[osEditor]).SaveOptions;
  if FFrames[osDebugger] <> nil then TDebuggerOptionsFrame(FFrames[osDebugger]).SaveOptions;
  if FFrames[osFormatter] <> nil then TFormatterFrame(FFrames[osFormatter]).SaveOptions;
  if FFrames[osProject] <> nil then TProjOptionsFrame(FFrames[osProject]).SaveOptions(FDprSource);
end;

end.