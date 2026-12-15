{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit Buttons;

{ D6 Studio's Buttons for Android programs: Delphi 7's TSpeedButton and TBitBtn with the VCL's properties and events.
  A speed button is Material's outlined button with a field's corners - its frame gone when Flat, Material's secondary
  container while it is Down (GroupIndex, AllowAllUp as the VCL's) -, its glyph and caption side by side in its middle
  as the VCL lays them out (Layout, Margin, Spacing). A bitmap button is a TButton - Material's filled button - with
  its glyph beside its caption: the glyph of the program's form (the colour of its bottom left pixel transparent, as
  the VCL's), or for a Kind Material's icon of it in the button's text colour, the kind's caption and ModalResult. }

interface

uses
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, AndroidApi, MaterialRoles;

type
  TButtonLayout = (blGlyphLeft, blGlyphRight, blGlyphTop, blGlyphBottom);
  TButtonState = (bsUp, bsDisabled, bsDown, bsExclusive);
  TButtonStyle = (bsAutoDetect, bsWin31, bsNew);
  TNumGlyphs = 1..4;
  TBitBtnKind = (bkCustom, bkOK, bkCancel, bkHelp, bkYes, bkNo, bkClose, bkAbort, bkRetry, bkIgnore, bkAll);

  TSpeedButton = class(TDrawnControl)
  private
    FGroupIndex: Integer;
    FAllowAllUp, FFlat, FTransparent: Boolean;
    FGlyph: TBitmap;
    FImage: JBitmap;               // the glyph shown, its transparent colour taken out
    FNumGlyphs: TNumGlyphs;
    FLayout: TButtonLayout;
    FMargin, FSpacing: Integer;
    procedure GlyphChanged(Sender: TObject);
    procedure SetGlyph(Value: TBitmap);
    procedure SetDown(Value: Boolean);
  protected
    { a button without a glyph may show Material's icon Mark (a navigator's): HasMark }
    FMark: TMarkKind;
    FHasMark: Boolean;
    FDown: Boolean;
    { the caption it shows (a tool bar's buttons without ShowCaptions: none) }
    function ShownCaption: string; virtual;
    { the part of the button the glyph and the caption are laid out in: all of it }
    function ContentRect: TRect; virtual;
  private
    procedure SetFlat(Value: Boolean);
    procedure SetNumGlyphs(Value: TNumGlyphs);
    procedure SetLayout(Value: TButtonLayout);
  protected
    procedure UpdateView; override;
    procedure Paint; override;
    function NeedsClicks: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    { as the VCL's: a button of a group goes down, and up again only with AllowAllUp; then OnClick }
    procedure Click; override;
    property GroupIndex: Integer read FGroupIndex write FGroupIndex;
    property Down: Boolean read FDown write SetDown;
    property AllowAllUp: Boolean read FAllowAllUp write FAllowAllUp;
    property Flat: Boolean read FFlat write SetFlat;
    property Transparent: Boolean read FTransparent write FTransparent;
    property Glyph: TBitmap read FGlyph write SetGlyph;
    property NumGlyphs: TNumGlyphs read FNumGlyphs write SetNumGlyphs;
    property Layout: TButtonLayout read FLayout write SetLayout;
    property Margin: Integer read FMargin write FMargin;
    property Spacing: Integer read FSpacing write FSpacing;
  end;

  TBitBtn = class(TButton)
  private
    FKind: TBitBtnKind;
    FGlyph: TBitmap;
    FImage: JBitmap;
    FNumGlyphs: TNumGlyphs;
    FLayout: TButtonLayout;
    FMargin, FSpacing: Integer;
    FStyle: TButtonStyle;
    procedure GlyphChanged(Sender: TObject);
    procedure SetGlyph(Value: TBitmap);
    procedure SetKind(Value: TBitBtnKind);
    procedure SetNumGlyphs(Value: TNumGlyphs);
  protected
    procedure UpdateView; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Kind: TBitBtnKind read FKind write SetKind;
    property Glyph: TBitmap read FGlyph write SetGlyph;
    property NumGlyphs: TNumGlyphs read FNumGlyphs write SetNumGlyphs;
    property Layout: TButtonLayout read FLayout write FLayout;
    property Margin: Integer read FMargin write FMargin;
    property Spacing: Integer read FSpacing write FSpacing;
    property Style: TButtonStyle read FStyle write FStyle;
  end;

implementation

uses
  Menus;

const
  { a kind's glyph: the VCL's are 18 x 18 }
  KindGlyph = 18;
  KindCaptions: array[TBitBtnKind] of string = ('', 'OK', 'Cancel', '&Help', '&Yes', '&No', '&Close', 'Abort',
    '&Retry', '&Ignore', '&All');
  KindResults: array[TBitBtnKind] of Integer = (mrNone, mrOk, mrCancel, mrNone, mrYes, mrNo, mrNone, mrAbort, mrRetry,
    mrIgnore, mrAll);
  KindMarks: array[TBitBtnKind] of TMarkKind = (mkBitmap, mkTick, mkCross, mkQuestion, mkTick, mkCross, mkCross,
    mkCross, mkRetry, mkSkip, mkTicks);

{ glyph Index of Glyph's NumGlyphs side by side, its colour of the bottom left pixel transparent, as the VCL draws a
  glyph (nil: none) }
function GlyphImage(Glyph: TBitmap; NumGlyphs, Index: Integer): JBitmap;
var
  Src: JBitmap;
  W, H: Integer;
begin
  Result := nil;
  if (Glyph = nil) or Glyph.Empty then Exit;
  Src := Glyph.Handle;
  if Src = nil then Exit;
  if NumGlyphs < 1 then NumGlyphs := 1;
  if Index >= NumGlyphs then Index := 0;
  W := Src.getWidth div NumGlyphs;
  H := Src.getHeight;
  if (W <= 0) or (H <= 0) then Exit;
  Result := KeyedImage(Src, Index * W, 0, W, H, Src.getPixel(0, H - 1));
end;

{ A's colour at Percent of the way from B, opaque: a faded text on a ground without alpha }
function Blend(A, B, Percent: Integer): TColor;
var
  I, Ca, Cb: Integer;
begin
  Result := 0;
  for I := 0 to 2 do
  begin
    Ca := (A shr (I * 8)) and 255;
    Cb := (B shr (I * 8)) and 255;
    Result := Result or (((Cb + (Ca - Cb) * Percent div 100) and 255) shl (I * 8));
  end;
end;

{ ---- TSpeedButton ---- }

constructor TSpeedButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 23;
  Height := 22;
  FGlyph := TBitmap.Create;
  FGlyph.OnChange := GlyphChanged;
  FNumGlyphs := 1;
  FMargin := -1;
  FSpacing := 4;
  FTransparent := True;
end;

procedure TSpeedButton.GlyphChanged(Sender: TObject);
begin
  FImage := nil;
  UpdateView;
end;

procedure TSpeedButton.SetGlyph(Value: TBitmap);
begin
  FGlyph.Assign(Value);
  GlyphChanged(Self);
end;

procedure TSpeedButton.SetNumGlyphs(Value: TNumGlyphs);
begin
  FNumGlyphs := Value;
  GlyphChanged(Self);
end;

procedure TSpeedButton.SetLayout(Value: TButtonLayout);
begin
  FLayout := Value;
  Changed;
end;

procedure TSpeedButton.SetFlat(Value: Boolean);
begin
  FFlat := Value;
  UpdateView;
end;

{ as the VCL's: only a button of a group stays down; the others of its group in the parent go up }
procedure TSpeedButton.SetDown(Value: Boolean);
var
  I: Integer;
  C: TControl;
begin
  if FGroupIndex = 0 then Value := False;
  if Value = FDown then Exit;
  if Value and (Parent <> nil) then
    for I := 0 to Parent.ControlCount - 1 do
    begin
      C := Parent.Controls[I];
      if (C <> Self) and (C is TSpeedButton) and (TSpeedButton(C).FGroupIndex = FGroupIndex) and TSpeedButton(C).FDown then
      begin
        TSpeedButton(C).FDown := False;
        TSpeedButton(C).UpdateView;
      end;
    end;
  FDown := Value;
  UpdateView;
end;

function TSpeedButton.ShownCaption: string;
begin
  Result := StripHotkey(Caption);
end;

function TSpeedButton.ContentRect: TRect;
begin
  Result := Rect(0, 0, Width, Height);
end;

function TSpeedButton.NeedsClicks: Boolean;
begin
  Result := True;
end;

procedure TSpeedButton.Click;
begin
  if FGroupIndex <> 0 then
    if FDown then
    begin
      if FAllowAllUp then Down := False;
    end
    else
      Down := True;
  inherited Click;
end;

{ the outlined frame - none when Flat and up -, Material's secondary container while down, a ripple when pressed }
procedure TSpeedButton.UpdateView;
var
  Fill, Stroke: Integer;
begin
  inherited UpdateView;
  if View = nil then Exit;
  Fill := 0;
  Stroke := 0;
  if Enabled then
  begin
    if FDown then Fill := ThemeColor(trSecondaryContainer);
    if not FFlat or FDown then Stroke := ThemeColor(trOutline);
    View.setBackground(Pressable(RoundBox(Self, Fill, Stroke, 1, FieldRadius), Faded(ThemeColor(trOnSurface), 12)));
  end
  else
  begin
    if not FFlat then Stroke := Faded(ThemeColor(trOnSurface), 12);
    View.setBackground(RoundBox(Self, 0, Stroke, 1, FieldRadius));
  end;
  Invalidate;
end;

{ the glyph and the caption as the VCL places them: side by side (or one over the other) Spacing apart, the two in the
  middle (Margin -1) or Margin from the glyph's side; the caption in the font's colour - a disabled one's faded }
procedure TSpeedButton.Paint;
var
  Text: string;
  GW, GH, TW, TH, Sp, CW, CH, GX, GY, TX, TY, W, H: Integer;
  Mark: TMarkDrawable;
  R: TRect;
begin
  Text := ShownCaption;
  R := ContentRect;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  if FImage = nil then FImage := GlyphImage(FGlyph, FNumGlyphs, 0);
  GW := 0;
  GH := 0;
  if FImage <> nil then
  begin
    GW := FGlyph.Width div FNumGlyphs;
    GH := FGlyph.Height;
  end;
  TW := 0;
  TH := 0;
  if Text <> '' then
  begin
    TW := Canvas.TextWidth(Text);
    TH := Canvas.TextHeight(Text);
  end;
  if (GW > 0) and (TW > 0) then Sp := FSpacing else Sp := 0;
  if FLayout in [blGlyphLeft, blGlyphRight] then
  begin
    CW := GW + Sp + TW;
    if FMargin < 0 then GX := R.Left + (W - CW) div 2 else GX := R.Left + FMargin;
    GY := R.Top + (H - GH) div 2;
    TY := R.Top + (H - TH) div 2;
    if FLayout = blGlyphLeft then TX := GX + GW + Sp
    else
    begin
      TX := GX;
      GX := TX + TW + Sp;
    end;
  end
  else
  begin
    CH := GH + Sp + TH;
    if FMargin < 0 then GY := R.Top + (H - CH) div 2 else GY := R.Top + FMargin;
    GX := R.Left + (W - GW) div 2;
    TX := R.Left + (W - TW) div 2;
    if FLayout = blGlyphTop then TY := GY + GH + Sp
    else
    begin
      TY := GY;
      GY := TY + TH + Sp;
    end;
  end;
  if (FImage = nil) and FHasMark then
  begin
    { the icon in the middle, as tall as the font's line and the button allow, in the text's colour }
    GH := H - 6;
    if GH > 18 then GH := 18;
    Mark := TMarkDrawable.Create;
    Mark.Kind := FMark;
    if Enabled then Mark.Accent := ColorToArgb(Font.Color) else Mark.Accent := Faded(ColorToArgb(Font.Color), 38);
    Mark.setBounds(R.Left + (W - GH) div 2, R.Top + (H - GH) div 2, R.Left + (W - GH) div 2 + GH, R.Top + (H - GH) div 2 + GH);
    Mark.draw(Canvas.Handle);
  end;
  if FImage <> nil then
  begin
    Mark := TMarkDrawable.Create;
    Mark.Kind := mkBitmap;
    Mark.Bitmap := FImage;
    if Enabled then Mark.Accent := -1 else Mark.Accent := Faded(-1, 38);
    Mark.setBounds(GX, GY, GX + GW, GY + GH);
    Mark.draw(Canvas.Handle);
  end;
  if Text = '' then Exit;
  Canvas.Brush.Style := bsClear;
  if not Enabled then
    Canvas.Font.Color := ArgbToColor(Blend(ColorToArgb(Font.Color), ColorToArgb(Parent.Color), 38));
  Canvas.TextOut(TX, TY, Text);
end;

{ ---- TBitBtn ---- }

constructor TBitBtn.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGlyph := TBitmap.Create;
  FGlyph.OnChange := GlyphChanged;
  FNumGlyphs := 1;
  FMargin := -1;
  FSpacing := 4;
end;

procedure TBitBtn.GlyphChanged(Sender: TObject);
begin
  FImage := nil;
  UpdateView;
end;

procedure TBitBtn.SetGlyph(Value: TBitmap);
begin
  FGlyph.Assign(Value);
  GlyphChanged(Self);
end;

procedure TBitBtn.SetNumGlyphs(Value: TNumGlyphs);
begin
  FNumGlyphs := Value;
  GlyphChanged(Self);
end;

{ as the VCL's: a kind's caption - unless the button has its own -, ModalResult, Default and Cancel }
procedure TBitBtn.SetKind(Value: TBitBtnKind);
begin
  if Value <> bkCustom then
  begin
    Default := Value in [bkOK, bkYes];
    Cancel := Value in [bkCancel, bkNo];
    if (Caption = '') or (Caption = KindCaptions[FKind]) then Caption := KindCaptions[Value];
    ModalResult := KindResults[Value];
  end;
  FKind := Value;
  UpdateView;
end;

{ the glyph - a kind's icon in the text's colour, else the form's - left of the caption, the two in the middle }
procedure TBitBtn.UpdateView;
var
  TV: JTextView;
  Mark: TMarkDrawable;
  GW, GH, Sp, TW, Pad: Integer;
begin
  inherited UpdateView;
  if View = nil then Exit;
  TV := JTextView(View);
  Mark := nil;
  GW := 0;
  GH := 0;
  if (FKind = bkCustom) and not FGlyph.Empty then
  begin
    if FImage = nil then FImage := GlyphImage(FGlyph, FNumGlyphs, 0);
    if FImage <> nil then
    begin
      Mark := TMarkDrawable.Create;
      Mark.Kind := mkBitmap;
      Mark.Bitmap := FImage;
      if Enabled then Mark.Accent := -1 else Mark.Accent := Faded(-1, 38);
      GW := FGlyph.Width div FNumGlyphs;
      GH := FGlyph.Height;
    end;
  end
  else if FKind <> bkCustom then
  begin
    Mark := TMarkDrawable.Create;
    Mark.Kind := KindMarks[FKind];
    if Enabled then Mark.Accent := ThemeColor(trOnPrimary) else Mark.Accent := Faded(ThemeColor(trOnSurface), 38);
    GW := KindGlyph;
    GH := KindGlyph;
  end;
  if Mark = nil then
  begin
    TV.setCompoundDrawables(nil, nil, nil, nil);
    Exit;
  end;
  Mark.setBounds(0, 0, Px(GW), Px(GH));
  if TextOf <> '' then Sp := Px(FSpacing) else Sp := 0;
  TW := Round(TV.getPaint.measureText(TextOf));
  Pad := (Px(Width) - Px(GW) - Sp - TW) div 2;
  if FMargin >= 0 then Pad := Px(FMargin);
  if Pad < 0 then Pad := 0;
  TV.setCompoundDrawables(Mark, nil, nil, nil);
  TV.setCompoundDrawablePadding(Sp);
  TV.setGravity(GRAVITY_LEFT_CENTER);
  TV.setPadding(Pad, 0, 0, 0);
end;

end.
