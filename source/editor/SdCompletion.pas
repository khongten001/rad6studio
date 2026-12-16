{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdCompletion;

{ D6 Studio - code-completion list and parameter-hint window.
  Both are transient popups that never take the keyboard focus from the editor. }

interface

uses SdOtaD7,
  Windows, Messages, SysUtils, Classes, Graphics, Controls, StdCtrls,
  SdUI, SdSciEdit, SdCodeInsight, SdHints, SdEditorThemes, SdDocComment;

type
  { an item was chosen: True when the handler put it in (the list then only closes) }
  TCompletionAcceptEvent = function(const Item: TCIItem; PrefixStart: Integer): Boolean of object;
  { an item of the list put in, its name at PrefixStart }
  TCompletionAcceptedEvent = procedure(const Item: TCIItem; PrefixStart: Integer) of object;

  TCompletionPopup = class;

  { the rows of a list that is not D6 Studio's own: an expert's symbol list of the Open Tools API
    (SdOtaCodeInsight). It draws them and hears the mouse on them; the keys, the text typed and
    the list's end are its owner's }
  TCompletionSource = class
  public
    procedure DrawRow(Popup: TCompletionPopup; Index: Integer; const Rect: TRect; Selected: Boolean);
      virtual; abstract;
    function RowText(Index: Integer): string; virtual; abstract;   // DebugText
    procedure RowDblClick(Index: Integer); virtual; abstract;
    { the pointer over a row: True - the row is a link (the hand); a click on it while it is the
      chosen row browses (RowBrowse) }
    function RowLink(Index: Integer): Boolean; virtual; abstract;
    procedure RowBrowse(Index: Integer); virtual; abstract;
  end;

  TCompletionPopup = class(TSdPopupList)
  private
    FEditor: TSciEdit;
    FOnAcceptItem: TCompletionAcceptEvent;
    FOnAccepted: TCompletionAcceptedEvent;
    FItems: TCIItemList;
    FFiltered: TList;            // of PCIItem
    FPrefixStart: Integer;
    FActive: Boolean;
    FAuto: Boolean;              // opened by itself while typing (not by Ctrl+Space or '.')
    FBold: TFont;
    FAbove: Boolean;             // placed above the line (no room below it): its bottom stays there
    FSource: TCompletionSource;  // an expert's rows (nil: D6 Studio's own list, FItems)
    FTextLeft: Integer;          // ... where a row's text starts (px)
    FLinkRow: Integer;           // ... the row under the pointer that is a link (-1: none)
    FOnSelect: TNotifyEvent;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMMouseMove(var Message: TWMMouseMove); message WM_MOUSEMOVE;
    procedure WMLButtonDown(var Message: TWMLButtonDown); message WM_LBUTTONDOWN;
    procedure WMSetCursor(var Message: TWMSetCursor); message WM_SETCURSOR;
    procedure ApplyFilter;
    function CurrentPrefix: string;
    function ListHeight: Integer;
    procedure Prepare;
    procedure Place(W: Integer);
    procedure FitHeight;
    function RowAt(Y: Integer): Integer;
    procedure SelectionChanged;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState); override;
    procedure DblClick; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { takes ownership of AItems; AAuto = the list opened by itself while typing }
    procedure Open(AEditor: TSciEdit; AItems: TCIItemList; APrefixStart: Integer; AAuto: Boolean = False);
    { an expert's list: ASource draws ACount rows (ASelected chosen; -1 none); a row's text starts
      after a column as wide as AColumnText, under the token at APrefixStart }
    procedure OpenSource(AEditor: TSciEdit; ASource: TCompletionSource; APrefixStart, ACount, ASelected: Integer;
      const AColumnText: string);
    { ... its rows again (the typed text filtered them): the height follows }
    procedure SetRows(ACount, ASelected: Integer);
    { ... the list gives its source back (closed first) }
    procedure DetachSource;
    { the chosen row moved by a navigation key: Up, Down, Page Up / Down, Home, End (False: none) }
    function StepSelection(Key: Word): Boolean;
    function FilteredCount: Integer;
    function SelectionIsTyped: Boolean;
    { D6 Studio's own list: the name a row shows (editor text), the row whose name is the text
      typed (-1: none), that text }
    function RowName(Index: Integer): string;
    function ExactRow: Integer;
    function TypedText: string;
    property AutoInvoked: Boolean read FAuto;
    procedure CloseUp;
    procedure Accept;
    procedure TextChanged;                      // editor text or caret changed
    function HandleKey(var Key: Word; Shift: TShiftState): Boolean;
    function HandleChar(Ch: Char): Boolean;     // True = accepted the selection before the char
    function DebugText: string;                 // the visible state as text (automated tests)
    { for the list just opened (Open clears it): code templates insert their code }
    property OnAcceptItem: TCompletionAcceptEvent read FOnAcceptItem write FOnAcceptItem;
    { after the name of the item chosen was put in (not an item OnAcceptItem put in itself); Open resets it }
    property OnAccepted: TCompletionAcceptedEvent read FOnAccepted write FOnAccepted;
    { more items for the open list (it takes them over, AItems is emptied): sorted in, filtered as typed }
    procedure AddItems(AItems: TCIItemList);
    property Active: Boolean read FActive;
    property Editor: TSciEdit read FEditor;
    property PrefixStart: Integer read FPrefixStart;    // where the word being completed begins
    property Source: TCompletionSource read FSource;
    property TextLeft: Integer read FTextLeft;
    property Font;                              // the rows' fonts (a source draws with them)
    property BoldFont: TFont read FBold;
    { D6 Studio's own list: the chosen row's item (nil: none, or an expert's list) }
    function SelectedItem: PCIItem;
    { the list's place on the screen }
    function ScreenRect: TRect;
    { the chosen row changed, or the list closed (Active False): kept over Open and CloseUp - the code
      editor's page sets it before it opens the list }
    property OnSelect: TNotifyEvent read FOnSelect write FOnSelect;
  end;

  { the parameter hints: a code tip (SdHints) with one line per overload, its
    parameters in the editor's font and colours, the parameter at the caret bold }
  TParamHintWindow = class(TSdCodeTip)
  private
    FHints: TCIParamHintArray;
    FActiveParam: Integer;
    FDelimiter: string;          // between two parameters of a line
    FPoint: TPoint;              // where it was shown last (ShowHints), and the line's space there
    FLineSpace: Integer;
    FDoc: TDocComment;
    FDocHint: Integer;
    function GetShowing: Boolean;
    function DocLines: TTipLines;
  public
    constructor Create(AOwner: TComponent); override;
    { at ScreenPt (the caret's x, below its line), its text starting at the caret; above the line
      where the work area ends below it (LineSpace: the line's height and the gap below it);
      ADelimiter between the parameters (an expert's language has its own,
      IOTACodeInsightParameterList.GetParamDelimiter) }
    procedure ShowHints(const ScreenPt: TPoint; const AHints: TCIParamHintArray; AActiveParam: Integer;
      LineSpace: Integer; const ADelimiter: string = '; ');
    { another parameter bold, the hints as they are }
    procedure SetActive(AActiveParam: Integer);
    procedure HideHints;
    { the documentation of the routine of hint DocHint (SdDocComment), shown under the hints with the text
      of the parameter at the caret; set before ShowHints (empty: none) }
    procedure SetDoc(const ADoc: TDocComment; ADocHint: Integer);
    property Showing: Boolean read GetShowing;
  end;

function KindWord(Kind: TCIKind): string;
{ a kind's element of the editor theme's Code Insight elements (eeCompletion: none), and its
  colour in the completion list }
function KindElement(Kind: TCIKind): TEditorElement;
function KindColor(Kind: TCIKind): TColor;
{ Base in the font styles of an element (C: its Bold, Italic, Underline) - Base's own handle when
  it has none; the fonts are kept, one per style, and made again when Base changes }
function StyledFont(Base: TFont; const C: TEditorColor): HFONT;
{ A row of the completion list, on Back: the kind's word in KindFore and KindFont in a column
  KindWidth px wide, the name bold in TextFore, the rest (parameters, type) after it, cut with an
  ellipsis; Note (where it comes from: a unit not used) at the row's right in NoteFore, the rest cut before it.
  The list draws its rows with it, the Color page's sample of the list as well. }
procedure DrawCompletionRow(DC: HDC; const Rect: TRect; const Kind, Name, Rest: string;
  KindFore, TextFore, Back: TColor; KindFont, Font, BoldFont: HFONT; KindWidth: Integer;
  const Note: string = ''; NoteFore: TColor = clNone);

const
  KindColWidth = 62;

implementation

uses
  Math, UxTheme, Forms, SdSciDefs, SdEditorOptions;

const
  VisibleRows = 8;

function KindWord(Kind: TCIKind): string;
begin
  case Kind of
    ckKeyword: Result := '';
    ckUnit: Result := 'unit';
    ckConst, ckEnumValue, ckResourceString: Result := 'const';
    ckVar, ckField, ckParam, ckLocalVar: Result := 'var';
    ckType, ckRecord, ckEnum: Result := 'type';
    ckClass: Result := 'class';
    ckInterface: Result := 'interface';
    ckProcedure: Result := 'procedure';
    ckFunction: Result := 'function';
    ckConstructor: Result := 'constructor';
    ckDestructor: Result := 'destructor';
    ckProperty: Result := 'property';
    ckLabel: Result := 'label';
    ckTemplate: Result := 'template';
  else
    Result := '';
  end;
end;

function KindElement(Kind: TCIKind): TEditorElement;
begin
  case Kind of
    ckProcedure, ckConstructor, ckDestructor: Result := eeCompProcedure;
    ckFunction: Result := eeCompFunction;
    ckProperty: Result := eeCompProperty;
    ckVar, ckField, ckParam, ckLocalVar: Result := eeCompVariable;
    ckConst, ckEnumValue, ckResourceString: Result := eeCompConstant;
    ckType, ckClass, ckInterface, ckRecord, ckEnum: Result := eeCompType;
    ckUnit: Result := eeCompUnit;
    ckLabel: Result := eeCompLabel;
  else
    Result := eeCompletion;
  end;
end;

function KindColor(Kind: TCIKind): TColor;
begin
  if Kind = ckTemplate then
    { a code template: dimmed, half way to the list's ground }
    Result := UIBlend(ElementFore(EditorOptions.Colors, eeCompletion),
      ElementBack(EditorOptions.Colors, eeCompletion), 55)
  else
    Result := ElementFore(EditorOptions.Colors, KindElement(Kind));
end;

var
  StyleFonts: array[0..7] of TFont;   // StyledFont's, by Bold + 2 Italic + 4 Underline

function StyledFont(Base: TFont; const C: TEditorColor): HFONT;
var
  I: Integer;
  S: TFontStyles;
  F: TFont;
begin
  I := Ord(C.Bold) or Ord(C.Italic) shl 1 or Ord(C.Underline) shl 2;
  if I = 0 then
  begin
    Result := Base.Handle;
    Exit;
  end;
  S := Base.Style + ElementFontStyles(C);
  F := StyleFonts[I];
  if F = nil then
  begin
    F := TFont.Create;
    StyleFonts[I] := F;
  end;
  if (F.Name <> Base.Name) or (F.Height <> Base.Height) or (F.Charset <> Base.Charset) or (F.Style <> S) then
  begin
    F.Assign(Base);
    F.Style := S;
  end;
  Result := F.Handle;
end;

procedure DrawCompletionRow(DC: HDC; const Rect: TRect; const Kind, Name, Rest: string;
  KindFore, TextFore, Back: TColor; KindFont, Font, BoldFont: HFONT; KindWidth: Integer;
  const Note: string; NoteFore: TColor);
var
  R, NR: TRect;
  X: Integer;
begin
  UIFill(DC, Rect, Back);
  SelectObject(DC, KindFont);
  R := Classes.Rect(Rect.Left + 3, Rect.Top, Rect.Left + KindWidth, Rect.Bottom);
  UIText(DC, Kind, R, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX, KindFore);
  SelectObject(DC, BoldFont);
  R := Classes.Rect(Rect.Left + KindWidth + 4, Rect.Top, Rect.Right, Rect.Bottom);
  X := R.Left + UITextWidth(DC, Name);
  UIText(DC, Name, R, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX, TextFore);
  SelectObject(DC, Font);
  if Note <> '' then
  begin
    NR := Classes.Rect(Max(X + 2, R.Right - 6 - UITextWidth(DC, Note)), R.Top, R.Right - 6, R.Bottom);
    UIText(DC, Note, NR, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS, NoteFore);
    R.Right := NR.Left - 8;
  end;
  if (Rest <> '') and (R.Right > X + 2) then
  begin
    R.Left := X + 2;
    UIText(DC, Rest, R, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS, TextFore);
  end;
end;

{ ---------------------------------------------------------------- TCompletionPopup }

constructor TCompletionPopup.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFiltered := TList.Create;
  FBold := TFont.Create;
  FLinkRow := -1;
end;

destructor TCompletionPopup.Destroy;
begin
  FItems.Free;
  FFiltered.Free;
  FBold.Free;
  inherited;
end;

{ Delphi's code completion list as experts find it: a top-level window of the class
  TCodeCompleteListView named KibitzWindow (CnWizards' input helper looks for it with FindWindow:
  while it is visible, the helper shows no list of its own and leaves the keys to this one) }
procedure TCompletionPopup.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  StrCopy(Params.WinClassName, 'TCodeCompleteListView');
  Params.Caption := 'KibitzWindow';
end;

{ no erase: the rows cover the list (its height is theirs, ListHeight), and each paints its ground }
procedure TCompletionPopup.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

function TCompletionPopup.CurrentPrefix: string;
var
  P: Integer;
begin
  Result := '';
  if FEditor = nil then Exit;
  P := FEditor.CaretPos;
  if P > FPrefixStart then Result := FEditor.GetRange(FPrefixStart, P);
end;

procedure TCompletionPopup.ApplyFilter;
var
  Prefix: string;
  I, L, Exact, CaseHit: Integer;
  It: PCIItem;
begin
  Prefix := CurrentPrefix;
  L := Length(Prefix);
  FFiltered.Clear;
  Exact := -1;
  CaseHit := -1;
  for I := 0 to FItems.Count - 1 do
  begin
    It := FItems[I];
    { the names' starts compared in place (as SameText: ASCII letters in either case) - no copy
      of each name at every key. A C++ list keeps both cases (Foo and foo are different names)
      and selects the one typed in its own case below; matching still ignores the case, so that
      'b' finds BiDiMode }
    if (L = 0) or (StrLIComp(PChar(It^.Name), PChar(Prefix), L) = 0) then
    begin
      if (Exact < 0) and (L > 0) and (Length(It^.Name) = L) then Exact := FFiltered.Count;
      { "Sho" should rather mean ShowMessage than SHORT }
      if (CaseHit < 0) and (L > 0) and (StrLComp(PChar(It^.Name), PChar(Prefix), L) = 0) then
        CaseHit := FFiltered.Count;
      FFiltered.Add(It);
    end;
  end;
  Count := FFiltered.Count;
  if FFiltered.Count > 0 then
  begin
    if Exact >= 0 then ItemIndex := Exact
    else if CaseHit >= 0 then ItemIndex := CaseHit
    else ItemIndex := 0;
  end;
  Invalidate;
  SelectionChanged;
end;

{ the list shows VisibleRows rows, fewer when fewer entries match }
function TCompletionPopup.ListHeight: Integer;
begin
  if Count < VisibleRows then
    Result := ItemHeight * Count + 2
  else
    Result := ItemHeight * VisibleRows + 2;
end;

function TCompletionPopup.FilteredCount: Integer;
begin
  if FActive and (FSource = nil) then Result := FFiltered.Count else Result := 0;
end;

function TCompletionPopup.SelectionIsTyped: Boolean;
begin
  { the selected entry is exactly what stands in the editor already }
  Result := FActive and (FSource = nil) and (ItemIndex >= 0) and (ItemIndex < FFiltered.Count) and
    SameText(PCIItem(FFiltered[ItemIndex])^.Name, CurrentPrefix);
end;

function TCompletionPopup.RowName(Index: Integer): string;
begin
  if (FSource = nil) and (Index >= 0) and (Index < FFiltered.Count) then Result := PCIItem(FFiltered[Index])^.Name
  else Result := '';
end;

function TCompletionPopup.ExactRow: Integer;
var
  P: string;
  I: Integer;
begin
  Result := -1;
  P := CurrentPrefix;
  if (FSource <> nil) or (P = '') then Exit;
  for I := 0 to FFiltered.Count - 1 do
    if SameText(PCIItem(FFiltered[I])^.Name, P) then
    begin
      Result := I;
      Exit;
    end;
end;

function TCompletionPopup.TypedText: string;
begin
  if FSource = nil then Result := CurrentPrefix else Result := '';
end;

{ the window made once (its VCL parent only serves to create it; it must outlive every editor, and
  the virtual style needs a window handle to be set), the fonts and the rows' height }
procedure TCompletionPopup.Prepare;
begin
  if Parent = nil then
  begin
    Parent := Owner as TWinControl;
    Style := lbVirtualOwnerDraw;
  end;
  HandleNeeded;
  { the scroll bar in the light or the dark look of Windows, as the theme's ground of the list }
  if Assigned(SetWindowTheme) then
    if UIIsDark(ElementBack(EditorOptions.Colors, eeCompletion)) then
      SetWindowTheme(Handle, 'DarkMode_Explorer', nil)
    else
      SetWindowTheme(Handle, nil, nil);
  UIApplyFont(Font);
  FBold.Assign(Font);
  FBold.Style := [fsBold];
  Canvas.Font := Font;
  ItemHeight := Canvas.TextHeight('Wg') + 3;
end;

{ W px wide, a row's text (FTextLeft) under the token at FPrefixStart: below its line, above it
  where the work area ends there }
procedure TCompletionPopup.Place(W: Integer);
var
  P: TPoint;
  H, LineH: Integer;
  Mon: TRect;
begin
  H := ListHeight;
  P := FEditor.PointFromPos(FPrefixStart);
  LineH := FEditor.TextHeight;
  P := FEditor.ClientToScreen(Point(P.X - FTextLeft, P.Y + LineH));
  Mon := UIWorkArea(FEditor.Handle);     // Screen's monitors can be stale (nil: an access violation)
  FAbove := P.Y + H > Mon.Bottom;
  if FAbove then P.Y := P.Y - LineH - H;
  if P.X + W > Mon.Right then P.X := Mon.Right - W;
  if P.X < Mon.Left then P.X := Mon.Left;
  ShowAt(P.X, P.Y, W, H);
end;

{ the height for the rows there are now; a list above its line keeps its bottom there }
procedure TCompletionPopup.FitHeight;
var
  H: Integer;
  R: TRect;
begin
  H := ListHeight;
  GetWindowRect(Handle, R);
  if FAbove then R.Top := R.Bottom - H;     // no gap between a shorter list and the line
  SetWindowPos(Handle, 0, R.Left, R.Top, R.Right - R.Left, H, SWP_NOZORDER or SWP_NOACTIVATE);
end;

procedure TCompletionPopup.Open(AEditor: TSciEdit; AItems: TCIItemList; APrefixStart: Integer;
  AAuto: Boolean);
begin
  CloseUp;
  FOnAcceptItem := nil;
  FOnAccepted := nil;
  FSource := nil;
  FItems.Free;
  FItems := AItems;
  FEditor := AEditor;
  FPrefixStart := APrefixStart;
  FAuto := AAuto;
  if (FItems = nil) or (FItems.Count = 0) or (FEditor = nil) then Exit;
  Prepare;
  FItems.Sort;
  ApplyFilter;
  if FFiltered.Count = 0 then Exit;
  FTextLeft := KindColWidth + 4;
  Place(420);
  FActive := True;
  SelectionChanged;
end;

procedure TCompletionPopup.OpenSource(AEditor: TSciEdit; ASource: TCompletionSource; APrefixStart, ACount,
  ASelected: Integer; const AColumnText: string);
begin
  CloseUp;
  FOnAcceptItem := nil;
  FOnAccepted := nil;
  FreeAndNil(FItems);
  FFiltered.Clear;
  FSource := ASource;
  FEditor := AEditor;
  FPrefixStart := APrefixStart;
  FAuto := False;
  if (FSource = nil) or (FEditor = nil) or (ACount <= 0) then Exit;
  Prepare;
  FTextLeft := 3 + Canvas.TextWidth(AColumnText) + 4;
  if FTextLeft < KindColWidth + 4 then FTextLeft := KindColWidth + 4;
  Count := ACount;
  ItemIndex := ASelected;
  Place(FTextLeft + 360);
  FActive := True;
end;

procedure TCompletionPopup.SetRows(ACount, ASelected: Integer);
begin
  if not FActive or (FSource = nil) then Exit;
  Count := ACount;
  ItemIndex := ASelected;
  FitHeight;
  Invalidate;
end;

procedure TCompletionPopup.DetachSource;
begin
  if FSource = nil then Exit;
  CloseUp;
  FSource := nil;
  Count := 0;
end;

function TCompletionPopup.StepSelection(Key: Word): Boolean;
var
  I: Integer;
begin
  Result := False;
  if not FActive then Exit;
  I := ItemIndex;
  case Key of
    VK_UP: Dec(I);
    VK_DOWN: Inc(I);
    VK_PRIOR: Dec(I, VisibleRows - 1);
    VK_NEXT: Inc(I, VisibleRows - 1);
    VK_HOME: I := 0;
    VK_END: I := Count - 1;
  else
    Exit;
  end;
  if I < 0 then I := 0;
  if I >= Count then I := Count - 1;
  ItemIndex := I;
  SelectionChanged;
  Result := True;
end;

function TCompletionPopup.DebugText: string;
var
  I: Integer;
begin
  Result := '';
  if not FActive then Exit;
  Result := Format('%d items, selected %d:', [Count, ItemIndex]);
  for I := 0 to Count - 1 do
  begin
    if I >= 12 then Break;
    if FSource <> nil then Result := Result + ' ' + FSource.RowText(I)
    else Result := Result + ' ' + PCIItem(FFiltered[I])^.Name;
  end;
end;

procedure TCompletionPopup.CloseUp;
begin
  FLinkRow := -1;
  if not FActive then Exit;
  FActive := False;
  HideList;
  SelectionChanged;
end;

procedure TCompletionPopup.SelectionChanged;
begin
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

function TCompletionPopup.SelectedItem: PCIItem;
begin
  if FActive and (FSource = nil) and (ItemIndex >= 0) and (ItemIndex < FFiltered.Count) then
    Result := PCIItem(FFiltered[ItemIndex])
  else
    Result := nil;
end;

function TCompletionPopup.ScreenRect: TRect;
begin
  GetWindowRect(Handle, Result);
end;

procedure TCompletionPopup.TextChanged;
var
  P: Integer;
begin
  if not FActive or (FSource <> nil) then Exit;
  P := FEditor.CaretPos;
  if (P < FPrefixStart) or ((P > FPrefixStart) and not FEditor.IsIdentChar(FEditor.CharAt(P - 1))) then
  begin
    CloseUp;
    Exit;
  end;
  ApplyFilter;
  if FFiltered.Count = 0 then
  begin
    CloseUp;
    Exit;
  end;
  { a list that opened by itself goes away once a reserved word has been typed out
    ("end" must not linger as the start of EndPaint) }
  if FAuto and IsPascalKeyword(CurrentPrefix) then
  begin
    CloseUp;
    Exit;
  end;
  FitHeight;
end;

procedure TCompletionPopup.Accept;
var
  It: PCIItem;
  P: Integer;
  Put: TCIItem;
  Done: TCompletionAcceptedEvent;
begin
  Done := nil;
  if not FActive or (FSource <> nil) then Exit;
  if (ItemIndex >= 0) and (ItemIndex < FFiltered.Count) then
  begin
    It := PCIItem(FFiltered[ItemIndex]);
    { a list whose items are not just names (code templates) inserts them itself }
    if Assigned(FOnAcceptItem) and FOnAcceptItem(It^, FPrefixStart) then
    begin
      CloseUp;
      Exit;
    end;
    P := FEditor.CaretPos;
    { also swallow the rest of an identifier the caret sits in }
    while FEditor.IsIdentChar(FEditor.CharAt(P)) do Inc(P);
    FEditor.Sci(SCI_SETTARGETSTART, FPrefixStart);
    FEditor.Sci(SCI_SETTARGETEND, P);
    FEditor.SciS(SCI_REPLACETARGET, Length(It^.Name), It^.Name);
    FEditor.GotoPos(FPrefixStart + Length(It^.Name));
    Put := It^;
    Done := FOnAccepted;
  end;
  CloseUp;
  if Assigned(Done) then Done(Put, FPrefixStart);
end;

procedure TCompletionPopup.AddItems(AItems: TCIItemList);
var
  I: Integer;
begin
  if not FActive or (FSource <> nil) or (FItems = nil) or (AItems = nil) or (AItems.Count = 0) then Exit;
  for I := 0 to AItems.Count - 1 do FItems.Add^ := AItems[I]^;
  AItems.Clear;
  FItems.Sort;
  ApplyFilter;
  FitHeight;
end;

{ D6 Studio's own list (an expert's takes its keys through its owner) }
function TCompletionPopup.HandleKey(var Key: Word; Shift: TShiftState): Boolean;
begin
  Result := False;
  if not FActive or (FSource <> nil) then Exit;
  case Key of
    VK_RETURN, VK_TAB:
      begin
        { Enter on a list that opened by itself, with the word already typed out in full:
          the user wants the new line, not the list }
        if FAuto and (Key = VK_RETURN) and SelectionIsTyped then
        begin
          CloseUp;
          Exit;
        end;
        Accept;
        Key := 0;
        Result := True;
        Exit;
      end;
    VK_ESCAPE:
      begin
        CloseUp;
        Key := 0;
        Result := True;
        Exit;
      end;
    VK_LEFT, VK_RIGHT, VK_HOME, VK_END:
      begin
        CloseUp;
        Exit;
      end;
  end;
  if StepSelection(Key) then
  begin
    Key := 0;
    Result := True;
  end;
end;

function TCompletionPopup.HandleChar(Ch: Char): Boolean;
begin
  Result := False;
  if not FActive or (FSource <> nil) then Exit;
  if Ch in ['.', '(', ';', ',', ')', '[', ']', ' ', ':', '=', '+', '-', '*', '/'] then
  begin
    { a list the user asked for completes the word before the symbol (Delphi 6); a list that
      opened by itself never changes what was typed - only Enter or Tab accept from it }
    if not FAuto and (CurrentPrefix <> '') and (ItemIndex >= 0) then
    begin
      Accept;
      Result := True;
    end
    else
      CloseUp;
  end;
end;

procedure TCompletionPopup.DrawItem(Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
  It: PCIItem;
  S: string;
  Back, KindFore, TextFore: TColor;
begin
  if FSource <> nil then
  begin
    if (Index >= 0) and (Index < Count) then FSource.DrawRow(Self, Index, Rect, odSelected in State);
    Exit;
  end;
  if (Index < 0) or (Index >= FFiltered.Count) then Exit;
  It := PCIItem(FFiltered[Index]);
  if odSelected in State then
  begin
    Back := clHighlight;
    KindFore := clHighlightText;
    TextFore := clHighlightText;
  end
  else
  begin
    Back := ElementBack(EditorOptions.Colors, eeCompletion);
    KindFore := KindColor(It^.Kind);
    TextFore := ElementFore(EditorOptions.Colors, eeCompletion);
  end;
  S := '';
  if It^.Kind in [ckProcedure, ckFunction, ckConstructor, ckDestructor] then
  begin
    if It^.Params <> '' then S := '(' + It^.Params + ')';
    if It^.TypeName <> '' then S := S + ': ' + It^.TypeName;
    if S = '' then S := ';';
  end
  else if It^.Kind = ckTemplate then
    S := '  ' + It^.TypeName                 // its description
  else if It^.TypeName <> '' then
    S := ': ' + It^.TypeName;
  { a name of a unit not used: its unit, dimmed as a template's kind }
  DrawCompletionRow(Canvas.Handle, Rect, KindWord(It^.Kind), It^.Name, S, KindFore, TextFore, Back,
    StyledFont(Font, EditorOptions.Colors[KindElement(It^.Kind)]), Font.Handle, FBold.Handle, KindColWidth,
    It^.UseUnit, UIBlend(TextFore, Back, 55));
end;

procedure TCompletionPopup.DblClick;
begin
  inherited;
  if FSource <> nil then
  begin
    if ItemIndex >= 0 then FSource.RowDblClick(ItemIndex);
  end
  else
    Accept;
end;

{ the row at a client Y (-1: below the rows) }
function TCompletionPopup.RowAt(Y: Integer): Integer;
begin
  Result := -1;
  if (ItemHeight <= 0) or (Y < 0) then Exit;
  Result := TopIndex + Y div ItemHeight;
  if Result >= Count then Result := -1;
end;

{ an expert's row may be a link (IOTACodeInsightManager.IsViewerBrowsable): the hand over it }
procedure TCompletionPopup.WMMouseMove(var Message: TWMMouseMove);
var
  Row: Integer;
begin
  inherited;
  Row := -1;
  if FActive and (FSource <> nil) then
  begin
    Row := RowAt(Message.YPos);
    if (Row >= 0) and not FSource.RowLink(Row) then Row := -1;
  end;
  if Row <> FLinkRow then
  begin
    FLinkRow := Row;
    if Row >= 0 then Windows.SetCursor(Screen.Cursors[crHandPoint])
    else Windows.SetCursor(LoadCursor(0, IDC_ARROW));
  end;
end;

{ a click on the chosen row of an expert's list while it is a link browses (Delphi's viewer) }
procedure TCompletionPopup.WMLButtonDown(var Message: TWMLButtonDown);
var
  Row: Integer;
begin
  if FActive and (FSource <> nil) then
  begin
    Row := RowAt(Message.YPos);
    if (Row >= 0) and (Row = ItemIndex) and FSource.RowLink(Row) then
    begin
      FSource.RowBrowse(Row);
      Exit;
    end;
  end;
  inherited;
  SelectionChanged;
end;

procedure TCompletionPopup.WMSetCursor(var Message: TWMSetCursor);
begin
  if FActive and (FSource <> nil) and (FLinkRow >= 0) and (Message.HitTest = HTCLIENT) then
  begin
    Windows.SetCursor(Screen.Cursors[crHandPoint]);
    Message.Result := 1;
  end
  else
    inherited;
end;

{ ---------------------------------------------------------------- TParamHintWindow }

constructor TParamHintWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDelimiter := '; ';
end;

function TParamHintWindow.GetShowing: Boolean;
begin
  Result := TipShown;
end;

procedure TParamHintWindow.ShowHints(const ScreenPt: TPoint; const AHints: TCIParamHintArray;
  AActiveParam, LineSpace: Integer; const ADelimiter: string);
var
  Lines: TTipLines;
  Runs: TTipRuns;
  I, J, N: Integer;
  Style: TFontStyles;
begin
  FHints := AHints;
  FActiveParam := AActiveParam;
  FDelimiter := ADelimiter;
  FPoint := ScreenPt;
  FLineSpace := LineSpace;
  if Length(FHints) = 0 then
  begin
    HideHints;
    Exit;
  end;
  Lines := nil;
  for I := 0 to High(FHints) do
  begin
    Runs := nil;
    N := Length(FHints[I].Params);
    if N = 0 then
      AddTipRun(Runs, '*No parameters expected*', clGrayText, [fsItalic], False)
    else
      for J := 0 to N - 1 do
      begin
        { the parameter at the caret bold, on the accent box when there are others to tell it from
          (bold alone does not show with every font: a semi-bold face is drawn the same in bold),
          the delimiter after it plain }
        if J = FActiveParam then Style := [fsBold] else Style := [];
        AddCodeRuns(Runs, FHints[I].Params[J], True, Style, (J = FActiveParam) and (N > 1));
        if J < N - 1 then AddCodeRuns(Runs, FDelimiter, True);
      end;
    AddTipLine(Lines, Runs);
  end;
  AppendTipLines(Lines, DocLines);
  { the caret's line ends LineSpace above ScreenPt: below it, above it where the work area ends }
  ShowLines(Lines, Rect(ScreenPt.X, ScreenPt.Y - LineSpace, ScreenPt.X + 1, ScreenPt.Y), nil);
end;

{ the size follows the bold parameter's width }
procedure TParamHintWindow.SetActive(AActiveParam: Integer);
begin
  if Showing and (AActiveParam <> FActiveParam) then
    ShowHints(FPoint, FHints, AActiveParam, FLineSpace, FDelimiter);
end;

procedure TParamHintWindow.SetDoc(const ADoc: TDocComment; ADocHint: Integer);
begin
  FDoc := ADoc;
  FDocHint := ADocHint;
end;

{ the routine's documentation, its text and the parameter at the caret's (an XML doc comment's <param>) }
function TParamHintWindow.DocLines: TTipLines;
var
  D: TDocComment;
  Name, T: string;
begin
  Result := nil;
  if DocEmpty(FDoc) or (FDocHint < 0) or (FDocHint > High(FHints)) then Exit;
  D.Text := FDoc.Text;
  D.Params := '';
  if (FActiveParam >= 0) and (FActiveParam <= High(FHints[FDocHint].Names)) then
  begin
    Name := FHints[FDocHint].Names[FActiveParam];
    T := DocParamText(FDoc, Name);
    if T <> '' then D.Params := Name + '=' + T;
  end;
  if not DocEmpty(D) then Result := DocTipLines(DocCommentText(D));
end;

procedure TParamHintWindow.HideHints;
begin
  if Showing then HideTip;
end;

procedure FreeStyleFonts;
var
  I: Integer;
begin
  for I := Low(StyleFonts) to High(StyleFonts) do FreeAndNil(StyleFonts[I]);
end;

initialization
finalization
  FreeStyleFonts;
end.

