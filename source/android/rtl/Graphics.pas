{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Graphics;

{ D6 Studio's Graphics for Android programs: TColor (Delphi's $00BBGGRR, the system colours as Windows' light
  theme draws them), TFont (its size, colour and style), TPen and TBrush, TCanvas - Delphi 7's drawing on Android's
  canvas, in the pixels of the control or bitmap it draws on (a control's scaled with its form) -, TGraphic and TBitmap
  (an Android bitmap with a canvas of its own) and TPicture (a graphic: the form's pictures are the APK's assets,
  LoadFromAsset; a file's, LoadFromFile). }

interface

uses
  Types, Classes, SysUtils, Math, AndroidApi;

type
  TColor = Integer;

  TFontStyle = (fsBold, fsItalic, fsUnderline, fsStrikeOut);
  TFontStyles = set of TFontStyle;

  TFont = class(TPersistent)
  private
    FSize: Integer;
    FColor: TColor;
    FName: string;
    FStyle: TFontStyles;
    FOnChange: TNotifyEvent;
    procedure SetSize(Value: Integer);
    procedure SetHeight(Value: Integer);
    function GetHeight: Integer;
    procedure SetColor(Value: TColor);
    procedure SetStyle(Value: TFontStyles);
  public
    constructor Create;
    { another font's size, colour, name and style, without OnChange }
    procedure Assign(Source: TPersistent); override;
    property Size: Integer read FSize write SetSize;
    property Height: Integer read GetHeight write SetHeight;
    property Color: TColor read FColor write SetColor;
    property Name: string read FName write FName;
    property Style: TFontStyles read FStyle write SetStyle;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TPenStyle = (psSolid, psDash, psDot, psDashDot, psDashDotDot, psClear, psInsideFrame);

  TPen = class(TPersistent)
  private
    FColor: TColor;
    FWidth: Integer;
    FStyle: TPenStyle;
    FOnChange: TNotifyEvent;
    procedure SetColor(Value: TColor);
    procedure SetWidth(Value: Integer);
    procedure SetStyle(Value: TPenStyle);
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
    property Color: TColor read FColor write SetColor;
    property Width: Integer read FWidth write SetWidth;
    property Style: TPenStyle read FStyle write SetStyle;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { bsClear fills nothing; the hatched styles fill as bsSolid }
  TBrushStyle = (bsSolid, bsClear, bsHorizontal, bsVertical, bsFDiagonal, bsBDiagonal, bsCross, bsDiagCross);

  TBrush = class(TPersistent)
  private
    FColor: TColor;
    FStyle: TBrushStyle;
    FOnChange: TNotifyEvent;
    procedure SetColor(Value: TColor);
    procedure SetStyle(Value: TBrushStyle);
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
    property Color: TColor read FColor write SetColor;
    property Style: TBrushStyle read FStyle write SetStyle;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TGraphic = class;

  { Delphi 7's canvas on Android's: on a bitmap at any time, on a control while it paints (its OnPaint) - there in the
    control's pixels, scaled with its form; outside a paint a control's canvas draws nothing }
  TCanvas = class(TPersistent)
  private
    FHandle: JCanvas;
    FBitmap: JBitmap;               // a bitmap's canvas: the bitmap (Pixels, CopyRect from it)
    FWidth, FHeight: Integer;       // the area it draws on, in its pixels (ClipRect)
    FPen: TPen;
    FBrush: TBrush;
    FFont: TFont;
    FPenPos: TPoint;
    FPaint: JPaint;
    FOnChange: TNotifyEvent;
    procedure SetPen(Value: TPen);
    procedure SetBrush(Value: TBrush);
    procedure SetFont(Value: TFont);
    function GetPixel(X, Y: Integer): TColor;
    procedure SetPixel(X, Y: Integer; Value: TColor);
    function GetClipRect: TRect;
    { the paint set to the pen (False: psClear draws nothing), to a fill of Color, to the font }
    function PenPaint: Boolean;
    procedure FillPaint(Color: TColor);
    procedure FontPaint;
    { the pen's line of a shape, half its width inside the shape's pixels as Windows draws it }
    function Inset: Single;
    procedure ArcPath(P: JPath; X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer; ForceMove: Boolean);
    procedure FillAndFrame(P: JPath);
  protected
    procedure Changed; virtual;
  public
    constructor Create;
    { Android's canvas of a view that paints, the control's scale and its size in its pixels; EndPaint after it }
    procedure BeginPaint(C: JCanvas; AScale: Double; AWidth, AHeight: Integer);
    procedure EndPaint;
    procedure MoveTo(X, Y: Integer);
    procedure LineTo(X, Y: Integer);
    procedure Rectangle(X1, Y1, X2, Y2: Integer);
    procedure Ellipse(X1, Y1, X2, Y2: Integer);
    procedure RoundRect(X1, Y1, X2, Y2, X3, Y3: Integer);
    procedure Polygon(const Points: array of TPoint);
    procedure Polyline(const Points: array of TPoint);
    procedure Arc(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
    procedure Pie(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
    procedure Chord(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
    procedure FillRect(const Rect: TRect);
    procedure FrameRect(const Rect: TRect);
    procedure TextOut(X, Y: Integer; const Text: string);
    procedure TextRect(Rect: TRect; X, Y: Integer; const Text: string);
    function TextWidth(const Text: string): Integer;
    function TextHeight(const Text: string): Integer;
    function TextExtent(const Text: string): TSize;
    procedure Draw(X, Y: Integer; Graphic: TGraphic);
    procedure StretchDraw(const Rect: TRect; Graphic: TGraphic);
    procedure CopyRect(const Dest: TRect; Canvas: TCanvas; const Source: TRect);
    property Handle: JCanvas read FHandle;
    property Pen: TPen read FPen write SetPen;
    property Brush: TBrush read FBrush write SetBrush;
    property Font: TFont read FFont write SetFont;
    property PenPos: TPoint read FPenPos write FPenPos;
    { a bitmap's pixel; on a control's canvas a pixel is drawn, and read as -1 }
    property Pixels[X, Y: Integer]: TColor read GetPixel write SetPixel;
    property ClipRect: TRect read GetClipRect;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  EInvalidGraphic = class(Exception);

  TGraphic = class(TPersistent)
  private
    FTransparent: Boolean;
    FOnChange: TNotifyEvent;
  protected
    procedure Changed(Sender: TObject); virtual;
    function GetEmpty: Boolean; virtual;
    function GetWidth: Integer; virtual;
    function GetHeight: Integer; virtual;
    procedure SetWidth(Value: Integer); virtual;
    procedure SetHeight(Value: Integer); virtual;
  public
    procedure LoadFromFile(const FileName: string); virtual;
    property Empty: Boolean read GetEmpty;
    property Width: Integer read GetWidth write SetWidth;
    property Height: Integer read GetHeight write SetHeight;
    property Transparent: Boolean read FTransparent write FTransparent;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { an Android bitmap (Handle) and a canvas on it; a new size keeps what it shows at its top left, white elsewhere }
  TBitmap = class(TGraphic)
  private
    FHandle: JBitmap;
    FWidth, FHeight: Integer;       // the size it was given: no bitmap until both are above 0
    FCanvas: TCanvas;
    procedure SetHandle(Value: JBitmap);
    function GetCanvas: TCanvas;
    procedure CanvasChanged(Sender: TObject);
    procedure SetSize(AWidth, AHeight: Integer);
  protected
    function GetEmpty: Boolean; override;
    function GetWidth: Integer; override;
    function GetHeight: Integer; override;
    procedure SetWidth(Value: Integer); override;
    procedure SetHeight(Value: Integer); override;
  public
    procedure Assign(Source: TPersistent); override;
    { a BMP, PNG, JPEG, GIF or WebP file; a name without a folder in the program's files folder }
    procedure LoadFromFile(const FileName: string); override;
    { a picture the program's APK carries under assets/ }
    procedure LoadFromAsset(const Name: string);
    { a BMP, PNG, JPEG, GIF or WebP picture from the stream's position on; SaveToStream writes a PNG (Android writes no
      BMP) }
    procedure LoadFromStream(Stream: TStream);
    procedure SaveToStream(Stream: TStream);
    procedure SaveToFile(const FileName: string);
    property Canvas: TCanvas read GetCanvas;
    property Handle: JBitmap read FHandle write SetHandle;
  end;

  TPicture = class(TPersistent)
  private
    FGraphic: TGraphic;
    FOnChange: TNotifyEvent;
    procedure SetGraphic(Value: TGraphic);
    function GetBitmap: TBitmap;
    procedure SetBitmap(Value: TBitmap);
    function GetWidth: Integer;
    function GetHeight: Integer;
    procedure GraphicChanged(Sender: TObject);
  public
    procedure LoadFromAsset(const Name: string);
    procedure LoadFromFile(const FileName: string);
    procedure Assign(Source: TPersistent); override;
    property Graphic: TGraphic read FGraphic write SetGraphic;
    { the graphic as a bitmap: an empty one made when there is none }
    property Bitmap: TBitmap read GetBitmap write SetBitmap;
    property Width: Integer read GetWidth;
    property Height: Integer read GetHeight;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

const
  clBlack = $000000;
  clMaroon = $000080;
  clGreen = $008000;
  clOlive = $008080;
  clNavy = $800000;
  clPurple = $800080;
  clTeal = $808000;
  clGray = $808080;
  clSilver = $C0C0C0;
  clRed = $0000FF;
  clLime = $00FF00;
  clYellow = $00FFFF;
  clBlue = $FF0000;
  clFuchsia = $FF00FF;
  clAqua = $FFFF00;
  clWhite = $FFFFFF;
  clMoneyGreen = $C0DCC0;
  clSkyBlue = $F0CAA6;
  clCream = $F0FBFF;
  clMedGray = $A4A0A0;
  clNone = $1FFFFFFF;
  clDefault = $20000000;
  clScrollBar = -16777216;
  clBackground = -16777215;
  clWindow = -16777211;
  clWindowText = -16777208;
  clBtnFace = -16777201;
  clBtnText = -16777198;
  clHighlight = -16777203;
  clHighlightText = -16777202;
  clGrayText = -16777199;
  clMenu = -16777212;
  clMenuText = -16777209;
  clBtnShadow = -16777200;
  clBtnHighlight = -16777196;
  cl3DDkShadow = -16777195;
  cl3DLight = -16777194;
  clInfoText = -16777193;
  clInfoBk = -16777192;
  clActiveCaption = -16777214;
  clInactiveCaption = -16777213;
  clWindowFrame = -16777210;
  clCaptionText = -16777207;
  clActiveBorder = -16777206;
  clInactiveBorder = -16777205;
  clAppWorkSpace = -16777204;
  clInactiveCaptionText = -16777197;
  clHotLight = -16777190;
  clGradientActiveCaption = -16777189;
  clGradientInactiveCaption = -16777188;
  clMenuHighlight = -16777187;
  clMenuBar = -16777186;

{ a TColor as Android's 0xAARRGGBB: a system colour (clBtnFace ...) Windows' light one, or in the dark theme
  (DarkColors) Material 3's dark surfaces and texts }
function ColorToArgb(Color: TColor): Integer;
{ Android's colour as a TColor (its alpha dropped) }
function ArgbToColor(Argb: Integer): TColor;
{ as the VCL's: a system colour (clBtnFace ...) as the plain colour it stands for now, light or dark; another as it is }
function ColorToRGB(Color: TColor): TColor;
{ as Delphi 7's: a colour's name (clRed ...) or $00BBGGRR, and back; the names of Delphi 7's colours, in its order }
function ColorToString(Color: TColor): string;
function StringToColor(const S: string): TColor;
function ColorToIdent(Color: Longint; var Ident: string): Boolean;
function IdentToColor(const Ident: string; var Color: Longint): Boolean;
procedure GetColorValues(Proc: TGetStrProc);
{ the font's face and style on Android: its name's family (an unknown one: the default's), bold and italic }
function FontTypeface(Font: TFont): JTypeface;
{ W x H of Src from X, Y, its pixels of the colour Key (Android's ARGB) transparent: a glyph's background, an image
  list's mask colour }
function KeyedImage(Src: JBitmap; X, Y, W, H, Key: Integer): JBitmap;

var
  { the system colours are the dark theme's (Forms sets it: the program's theme, the device's) }
  DarkColors: Boolean;

implementation

var
  StrokeStyle, FillStyle: JPaintStyle;
  Argb8888: JBitmapConfig;

const
  { Delphi 7's colours and their names, in its order: the standard 16, the extended 4, the system ones, none, default }
  ColorIdents: array[0..51] of record Value: TColor; Name: string; end = (
    (Value: clBlack; Name: 'clBlack'), (Value: clMaroon; Name: 'clMaroon'), (Value: clGreen; Name: 'clGreen'),
    (Value: clOlive; Name: 'clOlive'), (Value: clNavy; Name: 'clNavy'), (Value: clPurple; Name: 'clPurple'),
    (Value: clTeal; Name: 'clTeal'), (Value: clGray; Name: 'clGray'), (Value: clSilver; Name: 'clSilver'),
    (Value: clRed; Name: 'clRed'), (Value: clLime; Name: 'clLime'), (Value: clYellow; Name: 'clYellow'),
    (Value: clBlue; Name: 'clBlue'), (Value: clFuchsia; Name: 'clFuchsia'), (Value: clAqua; Name: 'clAqua'),
    (Value: clWhite; Name: 'clWhite'), (Value: clMoneyGreen; Name: 'clMoneyGreen'), (Value: clSkyBlue; Name: 'clSkyBlue'),
    (Value: clCream; Name: 'clCream'), (Value: clMedGray; Name: 'clMedGray'),
    (Value: clActiveBorder; Name: 'clActiveBorder'), (Value: clActiveCaption; Name: 'clActiveCaption'),
    (Value: clAppWorkSpace; Name: 'clAppWorkSpace'), (Value: clBackground; Name: 'clBackground'),
    (Value: clBtnFace; Name: 'clBtnFace'), (Value: clBtnHighlight; Name: 'clBtnHighlight'),
    (Value: clBtnShadow; Name: 'clBtnShadow'), (Value: clBtnText; Name: 'clBtnText'),
    (Value: clCaptionText; Name: 'clCaptionText'), (Value: clDefault; Name: 'clDefault'),
    (Value: clGradientActiveCaption; Name: 'clGradientActiveCaption'),
    (Value: clGradientInactiveCaption; Name: 'clGradientInactiveCaption'), (Value: clGrayText; Name: 'clGrayText'),
    (Value: clHighlight; Name: 'clHighlight'), (Value: clHighlightText; Name: 'clHighlightText'),
    (Value: clHotLight; Name: 'clHotLight'), (Value: clInactiveBorder; Name: 'clInactiveBorder'),
    (Value: clInactiveCaption; Name: 'clInactiveCaption'), (Value: clInactiveCaptionText; Name: 'clInactiveCaptionText'),
    (Value: clInfoBk; Name: 'clInfoBk'), (Value: clInfoText; Name: 'clInfoText'), (Value: clMenu; Name: 'clMenu'),
    (Value: clMenuBar; Name: 'clMenuBar'), (Value: clMenuHighlight; Name: 'clMenuHighlight'),
    (Value: clMenuText; Name: 'clMenuText'), (Value: clNone; Name: 'clNone'), (Value: clScrollBar; Name: 'clScrollBar'),
    (Value: cl3DDkShadow; Name: 'cl3DDkShadow'), (Value: cl3DLight; Name: 'cl3DLight'), (Value: clWindow; Name: 'clWindow'),
    (Value: clWindowFrame; Name: 'clWindowFrame'), (Value: clWindowText; Name: 'clWindowText'));

function ColorToIdent(Color: Longint; var Ident: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(ColorIdents) do
    if ColorIdents[I].Value = Color then
    begin
      Ident := ColorIdents[I].Name;
      Result := True;
      Exit;
    end;
  Result := False;
end;

function IdentToColor(const Ident: string; var Color: Longint): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(ColorIdents) do
    if SameText(ColorIdents[I].Name, Ident) then
    begin
      Color := ColorIdents[I].Value;
      Result := True;
      Exit;
    end;
  Result := False;
end;

function ColorToString(Color: TColor): string;
begin
  if not ColorToIdent(Color, Result) then Result := '$' + IntToHex(Color, 8);
end;

function StringToColor(const S: string): TColor;
var
  C: Longint;
begin
  if IdentToColor(S, C) then Result := C else Result := StrToInt(S);
end;

procedure GetColorValues(Proc: TGetStrProc);
var
  I: Integer;
begin
  for I := 0 to High(ColorIdents) do Proc(ColorIdents[I].Name);
end;

function ColorToArgb(Color: TColor): Integer;
begin
  if (Color < 0) and DarkColors then
    case Color and $FF of
      5: Color := $181214;                   // window: Material 3's dark surface
      14, 9: Color := $FFFFFF;               // highlight text, caption text
      8, 18, 7, 19: Color := $E9E0E6;        // window text, button text, menu text: on surface
      13: Color := $D77800;                  // highlight
      17, 16: Color := $998F93;              // grey text, button shadow: outline
      20, 22: Color := $4F4549;              // button highlight, 3D light: outline variant
      21: Color := $181214;                  // 3D dark shadow: surface
      23: Color := $E9E0E6;                  // info text
      24: Color := $4A3F31;                  // info background: a dark container
    else
      Color := $261F21;                      // button face, menu ...: surface container
    end
  else if Color < 0 then
    case Color and $FF of
      5, 14, 9: Color := $FFFFFF;            // window, highlight text, ...
      8, 18, 7, 19: Color := $000000;        // window text, button text, menu text
      15, 4, 22: Color := $F0F0F0;           // button face, menu
      13: Color := $D77800;                  // highlight
      17: Color := $6D6D6D;                  // grey text
      16: Color := $A0A0A0;                  // button shadow
      20: Color := $FFFFFF;                  // button highlight
      21: Color := $696969;                  // 3D dark shadow
      23: Color := $000000;                  // info text
      24: Color := $E1FFFF;                  // info background
      2: Color := $D1B499;                   // active caption ... Windows 10's light colours
      3: Color := $DBCDBF;
      6: Color := $646464;
      10: Color := $B4B4B4;
      11: Color := $FCF7F4;
      12: Color := $ABABAB;
      26: Color := $CC6600;
      27: Color := $EAD1B9;
      28: Color := $F2E4D7;
      29: Color := $FF9933;
    else
      Color := $F0F0F0;
    end;
  Result := $FF000000 or ((Color and $FF) shl 16) or (Color and $FF00) or ((Color shr 16) and $FF);
end;

function ColorToRGB(Color: TColor): TColor;
begin
  Result := ArgbToColor(ColorToArgb(Color));
end;

function ArgbToColor(Argb: Integer): TColor;
begin
  Result := ((Argb shr 16) and $FF) or (Argb and $FF00) or ((Argb and $FF) shl 16);
end;

{ the device's family that draws a Windows font: monospaced, serif and casual faces by theirs, others by their own name
  (Android's sans-serif when it has no family of that name) }
function FontFamily(const Name: string): string;
var
  N: string;
begin
  N := LowerCase(Name);
  if (N = 'courier new') or (N = 'courier') or (N = 'consolas') or (N = 'lucida console') or (N = 'fixedsys') or
    (N = 'terminal') then
    Result := 'monospace'
  else if (N = 'times new roman') or (N = 'times') or (N = 'georgia') or (N = 'garamond') or
    (N = 'book antiqua') or (N = 'palatino linotype') or (N = 'cambria') then
    Result := 'serif'
  else if N = 'comic sans ms' then
    Result := 'casual'
  else
    Result := Name;
end;

function FontTypeface(Font: TFont): JTypeface;
var
  S: Integer;
begin
  S := 0;
  if fsBold in Font.Style then S := S or 1;
  if fsItalic in Font.Style then S := S or 2;
  Result := JTypeface.create(FontFamily(Font.Name), S);
end;

function BitmapConfig: JBitmapConfig;
begin
  if Argb8888 = nil then Argb8888 := JBitmapConfig.valueOf('ARGB_8888');
  Result := Argb8888;
end;

function KeyedImage(Src: JBitmap; X, Y, W, H, Key: Integer): JBitmap;
var
  I, J, C: Integer;
begin
  Result := JBitmap.createBitmap(W, H, BitmapConfig);
  for J := 0 to H - 1 do
    for I := 0 to W - 1 do
    begin
      C := Src.getPixel(X + I, Y + J);
      if C = Key then C := 0;
      Result.setPixel(I, J, C);
    end;
end;

{ ---- TFont, TPen, TBrush ---- }

constructor TFont.Create;
begin
  FSize := 8;
  FColor := clWindowText;
  FName := 'MS Sans Serif';
end;

procedure TFont.Assign(Source: TPersistent);
begin
  if Source is TFont then
  begin
    FSize := TFont(Source).FSize;
    FColor := TFont(Source).FColor;
    FName := TFont(Source).FName;
    FStyle := TFont(Source).FStyle;
  end
  else
    inherited Assign(Source);
end;

procedure TFont.SetSize(Value: Integer);
begin
  FSize := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TFont.GetHeight: Integer;
begin
  Result := -(FSize * 96 div 72);
end;

procedure TFont.SetHeight(Value: Integer);
begin
  if Value < 0 then Value := -Value;
  SetSize((Value * 72 + 48) div 96);
end;

procedure TFont.SetColor(Value: TColor);
begin
  FColor := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TFont.SetStyle(Value: TFontStyles);
begin
  FStyle := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

constructor TPen.Create;
begin
  FColor := clBlack;
  FWidth := 1;
end;

procedure TPen.Assign(Source: TPersistent);
begin
  if Source is TPen then
  begin
    FColor := TPen(Source).FColor;
    FWidth := TPen(Source).FWidth;
    FStyle := TPen(Source).FStyle;
    if Assigned(FOnChange) then FOnChange(Self);
  end
  else
    inherited Assign(Source);
end;

procedure TPen.SetColor(Value: TColor);
begin
  FColor := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TPen.SetWidth(Value: Integer);
begin
  FWidth := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TPen.SetStyle(Value: TPenStyle);
begin
  FStyle := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

constructor TBrush.Create;
begin
  FColor := clWhite;
end;

procedure TBrush.Assign(Source: TPersistent);
begin
  if Source is TBrush then
  begin
    FColor := TBrush(Source).FColor;
    FStyle := TBrush(Source).FStyle;
    if Assigned(FOnChange) then FOnChange(Self);
  end
  else
    inherited Assign(Source);
end;

procedure TBrush.SetColor(Value: TColor);
begin
  FColor := Value;
  if FStyle = bsClear then FStyle := bsSolid;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TBrush.SetStyle(Value: TBrushStyle);
begin
  FStyle := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ ---- TCanvas ---- }

constructor TCanvas.Create;
begin
  inherited Create;
  FPen := TPen.Create;
  FBrush := TBrush.Create;
  FFont := TFont.Create;
  { a canvas is scaled by its form (a control's is the form's scale): text laid out at its own size would round each
    glyph's advance there and come out narrower than the font is - as the Form Designer draws it }
  FPaint := JPaint.Create(PAINT_ANTI_ALIAS or PAINT_LINEAR_TEXT or PAINT_SUBPIXEL_TEXT);
  if StrokeStyle = nil then
  begin
    StrokeStyle := JPaintStyle.valueOf('STROKE');
    FillStyle := JPaintStyle.valueOf('FILL');
  end;
end;

procedure TCanvas.BeginPaint(C: JCanvas; AScale: Double; AWidth, AHeight: Integer);
begin
  FHandle := C;
  FBitmap := nil;
  FWidth := AWidth;
  FHeight := AHeight;
  FHandle.save;
  FHandle.scale(AScale, AScale);
end;

procedure TCanvas.EndPaint;
begin
  if FHandle <> nil then FHandle.restore;
  FHandle := nil;
end;

procedure TCanvas.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TCanvas.SetPen(Value: TPen);
begin
  FPen.Assign(Value);
end;

procedure TCanvas.SetBrush(Value: TBrush);
begin
  FBrush.Assign(Value);
end;

procedure TCanvas.SetFont(Value: TFont);
begin
  FFont.Assign(Value);
end;

function TCanvas.PenPaint: Boolean;
var
  W: Single;
  D: TSingleDynArray;
begin
  Result := FPen.Style <> psClear;
  if not Result then Exit;
  W := FPen.Width;
  if W < 1 then W := 1;
  FPaint.setStyle(StrokeStyle);
  FPaint.setColor(ColorToArgb(FPen.Color));
  FPaint.setStrokeWidth(W);
  { Windows' dashes and dots, as long as the pen is wide }
  D := nil;
  case FPen.Style of
    psDash:
      begin
        SetLength(D, 2);
        D[0] := 18 * W;
        D[1] := 6 * W;
      end;
    psDot:
      begin
        SetLength(D, 2);
        D[0] := 3 * W;
        D[1] := 3 * W;
      end;
    psDashDot:
      begin
        SetLength(D, 4);
        D[0] := 9 * W;
        D[1] := 6 * W;
        D[2] := 3 * W;
        D[3] := 6 * W;
      end;
    psDashDotDot:
      begin
        SetLength(D, 6);
        D[0] := 9 * W;
        D[1] := 3 * W;
        D[2] := 3 * W;
        D[3] := 3 * W;
        D[4] := 3 * W;
        D[5] := 3 * W;
      end;
  end;
  if Length(D) > 0 then FPaint.setPathEffect(JDashPathEffect.Create(D, 0)) else FPaint.setPathEffect(nil);
end;

procedure TCanvas.FillPaint(Color: TColor);
begin
  FPaint.setStyle(FillStyle);
  FPaint.setColor(ColorToArgb(Color));
  FPaint.setPathEffect(nil);
end;

procedure TCanvas.FontPaint;
begin
  FillPaint(FFont.Color);
  FPaint.setTextSize(FFont.Size * 96 / 72);
  FPaint.setTypeface(FontTypeface(FFont));
  FPaint.setUnderlineText(fsUnderline in FFont.Style);
  FPaint.setStrikeThruText(fsStrikeOut in FFont.Style);
end;

function TCanvas.Inset: Single;
begin
  if FPen.Width < 1 then Result := 0.5 else Result := FPen.Width / 2;
end;

procedure TCanvas.MoveTo(X, Y: Integer);
begin
  FPenPos := Point(X, Y);
end;

procedure TCanvas.LineTo(X, Y: Integer);
begin
  if (FHandle <> nil) and PenPaint then
    FHandle.drawLine(FPenPos.X + 0.5, FPenPos.Y + 0.5, X + 0.5, Y + 0.5, FPaint);
  FPenPos := Point(X, Y);
  Changed;
end;

procedure TCanvas.Rectangle(X1, Y1, X2, Y2: Integer);
var
  H: Single;
begin
  if FHandle = nil then Exit;
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawRect(X1, Y1, X2, Y2, FPaint);
  end;
  if PenPaint then
  begin
    H := Inset;
    FHandle.drawRect(X1 + H, Y1 + H, X2 - H, Y2 - H, FPaint);
  end;
  Changed;
end;

procedure TCanvas.Ellipse(X1, Y1, X2, Y2: Integer);
var
  H: Single;
begin
  if FHandle = nil then Exit;
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawOval(X1, Y1, X2, Y2, FPaint);
  end;
  if PenPaint then
  begin
    H := Inset;
    FHandle.drawOval(X1 + H, Y1 + H, X2 - H, Y2 - H, FPaint);
  end;
  Changed;
end;

procedure TCanvas.RoundRect(X1, Y1, X2, Y2, X3, Y3: Integer);
var
  H: Single;
begin
  if FHandle = nil then Exit;
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawRoundRect(X1, Y1, X2, Y2, X3 / 2, Y3 / 2, FPaint);
  end;
  if PenPaint then
  begin
    H := Inset;
    FHandle.drawRoundRect(X1 + H, Y1 + H, X2 - H, Y2 - H, X3 / 2, Y3 / 2, FPaint);
  end;
  Changed;
end;

{ a path filled with the brush (alternate filling, as Windows' default) and drawn with the pen }
procedure TCanvas.FillAndFrame(P: JPath);
begin
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawPath(P, FPaint);
  end;
  if PenPaint then FHandle.drawPath(P, FPaint);
  Changed;
end;

procedure TCanvas.Polygon(const Points: array of TPoint);
var
  P: JPath;
  I: Integer;
begin
  if (FHandle = nil) or (Length(Points) = 0) then Exit;
  P := JPath.Create;
  P.setFillType(JPathFillType.valueOf('EVEN_ODD'));
  P.moveTo(Points[0].X + 0.5, Points[0].Y + 0.5);
  for I := 1 to High(Points) do P.lineTo(Points[I].X + 0.5, Points[I].Y + 0.5);
  P.close;
  FillAndFrame(P);
end;

procedure TCanvas.Polyline(const Points: array of TPoint);
var
  P: JPath;
  I: Integer;
begin
  if (FHandle = nil) or (Length(Points) = 0) then Exit;
  P := JPath.Create;
  P.moveTo(Points[0].X + 0.5, Points[0].Y + 0.5);
  for I := 1 to High(Points) do P.lineTo(Points[I].X + 0.5, Points[I].Y + 0.5);
  if PenPaint then FHandle.drawPath(P, FPaint);
  FPenPos := Points[High(Points)];
  Changed;
end;

{ the arc of the ellipse in X1, Y1, X2, Y2 counterclockwise from the ray to X3, Y3 to the ray to X4, Y4, as Windows
  draws it, added to P }
procedure TCanvas.ArcPath(P: JPath; X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer; ForceMove: Boolean);
var
  Cx, Cy, A1, A2, D: Double;
begin
  Cx := (X1 + X2) / 2;
  Cy := (Y1 + Y2) / 2;
  A1 := ArcTan2(Y3 - Cy, X3 - Cx) * 180 / Pi;
  A2 := ArcTan2(Y4 - Cy, X4 - Cx) * 180 / Pi;
  D := A1 - A2;
  while D <= 0 do D := D + 360;
  while D > 360 do D := D - 360;
  P.arcTo(X1, Y1, X2, Y2, A1, -D, ForceMove);
end;

procedure TCanvas.Arc(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
var
  P: JPath;
begin
  if FHandle = nil then Exit;
  P := JPath.Create;
  ArcPath(P, X1, Y1, X2, Y2, X3, Y3, X4, Y4, True);
  if PenPaint then FHandle.drawPath(P, FPaint);
  Changed;
end;

procedure TCanvas.Pie(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
var
  P: JPath;
begin
  if FHandle = nil then Exit;
  P := JPath.Create;
  P.moveTo((X1 + X2) / 2, (Y1 + Y2) / 2);
  ArcPath(P, X1, Y1, X2, Y2, X3, Y3, X4, Y4, False);
  P.close;
  FillAndFrame(P);
end;

procedure TCanvas.Chord(X1, Y1, X2, Y2, X3, Y3, X4, Y4: Integer);
var
  P: JPath;
begin
  if FHandle = nil then Exit;
  P := JPath.Create;
  ArcPath(P, X1, Y1, X2, Y2, X3, Y3, X4, Y4, True);
  P.close;
  FillAndFrame(P);
end;

procedure TCanvas.FillRect(const Rect: TRect);
begin
  if (FHandle = nil) or (FBrush.Style = bsClear) then Exit;
  FillPaint(FBrush.Color);
  FHandle.drawRect(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom, FPaint);
  Changed;
end;

{ a frame of one pixel in the brush's colour, as Windows' }
procedure TCanvas.FrameRect(const Rect: TRect);
begin
  if (FHandle = nil) or (FBrush.Style = bsClear) then Exit;
  FPaint.setStyle(StrokeStyle);
  FPaint.setColor(ColorToArgb(FBrush.Color));
  FPaint.setStrokeWidth(1);
  FPaint.setPathEffect(nil);
  FHandle.drawRect(Rect.Left + 0.5, Rect.Top + 0.5, Rect.Right - 0.5, Rect.Bottom - 0.5, FPaint);
  Changed;
end;

function TCanvas.TextWidth(const Text: string): Integer;
begin
  FontPaint;
  Result := Round(FPaint.measureText(Text));
end;

function TCanvas.TextHeight(const Text: string): Integer;
begin
  FontPaint;
  Result := Round(FPaint.descent - FPaint.ascent);
end;

function TCanvas.TextExtent(const Text: string): TSize;
begin
  Result.cx := TextWidth(Text);
  Result.cy := TextHeight(Text);
end;

{ Text with its cell's top left at X, Y, on the brush's colour unless it is bsClear, as Windows' TextOut; the pen then at
  its end }
procedure TCanvas.TextOut(X, Y: Integer; const Text: string);
var
  W, A, H: Single;
begin
  if FHandle = nil then Exit;
  FontPaint;
  W := FPaint.measureText(Text);
  A := FPaint.ascent;
  H := FPaint.descent - A;
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawRect(X, Y, X + W, Y + H, FPaint);
    FontPaint;
  end;
  FHandle.drawText(Text, X, Y - A, FPaint);
  FPenPos := Point(X + Round(W), Y);
  Changed;
end;

{ Text at X, Y inside Rect, cut at its edges; the rectangle filled with the brush first unless it is bsClear }
procedure TCanvas.TextRect(Rect: TRect; X, Y: Integer; const Text: string);
begin
  if FHandle = nil then Exit;
  FHandle.save;
  FHandle.clipRect(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom);
  if FBrush.Style <> bsClear then
  begin
    FillPaint(FBrush.Color);
    FHandle.drawRect(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom, FPaint);
  end;
  FontPaint;
  FHandle.drawText(Text, X, Y - FPaint.ascent, FPaint);
  FHandle.restore;
  Changed;
end;

procedure TCanvas.Draw(X, Y: Integer; Graphic: TGraphic);
begin
  if (Graphic = nil) or Graphic.Empty then Exit;
  StretchDraw(Rect(X, Y, X + Graphic.Width, Y + Graphic.Height), Graphic);
end;

procedure TCanvas.StretchDraw(const Rect: TRect; Graphic: TGraphic);
begin
  if (FHandle = nil) or not (Graphic is TBitmap) or Graphic.Empty then Exit;
  FHandle.drawBitmap(TBitmap(Graphic).Handle, nil, JRect.Create(Rect.Left, Rect.Top, Rect.Right, Rect.Bottom), nil);
  Changed;
end;

{ Source of a bitmap's canvas into Dest (a control's canvas gives nothing to copy) }
procedure TCanvas.CopyRect(const Dest: TRect; Canvas: TCanvas; const Source: TRect);
begin
  if (FHandle = nil) or (Canvas = nil) or (Canvas.FBitmap = nil) then Exit;
  FHandle.drawBitmap(Canvas.FBitmap, JRect.Create(Source.Left, Source.Top, Source.Right, Source.Bottom),
    JRect.Create(Dest.Left, Dest.Top, Dest.Right, Dest.Bottom), nil);
  Changed;
end;

function TCanvas.GetPixel(X, Y: Integer): TColor;
begin
  Result := -1;
  if (FBitmap <> nil) and (X >= 0) and (Y >= 0) and (X < FWidth) and (Y < FHeight) then
    Result := ArgbToColor(FBitmap.getPixel(X, Y));
end;

procedure TCanvas.SetPixel(X, Y: Integer; Value: TColor);
begin
  if FBitmap <> nil then
  begin
    if (X >= 0) and (Y >= 0) and (X < FWidth) and (Y < FHeight) then FBitmap.setPixel(X, Y, ColorToArgb(Value));
  end
  else if FHandle <> nil then
  begin
    FillPaint(Value);
    FHandle.drawRect(X, Y, X + 1, Y + 1, FPaint);
  end
  else
    Exit;
  Changed;
end;

function TCanvas.GetClipRect: TRect;
begin
  Result := Rect(0, 0, FWidth, FHeight);
end;

{ ---- TGraphic, TBitmap, TPicture ---- }

procedure TGraphic.Changed(Sender: TObject);
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGraphic.GetEmpty: Boolean;
begin
  Result := True;
end;

function TGraphic.GetWidth: Integer;
begin
  Result := 0;
end;

function TGraphic.GetHeight: Integer;
begin
  Result := 0;
end;

procedure TGraphic.SetWidth(Value: Integer);
begin
end;

procedure TGraphic.SetHeight(Value: Integer);
begin
end;

procedure TGraphic.LoadFromFile(const FileName: string);
begin
end;

function TBitmap.GetEmpty: Boolean;
begin
  Result := FHandle = nil;
end;

function TBitmap.GetWidth: Integer;
begin
  if FHandle = nil then Result := FWidth else Result := FHandle.getWidth;
end;

function TBitmap.GetHeight: Integer;
begin
  if FHandle = nil then Result := FHeight else Result := FHandle.getHeight;
end;

procedure TBitmap.SetWidth(Value: Integer);
begin
  SetSize(Value, Height);
end;

procedure TBitmap.SetHeight(Value: Integer);
begin
  SetSize(Width, Value);
end;

procedure TBitmap.SetSize(AWidth, AHeight: Integer);
var
  B: JBitmap;
  C: JCanvas;
begin
  if (AWidth = Width) and (AHeight = Height) and ((FHandle <> nil) or (AWidth <= 0) or (AHeight <= 0)) then Exit;
  FWidth := AWidth;
  FHeight := AHeight;
  if (AWidth <= 0) or (AHeight <= 0) then
  begin
    if FHandle <> nil then SetHandle(nil);
    Exit;
  end;
  B := JBitmap.createBitmap(AWidth, AHeight, BitmapConfig);
  B.eraseColor(ColorToArgb(clWhite));
  if FHandle <> nil then
  begin
    C := JCanvas.Create(B);
    C.drawBitmap(FHandle, nil, JRect.Create(0, 0, FHandle.getWidth, FHandle.getHeight), nil);
  end;
  SetHandle(B);
end;

procedure TBitmap.SetHandle(Value: JBitmap);
begin
  FHandle := Value;
  if Value <> nil then
  begin
    FWidth := Value.getWidth;
    FHeight := Value.getHeight;
  end;
  if FCanvas <> nil then
  begin
    FCanvas.FBitmap := nil;
    FCanvas.FHandle := nil;
  end;
  Changed(Self);
end;

{ the canvas on the bitmap - a copy of it that can change first, when it was read from a file }
function TBitmap.GetCanvas: TCanvas;
begin
  if FCanvas = nil then
  begin
    FCanvas := TCanvas.Create;
    FCanvas.OnChange := CanvasChanged;
  end;
  if (FHandle <> nil) and (FCanvas.FBitmap <> FHandle) then
  begin
    if not FHandle.isMutable then FHandle := FHandle.copy(BitmapConfig, True);
    FCanvas.FBitmap := FHandle;
    FCanvas.FHandle := JCanvas.Create(FHandle);
    FCanvas.FWidth := FHandle.getWidth;
    FCanvas.FHeight := FHandle.getHeight;
  end;
  Result := FCanvas;
end;

procedure TBitmap.CanvasChanged(Sender: TObject);
begin
  Changed(Self);
end;

procedure TBitmap.Assign(Source: TPersistent);
begin
  if Source is TBitmap then
  begin
    if TBitmap(Source).FHandle <> nil then SetHandle(TBitmap(Source).FHandle.copy(BitmapConfig, True))
    else SetSize(TBitmap(Source).FWidth, TBitmap(Source).FHeight);
  end
  else if Source is TPicture then
    Assign(TPicture(Source).Graphic)
  else if Source = nil then
    SetSize(0, 0)
  else
    inherited Assign(Source);
end;

procedure TBitmap.LoadFromFile(const FileName: string);
var
  B: JBitmap;
begin
  B := JBitmapFactory.decodeFile(ExpandFileName(FileName));
  if B = nil then raise EInvalidGraphic.CreateFmt('The picture %s cannot be read', [FileName]);
  SetHandle(B);
end;

procedure TBitmap.LoadFromStream(Stream: TStream);
var
  B: TBytes;
  N: Integer;
  J: JBitmap;
begin
  N := Stream.Size - Stream.Position;
  SetLength(B, N);
  if N > 0 then N := Stream.Read(B[0], N);
  J := JBitmapFactory.decodeByteArray(B, 0, N);
  if J = nil then raise EInvalidGraphic.Create('Bitmap image is not valid');
  SetHandle(J);
end;

procedure TBitmap.SaveToStream(Stream: TStream);
var
  S: JByteArrayOutputStream;
  B: TBytes;
begin
  if FHandle = nil then Exit;
  S := JByteArrayOutputStream.Create;
  FHandle.compress(JBitmapCompressFormat.valueOf('PNG'), 100, S);
  B := S.toByteArray;
  if Length(B) > 0 then Stream.Write(B[0], Length(B));
end;

procedure TBitmap.SaveToFile(const FileName: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    SaveToStream(F);
  finally
    F.Free;
  end;
end;

procedure TBitmap.LoadFromAsset(const Name: string);
var
  S: JInputStream;
  B: JBitmap;
begin
  S := AndroidActivity.getAssets.open(Name);
  try
    B := JBitmapFactory.decodeStream(S);
  finally
    S.close;
  end;
  if B = nil then raise EInvalidGraphic.CreateFmt('The picture %s cannot be read', [Name]);
  SetHandle(B);
end;

procedure TPicture.GraphicChanged(Sender: TObject);
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TPicture.SetGraphic(Value: TGraphic);
begin
  if Value = nil then
  begin
    FGraphic := nil;
    GraphicChanged(Self);
  end
  else
    Bitmap.Assign(Value);
end;

function TPicture.GetBitmap: TBitmap;
begin
  if not (FGraphic is TBitmap) then
  begin
    FGraphic := TBitmap.Create;
    FGraphic.OnChange := GraphicChanged;
  end;
  Result := TBitmap(FGraphic);
end;

procedure TPicture.SetBitmap(Value: TBitmap);
begin
  Bitmap.Assign(Value);
end;

function TPicture.GetWidth: Integer;
begin
  if FGraphic = nil then Result := 0 else Result := FGraphic.Width;
end;

function TPicture.GetHeight: Integer;
begin
  if FGraphic = nil then Result := 0 else Result := FGraphic.Height;
end;

procedure TPicture.LoadFromAsset(const Name: string);
begin
  Bitmap.LoadFromAsset(Name);
end;

procedure TPicture.LoadFromFile(const FileName: string);
begin
  Bitmap.LoadFromFile(FileName);
end;

procedure TPicture.Assign(Source: TPersistent);
begin
  if Source is TPicture then SetGraphic(TPicture(Source).FGraphic)
  else if (Source = nil) or (Source is TGraphic) then SetGraphic(TGraphic(Source))
  else inherited Assign(Source);
end;

end.
