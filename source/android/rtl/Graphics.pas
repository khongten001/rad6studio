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
  theme draws them), TFont (its size and colour) and TPicture (an Android bitmap: the form's pictures are the APK's
  assets, LoadFromAsset; a file's, LoadFromFile). }

interface

uses
  Classes, SysUtils, AndroidApi;

type
  TColor = Integer;

  TFont = class(TPersistent)
  private
    FSize: Integer;
    FColor: TColor;
    FName: string;
    FOnChange: TNotifyEvent;
    procedure SetSize(Value: Integer);
    procedure SetHeight(Value: Integer);
    function GetHeight: Integer;
    procedure SetColor(Value: TColor);
  public
    constructor Create;
    { another font's size, colour and name, without OnChange }
    procedure Assign(Source: TPersistent); override;
    property Size: Integer read FSize write SetSize;
    property Height: Integer read GetHeight write SetHeight;
    property Color: TColor read FColor write SetColor;
    property Name: string read FName write FName;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  EInvalidGraphic = class(Exception);

  TPicture = class(TPersistent)
  private
    FBitmap: JBitmap;
    FOnChange: TNotifyEvent;
    procedure SetBitmap(Value: JBitmap);
    function GetWidth: Integer;
    function GetHeight: Integer;
  public
    { a picture the program's APK carries under assets/ }
    procedure LoadFromAsset(const Name: string);
    { a BMP, PNG, JPEG, GIF or WebP file; a name without a folder in the program's files folder }
    procedure LoadFromFile(const FileName: string);
    procedure Assign(Source: TPersistent); override;
    property Bitmap: JBitmap read FBitmap write SetBitmap;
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

{ a TColor as Android's 0xAARRGGBB }
function ColorToArgb(Color: TColor): Integer;

implementation

function ColorToArgb(Color: TColor): Integer;
begin
  if Color < 0 then
    case Color and $FF of
      5, 14, 9: Color := $FFFFFF;            // window, highlight text, ...
      8, 18, 7, 19: Color := $000000;        // window text, button text, menu text
      15, 4, 22: Color := $F0F0F0;           // button face, menu
      13: Color := $D77800;                  // highlight
      17: Color := $6D6D6D;                  // grey text
    else
      Color := $F0F0F0;
    end;
  Result := $FF000000 or ((Color and $FF) shl 16) or (Color and $FF00) or ((Color shr 16) and $FF);
end;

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

procedure TPicture.SetBitmap(Value: JBitmap);
begin
  FBitmap := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TPicture.GetWidth: Integer;
begin
  if FBitmap = nil then Result := 0 else Result := FBitmap.getWidth;
end;

function TPicture.GetHeight: Integer;
begin
  if FBitmap = nil then Result := 0 else Result := FBitmap.getHeight;
end;

procedure TPicture.LoadFromAsset(const Name: string);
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
  Bitmap := B;
end;

procedure TPicture.LoadFromFile(const FileName: string);
var
  B: JBitmap;
begin
  B := JBitmapFactory.decodeFile(ExpandFileName(FileName));
  if B = nil then raise EInvalidGraphic.CreateFmt('The picture %s cannot be read', [FileName]);
  Bitmap := B;
end;

procedure TPicture.Assign(Source: TPersistent);
begin
  if Source is TPicture then Bitmap := TPicture(Source).FBitmap
  else inherited Assign(Source);
end;

procedure TFont.SetColor(Value: TColor);
begin
  FColor := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

end.
