{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdHints;

{ D6 Studio - the hints. Every hint has the look of D6 Studio's menus: the
  window's ground, a flat 1 px border, square corners, Windows' drop shadow and room around the
  text; it appears at once, without a fade. TSdHintWindow is the VCL's hint window
  (HintWindowClass: the hints of the tool buttons and the controls, the form designer's names);
  TSdCodeTip shows code in the editor's font and colours - the declaration under the mouse, an
  expert's hint, the parameter hints (SdCompletion); TSdValueTip is the debugger's value under the
  mouse, a tree whose rows open with a click. }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, ExtCtrls, SdDbgEval;

type
  { a piece of a line of a tip: its text, colour and style, in the code's font (the code
    editor's) or the UI font; Boxed: on the accent box (the parameter at the caret) }
  TTipRun = record
    Text: string;
    Color: TColor;
    Style: TFontStyles;
    Code: Boolean;
    Boxed: Boolean;
  end;
  TTipRuns = array of TTipRun;

  { how a line of a tip is laid out: tlCode - code or a message, wrapped at the tip's width, the rest two
    blanks in; tlText - a paragraph or a list item of a comment, wrapped at the text's width under its
    first word, an item's bullet or number before it; tlPre - a comment's preformatted line, never
    wrapped (cut with '...'); tlGap - half a line between two paragraphs of a comment }
  TTipLineKind = (tlCode, tlText, tlPre, tlGap);

  { a line of a tip; Rule: a flat line across the tip above it; Level: the lists a comment's line lies
    in; Marker: a list item's ('-', '*', '+' a bullet; '1.' ...), '' none }
  TTipLine = record
    Runs: TTipRuns;
    Rule: Boolean;
    Kind: TTipLineKind;
    Level: Integer;
    Marker: string;
  end;
  TTipLines = array of TTipLine;

  { the font a run is drawn in: the code's (the code editor's) or the UI font, in Style }
  TTipFontOf = function(Code: Boolean; Style: TFontStyles): TFont of object;

  { The frame of every hint: a topmost pop-up of the program's window that never takes the
    activation; the flat border over its 1 px frame, the ground and the content painted through
    one buffer (no erase). Shown at once, never by the VCL (it stays not Visible). }
  TSdTipWindow = class(THintWindow)
  private
    FBuffer: TBitmap;
    FTipShown: Boolean;
    FSource: TObject;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMNCPaint(var Message: TMessage); message WM_NCPAINT;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure NCPaint(DC: HDC); override;
    procedure Paint; override;
    { the content on DC in R - the client inside the padding -, on the ground already painted }
    procedure PaintContent(DC: HDC; const R: TRect); virtual;
    { the window made, owned by the program's window as the VCL's hints are }
    procedure TipHandleNeeded;
    { at R (screen: the window's bounds), topmost, not activated, painted at once }
    procedure ShowAt(const R: TRect);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure HideTip; virtual;
    property TipShown: Boolean read FTipShown;
    { what the tip is shown for (an editor): a page closes only its own tips }
    property Source: TObject read FSource write FSource;
  end;

  { the VCL's hint window (HintWindowClass, InstallHintWindow): the hint's lines in the UI font,
    wrapped in the width the VCL allows; the part of a line after a tab - a shortcut key - in grey
    at the line's right end }
  TSdHintWindow = class(TSdTipWindow)
  protected
    procedure PaintContent(DC: HDC; const R: TRect); override;
  public
    procedure ActivateHint(Rect: TRect; const AHint: string); override;
    function CalcHintRect(MaxWidth: Integer; const AHint: string; AData: Pointer): TRect; override;
  end;

  { a tip of lines of runs: code in the editor's font and colours. The mouse goes through it }
  TSdCodeTip = class(TSdTipWindow)
  private
    FLines: TTipLines;
    FWrap: Integer;              // the width its lines wrap in
    FTextWrap: Integer;          // ... a comment's text (TipTextWidth)
    function TakeLines(const ALines: TTipLines; ASource: TObject; Ground: TColor; const At: TPoint): TSize;
  protected
    procedure PaintContent(DC: HDC; const R: TRect); override;
  public
    { ALines for the text at Line (screen: Line.Left where the text starts, Top and Bottom its
      line's): below the line, else above it, else on the side with more room on the work area of
      Line's monitor; at most 120 characters of the code wide (TipMaxChars) - a longer line wraps.
      Ground: the tip's ground (an editor's text in its own colours: the editor's) }
    procedure ShowLines(const ALines: TTipLines; const Line: TRect; ASource: TObject;
      Ground: TColor = clWindow);
    { ALines beside Anchor (screen): left of it, its middle level with Anchor's, else right of it
      when the work area of Anchor's monitor has no room on the left; as wide as ShowLines' }
    procedure ShowLinesBeside(const ALines: TTipLines; const Anchor: TRect; ASource: TObject;
      Ground: TColor = clWindow);
    function DebugText: string;  // the lines' texts, '|' after each, '--|' for a rule (tests)
  end;

  { the rows of an item of the value tip that is opened: Expr's members or elements }
  TValueTipChildren = function(const Expr: string; out Vars: TDbgVarArray): Boolean of object;

  { The debugger's value under the mouse: a tree in two columns,
    the names and the values. An item with members opens and closes with a click on its row - its
    rows are asked for then. It takes the mouse (not the activation): it stays while the pointer
    is on it or on the text it is shown for, and scrolls when it is longer than the room beside its
    line. }
  TSdValueTip = class(TSdTipWindow)
  private
    FNodes: TList;               // every item made (TValueNode)
    FRoot: TObject;              // the first item: the value shown
    FRows: TList;                // the rows shown, in order
    FTopRow: Integer;            // the first row in view
    FPageRows: Integer;          // rows in view
    FHotRow: Integer;            // the row under the pointer (-1: none)
    FWheel: Integer;             // a part of a wheel notch not used yet
    FChildren: TValueTipChildren;
    FExpr: string;
    FHover, FLine: TRect;        // the text it is shown for and that text's line (screen)
    FAbove: Boolean;             // ... above the line: its bottom stays at the line
    FTimer: TTimer;
    FRowH, FGlyph, FValueX: Integer;     // the layout: row height, glyph size, the values' column
    procedure WMNCHitTest(var Message: TWMNCHitTest); message WM_NCHITTEST;
    procedure WMMouseActivate(var Message: TWMMouseActivate); message WM_MOUSEACTIVATE;
    procedure WMMouseMove(var Message: TWMMouseMove); message WM_MOUSEMOVE;
    procedure WMMouseLeave(var Message: TMessage); message WM_MOUSELEAVE;
    procedure WMLButtonDown(var Message: TWMLButtonDown); message WM_LBUTTONDOWN;
    procedure WMLButtonDblClk(var Message: TWMLButtonDblClk); message WM_LBUTTONDBLCLK;
    procedure WMMouseWheel(var Message: TWMMouseWheel); message WM_MOUSEWHEEL;
    procedure WMVScroll(var Message: TWMVScroll); message WM_VSCROLL;
    procedure WMThemeChanged(var Message: TMessage); message WM_THEMECHANGED;
    procedure TimerTick(Sender: TObject);
    function NewNode(const V: TDbgVar; Level: Integer): TObject;
    procedure ClearNodes;
    procedure Load(Node: TObject);
    procedure Toggle(Row: Integer);
    procedure Layout(Place: Boolean);
    function SwatchWidth(Node: TObject): Integer;
    function RowAt(Y: Integer): Integer;
    procedure ScrollTo(Row: Integer);
    procedure SetHotRow(Row: Integer);
    procedure InvalidateRow(Row: Integer);
  protected
    procedure PaintContent(DC: HDC; const R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Root's value for the text Hover (screen) on the line Line; the rows of an item that is
      opened come from AChildren. A record, or an array of records, shows its members at once }
    procedure ShowValue(const Root: TDbgVar; const Hover, Line: TRect; ASource: TObject;
      AChildren: TValueTipChildren);
    procedure HideTip; override;
    { the expression shown (Root.Name) }
    property Expr: string read FExpr;
    { rows, first row in view, rows in view, row height, glyph size, the values' column, above
      the line; then a row each: level, '+' closed / '-' open / ' ', name '=' what it shows
      (tests: the row of client y Y is FirstRow + (Y - 4) div RowHeight - 4 px: TipPadY) }
    function DebugText: string;
  end;

{ D6 Studio's hint window for the VCL (HintWindowClass) on the window's ground: once, at the start }
procedure InstallHintWindow;
{ a run of S at the end of Runs (it continues the last one when it looks the same) }
procedure AddTipRun(var Runs: TTipRuns; const S: string; Color: TColor; Style: TFontStyles; Code: Boolean;
  Boxed: Boolean = False);
{ Pascal code S as runs in the editor's colours (its tokens, SdPasLex): reserved words, strings,
  numbers, comments, directives as the Color page has them. Decl - a declaration: its directives
  are reserved words too (out, stdcall, overload, read ...) where they name nothing. Extra styles
  every run, Boxed puts them on the accent box (the parameter at the caret: bold, boxed) }
procedure AddCodeRuns(var Runs: TTipRuns; const S: string; Decl: Boolean; Extra: TFontStyles = [];
  Boxed: Boolean = False);
{ Runs on one line from X in R (its top and bottom, the text centred there), cut with '...' where
  they pass R.Right; each run in FontOf's font (nil: the tips' - the editor's font without its zoom,
  or the UI font) }
procedure DrawRunsCut(DC: HDC; const Runs: TTipRuns; X: Integer; const R: TRect; FontOf: TTipFontOf = nil);
{ Runs as a line at the end of Lines (Rule: a flat line above it) }
procedure AddTipLine(var Lines: TTipLines; const Runs: TTipRuns; Rule: Boolean = False);
{ a declaration's hint of code insight (TCodeInsight.GetHint: the declaration, a line break, its
  place): the declaration as code, its documentation (Doc: lines, SdDocComment.DocCommentText; '' none), a rule,
  the place in grey in the UI font }
function DeclTipLines(const Hint: string; const Doc: string = ''): TTipLines;
{ a declaration's documentation (SdDocComment.DocCommentText's blocks) as lines in the text's colour: its
  paragraphs and list items in the UI font, its preformatted lines in the code's, half a line between
  two paragraphs }
function DocTipLines(const Doc: string): TTipLines;
{ the width a code tip wraps a comment's text in (tlText): as wide as its other lines - the declaration
  -, but at least DocMinChars and at most DocMaxChars characters of the code's font, and never wider than
  Width, the tip's own; Width when Lines hold no such text }
function TipTextWidth(const Lines: TTipLines; Width: Integer): Integer;
{ Lines as a code tip lays them out in Width and its comment's text in TextWidth: a line each as it is
  drawn (a wrapped line of code two blanks in, a comment's list item with its marker and the lines under
  it two blanks in, a preformatted line after SdDocComment.DocPreMark, '' a paragraph's gap) - tests }
function TipLinesLaidOut(const Lines: TTipLines; Width, TextWidth: Integer): string;
{ a text's lines in the code's font, not coloured (an expert's hint: its language is its own) }
function TextTipLines(const Text: string): TTipLines;
{ Error Insight's messages, a line each in the UI font, in the colour of its marks }
function ErrorTipLines(const Msgs: array of string): TTipLines;
{ ... its hints' (code nothing uses), in the tip's text colour }
function HintTipLines(const Msgs: array of string): TTipLines;
{ More after Lines - a rule above them when Lines has some }
procedure AppendTipLines(var Lines: TTipLines; const More: TTipLines);

implementation

uses
  Forms, Math, SdUI, SdPasLex, SdEditorThemes, SdEditorOptions, SdDocComment;

const
  TipPadX = 8;                    // room left and right of a hint's text (the tabs' padding)
  TipPadY = 4;                    // ... above and below it
  TipMaxChars = 120;              // the widest code tip and value row: characters of the code's font
  DocMinChars = 50;               // a comment's text in a code tip: at least this wide (characters of the code's font) ...
  DocMaxChars = 80;               // ... and at most this wide, else as wide as the declaration (TipTextWidth)
  TipShortcutGap = 2 * TipPadX;   // between a hint's text and its shortcut key
  TipRuleGap = TipPadY;           // above and below a rule
  TipLineGap = 2;                 // between two lines of a code tip
  TipBoxPadX = 2;                 // the accent box of the parameter at the caret: beside its text
  TipBoxPadY = TipLineGap div 2;  // ... above and below it - two lines' boxes never overlap
  GlyphGap = 2;                   // between a value row's glyph and its name
  ValueTipMaxRows = 40;           // the rows a value tip shows; more scroll
  ValueTipWheelRows = 3;          // rows per notch of the wheel
  ValueTipPoll = 100;             // ms between two looks where the pointer is

type
  { an item of the value tip's tree }
  TValueNode = class
  public
    Name, Value, TypeName, Expr: string;
    Level: Integer;
    Expandable, Expanded, Loaded: Boolean;
    Swatch: Boolean;             // a colour's swatch before its value: SwatchColor
    SwatchColor: TColor;
    Children: TList;             // its items once loaded (owned by the tip's list)
    Runs: TTipRuns;              // what its row shows as its value (ValueRuns) ...
    RunsMade, RunsOpen: Boolean; // ... made, for the item open or not (its type then)
    destructor Destroy; override;
  end;

destructor TValueNode.Destroy;
begin
  Children.Free;
  inherited Destroy;
end;

{ --- fonts and text ------------------------------------------------------------------------- }

var
  TipFonts: array[Boolean, Boolean, Boolean] of TFont;   // [Code, Bold, Italic]
  TipFontKey: array[Boolean] of string;                  // the face and size they were made for
  MeasureDC: HDC;                                         // text measured without a window

function FontKey(Code: Boolean): string;
begin
  if Code then
    Result := EditorOptions.FontName + '|' + IntToStr(EditorOptions.FontSize)
  else if UIFont <> nil then
    Result := UIFont.Name + '|' + IntToStr(UIFont.Size)
  else
    Result := '';
end;

{ the code's font (the editor's: Editor Options' font and size, not the zoom) or the UI font, in
  Style; made again when Editor Options or the UI font changed }
function TipFont(Code: Boolean; Style: TFontStyles): TFont;
var
  B, I: Boolean;
  K: string;
begin
  K := FontKey(Code);
  if K <> TipFontKey[Code] then
  begin
    for B := False to True do
      for I := False to True do
        FreeAndNil(TipFonts[Code, B, I]);
    TipFontKey[Code] := K;
  end;
  B := fsBold in Style;
  I := fsItalic in Style;
  Result := TipFonts[Code, B, I];
  if Result <> nil then Exit;
  Result := TFont.Create;
  if Code then
  begin
    Result.Name := EditorOptions.FontName;
    if EditorOptions.FontSize > 0 then Result.Size := EditorOptions.FontSize;
    Result.Charset := DEFAULT_CHARSET;
  end
  else if UIFont <> nil then
    Result.Assign(UIFont);
  Result.Color := clWindowText;
  Result.Style := Style * [fsBold, fsItalic];
  TipFonts[Code, B, I] := Result;
end;

function TipDC: HDC;
begin
  if MeasureDC = 0 then MeasureDC := CreateCompatibleDC(0);
  Result := MeasureDC;
end;

{ the height of the text of DC's font (tmHeight) }
function DCTextHeight(DC: HDC): Integer;
var
  TM: TTextMetric;
begin
  GetTextMetrics(DC, TM);
  Result := TM.tmHeight;
end;

{ Chars average characters of the code's font }
function CodeWidth(Chars: Integer): Integer;
var
  TM: TTextMetric;
  Old: HGDIOBJ;
begin
  Old := SelectObject(TipDC, TipFont(True, []).Handle);
  GetTextMetrics(TipDC, TM);
  SelectObject(TipDC, Old);
  Result := Chars * TM.tmAveCharWidth;
end;

{ the colours of code in a tip: the editor theme's while its ground is light, else D6 Studio's
  Light theme's - a tip has the window's ground }
procedure TipColors(var C: TEditorColors);
begin
  C := EditorOptions.Colors;
  if EditorIsDark(C) then BuiltinThemeColors(DefaultThemeName, C);
end;

{ ... of a variable's name (the completion list's colour of variables) }
function TipVariableColor: TColor;
var
  C: TEditorColors;
begin
  TipColors(C);
  Result := ElementFore(C, eeCompVariable);
end;

{ the flat line between a declaration and its place (the menus' separator) }
function RuleColor: TColor;
begin
  Result := UISeparatorColor(clWindow);
end;

procedure AddTipRun(var Runs: TTipRuns; const S: string; Color: TColor; Style: TFontStyles; Code: Boolean;
  Boxed: Boolean);
var
  N: Integer;
begin
  if S = '' then Exit;
  N := Length(Runs);
  if (N > 0) and (Runs[N - 1].Color = Color) and (Runs[N - 1].Style = Style) and (Runs[N - 1].Code = Code) and
    (Runs[N - 1].Boxed = Boxed) then
    Runs[N - 1].Text := Runs[N - 1].Text + S
  else
  begin
    SetLength(Runs, N + 1);
    Runs[N].Text := S;
    Runs[N].Color := Color;
    Runs[N].Style := Style;
    Runs[N].Code := Code;
    Runs[N].Boxed := Boxed;
  end;
end;

procedure AddTipLine(var Lines: TTipLines; const Runs: TTipRuns; Rule: Boolean);
var
  N: Integer;
begin
  N := Length(Lines);
  SetLength(Lines, N + 1);
  Lines[N].Runs := Runs;
  Lines[N].Rule := Rule;
  Lines[N].Kind := tlCode;
  Lines[N].Level := 0;
  Lines[N].Marker := '';
end;

{ a directive word of a declaration that is one there: not a name - not after a routine's or a
  property's word or a '.', not before ':', ',', '=', '(', '[' or ')' }
function DirectiveHere(Toks: TRawToks; I: Integer): Boolean;
var
  J: Integer;
begin
  Result := False;
  J := I - 1;
  while (J >= 0) and (Toks.T[J].Kind = tkComment) do Dec(J);
  if (J >= 0) and (Toks.IsSy(J, syDot) or (Toks.T[J].Keyword in [kwProcedure, kwFunction, kwConstructor,
    kwDestructor, kwProperty])) then Exit;
  J := Toks.NextCode(I);
  if (J < Toks.N) and (Toks.T[J].Kind = tkSymbol) and
    (Toks.T[J].Symbol in [syColon, syComma, syEqual, syLParen, syLBracket, syRParen]) then Exit;
  Result := True;
end;

{ the element of the Color page that token I has (as the editor's Pascal lexer colours it) }
function TokenElement(Toks: TRawToks; I: Integer; Decl: Boolean): TEditorElement;
begin
  case Toks.T[I].Kind of
    tkKeyword: Result := eeReservedWord;
    tkString: Result := eeString;
    tkNumber:
      if Toks.T[I].Ptr^ = '$' then Result := eeHex else Result := eeNumber;
    tkComment:
      if Toks.IsDirective(I) then Result := eeDirective else Result := eeComment;
    tkSymbol: Result := eeSymbol;
  else
    if Decl and (Toks.T[I].Directive <> dvNone) and DirectiveHere(Toks, I) then
      Result := eeReservedWord
    else
      Result := eeIdentifier;
  end;
end;

procedure AddCodeRuns(var Runs: TTipRuns; const S: string; Decl: Boolean; Extra: TFontStyles;
  Boxed: Boolean);
var
  C: TEditorColors;
  Toks: TRawToks;
  I, P: Integer;

  procedure Add(const Text: string; E: TEditorElement);
  var
    St: TFontStyles;
  begin
    St := Extra;
    if E <> eePlainText then          // the blanks between the tokens; no underline in a tip
      St := St + (ElementFontStyles(C[E]) - [fsUnderline]);
    AddTipRun(Runs, Text, ElementFore(C, E), St, True, Boxed);
  end;

begin
  TipColors(C);
  Toks := TRawToks.Create(S, True);
  try
    P := 0;
    for I := 0 to Toks.N - 1 do
    begin
      if Toks.T[I].Start > P then Add(Copy(S, P + 1, Toks.T[I].Start - P), eePlainText);
      Add(Copy(S, Toks.T[I].Start + 1, Toks.T[I].Len), TokenElement(Toks, I, Decl));
      P := Toks.T[I].Start + Toks.T[I].Len;
    end;
    if P < Length(S) then Add(Copy(S, P + 1, MaxInt), eePlainText);
  finally
    Toks.Free;
  end;
end;

function DocTipLines(const Doc: string): TTipLines;
var
  L: TStringList;
  I, N, Level: Integer;
  C: TEditorColors;
  Runs: TTipRuns;
  Kind: TDocBlockKind;
  Marker, Text: string;
begin
  Result := nil;
  TipColors(C);
  L := TStringList.Create;
  try
    L.Text := Doc;
    for I := 0 to L.Count - 1 do
    begin
      ReadDocBlock(L[I], Kind, Level, Marker, Text);
      Runs := nil;
      AddTipRun(Runs, Text, ElementFore(C, eePlainText), [], Kind = dbPre);
      AddTipLine(Result, Runs);
      N := High(Result);
      case Kind of
        dbGap: Result[N].Kind := tlGap;
        dbPre: Result[N].Kind := tlPre;
      else
        Result[N].Kind := tlText;
      end;
      Result[N].Level := Level;
      Result[N].Marker := Marker;
    end;
  finally
    L.Free;
  end;
end;

function DeclTipLines(const Hint: string; const Doc: string = ''): TTipLines;
var
  P: Integer;
  Decl, Place: string;
  Runs: TTipRuns;
begin
  Result := nil;
  Decl := Hint;
  Place := '';
  P := Pos(#10, Hint);
  if P > 0 then
  begin
    Decl := TrimRight(Copy(Hint, 1, P - 1));
    Place := Trim(Copy(Hint, P + 1, MaxInt));
  end;
  Runs := nil;
  AddCodeRuns(Runs, Decl, True);
  AddTipLine(Result, Runs);
  if Doc <> '' then AppendTipLines(Result, DocTipLines(Doc));
  if Place <> '' then
  begin
    Runs := nil;
    AddTipRun(Runs, Place, clGrayText, [], False);
    AddTipLine(Result, Runs, True);
  end;
end;

{ messages, a line each in the UI font, in Color - ErrorMarkColor's (Hint False), the text's (True) }
function MessageTipLines(const Msgs: array of string; Hint: Boolean): TTipLines;
var
  I: Integer;
  C: TEditorColors;
  Color: TColor;
  Runs: TTipRuns;
begin
  Result := nil;
  TipColors(C);
  if Hint then Color := ElementFore(C, eePlainText) else Color := ErrorMarkColor(C);
  for I := Low(Msgs) to High(Msgs) do
  begin
    Runs := nil;
    AddTipRun(Runs, Msgs[I], Color, [], False);
    AddTipLine(Result, Runs);
  end;
end;

function ErrorTipLines(const Msgs: array of string): TTipLines;
begin
  Result := MessageTipLines(Msgs, False);
end;

function HintTipLines(const Msgs: array of string): TTipLines;
begin
  Result := MessageTipLines(Msgs, True);
end;

procedure AppendTipLines(var Lines: TTipLines; const More: TTipLines);
var
  I, N: Integer;
begin
  N := Length(Lines);
  SetLength(Lines, N + Length(More));
  for I := 0 to High(More) do Lines[N + I] := More[I];
  if (N > 0) and (Length(More) > 0) then Lines[N].Rule := True;
end;

function TextTipLines(const Text: string): TTipLines;
var
  L: TStringList;
  I: Integer;
  C: TEditorColors;
  Runs: TTipRuns;
begin
  Result := nil;
  TipColors(C);
  L := TStringList.Create;
  try
    L.Text := StringReplace(Text, #9, '  ', [rfReplaceAll]);
    for I := 0 to L.Count - 1 do
    begin
      Runs := nil;
      AddTipRun(Runs, L[I], ElementFore(C, eePlainText), [], True);
      AddTipLine(Result, Runs);
    end;
  finally
    L.Free;
  end;
end;

type
  { a pass of LayoutTipLines: measure only, draw the accent boxes, draw the text }
  TTipPass = (tpMeasure, tpBoxes, tpText);

  { a word of a comment's line: its run, its text with the blanks after it, its width without them (TW)
    and with them (W) }
  TTipWord = record
    Run: Integer;
    Text: string;
    TW, W: Integer;
  end;

{ Lines on DC from X, Y, each as its Kind says:
  - tlCode in Width: a line longer than Width wraps at its spaces, the rest two spaces further in, a word
    longer than Width is cut with '...'; boxed runs on one accent box per line;
  - tlText in TextWidth: wrapped at its spaces, its lines under its first word, a list item's bullet or
    number before it in a gutter, each list it lies in a gutter further in; its last line never holds one
    word alone when the line above can give it its last;
  - tlPre in its runs' font (the code's), not wrapped: cut with '...' at Width;
  - tlGap: half a line.
  At most MaxDocLines lines of a comment (tlText, tlPre), the last then ending with ' ...'. TipLineGap
  between two lines, a rule above a line that has one, from RuleX1 to RuleX2. What Pass draws: nothing,
  the boxes, the text (and the rules) - the boxes first, as the text is drawn over them. Capture: each
  line's text as it is laid out (TipLinesLaidOut). The size the lines take: one routine measures and
  draws, so that they always agree. }
function LayoutTipLines(DC: HDC; const Lines: TTipLines; X, Y, Width, TextWidth: Integer; Pass: TTipPass;
  RuleX1, RuleX2: Integer; Capture: TStrings = nil): TSize;
var
  L, Y0, Right, DocLeft, Gutter: Integer;
  BoxL, BoxR, BoxY, BoxH: Integer;     // the accent box being gathered (BoxL < 0: none)
  Old: HGDIOBJ;

  procedure FlushBox;
  begin
    if (BoxL >= 0) and (Pass = tpBoxes) then
      UIFill(DC, Rect(BoxL - TipBoxPadX, BoxY - TipBoxPadY, BoxR + TipBoxPadX, BoxY + BoxH + TipBoxPadY),
        UIAccentTint(clWindow));
    BoxL := -1;
  end;

  { what is laid out reaches R at the right }
  procedure Reach(R: Integer);
  begin
    if R > Right then Right := R;
  end;

  { a comment's line comes after line L before a line of another kind }
  function DocFollows(L: Integer): Boolean;
  var
    J: Integer;
  begin
    Result := False;
    for J := L + 1 to High(Lines) do
      if Lines[J].Kind in [tlText, tlPre] then
      begin
        Result := True;
        Exit;
      end
      else if Lines[J].Kind = tlCode then
        Exit;
  end;

  { a line of code or a message in Width }
  procedure LayCode(const Line: TTipLine);
  var
    K, P, Q, CX, LineH, H, Indent, W, TW: Integer;
    Run: TTipRun;
    Word, Shown: string;
    Fresh: Boolean;          // the line just wrapped: spaces at its start go
    R: TRect;
  begin
    CX := X;
    LineH := 0;
    Indent := -1;
    Fresh := False;
    Shown := '';
    for K := 0 to High(Line.Runs) do
    begin
      Run := Line.Runs[K];
      SelectObject(DC, TipFont(Run.Code, Run.Style).Handle);
      H := DCTextHeight(DC);
      if Indent < 0 then Indent := UITextWidth(DC, '  ');
      if H > LineH then LineH := H;
      { word by word: a word with the spaces after it }
      P := 1;
      while P <= Length(Run.Text) do
      begin
        Q := P;
        while (Q <= Length(Run.Text)) and (Run.Text[Q] <> ' ') do Inc(Q);
        while (Q <= Length(Run.Text)) and (Run.Text[Q] = ' ') do Inc(Q);
        Word := Copy(Run.Text, P, Q - P);
        P := Q;
        TW := UITextWidth(DC, TrimRight(Word));
        if (CX > X) and not Fresh and (CX + TW > X + Width) then
        begin
          FlushBox;
          if Capture <> nil then Capture.Add(TrimRight(Shown));
          Shown := '  ';
          Inc(Y, LineH + TipLineGap);
          LineH := H;
          CX := X + Indent;
          Fresh := True;
        end;
        if Fresh then
        begin
          if Trim(Word) = '' then Continue;
          Fresh := False;
        end;
        Shown := Shown + Word;
        W := UITextWidth(DC, Word);
        if CX + TW > X + Width then
        begin
          { longer than the whole width: cut }
          if Pass = tpText then
          begin
            R := Rect(CX, Y, X + Width, Y + H);
            UIText(DC, TrimRight(Word), R, DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS, Run.Color);
          end;
          TW := X + Width - CX;
          W := TW;
        end
        else if Pass = tpText then
        begin
          R := Rect(CX, Y, CX + W, Y + H);
          UIText(DC, Word, R, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP, Run.Color);
        end;
        { a boxed run's words (not its spaces at the end) make the box; any other word ends it }
        if not Run.Boxed then
          FlushBox
        else if TW > 0 then
        begin
          if BoxL < 0 then
          begin
            BoxL := CX;
            BoxY := Y;
            BoxH := H;
          end;
          BoxR := CX + TW;
        end;
        Reach(CX + TW);
        Inc(CX, W);
      end;
    end;
    FlushBox;
    if LineH = 0 then LineH := DCTextHeight(DC);     // an empty line
    Inc(Y, LineH);
    if Capture <> nil then Capture.Add(TrimRight(Shown));
  end;

  { a comment's preformatted line: in its runs' font (the code's), not wrapped - cut with '...' at Width;
    Last: the comment's last line shown while more of it follows, ' ...' after it }
  procedure LayPre(const Line: TTipLine; Last: Boolean);
  var
    K, CX, W, H, LineH: Integer;
    S, Shown: string;
    R: TRect;
  begin
    CX := X + Line.Level * Gutter;
    LineH := 0;
    Shown := '';
    for K := 0 to High(Line.Runs) do
    begin
      SelectObject(DC, TipFont(Line.Runs[K].Code, Line.Runs[K].Style).Handle);
      H := DCTextHeight(DC);
      if H > LineH then LineH := H;
      S := Line.Runs[K].Text;
      if Last and (K = High(Line.Runs)) then S := S + ' ...';
      Shown := Shown + S;
      if CX >= X + Width then Continue;
      W := UITextWidth(DC, S);
      R := Rect(CX, Y, Min(CX + W, X + Width), Y + H);
      if Pass = tpText then
        if CX + W > X + Width then
          UIText(DC, S, R, DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS, Line.Runs[K].Color)
        else
          UIText(DC, S, R, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP, Line.Runs[K].Color);
      Reach(R.Right);
      Inc(CX, W);
    end;
    if LineH = 0 then
    begin
      SelectObject(DC, TipFont(True, []).Handle);
      LineH := DCTextHeight(DC);
    end;
    Inc(Y, LineH);
    if Capture <> nil then Capture.Add(DocPreMark + Shown);
  end;

  { a comment's paragraph or list item in TextWidth: wrapped at its spaces under its first word, an
    item's bullet or number before it; no word alone on its last line when the line above can give it
    its last; cut after the comment's last line shown, ' ...' after that }
  procedure LayText(const Line: TTipLine; L: Integer);
  var
    Words: array of TTipWord;
    Starts, Ends: array of Integer;   // the first and the last word of each line it is laid out in
    K, N, P, Q, Left, TextLeft, Avail, CX, SW, LineH, H, EllW, First, Last, Count: Integer;
    More: Boolean;
    MarkColor: TColor;
    Run: TTipRun;
    S, Shown: string;
    R: TRect;
  begin
    { the words, each with the blanks after it, measured in its run's font }
    N := 0;
    LineH := 0;
    for K := 0 to High(Line.Runs) do
    begin
      Run := Line.Runs[K];
      SelectObject(DC, TipFont(Run.Code, Run.Style).Handle);
      H := DCTextHeight(DC);
      if H > LineH then LineH := H;
      P := 1;
      while P <= Length(Run.Text) do
      begin
        Q := P;
        while (Q <= Length(Run.Text)) and (Run.Text[Q] <> ' ') do Inc(Q);
        while (Q <= Length(Run.Text)) and (Run.Text[Q] = ' ') do Inc(Q);
        SetLength(Words, N + 1);
        Words[N].Run := K;
        Words[N].Text := Copy(Run.Text, P, Q - P);
        Words[N].TW := UITextWidth(DC, TrimRight(Words[N].Text));
        Words[N].W := UITextWidth(DC, Words[N].Text);
        Inc(N);
        P := Q;
      end;
    end;
    SelectObject(DC, TipFont(False, []).Handle);
    if LineH = 0 then LineH := DCTextHeight(DC);
    EllW := UITextWidth(DC, ' ...');
    Left := X + Line.Level * Gutter;
    TextLeft := Left;
    if Line.Marker <> '' then Inc(TextLeft, Gutter);
    Avail := Max(X + TextWidth - TextLeft, Gutter);
    { its lines: as many words as fit Avail, a word wider than that alone on its line }
    SetLength(Starts, 1);
    Starts[0] := 0;
    CX := 0;
    for K := 0 to N - 1 do
    begin
      if (K > Starts[High(Starts)]) and (CX + Words[K].TW > Avail) then
      begin
        SetLength(Starts, Length(Starts) + 1);
        Starts[High(Starts)] := K;
        CX := 0;
      end;
      Inc(CX, Words[K].W);
    end;
    { no word alone on the last line: the line above gives it its last word when both fit }
    K := High(Starts);
    if (K > 0) and (Starts[K] = N - 1) and (Starts[K] - Starts[K - 1] >= 2) and
      (Words[N - 2].W + Words[N - 1].TW <= Avail) then
      Starts[K] := N - 2;
    SetLength(Ends, Length(Starts));
    for K := 0 to High(Starts) do
      if K < High(Starts) then Ends[K] := Starts[K + 1] - 1 else Ends[K] := N - 1;
    { past the comment's last line shown: cut there }
    Count := Length(Starts);
    More := (Count > DocLeft) or ((Count = DocLeft) and DocFollows(L));
    if Count > DocLeft then Count := DocLeft;
    if Length(Line.Runs) > 0 then MarkColor := Line.Runs[0].Color else MarkColor := clWindowText;
    for P := 0 to Count - 1 do
    begin
      if P > 0 then Inc(Y, LineH + TipLineGap);
      First := Starts[P];
      Last := Ends[P];
      { the last line shown before a cut: ' ...' after it, and only the words that fit beside that }
      if More and (P = Count - 1) then
      begin
        CX := 0;
        for K := First to Last do Inc(CX, Words[K].W);
        while (Last > First) and (CX - Words[Last].W + Words[Last].TW + EllW > Avail) do
        begin
          Dec(CX, Words[Last].W);
          Dec(Last);
        end;
      end;
      Shown := StringOfChar(' ', 2 * Line.Level);
      { an item's marker on its first line: a bullet, or its number }
      if Line.Marker <> '' then
        if P = 0 then
        begin
          if Pass = tpText then
          begin
            SelectObject(DC, TipFont(False, []).Handle);
            R := Rect(Left, Y, TextLeft, Y + LineH);
            if Line.Marker[1] in ['-', '*', '+'] then
              UITextW(DC, WideChar($2022), R, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP, MarkColor)
            else
              UIText(DC, Line.Marker, R, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP, MarkColor);
          end;
          Shown := Shown + Line.Marker + ' ';
        end
        else
          Shown := Shown + '  ';
      CX := TextLeft;
      for K := First to Last do
      begin
        Run := Line.Runs[Words[K].Run];
        SelectObject(DC, TipFont(Run.Code, Run.Style).Handle);
        S := Words[K].Text;
        SW := Words[K].TW;
        if K = Last then
        begin
          S := TrimRight(S);
          if More and (P = Count - 1) then
          begin
            S := S + ' ...';
            SW := UITextWidth(DC, S);
          end;
        end;
        Shown := Shown + S;
        if Pass = tpText then
          if CX + SW > TextLeft + Avail then
          begin
            { a word wider than the whole line: cut }
            R := Rect(CX, Y, TextLeft + Avail, Y + LineH);
            UIText(DC, TrimRight(S), R, DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS, Run.Color);
          end
          else
          begin
            R := Rect(CX, Y, CX + SW, Y + LineH);
            UIText(DC, S, R, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP, Run.Color);
          end;
        Reach(Min(CX + SW, TextLeft + Avail));
        Inc(CX, Words[K].W);
      end;
      if Capture <> nil then Capture.Add(TrimRight(Shown));
    end;
    Inc(Y, LineH);
    Dec(DocLeft, Count);
  end;

begin
  Right := X;
  Y0 := Y;
  BoxL := -1;
  DocLeft := MaxDocLines;
  Old := SelectObject(DC, TipFont(False, []).Handle);
  try
    Gutter := UITextWidth(DC, '00. ');
    for L := 0 to High(Lines) do
    begin
      { a comment's lines past its last one shown: left out }
      if (Lines[L].Kind <> tlCode) and (DocLeft <= 0) then Continue;
      if Lines[L].Rule and (L > 0) then
      begin
        Inc(Y, TipRuleGap);
        if Pass = tpText then UIHLine(DC, RuleX1, RuleX2, Y, RuleColor);
        Inc(Y, 1 + TipRuleGap);
      end
      else if L > 0 then
        Inc(Y, TipLineGap);
      case Lines[L].Kind of
        tlText:
          LayText(Lines[L], L);
        tlPre:
          begin
            LayPre(Lines[L], (DocLeft = 1) and DocFollows(L));
            Dec(DocLeft);
          end;
        tlGap:
          begin
            SelectObject(DC, TipFont(False, []).Handle);
            Inc(Y, DCTextHeight(DC) div 2);
            if Capture <> nil then Capture.Add('');
          end;
      else
        LayCode(Lines[L]);
      end;
    end;
  finally
    SelectObject(DC, Old);
  end;
  Result.cx := Right - X;
  Result.cy := Y - Y0;
end;

function TipTextWidth(const Lines: TTipLines; Width: Integer): Integer;
var
  Others: TTipLines;
  I, N: Integer;
  HasText: Boolean;
begin
  Result := Width;
  HasText := False;
  for I := 0 to High(Lines) do
    if Lines[I].Kind = tlText then HasText := True;
  if not HasText then Exit;
  { as wide as the other lines: the declaration, its place, the preformatted lines }
  Others := nil;
  N := 0;
  for I := 0 to High(Lines) do
    if Lines[I].Kind in [tlCode, tlPre] then
    begin
      SetLength(Others, N + 1);
      Others[N] := Lines[I];
      Inc(N);
    end;
  Result := LayoutTipLines(TipDC, Others, 0, 0, Width, Width, tpMeasure, 0, 0).cx;
  Result := Min(Width, Max(CodeWidth(DocMinChars), Min(Result, CodeWidth(DocMaxChars))));
end;

function TipLinesLaidOut(const Lines: TTipLines; Width, TextWidth: Integer): string;
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    LayoutTipLines(TipDC, Lines, 0, 0, Width, TextWidth, tpMeasure, 0, 0, L);
    Result := L.Text;
  finally
    L.Free;
  end;
end;

{ the width of Runs on DC }
function RunsWidth(DC: HDC; const Runs: TTipRuns): Integer;
var
  I: Integer;
  Old: HGDIOBJ;
begin
  Result := 0;
  Old := SelectObject(DC, TipFont(False, []).Handle);
  try
    for I := 0 to High(Runs) do
    begin
      SelectObject(DC, TipFont(Runs[I].Code, Runs[I].Style).Handle);
      Inc(Result, UITextWidth(DC, Runs[I].Text));
    end;
  finally
    SelectObject(DC, Old);
  end;
end;

procedure DrawRunsCut(DC: HDC; const Runs: TTipRuns; X: Integer; const R: TRect; FontOf: TTipFontOf);
var
  I, W: Integer;
  Old: HGDIOBJ;
  T: TRect;
begin
  Old := SelectObject(DC, TipFont(False, []).Handle);
  try
    for I := 0 to High(Runs) do
    begin
      if X >= R.Right then Break;
      if Assigned(FontOf) then SelectObject(DC, FontOf(Runs[I].Code, Runs[I].Style).Handle)
      else SelectObject(DC, TipFont(Runs[I].Code, Runs[I].Style).Handle);
      W := UITextWidth(DC, Runs[I].Text);
      T := Rect(X, R.Top, Min(X + W, R.Right), R.Bottom);
      if X + W > R.Right then
        UIText(DC, Runs[I].Text, T, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS, Runs[I].Color)
      else
        UIText(DC, Runs[I].Text, T, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_NOCLIP, Runs[I].Color);
      Inc(X, W);
    end;
  finally
    SelectObject(DC, Old);
  end;
end;

{ the VCL hint's text on DC in the UI font, from X, Y in Width - its lines wrapped there; a line's
  part after a tab (a shortcut key) in grey at the right end, TipShortcutGap after the rest. Drawn
  when Draw; the size it takes (one routine measures and draws) }
function HintLayout(DC: HDC; const Text: string; X, Y, Width: Integer; Draw: Boolean): TSize;
var
  Lines: TStringList;
  I, P, W, H, LineH: Integer;
  S, Key: string;
  R: TRect;
  Old: HGDIOBJ;
begin
  Result.cx := 0;
  Result.cy := 0;
  Old := SelectObject(DC, TipFont(False, []).Handle);
  Lines := TStringList.Create;
  try
    LineH := DCTextHeight(DC);
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Lines[I];
      P := Pos(#9, S);
      if P > 0 then
      begin
        Key := Trim(Copy(S, P + 1, MaxInt));
        S := Copy(S, 1, P - 1);
        W := UITextWidth(DC, S) + TipShortcutGap + UITextWidth(DC, Key);
        H := LineH;
        if Draw then
        begin
          R := Rect(X, Y, X + Width, Y + H);
          UIText(DC, S, R, DT_SINGLELINE or DT_NOPREFIX, clWindowText);
          R := Rect(X, Y, X + Width, Y + H);
          UIText(DC, Key, R, DT_SINGLELINE or DT_NOPREFIX or DT_RIGHT, clGrayText);
        end;
      end
      else
      begin
        R := Rect(X, Y, X + Width, Y);
        UIText(DC, S, R, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX, clWindowText);
        W := R.Right - R.Left;
        H := Max(R.Bottom - R.Top, LineH);
        if Draw then
        begin
          R := Rect(X, Y, X + Width, Y + H);
          UIText(DC, S, R, DT_WORDBREAK or DT_NOPREFIX, clWindowText);
        end;
      end;
      if W > Result.cx then Result.cx := W;
      Inc(Y, H);
      Inc(Result.cy, H);
    end;
  finally
    Lines.Free;
    SelectObject(DC, Old);
  end;
end;

procedure InstallHintWindow;
begin
  HintWindowClass := TSdHintWindow;
  Application.HintColor := clWindow;
end;

{ --- TSdTipWindow --- }

constructor TSdTipWindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  { shown by ShowAt only: a visible control would be shown by the VCL as soon as it gets the
    program's window as its owner (UpdateShowing) }
  Visible := False;
  Color := clWindow;
end;

destructor TSdTipWindow.Destroy;
begin
  FBuffer.Free;
  inherited Destroy;
end;

procedure TSdTipWindow.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  with Params do
  begin
    Style := WS_POPUP or WS_BORDER;
    ExStyle := ExStyle or WS_EX_TOOLWINDOW;
    WindowClass.Style := WindowClass.Style and not (CS_HREDRAW or CS_VREDRAW) or CS_DROPSHADOW or CS_SAVEBITS;
  end;
end;

procedure TSdTipWindow.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;                  // Paint fills everything
end;

{ the frame: the flat border over Windows' 1 px line; a scroll bar (the value tip's) is Windows'
  own, drawn first }
procedure TSdTipWindow.WMNCPaint(var Message: TMessage);
var
  DC: HDC;
begin
  if GetWindowLong(Handle, GWL_STYLE) and WS_VSCROLL <> 0 then DefaultHandler(Message);
  DC := GetWindowDC(Handle);
  try
    NCPaint(DC);
  finally
    ReleaseDC(Handle, DC);
  end;
end;

procedure TSdTipWindow.NCPaint(DC: HDC);
var
  R: TRect;
begin
  GetWindowRect(Handle, R);
  OffsetRect(R, -R.Left, -R.Top);
  UIDrawBorder(DC, R);
end;

{ the size is the tip's own (CalcHintRect, ShowLines): a new text only repaints }
procedure TSdTipWindow.CMTextChanged(var Message: TMessage);
begin
  Invalidate;
end;

procedure TSdTipWindow.Paint;
var
  DC: HDC;
  R: TRect;
begin
  DC := UIBufferDC(FBuffer, Self);
  R := ClientRect;
  UIFill(DC, R, Color);
  InflateRect(R, -TipPadX, -TipPadY);
  PaintContent(DC, R);
  UIBufferFlush(FBuffer, Canvas);
end;

procedure TSdTipWindow.PaintContent(DC: HDC; const R: TRect);
begin
end;

procedure TSdTipWindow.TipHandleNeeded;
begin
  if ParentWindow = 0 then ParentWindow := Application.Handle;
  HandleNeeded;
end;

{ the frame is made again with the bounds (SWP_FRAMECHANGED): a scroll bar that came or went with
  a new size - the value tip's - is drawn whole at once, not only where the window grew.
  SWP_NOOWNERZORDER: the tip is owned by the application window, which owns the main window too -
  without it Windows moves that owner's windows up with the tip, and a tip shown while another
  program lies over the IDE lifted the IDE above that program }
procedure TSdTipWindow.ShowAt(const R: TRect);
begin
  TipHandleNeeded;
  UpdateBoundsRect(R);
  SetWindowPos(Handle, HWND_TOPMOST, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top,
    SWP_NOACTIVATE or SWP_SHOWWINDOW or SWP_FRAMECHANGED or SWP_NOOWNERZORDER);
  FTipShown := True;
  Invalidate;
  Update;
end;

procedure TSdTipWindow.HideTip;
begin
  FTipShown := False;
  FSource := nil;
  if HandleAllocated then
    SetWindowPos(Handle, 0, 0, 0, 0, 0, SWP_NOZORDER or SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE or
      SWP_HIDEWINDOW);
end;

{ --- TSdHintWindow --- }

function TSdHintWindow.CalcHintRect(MaxWidth: Integer; const AHint: string; AData: Pointer): TRect;
var
  S: TSize;
begin
  S := HintLayout(TipDC, AHint, 0, 0, Max(MaxWidth - 2 * TipPadX - 2, 1), False);
  Result := Rect(0, 0, S.cx + 2 * TipPadX + 2, S.cy + 2 * TipPadY + 2);
end;

{ Rect from CalcHintRect, where the VCL puts it (below the pointer); whole on the monitor of its
  top left corner }
procedure TSdHintWindow.ActivateHint(Rect: TRect; const AHint: string);
begin
  Caption := AHint;
  UIFitWorkAreaAt(Rect, Rect.TopLeft);
  ShowAt(Rect);
end;

procedure TSdHintWindow.PaintContent(DC: HDC; const R: TRect);
begin
  HintLayout(DC, Caption, R.Left, R.Top, R.Right - R.Left, True);
end;

{ --- TSdCodeTip --- }

{ ALines, ASource and Ground taken, wrapped in the width the work area at At allows: the window's
  size }
function TSdCodeTip.TakeLines(const ALines: TTipLines; ASource: TObject; Ground: TColor;
  const At: TPoint): TSize;
var
  WA: TRect;
begin
  FLines := ALines;
  Source := ASource;
  Color := Ground;
  WA := UIWorkAreaAt(At);
  FWrap := Max(Min(CodeWidth(TipMaxChars), WA.Right - WA.Left - 2 * TipPadX - 2), 1);
  FTextWrap := TipTextWidth(FLines, FWrap);
  Result := LayoutTipLines(TipDC, FLines, 0, 0, FWrap, FTextWrap, tpMeasure, 0, 0);
  Inc(Result.cx, 2 * TipPadX + 2);
  Inc(Result.cy, 2 * TipPadY + 2);
end;

procedure TSdCodeTip.ShowLines(const ALines: TTipLines; const Line: TRect; ASource: TObject;
  Ground: TColor);
var
  R: TRect;
  S: TSize;
begin
  S := TakeLines(ALines, ASource, Ground, Line.TopLeft);
  R := Bounds(Line.Left - TipPadX - 1, Line.Bottom, S.cx, S.cy);
  UIFitWorkAreaAt(R, Line.TopLeft);
  UITipOffLine(R, Line);
  ShowAt(R);
end;

procedure TSdCodeTip.ShowLinesBeside(const ALines: TTipLines; const Anchor: TRect; ASource: TObject;
  Ground: TColor);
var
  WA, R: TRect;
  S: TSize;
begin
  S := TakeLines(ALines, ASource, Ground, Anchor.TopLeft);
  WA := UIWorkAreaAt(Anchor.TopLeft);
  R := Bounds(Anchor.Left - TipPadY - S.cx, (Anchor.Top + Anchor.Bottom - S.cy) div 2, S.cx, S.cy);
  if R.Left < WA.Left then OffsetRect(R, Anchor.Right + TipPadY - R.Left, 0);
  UIFitWorkAreaAt(R, Anchor.TopLeft);
  ShowAt(R);
end;

procedure TSdCodeTip.PaintContent(DC: HDC; const R: TRect);
begin
  LayoutTipLines(DC, FLines, R.Left, R.Top, FWrap, FTextWrap, tpBoxes, 0, 0);
  LayoutTipLines(DC, FLines, R.Left, R.Top, FWrap, FTextWrap, tpText, R.Left - TipPadX, R.Right + TipPadX);
end;

function TSdCodeTip.DebugText: string;
var
  I, K: Integer;
begin
  Result := '';
  if not TipShown then Exit;
  for I := 0 to High(FLines) do
  begin
    if FLines[I].Rule then Result := Result + '--|';
    for K := 0 to High(FLines[I].Runs) do Result := Result + FLines[I].Runs[K].Text;
    Result := Result + '|';
  end;
end;

{ --- TSdValueTip --- }

constructor TSdValueTip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FNodes := TList.Create;
  FRows := TList.Create;
  FHotRow := -1;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := ValueTipPoll;
  FTimer.OnTimer := TimerTick;
end;

destructor TSdValueTip.Destroy;
begin
  ClearNodes;
  FNodes.Free;
  FRows.Free;
  inherited Destroy;
end;

function TSdValueTip.NewNode(const V: TDbgVar; Level: Integer): TObject;
var
  N: TValueNode;
begin
  N := TValueNode.Create;
  N.Name := V.Name;
  N.Value := V.Value;
  N.TypeName := V.TypeName;
  N.Expr := V.Expr;
  N.Level := Level;
  N.Expandable := V.Expandable;
  N.Swatch := V.Swatch;
  N.SwatchColor := V.SwatchColor;
  FNodes.Add(N);
  Result := N;
end;

procedure TSdValueTip.ClearNodes;
var
  I: Integer;
begin
  for I := 0 to FNodes.Count - 1 do TObject(FNodes[I]).Free;
  FNodes.Clear;
  FRows.Clear;
  FRoot := nil;
end;

{ an item's rows, asked for when it is first opened; one without any cannot be opened }
procedure TSdValueTip.Load(Node: TObject);
var
  N: TValueNode;
  Vars: TDbgVarArray;
  I: Integer;
begin
  N := TValueNode(Node);
  N.Loaded := True;
  Vars := nil;
  if not Assigned(FChildren) or not FChildren(N.Expr, Vars) or (Length(Vars) = 0) then
  begin
    N.Expandable := False;
    Exit;
  end;
  N.Children := TList.Create;
  for I := 0 to High(Vars) do N.Children.Add(NewNode(Vars[I], N.Level + 1));
end;

procedure TSdValueTip.ShowValue(const Root: TDbgVar; const Hover, Line: TRect; ASource: TObject;
  AChildren: TValueTipChildren);
var
  N: TValueNode;
begin
  ClearNodes;
  FChildren := AChildren;
  FExpr := Root.Name;
  FHover := Hover;
  FLine := Line;
  Source := ASource;
  N := TValueNode(NewNode(Root, 0));
  FRoot := N;
  { a record, or an array of records, shows its members at once }
  if N.Expandable and DbgValueIsList(N.Value) then
  begin
    Load(N);
    N.Expanded := N.Expandable;
  end;
  FTopRow := 0;
  FHotRow := -1;
  FWheel := 0;
  Layout(True);
  { the pointer is looked for while the tip shows - not in the test instance, whose pointer is
    the user's (the tests close it as a key or a scroll does) }
  FTimer.Enabled := not UITestMode;
end;

procedure TSdValueTip.HideTip;
begin
  FTimer.Enabled := False;
  inherited HideTip;
  ClearNodes;
  FExpr := '';
  FHotRow := -1;
end;

{ what a row shows as its value: the type of the item shown when it is open (its members are
  below it), else its value }
function ShownValue(N: TValueNode): string;
begin
  if (N.Level = 0) and N.Expanded and (N.TypeName <> '') then Result := N.TypeName else Result := N.Value;
end;

{ ... as runs (the value coloured as code): made once for the item open or closed - the rows are
  measured (Layout) and drawn (PaintContent) with them again and again }
function ValueRuns(N: TValueNode): TTipRuns;
var
  Open: Boolean;
begin
  Open := (N.Level = 0) and N.Expanded and (N.TypeName <> '');
  if not N.RunsMade or (N.RunsOpen <> Open) then
  begin
    N.Runs := nil;
    if Open then AddTipRun(N.Runs, N.TypeName, clGrayText, [], True)
    else AddCodeRuns(N.Runs, N.Value, False);
    N.RunsOpen := Open;
    N.RunsMade := True;
  end;
  Result := N.Runs;
end;

{ the width of the swatch before a row's value (0: none) - not while it is open and shows its type }
function TSdValueTip.SwatchWidth(Node: TObject): Integer;
begin
  if TValueNode(Node).Swatch and not TValueNode(Node).RunsOpen then
    Result := UISwatchWidth(0, FRowH)
  else
    Result := 0;
end;

{ the rows anew (the items open), their columns, the size and the place: Place - first shown, the
  side of the line is chosen (below it where the rows fit, else above, else the side with more
  room); later the tip keeps its side and its edge at the line }
procedure TSdValueTip.Layout(Place: Boolean);

  procedure AddRows(N: TValueNode);
  var
    I: Integer;
  begin
    FRows.Add(N);
    if N.Expanded and (N.Children <> nil) then
      for I := 0 to N.Children.Count - 1 do AddRows(TValueNode(N.Children[I]));
  end;

var
  DC: HDC;
  Old: HGDIOBJ;
  I, NameRight, ValueW, Gap, Rows, Below, Above, Room, Need, W, H, Bar: Integer;
  N: TValueNode;
  WA, R: TRect;
begin
  FRows.Clear;
  if FRoot = nil then Exit;
  AddRows(TValueNode(FRoot));
  DC := TipDC;
  FGlyph := UITreeGlyphSize(DC);
  Old := SelectObject(DC, TipFont(True, []).Handle);
  try
    FRowH := Max(DCTextHeight(DC) + 2 * UIListPadY, FGlyph);
    Gap := UITextWidth(DC, '  ');
    NameRight := 0;
    for I := 0 to FRows.Count - 1 do
    begin
      N := FRows[I];
      NameRight := Max(NameRight, (N.Level + 1) * FGlyph + GlyphGap + UITextWidth(DC, N.Name));
    end;
  finally
    SelectObject(DC, Old);
  end;
  FValueX := NameRight + Gap;
  ValueW := 0;
  for I := 0 to FRows.Count - 1 do
    ValueW := Max(ValueW, SwatchWidth(TValueNode(FRows[I])) + RunsWidth(DC, ValueRuns(TValueNode(FRows[I]))));
  { a row - name and value - at most TipMaxChars characters wide; the values keep a quarter of
    that however deep the names go. A longer value ends in '...' }
  ValueW := Min(ValueW, Max(CodeWidth(TipMaxChars) - FValueX, CodeWidth(TipMaxChars div 4)));
  { the rows that fit beside the line, on the work area of its monitor }
  WA := UIWorkAreaAt(FLine.TopLeft);
  Below := WA.Bottom - FLine.Bottom - 2 * TipPadY - 2;
  Above := FLine.Top - WA.Top - 2 * TipPadY - 2;
  Rows := Min(FRows.Count, ValueTipMaxRows);
  if Place then
  begin
    Need := Rows * FRowH;
    if Need <= Below then FAbove := False
    else if Need <= Above then FAbove := True
    else FAbove := Above > Below;
  end;
  if FAbove then Room := Above else Room := Below;
  FPageRows := Max(1, Min(Rows, Room div FRowH));
  FTopRow := Max(0, Min(FTopRow, FRows.Count - FPageRows));
  if FRows.Count > FPageRows then Bar := GetSystemMetrics(SM_CXVSCROLL) else Bar := 0;
  W := FValueX + ValueW + 2 * TipPadX + 2 + Bar;
  W := Min(W, WA.Right - WA.Left);
  H := FPageRows * FRowH + 2 * TipPadY + 2;
  { the name of the first row under the text it is shown for }
  R.Left := FHover.Left - 1 - TipPadX - FGlyph - GlyphGap;
  if FAbove then R.Top := FLine.Top - H else R.Top := FLine.Bottom;
  R.Right := R.Left + W;
  R.Bottom := R.Top + H;
  UIFitWorkAreaAt(R, FLine.TopLeft);
  TipHandleNeeded;
  UISetScrollBar(Handle, SB_VERT, FRows.Count, FPageRows, FTopRow);
  if (FHotRow >= FRows.Count) then FHotRow := -1;
  ShowAt(R);
end;

function TSdValueTip.RowAt(Y: Integer): Integer;
begin
  Result := -1;
  if (FRowH <= 0) or (Y < TipPadY) then Exit;
  Result := (Y - TipPadY) div FRowH;
  if Result >= FPageRows then
    Result := -1
  else
  begin
    Inc(Result, FTopRow);
    if Result >= FRows.Count then Result := -1;
  end;
end;

{ the row under the pointer: the row it leaves and the one it comes to are painted again }
procedure TSdValueTip.SetHotRow(Row: Integer);
begin
  if Row = FHotRow then Exit;
  InvalidateRow(FHotRow);
  FHotRow := Row;
  InvalidateRow(FHotRow);
end;

{ a row in view to be painted again: across the whole client (the tint under the pointer is) }
procedure TSdValueTip.InvalidateRow(Row: Integer);
var
  R: TRect;
begin
  if (Row < FTopRow) or (Row >= FTopRow + FPageRows) or not HandleAllocated then Exit;
  R := Rect(0, TipPadY + (Row - FTopRow) * FRowH, ClientWidth, TipPadY + (Row - FTopRow + 1) * FRowH);
  InvalidateRect(Handle, @R, False);
end;

procedure TSdValueTip.Toggle(Row: Integer);
var
  N: TValueNode;
begin
  if (Row < 0) or (Row >= FRows.Count) then Exit;
  N := FRows[Row];
  if not N.Expandable then Exit;
  if not N.Expanded and not N.Loaded then Load(N);
  N.Expanded := N.Expandable and not N.Expanded;
  Layout(False);
end;

procedure TSdValueTip.ScrollTo(Row: Integer);
begin
  Row := Max(0, Min(Row, FRows.Count - FPageRows));
  if Row = FTopRow then Exit;
  FTopRow := Row;
  UISetScrollBar(Handle, SB_VERT, FRows.Count, FPageRows, FTopRow);
  Invalidate;
end;

procedure TSdValueTip.PaintContent(DC: HDC; const R: TRect);
var
  I, X, Y: Integer;
  N: TValueNode;
  G: TRect;
  Old: HGDIOBJ;
  T: TRect;
begin
  for I := FTopRow to Min(FRows.Count, FTopRow + FPageRows) - 1 do
  begin
    N := FRows[I];
    Y := R.Top + (I - FTopRow) * FRowH;
    { an item that opens: a tint under the pointer, as the menus' items }
    if (I = FHotRow) and N.Expandable then
      UIFill(DC, Rect(R.Left - TipPadX, Y, R.Right + TipPadX, Y + FRowH), UIAccentTint(Color));
    X := R.Left + N.Level * FGlyph;
    if N.Expandable then
    begin
      G := Bounds(X, Y + (FRowH - FGlyph) div 2, FGlyph, FGlyph);
      UIDrawTreeGlyph(DC, G, N.Expanded, I = FHotRow);
    end;
    Old := SelectObject(DC, TipFont(True, []).Handle);
    T := Rect(X + FGlyph + GlyphGap, Y, R.Left + FValueX, Y + FRowH);
    UIText(DC, N.Name, T, DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS, TipVariableColor);
    SelectObject(DC, Old);
    X := R.Left + FValueX;
    if SwatchWidth(N) > 0 then UIDrawSwatch(DC, X, Y, Y + FRowH, N.SwatchColor);
    Inc(X, SwatchWidth(N));
    DrawRunsCut(DC, ValueRuns(N), X, Rect(X, Y, R.Right, Y + FRowH));
  end;
end;

{ the tip takes the mouse (its rows open with a click; the scroll bar), not the activation: the
  keyboard stays in the editor }
procedure TSdValueTip.WMNCHitTest(var Message: TWMNCHitTest);
begin
  DefaultHandler(Message);
end;

procedure TSdValueTip.WMMouseActivate(var Message: TWMMouseActivate);
begin
  Message.Result := MA_NOACTIVATE;
end;

procedure TSdValueTip.WMMouseMove(var Message: TWMMouseMove);
begin
  SetHotRow(RowAt(Message.YPos));
  UITrackMouseLeave(Handle);
end;

procedure TSdValueTip.WMMouseLeave(var Message: TMessage);
begin
  SetHotRow(-1);
end;

procedure TSdValueTip.WMLButtonDown(var Message: TWMLButtonDown);
begin
  Toggle(RowAt(Message.YPos));
end;

{ a double click is two clicks: the item opens and closes again }
procedure TSdValueTip.WMLButtonDblClk(var Message: TWMLButtonDblClk);
begin
  Toggle(RowAt(Message.YPos));
end;

procedure TSdValueTip.WMMouseWheel(var Message: TWMMouseWheel);
var
  N: Integer;
begin
  Message.Result := 1;
  if FRows.Count <= FPageRows then Exit;
  N := UIWheelSteps(FWheel, Message.WheelDelta, ValueTipWheelRows);
  if N <> 0 then ScrollTo(FTopRow - N);
end;

procedure TSdValueTip.WMVScroll(var Message: TWMVScroll);
begin
  ScrollTo(UIScrollPos(Handle, SB_VERT, Message.ScrollCode, FTopRow, 1, FPageRows,
    FRows.Count - FPageRows));
end;

procedure TSdValueTip.WMThemeChanged(var Message: TMessage);
begin
  UICloseTreeTheme;
  inherited;
end;

{ the pointer left the tip and the text it is shown for (and what lies between them): it goes }
procedure TSdValueTip.TimerTick(Sender: TObject);
var
  P: TPoint;
  Keep: TRect;
begin
  if not TipShown then
  begin
    FTimer.Enabled := False;
    Exit;
  end;
  if not GetCursorPos(P) then Exit;
  UnionRect(Keep, FHover, BoundsRect);
  if not PtInRect(Keep, P) then HideTip;
end;

function TSdValueTip.DebugText: string;
var
  I: Integer;
  N: TValueNode;
  G: Char;
begin
  Result := '';
  if not TipShown then Exit;
  Result := Format('%d,%d,%d,%d,%d,%d,%d|', [FRows.Count, FTopRow, FPageRows, FRowH, FGlyph, FValueX,
    Ord(FAbove)]);
  for I := 0 to FRows.Count - 1 do
  begin
    N := FRows[I];
    if not N.Expandable then G := ' '
    else if N.Expanded then G := '-'
    else G := '+';
    Result := Result + IntToStr(N.Level) + G + N.Name + '=' + ShownValue(N) + '|';
  end;
end;

procedure FreeTipFonts;
var
  C, B, I: Boolean;
begin
  for C := False to True do
    for B := False to True do
      for I := False to True do
        FreeAndNil(TipFonts[C, B, I]);
end;

initialization

finalization
  FreeTipFonts;
  if MeasureDC <> 0 then DeleteDC(MeasureDC);
  MeasureDC := 0;

end.