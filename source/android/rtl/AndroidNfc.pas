{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidNfc;

{ D6 Studio - NFC tags read by an Android program: a TNfcReader made Active reads every tag held to the phone while the
  program is in front (Android's reader mode: no other app takes the tag meanwhile) and tells OnTag on the main thread -
  the tag's id in hexadecimal and its NDEF records, each a line: a text record's text, an address's (URI) address,
  another kind's MIME type. Available: the phone has NFC; Enabled: it is switched on in the settings. }

{$PERMISSION 'android.permission.NFC'}

interface

uses
  SysUtils, Classes, AndroidApi;

type
  TNfcTagEvent = procedure(Sender: TObject; const TagId: string; Records: TStrings) of object;

  {$JAVA 'android/nfc/Tag'}
  JTag = class(JObject)
  public
    function getId: TBytes;
  end;

  {$JAVA 'android/nfc/NfcAdapter$ReaderCallback'}
  JReaderCallback = interface
    procedure onTagDiscovered(Tag: JTag);
  end;

  TNfcReader = class(TComponent, JReaderCallback)
  private
    FActive: Boolean;
    FOnTag: TNfcTagEvent;
    procedure SetActive(Value: Boolean);
    function GetAvailable: Boolean;
    function GetEnabled: Boolean;
  public
    destructor Destroy; override;
    { a tag held to the phone, on a thread of Android's: its records read there, OnTag on the main thread }
    procedure onTagDiscovered(Tag: JTag);
    property Active: Boolean read FActive write SetActive;
    property Available: Boolean read GetAvailable;
    property Enabled: Boolean read GetEnabled;
    property OnTag: TNfcTagEvent read FOnTag write FOnTag;
  end;

implementation

type
  {$JAVA 'android/nfc/NdefRecord'}
  JNdefRecord = class(JObject)
  public
    function getType: TBytes;
    function getPayload: TBytes;
    function toMimeType: string;
    function toUri: JUri;
  end;
  TJNdefRecordArray = array of JNdefRecord;

  {$JAVA 'android/nfc/NdefMessage'}
  JNdefMessage = class(JObject)
  public
    function getRecords: TJNdefRecordArray;
  end;

  {$JAVA 'android/nfc/tech/Ndef'}
  JNdef = class(JObject)
  public
    class function get(Tag: JTag): JNdef;
    function getCachedNdefMessage: JNdefMessage;
  end;

  {$JAVA 'android/nfc/NfcAdapter'}
  JNfcAdapter = class(JObject)
  public
    class function getDefaultAdapter(Ctx: JContext): JNfcAdapter;
    function isEnabled: Boolean;
    procedure enableReaderMode(Act: JActivity; Callback: JReaderCallback; Flags: Integer; Extras: JBundle);
    procedure disableReaderMode(Act: JActivity);
  end;

  { a tag's id and records, from Android's thread to OnTag on the main thread }
  TTagRunner = class(TObject, JRunnable)
  public
    Reader: TNfcReader;
    Id: string;
    Records: TStringList;
    procedure run;
  end;

const
  { NfcAdapter's FLAG_READER_NFC_A, _B, _F, _V and _BARCODE: every kind of tag }
  ReaderFlags = 1 or 2 or 4 or 8 or 16;

function Adapter: JNfcAdapter;
begin
  Result := JNfcAdapter.getDefaultAdapter(AndroidActivity);
end;

{ a text record's text: its status byte (bit 7 UTF-16, bits 0 - 5 the language's length), the language, the text }
function RecordText(const P: TBytes): string;
var
  Lang, I: Integer;
begin
  Result := '';
  if Length(P) = 0 then Exit;
  Lang := P[0] and $3F;
  if P[0] and $80 = 0 then
    Result := Utf8ToStr(P, 1 + Lang, Length(P) - 1 - Lang)
  else
  begin
    I := 1 + Lang;
    while I + 1 < Length(P) do
    begin
      Result := Result + WideChar((P[I] shl 8) or P[I + 1]);
      Inc(I, 2);
    end;
  end;
end;

{ a record as a line: a text's text (the well-known type 'T': no MIME type is one letter), an address's address, else
  its MIME type ('' none) }
function RecordLine(R: JNdefRecord): string;
var
  T: TBytes;
  U: JUri;
begin
  Result := '';
  T := R.getType;
  if (Length(T) = 1) and (T[0] = Ord('T')) then
    Result := RecordText(R.getPayload)
  else
  begin
    U := R.toUri;
    if U <> nil then Result := U.toString else Result := R.toMimeType;
  end;
end;

function HexId(const B: TBytes): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Length(B) - 1 do Result := Result + IntToHex(B[I] and $FF, 2);
end;

procedure TTagRunner.run;
begin
  try
    if Assigned(Reader.FOnTag) then Reader.FOnTag(Reader, Id, Records);
  finally
    Records.Free;
  end;
end;

{ ---- TNfcReader ---- }

destructor TNfcReader.Destroy;
begin
  Active := False;
  inherited Destroy;
end;

procedure TNfcReader.SetActive(Value: Boolean);
var
  A: JNfcAdapter;
begin
  A := Adapter;
  if A = nil then Value := False;
  if Value = FActive then Exit;
  FActive := Value;
  if Value then A.enableReaderMode(AndroidActivity, Self, ReaderFlags, nil)
  else A.disableReaderMode(AndroidActivity);
end;

function TNfcReader.GetAvailable: Boolean;
begin
  Result := Adapter <> nil;
end;

function TNfcReader.GetEnabled: Boolean;
begin
  Result := (Adapter <> nil) and Adapter.isEnabled;
end;

procedure TNfcReader.onTagDiscovered(Tag: JTag);
var
  R: TTagRunner;
  N: JNdef;
  M: JNdefMessage;
  All: TJNdefRecordArray;
  I: Integer;
begin
  R := TTagRunner.Create;
  R.Reader := Self;
  R.Id := HexId(Tag.getId);
  R.Records := TStringList.Create;
  N := JNdef.get(Tag);
  if N <> nil then
  begin
    M := N.getCachedNdefMessage;
    if M <> nil then
    begin
      All := M.getRecords;
      for I := 0 to Length(All) - 1 do R.Records.Add(RecordLine(All[I]));
    end;
  end;
  PostRunnable(R, 0);
end;

end.
