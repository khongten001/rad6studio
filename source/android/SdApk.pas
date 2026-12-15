{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdApk;

{ D6 Studio - an Android package written without Android's tools.

  * TAxmlNode / AxmlDocument: Android's binary XML (AndroidManifest.xml). Attributes named 'android:x' take the
    framework's resource id of x; an element's attributes are written in the order of their ids (those without one
    first), as the framework reads them.
  * ApkManifest: the manifest of an application with one launcher activity (TApkManifest).
  * ApkResourceTable: resources.arsc with one resource, the launcher icon (res/mipmap/ic_launcher.png, id
    ApkIconId); ApkIconPng: an .ico, .png ... as that PNG.
  * TApkSigner: the key of the APK Signature Scheme v2 - D6 Studio's debug key (RSA 2048 by CNG, a self-signed
    certificate, kept in a file of its own) or a release key of a PKCS #12 keystore (.p12 / .pfx, RSA), which
    Windows' CNG signs with; SignedData: the PKCS #7 block of a JAR signature (an App Bundle's).
  * ApkBuild: the ZIP of the package (entries stored, their data 4-byte aligned) with the v2 signing block; ApkZip:
    a ZIP of entries alone (an App Bundle's, SdAab).

  Text (labels, names) is the IDE's: UTF-8. }

interface

uses
  Windows, SysUtils, Classes;

const
  ApkIconId = $7F010000;          // the launcher icon's resource: package 0x7f, type 1 (mipmap), entry 0
  ApkIconType = 'mipmap';
  ApkIconName = 'ic_launcher';
  ApkIconPath = 'res/mipmap/ic_launcher.png';
  AndroidNs = 'http://schemas.android.com/apk/res/android';

type
  EApk = class(Exception);

  TAxmlKind = (axStr, axInt, axHex, axBool, axRef);

  TAxmlAttr = class
    Name: string;                  // without 'android:'
    Android: Boolean;
    Kind: TAxmlKind;
    S: string;                     // axStr: the text; axRef: the resource's name (type/name)
    I: Cardinal;
  end;

  TAxmlNode = class
  private
    FName: string;
    FAttrs: TList;
    FChildren: TList;
    procedure AddAttr(const AName: string; AKind: TAxmlKind; const S: string; I: Cardinal);
    function GetChild(Index: Integer): TAxmlNode;
    function GetChildCount: Integer;
    function GetAttr(Index: Integer): TAxmlAttr;
    function GetAttrCount: Integer;
  public
    constructor Create(const AName: string);
    destructor Destroy; override;
    function Add(const AName: string): TAxmlNode;
    { AName: 'android:label' (a framework attribute) or 'package' (none) }
    procedure SetStr(const AName, Value: string);
    procedure SetInt(const AName: string; Value: Integer);
    procedure SetHex(const AName: string; Value: Cardinal);
    procedure SetBool(const AName: string; Value: Boolean);
    { RefName: the resource's type/name (mipmap/ic_launcher), which a proto XML document names it by }
    procedure SetRef(const AName: string; ResId: Cardinal; const RefName: string);
    property Name: string read FName;
    property ChildCount: Integer read GetChildCount;
    property Children[Index: Integer]: TAxmlNode read GetChild;
    { in the order of their resource ids (those without one first) }
    property AttrCount: Integer read GetAttrCount;
    property Attrs[Index: Integer]: TAxmlAttr read GetAttr;
  end;

  TApkManifest = record
    Package: string;               // org.example.app
    VersionCode: Integer;
    VersionName: string;
    AppLabel: string;
    MinSdk, TargetSdk: Integer;
    Debuggable: Boolean;
    Activity: string;              // the launcher activity's class, fully qualified
    Permissions: string;           // android.permission.INTERNET ..., one per line
    IntentFilters: string;         // the intents the activity takes besides the launcher's: an action and a MIME type a line
    Queries: string;               // the actions of other apps' services and activities the program looks for, one a line
    Services: string;              // the program's services: a class's Java name and its foreground type a line
    Icon: Boolean;                 // the package has ApkResourceTable's icon
  end;

  TApkEntry = record
    Name: string;
    Data: string;
  end;
  TApkEntries = array of TApkEntry;

  TApkSigner = class
  protected
    FCertificate: string;
    function SignDigest(const Digest: string): string; virtual; abstract;
  public
    { PKCS #1 v1.5 with SHA-256 of Data }
    function Sign(const Data: string): string;
    { the certificate's SubjectPublicKeyInfo (DER) }
    function PublicKeyInfo: string;
    { a detached PKCS #7 SignedData of Data (SHA-256 with RSA, the certificate in it): a JAR signature's block }
    function SignedData(const Data: string): string;
    property Certificate: string read FCertificate;       // X.509, DER
  end;

{ the binary XML of a document; raises EApk for an android: attribute it does not know }
function AxmlDocument(Root: TAxmlNode): string;
{ the framework's resource id of the attribute android:Name; raises EApk for one it does not know }
function AxmlAttrId(const Name: string): Cardinal;
{ the manifest's element tree; the caller frees it }
function ApkManifest(const M: TApkManifest): TAxmlNode;
{ resources.arsc of a package holding the launcher icon }
function ApkResourceTable(const Package: string): string;
{ a picture's bytes (an .ico: its largest image; .png, .bmp ...) as the launcher icon's PNG, Size x Size; raises EApk }
function ApkIconPng(const Picture: string; Size: Integer): string;

{ D6 Studio's debug key in FileName, made there (RSA 2048, "CN=D6 Studio Debug", valid to 2049) when it is not }
function ApkDebugSigner(const FileName: string): TApkSigner;
{ the first certificate with a private key of a PKCS #12 keystore; raises EApk (a wrong password, no RSA key) }
function ApkKeystoreSigner(const FileName: string; const Password: WideString): TApkSigner;

{ the signed package }
function ApkBuild(const Entries: TApkEntries; Signer: TApkSigner): string;
{ a ZIP of the entries, stored, in their order }
function ApkZip(const Entries: TApkEntries): string;
procedure AddApkEntry(var Entries: TApkEntries; const Name, Data: string);

{ helpers of the Android writers: little-endian integers, padding, text }
function ApkU16(V: Cardinal): string;
function ApkU32(V: Cardinal): string;
function ApkU64(V: Int64): string;
function ApkSha(AlgId: PWideChar; const Data: string): string;
{ Data in Base64, on one line }
function ApkBase64(const Data: string): string;
{ S padded with #0 to a multiple of 4 bytes }
procedure Pad4(var S: string);
{ the UTF-16 code units of the IDE's UTF-8 text (a text that is no UTF-8: as it is) }
function Utf16(const S: string): WideString;

implementation

uses
  BCrypt, SdResImage, SdFileNames, SdHash;

{ ---- bytes --------------------------------------------------------------------------------------------------- }

function ApkU16(V: Cardinal): string;
begin
  Result := Chr(V and $FF) + Chr((V shr 8) and $FF);
end;

function ApkU32(V: Cardinal): string;
begin
  Result := ApkU16(V and $FFFF) + ApkU16(V shr 16);
end;

function ApkU64(V: Int64): string;
begin
  Result := ApkU32(Int64Rec(V).Lo) + ApkU32(Int64Rec(V).Hi);
end;

{ a length-prefixed block of the v2 signature }
function LP(const S: string): string;
begin
  Result := ApkU32(Length(S)) + S;
end;

procedure Pad4(var S: string);
begin
  while Length(S) mod 4 <> 0 do S := S + #0;
end;


procedure Check(Status: NTSTATUS; const What: string);
begin
  if not BCRYPT_SUCCESS(Status) then
    raise EApk.CreateFmt('%s failed (0x%.8x).', [What, Cardinal(Status)]);
end;

function ApkSha(AlgId: PWideChar; const Data: string): string;
begin
  Check(BCryptHashBuffer(AlgId, PChar(Data)^, Length(Data), Result), 'Hashing');
end;

function Utf16(const S: string): WideString;
begin
  Result := UTF8Decode(S);
  if (Result = '') and (S <> '') then Result := S;
end;

const
  CRYPT_STRING_BASE64 = $00000001;
  CRYPT_STRING_NOCRLF = $40000000;

function CryptBinaryToStringA(pbBinary: PByte; cbBinary, dwFlags: DWORD; pszString: PChar;
  var pcchString: DWORD): BOOL; stdcall; external 'crypt32.dll';

function ApkBase64(const Data: string): string;
var
  N: DWORD;
begin
  Result := '';
  if Data = '' then Exit;
  N := 0;
  if not CryptBinaryToStringA(PByte(PChar(Data)), Length(Data), CRYPT_STRING_BASE64 or CRYPT_STRING_NOCRLF, nil, N) then
    RaiseLastOSError;
  SetLength(Result, N);
  if not CryptBinaryToStringA(PByte(PChar(Data)), Length(Data), CRYPT_STRING_BASE64 or CRYPT_STRING_NOCRLF,
    PChar(Result), N) then
    RaiseLastOSError;
  SetLength(Result, N);
end;

{ ---- binary XML ---------------------------------------------------------------------------------------------- }

type
  { the framework's attributes D6 Studio writes (android.R.attr) }
  TAttrId = record
    Name: string;
    Id: Cardinal;
  end;

const
  AttrIds: array[0..21] of TAttrId = (
    (Name: 'theme'; Id: $01010000), (Name: 'label'; Id: $01010001), (Name: 'icon'; Id: $01010002),
    (Name: 'name'; Id: $01010003), (Name: 'permission'; Id: $01010006), (Name: 'hasCode'; Id: $0101000C),
    (Name: 'debuggable'; Id: $0101000F), (Name: 'exported'; Id: $01010010), (Name: 'launchMode'; Id: $0101001D),
    (Name: 'screenOrientation'; Id: $0101001E), (Name: 'configChanges'; Id: $0101001F),
    (Name: 'mimeType'; Id: $01010026),
    (Name: 'minSdkVersion'; Id: $0101020C), (Name: 'versionCode'; Id: $0101021B),
    (Name: 'versionName'; Id: $0101021C), (Name: 'windowSoftInputMode'; Id: $0101022B),
    (Name: 'targetSdkVersion'; Id: $01010270), (Name: 'maxSdkVersion'; Id: $01010271),
    (Name: 'allowBackup'; Id: $01010280), (Name: 'required'; Id: $0101028E),
    (Name: 'usesCleartextTraffic'; Id: $010104EC), (Name: 'foregroundServiceType'; Id: $01010599));

function AxmlAttrId(const Name: string): Cardinal;
var
  I: Integer;
begin
  for I := 0 to High(AttrIds) do
    if AttrIds[I].Name = Name then
    begin
      Result := AttrIds[I].Id;
      Exit;
    end;
  raise EApk.CreateFmt('Unknown attribute android:%s.', [Name]);
end;

function AttrKey(A: TAxmlAttr): Cardinal;
begin
  if A.Android then Result := AxmlAttrId(A.Name) else Result := 0;
end;

constructor TAxmlNode.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
  FAttrs := TList.Create;
  FChildren := TList.Create;
end;

destructor TAxmlNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to FAttrs.Count - 1 do TObject(FAttrs[I]).Free;
  for I := 0 to FChildren.Count - 1 do TObject(FChildren[I]).Free;
  FAttrs.Free;
  FChildren.Free;
  inherited;
end;

function TAxmlNode.GetChild(Index: Integer): TAxmlNode;
begin
  Result := FChildren[Index];
end;

function TAxmlNode.GetChildCount: Integer;
begin
  Result := FChildren.Count;
end;

function TAxmlNode.GetAttr(Index: Integer): TAxmlAttr;
begin
  Result := FAttrs[Index];
end;

function TAxmlNode.GetAttrCount: Integer;
begin
  Result := FAttrs.Count;
end;

function TAxmlNode.Add(const AName: string): TAxmlNode;
begin
  Result := TAxmlNode.Create(AName);
  FChildren.Add(Result);
end;

procedure TAxmlNode.AddAttr(const AName: string; AKind: TAxmlKind; const S: string; I: Cardinal);
var
  A: TAxmlAttr;
  K: Integer;
begin
  A := TAxmlAttr.Create;
  A.Android := Copy(AName, 1, 8) = 'android:';
  if A.Android then A.Name := Copy(AName, 9, MaxInt) else A.Name := AName;
  A.Kind := AKind;
  A.S := S;
  A.I := I;
  { in the order of the resource ids }
  K := FAttrs.Count;
  while (K > 0) and (AttrKey(TAxmlAttr(FAttrs[K - 1])) > AttrKey(A)) do Dec(K);
  FAttrs.Insert(K, A);
end;

procedure TAxmlNode.SetStr(const AName, Value: string);
begin
  AddAttr(AName, axStr, Value, 0);
end;

procedure TAxmlNode.SetInt(const AName: string; Value: Integer);
begin
  AddAttr(AName, axInt, '', Cardinal(Value));
end;

procedure TAxmlNode.SetHex(const AName: string; Value: Cardinal);
begin
  AddAttr(AName, axHex, '', Value);
end;

procedure TAxmlNode.SetBool(const AName: string; Value: Boolean);
begin
  if Value then AddAttr(AName, axBool, '', $FFFFFFFF) else AddAttr(AName, axBool, '', 0);
end;

procedure TAxmlNode.SetRef(const AName: string; ResId: Cardinal; const RefName: string);
begin
  AddAttr(AName, axRef, RefName, ResId);
end;

function Chunk(Typ, HeaderSize: Word; const Body: string): string;
begin
  Result := ApkU16(Typ) + ApkU16(HeaderSize) + ApkU32(8 + Length(Body)) + Body;
end;

{ A string pool (UTF-16) of Strings; shared by the XML and the resource table }
function StringPool(Strings: TStrings): string;
var
  I, J: Integer;
  W: WideString;
  Offs, Chars: string;
begin
  Offs := '';
  Chars := '';
  for I := 0 to Strings.Count - 1 do
  begin
    Offs := Offs + ApkU32(Length(Chars));
    W := Utf16(Strings[I]);
    if Length(W) > $7FFF then
      Chars := Chars + ApkU16($8000 or (Length(W) shr 16)) + ApkU16(Length(W) and $FFFF)
    else
      Chars := Chars + ApkU16(Length(W));
    for J := 1 to Length(W) do Chars := Chars + ApkU16(Ord(W[J]));
    Chars := Chars + ApkU16(0);
  end;
  Pad4(Chars);
  Result := Chunk($0001, 28, ApkU32(Strings.Count) + ApkU32(0) + ApkU32(0) + ApkU32(28 + 4 * Strings.Count) +
    ApkU32(0) + Offs + Chars);
end;

{ exact, ordinal: TStringList.IndexOf compares by the locale }
function PoolIndex(Pool: TStrings; const S: string): Integer;
var
  I: Integer;
begin
  for I := 0 to Pool.Count - 1 do
    if Pool[I] = S then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

function PoolAdd(Pool: TStrings; const S: string): Cardinal;
var
  I: Integer;
begin
  I := PoolIndex(Pool, S);
  if I < 0 then I := Pool.Add(S);
  Result := I;
end;

procedure CollectStrings(Node: TAxmlNode; Pool, Ids: TStrings);
var
  I: Integer;
  A: TAxmlAttr;
begin
  { android: attribute names first, each once: the resource map covers them }
  for I := 0 to Node.FAttrs.Count - 1 do
  begin
    A := Node.FAttrs[I];
    if A.Android and (PoolIndex(Ids, A.Name) < 0) then Ids.AddObject(A.Name, TObject(AxmlAttrId(A.Name)));
  end;
  for I := 0 to Node.ChildCount - 1 do CollectStrings(Node.Children[I], Pool, Ids);
end;

procedure CollectOthers(Node: TAxmlNode; Pool: TStrings);
var
  I: Integer;
  A: TAxmlAttr;
begin
  PoolAdd(Pool, Node.Name);
  for I := 0 to Node.FAttrs.Count - 1 do
  begin
    A := Node.FAttrs[I];
    PoolAdd(Pool, A.Name);
    if A.Kind = axStr then PoolAdd(Pool, A.S);
  end;
  for I := 0 to Node.ChildCount - 1 do CollectOthers(Node.Children[I], Pool);
end;

function AxmlDocument(Root: TAxmlNode): string;
var
  Pool, Ids: TStringList;
  Map, Body: string;
  Line: Integer;
  NsIdx, PrefixIdx: Cardinal;

  procedure WriteNode(Node: TAxmlNode);
  var
    I: Integer;
    A: TAxmlAttr;
    Attrs: string;
    Typ: Byte;
    Raw, Data: Cardinal;
  begin
    Inc(Line);
    Attrs := '';
    for I := 0 to Node.FAttrs.Count - 1 do
    begin
      A := Node.FAttrs[I];
      Raw := $FFFFFFFF;
      Data := A.I;
      case A.Kind of
        axStr:
          begin
            Typ := $03;
            Raw := PoolIndex(Pool, A.S);
            Data := Raw;
          end;
        axInt: Typ := $10;
        axHex: Typ := $11;
        axBool: Typ := $12;
      else
        Typ := $01;
      end;
      if A.Android then Attrs := Attrs + ApkU32(NsIdx) else Attrs := Attrs + ApkU32($FFFFFFFF);
      Attrs := Attrs + ApkU32(PoolIndex(Pool, A.Name)) + ApkU32(Raw) + ApkU16(8) + #0 + Chr(Typ) + ApkU32(Data);
    end;
    Body := Body + Chunk($0102, 16, ApkU32(Line) + ApkU32($FFFFFFFF) + ApkU32($FFFFFFFF) +
      ApkU32(PoolIndex(Pool, Node.Name)) + ApkU16(20) + ApkU16(20) + ApkU16(Node.FAttrs.Count) + ApkU16(0) +
      ApkU16(0) + ApkU16(0) + Attrs);
    for I := 0 to Node.ChildCount - 1 do WriteNode(Node.Children[I]);
    Inc(Line);
    Body := Body + Chunk($0103, 16, ApkU32(Line) + ApkU32($FFFFFFFF) + ApkU32($FFFFFFFF) +
      ApkU32(PoolIndex(Pool, Node.Name)));
  end;

var
  I: Integer;
begin
  Pool := TStringList.Create;
  Ids := TStringList.Create;
  try
    CollectStrings(Root, Pool, Ids);
    Map := '';
    for I := 0 to Ids.Count - 1 do
    begin
      Pool.Add(Ids[I]);
      Map := Map + ApkU32(Cardinal(Ids.Objects[I]));
    end;
    PrefixIdx := PoolAdd(Pool, 'android');
    NsIdx := PoolAdd(Pool, AndroidNs);
    CollectOthers(Root, Pool);
    Body := '';
    Line := 1;
    WriteNode(Root);
    Result := Chunk($0003, 8, StringPool(Pool) + Chunk($0180, 8, Map) +
      Chunk($0100, 16, ApkU32(1) + ApkU32($FFFFFFFF) + ApkU32(PrefixIdx) + ApkU32(NsIdx)) + Body +
      Chunk($0101, 16, ApkU32(Line + 1) + ApkU32($FFFFFFFF) + ApkU32(PrefixIdx) + ApkU32(NsIdx)));
  finally
    Pool.Free;
    Ids.Free;
  end;
end;

{ Line's first word (First) and the rest (Rest, '' none), trimmed }
procedure SplitPair(const Line: string; out First, Rest: string);
var
  P: Integer;
begin
  First := Trim(Line);
  Rest := '';
  P := Pos(' ', First);
  if P = 0 then Exit;
  Rest := Trim(Copy(First, P + 1, MaxInt));
  First := Copy(First, 1, P - 1);
end;

{ a foreground service's type by its name in the manifest (dataSync, mediaPlayback ...): ServiceInfo's flag; 0 none }
function ServiceType(const Name: string): Integer;
const
  Names: array[0..11] of string = ('dataSync', 'mediaPlayback', 'phoneCall', 'location', 'connectedDevice',
    'mediaProjection', 'camera', 'microphone', 'health', 'remoteMessaging', 'systemExempted', 'shortService');
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Names) do
    if SameText(Name, Names[I]) then Result := 1 shl I;
  if SameText(Name, 'specialUse') then Result := $40000000;
end;

function ApkManifest(const M: TApkManifest): TAxmlNode;
var
  App, Act, Filter: TAxmlNode;
  Perms: TStringList;
  I: Integer;
  Action, Mime: string;
begin
  Result := TAxmlNode.Create('manifest');
  Result.SetStr('package', M.Package);
  Result.SetInt('android:versionCode', M.VersionCode);
  Result.SetStr('android:versionName', M.VersionName);
  with Result.Add('uses-sdk') do
  begin
    SetInt('android:minSdkVersion', M.MinSdk);
    SetInt('android:targetSdkVersion', M.TargetSdk);
  end;
  Perms := TStringList.Create;
  try
    Perms.Text := M.Permissions;
    for I := 0 to Perms.Count - 1 do
      if Trim(Perms[I]) <> '' then Result.Add('uses-permission').SetStr('android:name', Trim(Perms[I]));
    { Android 11 and later show a program only the apps whose intents it names (a speech engine's ...) }
    Perms.Text := M.Queries;
    Filter := nil;
    for I := 0 to Perms.Count - 1 do
      if Trim(Perms[I]) <> '' then
      begin
        if Filter = nil then Filter := Result.Add('queries');
        Filter.Add('intent').Add('action').SetStr('android:name', Trim(Perms[I]));
      end;
  finally
    Perms.Free;
  end;
  App := Result.Add('application');
  App.SetStr('android:label', M.AppLabel);
  if M.Icon then App.SetRef('android:icon', ApkIconId, ApkIconType + '/' + ApkIconName);
  if M.Debuggable then App.SetBool('android:debuggable', True);
  { a program on the network reaches http:// addresses as a Windows program does: Android 9 and later refuse them
    without this }
  if Pos('android.permission.INTERNET', M.Permissions) > 0 then App.SetBool('android:usesCleartextTraffic', True);
  Act := App.Add('activity');
  Act.SetStr('android:name', M.Activity);
  Act.SetBool('android:exported', True);
  { one activity: the launcher and Recents bring back the running one, whatever intent started it (Run's) }
  Act.SetInt('android:launchMode', 2);
  { the activity keeps its state through a turn, a fold, a new size or keyboard: orientation, keyboardHidden,
    screenSize, smallestScreenSize, screenLayout, density, uiMode, keyboard, navigation }
  Act.SetHex('android:configChanges', $0080 or $0020 or $0400 or $0800 or $0100 or $1000 or $0200 or $0010 or
    $0040);
  Filter := Act.Add('intent-filter');
  Filter.Add('action').SetStr('android:name', 'android.intent.action.MAIN');
  Filter.Add('category').SetStr('android:name', 'android.intent.category.LAUNCHER');
  { the services, not reached from other apps: a foreground one has its type (ServiceInfo's flags by their names) }
  Perms := TStringList.Create;
  try
    Perms.Text := M.Services;
    for I := 0 to Perms.Count - 1 do
    begin
      SplitPair(Perms[I], Action, Mime);
      if Action = '' then Continue;
      Filter := App.Add('service');
      Filter.SetStr('android:name', Action);
      Filter.SetBool('android:exported', False);
      if ServiceType(Mime) <> 0 then Filter.SetHex('android:foregroundServiceType', ServiceType(Mime));
    end;
  finally
    Perms.Free;
  end;
  { the intents other apps send it - android.intent.action.SEND text/plain: a share of text -, each a filter of its own }
  Perms := TStringList.Create;
  try
    Perms.Text := M.IntentFilters;
    for I := 0 to Perms.Count - 1 do
    begin
      SplitPair(Perms[I], Action, Mime);
      if Action = '' then Continue;
      Filter := Act.Add('intent-filter');
      Filter.Add('action').SetStr('android:name', Action);
      Filter.Add('category').SetStr('android:name', 'android.intent.category.DEFAULT');
      if Mime <> '' then Filter.Add('data').SetStr('android:mimeType', Mime);
    end;
  finally
    Perms.Free;
  end;
end;

{ ---- the resource table -------------------------------------------------------------------------------------- }

function OnePool(const S: string): string;
var
  L: TStringList;
begin
  L := OneString(S);
  try
    Result := StringPool(L);
  finally
    L.Free;
  end;
end;

function ApkResourceTable(const Package: string): string;
const
  ConfigSize = 64;
var
  W: WideString;
  Name, TypePool, KeyPool, Spec, TypeChunk, Header: string;
  I: Integer;
begin
  W := Utf16(Package);
  Name := '';
  for I := 1 to 128 do
    if I <= Length(W) then Name := Name + ApkU16(Ord(W[I])) else Name := Name + ApkU16(0);
  TypePool := OnePool(ApkIconType);
  KeyPool := OnePool(ApkIconName);
  { ResTable_typeSpec: type 1, one entry, its configuration flags }
  Spec := Chunk($0202, 16, #1#0 + ApkU16(0) + ApkU32(1) + ApkU32(0));
  { ResTable_type: the default configuration, one entry - key 0, a string: the file's path, value 0 of the pool }
  TypeChunk := Chunk($0201, 20 + ConfigSize, #1#0 + ApkU16(0) + ApkU32(1) + ApkU32(20 + ConfigSize + 4) +
    ApkU32(ConfigSize) + StringOfChar(#0, ConfigSize - 4) + ApkU32(0) +
    ApkU16(8) + ApkU16(0) + ApkU32(0) + ApkU16(8) + #0#$03 + ApkU32(0));
  { ResTable_package: id 0x7f, its name, where its type and key pools lie }
  Header := ApkU32($7F) + Name + ApkU32(288) + ApkU32(1) + ApkU32(288 + Length(TypePool)) + ApkU32(1) + ApkU32(0);
  Result := Chunk($0002, 12, ApkU32(1) + OnePool(ApkIconPath) +
    Chunk($0200, 288, Header + TypePool + KeyPool + Spec + TypeChunk));
end;

function ApkIconPng(const Picture: string; Size: Integer): string;
var
  Cursor: Boolean;
  Entries: TSdIconEntries;
  I, Best: Integer;
  Img, Scaled: TSdImage;
begin
  Img := nil;
  Scaled := nil;
  try
    try
      Cursor := False;
      if ReadIconFile(Picture, Cursor, Entries) and (Length(Entries) > 0) then
      begin
        Best := 0;
        for I := 1 to High(Entries) do
          if Entries[I].Width * 64 + Entries[I].BitCount > Entries[Best].Width * 64 + Entries[Best].BitCount then
            Best := I;
        Img := EntryToImage(Entries[Best]);
      end
      else
        Img := PictureToImage(Picture);
      Scaled := ScaleImage(Img, Size, Size, True);
      Scaled.Png := True;
      Result := ImageToPng(Scaled);
    except
      on E: EResImage do raise EApk.Create(E.Message);
    end;
  finally
    Scaled.Free;
    Img.Free;
  end;
  if Result = '' then raise EApk.Create('The icon could not be made into a PNG.');
end;

{ ---- DER ----------------------------------------------------------------------------------------------------- }

function DerLen(N: Integer): string;
begin
  if N < $80 then Result := Chr(N)
  else if N < $100 then Result := #$81 + Chr(N)
  else if N < $10000 then Result := #$82 + Chr(N shr 8) + Chr(N and $FF)
  else Result := #$83 + Chr(N shr 16) + Chr((N shr 8) and $FF) + Chr(N and $FF);
end;

function Der(Tag: Byte; const Content: string): string;
begin
  Result := Chr(Tag) + DerLen(Length(Content)) + Content;
end;

{ an INTEGER of unsigned big-endian bytes }
function DerUInt(const BigEndian: string): string;
var
  S: string;
begin
  S := BigEndian;
  while (Length(S) > 1) and (S[1] = #0) do Delete(S, 1, 1);
  if Ord(S[1]) >= $80 then S := #0 + S;
  Result := Der($02, S);
end;

{ the element of DER at P (1-based): its tag, where its content starts and how long it is; P moves past it }
procedure DerNext(const S: string; var P: Integer; out Tag: Byte; out Start, Len: Integer);
var
  N, I: Integer;
begin
  if P + 1 > Length(S) then raise EApk.Create('The certificate cannot be read.');
  Tag := Ord(S[P]);
  N := Ord(S[P + 1]);
  Inc(P, 2);
  if N >= $80 then
  begin
    I := N and $7F;
    N := 0;
    while I > 0 do
    begin
      N := N shl 8 + Ord(S[P]);
      Inc(P);
      Dec(I);
    end;
  end;
  Start := P;
  Len := N;
  Inc(P, N);
  if P - 1 > Length(S) then raise EApk.Create('The certificate cannot be read.');
end;

const
  OidSha256Rsa = #$06#$09#$2A#$86#$48#$86#$F7#$0D#$01#$01#$0B;
  OidRsa       = #$06#$09#$2A#$86#$48#$86#$F7#$0D#$01#$01#$01;
  OidCN        = #$06#$03#$55#$04#$03;
  OidSha256    = #$06#$09#$60#$86#$48#$01#$65#$03#$04#$02#$01;
  OidPkcs7Data = #$06#$09#$2A#$86#$48#$86#$F7#$0D#$01#$07#$01;
  OidPkcs7Signed = #$06#$09#$2A#$86#$48#$86#$F7#$0D#$01#$07#$02;

  { the fields of an X.509 TBSCertificate after its version }
  CertSerial = 1;
  CertIssuer = 3;
  CertKeyInfo = 6;

{ the field Field of an X.509 certificate's TBSCertificate (serial, signature, issuer, validity, subject, key ...),
  DER with its tag and length }
function CertField(const Cert: string; Field: Integer): string;
var
  P, Start, Len, I, N, TbsEnd: Integer;
  Tag: Byte;
begin
  P := 1;
  DerNext(Cert, P, Tag, Start, Len);          // Certificate
  P := Start;
  DerNext(Cert, P, Tag, Start, Len);          // TBSCertificate
  P := Start;
  TbsEnd := Start + Len;
  N := 0;
  I := P;
  while P < TbsEnd do
  begin
    I := P;
    DerNext(Cert, P, Tag, Start, Len);
    if Tag = $A0 then Continue;               // [0] version
    Inc(N);
    if N = Field then Break;
  end;
  if N <> Field then raise EApk.Create('The certificate cannot be read.');
  Result := Copy(Cert, I, P - I);
end;

{ the SubjectPublicKeyInfo of an X.509 certificate }
function CertPublicKeyInfo(const Cert: string): string;
begin
  Result := CertField(Cert, CertKeyInfo);
end;

{ ---- signers ------------------------------------------------------------------------------------------------- }

function TApkSigner.Sign(const Data: string): string;
begin
  Result := SignDigest(ApkSha(BCRYPT_SHA256_ALGORITHM, Data));
end;

function TApkSigner.PublicKeyInfo: string;
begin
  Result := CertPublicKeyInfo(FCertificate);
end;

function TApkSigner.SignedData(const Data: string): string;
var
  Sha256: string;
begin
  Sha256 := Der($30, OidSha256 + #$05#$00);
  { SignerInfo: version 1, the certificate by its issuer and serial, no authenticated attributes }
  Result := Der($30, Der($02, #1) + Der($30, CertField(FCertificate, CertIssuer) + CertField(FCertificate, CertSerial)) +
    Sha256 + Der($30, OidRsa + #$05#$00) + Der($04, Sign(Data)));
  { SignedData: version 1, the digest algorithm, the content detached, the certificate, the signer }
  Result := Der($30, Der($02, #1) + Der($31, Sha256) + Der($30, OidPkcs7Data) + Der($A0, FCertificate) +
    Der($31, Result));
  Result := Der($30, OidPkcs7Signed + Der($A0, Result));
end;

type
  TDebugSigner = class(TApkSigner)
  private
    FAlg: BCRYPT_ALG_HANDLE;
    FKey: BCRYPT_KEY_HANDLE;
    function ExportBlob(BlobType: PWideChar): string;
    function SelfSigned: string;
  protected
    function SignDigest(const Digest: string): string; override;
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;
  end;

const
  DebugKeyMagic = 'D6S-APK-KEY1';

constructor TDebugSigner.Create(const FileName: string);
var
  S, Blob: string;
  N: Integer;
begin
  inherited Create;
  Check(BCryptOpenAlgorithmProvider(FAlg, BCRYPT_RSA_ALGORITHM, nil, 0), 'Opening RSA');
  if FileExists(FileName) then
  begin
    S := ReadFileU(FileName);
    if Copy(S, 1, Length(DebugKeyMagic)) <> DebugKeyMagic then
      raise EApk.CreateFmt('%s is no debug key of D6 Studio''s.', [FileName]);
    Delete(S, 1, Length(DebugKeyMagic));
    Move(S[1], N, 4);
    Blob := Copy(S, 5, N);
    FCertificate := Copy(S, 9 + N, MaxInt);
    Check(BCryptImportKeyPair(FAlg, nil, BCRYPT_RSAFULLPRIVATE_BLOB, FKey, PUCHAR(PChar(Blob)), Length(Blob), 0),
      'Reading the debug key');
    Exit;
  end;
  Check(BCryptGenerateKeyPair(FAlg, FKey, 2048, 0), 'Making the debug key');
  Check(BCryptFinalizeKeyPair(FKey, 0), 'Making the debug key');
  FCertificate := SelfSigned;
  ForceDirectories(ExtractFileDir(FileName));
  WriteFileU(FileName, DebugKeyMagic + LP(ExportBlob(BCRYPT_RSAFULLPRIVATE_BLOB)) + LP(FCertificate));
end;

destructor TDebugSigner.Destroy;
begin
  if FKey <> nil then BCryptDestroyKey(FKey);
  if FAlg <> nil then BCryptCloseAlgorithmProvider(FAlg, 0);
  inherited;
end;

function TDebugSigner.ExportBlob(BlobType: PWideChar): string;
var
  N: ULONG;
begin
  Check(BCryptExportKey(FKey, nil, BlobType, nil, 0, N, 0), 'Exporting the key');
  SetLength(Result, N);
  Check(BCryptExportKey(FKey, nil, BlobType, PUCHAR(PChar(Result)), N, N, 0), 'Exporting the key');
  SetLength(Result, N);
end;

function TDebugSigner.SignDigest(const Digest: string): string;
var
  Pad: TBCryptPkcs1PaddingInfo;
  N: ULONG;
begin
  Pad.pszAlgId := BCRYPT_SHA256_ALGORITHM;
  Check(BCryptSignHash(FKey, @Pad, PUCHAR(PChar(Digest)), Length(Digest), nil, 0, N, BCRYPT_PAD_PKCS1), 'Signing');
  SetLength(Result, N);
  Check(BCryptSignHash(FKey, @Pad, PUCHAR(PChar(Digest)), Length(Digest), PUCHAR(PChar(Result)), N, N,
    BCRYPT_PAD_PKCS1), 'Signing');
  SetLength(Result, N);
end;

function TDebugSigner.SelfSigned: string;
var
  Blob, Exp, Modulus, AlgId, Name, Serial, Tbs: string;
  B: TBCryptRsaKeyBlob;
begin
  Blob := ExportBlob(BCRYPT_RSAPUBLIC_BLOB);
  Move(Blob[1], B, SizeOf(B));
  Exp := Copy(Blob, SizeOf(B) + 1, B.cbPublicExp);
  Modulus := Copy(Blob, SizeOf(B) + 1 + Integer(B.cbPublicExp), B.cbModulus);
  AlgId := Der($30, OidSha256Rsa + #$05#$00);
  Name := Der($30, Der($31, Der($30, OidCN + Der($0C, 'D6 Studio Debug'))));
  SetLength(Serial, 8);
  Check(BCryptRandomBytes(Serial[1], 8), 'Making a serial number');
  Serial[1] := Chr((Ord(Serial[1]) and $7F) or $01);
  Tbs := Der($30, Der($A0, Der($02, #2)) + DerUInt(Serial) + AlgId + Name +
    Der($30, Der($17, FormatDateTime('yymmdd', Date) + '000000Z') + Der($17, '491231235959Z')) + Name +
    Der($30, Der($30, OidRsa + #$05#$00) + Der($03, #0 + Der($30, DerUInt(Modulus) + DerUInt(Exp)))));
  Result := Der($30, Tbs + AlgId + Der($03, #0 + SignDigest(ApkSha(BCRYPT_SHA256_ALGORITHM, Tbs))));
end;

function ApkDebugSigner(const FileName: string): TApkSigner;
begin
  Result := TDebugSigner.Create(FileName);
end;

{ PKCS #12 through crypt32 and ncrypt }

type
  HCERTSTORE = Pointer;
  NCRYPT_KEY_HANDLE = THandle;
  TCryptDataBlob = record
    cbData: DWORD;
    pbData: PByte;
  end;
  PCertContext = ^TCertContext;
  TCertContext = record
    dwCertEncodingType: DWORD;
    pbCertEncoded: PByte;
    cbCertEncoded: DWORD;
    pCertInfo: Pointer;
    hCertStore: HCERTSTORE;
  end;

  { CERT_KEY_CONTEXT_PROP_ID's value: where PFXImportCertStore puts a key it does not persist }
  TCertKeyContext = record
    cbSize: DWORD;
    hKey: NCRYPT_KEY_HANDLE;
    dwKeySpec: DWORD;
  end;

const
  CERT_KEY_CONTEXT_PROP_ID = 5;
  PKCS12_NO_PERSIST_KEY = $00008000;
  PKCS12_ALWAYS_CNG_KSP = $00000200;
  CRYPT_ACQUIRE_ONLY_NCRYPT_KEY_FLAG = $00040000;
  CRYPT_ACQUIRE_SILENT_FLAG = $00000040;
  CERT_NCRYPT_KEY_SPEC = $FFFFFFFF;

function PFXImportCertStore(var pPFX: TCryptDataBlob; szPassword: PWideChar; dwFlags: DWORD): HCERTSTORE; stdcall;
  external 'crypt32.dll';
function CertEnumCertificatesInStore(hCertStore: HCERTSTORE; pPrevCertContext: PCertContext): PCertContext; stdcall;
  external 'crypt32.dll';
function CertDuplicateCertificateContext(pCertContext: PCertContext): PCertContext; stdcall; external 'crypt32.dll';
function CertFreeCertificateContext(pCertContext: PCertContext): BOOL; stdcall; external 'crypt32.dll';
function CertCloseStore(hCertStore: HCERTSTORE; dwFlags: DWORD): BOOL; stdcall; external 'crypt32.dll';
function CertGetCertificateContextProperty(pCertContext: PCertContext; dwPropId: DWORD; pvData: Pointer;
  var pcbData: DWORD): BOOL; stdcall; external 'crypt32.dll';
function CryptAcquireCertificatePrivateKey(pCert: PCertContext; dwFlags: DWORD; pvParameters: Pointer;
  out phCryptProvOrNCryptKey: NCRYPT_KEY_HANDLE; out pdwKeySpec: DWORD; out pfCallerFreeProvOrNCryptKey: BOOL): BOOL;
  stdcall; external 'crypt32.dll';
function NCryptSignHash(hKey: NCRYPT_KEY_HANDLE; pPaddingInfo: Pointer; pbHashValue: PByte; cbHashValue: DWORD;
  pbSignature: PByte; cbSignature: DWORD; out pcbResult: DWORD; dwFlags: DWORD): Longint; stdcall;
  external 'ncrypt.dll';
function NCryptFreeObject(hObject: NCRYPT_KEY_HANDLE): Longint; stdcall; external 'ncrypt.dll';

type
  TKeystoreSigner = class(TApkSigner)
  private
    FStore: HCERTSTORE;
    FKey: NCRYPT_KEY_HANDLE;
    FFreeKey: Boolean;
  protected
    function SignDigest(const Digest: string): string; override;
  public
    constructor Create(const FileName: string; const Password: WideString);
    destructor Destroy; override;
  end;

constructor TKeystoreSigner.Create(const FileName: string; const Password: WideString);
var
  Pfx: string;
  Blob: TCryptDataBlob;
  Cert: PCertContext;
  Spec: DWORD;
  FreeIt: BOOL;
  Key: NCRYPT_KEY_HANDLE;
  Err, N: DWORD;
  Ctx: TCertKeyContext;
begin
  inherited Create;
  Pfx := ReadFileU(FileName);
  Blob.cbData := Length(Pfx);
  Blob.pbData := PByte(PChar(Pfx));
  FStore := PFXImportCertStore(Blob, PWideChar(Password), PKCS12_NO_PERSIST_KEY or PKCS12_ALWAYS_CNG_KSP);
  if FStore = nil then
    raise EApk.CreateFmt('%s cannot be opened: %s', [FileName, SysErrorMessage(GetLastError)]);
  Err := 0;
  Cert := CertEnumCertificatesInStore(FStore, nil);
  while Cert <> nil do
  begin
    { a key not persisted is the certificate's key context, which the store frees; else one CNG finds for it }
    Ctx.cbSize := SizeOf(Ctx);
    N := SizeOf(Ctx);
    if CertGetCertificateContextProperty(Cert, CERT_KEY_CONTEXT_PROP_ID, @Ctx, N) and
      (Ctx.dwKeySpec = CERT_NCRYPT_KEY_SPEC) and (Ctx.hKey <> 0) then
    begin
      Key := Ctx.hKey;
      FreeIt := False;
    end
    else if not CryptAcquireCertificatePrivateKey(Cert, CRYPT_ACQUIRE_ONLY_NCRYPT_KEY_FLAG or CRYPT_ACQUIRE_SILENT_FLAG,
      nil, Key, Spec, FreeIt) then
      Key := 0;
    if Key <> 0 then
    begin
      SetString(FCertificate, PChar(Cert.pbCertEncoded), Cert.cbCertEncoded);
      FKey := Key;
      FFreeKey := FreeIt;
      CertFreeCertificateContext(Cert);
      Break;
    end;
    Err := GetLastError;
    Cert := CertEnumCertificatesInStore(FStore, Cert);
  end;
  if FCertificate = '' then
    raise EApk.CreateFmt('%s holds no certificate with its private key (%s).', [FileName, SysErrorMessage(Err)]);
  if Pos(OidRsa, PublicKeyInfo) = 0 then
    raise EApk.CreateFmt('The key of %s is no RSA key: only RSA keys sign Android packages here.', [FileName]);
end;

destructor TKeystoreSigner.Destroy;
begin
  if FFreeKey and (FKey <> 0) then NCryptFreeObject(FKey);
  if FStore <> nil then CertCloseStore(FStore, 0);
  inherited;
end;

function TKeystoreSigner.SignDigest(const Digest: string): string;
var
  Pad: TBCryptPkcs1PaddingInfo;
  N: DWORD;
begin
  Pad.pszAlgId := BCRYPT_SHA256_ALGORITHM;
  Check(NCryptSignHash(FKey, @Pad, PByte(PChar(Digest)), Length(Digest), nil, 0, N, BCRYPT_PAD_PKCS1), 'Signing');
  SetLength(Result, N);
  Check(NCryptSignHash(FKey, @Pad, PByte(PChar(Digest)), Length(Digest), PByte(PChar(Result)), N, N,
    BCRYPT_PAD_PKCS1), 'Signing');
  SetLength(Result, N);
end;

function ApkKeystoreSigner(const FileName: string; const Password: WideString): TApkSigner;
begin
  Result := TKeystoreSigner.Create(FileName, Password);
end;

{ ---- the package --------------------------------------------------------------------------------------------- }

var
  CrcTable: array[0..255] of Cardinal;

function Crc32(const S: string): Cardinal;
var
  I, J: Integer;
  C: Cardinal;
begin
  if CrcTable[1] = 0 then
    for I := 0 to 255 do
    begin
      C := I;
      for J := 0 to 7 do
        if C and 1 <> 0 then C := $EDB88320 xor (C shr 1) else C := C shr 1;
      CrcTable[I] := C;
    end;
  Result := $FFFFFFFF;
  for I := 1 to Length(S) do Result := CrcTable[(Result xor Ord(S[I])) and $FF] xor (Result shr 8);
  Result := not Result;
end;

{ SHA-256 over 1 MB chunks of the sections, as the v2 scheme digests a package }
function ChunkedDigest(const Sections: array of string): string;
var
  I, P, N, Count: Integer;
  Digests: string;
begin
  Count := 0;
  Digests := '';
  for I := 0 to High(Sections) do
  begin
    P := 1;
    while P <= Length(Sections[I]) do
    begin
      N := Length(Sections[I]) - P + 1;
      if N > 1 shl 20 then N := 1 shl 20;
      Digests := Digests + ApkSha(BCRYPT_SHA256_ALGORITHM, #$A5 + ApkU32(N) + Copy(Sections[I], P, N));
      Inc(Count);
      Inc(P, N);
    end;
  end;
  Result := ApkSha(BCRYPT_SHA256_ALGORITHM, #$5A + ApkU32(Count) + Digests);
end;

procedure AddApkEntry(var Entries: TApkEntries; const Name, Data: string);
begin
  SetLength(Entries, Length(Entries) + 1);
  Entries[High(Entries)].Name := Name;
  Entries[High(Entries)].Data := Data;
end;

{ the entries stored: their local headers and data (Align: each one's data 4-byte aligned, by its header's extra
  field), the central directory }
procedure ZipParts(const Entries: TApkEntries; Align: Boolean; out Body, CD: string);
var
  I, Extra: Integer;
  Crc, Ofs, DosTime: Cardinal;
begin
  DosTime := DateTimeToFileDate(Now);
  Body := '';
  CD := '';
  for I := 0 to High(Entries) do
    with Entries[I] do
    begin
      Ofs := Length(Body);
      Crc := Crc32(Data);
      if Align then Extra := (4 - (Length(Body) + 30 + Length(Name)) mod 4) mod 4 else Extra := 0;
      Body := Body + ApkU32($04034B50) + ApkU16(10) + ApkU16(0) + ApkU16(0) + ApkU32(DosTime) + ApkU32(Crc) +
        ApkU32(Length(Data)) + ApkU32(Length(Data)) + ApkU16(Length(Name)) + ApkU16(Extra) + Name +
        StringOfChar(#0, Extra) + Data;
      CD := CD + ApkU32($02014B50) + ApkU16(20) + ApkU16(10) + ApkU16(0) + ApkU16(0) + ApkU32(DosTime) +
        ApkU32(Crc) + ApkU32(Length(Data)) + ApkU32(Length(Data)) + ApkU16(Length(Name)) + ApkU16(0) + ApkU16(0) +
        ApkU16(0) + ApkU16(0) + ApkU32(0) + ApkU32(Ofs) + Name;
    end;
end;

{ the end of the central directory }
function ZipEnd(Count: Integer; const CD: string; CdOfs: Cardinal): string;
begin
  Result := ApkU32($06054B50) + ApkU16(0) + ApkU16(0) + ApkU16(Count) + ApkU16(Count) + ApkU32(Length(CD)) +
    ApkU32(CdOfs) + ApkU16(0);
end;

function ApkZip(const Entries: TApkEntries): string;
var
  Body, CD: string;
begin
  ZipParts(Entries, False, Body, CD);
  Result := Body + CD + ZipEnd(Length(Entries), CD, Length(Body));
end;

function ApkBuild(const Entries: TApkEntries; Signer: TApkSigner): string;
const
  RsaPkcs1Sha256 = $0103;
  V2BlockId = $7109871A;
var
  Body, CD, SignedData, Signer1, Pairs, Block: string;
begin
  ZipParts(Entries, True, Body, CD);
  SignedData := LP(LP(ApkU32(RsaPkcs1Sha256) + LP(ChunkedDigest([Body, CD, ZipEnd(Length(Entries), CD,
    Length(Body))])))) + LP(LP(Signer.Certificate)) + LP('');
  Signer1 := LP(SignedData) + LP(LP(ApkU32(RsaPkcs1Sha256) + LP(Signer.Sign(SignedData)))) +
    LP(Signer.PublicKeyInfo);
  Pairs := LP(LP(Signer1));
  Pairs := ApkU64(4 + Length(Pairs)) + ApkU32(V2BlockId) + Pairs;
  Block := ApkU64(Length(Pairs) + 8 + 16) + Pairs + ApkU64(Length(Pairs) + 8 + 16) + 'APK Sig Block 42';
  Result := Body + Block + CD + ZipEnd(Length(Entries), CD, Length(Body) + Length(Block));
end;

end.
