{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit W11Gdip;

{ The painters' GDI+ engine (TW11GdipEngine), and the part of GDI+'s flat API
  (gdiplus.dll) it draws with: graphics on a 32-bit premultiplied bitmap, solid
  and texture brushes, pens, paths, and text. gdiplus.dll is loaded and started
  on first use (GdipReady), never from a unit's initialization, and shut down at
  finalization.

  The engine draws where Direct2D is missing (W11D2D), or when the program asks
  for it (W11SetRenderEngine). Text is GDI+'s: regular and bold faces only - a
  semibold weight takes the face Windows has for it ('Segoe UI Semibold') -,
  grayscale antialiased and fitted to the pixel grid. }

interface

uses Windows, Graphics, W11Paint;

type
  TGpStatus = Integer;
  TGpGraphics = Pointer;
  TGpBitmap = Pointer;
  TGpBrush = Pointer;
  TGpPen = Pointer;
  TGpPath = Pointer;
  TGpFont = Pointer;
  TGpFontFamily = Pointer;
  TGpStringFormat = Pointer;
  TArgb = Cardinal;

  TGpRectF = packed record
    X, Y, Width, Height: Single;
  end;

const
  GpOk = 0;
  PixelFormat32bppPARGB = $000E200B;
  PixelFormat32bppRGB = $00022009;
  WrapModeClamp = 4;
  SmoothingModeAntiAlias = 4;
  PixelOffsetModeHalf = 4;
  TextRenderingHintAntiAliasGridFit = 3;
  TextRenderingHintAntiAlias = 4;
  UnitPixel = 2;
  FillModeAlternate = 0;
  LineCapFlat = 0;
  LineCapRound = 2;
  StringAlignmentNear = 0;
  StringAlignmentCenter = 1;
  StringAlignmentFar = 2;
  StringTrimmingNone = 0;
  StringTrimmingEllipsisCharacter = 3;
  StringFormatFlagsNoWrap = $00001000;
  StringFormatFlagsNoClip = $00004000;
  StringFormatFlagsMeasureTrailingSpaces = $00000800;
  MatrixOrderAppend = 1;
  CombineModeReplace = 0;
  CombineModeIntersect = 1;

var
  GdipCreateBitmapFromScan0: function(Width, Height, Stride, Format: Integer; Scan0: Pointer;
    out Bitmap: TGpBitmap): TGpStatus; stdcall;
  GdipGetImageGraphicsContext: function(Image: TGpBitmap; out Graphics: TGpGraphics): TGpStatus; stdcall;
  GdipDisposeImage: function(Image: TGpBitmap): TGpStatus; stdcall;
  GdipDeleteGraphics: function(Graphics: TGpGraphics): TGpStatus; stdcall;
  GdipSetSmoothingMode: function(Graphics: TGpGraphics; Mode: Integer): TGpStatus; stdcall;
  GdipSetPixelOffsetMode: function(Graphics: TGpGraphics; Mode: Integer): TGpStatus; stdcall;
  GdipSetTextRenderingHint: function(Graphics: TGpGraphics; Mode: Integer): TGpStatus; stdcall;
  GdipGraphicsClear: function(Graphics: TGpGraphics; Color: TArgb): TGpStatus; stdcall;
  GdipTranslateWorldTransform: function(Graphics: TGpGraphics; DX, DY: Single; Order: Integer): TGpStatus; stdcall;
  GdipResetWorldTransform: function(Graphics: TGpGraphics): TGpStatus; stdcall;
  GdipSetClipRect: function(Graphics: TGpGraphics; X, Y, Width, Height: Single; Mode: Integer): TGpStatus; stdcall;
  GdipSetClipPath: function(Graphics: TGpGraphics; Path: TGpPath; Mode: Integer): TGpStatus; stdcall;
  GdipResetClip: function(Graphics: TGpGraphics): TGpStatus; stdcall;
  GdipSaveGraphics: function(Graphics: TGpGraphics; out State: Cardinal): TGpStatus; stdcall;
  GdipRestoreGraphics: function(Graphics: TGpGraphics; State: Cardinal): TGpStatus; stdcall;
  GdipCreateSolidFill: function(Color: TArgb; out Brush: TGpBrush): TGpStatus; stdcall;
  GdipDeleteBrush: function(Brush: TGpBrush): TGpStatus; stdcall;
  GdipCreatePen1: function(Color: TArgb; Width: Single; AUnit: Integer; out Pen: TGpPen): TGpStatus; stdcall;
  GdipDeletePen: function(Pen: TGpPen): TGpStatus; stdcall;
  GdipSetPenStartCap: function(Pen: TGpPen; Cap: Integer): TGpStatus; stdcall;
  GdipSetPenEndCap: function(Pen: TGpPen; Cap: Integer): TGpStatus; stdcall;
  GdipSetPenDashArray: function(Pen: TGpPen; Dash: PSingle; Count: Integer): TGpStatus; stdcall;
  GdipCreatePath: function(FillMode: Integer; out Path: TGpPath): TGpStatus; stdcall;
  GdipDeletePath: function(Path: TGpPath): TGpStatus; stdcall;
  GdipStartPathFigure: function(Path: TGpPath): TGpStatus; stdcall;
  GdipAddPathArc: function(Path: TGpPath; X, Y, Width, Height, StartAngle, SweepAngle: Single): TGpStatus; stdcall;
  GdipAddPathLine: function(Path: TGpPath; X1, Y1, X2, Y2: Single): TGpStatus; stdcall;
  GdipAddPathBezier: function(Path: TGpPath; X1, Y1, X2, Y2, X3, Y3, X4, Y4: Single): TGpStatus; stdcall;
  GdipClosePathFigure: function(Path: TGpPath): TGpStatus; stdcall;
  GdipFillPath: function(Graphics: TGpGraphics; Brush: TGpBrush; Path: TGpPath): TGpStatus; stdcall;
  GdipDrawPath: function(Graphics: TGpGraphics; Pen: TGpPen; Path: TGpPath): TGpStatus; stdcall;
  GdipFillPolygon: function(Graphics: TGpGraphics; Brush: TGpBrush; Points: Pointer; Count, FillMode: Integer): TGpStatus; stdcall;
  GdipFillRectangle: function(Graphics: TGpGraphics; Brush: TGpBrush; X, Y, Width, Height: Single): TGpStatus; stdcall;
  GdipFillEllipse: function(Graphics: TGpGraphics; Brush: TGpBrush; X, Y, Width, Height: Single): TGpStatus; stdcall;
  GdipDrawEllipse: function(Graphics: TGpGraphics; Pen: TGpPen; X, Y, Width, Height: Single): TGpStatus; stdcall;
  GdipDrawArc: function(Graphics: TGpGraphics; Pen: TGpPen; X, Y, Width, Height, StartAngle,
    SweepAngle: Single): TGpStatus; stdcall;
  GdipDrawLine: function(Graphics: TGpGraphics; Pen: TGpPen; X1, Y1, X2, Y2: Single): TGpStatus; stdcall;
  GdipDrawLines: function(Graphics: TGpGraphics; Pen: TGpPen; Points: Pointer; Count: Integer): TGpStatus; stdcall;
  GdipCreateFontFromLogfontA: function(DC: HDC; LogFont: PLogFontA; out Font: TGpFont): TGpStatus; stdcall;
  GdipCreateFontFromLogfontW: function(DC: HDC; LogFont: PLogFontW; out Font: TGpFont): TGpStatus; stdcall;
  GdipDeleteFont: function(Font: TGpFont): TGpStatus; stdcall;
  GdipGetFamily: function(Font: TGpFont; out Family: TGpFontFamily): TGpStatus; stdcall;
  GdipDeleteFontFamily: function(Family: TGpFontFamily): TGpStatus; stdcall;
  GdipGetFontStyle: function(Font: TGpFont; out Style: Integer): TGpStatus; stdcall;
  GdipGetFontSize: function(Font: TGpFont; out Size: Single): TGpStatus; stdcall;
  GdipGetCellAscent: function(Family: TGpFontFamily; Style: Integer; out Ascent: Word): TGpStatus; stdcall;
  GdipGetEmHeight: function(Family: TGpFontFamily; Style: Integer; out EmHeight: Word): TGpStatus; stdcall;
  GdipStringFormatGetGenericTypographic: function(out Format: TGpStringFormat): TGpStatus; stdcall;
  GdipCloneStringFormat: function(Format: TGpStringFormat; out Clone: TGpStringFormat): TGpStatus; stdcall;
  GdipDeleteStringFormat: function(Format: TGpStringFormat): TGpStatus; stdcall;
  GdipSetStringFormatAlign: function(Format: TGpStringFormat; Align: Integer): TGpStatus; stdcall;
  GdipSetStringFormatLineAlign: function(Format: TGpStringFormat; Align: Integer): TGpStatus; stdcall;
  GdipSetStringFormatTrimming: function(Format: TGpStringFormat; Trimming: Integer): TGpStatus; stdcall;
  GdipSetStringFormatFlags: function(Format: TGpStringFormat; Flags: Integer): TGpStatus; stdcall;
  GdipCreateTexture: function(Image: TGpBitmap; WrapMode: Integer; out Texture: TGpBrush): TGpStatus; stdcall;
  GdipScaleTextureTransform: function(Brush: TGpBrush; SX, SY: Single; Order: Integer): TGpStatus; stdcall;
  GdipTranslateTextureTransform: function(Brush: TGpBrush; DX, DY: Single; Order: Integer): TGpStatus; stdcall;
  GdipDrawString: function(Graphics: TGpGraphics; Str: PWideChar; Length: Integer; Font: TGpFont;
    const LayoutRect: TGpRectF; Format: TGpStringFormat; Brush: TGpBrush): TGpStatus; stdcall;
  GdipMeasureString: function(Graphics: TGpGraphics; Str: PWideChar; Length: Integer; Font: TGpFont;
    const LayoutRect: TGpRectF; Format: TGpStringFormat; var BoundingBox: TGpRectF;
    CodepointsFitted, LinesFilled: PInteger): TGpStatus; stdcall;

type
  { The GDI+ engine: a GDI+ graphics over the painter's bitmap (premultiplied ARGB), antialiased,
    pixel centres at half coordinates - a rectangle of whole coordinates covers whole pixels. }
  TW11GdipEngine = class(TW11PaintEngine)
  private
    FGpBitmap: TGpBitmap;
    FGraphics: TGpGraphics;
    FFormat: TGpStringFormat;
    FFont: TGpFont;
    FFontSpec: TW11FontSpec;
    FClipIds: array of Cardinal;
    procedure ReleaseGraphics;
    function MakePath(Path: TW11Path): TGpPath;
    function SelectFont(const Spec: TW11FontSpec): Boolean;
    procedure PrepareFormat(HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
  public
    constructor Create(DC: HDC; Bits: Pointer; Width, Height: Integer); override;
    destructor Destroy; override;
    class function Available: Boolean; override;
    procedure Clear(Color: TW11Color); override;
    procedure SetClips(const Clips: TW11Clips); override;
    procedure FillRect(const R: TRect; Color: TW11Color); override;
    procedure FillPath(Path: TW11Path; Color: TW11Color); override;
    procedure StrokePath(Path: TW11Path; const Stroke: TW11Stroke); override;
    procedure FillPathBitmap(Path: TW11Path; Bitmap: TBitmap; Scale, DX, DY: Single); override;
    procedure Text(const S: WideString; const R: TRect; const Font: TW11FontSpec; Color: TW11Color;
      HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags); override;
    function TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize; override;
    function TextBaseline(const S: WideString; const R: TRect; const Font: TW11FontSpec; HAlign: TW11HAlign;
      VAlign: TW11VAlign; Flags: TW11TextFlags): Integer; override;
    procedure Release; override;
  end;

{ True when gdiplus.dll is loaded, every function above bound, and GDI+ started. }
function GdipReady: Boolean;

implementation

uses Classes, SysUtils;

type
  TGdiplusStartupInput = record
    GdiplusVersion: Cardinal;
    DebugEventCallback: Pointer;
    SuppressBackgroundThread: BOOL;
    SuppressExternalCodecs: BOOL;
  end;

var
  GdipLib: HMODULE = 0;
  GdipToken: ULONG_PTR = 0;
  GdipState: Integer = 0;   { 0 not tried, 1 ready, -1 failed }
  GdiplusStartup: function(out Token: ULONG_PTR; const Input: TGdiplusStartupInput;
    Output: Pointer): TGpStatus; stdcall;
  GdiplusShutdown: procedure(Token: ULONG_PTR); stdcall;
  { the engines that hold GDI+ objects: released before GDI+ is shut down }
  Engines: TList;
  EnginesDone: Boolean = False;

function Bind(var Proc; const Name: string): Boolean;
begin
  Pointer(Proc) := GetProcAddress(GdipLib, PChar(Name));
  Result := Pointer(Proc) <> nil;
end;

function BindAll: Boolean;
begin
  Result :=
    Bind(GdiplusStartup, 'GdiplusStartup') and Bind(GdiplusShutdown, 'GdiplusShutdown') and
    Bind(GdipCreateBitmapFromScan0, 'GdipCreateBitmapFromScan0') and
    Bind(GdipGetImageGraphicsContext, 'GdipGetImageGraphicsContext') and
    Bind(GdipDisposeImage, 'GdipDisposeImage') and Bind(GdipDeleteGraphics, 'GdipDeleteGraphics') and
    Bind(GdipSetSmoothingMode, 'GdipSetSmoothingMode') and
    Bind(GdipSetPixelOffsetMode, 'GdipSetPixelOffsetMode') and
    Bind(GdipSetTextRenderingHint, 'GdipSetTextRenderingHint') and
    Bind(GdipGraphicsClear, 'GdipGraphicsClear') and
    Bind(GdipTranslateWorldTransform, 'GdipTranslateWorldTransform') and
    Bind(GdipResetWorldTransform, 'GdipResetWorldTransform') and
    Bind(GdipSetClipRect, 'GdipSetClipRect') and Bind(GdipSetClipPath, 'GdipSetClipPath') and
    Bind(GdipResetClip, 'GdipResetClip') and
    Bind(GdipSaveGraphics, 'GdipSaveGraphics') and Bind(GdipRestoreGraphics, 'GdipRestoreGraphics') and
    Bind(GdipCreateSolidFill, 'GdipCreateSolidFill') and Bind(GdipDeleteBrush, 'GdipDeleteBrush') and
    Bind(GdipCreatePen1, 'GdipCreatePen1') and Bind(GdipDeletePen, 'GdipDeletePen') and
    Bind(GdipSetPenStartCap, 'GdipSetPenStartCap') and Bind(GdipSetPenEndCap, 'GdipSetPenEndCap') and
    Bind(GdipSetPenDashArray, 'GdipSetPenDashArray') and
    Bind(GdipCreatePath, 'GdipCreatePath') and Bind(GdipDeletePath, 'GdipDeletePath') and
    Bind(GdipStartPathFigure, 'GdipStartPathFigure') and
    Bind(GdipAddPathArc, 'GdipAddPathArc') and Bind(GdipAddPathLine, 'GdipAddPathLine') and
    Bind(GdipAddPathBezier, 'GdipAddPathBezier') and
    Bind(GdipClosePathFigure, 'GdipClosePathFigure') and
    Bind(GdipFillPath, 'GdipFillPath') and Bind(GdipDrawPath, 'GdipDrawPath') and
    Bind(GdipFillPolygon, 'GdipFillPolygon') and
    Bind(GdipFillRectangle, 'GdipFillRectangle') and
    Bind(GdipFillEllipse, 'GdipFillEllipse') and Bind(GdipDrawEllipse, 'GdipDrawEllipse') and
    Bind(GdipDrawArc, 'GdipDrawArc') and Bind(GdipDrawLine, 'GdipDrawLine') and
    Bind(GdipDrawLines, 'GdipDrawLines') and
    Bind(GdipCreateFontFromLogfontA, 'GdipCreateFontFromLogfontA') and
    Bind(GdipCreateFontFromLogfontW, 'GdipCreateFontFromLogfontW') and
    Bind(GdipDeleteFont, 'GdipDeleteFont') and
    Bind(GdipGetFamily, 'GdipGetFamily') and Bind(GdipDeleteFontFamily, 'GdipDeleteFontFamily') and
    Bind(GdipGetFontStyle, 'GdipGetFontStyle') and Bind(GdipGetFontSize, 'GdipGetFontSize') and
    Bind(GdipGetCellAscent, 'GdipGetCellAscent') and Bind(GdipGetEmHeight, 'GdipGetEmHeight') and
    Bind(GdipStringFormatGetGenericTypographic, 'GdipStringFormatGetGenericTypographic') and
    Bind(GdipCloneStringFormat, 'GdipCloneStringFormat') and
    Bind(GdipDeleteStringFormat, 'GdipDeleteStringFormat') and
    Bind(GdipSetStringFormatAlign, 'GdipSetStringFormatAlign') and
    Bind(GdipSetStringFormatLineAlign, 'GdipSetStringFormatLineAlign') and
    Bind(GdipSetStringFormatTrimming, 'GdipSetStringFormatTrimming') and
    Bind(GdipSetStringFormatFlags, 'GdipSetStringFormatFlags') and
    Bind(GdipCreateTexture, 'GdipCreateTexture') and
    Bind(GdipScaleTextureTransform, 'GdipScaleTextureTransform') and
    Bind(GdipTranslateTextureTransform, 'GdipTranslateTextureTransform') and
    Bind(GdipDrawString, 'GdipDrawString') and Bind(GdipMeasureString, 'GdipMeasureString');
end;

function GdipReady: Boolean;
var
  Input: TGdiplusStartupInput;
begin
  if GdipState = 0 then
  begin
    GdipState := -1;
    GdipLib := LoadLibrary('gdiplus.dll');
    if (GdipLib <> 0) and BindAll then
    begin
      FillChar(Input, SizeOf(Input), 0);
      Input.GdiplusVersion := 1;
      if GdiplusStartup(GdipToken, Input, nil) = GpOk then
        GdipState := 1;
    end;
  end;
  Result := GdipState = 1;
end;

{ ---- fonts ---- }

var
  SemiboldFaces: TStringList;

{ The face of Name's semibold weight ('Segoe UI Semibold', 'Segoe UI Variable
  Text Semibold'), or '' when Windows has none. }
function SemiboldFace(const Name: string): string;
var
  I: Integer;
begin
  if SemiboldFaces = nil then
    SemiboldFaces := TStringList.Create;
  I := SemiboldFaces.IndexOfName(Name);
  if I < 0 then
  begin
    { a face name has 31 characters at most: 'Segoe UI Variable Display Semib' }
    Result := Copy(Name + ' Semibold', 1, LF_FACESIZE - 1);
    if not W11FontInstalled(Result) then
      Result := '';
    SemiboldFaces.Add(Name + '=' + Result);
  end
  else
    Result := SemiboldFaces.Values[Name];
end;

{ ---- TW11GdipEngine ---- }

constructor TW11GdipEngine.Create(DC: HDC; Bits: Pointer; Width, Height: Integer);
var
  Generic: TGpStringFormat;
begin
  inherited Create(DC, Bits, Width, Height);
  if (Engines = nil) and not EnginesDone then
    Engines := TList.Create;
  if Engines <> nil then
    Engines.Add(Self);
  if (Bits = nil) or not GdipReady then Exit;
  if GdipCreateBitmapFromScan0(Width, Height, Width * 4, PixelFormat32bppPARGB, Bits, FGpBitmap) <> GpOk then
  begin
    FGpBitmap := nil;
    Exit;
  end;
  if GdipGetImageGraphicsContext(FGpBitmap, FGraphics) <> GpOk then
  begin
    FGraphics := nil;
    Exit;
  end;
  GdipSetSmoothingMode(FGraphics, SmoothingModeAntiAlias);
  GdipSetPixelOffsetMode(FGraphics, PixelOffsetModeHalf);
  GdipSetTextRenderingHint(FGraphics, TextRenderingHintAntiAliasGridFit);
  if GdipStringFormatGetGenericTypographic(Generic) = GpOk then
    GdipCloneStringFormat(Generic, FFormat);
end;

destructor TW11GdipEngine.Destroy;
begin
  ReleaseGraphics;
  if Engines <> nil then
    Engines.Remove(Self);
  inherited Destroy;
end;

class function TW11GdipEngine.Available: Boolean;
begin
  Result := GdipReady;
end;

procedure TW11GdipEngine.ReleaseGraphics;
begin
  if GdipState <> 1 then
  begin
    { GDI+ was shut down: its objects went with it }
    FFont := nil;
    FFormat := nil;
    FGraphics := nil;
    FGpBitmap := nil;
    Exit;
  end;
  if FFont <> nil then GdipDeleteFont(FFont);
  FFont := nil;
  if FFormat <> nil then GdipDeleteStringFormat(FFormat);
  FFormat := nil;
  if FGraphics <> nil then GdipDeleteGraphics(FGraphics);
  FGraphics := nil;
  if FGpBitmap <> nil then GdipDisposeImage(FGpBitmap);
  FGpBitmap := nil;
end;

procedure TW11GdipEngine.Release;
begin
  ReleaseGraphics;
  inherited Release;
end;

{ A GDI+ path of Path; nil when GDI+ cannot make one. }
function TW11GdipEngine.MakePath(Path: TW11Path): TGpPath;
var
  I: Integer;
  C: TW11PathCmd;
  Cur, P: TW11PointF;
  HasCur, Pending: Boolean;
begin
  Result := nil;
  if (FGraphics = nil) or (Path = nil) or (Path.Count = 0) then Exit;
  if GdipCreatePath(FillModeAlternate, Result) <> GpOk then
  begin
    Result := nil;
    Exit;
  end;
  HasCur := False;
  { Pending: MoveTo gave the start of a figure GDI+ has not begun yet }
  Pending := False;
  for I := 0 to Path.Count - 1 do
  begin
    C := Path[I];
    case C.Op of
      poMove:
        begin
          GdipStartPathFigure(Result);
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
          Pending := True;
        end;
      poLine:
        begin
          if HasCur then
            GdipAddPathLine(Result, Cur.X, Cur.Y, C.X, C.Y)
          else
            GdipAddPathLine(Result, C.X, C.Y, C.X, C.Y);
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
          Pending := False;
        end;
      poArc:
        begin
          if Pending then
          begin
            P := W11EllipsePoint(C.X, C.Y, C.RX, C.RY, C.StartAngle);
            GdipAddPathLine(Result, Cur.X, Cur.Y, P.X, P.Y);
          end;
          GdipAddPathArc(Result, C.X - C.RX, C.Y - C.RY, 2 * C.RX, 2 * C.RY, C.StartAngle, C.SweepAngle);
          Cur := W11EllipsePoint(C.X, C.Y, C.RX, C.RY, C.StartAngle + C.SweepAngle);
          HasCur := True;
          Pending := False;
        end;
      poBezier:
        begin
          if not HasCur then
          begin
            Cur.X := C.X1;
            Cur.Y := C.Y1;
          end;
          GdipAddPathBezier(Result, Cur.X, Cur.Y, C.X1, C.Y1, C.X2, C.Y2, C.X, C.Y);
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
          Pending := False;
        end;
      poClose:
        begin
          GdipClosePathFigure(Result);
          HasCur := False;
          Pending := False;
        end;
    end;
  end;
end;

procedure TW11GdipEngine.Clear(Color: TW11Color);
begin
  if FGraphics <> nil then
    GdipGraphicsClear(FGraphics, Color);
end;

procedure TW11GdipEngine.SetClips(const Clips: TW11Clips);
var
  I, K: Integer;
  P: TGpPath;
begin
  if FGraphics = nil then Exit;
  K := 0;
  while (K < Length(FClipIds)) and (K < Length(Clips)) and (FClipIds[K] = Clips[K].Id) do
    Inc(K);
  { GDI+ only intersects: a list that drops a clip is applied again from the start }
  if K < Length(FClipIds) then
  begin
    GdipResetClip(FGraphics);
    K := 0;
  end;
  for I := K to High(Clips) do
    if Clips[I].Path = nil then
      GdipSetClipRect(FGraphics, Clips[I].Rect.Left, Clips[I].Rect.Top, Clips[I].Rect.Right - Clips[I].Rect.Left,
        Clips[I].Rect.Bottom - Clips[I].Rect.Top, CombineModeIntersect)
    else
    begin
      P := MakePath(Clips[I].Path);
      if P <> nil then
      begin
        GdipSetClipPath(FGraphics, P, CombineModeIntersect);
        GdipDeletePath(P);
      end;
    end;
  SetLength(FClipIds, Length(Clips));
  for I := 0 to High(Clips) do
    FClipIds[I] := Clips[I].Id;
end;

procedure TW11GdipEngine.FillRect(const R: TRect; Color: TW11Color);
var
  B: TGpBrush;
begin
  if FGraphics = nil then Exit;
  if GdipCreateSolidFill(Color, B) <> GpOk then Exit;
  GdipFillRectangle(FGraphics, B, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
  GdipDeleteBrush(B);
end;

procedure TW11GdipEngine.FillPath(Path: TW11Path; Color: TW11Color);
var
  P: TGpPath;
  B: TGpBrush;
begin
  P := MakePath(Path);
  if P = nil then Exit;
  if GdipCreateSolidFill(Color, B) = GpOk then
  begin
    GdipFillPath(FGraphics, B, P);
    GdipDeleteBrush(B);
  end;
  GdipDeletePath(P);
end;

procedure TW11GdipEngine.StrokePath(Path: TW11Path; const Stroke: TW11Stroke);
var
  P: TGpPath;
  Pn: TGpPen;
  Pattern: array[0..1] of Single;
begin
  if Stroke.Width <= 0 then Exit;
  P := MakePath(Path);
  if P = nil then Exit;
  if GdipCreatePen1(Stroke.Color, Stroke.Width, UnitPixel, Pn) = GpOk then
  begin
    if Stroke.Cap = scRound then
    begin
      GdipSetPenStartCap(Pn, LineCapRound);
      GdipSetPenEndCap(Pn, LineCapRound);
    end;
    if Stroke.Dash > 0 then
    begin
      { GDI+ measures the pattern in pen widths }
      Pattern[0] := Stroke.Dash / Stroke.Width;
      Pattern[1] := Stroke.Gap / Stroke.Width;
      GdipSetPenDashArray(Pn, @Pattern[0], 2);
    end;
    GdipDrawPath(FGraphics, Pn, P);
    GdipDeletePen(Pn);
  end;
  GdipDeletePath(P);
end;

procedure TW11GdipEngine.FillPathBitmap(Path: TW11Path; Bitmap: TBitmap; Scale, DX, DY: Single);
var
  Img: TGpBitmap;
  Brush: TGpBrush;
  P: TGpPath;
begin
  if (FGraphics = nil) or (Bitmap = nil) or (Bitmap.Width = 0) or (Bitmap.Height = 0) then Exit;
  { a bottom-up DIB: its top row last in memory, a negative stride }
  if GdipCreateBitmapFromScan0(Bitmap.Width, Bitmap.Height, -Bitmap.Width * 4, PixelFormat32bppRGB,
    Bitmap.ScanLine[0], Img) <> GpOk then Exit;
  try
    if GdipCreateTexture(Img, WrapModeClamp, Brush) <> GpOk then Exit;
    try
      GdipScaleTextureTransform(Brush, Scale, Scale, MatrixOrderAppend);
      GdipTranslateTextureTransform(Brush, DX, DY, MatrixOrderAppend);
      P := MakePath(Path);
      if P <> nil then
      begin
        GdipFillPath(FGraphics, Brush, P);
        GdipDeletePath(P);
      end;
    finally
      GdipDeleteBrush(Brush);
    end;
  finally
    GdipDisposeImage(Img);
  end;
end;

{ a LOGFONT in the string type's characters - a UTF-16 string's where UNICODE is defined -, so that a face name is
  copied into it as it is }
type
{$IFDEF UNICODE}
  TW11LogFont = TLogFontW;
{$ELSE}
  TW11LogFont = TLogFontA;
{$ENDIF}

function CreateFontFromLogFont(DC: HDC; const LF: TW11LogFont; out Font: TGpFont): TGpStatus;
begin
{$IFDEF UNICODE}
  Result := GdipCreateFontFromLogfontW(DC, @LF, Font);
{$ELSE}
  Result := GdipCreateFontFromLogfontA(DC, @LF, Font);
{$ENDIF}
end;

function TW11GdipEngine.SelectFont(const Spec: TW11FontSpec): Boolean;
var
  LF: TW11LogFont;
  DC: HDC;
begin
  Result := False;
  if FGraphics = nil then Exit;
  if (FFont <> nil) and W11SameFontSpec(Spec, FFontSpec) then
  begin
    Result := True;
    Exit;
  end;
  if FFont <> nil then GdipDeleteFont(FFont);
  FFont := nil;
  FillChar(LF, SizeOf(LF), 0);
  LF.lfHeight := -Spec.Height;
  LF.lfWeight := Spec.Weight;
  LF.lfItalic := Ord(Spec.Italic);
  LF.lfCharSet := DEFAULT_CHARSET;
  LF.lfQuality := ANTIALIASED_QUALITY;
  if (Spec.Weight > FW_MEDIUM) and (Spec.Weight < FW_BOLD) and (SemiboldFace(Spec.Name) <> '') then
  begin
    { GDI+ knows regular and bold only: a semibold face is a family of its own }
    StrPLCopy(LF.lfFaceName, SemiboldFace(Spec.Name), LF_FACESIZE - 1);
    LF.lfWeight := FW_NORMAL;
  end
  else
    StrPLCopy(LF.lfFaceName, Spec.Name, LF_FACESIZE - 1);
  DC := GetDC(0);
  try
    if CreateFontFromLogFont(DC, LF, FFont) <> GpOk then
    begin
      { not a TrueType face (MS Sans Serif ...): the Windows 11 text font }
      StrPLCopy(LF.lfFaceName, 'Segoe UI', LF_FACESIZE - 1);
      if CreateFontFromLogFont(DC, LF, FFont) <> GpOk then
        FFont := nil;
    end;
  finally
    ReleaseDC(0, DC);
  end;
  FFontSpec := Spec;
  Result := FFont <> nil;
end;

procedure TW11GdipEngine.PrepareFormat(HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
const
  H: array[TW11HAlign] of Integer = (StringAlignmentNear, StringAlignmentCenter, StringAlignmentFar);
  V: array[TW11VAlign] of Integer = (StringAlignmentNear, StringAlignmentCenter, StringAlignmentFar);
var
  F: Integer;
begin
  GdipSetStringFormatAlign(FFormat, H[HAlign]);
  GdipSetStringFormatLineAlign(FFormat, V[VAlign]);
  if wtEllipsis in Flags then
    GdipSetStringFormatTrimming(FFormat, StringTrimmingEllipsisCharacter)
  else
    GdipSetStringFormatTrimming(FFormat, StringTrimmingNone);
  F := StringFormatFlagsMeasureTrailingSpaces;
  if not (wtWrap in Flags) then
    F := F or StringFormatFlagsNoWrap;
  GdipSetStringFormatFlags(FFormat, F);
end;

{ R as a layout rectangle }
function LayoutOf(const R: TRect): TGpRectF;
begin
  Result.X := R.Left;
  Result.Y := R.Top;
  Result.Width := R.Right - R.Left;
  Result.Height := R.Bottom - R.Top;
end;

procedure TW11GdipEngine.Text(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  Color: TW11Color; HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
var
  B: TGpBrush;
begin
  if (S = '') or (FFormat = nil) or not SelectFont(Font) then Exit;
  PrepareFormat(HAlign, VAlign, Flags);
  if GdipCreateSolidFill(Color, B) <> GpOk then Exit;
  GdipDrawString(FGraphics, PWideChar(S), Length(S), FFont, LayoutOf(R), FFormat, B);
  GdipDeleteBrush(B);
end;

{ the top of the box GDI+ measures S in, laid out as Text draws it, and the font family's ascent }
function TW11GdipEngine.TextBaseline(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags): Integer;
var
  Box: TGpRectF;
  Family: TGpFontFamily;
  Style: Integer;
  Ascent, Em: Word;
  Size: Single;
begin
  Result := W11NoTextLine;
  if (S = '') or (FFormat = nil) or not SelectFont(Font) then Exit;
  PrepareFormat(HAlign, VAlign, Flags);
  FillChar(Box, SizeOf(Box), 0);
  if (GdipMeasureString(FGraphics, PWideChar(S), Length(S), FFont, LayoutOf(R), FFormat, Box, nil, nil) <> GpOk) or
    (GdipGetFamily(FFont, Family) <> GpOk) then Exit;
  try
    if (GdipGetFontStyle(FFont, Style) = GpOk) and (GdipGetFontSize(FFont, Size) = GpOk) and
      (GdipGetCellAscent(Family, Style, Ascent) = GpOk) and (GdipGetEmHeight(Family, Style, Em) = GpOk) and
      (Em > 0) then
      Result := Trunc(Box.Y + Size * Ascent / Em + 0.5);
  finally
    GdipDeleteFontFamily(Family);
  end;
end;

function TW11GdipEngine.TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize;
var
  Layout, Box: TGpRectF;
  Flags: TW11TextFlags;
begin
  Result.cx := 0;
  Result.cy := Font.Height;
  if (FFormat = nil) or not SelectFont(Font) then Exit;
  if MaxWidth > 0 then Flags := [wtWrap] else Flags := [];
  PrepareFormat(whLeft, wvTop, Flags);
  Layout.X := 0;
  Layout.Y := 0;
  Layout.Width := MaxWidth;
  Layout.Height := 0;
  FillChar(Box, SizeOf(Box), 0);
  if S = '' then
    GdipMeasureString(FGraphics, 'X', 1, FFont, Layout, FFormat, Box, nil, nil)
  else
    GdipMeasureString(FGraphics, PWideChar(S), Length(S), FFont, Layout, FFormat, Box, nil, nil);
  if S <> '' then
    Result.cx := Trunc(Box.Width + 0.999);
  Result.cy := Trunc(Box.Height + 0.999);
end;

procedure ReleaseEngines;
var
  I: Integer;
begin
  if Engines = nil then Exit;
  for I := 0 to Engines.Count - 1 do
    TW11GdipEngine(Engines[I]).ReleaseGraphics;
end;

initialization

finalization
  { painters still alive (the text measurer, forms freed after the units' finalization) let go of
    their GDI+ objects first, and draw nothing afterwards }
  ReleaseEngines;
  if GdipState = 1 then
    GdiplusShutdown(GdipToken);
  if GdipLib <> 0 then
    FreeLibrary(GdipLib);
  GdipLib := 0;
  GdipState := -1;
  FreeAndNil(Engines);
  EnginesDone := True;
  FreeAndNil(SemiboldFaces);
end.
