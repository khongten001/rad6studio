{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit Clipbrd;

{ D6 Studio - Delphi 7's Clipboard for Android programs, on Android's clipboard: text only (AsText, CF_TEXT) }

interface

uses
  Windows, SysUtils, Classes, AndroidApi;

type
  TClipboard = class(TPersistent)
  private
    function GetAsText: string;
    procedure SetAsText(const Value: string);
  public
    procedure Clear;
    { Windows' Open and Close: nothing to do on Android }
    procedure Open;
    procedure Close;
    { CF_TEXT and CF_UNICODETEXT: the clipboard holds text }
    function HasFormat(Format: Word): Boolean;
    function GetTextBuf(Buffer: PChar; BufSize: Integer): Integer;
    procedure SetTextBuf(Buffer: PChar);
    property AsText: string read GetAsText write SetAsText;
  end;

function Clipboard: TClipboard;

implementation

type
  {$JAVA 'android/content/ClipData$Item'}
  JClipDataItem = class(JObject)
  public
    function coerceToText(Ctx: JContext): JCharSequence;
  end;

  {$JAVA 'android/content/ClipData'}
  JClipData = class(JObject)
  public
    class function newPlainText(LabelText, Text: JCharSequence): JClipData;
    function getItemCount: Integer;
    function getItemAt(Index: Integer): JClipDataItem;
  end;

  {$JAVA 'android/content/ClipboardManager'}
  JClipboardManager = class(JObject)
  public
    procedure setPrimaryClip(Clip: JClipData);
    function getPrimaryClip: JClipData;
    function hasPrimaryClip: Boolean;
    procedure clearPrimaryClip;
  end;

var
  TheClipboard: TClipboard;

function Clipboard: TClipboard;
begin
  if TheClipboard = nil then TheClipboard := TClipboard.Create;
  Result := TheClipboard;
end;

function Manager: JClipboardManager;
begin
  Result := JClipboardManager(AndroidActivity.getSystemService('clipboard'));
end;

procedure TClipboard.Clear;
begin
  Manager.clearPrimaryClip;
end;

procedure TClipboard.Open;
begin
end;

procedure TClipboard.Close;
begin
end;

function TClipboard.HasFormat(Format: Word): Boolean;
begin
  Result := ((Format = CF_TEXT) or (Format = CF_UNICODETEXT)) and Manager.hasPrimaryClip;
end;

function TClipboard.GetAsText: string;
var
  C: JClipData;
  T: JCharSequence;
begin
  Result := '';
  C := Manager.getPrimaryClip;
  if (C = nil) or (C.getItemCount = 0) then Exit;
  T := C.getItemAt(0).coerceToText(AndroidActivity);
  if T <> nil then Result := T.toString;
end;

procedure TClipboard.SetAsText(const Value: string);
begin
  Manager.setPrimaryClip(JClipData.newPlainText('text', Value));
end;

function TClipboard.GetTextBuf(Buffer: PChar; BufSize: Integer): Integer;
var
  S: string;
  I: Integer;
begin
  S := Copy(AsText, 1, BufSize - 1);
  for I := 1 to Length(S) do
  begin
    Buffer^ := S[I];
    Inc(Buffer);
  end;
  Buffer^ := #0;
  Result := Length(S);
end;

procedure TClipboard.SetTextBuf(Buffer: PChar);
begin
  AsText := StrPas(Buffer);
end;

end.
