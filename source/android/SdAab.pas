{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdAab;

{ D6 Studio - an Android App Bundle (.aab), the package Google Play takes, written without Android's tools.

  * The base module of one program: its manifest in aapt2's proto XML (base/manifest/AndroidManifest.xml, from
    SdApk's element tree), its DEX (base/dex), assets (base/assets), the launcher icon (base/res) and its resource
    table (base/resources.pb); BundleConfig.pb at the root.
  * Signed as a JAR (META-INF/MANIFEST.MF, CERT.SF, CERT.RSA: SHA-256 with RSA), as jarsigner signs a bundle with an
    upload key; Google Play signs the APKs it makes of it with the program's own key.

  The messages are those of aapt2's Resources.proto and bundletool's config.proto, written field by field. }

interface

uses
  SysUtils, Classes, SdApk;

const
  { the bundletool whose format the bundle follows }
  AabBundletoolVersion = '1.18.3';

{ the signed bundle of a program: Manifest its manifest's tree (SdApk.ApkManifest), Files the entries of its APK but
  the manifest and the resource table - classes.dex, assets/..., the launcher icon at ApkIconPath when Icon }
function AabBuild(Manifest: TAxmlNode; const Package: string; const Files: TApkEntries; Icon: Boolean;
  Signer: TApkSigner): string;
{ its parts: the proto XML of a manifest, the resource table of the launcher icon, the bundle's configuration }
function AabManifest(Root: TAxmlNode): string;
function AabResourceTable(const Package: string): string;
function AabBundleConfig: string;
{ the entries with the JAR signature's three in front of them }
function JarSigned(const Entries: TApkEntries; Signer: TApkSigner): TApkEntries;

implementation

uses
  BCrypt;

{ ---- protocol buffers ---------------------------------------------------------------------------------------- }

function PbVarint(V: Int64): string;
begin
  Result := '';
  { shr is logical: a negative int32, sign-extended, takes ten bytes as protobuf writes it }
  while (V < 0) or (V >= $80) do
  begin
    Result := Result + Chr(Byte(V and $7F) or $80);
    V := V shr 7;
  end;
  Result := Result + Chr(Byte(V));
end;

{ a varint field, written even when 0 (a oneof's) }
function PbInt(Field: Integer; V: Int64): string;
begin
  Result := PbVarint(Field shl 3) + PbVarint(V);
end;

{ a varint field of proto3: nothing for 0, its default }
function PbOpt(Field: Integer; V: Int64): string;
begin
  if V = 0 then Result := '' else Result := PbInt(Field, V);
end;

{ a length-delimited field: a message, a string (UTF-8) or bytes }
function PbMsg(Field: Integer; const S: string): string;
begin
  Result := PbVarint(Field shl 3 or 2) + PbVarint(Length(S)) + S;
end;

{ ---- the manifest -------------------------------------------------------------------------------------------- }

{ aapt2's XmlAttribute: its text, the framework's id, the compiled value (a Primitive or a Reference); a string has
  its text alone, as aapt2 leaves it }
function PbAttr(A: TAxmlAttr): string;
var
  Value, Item: string;
begin
  Item := '';
  case A.Kind of
    axInt:
      begin
        Value := IntToStr(Integer(A.I));
        Item := PbMsg(7, PbInt(6, Integer(A.I)));             // prim.int_decimal_value
      end;
    axHex:
      begin
        Value := '0x' + LowerCase(IntToHex(A.I, 8));
        Item := PbMsg(7, PbInt(7, A.I));                      // prim.int_hexadecimal_value
      end;
    axBool:
      begin
        if A.I <> 0 then Value := 'true' else Value := 'false';
        Item := PbMsg(7, PbInt(8, Ord(A.I <> 0)));            // prim.boolean_value
      end;
    axRef:
      begin
        Value := '@' + A.S;
        Item := PbMsg(1, PbOpt(2, A.I) + PbMsg(3, A.S));      // ref: id, name
      end;
  else
    Value := A.S;
  end;
  Result := '';
  if A.Android then Result := PbMsg(1, AndroidNs);
  Result := Result + PbMsg(2, A.Name) + PbMsg(3, Value);
  if A.Android then Result := Result + PbOpt(5, AxmlAttrId(A.Name));
  if Item <> '' then Result := Result + PbMsg(6, Item);
end;

{ aapt2's XmlElement; the root declares the android namespace }
function PbElement(Node: TAxmlNode; Root: Boolean): string;
var
  I: Integer;
begin
  Result := '';
  if Root then Result := PbMsg(1, PbMsg(1, 'android') + PbMsg(2, AndroidNs));
  Result := Result + PbMsg(3, Node.Name);
  for I := 0 to Node.AttrCount - 1 do Result := Result + PbMsg(4, PbAttr(Node.Attrs[I]));
  for I := 0 to Node.ChildCount - 1 do Result := Result + PbMsg(5, PbMsg(1, PbElement(Node.Children[I], False)));
end;

function AabManifest(Root: TAxmlNode): string;
begin
  Result := PbMsg(1, PbElement(Root, True));
end;

{ ---- the resource table, the configuration ------------------------------------------------------------------- }

function AabResourceTable(const Package: string): string;
const
  PngFile = 1;                     // FileReference.Type PNG
var
  Entry, Typ: string;
begin
  { the entry: its id, name and one value - the PNG for the default configuration (an empty Configuration) }
  Entry := PbMsg(1, PbOpt(1, ApkIconId and $FFFF)) + PbMsg(2, ApkIconName) +
    PbMsg(6, PbMsg(1, '') + PbMsg(2, PbMsg(4, PbMsg(5, PbMsg(1, ApkIconPath) + PbInt(2, PngFile)))));
  Typ := PbMsg(1, PbOpt(1, (ApkIconId shr 16) and $FF)) + PbMsg(2, ApkIconType) + PbMsg(3, Entry);
  Result := PbMsg(2, PbMsg(1, PbOpt(1, ApkIconId shr 24)) + PbMsg(2, Package) + PbMsg(3, Typ));
end;

function AabBundleConfig: string;
begin
  Result := PbMsg(1, PbMsg(2, AabBundletoolVersion));         // bundletool.version
end;

{ ---- the JAR signature --------------------------------------------------------------------------------------- }

{ a header line of a JAR's manifest: 72 bytes at most, the rest on lines that begin with a space }
function JarLine(const S: string): string;
var
  P: Integer;
begin
  Result := Copy(S, 1, 72) + #13#10;
  P := 73;
  while P <= Length(S) do
  begin
    Result := Result + ' ' + Copy(S, P, 71) + #13#10;
    Inc(P, 71);
  end;
end;

function Sha256(const Data: string): string;
begin
  Result := ApkBase64(ApkSha(BCRYPT_SHA256_ALGORITHM, Data));
end;

function JarSigned(const Entries: TApkEntries; Signer: TApkSigner): TApkEntries;
var
  I: Integer;
  Main, Mf, Sf, Section: string;
begin
  Main := JarLine('Manifest-Version: 1.0') + JarLine('Created-By: D6 Studio') + #13#10;
  Mf := Main;
  Sf := '';
  for I := 0 to High(Entries) do
  begin
    Section := JarLine('Name: ' + Entries[I].Name) + JarLine('SHA-256-Digest: ' + Sha256(Entries[I].Data)) + #13#10;
    Mf := Mf + Section;
    Sf := Sf + JarLine('Name: ' + Entries[I].Name) + JarLine('SHA-256-Digest: ' + Sha256(Section)) + #13#10;
  end;
  Sf := JarLine('Signature-Version: 1.0') + JarLine('Created-By: D6 Studio') +
    JarLine('SHA-256-Digest-Manifest: ' + Sha256(Mf)) +
    JarLine('SHA-256-Digest-Manifest-Main-Attributes: ' + Sha256(Main)) + #13#10 + Sf;
  Result := nil;
  AddApkEntry(Result, 'META-INF/MANIFEST.MF', Mf);
  AddApkEntry(Result, 'META-INF/CERT.SF', Sf);
  AddApkEntry(Result, 'META-INF/CERT.RSA', Signer.SignedData(Sf));
  for I := 0 to High(Entries) do AddApkEntry(Result, Entries[I].Name, Entries[I].Data);
end;

{ ---- the bundle ---------------------------------------------------------------------------------------------- }

function AabBuild(Manifest: TAxmlNode; const Package: string; const Files: TApkEntries; Icon: Boolean;
  Signer: TApkSigner): string;
var
  Entries: TApkEntries;
  I: Integer;
  Name: string;
begin
  Entries := nil;
  AddApkEntry(Entries, 'BundleConfig.pb', AabBundleConfig);
  AddApkEntry(Entries, 'base/manifest/AndroidManifest.xml', AabManifest(Manifest));
  for I := 0 to High(Files) do
  begin
    Name := Files[I].Name;
    { a module's DEX files lie in its dex folder, the rest where an APK has them }
    if (Pos('/', Name) = 0) and SameText(ExtractFileExt(Name), '.dex') then Name := 'dex/' + Name;
    AddApkEntry(Entries, 'base/' + Name, Files[I].Data);
  end;
  if Icon then AddApkEntry(Entries, 'base/resources.pb', AabResourceTable(Package));
  Result := ApkZip(JarSigned(Entries, Signer));
end;

end.
