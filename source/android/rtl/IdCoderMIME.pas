{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit IdCoderMIME;

{ D6 Studio - Indy 9's MIME (Base64) encoder and decoder for Android programs, on Android's Base64: a text is encoded
  as its UTF-8 bytes and decoded into text from them; a stream's bytes as they are }

interface

uses
  SysUtils, Classes, IdBaseComponent;

type
  TIdEncoderMIME = class(TIdBaseComponent)
  public
    { ASrc's first ABytes characters }
    function Encode(const ASrc: string; const ABytes: Integer = MaxInt): string; overload;
    { the stream's bytes from its position, ABytes at most }
    function Encode(ASrcStream: TStream; const ABytes: Integer = MaxInt): string; overload;
    class function EncodeString(const AIn: string): string;
  end;

  TIdDecoderMIME = class(TIdBaseComponent)
  public
    class function DecodeString(const AIn: string): string;
    procedure DecodeToStream(AIn: string; ADest: TStream);
  end;

implementation

uses
  AndroidApi;

const
  { Android's Base64 flags: one line, no line breaks }
  NoWrap = 2;

function TIdEncoderMIME.Encode(const ASrc: string; const ABytes: Integer): string;
begin
  Result := EncodeString(Copy(ASrc, 1, ABytes));
end;

function TIdEncoderMIME.Encode(ASrcStream: TStream; const ABytes: Integer): string;
var
  B: TBytes;
  N: Integer;
begin
  N := ASrcStream.Size - ASrcStream.Position;
  if N > ABytes then N := ABytes;
  if N < 0 then N := 0;
  SetLength(B, N);
  if N > 0 then N := ASrcStream.Read(B[0], N);
  SetLength(B, N);
  Result := JBase64.encodeToString(B, NoWrap);
end;

class function TIdEncoderMIME.EncodeString(const AIn: string): string;
begin
  Result := JBase64.encodeToString(StrToUtf8(AIn), NoWrap);
end;

class function TIdDecoderMIME.DecodeString(const AIn: string): string;
var
  B: TBytes;
begin
  B := JBase64.decode(Trim(AIn), 0);
  Result := Utf8ToStr(B, 0, Length(B));
end;

procedure TIdDecoderMIME.DecodeToStream(AIn: string; ADest: TStream);
var
  B: TBytes;
begin
  B := JBase64.decode(Trim(AIn), 0);
  if Length(B) > 0 then ADest.Write(B[0], Length(B));
end;

end.
