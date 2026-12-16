{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit W11D2D;

{ The painters' Direct2D engine (TW11D2DEngine), and the part of Direct2D
  (d2d1.dll) and DirectWrite (dwrite.dll) it draws with: a DC render target
  over the painter's bitmap, solid and bitmap brushes, path geometries, layers,
  stroke styles, and DirectWrite's text formats and layouts. Both DLLs are
  loaded on first use (D2DReady), never from a unit's initialization; Windows 7,
  and Vista with its Platform Update, have them.

  The engine is the painters' default (W11RenderEngine reAuto). Text is
  DirectWrite's, laid out as Windows 11's own controls lay it out: every weight
  of a family (semibold too), the optical sizes of Segoe UI Variable, colour
  emoji on Windows 8.1 and later, grayscale antialiased - the bitmap has an
  alpha channel. Clips to rounded rectangles are antialiased.

  The interfaces declare every method of the Windows SDK's headers in their
  order (the vtable): the methods the engine does not call keep their slot
  under a name beginning with an underscore and take no parameters - never call
  them. A D2D1_POINT_2F passed by value is two Singles (X, Y): the same bytes
  on the stack. }

interface

uses Windows, Graphics, W11Paint;

const
  D2D1_FACTORY_TYPE_MULTI_THREADED = 1;
  D2D1_RENDER_TARGET_TYPE_DEFAULT = 0;
  D2D1_RENDER_TARGET_TYPE_SOFTWARE = 1;
  D2D1_RENDER_TARGET_USAGE_NONE = 0;
  D2D1_FEATURE_LEVEL_DEFAULT = 0;
  DXGI_FORMAT_B8G8R8A8_UNORM = 87;
  D2D1_ALPHA_MODE_PREMULTIPLIED = 1;
  D2D1_ALPHA_MODE_IGNORE = 3;
  D2D1_ANTIALIAS_MODE_PER_PRIMITIVE = 0;
  D2D1_ANTIALIAS_MODE_ALIASED = 1;
  D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE = 2;
  D2D1_FIGURE_BEGIN_FILLED = 0;
  D2D1_FIGURE_END_OPEN = 0;
  D2D1_FIGURE_END_CLOSED = 1;
  D2D1_FILL_MODE_ALTERNATE = 0;
  D2D1_SWEEP_DIRECTION_COUNTER_CLOCKWISE = 0;
  D2D1_SWEEP_DIRECTION_CLOCKWISE = 1;
  D2D1_ARC_SIZE_SMALL = 0;
  D2D1_ARC_SIZE_LARGE = 1;
  D2D1_CAP_STYLE_FLAT = 0;
  D2D1_CAP_STYLE_ROUND = 2;
  D2D1_LINE_JOIN_MITER = 0;
  D2D1_DASH_STYLE_SOLID = 0;
  D2D1_DASH_STYLE_CUSTOM = 5;
  D2D1_EXTEND_MODE_CLAMP = 0;
  D2D1_BITMAP_INTERPOLATION_MODE_LINEAR = 1;
  D2D1_LAYER_OPTIONS_NONE = 0;
  D2D1_DRAW_TEXT_OPTIONS_CLIP = 2;
  D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT = 4;
  D2DERR_RECREATE_TARGET = HRESULT($8899000C);

  DWRITE_FACTORY_TYPE_SHARED = 0;
  DWRITE_FONT_STYLE_NORMAL = 0;
  DWRITE_FONT_STYLE_ITALIC = 2;
  DWRITE_FONT_STRETCH_NORMAL = 5;
  DWRITE_TEXT_ALIGNMENT_LEADING = 0;
  DWRITE_TEXT_ALIGNMENT_TRAILING = 1;
  DWRITE_TEXT_ALIGNMENT_CENTER = 2;
  DWRITE_PARAGRAPH_ALIGNMENT_NEAR = 0;
  DWRITE_PARAGRAPH_ALIGNMENT_FAR = 1;
  DWRITE_PARAGRAPH_ALIGNMENT_CENTER = 2;
  DWRITE_WORD_WRAPPING_WRAP = 0;
  DWRITE_WORD_WRAPPING_NO_WRAP = 1;
  DWRITE_TRIMMING_GRANULARITY_NONE = 0;
  DWRITE_TRIMMING_GRANULARITY_CHARACTER = 1;
  DWRITE_LINE_SPACING_METHOD_UNIFORM = 1;

  IID_ID2D1Factory: TGUID = '{06152247-6F50-465A-9245-118BFD3B6007}';
  IID_IDWriteFactory: TGUID = '{B859EE5A-D838-4B5B-A2E8-1ADC7D93DB48}';
  { DirectWrite of Windows 8.1 and later: colour fonts (emoji) }
  IID_IDWriteFactory2: TGUID = '{0439FC60-CA44-4994-8DEE-3A9AF7B732EC}';

type
  TD2D1ColorF = packed record
    R, G, B, A: Single;
  end;

  TD2D1RectF = packed record
    Left, Top, Right, Bottom: Single;
  end;

  { D2D1_POINT_2F and D2D1_SIZE_U, which the methods take by value: a record of 8 bytes, which Win32 passes on the stack
    and Win64 in one register, as C does - not two numbers, which Win64 would pass in two }
  TD2D1Point2F = packed record
    X, Y: Single;
  end;

  TD2D1SizeU = packed record
    Width, Height: Cardinal;
  end;

  { D2D1_BEZIER_SEGMENT: a cubic Bezier curve's two control points and its end }
  TD2D1BezierSegment = packed record
    Point1, Point2, Point3: TD2D1Point2F;
  end;

  TD2D1Matrix3x2F = packed record
    M11, M12, M21, M22, M31, M32: Single;
  end;

  TD2D1PixelFormat = packed record
    Format: Cardinal;
    AlphaMode: Cardinal;
  end;

  TD2D1RenderTargetProperties = packed record
    TargetType: Cardinal;
    PixelFormat: TD2D1PixelFormat;
    DpiX, DpiY: Single;
    Usage: Cardinal;
    MinLevel: Cardinal;
  end;

  TD2D1BitmapProperties = packed record
    PixelFormat: TD2D1PixelFormat;
    DpiX, DpiY: Single;
  end;

  TD2D1BitmapBrushProperties = packed record
    ExtendModeX, ExtendModeY: Cardinal;
    InterpolationMode: Cardinal;
  end;

  TD2D1StrokeStyleProperties = packed record
    StartCap, EndCap, DashCap: Cardinal;
    LineJoin: Cardinal;
    MiterLimit: Single;
    DashStyle: Cardinal;
    DashOffset: Single;
  end;

  { GeometricMask is an ID2D1Geometry, OpacityBrush an ID2D1Brush: plain
    pointers, so that the record carries no reference counts }
  TD2D1LayerParameters = packed record
    ContentBounds: TD2D1RectF;
    GeometricMask: Pointer;
    MaskAntialiasMode: Cardinal;
    MaskTransform: TD2D1Matrix3x2F;
    Opacity: Single;
    OpacityBrush: Pointer;
    LayerOptions: Cardinal;
  end;

  TD2D1ArcSegment = packed record
    X, Y: Single;             { the end point }
    Width, Height: Single;    { the radii }
    RotationAngle: Single;
    SweepDirection: Cardinal;
    ArcSize: Cardinal;
  end;

  TDWriteTrimming = packed record
    Granularity: Cardinal;
    Delimiter: Cardinal;
    DelimiterCount: Cardinal;
  end;

  TDWriteFontMetrics = packed record
    DesignUnitsPerEm: Word;
    Ascent, Descent: Word;
    LineGap: SmallInt;
    CapHeight, XHeight: Word;
    UnderlinePosition: SmallInt;
    UnderlineThickness: Word;
    StrikethroughPosition: SmallInt;
    StrikethroughThickness: Word;
  end;

  TDWriteTextMetrics = packed record
    Left, Top: Single;
    Width, WidthIncludingTrailingWhitespace: Single;
    Height: Single;
    LayoutWidth, LayoutHeight: Single;
    MaxBidiReorderingDepth: Cardinal;
    LineCount: Cardinal;
  end;

  TDWriteLineMetrics = packed record
    Length, TrailingWhitespaceLength, NewlineLength: Cardinal;
    Height, Baseline: Single;
    IsTrimmed: BOOL;
  end;

  ID2D1Factory = interface;
  ID2D1GeometrySink = interface;

  ID2D1Resource = interface(IUnknown)
    ['{2CD90691-12E2-11DC-9FED-001143A055F9}']
    procedure GetFactory(out Factory: ID2D1Factory); stdcall;
  end;

  ID2D1Geometry = interface(ID2D1Resource)
    ['{2CD906A1-12E2-11DC-9FED-001143A055F9}']
    procedure _GetBounds; stdcall;
    procedure _GetWidenedBounds; stdcall;
    procedure _StrokeContainsPoint; stdcall;
    procedure _FillContainsPoint; stdcall;
    procedure _CompareWithGeometry; stdcall;
    procedure _Simplify; stdcall;
    procedure _Tessellate; stdcall;
    procedure _CombineWithGeometry; stdcall;
    procedure _Outline; stdcall;
    procedure _ComputeArea; stdcall;
    procedure _ComputeLength; stdcall;
    procedure _ComputePointAtLength; stdcall;
    procedure _Widen; stdcall;
  end;

  ID2D1PathGeometry = interface(ID2D1Geometry)
    ['{2CD906A5-12E2-11DC-9FED-001143A055F9}']
    function Open(out Sink: ID2D1GeometrySink): HResult; stdcall;
    procedure _Stream; stdcall;
    procedure _GetSegmentCount; stdcall;
    procedure _GetFigureCount; stdcall;
  end;

  ID2D1SimplifiedGeometrySink = interface(IUnknown)
    ['{2CD9069E-12E2-11DC-9FED-001143A055F9}']
    procedure SetFillMode(FillMode: Cardinal); stdcall;
    procedure _SetSegmentFlags; stdcall;
    procedure BeginFigure(StartPoint: TD2D1Point2F; FigureBegin: Cardinal); stdcall;
    procedure _AddLines; stdcall;
    procedure _AddBeziers; stdcall;
    procedure EndFigure(FigureEnd: Cardinal); stdcall;
    function Close: HResult; stdcall;
  end;

  ID2D1GeometrySink = interface(ID2D1SimplifiedGeometrySink)
    ['{2CD9069F-12E2-11DC-9FED-001143A055F9}']
    procedure AddLine(Point: TD2D1Point2F); stdcall;
    procedure AddBezier(const Bezier: TD2D1BezierSegment); stdcall;
    procedure _AddQuadraticBezier; stdcall;
    procedure _AddQuadraticBeziers; stdcall;
    procedure AddArc(const Arc: TD2D1ArcSegment); stdcall;
  end;

  ID2D1StrokeStyle = interface(ID2D1Resource)
    ['{2CD9069D-12E2-11DC-9FED-001143A055F9}']
    procedure _GetStartCap; stdcall;
    procedure _GetEndCap; stdcall;
    procedure _GetDashCap; stdcall;
    procedure _GetMiterLimit; stdcall;
    procedure _GetLineJoin; stdcall;
    procedure _GetDashOffset; stdcall;
    procedure _GetDashStyle; stdcall;
    procedure _GetDashesCount; stdcall;
    procedure _GetDashes; stdcall;
  end;

  ID2D1Brush = interface(ID2D1Resource)
    ['{2CD906A8-12E2-11DC-9FED-001143A055F9}']
    procedure SetOpacity(Opacity: Single); stdcall;
    procedure SetTransform(const Transform: TD2D1Matrix3x2F); stdcall;
    procedure _GetOpacity; stdcall;
    procedure _GetTransform; stdcall;
  end;

  ID2D1SolidColorBrush = interface(ID2D1Brush)
    ['{2CD906A9-12E2-11DC-9FED-001143A055F9}']
    procedure SetColor(const Color: TD2D1ColorF); stdcall;
    procedure _GetColor; stdcall;
  end;

  ID2D1Image = interface(ID2D1Resource)
    ['{65019F75-8DA2-497C-B32C-DFA34E48EDE6}']
  end;

  ID2D1Bitmap = interface(ID2D1Image)
    ['{A2296057-EA42-4099-983B-539FB6505426}']
    procedure _GetSize; stdcall;
    procedure _GetPixelSize; stdcall;
    procedure _GetPixelFormat; stdcall;
    procedure _GetDpi; stdcall;
    procedure _CopyFromBitmap; stdcall;
    procedure _CopyFromRenderTarget; stdcall;
    procedure _CopyFromMemory; stdcall;
  end;

  ID2D1BitmapBrush = interface(ID2D1Brush)
    ['{2CD906AA-12E2-11DC-9FED-001143A055F9}']
    procedure _SetExtendModeX; stdcall;
    procedure _SetExtendModeY; stdcall;
    procedure _SetInterpolationMode; stdcall;
    procedure _SetBitmap; stdcall;
    procedure _GetExtendModeX; stdcall;
    procedure _GetExtendModeY; stdcall;
    procedure _GetInterpolationMode; stdcall;
    procedure _GetBitmap; stdcall;
  end;

  ID2D1Layer = interface(ID2D1Resource)
    ['{2CD9069B-12E2-11DC-9FED-001143A055F9}']
    procedure _GetSize; stdcall;
  end;

  IDWriteTextFormat = interface;
  IDWriteTextLayout = interface;
  IDWriteFontFamily = interface;
  IDWriteFont = interface;

  ID2D1RenderTarget = interface(ID2D1Resource)
    ['{2CD90694-12E2-11DC-9FED-001143A055F9}']
    function CreateBitmap(Size: TD2D1SizeU; SrcData: Pointer; Pitch: Cardinal;
      const Properties: TD2D1BitmapProperties; out Bitmap: ID2D1Bitmap): HResult; stdcall;
    procedure _CreateBitmapFromWicBitmap; stdcall;
    procedure _CreateSharedBitmap; stdcall;
    function CreateBitmapBrush(const Bitmap: ID2D1Bitmap; const BitmapBrushProperties: TD2D1BitmapBrushProperties;
      BrushProperties: Pointer; out Brush: ID2D1BitmapBrush): HResult; stdcall;
    function CreateSolidColorBrush(const Color: TD2D1ColorF; BrushProperties: Pointer;
      out Brush: ID2D1SolidColorBrush): HResult; stdcall;
    procedure _CreateGradientStopCollection; stdcall;
    procedure _CreateLinearGradientBrush; stdcall;
    procedure _CreateRadialGradientBrush; stdcall;
    procedure _CreateCompatibleRenderTarget; stdcall;
    { Size: a PD2D1SizeF, nil for a layer that grows with what it holds }
    function CreateLayer(Size: Pointer; out Layer: ID2D1Layer): HResult; stdcall;
    procedure _CreateMesh; stdcall;
    procedure DrawLine(Point0, Point1: TD2D1Point2F; const Brush: ID2D1Brush; StrokeWidth: Single;
      const StrokeStyle: ID2D1StrokeStyle); stdcall;
    procedure _DrawRectangle; stdcall;
    procedure FillRectangle(const Rect: TD2D1RectF; const Brush: ID2D1Brush); stdcall;
    procedure _DrawRoundedRectangle; stdcall;
    procedure _FillRoundedRectangle; stdcall;
    procedure _DrawEllipse; stdcall;
    procedure _FillEllipse; stdcall;
    procedure DrawGeometry(const Geometry: ID2D1Geometry; const Brush: ID2D1Brush; StrokeWidth: Single;
      const StrokeStyle: ID2D1StrokeStyle); stdcall;
    procedure FillGeometry(const Geometry: ID2D1Geometry; const Brush: ID2D1Brush;
      const OpacityBrush: ID2D1Brush); stdcall;
    procedure _FillMesh; stdcall;
    procedure _FillOpacityMask; stdcall;
    procedure _DrawBitmap; stdcall;
    procedure _DrawText; stdcall;
    procedure DrawTextLayout(Origin: TD2D1Point2F; const Layout: IDWriteTextLayout; const Brush: ID2D1Brush;
      Options: Cardinal); stdcall;
    procedure _DrawGlyphRun; stdcall;
    procedure SetTransform(const Transform: TD2D1Matrix3x2F); stdcall;
    procedure _GetTransform; stdcall;
    procedure SetAntialiasMode(Mode: Cardinal); stdcall;
    procedure _GetAntialiasMode; stdcall;
    procedure SetTextAntialiasMode(Mode: Cardinal); stdcall;
    procedure _GetTextAntialiasMode; stdcall;
    procedure _SetTextRenderingParams; stdcall;
    procedure _GetTextRenderingParams; stdcall;
    procedure _SetTags; stdcall;
    procedure _GetTags; stdcall;
    procedure PushLayer(const Parameters: TD2D1LayerParameters; const Layer: ID2D1Layer); stdcall;
    procedure PopLayer; stdcall;
    procedure _Flush; stdcall;
    procedure _SaveDrawingState; stdcall;
    procedure _RestoreDrawingState; stdcall;
    procedure PushAxisAlignedClip(const ClipRect: TD2D1RectF; Mode: Cardinal); stdcall;
    procedure PopAxisAlignedClip; stdcall;
    procedure Clear(const Color: TD2D1ColorF); stdcall;
    procedure BeginDraw; stdcall;
    function EndDraw(Tag1, Tag2: Pointer): HResult; stdcall;
    procedure _GetPixelFormat; stdcall;
    procedure SetDpi(DpiX, DpiY: Single); stdcall;
    procedure _GetDpi; stdcall;
    procedure _GetSize; stdcall;
    procedure _GetPixelSize; stdcall;
    procedure _GetMaximumBitmapSize; stdcall;
    procedure _IsSupported; stdcall;
  end;

  ID2D1DCRenderTarget = interface(ID2D1RenderTarget)
    ['{1C51BC64-DE61-46FD-9899-63A5D8F03950}']
    function BindDC(DC: HDC; const SubRect: TRect): HResult; stdcall;
  end;

  ID2D1Factory = interface(IUnknown)
    ['{06152247-6F50-465A-9245-118BFD3B6007}']
    procedure _ReloadSystemMetrics; stdcall;
    procedure _GetDesktopDpi; stdcall;
    procedure _CreateRectangleGeometry; stdcall;
    procedure _CreateRoundedRectangleGeometry; stdcall;
    procedure _CreateEllipseGeometry; stdcall;
    procedure _CreateGeometryGroup; stdcall;
    procedure _CreateTransformedGeometry; stdcall;
    function CreatePathGeometry(out Geometry: ID2D1PathGeometry): HResult; stdcall;
    function CreateStrokeStyle(const Properties: TD2D1StrokeStyleProperties; Dashes: PSingle;
      DashesCount: Cardinal; out StrokeStyle: ID2D1StrokeStyle): HResult; stdcall;
    procedure _CreateDrawingStateBlock; stdcall;
    procedure _CreateWicBitmapRenderTarget; stdcall;
    procedure _CreateHwndRenderTarget; stdcall;
    procedure _CreateDxgiSurfaceRenderTarget; stdcall;
    function CreateDCRenderTarget(const Properties: TD2D1RenderTargetProperties;
      out Target: ID2D1DCRenderTarget): HResult; stdcall;
  end;

  { the ellipsis sign of a trimming: only passed on }
  IDWriteInlineObject = IUnknown;

  IDWriteFontCollection = interface(IUnknown)
    ['{A84CEE02-3EEA-4EEE-A827-87C1A02A0FCC}']
    function GetFontFamilyCount: Cardinal; stdcall;
    function GetFontFamily(Index: Cardinal; out Family: IDWriteFontFamily): HResult; stdcall;
    function FindFamilyName(FamilyName: PWideChar; out Index: Cardinal; out Exists: BOOL): HResult; stdcall;
    procedure _GetFontFromFontFace; stdcall;
  end;

  IDWriteFontList = interface(IUnknown)
    ['{1A0D8438-1D97-4EC1-AEF9-A2FB86ED6ACB}']
    procedure _GetFontCollection; stdcall;
    function GetFontCount: Cardinal; stdcall;
    procedure _GetFont; stdcall;
  end;

  IDWriteFontFamily = interface(IDWriteFontList)
    ['{DA20D8EF-812A-4C43-9802-62EC4ABD7ADD}']
    procedure _GetFamilyNames; stdcall;
    function GetFirstMatchingFont(Weight, Stretch, Style: Cardinal; out Font: IDWriteFont): HResult; stdcall;
    procedure _GetMatchingFonts; stdcall;
  end;

  IDWriteFont = interface(IUnknown)
    ['{ACD16696-8C14-4F5D-877E-FE3FC1D32737}']
    procedure _GetFontFamily; stdcall;
    procedure _GetWeight; stdcall;
    procedure _GetStretch; stdcall;
    procedure _GetStyle; stdcall;
    function IsSymbolFont: BOOL; stdcall;
    procedure _GetFaceNames; stdcall;
    procedure _GetInformationalStrings; stdcall;
    procedure _GetSimulations; stdcall;
    procedure GetMetrics(out Metrics: TDWriteFontMetrics); stdcall;
    procedure _HasCharacter; stdcall;
    procedure _CreateFontFace; stdcall;
  end;

  IDWriteTextFormat = interface(IUnknown)
    ['{9C906818-31D7-4FD3-A151-7C5E225DB55A}']
    function SetTextAlignment(Alignment: Cardinal): HResult; stdcall;
    function SetParagraphAlignment(Alignment: Cardinal): HResult; stdcall;
    function SetWordWrapping(Wrapping: Cardinal): HResult; stdcall;
    procedure _SetReadingDirection; stdcall;
    procedure _SetFlowDirection; stdcall;
    procedure _SetIncrementalTabStop; stdcall;
    function SetTrimming(const Trimming: TDWriteTrimming; const Sign: IDWriteInlineObject): HResult; stdcall;
    function SetLineSpacing(Method: Cardinal; LineSpacing, Baseline: Single): HResult; stdcall;
    procedure _GetTextAlignment; stdcall;
    procedure _GetParagraphAlignment; stdcall;
    procedure _GetWordWrapping; stdcall;
    procedure _GetReadingDirection; stdcall;
    procedure _GetFlowDirection; stdcall;
    procedure _GetIncrementalTabStop; stdcall;
    procedure _GetTrimming; stdcall;
    procedure _GetLineSpacing; stdcall;
    procedure _GetFontCollection; stdcall;
    procedure _GetFontFamilyNameLength; stdcall;
    procedure _GetFontFamilyName; stdcall;
    procedure _GetFontWeight; stdcall;
    procedure _GetFontStyle; stdcall;
    procedure _GetFontStretch; stdcall;
    procedure _GetFontSize; stdcall;
    procedure _GetLocaleNameLength; stdcall;
    procedure _GetLocaleName; stdcall;
  end;

  IDWriteTextLayout = interface(IDWriteTextFormat)
    ['{53737037-6D14-410B-9BFE-0B182BB70961}']
    function SetMaxWidth(MaxWidth: Single): HResult; stdcall;
    function SetMaxHeight(MaxHeight: Single): HResult; stdcall;
    procedure _SetFontCollection; stdcall;
    procedure _SetFontFamilyName; stdcall;
    procedure _SetFontWeight; stdcall;
    procedure _SetFontStyle; stdcall;
    procedure _SetFontStretch; stdcall;
    procedure _SetFontSize; stdcall;
    procedure _SetUnderline; stdcall;
    procedure _SetStrikethrough; stdcall;
    procedure _SetDrawingEffect; stdcall;
    procedure _SetInlineObject; stdcall;
    procedure _SetTypography; stdcall;
    procedure _SetLocaleName; stdcall;
    procedure _GetMaxWidth; stdcall;
    procedure _GetMaxHeight; stdcall;
    procedure _GetFontCollectionAt; stdcall;
    procedure _GetFontFamilyNameLengthAt; stdcall;
    procedure _GetFontFamilyNameAt; stdcall;
    procedure _GetFontWeightAt; stdcall;
    procedure _GetFontStyleAt; stdcall;
    procedure _GetFontStretchAt; stdcall;
    procedure _GetFontSizeAt; stdcall;
    procedure _GetUnderline; stdcall;
    procedure _GetStrikethrough; stdcall;
    procedure _GetDrawingEffect; stdcall;
    procedure _GetInlineObject; stdcall;
    procedure _GetTypography; stdcall;
    procedure _GetLocaleNameLengthAt; stdcall;
    procedure _GetLocaleNameAt; stdcall;
    procedure _Draw; stdcall;
    function GetLineMetrics(LineMetrics: Pointer; MaxLineCount: Cardinal; out ActualLineCount: Cardinal): HResult;
      stdcall;
    function GetMetrics(out Metrics: TDWriteTextMetrics): HResult; stdcall;
  end;

  IDWriteFactory = interface(IUnknown)
    ['{B859EE5A-D838-4B5B-A2E8-1ADC7D93DB48}']
    function GetSystemFontCollection(out Collection: IDWriteFontCollection; CheckForUpdates: BOOL): HResult; stdcall;
    procedure _CreateCustomFontCollection; stdcall;
    procedure _RegisterFontCollectionLoader; stdcall;
    procedure _UnregisterFontCollectionLoader; stdcall;
    procedure _CreateFontFileReference; stdcall;
    procedure _CreateCustomFontFileReference; stdcall;
    procedure _CreateFontFace; stdcall;
    procedure _CreateRenderingParams; stdcall;
    procedure _CreateMonitorRenderingParams; stdcall;
    procedure _CreateCustomRenderingParams; stdcall;
    procedure _RegisterFontFileLoader; stdcall;
    procedure _UnregisterFontFileLoader; stdcall;
    function CreateTextFormat(FamilyName: PWideChar; const Collection: IDWriteFontCollection; Weight, Style,
      Stretch: Cardinal; Size: Single; LocaleName: PWideChar; out Format: IDWriteTextFormat): HResult; stdcall;
    procedure _CreateTypography; stdcall;
    procedure _GetGdiInterop; stdcall;
    function CreateTextLayout(Text: PWideChar; Length: Cardinal; const Format: IDWriteTextFormat; MaxWidth,
      MaxHeight: Single; out Layout: IDWriteTextLayout): HResult; stdcall;
    procedure _CreateGdiCompatibleTextLayout; stdcall;
    function CreateEllipsisTrimmingSign(const Format: IDWriteTextFormat;
      out Sign: IDWriteInlineObject): HResult; stdcall;
    procedure _CreateTextAnalyzer; stdcall;
    procedure _CreateNumberSubstitution; stdcall;
    procedure _CreateGlyphRunAnalysis; stdcall;
  end;

  { A clip the engine pushed onto the render target: a layer with Geometry as its mask, or an
    axis-aligned clip. }
  TW11D2DClip = record
    Id: Cardinal;
    Layer: Boolean;
    Geometry: ID2D1Geometry;
  end;

  { The Direct2D engine. One DC render target serves every painter: it is bound to the painter that
    draws, and the painter that drew before is flushed first - its clips popped, its drawing ended
    -, to bind again and push its clips again when it draws next. Pixel centres lie at half
    coordinates, as with GDI+: a rectangle of whole coordinates covers whole pixels. }
  TW11D2DEngine = class(TW11PaintEngine)
  private
    FDrawing: Boolean;
    FDead: Boolean;
    FWanted: TW11Clips;
    FPushed: array of TW11D2DClip;
    function BeginDrawing: Boolean;
    procedure EndDrawing;
    procedure SyncClips;
    procedure PopClips(Keep: Integer);
  public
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
    procedure Flush; override;
    procedure Release; override;
  end;

{ True when d2d1.dll and dwrite.dll are loaded and both factories made. }function D2DReady: Boolean;
function D2DFactory: ID2D1Factory;
function DWriteFactory: IDWriteFactory;
{ True when DirectWrite draws colour fonts (Windows 8.1 and later). }
function DWriteColorFonts: Boolean;

{ The x87 control word with every floating-point exception masked, and the
  previous one (64-bit code: SSE's MXCSR, which it computes with): Direct2D and
  DirectWrite compute with NaN and infinities that Delphi's default control word
  would raise as exceptions. Every call into them lies between FpuMask and
  FpuRestore. }
function FpuMask: Word;
procedure FpuRestore(Saved: Word);

implementation

uses Classes, SysUtils;

var
  D2DLib: HMODULE = 0;
  DWriteLib: HMODULE = 0;
  D2DState: Integer = 0;   { 0 not tried, 1 ready, -1 failed }
  Factory: ID2D1Factory;
  WriteFactory: IDWriteFactory;
  ColorFonts: Boolean;

function D2DPoint(X, Y: Single): TD2D1Point2F;
begin
  Result.X := X;
  Result.Y := Y;
end;

function D2DSize(Width, Height: Cardinal): TD2D1SizeU;
begin
  Result.Width := Width;
  Result.Height := Height;
end;

{$IFDEF CPUX64}
const
  MxcsrMasks = $1F80;     { the six exceptions' masks }
  MxcsrFlags = $003F;     { the exceptions flagged }

function FpuMask: Word;
begin
  Result := Word(GetMXCSR);
  SetMXCSR((Result or MxcsrMasks) and not MxcsrFlags);
end;
{$ELSE}
function FpuMask: Word;
var
  CW, Masked: Word;
begin
  asm
    FNSTCW CW
  end;
  Masked := CW or $003F;
  asm
    FNCLEX
    FLDCW Masked
  end;
  Result := CW;
end;
{$ENDIF}

procedure FpuRestore(Saved: Word);
begin
  { the exceptions flagged while they were masked would be raised by the next
    floating-point instruction once they are not }
{$IFDEF CPUX64}
  SetMXCSR(Saved and not MxcsrFlags);
{$ELSE}
  asm
    FNCLEX
    FLDCW Saved
  end;
{$ENDIF}
end;

function D2DReady: Boolean;
type
  TD2D1CreateFactory = function(FactoryType: Cardinal; const IID: TGUID; Options: Pointer;
    out Factory): HResult; stdcall;
  TDWriteCreateFactory = function(FactoryType: Cardinal; const IID: TGUID; out Factory): HResult; stdcall;
var
  CreateD2D: TD2D1CreateFactory;
  CreateDWrite: TDWriteCreateFactory;
  Probe: IUnknown;
  CW: Word;
begin
  if D2DState = 0 then
  begin
    D2DState := -1;
    D2DLib := LoadLibrary('d2d1.dll');
    DWriteLib := LoadLibrary('dwrite.dll');
    if (D2DLib <> 0) and (DWriteLib <> 0) then
    begin
      CreateD2D := GetProcAddress(D2DLib, 'D2D1CreateFactory');
      CreateDWrite := GetProcAddress(DWriteLib, 'DWriteCreateFactory');
      if Assigned(CreateD2D) and Assigned(CreateDWrite) then
      begin
        CW := FpuMask;
        try
          if Succeeded(CreateD2D(D2D1_FACTORY_TYPE_MULTI_THREADED, IID_ID2D1Factory, nil, Factory)) and
            Succeeded(CreateDWrite(DWRITE_FACTORY_TYPE_SHARED, IID_IDWriteFactory, WriteFactory)) then
          begin
            ColorFonts := Succeeded(WriteFactory.QueryInterface(IID_IDWriteFactory2, Probe));
            Probe := nil;
            D2DState := 1;
          end
          else
          begin
            Factory := nil;
            WriteFactory := nil;
          end;
        finally
          FpuRestore(CW);
        end;
      end;
    end;
  end;
  Result := D2DState = 1;
end;

function D2DFactory: ID2D1Factory;
begin
  Result := Factory;
end;

function DWriteFactory: IDWriteFactory;
begin
  Result := WriteFactory;
end;

function DWriteColorFonts: Boolean;
begin
  Result := ColorFonts;
end;

{ ---- the engine's shared objects ---- }

const
  { the render target draws on the CPU: the painter's bitmap is in memory, and a GPU target would
    copy every painter's pixels up and back for a few shapes }
  TargetType = D2D1_RENDER_TARGET_TYPE_SOFTWARE;
  MaxFloat = 3.4e38;
  FontCacheSize = 48;

type
  TFontEntry = record
    Spec: TW11FontSpec;
    Format: IDWriteTextFormat;
    Sign: IDWriteInlineObject;
    CapHeight: Single;
  end;

var
  Target: ID2D1DCRenderTarget;
  Brush: ID2D1SolidColorBrush;
  Owner: TW11D2DEngine;
  Layers: array of ID2D1Layer;
  RoundStyle: ID2D1StrokeStyle;
  DashStyle: ID2D1StrokeStyle;
  DashKey: array[0..2] of Single;
  Fonts: array of TFontEntry;
  FontCount: Integer;
  SystemFonts: IDWriteFontCollection;
  Families: TStringList;
  Locale: WideString;

function ColorF(Color: TW11Color): TD2D1ColorF;
begin
  Result.R := ((Color shr 16) and $FF) / 255;
  Result.G := ((Color shr 8) and $FF) / 255;
  Result.B := (Color and $FF) / 255;
  Result.A := (Color shr 24) / 255;
end;

function RectF(const R: TRect): TD2D1RectF;
begin
  Result.Left := R.Left;
  Result.Top := R.Top;
  Result.Right := R.Right;
  Result.Bottom := R.Bottom;
end;

function Identity: TD2D1Matrix3x2F;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.M11 := 1;
  Result.M22 := 1;
end;

function EnsureTarget: Boolean;
var
  Props: TD2D1RenderTargetProperties;
begin
  Result := Target <> nil;
  if Result or not D2DReady then Exit;
  FillChar(Props, SizeOf(Props), 0);
  Props.TargetType := TargetType;
  Props.PixelFormat.Format := DXGI_FORMAT_B8G8R8A8_UNORM;
  Props.PixelFormat.AlphaMode := D2D1_ALPHA_MODE_PREMULTIPLIED;
  { 96: a device-independent pixel is a pixel }
  Props.DpiX := 96;
  Props.DpiY := 96;
  Props.Usage := D2D1_RENDER_TARGET_USAGE_NONE;
  Props.MinLevel := D2D1_FEATURE_LEVEL_DEFAULT;
  if Failed(Factory.CreateDCRenderTarget(Props, Target)) then
  begin
    Target := nil;
    Exit;
  end;
  if Failed(Target.CreateSolidColorBrush(ColorF($FF000000), nil, Brush)) then
  begin
    Target := nil;
    Exit;
  end;
  Result := True;
end;

procedure DropTarget;
begin
  Layers := nil;
  Brush := nil;
  Target := nil;
end;

function LayerAt(Depth: Integer): ID2D1Layer;
begin
  if Depth >= Length(Layers) then
    SetLength(Layers, Depth + 1);
  if Layers[Depth] = nil then
    Target.CreateLayer(nil, Layers[Depth]);
  Result := Layers[Depth];
end;

{ A path geometry of Path; nil when Direct2D cannot make one. }
function MakeGeometry(Path: TW11Path): ID2D1Geometry;
var
  G: ID2D1PathGeometry;
  Sink: ID2D1GeometrySink;
  I, K, N: Integer;
  C: TW11PathCmd;
  Cur, P: TW11PointF;
  HasCur, InFigure: Boolean;
  Arc: TD2D1ArcSegment;
  Bezier: TD2D1BezierSegment;
begin
  Result := nil;
  if (Path = nil) or (Path.Count = 0) or (Factory = nil) then Exit;
  if Failed(Factory.CreatePathGeometry(G)) or Failed(G.Open(Sink)) then Exit;
  Sink.SetFillMode(D2D1_FILL_MODE_ALTERNATE);
  HasCur := False;
  InFigure := False;
  for I := 0 to Path.Count - 1 do
  begin
    C := Path[I];
    case C.Op of
      poMove:
        begin
          if InFigure then
            Sink.EndFigure(D2D1_FIGURE_END_OPEN);
          InFigure := False;
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
        end;
      poLine:
        begin
          if not InFigure then
          begin
            if HasCur then
              Sink.BeginFigure(D2DPoint(Cur.X, Cur.Y), D2D1_FIGURE_BEGIN_FILLED)
            else
              Sink.BeginFigure(D2DPoint(C.X, C.Y), D2D1_FIGURE_BEGIN_FILLED);
            InFigure := True;
          end;
          Sink.AddLine(D2DPoint(C.X, C.Y));
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
        end;
      poArc:
        begin
          P := W11EllipsePoint(C.X, C.Y, C.RX, C.RY, C.StartAngle);
          if InFigure then
            Sink.AddLine(D2DPoint(P.X, P.Y))
          else
          begin
            if HasCur then
            begin
              Sink.BeginFigure(D2DPoint(Cur.X, Cur.Y), D2D1_FIGURE_BEGIN_FILLED);
              Sink.AddLine(D2DPoint(P.X, P.Y));
            end
            else
              Sink.BeginFigure(D2DPoint(P.X, P.Y), D2D1_FIGURE_BEGIN_FILLED);
            InFigure := True;
          end;
          { pieces of 90 degrees at most: an arc segment between two points is ambiguous at 180 }
          N := Trunc((Abs(C.SweepAngle) + 89.999) / 90);
          if N < 1 then N := 1;
          Arc.Width := C.RX;
          Arc.Height := C.RY;
          Arc.RotationAngle := 0;
          if C.SweepAngle >= 0 then
            Arc.SweepDirection := D2D1_SWEEP_DIRECTION_CLOCKWISE
          else
            Arc.SweepDirection := D2D1_SWEEP_DIRECTION_COUNTER_CLOCKWISE;
          Arc.ArcSize := D2D1_ARC_SIZE_SMALL;
          for K := 1 to N do
          begin
            P := W11EllipsePoint(C.X, C.Y, C.RX, C.RY, C.StartAngle + C.SweepAngle * K / N);
            Arc.X := P.X;
            Arc.Y := P.Y;
            Sink.AddArc(Arc);
          end;
          Cur := P;
          HasCur := True;
        end;
      poBezier:
        begin
          if not InFigure then
          begin
            if HasCur then
              Sink.BeginFigure(D2DPoint(Cur.X, Cur.Y), D2D1_FIGURE_BEGIN_FILLED)
            else
              Sink.BeginFigure(D2DPoint(C.X1, C.Y1), D2D1_FIGURE_BEGIN_FILLED);
            InFigure := True;
          end;
          Bezier.Point1 := D2DPoint(C.X1, C.Y1);
          Bezier.Point2 := D2DPoint(C.X2, C.Y2);
          Bezier.Point3 := D2DPoint(C.X, C.Y);
          Sink.AddBezier(Bezier);
          Cur.X := C.X;
          Cur.Y := C.Y;
          HasCur := True;
        end;
      poClose:
        begin
          if InFigure then
            Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
          InFigure := False;
          HasCur := False;
        end;
    end;
  end;
  if InFigure then
    Sink.EndFigure(D2D1_FIGURE_END_OPEN);
  if Succeeded(Sink.Close) then
    Result := G;
end;

{ The stroke style of Stroke: nil for Direct2D's default (flat ends, solid). }
function StyleFor(const Stroke: TW11Stroke): ID2D1StrokeStyle;
var
  Props: TD2D1StrokeStyleProperties;
  Dashes: array[0..1] of Single;
begin
  Result := nil;
  if (Stroke.Cap = scFlat) and (Stroke.Dash <= 0) then Exit;
  if (Stroke.Dash <= 0) and (RoundStyle <> nil) then
  begin
    Result := RoundStyle;
    Exit;
  end;
  { Direct2D measures the dashes in stroke widths }
  Dashes[0] := Stroke.Dash / Stroke.Width;
  Dashes[1] := Stroke.Gap / Stroke.Width;
  if (Stroke.Dash > 0) and (DashStyle <> nil) and (DashKey[0] = Dashes[0]) and (DashKey[1] = Dashes[1]) and
    (DashKey[2] = Ord(Stroke.Cap)) then
  begin
    Result := DashStyle;
    Exit;
  end;
  FillChar(Props, SizeOf(Props), 0);
  if Stroke.Cap = scRound then
  begin
    Props.StartCap := D2D1_CAP_STYLE_ROUND;
    Props.EndCap := D2D1_CAP_STYLE_ROUND;
  end;
  Props.DashCap := D2D1_CAP_STYLE_FLAT;
  Props.LineJoin := D2D1_LINE_JOIN_MITER;
  Props.MiterLimit := 10;
  if Stroke.Dash > 0 then
  begin
    Props.DashStyle := D2D1_DASH_STYLE_CUSTOM;
    if Failed(Factory.CreateStrokeStyle(Props, @Dashes[0], 2, Result)) then
      Result := nil
    else
    begin
      DashStyle := Result;
      DashKey[0] := Dashes[0];
      DashKey[1] := Dashes[1];
      DashKey[2] := Ord(Stroke.Cap);
    end;
  end
  else
  begin
    Props.DashStyle := D2D1_DASH_STYLE_SOLID;
    if Failed(Factory.CreateStrokeStyle(Props, nil, 0, Result)) then
      Result := nil
    else
      RoundStyle := Result;
  end;
end;

function UserLocale: WideString;
type
  TGetUserDefaultLocaleName = function(Name: PWideChar; Size: Integer): Integer; stdcall;
var
  Get: TGetUserDefaultLocaleName;
  Buf: array[0..84] of WideChar;
begin
  if Locale = '' then
  begin
    Get := GetProcAddress(GetModuleHandle('kernel32.dll'), 'GetUserDefaultLocaleName');
    if Assigned(Get) and (Get(Buf, Length(Buf)) > 0) then
      Locale := Buf
    else
      Locale := 'en-us';
  end;
  Result := Locale;
end;

{ Name when DirectWrite has a family of that name, else the Windows 11 text font's: the faces GDI
  has and DirectWrite has not (MS Sans Serif ...). }
function FamilyFor(const Name: string): WideString;
var
  I: Integer;
  Index: Cardinal;
  Exists: BOOL;
  Found: string;
begin
  if Families = nil then
    Families := TStringList.Create;
  I := Families.IndexOfName(Name);
  if I >= 0 then
    Found := Families.Values[Name]
  else
  begin
    if SystemFonts = nil then
      WriteFactory.GetSystemFontCollection(SystemFonts, False);
    Exists := False;
    if (SystemFonts <> nil) and Succeeded(SystemFonts.FindFamilyName(PWideChar(W11Wide(Name)), Index, Exists)) and
      Exists then
      Found := Name
    else
      Found := 'Segoe UI';
    Families.Add(Name + '=' + Found);
  end;
  Result := W11Wide(Found);
end;

{ The height of Family's capitals in pixels at Size, from the font's metrics; 0 when DirectWrite does
  not tell it (a symbol font, metrics without a cap height). }
function CapHeightOf(const Family: WideString; Weight, Style: Cardinal; Size: Single): Single;
var
  Index: Cardinal;
  Exists: BOOL;
  F: IDWriteFontFamily;
  Font: IDWriteFont;
  M: TDWriteFontMetrics;
begin
  Result := 0;
  if (SystemFonts = nil) or Failed(SystemFonts.FindFamilyName(PWideChar(Family), Index, Exists)) or not Exists or
    Failed(SystemFonts.GetFontFamily(Index, F)) or
    Failed(F.GetFirstMatchingFont(Weight, DWRITE_FONT_STRETCH_NORMAL, Style, Font)) or Font.IsSymbolFont then Exit;
  Font.GetMetrics(M);
  if (M.DesignUnitsPerEm > 0) and (M.CapHeight > 0) and (M.CapHeight < M.Ascent) then
    Result := M.CapHeight * Size / M.DesignUnitsPerEm;
end;

{ The text format of Spec, its ellipsis sign and the height of its capitals in pixels, made once (a few
  dozen kept). }
function FormatFor(const Spec: TW11FontSpec; out Sign: IDWriteInlineObject; out CapHeight: Single): IDWriteTextFormat;
var
  I, Weight: Integer;
  Style: Cardinal;
  Size: Single;
  Family: WideString;
begin
  Result := nil;
  Sign := nil;
  CapHeight := 0;
  if WriteFactory = nil then Exit;
  for I := 0 to FontCount - 1 do
    if W11SameFontSpec(Fonts[I].Spec, Spec) then
    begin
      Result := Fonts[I].Format;
      Sign := Fonts[I].Sign;
      CapHeight := Fonts[I].CapHeight;
      Exit;
    end;
  if FontCount >= FontCacheSize then
  begin
    Fonts := nil;
    FontCount := 0;
  end;
  Weight := Spec.Weight;
  if Weight <= 0 then Weight := FW_NORMAL;
  if Spec.Italic then Style := DWRITE_FONT_STYLE_ITALIC else Style := DWRITE_FONT_STYLE_NORMAL;
  Size := Spec.Height;
  if Size < 1 then Size := 1;
  Family := FamilyFor(Spec.Name);
  if Failed(WriteFactory.CreateTextFormat(PWideChar(Family), nil, Weight, Style, DWRITE_FONT_STRETCH_NORMAL, Size,
    PWideChar(UserLocale), Result)) then
  begin
    Result := nil;
    Exit;
  end;
  if Failed(WriteFactory.CreateEllipsisTrimmingSign(Result, Sign)) then
    Sign := nil;
  CapHeight := CapHeightOf(Family, Weight, Style, Size);
  if FontCount = Length(Fonts) then
    SetLength(Fonts, FontCount * 2 + 8);
  Fonts[FontCount].Spec := Spec;
  Fonts[FontCount].Format := Result;
  Fonts[FontCount].Sign := Sign;
  Fonts[FontCount].CapHeight := CapHeight;
  Inc(FontCount);
end;

{ ---- TW11D2DEngine ---- }

destructor TW11D2DEngine.Destroy;
var
  CW: Word;
begin
  CW := FpuMask;
  try
    EndDrawing;
  finally
    FpuRestore(CW);
  end;
  inherited Destroy;
end;

class function TW11D2DEngine.Available: Boolean;
begin
  Result := D2DReady;
end;

{ Binds the shared render target to this painter's bitmap and begins drawing, unless it draws
  already; False when it cannot draw. Inside FpuMask. }
function TW11D2DEngine.BeginDrawing: Boolean;
begin
  Result := FDrawing;
  if Result or FDead or (FBits = nil) or not EnsureTarget then Exit;
  if (Owner <> nil) and (Owner <> Self) then
    Owner.EndDrawing;
  if Failed(Target.BindDC(FDC, Rect(0, 0, FWidth, FHeight))) then Exit;
  Target.BeginDraw;
  Target.SetTransform(Identity);
  Target.SetAntialiasMode(D2D1_ANTIALIAS_MODE_PER_PRIMITIVE);
  Target.SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE);
  Owner := Self;
  FDrawing := True;
  FPushed := nil;
  SyncClips;
  Result := True;
end;

{ Pops the clips and ends drawing: the pixels are in the bitmap. Inside FpuMask. }
procedure TW11D2DEngine.EndDrawing;
var
  Hr: HResult;
begin
  if not FDrawing then Exit;
  PopClips(0);
  Hr := Target.EndDraw(nil, nil);
  FDrawing := False;
  if Owner = Self then
    Owner := nil;
  if Hr = D2DERR_RECREATE_TARGET then
    DropTarget;
  GdiFlush;
end;

procedure TW11D2DEngine.PopClips(Keep: Integer);
var
  I: Integer;
begin
  for I := High(FPushed) downto Keep do
    if FPushed[I].Layer then
      Target.PopLayer
    else
      Target.PopAxisAlignedClip;
  if Keep < Length(FPushed) then
    SetLength(FPushed, Keep);
end;

{ Makes the clips pushed on the render target those wanted: pops those that differ, pushes the
  rest. Inside FpuMask, while drawing. }
procedure TW11D2DEngine.SyncClips;
var
  I, K, N, Depth: Integer;
  Params: TD2D1LayerParameters;
  G: ID2D1Geometry;
begin
  K := 0;
  while (K < Length(FPushed)) and (K < Length(FWanted)) and (FPushed[K].Id = FWanted[K].Id) do
    Inc(K);
  PopClips(K);
  Depth := 0;
  for I := 0 to K - 1 do
    if FPushed[I].Layer then Inc(Depth);
  for I := K to High(FWanted) do
  begin
    N := Length(FPushed);
    SetLength(FPushed, N + 1);
    FPushed[N].Id := FWanted[I].Id;
    G := nil;
    if FWanted[I].Path <> nil then
      G := MakeGeometry(FWanted[I].Path);
    if G <> nil then
    begin
      FPushed[N].Layer := True;
      FPushed[N].Geometry := G;
      FillChar(Params, SizeOf(Params), 0);
      Params.ContentBounds.Left := -MaxFloat;
      Params.ContentBounds.Top := -MaxFloat;
      Params.ContentBounds.Right := MaxFloat;
      Params.ContentBounds.Bottom := MaxFloat;
      Params.GeometricMask := Pointer(G);
      Params.MaskAntialiasMode := D2D1_ANTIALIAS_MODE_PER_PRIMITIVE;
      Params.MaskTransform := Identity;
      Params.Opacity := 1;
      Params.LayerOptions := D2D1_LAYER_OPTIONS_NONE;
      Target.PushLayer(Params, LayerAt(Depth));
      Inc(Depth);
    end
    else
    begin
      { a rectangle, or a path without area: cut to its rectangle (empty for such a path) }
      FPushed[N].Layer := False;
      Target.PushAxisAlignedClip(RectF(FWanted[I].Rect), D2D1_ANTIALIAS_MODE_ALIASED);
    end;
  end;
end;

procedure TW11D2DEngine.SetClips(const Clips: TW11Clips);
var
  CW: Word;
begin
  FWanted := Copy(Clips);
  if not FDrawing then Exit;
  CW := FpuMask;
  try
    SyncClips;
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.Clear(Color: TW11Color);
var
  CW: Word;
begin
  CW := FpuMask;
  try
    if BeginDrawing then
      Target.Clear(ColorF(Color));
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.FillRect(const R: TRect; Color: TW11Color);
var
  CW: Word;
begin
  CW := FpuMask;
  try
    if not BeginDrawing then Exit;
    Brush.SetColor(ColorF(Color));
    Target.FillRectangle(RectF(R), Brush);
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.FillPath(Path: TW11Path; Color: TW11Color);
var
  CW: Word;
  G: ID2D1Geometry;
begin
  CW := FpuMask;
  try
    if not BeginDrawing then Exit;
    G := MakeGeometry(Path);
    if G = nil then Exit;
    Brush.SetColor(ColorF(Color));
    Target.FillGeometry(G, Brush, nil);
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.StrokePath(Path: TW11Path; const Stroke: TW11Stroke);
var
  CW: Word;
  G: ID2D1Geometry;
begin
  if Stroke.Width <= 0 then Exit;
  CW := FpuMask;
  try
    if not BeginDrawing then Exit;
    G := MakeGeometry(Path);
    if G = nil then Exit;
    Brush.SetColor(ColorF(Stroke.Color));
    Target.DrawGeometry(G, Brush, Stroke.Width, StyleFor(Stroke));
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.FillPathBitmap(Path: TW11Path; Bitmap: TBitmap; Scale, DX, DY: Single);
var
  CW: Word;
  G: ID2D1Geometry;
  Pixels: array of Cardinal;
  W, H, Y: Integer;
  Props: TD2D1BitmapProperties;
  BrushProps: TD2D1BitmapBrushProperties;
  Bmp: ID2D1Bitmap;
  BB: ID2D1BitmapBrush;
  M: TD2D1Matrix3x2F;
begin
  if (Bitmap = nil) or (Bitmap.Width = 0) or (Bitmap.Height = 0) then Exit;
  CW := FpuMask;
  try
    if not BeginDrawing then Exit;
    G := MakeGeometry(Path);
    if G = nil then Exit;
    W := Bitmap.Width;
    H := Bitmap.Height;
    { the rows top first: a bottom-up DIB's are not }
    SetLength(Pixels, W * H);
    for Y := 0 to H - 1 do
      Move(Bitmap.ScanLine[Y]^, Pixels[Y * W], W * 4);
    Props.PixelFormat.Format := DXGI_FORMAT_B8G8R8A8_UNORM;
    Props.PixelFormat.AlphaMode := D2D1_ALPHA_MODE_IGNORE;
    Props.DpiX := 96;
    Props.DpiY := 96;
    if Failed(Target.CreateBitmap(D2DSize(W, H), @Pixels[0], W * 4, Props, Bmp)) then Exit;
    BrushProps.ExtendModeX := D2D1_EXTEND_MODE_CLAMP;
    BrushProps.ExtendModeY := D2D1_EXTEND_MODE_CLAMP;
    BrushProps.InterpolationMode := D2D1_BITMAP_INTERPOLATION_MODE_LINEAR;
    if Failed(Target.CreateBitmapBrush(Bmp, BrushProps, nil, BB)) then Exit;
    M := Identity;
    M.M11 := Scale;
    M.M22 := Scale;
    M.M31 := DX;
    M.M32 := DY;
    BB.SetTransform(M);
    Target.FillGeometry(G, BB, nil);
  finally
    FpuRestore(CW);
  end;
end;

{ Layout's alignment, wrapping and trimming. }
procedure PrepareLayout(const Layout: IDWriteTextLayout; HAlign: TW11HAlign; VAlign: TW11VAlign;
  Flags: TW11TextFlags; const Sign: IDWriteInlineObject);
const
  H: array[TW11HAlign] of Cardinal = (DWRITE_TEXT_ALIGNMENT_LEADING, DWRITE_TEXT_ALIGNMENT_CENTER,
    DWRITE_TEXT_ALIGNMENT_TRAILING);
  V: array[TW11VAlign] of Cardinal = (DWRITE_PARAGRAPH_ALIGNMENT_NEAR, DWRITE_PARAGRAPH_ALIGNMENT_CENTER,
    DWRITE_PARAGRAPH_ALIGNMENT_FAR);
var
  T: TDWriteTrimming;
begin
  Layout.SetTextAlignment(H[HAlign]);
  Layout.SetParagraphAlignment(V[VAlign]);
  if wtWrap in Flags then
    Layout.SetWordWrapping(DWRITE_WORD_WRAPPING_WRAP)
  else
    Layout.SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP);
  FillChar(T, SizeOf(T), 0);
  if (wtEllipsis in Flags) and (Sign <> nil) then
  begin
    T.Granularity := DWRITE_TRIMMING_GRANULARITY_CHARACTER;
    Layout.SetTrimming(T, Sign);
  end
  else
  begin
    T.Granularity := DWRITE_TRIMMING_GRANULARITY_NONE;
    Layout.SetTrimming(T, nil);
  end;
end;

{ True when S, laid out in L, is one line of text: no line break in it, and one line when it wraps. Icons
  (characters of the private use area: the icon fonts') are not text: DirectWrite centres them. }
function OneTextLine(const S: WideString; const L: IDWriteTextLayout; Flags: TW11TextFlags): Boolean;
var
  I: Integer;
  M: TDWriteTextMetrics;
begin
  Result := False;
  if (Ord(S[1]) >= $E000) and (Ord(S[1]) <= $F8FF) then Exit;
  for I := 1 to Length(S) do
    if (Ord(S[I]) = 10) or (Ord(S[I]) = 13) then Exit;
  if wtWrap in Flags then
    Result := Succeeded(L.GetMetrics(M)) and (M.LineCount = 1)
  else
    Result := True;
end;

{ S laid out in R as Text draws it (L); False when it cannot be }
function LayoutText(const S: WideString; const R: TRect; const Font: TW11FontSpec; HAlign: TW11HAlign;
  VAlign: TW11VAlign; Flags: TW11TextFlags; out L: IDWriteTextLayout): Boolean;
var
  F: IDWriteTextFormat;
  Sign: IDWriteInlineObject;
  Cap: Single;
  H: Integer;
begin
  Result := False;
  F := FormatFor(Font, Sign, Cap);
  if (F = nil) or Failed(WriteFactory.CreateTextLayout(PWideChar(S), Length(S), F, R.Right - R.Left,
    R.Bottom - R.Top, L)) then Exit;
  PrepareLayout(L, HAlign, VAlign, Flags, Sign);
  if (VAlign = wvCenter) and (Cap > 0) and OneTextLine(S, L, Flags) then
  begin
    { one line: its capitals centred in R, its baseline on a whole pixel. DirectWrite would centre the
      line box, whose ascent outweighs the descent and the capitals (Segoe UI's capitals sit half a
      pixel below the middle at 14 pixels), and snap that baseline to a pixel: the text came out up to
      a pixel and a half low. A uniform line as high as R puts the baseline where it is wanted. }
    H := R.Bottom - R.Top;
    L.SetParagraphAlignment(DWRITE_PARAGRAPH_ALIGNMENT_NEAR);
    L.SetLineSpacing(DWRITE_LINE_SPACING_METHOD_UNIFORM, H, Trunc((H + Cap) / 2 + 0.5));
  end;
  Result := True;
end;

procedure TW11D2DEngine.Text(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  Color: TW11Color; HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags);
var
  CW: Word;
  L: IDWriteTextLayout;
  Options: Cardinal;
begin
  if (S = '') or (R.Right <= R.Left) or (R.Bottom <= R.Top) then Exit;
  CW := FpuMask;
  try
    if not BeginDrawing or not LayoutText(S, R, Font, HAlign, VAlign, Flags, L) then Exit;
    Brush.SetColor(ColorF(Color));
    Options := D2D1_DRAW_TEXT_OPTIONS_CLIP;
    if DWriteColorFonts then
      Options := Options or D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT;
    Target.DrawTextLayout(D2DPoint(R.Left, R.Top), L, Brush, Options);
  finally
    FpuRestore(CW);
  end;
end;

{ the first line's baseline in the layout Text draws, on the whole pixel DirectWrite snaps it to }
function TW11D2DEngine.TextBaseline(const S: WideString; const R: TRect; const Font: TW11FontSpec;
  HAlign: TW11HAlign; VAlign: TW11VAlign; Flags: TW11TextFlags): Integer;
var
  CW: Word;
  L: IDWriteTextLayout;
  M: TDWriteTextMetrics;
  Lines: array of TDWriteLineMetrics;
  Count: Cardinal;
begin
  Result := W11NoTextLine;
  if (S = '') or (R.Right <= R.Left) or (R.Bottom <= R.Top) or not D2DReady then Exit;
  CW := FpuMask;
  try
    if not LayoutText(S, R, Font, HAlign, VAlign, Flags, L) or Failed(L.GetMetrics(M)) then Exit;
    { the number of lines first (E_NOT_SUFFICIENT_BUFFER), then all of them }
    Count := 0;
    L.GetLineMetrics(nil, 0, Count);
    if Count = 0 then Exit;
    SetLength(Lines, Count);
    if Failed(L.GetLineMetrics(@Lines[0], Count, Count)) then Exit;
    Result := R.Top + Trunc(M.Top + Lines[0].Baseline + 0.5);
  finally
    FpuRestore(CW);
  end;
end;

function TW11D2DEngine.TextSize(const S: WideString; const Font: TW11FontSpec; MaxWidth: Integer): TSize;
var
  CW: Word;
  F: IDWriteTextFormat;
  Sign: IDWriteInlineObject;
  L: IDWriteTextLayout;
  M: TDWriteTextMetrics;
  T: WideString;
  Width, Cap: Single;
begin
  Result.cx := 0;
  Result.cy := Font.Height;
  if not D2DReady then Exit;
  CW := FpuMask;
  try
    F := FormatFor(Font, Sign, Cap);
    if F = nil then Exit;
    if S = '' then T := 'X' else T := S;
    if MaxWidth > 0 then Width := MaxWidth else Width := 1E6;
    if Failed(WriteFactory.CreateTextLayout(PWideChar(T), Length(T), F, Width, 1E6, L)) then Exit;
    if MaxWidth > 0 then
      L.SetWordWrapping(DWRITE_WORD_WRAPPING_WRAP)
    else
      L.SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP);
    if Failed(L.GetMetrics(M)) then Exit;
    if S <> '' then
      Result.cx := Trunc(M.WidthIncludingTrailingWhitespace + 0.999);
    Result.cy := Trunc(M.Height + 0.999);
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.Flush;
var
  CW: Word;
begin
  if not FDrawing then Exit;
  CW := FpuMask;
  try
    EndDrawing;
  finally
    FpuRestore(CW);
  end;
end;

procedure TW11D2DEngine.Release;
begin
  Flush;
  FDead := True;
end;

procedure ReleaseShared;
var
  CW: Word;
begin
  CW := FpuMask;
  try
    if Owner <> nil then
      Owner.EndDrawing;
    Owner := nil;
    Fonts := nil;
    FontCount := 0;
    SystemFonts := nil;
    RoundStyle := nil;
    DashStyle := nil;
    DropTarget;
  finally
    FpuRestore(CW);
  end;
  FreeAndNil(Families);
end;

initialization

finalization
  { painters still alive (the text measurer, forms freed after the units' finalization) draw
    nothing afterwards: D2DReady is False }
  ReleaseShared;
  WriteFactory := nil;
  Factory := nil;
  if DWriteLib <> 0 then FreeLibrary(DWriteLib);
  if D2DLib <> 0 then FreeLibrary(D2DLib);
  DWriteLib := 0;
  D2DLib := 0;
  D2DState := -1;
end.
