{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdMultipartFormData;

{ D6 Studio - Indy 9's TIdMultiPartFormDataStream for Android programs: a form's fields and files as the body of a
  multipart/form-data request, which TIdHTTP.Post sends; texts in UTF-8 }

interface

uses
  SysUtils, Classes;

const
  sContentTypeFormData = 'multipart/form-data; boundary=';
  sContentTypeOctetStream = 'application/octet-stream';

type
  TIdMultiPartFormDataStream = class(TStream)
  private
    FParts: TMemoryStream;          // the parts added, without the closing boundary
    FBody: TMemoryStream;           // what is read: the parts and the closing boundary
    FBoundary: string;
    FRequestContentType: string;
    procedure Prepare;
    procedure AddText(const S: string);
    procedure AddHeader(const AFieldName, AContentType, AFileName: string);
  protected
    function GetSize: Integer; override;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddFormField(const AFieldName, AFieldValue: string);
    { AFileData a TStream (from its start) or a TStrings (its text) }
    procedure AddObject(const AFieldName, AContentType: string; AFileData: TObject; const AFileName: string = '');
    procedure AddFile(const AFieldName, AFileName, AContentType: string);
    function Read(var Buffer; Count: Integer): Integer; override;
    function Write(const Buffer; Count: Integer): Integer; override;
    function Seek(Offset: Integer; Origin: Word): Integer; override;
    property Boundary: string read FBoundary;
    property RequestContentType: string read FRequestContentType;
  end;

implementation

constructor TIdMultiPartFormDataStream.Create;
begin
  inherited Create;
  FParts := TMemoryStream.Create;
  FBody := TMemoryStream.Create;
  FBoundary := '--------' + FormatDateTime('mmddyyhhnnsszzz', Now);
  FRequestContentType := sContentTypeFormData + FBoundary;
end;

destructor TIdMultiPartFormDataStream.Destroy;
begin
  FParts.Free;
  FBody.Free;
  inherited Destroy;
end;

procedure TIdMultiPartFormDataStream.AddText(const S: string);
var
  B: TBytes;
begin
  B := StrToUtf8(S);
  if Length(B) > 0 then FParts.Write(B[0], Length(B));
  FBody.Clear;
end;

procedure TIdMultiPartFormDataStream.AddHeader(const AFieldName, AContentType, AFileName: string);
var
  S: string;
begin
  S := '--' + FBoundary + #13#10 + 'Content-Disposition: form-data; name="' + AFieldName + '"';
  if AFileName <> '' then S := S + '; filename="' + ExtractFileName(AFileName) + '"';
  S := S + #13#10;
  if AContentType <> '' then S := S + 'Content-Type: ' + AContentType + #13#10;
  AddText(S + #13#10);
end;

procedure TIdMultiPartFormDataStream.AddFormField(const AFieldName, AFieldValue: string);
begin
  AddHeader(AFieldName, '', '');
  AddText(AFieldValue + #13#10);
end;

procedure TIdMultiPartFormDataStream.AddObject(const AFieldName, AContentType: string; AFileData: TObject;
  const AFileName: string);
var
  Ct: string;
begin
  Ct := AContentType;
  if Ct = '' then Ct := sContentTypeOctetStream;
  AddHeader(AFieldName, Ct, AFileName);
  if AFileData is TStream then
  begin
    TStream(AFileData).Position := 0;
    FParts.CopyFrom(TStream(AFileData), TStream(AFileData).Size);
  end
  else if AFileData is TStrings then
    AddText(TStrings(AFileData).Text);
  AddText(#13#10);
end;

procedure TIdMultiPartFormDataStream.AddFile(const AFieldName, AFileName, AContentType: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(AFileName, fmOpenRead);
  try
    AddObject(AFieldName, AContentType, F, AFileName);
  finally
    F.Free;
  end;
end;

procedure TIdMultiPartFormDataStream.Prepare;
var
  B: TBytes;
begin
  if FBody.Size > 0 then Exit;
  FParts.Position := 0;
  FBody.CopyFrom(FParts, FParts.Size);
  B := StrToUtf8('--' + FBoundary + '--' + #13#10);
  FBody.Write(B[0], Length(B));
  FBody.Position := 0;
end;

function TIdMultiPartFormDataStream.GetSize: Integer;
begin
  Prepare;
  Result := FBody.Size;
end;

function TIdMultiPartFormDataStream.Read(var Buffer; Count: Integer): Integer;
begin
  Prepare;
  Result := FBody.Read(Buffer, Count);
end;

function TIdMultiPartFormDataStream.Write(const Buffer; Count: Integer): Integer;
begin
  { the parts are added by their routines alone }
  Result := 0;
end;

function TIdMultiPartFormDataStream.Seek(Offset: Integer; Origin: Word): Integer;
begin
  Prepare;
  Result := FBody.Seek(Offset, Origin);
end;

end.
