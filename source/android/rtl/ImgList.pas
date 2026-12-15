{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit ImgList;

{ D6 Studio's ImgList for Android programs: Delphi 7's TCustomImageList - images of Width x Height side by side in one
  bitmap, transparent where the VCL's mask is. A form's image list comes from the APK as the form compiler wrote it (a
  PNG of the images in a row, LoadFromAsset); Draw puts one on a canvas, GetBitmap into a bitmap - a speed button's
  Glyph -, Add and AddMasked add one. Controls declares TImageList on it, as the VCL does. }

interface

uses
  Types, Classes, Graphics, AndroidApi;

type
  TImageIndex = type Integer;
  TDrawingStyle = (dsFocus, dsSelected, dsNormal, dsTransparent);
  TImageType = (itImage, itMask);

  TCustomImageList = class(TComponent)
  private
    FWidth, FHeight, FCount, FAllocBy: Integer;
    FStrip: JBitmap;
    FBkColor, FBlendColor: TColor;
    FMasked: Boolean;
    FDrawingStyle: TDrawingStyle;
    FImageType: TImageType;
    FOnChange: TNotifyEvent;
    procedure SetWidth(Value: Integer);
    procedure SetHeight(Value: Integer);
    { Image's W x H from X, Y the next image (Key: a colour made transparent, 0: none) }
    function Append(Image: JBitmap; Key: Integer): Integer;
    procedure Change;
  public
    constructor Create(AOwner: TComponent); override;
    function Add(Image, Mask: TBitmap): Integer;
    function AddMasked(Image: TBitmap; MaskColor: TColor): Integer;
    procedure Clear;
    { image Index at X, Y of Canvas, a disabled one at Material's 38 % }
    procedure Draw(Canvas: TCanvas; X, Y, Index: Integer; Enabled: Boolean = True);
    { Image made image Index }
    procedure GetBitmap(Index: Integer; Image: TBitmap);
    { the images of a form's list: Width-wide images in a row, in the APK }
    procedure LoadFromAsset(const Name: string);
    property Count: Integer read FCount;
    property Width: Integer read FWidth write SetWidth;
    property Height: Integer read FHeight write SetHeight;
    property AllocBy: Integer read FAllocBy write FAllocBy;
    property BkColor: TColor read FBkColor write FBkColor;
    property BlendColor: TColor read FBlendColor write FBlendColor;
    property Masked: Boolean read FMasked write FMasked;
    property DrawingStyle: TDrawingStyle read FDrawingStyle write FDrawingStyle;
    property ImageType: TImageType read FImageType write FImageType;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

constructor TCustomImageList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FWidth := 16;
  FHeight := 16;
  FAllocBy := 4;
  FBkColor := clNone;
  FBlendColor := clNone;
  FMasked := True;
  FDrawingStyle := dsNormal;
end;

procedure TCustomImageList.Change;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ as the VCL's: a new size empties the list }
procedure TCustomImageList.SetWidth(Value: Integer);
begin
  if Value = FWidth then Exit;
  FWidth := Value;
  Clear;
end;

procedure TCustomImageList.SetHeight(Value: Integer);
begin
  if Value = FHeight then Exit;
  FHeight := Value;
  Clear;
end;

procedure TCustomImageList.Clear;
begin
  FStrip := nil;
  FCount := 0;
  Change;
end;

function TCustomImageList.Append(Image: JBitmap; Key: Integer): Integer;
var
  B, Img: JBitmap;
  C: JCanvas;
begin
  Result := -1;
  if Image = nil then Exit;
  if Key <> 0 then Img := KeyedImage(Image, 0, 0, Image.getWidth, Image.getHeight, Key) else Img := Image;
  B := JBitmap.createBitmap((FCount + 1) * FWidth, FHeight, JBitmapConfig.valueOf('ARGB_8888'));
  C := JCanvas.Create(B);
  if FStrip <> nil then C.drawBitmap(FStrip, nil, JRect.Create(0, 0, FCount * FWidth, FHeight), nil);
  C.drawBitmap(Img, nil, JRect.Create(FCount * FWidth, 0, (FCount + 1) * FWidth, FHeight), nil);
  FStrip := B;
  Result := FCount;
  Inc(FCount);
  Change;
end;

function TCustomImageList.Add(Image, Mask: TBitmap): Integer;
begin
  if (Image = nil) or Image.Empty then Result := -1 else Result := Append(Image.Handle, 0);
end;

function TCustomImageList.AddMasked(Image: TBitmap; MaskColor: TColor): Integer;
begin
  if (Image = nil) or Image.Empty then Result := -1 else Result := Append(Image.Handle, ColorToArgb(MaskColor));
end;

procedure TCustomImageList.Draw(Canvas: TCanvas; X, Y, Index: Integer; Enabled: Boolean);
var
  P: JPaint;
begin
  if (FStrip = nil) or (Index < 0) or (Index >= FCount) or (Canvas.Handle = nil) then Exit;
  P := JPaint.Create(0);
  P.setFilterBitmap(True);
  if not Enabled then P.setAlpha(97);
  Canvas.Handle.drawBitmap(FStrip, JRect.Create(Index * FWidth, 0, (Index + 1) * FWidth, FHeight),
    JRect.Create(X, Y, X + FWidth, Y + FHeight), P);
end;

procedure TCustomImageList.GetBitmap(Index: Integer; Image: TBitmap);
var
  B: JBitmap;
begin
  if (Image = nil) or (FStrip = nil) or (Index < 0) or (Index >= FCount) then Exit;
  B := JBitmap.createBitmap(FWidth, FHeight, JBitmapConfig.valueOf('ARGB_8888'));
  JCanvas.Create(B).drawBitmap(FStrip, JRect.Create(Index * FWidth, 0, (Index + 1) * FWidth, FHeight),
    JRect.Create(0, 0, FWidth, FHeight), nil);
  Image.Handle := B;
end;

procedure TCustomImageList.LoadFromAsset(const Name: string);
var
  B: TBitmap;
begin
  B := TBitmap.Create;
  try
    B.LoadFromAsset(Name);
    FStrip := B.Handle;
  finally
    B.Free;
  end;
  if (FStrip = nil) or (FWidth <= 0) then FCount := 0 else FCount := FStrip.getWidth div FWidth;
  Change;
end;

end.
