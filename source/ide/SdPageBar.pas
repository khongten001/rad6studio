{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdPageBar;

{ D6 Studio - the tool bar at the top of a page of the file area. A file's page (its Code, Design and
  Diagram views) and a resource's page each have one, inside the page's frame above what the page
  shows, in the look of every page's bar: the tool row's ground, 2 px around what it holds, a flat
  line under it. It holds the zoom bar first when the view zooms, then what the page shows there -
  the navigation boxes over the code, the Diagram tab's buttons, a resource editor's bar: left to
  right, a tool bar separator between two of them; one of them may take the width the others
  leave. It is as high as an edit, or as the tallest Constraints.MinHeight of what it holds (the
  designer's palette bar, on a second bar of the design view). It is shown while it holds something.

  The main form's bars (one of each for every page) are lent to the bar of the page shown: the next
  page's bar takes them when that page is shown, and they go back to no parent when the page goes -
  before its window goes (WM_DESTROY): Windows destroys the child windows with it, and a lent bar's
  windows destroyed so would lose what the VCL keeps when it destroys them itself (a combo box's items).
  A bar of the page's own (a resource editor's) goes with the page. }

interface

uses
  Windows, Messages, Classes, Controls, SdUI;

type
  { an item that places what it holds itself (the palette bar: its box in the row of its buttons, its tabs above
    them): the bar makes the boxes it holds BoxRowHeight high, not its own height, and then lets it place them
    (PlaceChildren) instead of putting them in the middle of its height. It lies across the bar's whole width and from
    its top - the bar leaves no margin left and right of it nor above it, it keeps PageBarMargin there itself (its tabs
    go on to the page's frame and up to the line above) }
  ISdPageBarLayout = interface
    ['{81ABBA91-5D1C-43C5-97B4-404942DD0EDF}']
    function BoxRowHeight: Integer;
    procedure PlaceChildren;
  end;

  TSdPageBar = class(TSdControl)
  private
    FItems: TList;                // what it shows, left to right
    FStretch: TControl;           // ... the one that takes the width the others leave (nil: none)
    FSeps: array of Integer;      // the left edges of the separators between them
    FSepHeight: Integer;          // ... their height: the tallest tool bar's buttons
    FInner: Integer;              // the client area's height (the margins and the line are not)
    FSides: Integer;              // the margin left, right and above it: none for an ISdPageBarLayout item
    function Lent(C: TControl): Boolean;
    procedure ReleaseLent;
    procedure WMDestroy(var Message: TWMDestroy); message WM_DESTROY;
    function InnerWidth: Integer;
    procedure Layout;
    procedure DrawGround(DC: HDC);
    procedure CMControlListChange(var Message: TCMControlListChange); message CM_CONTROLLISTCHANGE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure EraseGround(DC: HDC); override;
    procedure Paint; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the bar shows Items in this order (nil ones left out) and nothing else: what it showed before
      and does not now is hidden (a lent bar stays here, hidden, until a page's bar takes it).
      Stretch, one of the items, takes the width the others leave. Shown while it shows one; as high
      as an edit or the tallest Constraints.MinHeight of them }
    procedure Arrange(const Items: array of TControl; Stretch: TControl);
    { test mode: shown|class@left,top widthxheight;... (client coordinates) }
    function TestText: string;
    { its ground, and the ground Arrange gives what it holds: UIBarColor, else the page's own }
    property Color;
  end;

const
  { the space the bar leaves round what it holds; an ISdPageBarLayout item keeps it left, right and above itself }
  PageBarMargin = 2;

{ the width a bar takes on a page's bar: a tool bar's buttons, another control's own width }
function PageBarItemWidth(C: TControl): Integer;

implementation

uses
  SysUtils, Graphics, StdCtrls, ComCtrls;

const
  SepWidth = 8;                   // a tool bar separator's (TToolButton, tbsSeparator)
  Margin = PageBarMargin;         // around what the bar holds (UIPageBar's)

type
  TControlAccess = class(TControl);
  TComboAccess = class(TCustomComboBox);
  TEditAccess = class(TCustomEdit);

{ a combo box or an edit H pixels high, the row's height - the same margin above and below it as round the
  buttons: an owner-drawn box's rows (its closed box takes their height; ItemHeight makes its window again, so only
  when it differs), a drop-down list's selection field (CB_SETITEMHEIGHT -1, kept until its window is made again:
  the next arrangement sets it again), an edit's height; 6 px of a combo box are its frame }
procedure FitBox(C: TControl; H: Integer);
var
  Box: TComboAccess;
begin
  if C is TCustomComboBox then
  begin
    Box := TComboAccess(C);
    if Box.Style in [csOwnerDrawFixed, csOwnerDrawVariable] then
    begin
      if Box.ItemHeight <> H - 6 then Box.ItemHeight := H - 6;
    end
    else
    begin
      Box.HandleNeeded;
      if Box.Perform(CB_GETITEMHEIGHT, WPARAM(-1), 0) <> H - 6 then Box.Perform(CB_SETITEMHEIGHT, WPARAM(-1), H - 6);
    end;
  end
  else if C is TCustomEdit then
  begin
    if TEditAccess(C).AutoSize then TEditAccess(C).AutoSize := False;
    if C.Height <> H then C.Height := H;
  end;
end;

{ C and the controls it holds directly, those that are boxes: H pixels high (FitBox) }
procedure FitBoxes(C: TControl; H: Integer);
var
  I: Integer;
begin
  FitBox(C, H);
  if C is TWinControl then
    for I := 0 to TWinControl(C).ControlCount - 1 do FitBox(TWinControl(C).Controls[I], H);
end;

function PageBarItemWidth(C: TControl): Integer;
var
  I: Integer;
  B: TControl;
begin
  if C is TToolBar then
  begin
    Result := 0;
    for I := 0 to TToolBar(C).ControlCount - 1 do
    begin
      B := TToolBar(C).Controls[I];
      if B.Visible and (B.Left + B.Width > Result) then Result := B.Left + B.Width;
    end;
  end
  else
    Result := C.Width;
end;

{ ---------------------------------------------------------------- TSdPageBar }

constructor TSdPageBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption] + [csOpaque];
  FItems := TList.Create;
  Color := UIBarColor;
  ParentShowHint := False;
  ShowHint := True;
  { as high as an edit (the boxes it may hold), the margins and the line around it }
  FInner := UIEditHeight;
  FSides := Margin;
  UIBottomBorder(Self, 0, Margin);
  Height := FInner + FSides + Margin + 1;
end;

{ the client area's width - also before the window is made, when ClientWidth does not know the
  margins yet }
function TSdPageBar.InnerWidth: Integer;
begin
  if HandleAllocated then Result := ClientWidth else Result := Width - 2 * FSides;
end;

destructor TSdPageBar.Destroy;
begin
  ReleaseLent;
  FreeAndNil(FItems);
  inherited Destroy;
end;

{ the lent bars go back to no parent: they are the main form's, not the page's }
procedure TSdPageBar.ReleaseLent;
var
  I: Integer;
  C: TControl;
begin
  for I := ControlCount - 1 downto 0 do
  begin
    C := Controls[I];
    if Lent(C) then
    begin
      C.Visible := False;
      C.Parent := nil;
    end;
  end;
end;

{ the page goes and its window with it: the lent bars leave first, their windows destroyed by the VCL (a window
  made again only - RecreateWnd - keeps them) }
procedure TSdPageBar.WMDestroy(var Message: TWMDestroy);
begin
  if csDestroying in ComponentState then ReleaseLent;
  inherited;
end;

{ its children are covered by the bars it holds: no erase under them, no CS_HREDRAW / CS_VREDRAW
  (TSdControl) - the bar is laid out again when its width changes }
procedure TSdPageBar.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

{ a bar the page does not own: the main form's, lent to the page shown }
function TSdPageBar.Lent(C: TControl): Boolean;
var
  O: TComponent;
begin
  O := C.Owner;
  while (O <> nil) and (O <> Owner) do O := O.Owner;
  Result := O = nil;
end;

{ a bar taken by another page's bar, or freed: not one of the bar's any more }
procedure TSdPageBar.CMControlListChange(var Message: TCMControlListChange);
begin
  inherited;
  if not Message.Inserting and (FItems <> nil) and (FItems.IndexOf(Message.Control) >= 0) then
  begin
    FItems.Remove(Message.Control);
    if Message.Control = FStretch then FStretch := nil;
    if not (csDestroying in ComponentState) then
    begin
      Visible := FItems.Count > 0;
      Layout;
    end;
  end;
end;

procedure TSdPageBar.Arrange(const Items: array of TControl; Stretch: TControl);
var
  I, Need, Sides: Integer;
  C: TControl;
  Wanted: TList;
  Own: ISdPageBarLayout;
begin
  Wanted := TList.Create;
  try
    Need := UIEditHeight;
    Sides := Margin;
    for I := Low(Items) to High(Items) do
      if (Items[I] <> nil) and (Wanted.IndexOf(Items[I]) < 0) then
      begin
        Wanted.Add(Items[I]);
        if Items[I].Constraints.MinHeight > Need then Need := Items[I].Constraints.MinHeight;
        if Supports(Items[I], ISdPageBarLayout) then Sides := 0;
      end;
    { no margin left and right of an item that keeps it itself, nor above it; only when it differs: the frame is made
      again }
    if Sides <> FSides then
    begin
      FSides := Sides;
      UIBottomBorder(Self, 0, Margin, FSides, FSides);
    end;
    { a bar of icons takes the row's height: one pixel more where that leaves an odd spare round its icons, which
      would put them off the buttons' centre (UIEvenToolButtons) }
    for I := 0 to Wanted.Count - 1 do
    begin
      C := TControl(Wanted[I]);
      if (C is TToolBar) and (TToolBar(C).Images <> nil) and not TToolBar(C).ShowCaptions and
        Odd(Need - TToolBar(C).Images.Height) then Inc(Need);
    end;
    { only when it differs: a new height aligns the page again }
    FInner := Need;
    if Height <> FInner + FSides + Margin + 1 then Height := FInner + FSides + Margin + 1;
    { what it shows no more: hidden }
    for I := 0 to ControlCount - 1 do
    begin
      C := Controls[I];
      if Wanted.IndexOf(C) < 0 then C.Visible := False;
    end;
    FItems.Clear;
    for I := 0 to Wanted.Count - 1 do
    begin
      C := TControl(Wanted[I]);
      if C.Parent <> Self then
      begin
        C.Visible := False;
        C.Parent := Self;
      end;
      { only when they differ: Delphi 6's SetAlign aligns the parent again even for the value it has,
        and that goes up through the page, the centre and the dock to the form - at every caret move,
        as the page bar is arranged again then }
      if C.Align <> alNone then C.Align := alNone;
      { on the bar's own ground (UIBarColor, the palette bar's clMenu) }
      if TControlAccess(C).Color <> Color then TControlAccess(C).Color := Color;
      if C is TToolBar then
      begin
        { its buttons as high as the bar's client area - the edits' height, the boxes it may hold -:
          the same margin above and below them (lower buttons in the middle of it left the odd
          pixel under them) }
        TToolBar(C).AutoSize := False;
        if TToolBar(C).ButtonHeight < FInner then TToolBar(C).ButtonHeight := FInner;
        C.Height := TToolBar(C).ButtonHeight;
        FitBoxes(C, FInner);
      end
      else
      begin
        { a strip (a form, a panel) as high as the bar's client area, what it holds in its middle - its boxes
          as high as it }
        C.Height := FInner;
        if Supports(C, ISdPageBarLayout, Own) then
        begin
          FitBoxes(C, Own.BoxRowHeight);
          Own.PlaceChildren;
        end
        else
        begin
          FitBoxes(C, FInner);
          if C is TWinControl then UICentreChildren(TWinControl(C), FInner);
        end;
      end;
      FItems.Add(C);
    end;
    if (Stretch <> nil) and (FItems.IndexOf(Stretch) >= 0) then FStretch := Stretch else FStretch := nil;
    Layout;
    for I := 0 to FItems.Count - 1 do TControl(FItems[I]).Visible := True;
    Visible := FItems.Count > 0;
  finally
    Wanted.Free;
  end;
end;

{ the items side by side from the left, in the middle of the height, a separator between two; the
  stretching one as wide as the others leave. Nothing is moved or painted when every item and
  separator is where it lies already: the bar is arranged again at every caret move }
procedure TSdPageBar.Layout;
var
  I, X, W, H, Fixed, N: Integer;
  C: TControl;
  Ctls: array of TWinControl;
  Bnds: array of TRect;
  OldSeps: array of Integer;
  OldSepHeight: Integer;
  Same: Boolean;
  R: TRect;
begin
  if FItems = nil then Exit;
  SetLength(OldSeps, Length(FSeps));
  for I := 0 to High(FSeps) do OldSeps[I] := FSeps[I];
  OldSepHeight := FSepHeight;
  Same := True;
  Fixed := 0;
  FSepHeight := FInner - 1;
  for I := 0 to FItems.Count - 1 do
  begin
    C := TControl(FItems[I]);
    if C <> FStretch then Inc(Fixed, PageBarItemWidth(C));
    if I > 0 then Inc(Fixed, SepWidth);
    if C is TToolBar then FSepHeight := TToolBar(C).ButtonHeight;
  end;
  SetLength(FSeps, 0);
  SetLength(Ctls, 0);
  SetLength(Bnds, 0);
  X := 0;
  for I := 0 to FItems.Count - 1 do
  begin
    C := TControl(FItems[I]);
    if I > 0 then
    begin
      N := Length(FSeps);
      SetLength(FSeps, N + 1);
      FSeps[N] := X;
      Inc(X, SepWidth);
    end;
    if C = FStretch then W := InnerWidth - Fixed else W := PageBarItemWidth(C);
    if W < 0 then W := 0;
    H := C.Height;                   // Arrange's: a tool bar's buttons, a strip's FInner
    R := Bounds(X, (FInner - H) div 2, W, H);
    if not EqualRect(C.BoundsRect, R) then Same := False;
    if C is TWinControl then
    begin
      N := Length(Ctls);
      SetLength(Ctls, N + 1);
      SetLength(Bnds, N + 1);
      Ctls[N] := TWinControl(C);
      Bnds[N] := R;
    end
    else
      C.SetBounds(R.Left, R.Top, W, H);
    Inc(X, W);
  end;
  if Same and (FSepHeight = OldSepHeight) and (Length(FSeps) = Length(OldSeps)) then
  begin
    for I := 0 to High(FSeps) do
      if FSeps[I] <> OldSeps[I] then Same := False;
    if Same then Exit;
  end;
  if Length(Ctls) > 0 then UIMoveControls(Ctls, Bnds);
  if HandleAllocated then Invalidate;
end;

procedure TSdPageBar.Resize;
begin
  inherited Resize;
  Layout;
end;

{ its ground and the separators between its items: the erase and the paint draw the same, so an erase
  before a paint (a parent redrawn with its children, as a splitter moves it) never wipes the
  separators for a moment }
procedure TSdPageBar.DrawGround(DC: HDC);
var
  I, Top: Integer;
begin
  UIFill(DC, ClientRect, Color);
  Top := (FInner - FSepHeight) div 2;
  for I := 0 to High(FSeps) do
    UIDrawToolSeparator(DC, Rect(FSeps[I], Top, FSeps[I] + SepWidth, Top + FSepHeight), Color);
end;

{ also the ground a flat tool bar on it asks for (DrawThemeParentBackground: WM_ERASEBKGND, then
  WM_PRINTCLIENT into the tool bar's DC) }
procedure TSdPageBar.EraseGround(DC: HDC);
begin
  DrawGround(DC);
end;

procedure TSdPageBar.Paint;
begin
  DrawGround(Canvas.Handle);
end;

function TSdPageBar.TestText: string;
var
  I: Integer;
  C: TControl;
begin
  Result := IntToStr(Ord(Visible)) + '|';
  if FItems = nil then Exit;
  for I := 0 to FItems.Count - 1 do
  begin
    C := TControl(FItems[I]);
    Result := Result + Format('%s@%d,%d %dx%d;', [C.ClassName, C.Left, C.Top, C.Width, C.Height]);
  end;
end;

end.