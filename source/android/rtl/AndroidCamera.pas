{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}
unit AndroidCamera;

{ D6 Studio - photos for Android programs: one taken with the device's camera app (TakePhoto; the photo kept in the
  device's Pictures too) or picked from its photos (PickPhoto), into a TBitmap, turned upright and scaled down to
  PhotoMaxSize pixels on its longer side as it is read. The program waits for the user meanwhile, the screen going
  on. A program that names android.permission.CAMERA itself must have the user's leave for it before TakePhoto. }

{ Android 9 and older keep the camera's photo in the device's pictures only with this one (asked by TakePhoto) }
{$PERMISSION 'android.permission.WRITE_EXTERNAL_STORAGE'}

interface

uses
  SysUtils, Classes, Graphics, AndroidApi;

var
  { the longer side of a photo read, in pixels, at most }
  PhotoMaxSize: Integer = 2048;

{ a photo taken with the camera app into Bitmap; False: none (cancelled, no camera) }
function TakePhoto(Bitmap: TBitmap): Boolean;
{ a photo picked from the device's into Bitmap; False: none }
function PickPhoto(Bitmap: TBitmap): Boolean;
{ the picture Uri names (a content: or file: address) into Bitmap, upright, scaled down to PhotoMaxSize; False: none }
function LoadPhoto(Uri: JUri; Bitmap: TBitmap): Boolean;

implementation

uses
  Forms, AndroidDevice;

type
  {$JAVA 'android/media/ExifInterface'}
  JExifInterface = class(JObject)
  public
    constructor Create(S: JInputStream);
    function getAttributeInt(Tag: string; DefaultValue: Integer): Integer;
  end;

const
  { Intent's FLAG_GRANT_READ_URI_PERMISSION and FLAG_GRANT_WRITE_URI_PERMISSION }
  GrantUri = 1 or 2;
  Images = 'content://media/external/images/media';

{ the picture's orientation in degrees from its EXIF (a camera's photo is saved as the sensor sees it) }
function PhotoRotation(Uri: JUri): Integer;
var
  S: JInputStream;
begin
  Result := 0;
  try
    S := AndroidActivity.getContentResolver.openInputStream(Uri);
    try
      case JExifInterface.Create(S).getAttributeInt('Orientation', 1) of
        3: Result := 180;
        6: Result := 90;
        8: Result := 270;
      end;
    finally
      S.close;
    end;
  except
    on E: JThrowable do Result := 0;
  end;
end;

function LoadPhoto(Uri: JUri; Bitmap: TBitmap): Boolean;
var
  R: JContentResolver;
  S: JInputStream;
  O: JBitmapFactoryOptions;
  B: JBitmap;
  M: JMatrix;
  Sample, Degrees: Integer;
begin
  Result := False;
  if Uri = nil then Exit;
  R := AndroidActivity.getContentResolver;
  try
    { the size first, then every Sample-th pixel: a camera's photo has millions }
    O := JBitmapFactoryOptions.Create;
    O.inJustDecodeBounds := True;
    S := R.openInputStream(Uri);
    try
      JBitmapFactory.decodeStream(S, nil, O);
    finally
      S.close;
    end;
    Sample := 1;
    while (O.outWidth div Sample > PhotoMaxSize) or (O.outHeight div Sample > PhotoMaxSize) do Sample := Sample * 2;
    O := JBitmapFactoryOptions.Create;
    O.inSampleSize := Sample;
    S := R.openInputStream(Uri);
    try
      B := JBitmapFactory.decodeStream(S, nil, O);
    finally
      S.close;
    end;
  except
    on E: JThrowable do Exit;
  end;
  if B = nil then Exit;
  Degrees := PhotoRotation(Uri);
  if Degrees <> 0 then
  begin
    M := JMatrix.Create;
    M.postRotate(Degrees);
    B := JBitmap.createBitmap(B, 0, 0, B.getWidth, B.getHeight, M, True);
  end;
  Bitmap.Handle := B;
  Result := True;
end;

function TakePhoto(Bitmap: TBitmap): Boolean;
var
  V: JContentValues;
  Uri: JUri;
  I, Data: JIntent;
  Code: Integer;
begin
  Result := False;
  if (ApiLevel < 29) and not RequestPermission('android.permission.WRITE_EXTERNAL_STORAGE') then Exit;
  V := JContentValues.Create;
  V.put('_display_name', 'IMG_' + FormatDateTime('yyyymmdd_hhnnss', Now) + '.jpg');
  V.put('mime_type', 'image/jpeg');
  if ApiLevel >= 29 then V.put('relative_path', 'Pictures');
  try
    Uri := AndroidActivity.getContentResolver.insert(JUri.parse(Images), V);
  except
    on E: JThrowable do Exit;
  end;
  if Uri = nil then Exit;
  I := JIntent.Create('android.media.action.IMAGE_CAPTURE');
  I.putExtra('output', Uri);
  I.addFlags(GrantUri);
  Code := StartActivityAndWait(I, Data);
  if Code = RESULT_OK then Result := LoadPhoto(Uri, Bitmap);
  { a photo not taken leaves no empty entry in the pictures }
  if not Result then
  try
    AndroidActivity.getContentResolver.delete(Uri, nil, nil);
  except
    { an entry the camera app removed itself }
    on E: JThrowable do Exit;
  end;
end;

function PickPhoto(Bitmap: TBitmap): Boolean;
var
  I, Data: JIntent;
begin
  Result := False;
  { Android 13 and later: the photo picker, one photo chosen at a tap; older ones: the documents' picker of images }
  if ApiLevel >= 33 then I := JIntent.Create('android.provider.action.PICK_IMAGES')
  else
  begin
    I := JIntent.Create('android.intent.action.GET_CONTENT');
    I.setType('image/*');
    I.addCategory('android.intent.category.OPENABLE');
  end;
  if (StartActivityAndWait(I, Data) = RESULT_OK) and (Data <> nil) then Result := LoadPhoto(Data.getData, Bitmap);
end;

end.
