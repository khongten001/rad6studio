{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit W11Paint;

{ The Windows 11 controls' painter: a 32-bit premultiplied bitmap the size of
  what is painted, drawn on with antialiased shapes and grayscale antialiased
  text, so that every pixel carries a correct alpha and the result can go onto a
  window whose client area shows a DWM backdrop, then copied to the window's
  DC. Colours are ARGB (TW11Color). Also the fonts: the Windows 11 text and
  icon fonts, with fallbacks for older systems, and text measured without a
  painter.

  The painter draws through an engine (TW11PaintEngine), one per painter, chosen
  when it is made (W11RenderEngine):
  * TW11D2DEngine (unit W11D2D): Direct2D and DirectWrite - text laid out as
    Windows 11's own controls lay it out, colour emoji, antialiased clips;
  * TW11GdipEngine (unit W11Gdip): GDI+, where Direct2D is missing.
  The painter keeps the origin, the clips and Save / Restore itself, turns every
  shape into a TW11Path in the bitmap's coordinates and hands it to the engine:
  an engine fills and strokes paths and rectangles, clips to them, and draws and
  measures text. Before GDI or the program touches the pixels (DC, Bits, Pixel,
  DrawImage ...) the painter flushes the engine.

  Extending: an engine of one's own derives from TW11PaintEngine and overrides
  every virtual method (the base draws nothing); see W11Gdip's engine for the
  smallest complete one. }

interface

uses Windows, Classes, Graphics, ImgList;

type
  TW11Color = Cardinal;

  TW11HAlign = (whLeft, whCenter, whRight);
  TW11VAlign = (wvTop, wvCenter, wvBottom);
  { wtAside: a text beside what the control shows - a header above its field -, never its line of text
    (TW11Painter.TextLine) }
  TW11TextFlag = (wtWrap, wtEllipsis, wtAside);
  TW11TextFlags = set of TW11TextFlag;

  { The engine painters draw with: reAuto takes Direct2D where Windows has it,
    else GDI+; reDirect2D falls back to GDI+ too. }
  TW11RenderEngine = (reAuto, reGdiPlus, reDirect2D);

const
  { A line of text not known or not there: TW11PaintEngine.TextBaseline, TW11Painter.TextLine. }
  W11NoTextLine = Low(Integer);

type

  TW11PointF = record
    X, Y: Single;
  end;

  { A font as the painter takes it: a face, a pixel height and a weight. }
  TW11FontSpec = record
    Name: string;
    Height: Integer;      { pixels, positive }
    Weight: Integer;      { FW_NORMAL, FW_SEMIBOLD ... }
    Italic: Boolean;
  end;

  TW11PathOp = (poMove, poLine, poArc, poClose, poBezier);

  { One step of a path. poMove and poLine: the point (X, Y). poArc: an arc of
    the ellipse round (X, Y) with radii RX, RY, from StartAngle over SweepAngle
    degrees (0 at three o'clock, clockwise). poBezier: a cubic Bezier curve to
    (X, Y) with the control points (X1, Y1) and (X2, Y2). }
  TW11PathCmd = record
    Op: TW11PathOp;
    X, Y: Single;
    RX, RY: Single;
    StartAngle, SweepAngle: Single;
    X1, Y1, X2, Y2: Single;
  end;

  { Figures of lines, elliptic arcs and cubic Bezier curves. A line, an arc or a curve continues the open
    figure, joined to it by a line from its last point (an arc's start included,
    as GDI+ joins them); without an open figure it begins one. CloseFigure closes
    the figure with a line to its first point. Filled with the even-odd rule. }
  TW11Path = class
  private
    FCmds: array of TW11PathCmd;
    FCount: Integer;
    function GetCmd(Index: Integer): TW11PathCmd;
    procedure Add(Op: TW11PathOp; X, Y, RX, RY, StartAngle, SweepAngle: Single);
  public
    procedure Clear;
    { Ends the open figure, if any: the next line or arc begins another at (X, Y). }
    procedure MoveTo(X, Y: Single);
    procedure LineTo(X, Y: Single);
    procedure ArcTo(CX, CY, RX, RY, StartAngle, SweepAngle: Single);
    { A cubic Bezier curve from the figure's last point to (X, Y), its control points (X1, Y1) and (X2, Y2). }
    procedure BezierTo(X1, Y1, X2, Y2, X, Y: Single);
    procedure CloseFigure;
    { This path becomes Source moved by (DX, DY). }
    procedure Assign(Source: TW11Path; DX, DY: Single);
    property Count: Integer read FCount;
    property Cmds[Index: Integer]: TW11PathCmd read GetCmd; default;
  end;

  TW11StrokeCap = (scFlat, scRound);

  { A stroke centred on the path: Dash and Gap in pixels (Dash 0: solid). }
  TW11Stroke = record
    Width: Single;
    Color: TW11Color;
    Cap: TW11StrokeCap;
    Dash, Gap: Single;
  end;

  { A clip in the bitmap's coordinates: Path, or Rect when Path is nil. Id tells
    clips apart: equal Ids are the same clip. }
  TW11Clip = record
    Id: Cardinal;
    Rect: TRect;
    Path: TW11Path;
  end;
  TW11Clips = array of TW11Clip;

  { What a painter draws with. Every coordinate is the bitmap's (the painter adds
    its origin), every colour straight (not premultiplied) ARGB. The base draws
    nothing: a painter whose bitmap could not be made uses it. An engine of one's
    own overrides every method. }
  TW11PaintEngine = class
  protected
    FDC: HDC;
    FBits: Pointer;
    FWidth, FHeight: Integer;
  public
    { DC holds the painter's DIB section, Bits its Width * Height premultiplied
      pixels, top row first. }
    constructor Create(DC: HDC; Bits: Pointer; Width, Height: Integer); virtual;
    { False when the engine cannot draw on this system. }
    class function Available: Boolean; virtual;
    { Every pixel inside the clips becomes Color. }
    procedure Clear(Color: TW11Color); virtual;
    { Drawing is cut to every clip of Clips (their intersection) from now on;
      the list replaces the one of before, of which it often keeps the first
      clips. }
    procedure SetClips(const Clips: TW11Clips); virtual;
    procedure FillRect(const R: TRect; Color: TW11Color); virtual;
    procedure FillPath(Path: TW11Path; Color: TW11Color); virtual;
    procedure StrokePath(Path: TW11Path; const Stroke: TW11Stroke); virtual;
    { Path filled with Bitmap (pf32bit, opaque) scaled by Scale, its top left
      corner at (DX, DY), smoothly interpolated. }
    procedure FillPathBitmap(Path: TW11Path; Bitmap: TBitmap; Scale, DX, DY: Single); virtual;
    { S in R: aligned, wrapped (wtWrap) or cut with an ellipsis (wtEllipsis), and clipped to R. }
    procedure Text(const S: WideString; const R: TRect; const Font: TW11FontSpec; Color: TW11Color;
      HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags); virtual;
    { S's extent, wrapped at MaxWidth when MaxWidth > 0; for '' the height of a line and no width. }
    function TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize; virtual;
    { The baseline of S's first line as Text draws it in R, from the bitmap's top; W11NoTextLine when it
      is not known (the base: an engine that does not say gives controls no line of text). }
    function TextBaseline(const S: WideString; const R: TRect; const Font: TW11FontSpec; HAlign: TW11HAlign;
      VAlign: TW11VAlign; Flags: TW11TextFlags): Integer; virtual;
    { Finishes what is drawn: the bitmap's pixels are current, GDI and the program may draw on its
      DC or write its pixels, and what the engine draws next goes over them. }
    procedure Flush; virtual;
    { Flushes and lets go of what the engine holds: it draws nothing after it. }
    procedure Release; virtual;
  end;
  TW11PaintEngineClass = class of TW11PaintEngine;

  TW11PainterState = record
    OriginX, OriginY: Integer;
    Clips: TW11Clips;
  end;

  TW11Painter = class
  private
    FWidth, FHeight: Integer;
    FDC: HDC;
    FBitmap: HBITMAP;
    FOldBitmap: HBITMAP;
    FBits: Pointer;
    FEngine: TW11PaintEngine;
    FOriginX, FOriginY: Integer;
    FClips: TW11Clips;
    FClipPaths: TList;
    FStates: array of TW11PainterState;
    FPath: TW11Path;
    FCanvas: TCanvas;
    FLineWanted: Boolean;
    FLineLeft, FLineBase: Integer;
    function CanvasFor: TCanvas;
    function GetDCHandle: HDC;
    function GetBits: Pointer;
    procedure AddClip(const R: TRect; Path: TW11Path);
    function RoundRectPath(const R: TRect; Inset, RTL, RTR, RBR, RBL: Single): Boolean;
    procedure EllipsePath(CX, CY, RX, RY: Single);
    procedure StrokeFPath(Width: Single; Color: TW11Color; Cap: TW11StrokeCap; Dash: Single = 0;
      Gap: Single = 0);
  public
    { A painter of AWidth x AHeight pixels, transparent, that draws with the engine W11RenderEngine gives. }
    constructor Create(AWidth, AHeight: Integer);
    { The same with Engine, whatever W11RenderEngine says (reAuto: as Create; reDirect2D falls back to
      GDI+ where Windows lacks Direct2D): to compare the engines, or to keep one for a drawing. }
    constructor CreateFor(AWidth, AHeight: Integer; Engine: TW11RenderEngine);
    destructor Destroy; override;
    { The point of the bitmap that is (0, 0) of what is drawn next. }
    procedure SetOrigin(X, Y: Integer);
    { Moves the origin by (DX, DY). }
    procedure MoveOrigin(DX, DY: Integer);
    { Save keeps the origin and the clip; Restore brings back the last kept. }
    procedure Save;
    procedure Restore;
    procedure Clear(Color: TW11Color);
    procedure ClipRect(const R: TRect);
    procedure ClipRoundRect(const R: TRect; Radius: Single);
    { Removes every clip, also those of before the last Save. }
    procedure ResetClip;
    procedure FillRect(const R: TRect; Color: TW11Color);
    procedure FillRoundRect(const R: TRect; Radius: Single; Color: TW11Color); overload;
    procedure FillRoundRect(const R: TRect; RTL, RTR, RBR, RBL: Single; Color: TW11Color); overload;
    { A stroke inside R: its outer edge lies on R's edges. }
    procedure StrokeRoundRect(const R: TRect; Radius, Width: Single; Color: TW11Color); overload;
    procedure StrokeRoundRect(const R: TRect; RTL, RTR, RBR, RBL, Width: Single; Color: TW11Color); overload;
    { The same border dashed: dashes of Dash pixels, Gap apart (a drop zone's frame). }
    procedure StrokeDashedRoundRect(const R: TRect; Radius, Width, Dash, Gap: Single; Color: TW11Color);
    procedure FillEllipse(const R: TRect; Color: TW11Color);
    procedure FillEllipseF(CX, CY, Radius: Single; Color: TW11Color);
    procedure StrokeEllipse(const R: TRect; Width: Single; Color: TW11Color);
    procedure StrokeArc(const R: TRect; StartAngle, SweepAngle, Width: Single; Color: TW11Color);
    procedure Line(X1, Y1, X2, Y2, Width: Single; Color: TW11Color);
    procedure Polyline(const Points: array of TW11PointF; Width: Single; Color: TW11Color);
    procedure FillPolygon(const Points: array of TW11PointF; Color: TW11Color);
    { A ring sector round (CX, CY) between RInner and ROuter (RInner 0: a pie slice), from StartAngle
      over SweepAngle degrees (0 at three o'clock, clockwise): pie and donut slices, filled gauge
      bands. }
    procedure FillSector(CX, CY, ROuter, RInner, StartAngle, SweepAngle: Single; Color: TW11Color);
    { Path (in the origin's coordinates) filled, or stroked with flat ends: shapes of one's own (a
      teaching tip's body with its tail). }
    procedure FillPath(Path: TW11Path; Color: TW11Color);
    procedure StrokePath(Path: TW11Path; Width: Single; Color: TW11Color);
    procedure Text(const S: WideString; const R: TRect; const Font: TW11FontSpec; Color: TW11Color;
      HAlign: TW11HAlign = whLeft; VAlign: TW11VAlign = wvCenter; Flags: TW11TextFlags = [wtEllipsis]);
    function TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer = 0): TSize;
    { From now on Text keeps the first line of text it draws - not an icon's, not wtAside's -, which
      TextLine gives: its baseline and, when it is left-aligned, where it begins (else Left is
      W11NoTextLine), from the bitmap's top-left; False while none is drawn. A control's line of text
      for the Form Designer's snap lines (TW11Control.TextLine). }
    procedure StartTextLine;
    function TextLine(var Left, Base: Integer): Boolean;
    { Image Index of Images at (X, Y), greyed when not Enabled. }
    procedure DrawImage(Images: TCustomImageList; Index, X, Y: Integer; Enabled: Boolean = True);
    { Graphic (a bitmap, an icon, a metafile ...) scaled to cover R and cut to an
      ellipse in R (Round) or to R's rounded rectangle of Radius; antialiased edges. }
    procedure FillGraphic(Graphic: TGraphic; const R: TRect; Round: Boolean; Radius: Single = 0);
    { Icon (an HICON with an alpha channel) stretched into R. }
    procedure DrawIcon(Icon: HICON; const R: TRect);
    { A glyph of the icon font, centred in R, Size pixels high; where Windows has no icon font (before
      Windows 10) its shape of W11IconPaths, filled. }
    procedure Glyph(Code: Word; const R: TRect; Size: Integer; Color: TW11Color);
    { The pixel at (X, Y) of the bitmap, premultiplied. }
    function Pixel(X, Y: Integer): TW11Color;
    { Blends the opaque colour Argb (its alpha ignored) with Coverage 0..1 over the pixel at (X, Y)
      of the origin's coordinates: for gradients written pixel by pixel (the colour spectrum). }
    procedure BlendPixel(X, Y: Integer; Argb: TW11Color; Coverage: Single);
    { Pixels (premultiplied ARGB, W x H, top row first) drawn over the bitmap at (X, Y) of the
      origin's coordinates: for pictures made pixel by pixel (a blurred shadow). }
    procedure DrawPixels(X, Y, W, H: Integer; const Pixels: array of Cardinal);
    { Composes every pixel over the opaque colour Ground, as DWM composes a window over its backdrop:
      the bitmap becomes opaque; the painter cannot draw with its engine after it. A W11 control's
      ground, handed to a standard control in a pass of the backdrop composer (W11Compose), is
      flattened over the pass's black or white. }
    procedure Flatten(Ground: TW11Color);
    { The bitmap holds a drawing over black, OverWhite the same drawing over white, both made with
      GDI, which writes no alpha: every pixel gets the alpha their difference gives - opaque where
      they agree, as transparent as they differ - and keeps its colour over black, which is its
      premultiplied colour. OverWhite has the same size; neither painter can draw with its engine
      after it. }
    procedure TakeAlpha(OverWhite: TW11Painter);
    { Copies the bitmap to DC at (X, Y); the painter cannot draw after it. }
    procedure Draw(DC: HDC; X, Y: Integer);
    { The bitmap's size in pixels. }
    property Width: Integer read FWidth;
    property Height: Integer read FHeight;
    property OriginX: Integer read FOriginX;
    property OriginY: Integer read FOriginY;
    { The engine this painter draws with. }
    property Engine: TW11PaintEngine read FEngine;
    { The memory DC that holds the bitmap, for GDI drawing of one's own (GDI leaves the alpha of
      what it draws at 0: make it opaque afterwards, or draw only on an opaque bitmap). Reading it
      flushes the engine. }
    property DC: HDC read GetDCHandle;
    { The bitmap's pixels: Width * Height premultiplied ARGB values, top row first. Reading it
      flushes the engine. }
    property Bits: Pointer read GetBits;
  end;

{ ARGB colours }
function Argb(A, R, G, B: Byte): TW11Color;
function HexArgb(Value: Cardinal): TW11Color;
function ColorToArgb(Color: TColor; Alpha: Byte = 255): TW11Color;
function ArgbToColor(Color: TW11Color): TColor;
function ArgbAlpha(Color: TW11Color): Byte;
function ArgbWithAlpha(Color: TW11Color; Alpha: Byte): TW11Color;
{ Color with its alpha multiplied by Opacity / 255. }
function ArgbFade(Color: TW11Color; Opacity: Byte): TW11Color;
{ The colour between A (T = 0) and B (T = 1), every channel. }
function ArgbBlend(A, B: TW11Color; T: Single): TW11Color;
{ Top drawn over Bottom: an opaque colour when Bottom is opaque. }
function ArgbOver(Top, Bottom: TW11Color): TW11Color;
{ A premultiplied pixel (a painter's) drawn over Bottom. }
function ArgbOverPremultiplied(Pixel, Bottom: TW11Color): TW11Color;

{ Fonts }
function W11TextFontName: string;
function W11DisplayFontName: string;
function W11IconFontName: string;
{ True when Windows has an icon font (Segoe Fluent Icons or Segoe MDL2 Assets: Windows 10 and later); else the
  painters fill the glyphs' shapes of W11IconPaths. }
function W11IconFontInstalled: Boolean;
function W11FontSpec(const Name: string; Height, Weight: Integer): TW11FontSpec;
function W11FontSpecOf(Font: TFont): TW11FontSpec;
function W11SameFontSpec(const A, B: TW11FontSpec): Boolean;
{ True when Windows has a face of Name (GDI's view of the installed fonts). }
function W11FontInstalled(const Name: string): Boolean;
{ S's extent in Font, wrapped at MaxWidth when MaxWidth > 0. }
function W11TextExtent(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer = 0): TSize;

{ The engine the painters made from now on draw with (default reAuto). The controls keep the
  sizes they measured: TW11ThemeManager.RenderEngine changes it and has them measure and paint
  again. }
function W11RenderEngine: TW11RenderEngine;
procedure W11SetRenderEngine(Value: TW11RenderEngine);
{ The engine a painter made now draws with: reDirect2D or reGdiPlus. }
function W11RenderEngineInUse: TW11RenderEngine;

{ The point at Angle degrees (0 at three o'clock, clockwise, measured from the centre as GDI+
  measures an arc's angles) of the ellipse round (CX, CY) with radii RX, RY. }
function W11EllipsePoint(CX, CY, RX, RY, Angle: Single): TW11PointF;

{ How much of the pixel centred on (PX, PY) lies inside R rounded by Radius (0..1): the coverage
  for BlendPixel. }
function W11RoundRectCoverage(PX, PY: Single; const R: TRect; Radius: Single): Single;

{ A box blur of Radius over the W x H bytes of A (an alpha mask), along rows then columns. }
procedure W11BoxBlur(var A: array of Byte; W, H, Radius: Integer);

{ An ANSI string of the program (UTF-8 in UTF-8 mode) as UTF-16 - with RAD Studio's compiler (UNICODE) the
  string as it is. }
function W11Wide(const S: string): WideString;
{ ... and back: UTF-16 as a string of the program. }
function W11Str(const W: WideString): string;
{ The address of pixel Index (4 bytes each) of the pixels at Bits - 64-bit addresses too. }
function W11PixelPtr(Bits: Pointer; Index: Integer): PCardinal;

implementation

uses SysUtils, {$IFNDEF UNICODE}Utf8Mode, {$ENDIF}Math, W11Gdip, W11D2D, W11IconPaths, W11Compat;

{ ---- colours ---- }

function Argb(A, R, G, B: Byte): TW11Color;
begin
  Result := (Cardinal(A) shl 24) or (Cardinal(R) shl 16) or (Cardinal(G) shl 8) or B;
end;

function HexArgb(Value: Cardinal): TW11Color;
begin
  Result := Value;
end;

function ColorToArgb(Color: TColor; Alpha: Byte): TW11Color;
var
  C: Longint;
begin
  C := ColorToRGB(Color);
  Result := Argb(Alpha, GetRValue(C), GetGValue(C), GetBValue(C));
end;

function ArgbToColor(Color: TW11Color): TColor;
begin
  Result := RGB((Color shr 16) and $FF, (Color shr 8) and $FF, Color and $FF);
end;

function ArgbAlpha(Color: TW11Color): Byte;
begin
  Result := Color shr 24;
end;

function ArgbWithAlpha(Color: TW11Color; Alpha: Byte): TW11Color;
begin
  Result := (Color and $00FFFFFF) or (Cardinal(Alpha) shl 24);
end;

function ArgbFade(Color: TW11Color; Opacity: Byte): TW11Color;
begin
  Result := ArgbWithAlpha(Color, (ArgbAlpha(Color) * Opacity + 127) div 255);
end;

function ArgbBlend(A, B: TW11Color; T: Single): TW11Color;

  function Mix(Shift: Integer): Cardinal;
  var
    X, Y: Integer;
  begin
    X := (A shr Shift) and $FF;
    Y := (B shr Shift) and $FF;
    Result := Cardinal(Round(X + (Y - X) * T)) and $FF;
  end;

begin
  if T <= 0 then
    Result := A
  else if T >= 1 then
    Result := B
  else
    Result := (Mix(24) shl 24) or (Mix(16) shl 16) or (Mix(8) shl 8) or Mix(0);
end;

function ArgbOver(Top, Bottom: TW11Color): TW11Color;
var
  TA, BA, OA: Integer;

  function Channel(Shift: Integer): Cardinal;
  var
    TC, BC: Integer;
  begin
    TC := (Top shr Shift) and $FF;
    BC := (Bottom shr Shift) and $FF;
    Result := Cardinal((TC * TA * 255 + BC * BA * (255 - TA)) div (OA * 255)) and $FF;
  end;

begin
  TA := ArgbAlpha(Top);
  BA := ArgbAlpha(Bottom);
  OA := TA + BA * (255 - TA) div 255;
  if OA = 0 then
    Result := 0
  else
    Result := (Cardinal(OA) shl 24) or (Channel(16) shl 16) or (Channel(8) shl 8) or Channel(0);
end;

function ArgbOverPremultiplied(Pixel, Bottom: TW11Color): TW11Color;
var
  A: Integer;

  function Channel(Shift: Integer): Cardinal;
  begin
    Result := ((Pixel shr Shift) and $FF) + ((Bottom shr Shift) and $FF) * Cardinal(255 - A) div 255;
    if Result > 255 then Result := 255;
  end;

begin
  A := ArgbAlpha(Pixel);
  Result := (Cardinal(ArgbAlpha(Bottom)) shl 24) or (Channel(16) shl 16) or (Channel(8) shl 8) or Channel(0);
end;

{ ---- fonts ---- }

var
  TextFontName, DisplayFontName, IconFontName: string;

function W11FontInstalled(const Name: string): Boolean;
var
  DC: HDC;
  F, Old: HFONT;
  Face: array[0..LF_FACESIZE] of Char;
begin
  DC := GetDC(0);
  try
    F := CreateFont(-12, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, 0, 0, PChar(Name));
    Old := SelectObject(DC, F);
    GetTextFace(DC, SizeOf(Face), Face);
    SelectObject(DC, Old);
    DeleteObject(F);
  finally
    ReleaseDC(0, DC);
  end;
  { GetTextFace gives the full name of a face whose name was cut at 31 characters }
  Result := AnsiSameText(Copy(Face, 1, Length(Name)), Name);
end;

function PickFont(var Cache: string; const Preferred, Fallback: string): string;
begin
  if Cache = '' then
    if W11FontInstalled(Preferred) then
      Cache := Preferred
    else
      Cache := Fallback;
  Result := Cache;
end;

function W11TextFontName: string;
begin
  Result := PickFont(TextFontName, 'Segoe UI Variable Text', 'Segoe UI');
end;

function W11DisplayFontName: string;
begin
  Result := PickFont(DisplayFontName, 'Segoe UI Variable Display', 'Segoe UI');
end;

function W11IconFontName: string;
begin
  Result := PickFont(IconFontName, 'Segoe Fluent Icons', 'Segoe MDL2 Assets');
end;

var
  IconFontState: Integer = 0;   { 0 not looked for, 1 installed, 2 none }

function W11IconFontInstalled: Boolean;
begin
  if IconFontState = 0 then
    if W11FontInstalled('Segoe Fluent Icons') or W11FontInstalled('Segoe MDL2 Assets') then
      IconFontState := 1
    else
      IconFontState := 2;
  Result := IconFontState = 1;
end;

function W11FontSpec(const Name: string; Height, Weight: Integer): TW11FontSpec;
begin
  Result.Name := Name;
  Result.Height := Height;
  Result.Weight := Weight;
  Result.Italic := False;
end;

function W11FontSpecOf(Font: TFont): TW11FontSpec;
begin
  Result.Name := Font.Name;
  Result.Height := Abs(Font.Height);
  if fsBold in Font.Style then
    Result.Weight := FW_BOLD
  else
    Result.Weight := FW_NORMAL;
  Result.Italic := fsItalic in Font.Style;
end;

function W11SameFontSpec(const A, B: TW11FontSpec): Boolean;
begin
  Result := (A.Height = B.Height) and (A.Weight = B.Weight) and (A.Italic = B.Italic) and
    (A.Name = B.Name);
end;

var
  Measurer: TW11Painter;
  EngineSetting: TW11RenderEngine = reAuto;

function W11TextExtent(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize;
begin
  if Measurer = nil then
    Measurer := TW11Painter.Create(1, 1);
  Result := Measurer.TextSize(S, Font, MaxWidth);
end;

function W11Wide(const S: string): WideString;
begin
{$IFDEF UNICODE}
  Result := S;
{$ELSE}
  Result := CodePageToWide(S, CP_ACP);
{$ENDIF}
end;

function W11Str(const W: WideString): string;
begin
{$IFDEF UNICODE}
  Result := W;
{$ELSE}
  Result := WideToCodePage(W, CP_ACP);
{$ENDIF}
end;

function W11PixelPtr(Bits: Pointer; Index: Integer): PCardinal;
begin
  Result := PCardinal(NativeUInt(Bits) + NativeUInt(Index) * 4);
end;

{ ---- engines ---- }

function W11RenderEngine: TW11RenderEngine;
begin
  Result := EngineSetting;
end;

procedure W11SetRenderEngine(Value: TW11RenderEngine);
begin
  if Value = EngineSetting then Exit;
  EngineSetting := Value;
  { text is measured with the engine it is drawn with }
  FreeAndNil(Measurer);
end;

function W11RenderEngineInUse: TW11RenderEngine;
begin
  if (EngineSetting <> reGdiPlus) and TW11D2DEngine.Available then
    Result := reDirect2D
  else
    Result := reGdiPlus;
end;

constructor TW11PaintEngine.Create(DC: HDC; Bits: Pointer; Width, Height: Integer);
begin
  inherited Create;
  FDC := DC;
  FBits := Bits;
  FWidth := Width;
  FHeight := Height;
end;

class function TW11PaintEngine.Available: Boolean;
begin
  Result := True;
end;

procedure TW11PaintEngine.Clear(Color: TW11Color);
begin
end;

procedure TW11PaintEngine.SetClips(const Clips: TW11Clips);
begin
end;

procedure TW11PaintEngine.FillRect(const R: TRect; Color: TW11Color);
begin
end;

procedure TW11PaintEngine.FillPath(Path: TW11Path; Color: TW11Color);
begin
end;

procedure TW11PaintEngine.StrokePath(Path: TW11Path; const Stroke: TW11Stroke);
begin
end;

procedure TW11PaintEngine.FillPathBitmap(Path: TW11Path; Bitmap: TBitmap; Scale, DX, DY: Single);
begin
end;

procedure TW11PaintEngine.Text(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  Color: TW11Color; HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
begin
end;

function TW11PaintEngine.TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize;
begin
  Result.cx := 0;
  Result.cy := Font.Height;
end;

function TW11PaintEngine.TextBaseline(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags): Integer;
begin
  Result := W11NoTextLine;
end;

procedure TW11PaintEngine.Flush;
begin
  GdiFlush;
end;

procedure TW11PaintEngine.Release;
begin
  Flush;
end;

{ ---- TW11Path ---- }

function TW11Path.GetCmd(Index: Integer): TW11PathCmd;
begin
  Result := FCmds[Index];
end;

procedure TW11Path.Add(Op: TW11PathOp; X, Y, RX, RY, StartAngle, SweepAngle: Single);
begin
  if FCount = Length(FCmds) then
    SetLength(FCmds, FCount * 2 + 8);
  FCmds[FCount].Op := Op;
  FCmds[FCount].X := X;
  FCmds[FCount].Y := Y;
  FCmds[FCount].RX := RX;
  FCmds[FCount].RY := RY;
  FCmds[FCount].StartAngle := StartAngle;
  FCmds[FCount].SweepAngle := SweepAngle;
  Inc(FCount);
end;

procedure TW11Path.Clear;
begin
  FCount := 0;
end;

procedure TW11Path.MoveTo(X, Y: Single);
begin
  Add(poMove, X, Y, 0, 0, 0, 0);
end;

procedure TW11Path.LineTo(X, Y: Single);
begin
  Add(poLine, X, Y, 0, 0, 0, 0);
end;

procedure TW11Path.ArcTo(CX, CY, RX, RY, StartAngle, SweepAngle: Single);
begin
  Add(poArc, CX, CY, RX, RY, StartAngle, SweepAngle);
end;

procedure TW11Path.BezierTo(X1, Y1, X2, Y2, X, Y: Single);
begin
  Add(poBezier, X, Y, 0, 0, 0, 0);
  FCmds[FCount - 1].X1 := X1;
  FCmds[FCount - 1].Y1 := Y1;
  FCmds[FCount - 1].X2 := X2;
  FCmds[FCount - 1].Y2 := Y2;
end;

procedure TW11Path.CloseFigure;
begin
  Add(poClose, 0, 0, 0, 0, 0, 0);
end;

procedure TW11Path.Assign(Source: TW11Path; DX, DY: Single);
var
  I: Integer;
begin
  if Length(FCmds) < Source.FCount then
    SetLength(FCmds, Source.FCount);
  for I := 0 to Source.FCount - 1 do
  begin
    FCmds[I] := Source.FCmds[I];
    if FCmds[I].Op <> poClose then
    begin
      FCmds[I].X := FCmds[I].X + DX;
      FCmds[I].Y := FCmds[I].Y + DY;
    end;
    if FCmds[I].Op = poBezier then
    begin
      FCmds[I].X1 := FCmds[I].X1 + DX;
      FCmds[I].Y1 := FCmds[I].Y1 + DY;
      FCmds[I].X2 := FCmds[I].X2 + DX;
      FCmds[I].Y2 := FCmds[I].Y2 + DY;
    end;
  end;
  FCount := Source.FCount;
end;

{ ---- TW11Painter ---- }

var
  NextClipId: Cardinal = 0;

constructor TW11Painter.Create(AWidth, AHeight: Integer);
begin
  CreateFor(AWidth, AHeight, reAuto);
end;

constructor TW11Painter.CreateFor(AWidth, AHeight: Integer; Engine: TW11RenderEngine);
var
  Info: TBitmapInfo;
begin
  inherited Create;
  if AWidth < 1 then AWidth := 1;
  if AHeight < 1 then AHeight := 1;
  FWidth := AWidth;
  FHeight := AHeight;
  FPath := TW11Path.Create;
  FClipPaths := TList.Create;
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(Info.bmiHeader);
  Info.bmiHeader.biWidth := AWidth;
  Info.bmiHeader.biHeight := -AHeight;
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  FDC := CreateCompatibleDC(0);
  FBitmap := CreateDIBSection(FDC, Info, DIB_RGB_COLORS, FBits, 0, 0);
  if FBitmap <> 0 then
    FOldBitmap := SelectObject(FDC, FBitmap)
  else
    FBits := nil;
  if FBits = nil then
    FEngine := TW11PaintEngine.Create(FDC, nil, AWidth, AHeight)
  else if ((Engine = reAuto) and (W11RenderEngineInUse = reDirect2D)) or
    ((Engine = reDirect2D) and TW11D2DEngine.Available) then
    FEngine := TW11D2DEngine.Create(FDC, FBits, AWidth, AHeight)
  else
    FEngine := TW11GdipEngine.Create(FDC, FBits, AWidth, AHeight);
end;

destructor TW11Painter.Destroy;
var
  I: Integer;
begin
  FEngine.Free;
  if FCanvas <> nil then
  begin
    FCanvas.Handle := 0;
    FCanvas.Free;
  end;
  if FBitmap <> 0 then
  begin
    SelectObject(FDC, FOldBitmap);
    DeleteObject(FBitmap);
  end;
  DeleteDC(FDC);
  for I := 0 to FClipPaths.Count - 1 do
    TW11Path(FClipPaths[I]).Free;
  FClipPaths.Free;
  FPath.Free;
  inherited Destroy;
end;

function TW11Painter.GetDCHandle: HDC;
begin
  FEngine.Flush;
  Result := FDC;
end;

function TW11Painter.GetBits: Pointer;
begin
  FEngine.Flush;
  Result := FBits;
end;

procedure TW11Painter.SetOrigin(X, Y: Integer);
begin
  FOriginX := X;
  FOriginY := Y;
end;

procedure TW11Painter.MoveOrigin(DX, DY: Integer);
begin
  SetOrigin(FOriginX + DX, FOriginY + DY);
end;

procedure TW11Painter.Save;
var
  N: Integer;
begin
  N := Length(FStates);
  SetLength(FStates, N + 1);
  FStates[N].OriginX := FOriginX;
  FStates[N].OriginY := FOriginY;
  FStates[N].Clips := Copy(FClips);
end;

procedure TW11Painter.Restore;
var
  N: Integer;
begin
  N := Length(FStates) - 1;
  if N < 0 then Exit;
  FOriginX := FStates[N].OriginX;
  FOriginY := FStates[N].OriginY;
  FClips := FStates[N].Clips;
  SetLength(FStates, N);
  FEngine.SetClips(FClips);
end;

procedure TW11Painter.Clear(Color: TW11Color);
begin
  FEngine.Clear(Color);
end;

procedure TW11Painter.AddClip(const R: TRect; Path: TW11Path);
var
  N: Integer;
begin
  Inc(NextClipId);
  N := Length(FClips);
  SetLength(FClips, N + 1);
  FClips[N].Id := NextClipId;
  FClips[N].Rect := R;
  FClips[N].Path := Path;
  FEngine.SetClips(FClips);
end;

procedure TW11Painter.ClipRect(const R: TRect);
var
  B: TRect;
begin
  B := R;
  OffsetRect(B, FOriginX, FOriginY);
  AddClip(B, nil);
end;

procedure TW11Painter.ClipRoundRect(const R: TRect; Radius: Single);
var
  P: TW11Path;
begin
  if not RoundRectPath(R, 0, Radius, Radius, Radius, Radius) then Exit;
  { the clip keeps its path until the painter goes: a saved state may bring it back }
  P := TW11Path.Create;
  FClipPaths.Add(P);
  P.Assign(FPath, 0, 0);
  AddClip(Rect(0, 0, 0, 0), P);
end;

procedure TW11Painter.ResetClip;
begin
  FClips := nil;
  FEngine.SetClips(FClips);
end;

procedure TW11Painter.FillRect(const R: TRect; Color: TW11Color);
var
  B: TRect;
begin
  if Color shr 24 = 0 then Exit;
  B := R;
  OffsetRect(B, FOriginX, FOriginY);
  FEngine.FillRect(B, Color);
end;

{ FPath becomes R, in the bitmap's coordinates, inset by Inset on every side, with rounded
  corners (a radius of 0 is a square corner); False when nothing is left of R. }
function TW11Painter.RoundRectPath(const R: TRect; Inset, RTL, RTR, RBR, RBL: Single): Boolean;
var
  X, Y, W, H, M: Single;
begin
  FPath.Clear;
  X := FOriginX + R.Left + Inset;
  Y := FOriginY + R.Top + Inset;
  W := R.Right - R.Left - 2 * Inset;
  H := R.Bottom - R.Top - 2 * Inset;
  Result := (W > 0) and (H > 0);
  if not Result then Exit;
  M := W / 2;
  if H / 2 < M then M := H / 2;
  if RTL > M then RTL := M;
  if RTR > M then RTR := M;
  if RBR > M then RBR := M;
  if RBL > M then RBL := M;
  if RTL > 0 then FPath.ArcTo(X + RTL, Y + RTL, RTL, RTL, 180, 90) else FPath.LineTo(X, Y);
  if RTR > 0 then FPath.ArcTo(X + W - RTR, Y + RTR, RTR, RTR, 270, 90) else FPath.LineTo(X + W, Y);
  if RBR > 0 then FPath.ArcTo(X + W - RBR, Y + H - RBR, RBR, RBR, 0, 90) else FPath.LineTo(X + W, Y + H);
  if RBL > 0 then FPath.ArcTo(X + RBL, Y + H - RBL, RBL, RBL, 90, 90) else FPath.LineTo(X, Y + H);
  FPath.CloseFigure;
end;

{ FPath becomes the ellipse round (CX, CY), in the bitmap's coordinates. }
procedure TW11Painter.EllipsePath(CX, CY, RX, RY: Single);
begin
  FPath.Clear;
  FPath.ArcTo(CX, CY, RX, RY, 0, 360);
  FPath.CloseFigure;
end;

procedure TW11Painter.StrokeFPath(Width: Single; Color: TW11Color; Cap: TW11StrokeCap; Dash, Gap: Single);
var
  S: TW11Stroke;
begin
  S.Width := Width;
  S.Color := Color;
  S.Cap := Cap;
  S.Dash := Dash;
  S.Gap := Gap;
  FEngine.StrokePath(FPath, S);
end;

procedure TW11Painter.FillRoundRect(const R: TRect; Radius: Single; Color: TW11Color);
begin
  FillRoundRect(R, Radius, Radius, Radius, Radius, Color);
end;

procedure TW11Painter.FillRoundRect(const R: TRect; RTL, RTR, RBR, RBL: Single; Color: TW11Color);
begin
  if Color shr 24 = 0 then Exit;
  if RoundRectPath(R, 0, RTL, RTR, RBR, RBL) then
    FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.StrokeDashedRoundRect(const R: TRect; Radius, Width, Dash, Gap: Single; Color: TW11Color);
var
  H: Single;
begin
  if (Color shr 24 = 0) or (Width <= 0) then Exit;
  H := Width / 2;
  if RoundRectPath(R, H, Radius - H, Radius - H, Radius - H, Radius - H) then
    StrokeFPath(Width, Color, scFlat, Dash, Gap);
end;

procedure TW11Painter.StrokeRoundRect(const R: TRect; Radius, Width: Single; Color: TW11Color);
begin
  StrokeRoundRect(R, Radius, Radius, Radius, Radius, Width, Color);
end;

procedure TW11Painter.StrokeRoundRect(const R: TRect; RTL, RTR, RBR, RBL, Width: Single;
  Color: TW11Color);
var
  H: Single;
begin
  if Color shr 24 = 0 then Exit;
  H := Width / 2;
  if RoundRectPath(R, H, RTL - H, RTR - H, RBR - H, RBL - H) then
    StrokeFPath(Width, Color, scFlat);
end;

procedure TW11Painter.FillEllipse(const R: TRect; Color: TW11Color);
begin
  if (Color shr 24 = 0) or (R.Right <= R.Left) or (R.Bottom <= R.Top) then Exit;
  EllipsePath(FOriginX + (R.Left + R.Right) / 2, FOriginY + (R.Top + R.Bottom) / 2, (R.Right - R.Left) / 2,
    (R.Bottom - R.Top) / 2);
  FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.FillEllipseF(CX, CY, Radius: Single; Color: TW11Color);
begin
  if (Color shr 24 = 0) or (Radius <= 0) then Exit;
  EllipsePath(FOriginX + CX, FOriginY + CY, Radius, Radius);
  FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.StrokeEllipse(const R: TRect; Width: Single; Color: TW11Color);
var
  RX, RY: Single;
begin
  if Color shr 24 = 0 then Exit;
  RX := (R.Right - R.Left - Width) / 2;
  RY := (R.Bottom - R.Top - Width) / 2;
  if (RX <= 0) or (RY <= 0) then Exit;
  EllipsePath(FOriginX + (R.Left + R.Right) / 2, FOriginY + (R.Top + R.Bottom) / 2, RX, RY);
  StrokeFPath(Width, Color, scFlat);
end;

procedure TW11Painter.StrokeArc(const R: TRect; StartAngle, SweepAngle, Width: Single; Color: TW11Color);
var
  RX, RY: Single;
begin
  if (Color shr 24 = 0) or (SweepAngle = 0) then Exit;
  RX := (R.Right - R.Left - Width) / 2;
  RY := (R.Bottom - R.Top - Width) / 2;
  if (RX <= 0) or (RY <= 0) then Exit;
  FPath.Clear;
  FPath.ArcTo(FOriginX + (R.Left + R.Right) / 2, FOriginY + (R.Top + R.Bottom) / 2, RX, RY, StartAngle,
    SweepAngle);
  StrokeFPath(Width, Color, scRound);
end;

procedure TW11Painter.Line(X1, Y1, X2, Y2, Width: Single; Color: TW11Color);
begin
  if Color shr 24 = 0 then Exit;
  FPath.Clear;
  FPath.MoveTo(FOriginX + X1, FOriginY + Y1);
  FPath.LineTo(FOriginX + X2, FOriginY + Y2);
  StrokeFPath(Width, Color, scFlat);
end;

procedure TW11Painter.Polyline(const Points: array of TW11PointF; Width: Single; Color: TW11Color);
var
  I: Integer;
begin
  if (Color shr 24 = 0) or (Length(Points) < 2) then Exit;
  FPath.Clear;
  FPath.MoveTo(FOriginX + Points[0].X, FOriginY + Points[0].Y);
  for I := 1 to High(Points) do
    FPath.LineTo(FOriginX + Points[I].X, FOriginY + Points[I].Y);
  StrokeFPath(Width, Color, scRound);
end;

procedure TW11Painter.FillPolygon(const Points: array of TW11PointF; Color: TW11Color);
var
  I: Integer;
begin
  if (Color shr 24 = 0) or (Length(Points) < 3) then Exit;
  FPath.Clear;
  FPath.MoveTo(FOriginX + Points[0].X, FOriginY + Points[0].Y);
  for I := 1 to High(Points) do
    FPath.LineTo(FOriginX + Points[I].X, FOriginY + Points[I].Y);
  FPath.CloseFigure;
  FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.FillSector(CX, CY, ROuter, RInner, StartAngle, SweepAngle: Single; Color: TW11Color);
begin
  if (Color shr 24 = 0) or (SweepAngle = 0) or (ROuter <= 0) then Exit;
  CX := FOriginX + CX;
  CY := FOriginY + CY;
  FPath.Clear;
  FPath.ArcTo(CX, CY, ROuter, ROuter, StartAngle, SweepAngle);
  if RInner > 0 then
    FPath.ArcTo(CX, CY, RInner, RInner, StartAngle + SweepAngle, -SweepAngle)
  else
    FPath.LineTo(CX, CY);
  FPath.CloseFigure;
  FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.FillPath(Path: TW11Path; Color: TW11Color);
begin
  if (Path = nil) or (Color shr 24 = 0) then Exit;
  FPath.Assign(Path, FOriginX, FOriginY);
  FEngine.FillPath(FPath, Color);
end;

procedure TW11Painter.StrokePath(Path: TW11Path; Width: Single; Color: TW11Color);
begin
  if (Path = nil) or (Color shr 24 = 0) or (Width <= 0) then Exit;
  FPath.Assign(Path, FOriginX, FOriginY);
  StrokeFPath(Width, Color, scFlat);
end;

procedure TW11Painter.Text(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  Color: TW11Color; HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
var
  B: TRect;
begin
  if (S = '') or (Color shr 24 = 0) then Exit;
  B := R;
  OffsetRect(B, FOriginX, FOriginY);
  FEngine.Text(S, B, Font, Color, HAlign, VAlign, Flags);
  if FLineWanted and (FLineBase = W11NoTextLine) and not (wtAside in Flags) and
    (Font.Name <> W11IconFontName) then
  begin
    FLineBase := FEngine.TextBaseline(S, B, Font, HAlign, VAlign, Flags);
    if (FLineBase <> W11NoTextLine) and (HAlign = whLeft) then
      FLineLeft := B.Left;
  end;
end;

procedure TW11Painter.StartTextLine;
begin
  FLineWanted := True;
  FLineLeft := W11NoTextLine;
  FLineBase := W11NoTextLine;
end;

function TW11Painter.TextLine(var Left, Base: Integer): Boolean;
begin
  Result := FLineWanted and (FLineBase <> W11NoTextLine);
  if Result then
  begin
    Left := FLineLeft;
    Base := FLineBase;
  end
  else
  begin
    Left := W11NoTextLine;
    Base := W11NoTextLine;
  end;
end;

function TW11Painter.TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize;
begin
  Result := FEngine.TextSize(S, Font, MaxWidth);
end;

{ The figures of Data (W11IconPathData's) filled into Painter, the 20 x 20 box at (X0, Y0) K pixels a unit: each
  path by itself. }
procedure FillIconPaths(Painter: TW11Painter; const Data: string; X0, Y0, K: Single; Color: TW11Color);
var
  Path: TW11Path;
  I, N, Count: Integer;
  Op: Char;
  V: array[0..5] of Single;

  function Number: Single;
  var
    Neg: Boolean;
    Value: Integer;
  begin
    while (I <= Length(Data)) and (Data[I] = ' ') do Inc(I);
    Neg := (I <= Length(Data)) and (Data[I] = '-');
    if Neg then Inc(I);
    Value := 0;
    while (I <= Length(Data)) and (Data[I] >= '0') and (Data[I] <= '9') do
    begin
      Value := Value * 10 + Ord(Data[I]) - Ord('0');
      Inc(I);
    end;
    if Neg then Value := -Value;
    Result := Value / 100 * K;
  end;

begin
  Path := TW11Path.Create;
  try
    I := 1;
    while I <= Length(Data) do
    begin
      Op := Data[I];
      Inc(I);
      case Op of
        'M', 'L': Count := 2;
        'C': Count := 6;
      else
        Count := 0;
      end;
      for N := 0 to Count - 1 do
        if N mod 2 = 0 then V[N] := X0 + Number else V[N] := Y0 + Number;
      case Op of
        'M': Path.MoveTo(V[0], V[1]);
        'L': Path.LineTo(V[0], V[1]);
        'C': Path.BezierTo(V[0], V[1], V[2], V[3], V[4], V[5]);
        'Z': Path.CloseFigure;
        '|':
          begin
            Painter.FillPath(Path, Color);
            Path.Clear;
          end;
      end;
    end;
    if Path.Count > 0 then
      Painter.FillPath(Path, Color);
  finally
    Path.Free;
  end;
end;

procedure TW11Painter.Glyph(Code: Word; const R: TRect; Size: Integer; Color: TW11Color);
var
  S: WideString;
  B: TRect;
  CX, CY, Half: Integer;
begin
  if Code = 0 then Exit;
  if not W11IconFontInstalled then
  begin
    { the shape in a box of Size pixels, centred in R as the font's glyph is }
    FillIconPaths(Self, W11IconPathData(Code), (R.Left + R.Right - Size) / 2, (R.Top + R.Bottom - Size) / 2,
      Size / 20, Color);
    Exit;
  end;
  SetLength(S, 1);
  S[1] := WideChar(Code);
  { text is clipped to its layout box, and a glyph's advance can be wider than Size (the folder):
    the glyph is centred on R's centre in a box of at least twice its size }
  CX := (R.Left + R.Right) div 2;
  CY := (R.Top + R.Bottom) div 2;
  Half := Size;
  if (R.Right - R.Left) div 2 > Half then Half := (R.Right - R.Left) div 2;
  if (R.Bottom - R.Top) div 2 > Half then Half := (R.Bottom - R.Top) div 2;
  B := Rect(CX - Half, CY - Half, CX - Half + 2 * Half + (R.Right - R.Left) mod 2,
    CY - Half + 2 * Half + (R.Bottom - R.Top) mod 2);
  Text(S, B, W11FontSpec(W11IconFontName, Size, FW_NORMAL), Color, whCenter, wvCenter, []);
end;

procedure TW11Painter.DrawImage(Images: TCustomImageList; Index, X, Y: Integer; Enabled: Boolean);
begin
  if (Images = nil) or (Index < 0) or (Index >= Images.Count) then Exit;
  FEngine.Flush;
  Images.Draw(Self.CanvasFor, FOriginX + X, FOriginY + Y, Index, Enabled);
end;

function TW11Painter.CanvasFor: TCanvas;
begin
  if FCanvas = nil then
  begin
    FCanvas := TCanvas.Create;
    FCanvas.Handle := FDC;
  end;
  Result := FCanvas;
end;

procedure TW11Painter.FillGraphic(Graphic: TGraphic; const R: TRect; Round: Boolean; Radius: Single);
var
  Bmp: TBitmap;
  W, H: Integer;
  S: Single;
begin
  if (Graphic = nil) or Graphic.Empty then Exit;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  if (W <= 0) or (H <= 0) then Exit;
  Bmp := TBitmap.Create;
  try
    Bmp.PixelFormat := pf32bit;
    Bmp.Width := Graphic.Width;
    Bmp.Height := Graphic.Height;
    Bmp.Canvas.Draw(0, 0, Graphic);
    if (Bmp.Width = 0) or (Bmp.Height = 0) then Exit;
    { cover R: the larger of the two scales, centred }
    S := W / Bmp.Width;
    if H / Bmp.Height > S then S := H / Bmp.Height;
    if Round then
      EllipsePath(FOriginX + R.Left + W / 2, FOriginY + R.Top + H / 2, W / 2, H / 2)
    else if not RoundRectPath(R, 0, Radius, Radius, Radius, Radius) then
      Exit;
    FEngine.FillPathBitmap(FPath, Bmp, S, FOriginX + R.Left + (W - Bmp.Width * S) / 2,
      FOriginY + R.Top + (H - Bmp.Height * S) / 2);
  finally
    Bmp.Free;
  end;
end;

procedure TW11Painter.DrawIcon(Icon: HICON; const R: TRect);
begin
  if Icon = 0 then Exit;
  FEngine.Flush;
  { DrawIconEx blends an icon with an alpha channel into the premultiplied pixels }
  DrawIconEx(FDC, FOriginX + R.Left, FOriginY + R.Top, Icon, R.Right - R.Left, R.Bottom - R.Top, 0, 0,
    DI_NORMAL);
end;

function TW11Painter.Pixel(X, Y: Integer): TW11Color;
begin
  Result := 0;
  if (FBits = nil) or (X < 0) or (Y < 0) or (X >= FWidth) or (Y >= FHeight) then Exit;
  FEngine.Flush;
  Result := W11PixelPtr(FBits, Y * FWidth + X)^;
end;

{ Blends the opaque colour Argb (its alpha ignored) with Coverage 0..1 over the
  painter's pixel at (X, Y) of the drawing's coordinates. }
procedure TW11Painter.BlendPixel(X, Y: Integer; Argb: TW11Color; Coverage: Single);
var
  BX, BY, K: Integer;
  Px: PCardinal;
  D: Cardinal;

  function Mix(Shift: Integer): Cardinal;
  begin
    Result := ((((Argb shr Shift) and $FF) * Cardinal(K)) + ((D shr Shift) and $FF) * Cardinal(255 - K)) div 255;
  end;

begin
  BX := FOriginX + X;
  BY := FOriginY + Y;
  if (FBits = nil) or (BX < 0) or (BY < 0) or (BX >= FWidth) or (BY >= FHeight) then Exit;
  K := Round(Coverage * 255);
  if K <= 0 then Exit;
  FEngine.Flush;
  Px := W11PixelPtr(FBits, BY * FWidth + BX);
  if K >= 255 then
    Px^ := $FF000000 or (Argb and $00FFFFFF)
  else
  begin
    D := Px^;
    Px^ := ((Cardinal(K) * 255 + (D shr 24) * Cardinal(255 - K)) div 255) shl 24 or (Mix(16) shl 16) or
      (Mix(8) shl 8) or Mix(0);
  end;
end;

function W11EllipsePoint(CX, CY, RX, RY, Angle: Single): TW11PointF;
var
  C, S, R: Double;
begin
  C := Cos(Angle * Pi / 180);
  S := Sin(Angle * Pi / 180);
  if (RX <= 0) or (RY <= 0) then
    R := 0
  else
    R := 1 / Sqrt(Sqr(C / RX) + Sqr(S / RY));
  Result.X := CX + R * C;
  Result.Y := CY + R * S;
end;

{ How much of the pixel centred on (PX, PY) lies inside R rounded by Radius. }
function W11RoundRectCoverage(PX, PY: Single; const R: TRect; Radius: Single): Single;
var
  HW, HH, QX, QY, D: Single;
begin
  HW := (R.Right - R.Left) / 2;
  HH := (R.Bottom - R.Top) / 2;
  if Radius > HW then Radius := HW;
  if Radius > HH then Radius := HH;
  QX := Abs(PX - (R.Left + HW)) - (HW - Radius);
  QY := Abs(PY - (R.Top + HH)) - (HH - Radius);
  D := Sqrt(Sqr(Max(QX, 0)) + Sqr(Max(QY, 0))) + Min(Max(QX, QY), 0) - Radius;
  Result := 0.5 - D;
  if Result < 0 then Result := 0;
  if Result > 1 then Result := 1;
end;

{ Pixels (premultiplied ARGB, W x H, top row first) drawn over the painter's
  bitmap at (X, Y) of the painter's origin. }
procedure TW11Painter.DrawPixels(X, Y, W, H: Integer; const Pixels: array of Cardinal);
var
  Row, Col, DX, DY, SA: Integer;
  Src, Dst: Cardinal;
  D: PCardinal;

  function Channel(Shift: Integer): Cardinal;
  begin
    Result := ((Src shr Shift) and $FF) + ((Dst shr Shift) and $FF) * Cardinal(255 - SA) div 255;
    if Result > 255 then Result := 255;
  end;

begin
  if (FBits = nil) or (Length(Pixels) < W * H) then Exit;
  FEngine.Flush;
  for Row := 0 to H - 1 do
  begin
    DY := FOriginY + Y + Row;
    if (DY < 0) or (DY >= FHeight) then Continue;
    for Col := 0 to W - 1 do
    begin
      DX := FOriginX + X + Col;
      if (DX < 0) or (DX >= FWidth) then Continue;
      Src := Pixels[Row * W + Col];
      SA := Src shr 24;
      if SA = 0 then Continue;
      D := W11PixelPtr(FBits, DY * FWidth + DX);
      Dst := D^;
      D^ := (Channel(24) shl 24) or (Channel(16) shl 16) or (Channel(8) shl 8) or Channel(0);
    end;
  end;
end;

{ A box blur of Radius over the W x H bytes of A, along rows then columns. }
procedure W11BoxBlur(var A: array of Byte; W, H, Radius: Integer);
var
  Tmp: array of Byte;
  X, Y, I, Sum, N: Integer;
begin
  if Radius < 1 then Exit;
  SetLength(Tmp, W * H);
  N := 2 * Radius + 1;
  for Y := 0 to H - 1 do
  begin
    Sum := 0;
    for I := -Radius to Radius do
      if (I >= 0) and (I < W) then Inc(Sum, A[Y * W + I]);
    for X := 0 to W - 1 do
    begin
      Tmp[Y * W + X] := Sum div N;
      if X + Radius + 1 < W then Inc(Sum, A[Y * W + X + Radius + 1]);
      if X - Radius >= 0 then Dec(Sum, A[Y * W + X - Radius]);
    end;
  end;
  for X := 0 to W - 1 do
  begin
    Sum := 0;
    for I := -Radius to Radius do
      if (I >= 0) and (I < H) then Inc(Sum, Tmp[I * W + X]);
    for Y := 0 to H - 1 do
    begin
      A[Y * W + X] := Sum div N;
      if Y + Radius + 1 < H then Inc(Sum, Tmp[(Y + Radius + 1) * W + X]);
      if Y - Radius >= 0 then Dec(Sum, Tmp[(Y - Radius) * W + X]);
    end;
  end;
end;

procedure TW11Painter.Flatten(Ground: TW11Color);
var
  I: Integer;
  P: PCardinal;
  C, K: Cardinal;

  function Channel(Shift: Integer): Cardinal;
  begin
    Result := ((C shr Shift) and $FF) + ((Ground shr Shift) and $FF) * K div 255;
    if Result > 255 then Result := 255;
  end;

begin
  if FBits = nil then Exit;
  FEngine.Release;
  P := FBits;
  for I := 0 to FWidth * FHeight - 1 do
  begin
    C := P^;
    K := 255 - C shr 24;
    P^ := $FF000000 or Channel(16) shl 16 or Channel(8) shl 8 or Channel(0);
    Inc(P);
  end;
end;

procedure TW11Painter.TakeAlpha(OverWhite: TW11Painter);
var
  I, D, DG, DB, A, R, G, B: Integer;
  PB, PW: PCardinal;
  CB, CW: Cardinal;
begin
  if (FBits = nil) or (OverWhite = nil) or (OverWhite.FBits = nil) or (OverWhite.FWidth <> FWidth) or
    (OverWhite.FHeight <> FHeight) then Exit;
  FEngine.Release;
  OverWhite.FEngine.Release;
  PB := FBits;
  PW := OverWhite.FBits;
  for I := 0 to FWidth * FHeight - 1 do
  begin
    CB := PB^;
    CW := PW^;
    R := (CB shr 16) and $FF;
    G := (CB shr 8) and $FF;
    B := CB and $FF;
    { the largest difference of the three channels (ClearType's differ): what shows of the ground }
    D := Integer((CW shr 16) and $FF) - R;
    DG := Integer((CW shr 8) and $FF) - G;
    DB := Integer(CW and $FF) - B;
    if DG > D then D := DG;
    if DB > D then D := DB;
    if D < 0 then D := 0 else if D > 255 then D := 255;
    A := 255 - D;
    if R > A then R := A;
    if G > A then G := A;
    if B > A then B := A;
    PB^ := Cardinal(A) shl 24 or Cardinal(R) shl 16 or Cardinal(G) shl 8 or Cardinal(B);
    Inc(PB);
    Inc(PW);
  end;
end;

procedure TW11Painter.Draw(DC: HDC; X, Y: Integer);
begin
  FEngine.Release;
  BitBlt(DC, X, Y, FWidth, FHeight, FDC, 0, 0, SRCCOPY);
end;

initialization

finalization
  FreeAndNil(Measurer);
end.
