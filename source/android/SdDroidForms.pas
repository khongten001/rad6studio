{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SdDroidForms;

{ D6 Studio - a form's text (.dfm) as the Pascal of its _DfmLoad method, which the Android compiler adds to the form's
  unit: the root's properties set, then each component made, named, given its parent and its properties, in the
  text's order; a property that names another component of the form is set after all are made, as Delphi's reader
  fixes such references up. One line of Pascal, so that the unit's lines keep their numbers. Properties the Android classes do not
  have are left to the compiler, which skips an assignment it cannot make in this method. A picture (Picture.Data)
  becomes an asset of the APK, which the method loads. }

interface

uses
  SysUtils, Classes, SdDfmText;

type
  { a file of the APK's assets: its name is the list's string }
  TDroidAsset = class
  public
    Data: string;
  end;

{ the method's text, FormClass the root's class; '' and Err when the text is no form text. The form's pictures are
  added to Assets (a TDroidAsset each, owned by the caller) }
function DfmLoaderText(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;
{ the statements that give a running form what its text NewDfm changed from OldDfm, the text its program was built with -
  for a 'with' of the form: its own properties bare, its components' by their paths -; '' when nothing changed. Why: what
  only a new package can change (a component added, removed, of another class or in another place, a property back at
  its default, a picture, an event's handler) - no text then; Err: a text that cannot be read. Frames: the frames whose
  own texts changed (their classes; nil none) - a frame of theirs placed on the form gets all the form gives it again,
  after the frame's changes }
function DfmReloadText(const OldDfm, NewDfm: string; Frames: TStrings; out FormClass, Why, Err: string): string;

{ the same method written as C++, for a C++ form: the body of TForm1::_DfmLoad. Member access is '.' - the C++
  front end treats a.b and a->b alike; strings are C++-quoted; a component is made with new TClass(this). }
function DfmLoaderTextCpp(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;

{ a complete C++ Android form program from a .dfm: a class <FormClass> : public TForm that declares a field per
  component the form news, a constructor TForm1(TComponent *Owner), _DfmLoad (from DfmLoaderTextCpp) and an int main()
  that news the form and Shows it. This is what a new C++ form project starts as; FormClass is the .dfm's root class.
  False and Err when the text is no form text. }
function SdCppFormProjectSource(const Dfm: string; out CppSource, FormClass, Err: string): Boolean;

{ the same, but keeping the methods the project's .cpp already holds after its main(): the class fields, _DfmLoad and
  the event wiring are made anew from the Dfm (the form is the designer's current text), the methods the user wrote
  (void __fastcall TForm1::Button1Click(TObject *Sender) with its body) are kept and the class declares them - so
  editing the form and running keeps the code. ExistingCpp is the project's .cpp ('' when it has none yet). }
function SdCppFormProjectSourceMerged(const Dfm, ExistingCpp: string; out CppSource, FormClass, Err: string): Boolean;

{ write a new C++ Android form project to Dir: <ProjName>.cpp from SdCppFormProjectSource of DfmFile, and the .dfm
  copied to <ProjName>.dfm (its root form stays Form1: TForm1). False (and Err) when the .dfm cannot be read. }
function WriteCppAndroidFormProject(const Dir, ProjName, DfmFile: string; out Err: string): Boolean;

{ write a starter C++ Android form project at CppFileName (the .cpp): a blank TForm1 form (<Proj>.dfm) and its C++ source
  (<Proj>.cpp), as New Items' C++ Android Application writes them. False (and Err) when the files cannot be written. }
function NewCppAndroidFormProject(const CppFileName: string; out Err: string): Boolean;

{ a minimal blank TForm1 form's text (ClientWidth/ClientHeight set, so no Windows frame math is needed) }
function NewBlankCppFormDfm(const Caption: string): string;

{ Into (sorted): the components of the Android runtime in RtlDir - the classes its units declare that descend from
  TComponent -, which a form of an Android program can hold }
procedure AndroidComponentClasses(const RtlDir: string; Into: TStrings);
{ Into: the Android runtime's bases of components of one's own - their units on a project's search path, their design
  package installed -, whose descendants the palette offers an Android program too }
procedure AndroidComponentBases(Into: TStrings);

implementation

uses
  Windows, ShellScaling, Utf8Mode, SdResImage;

const
  { properties of the designer or of Windows, never the program's on Android: the first three the form's only (a
    control's Left, Top and Position - a progress bar's, a track bar's - are its own) }
  Skipped: array[0..11] of string = ('Left', 'Top', 'Position', 'OldCreateOrder', 'PixelsPerInch', 'TextHeight',
    'Font.Charset', 'Font.Name', 'Scaled', 'TabOrder', 'DesignSize', 'ParentColor');

{ AutoScroll is the form's alone: its scroll range reaching every control, as on Windows }
function IsSkipped(const Path: string; Root: Boolean): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(Skipped) do
    if SameText(Path, Skipped[I]) and (Root or (I > 2)) then Exit;
  Result := not Root and SameText(Path, 'AutoScroll');
end;

{ the items of a list value ('a' 'b' ...): one per line, a '+' at a line's end joins the next }
procedure ListItems(const Raw: string; Items: TStrings);
var
  Lines: TStringList;
  I: Integer;
  S, Item: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := Raw;
    Item := '';
    for I := 0 to Lines.Count - 1 do
    begin
      S := Trim(Lines[I]);
      if (S <> '') and (S[1] = '(') then S := Trim(Copy(S, 2, MaxInt));
      if (S <> '') and (S[Length(S)] = ')') and ((Length(S) = 1) or (S[Length(S) - 1] <> '''') or
        (I = Lines.Count - 1)) then
        S := Trim(Copy(S, 1, Length(S) - 1));
      if S = '' then Continue;
      if S[Length(S)] = '+' then
      begin
        Item := Item + Trim(Copy(S, 1, Length(S) - 1)) + ' + ';
        Continue;
      end;
      Items.Add(Item + S);
      Item := '';
    end;
  finally
    Lines.Free;
  end;
end;

type
  { what the loader's text is made with }
  TLoaderText = record
    FormName: string;
    Assets: TStrings;
    Names: TStringList;            // the form's components, sorted
    Late: string;                  // the references to them, set at the end
    { the form's scroll position its text was saved at (VertScrollBar / HorzScrollBar.Position): its own controls'
      places are the scrolled ones, as the VCL keeps them, and get it added back }
    ScrollX, ScrollY: Integer;
    Shift: Boolean;                // the object's places are the form's own controls' (scrolled)
    { a running form's (DfmReloadText): its lists and collections cleared first, its pictures left as they are - they
      are the package's assets -, the form left shown }
    Reload: Boolean;
  end;

procedure CollectNames(Obj: TDfmObject; Names: TStrings);
var
  I: Integer;
  C: TDfmObject;
begin
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    Names.Add(C.Name);
    { an inline frame's own components are the frame's }
    if C.Kind = dokObject then CollectNames(C, Names);
  end;
end;

{ the bytes of a binary value: its hex digits }
function HexBytes(const Raw: string): string;
var
  I, N: Integer;
  Hex: string;
begin
  Hex := '';
  for I := 1 to Length(Raw) do
    if Raw[I] in ['0'..'9', 'A'..'F', 'a'..'f'] then Hex := Hex + Raw[I];
  SetLength(Result, Length(Hex) div 2);
  for I := 1 to Length(Result) do
  begin
    N := StrToInt('$' + Copy(Hex, I * 2 - 1, 2));
    Result[I] := Chr(N);
  end;
end;

{ a graphic's file in its data - Picture.Data: the graphic's class name (a short string; Named), then for most classes
  the file's size (4 bytes) and the file; a bitmap's Data (Glyph.Data): the size and the file -; '' when Android cannot
  show it (a metafile) }
function PictureFile(const Data: string; Named: Boolean; out Ext: string): string;
var
  N: Integer;
begin
  Result := '';
  Ext := '';
  if Data = '' then Exit;
  if Named then
  begin
    N := Ord(Data[1]);
    Result := Copy(Data, N + 2, MaxInt);
  end
  else
    Result := Data;
  if (Length(Result) >= 4) and (Ord(Result[1]) or Ord(Result[2]) shl 8 or Ord(Result[3]) shl 16 or
    Ord(Result[4]) shl 24 = Length(Result) - 4) then
    Result := Copy(Result, 5, MaxInt);
  if Copy(Result, 1, 2) = 'BM' then Ext := '.bmp'
  else if Copy(Result, 1, 2) = #$FF#$D8 then Ext := '.jpg'
  else if Copy(Result, 1, 4) = #$89'PNG' then Ext := '.png'
  else if Copy(Result, 1, 4) = 'GIF8' then Ext := '.gif'
  else if Copy(Result, 1, 4) = #0#0#1#0 then Ext := '.ico'
  else Result := '';
end;

{ Data an asset of the APK named Name }
procedure AddAsset(const Name, Data: string; Assets: TStrings);
var
  A: TDroidAsset;
begin
  A := TDroidAsset.Create;
  A.Data := Data;
  Assets.AddObject(Name, A);
end;

{ Target's graphic property Prop (Picture, its Data with the class's name; Glyph, a bitmap's): the graphic as an asset,
  the statement that loads it }
function PictureLoad(const Raw, Target, Prop, FormName: string; Assets: TStrings): string;
var
  Data, Ext, Name: string;
begin
  Result := '';
  if Assets = nil then Exit;
  Data := PictureFile(HexBytes(Raw), SameText(Prop, 'Picture'), Ext);
  if Data = '' then Exit;
  Name := 'd7/' + FormName + '.' + Target;
  if not SameText(Prop, 'Picture') then Name := Name + '.' + Prop;
  Name := Name + Ext;
  AddAsset(Name, Data, Assets);
  Result := Target + '.' + Prop + '.LoadFromAsset(''' + Name + '''); ';
end;

{ the length of the bitmap file at P of D: its headers, colours and pixels (the file header's size is not to be trusted
  in an image list's data) }
function BmpLength(const D: string; P: Integer): Integer;
var
  Info, W, H, Bits, Pal, Used: Integer;
begin
  Info := Integer(GetD(D, P + 14));
  W := Integer(GetD(D, P + 18));
  H := Abs(Integer(GetD(D, P + 22)));
  Bits := GetW(D, P + 28);
  Used := Integer(GetD(D, P + 46));
  Pal := 0;
  if Bits <= 8 then
  begin
    if Used = 0 then Used := 1 shl Bits;
    Pal := Used * 4;
  end
  else if (GetD(D, P + 30) = BI_BITFIELDS) and (Info = 40) then Pal := 12;
  Result := 14 + Info + Pal + ((W * Bits + 31) div 32) * 4 * H;
end;

{ an image list's Bitmap, ImageList_Write's: its header ('IL', the count, the images' size, the flags), the images'
  bitmap - images side by side in rows - and, masked, the mask's: the images as one PNG in a row, transparent where the
  mask is set }
function ImageListPng(const D: string): string;
var
  Count, CX, CY, Flags, P, L, PerRow, I, X, Y, SX, SY: Integer;
  Img, Mask, Strip: TSdImage;
  C: Cardinal;
begin
  Result := '';
  if (Copy(D, 1, 2) <> 'IL') or (Copy(D, 29, 2) <> 'BM') then Exit;
  Count := GetW(D, 5);
  CX := GetW(D, 11);
  CY := GetW(D, 13);
  Flags := GetW(D, 19);
  if (Count = 0) or (CX = 0) or (CY = 0) then Exit;
  Mask := nil;
  Strip := nil;
  P := 29;
  L := BmpLength(D, P);
  Img := DibToImage(Copy(D, P + 14, L - 14), False);
  try
    P := P + L;
    if (Flags and 1 <> 0) and (Copy(D, P, 2) = 'BM') then Mask := DibToImage(Copy(D, P + 14, BmpLength(D, P) - 14), False);
    PerRow := Img.Width div CX;
    if PerRow < 1 then PerRow := 1;
    Strip := TSdImage.Create(Count * CX, CY, 32);
    for I := 0 to Count - 1 do
      for Y := 0 to CY - 1 do
        for X := 0 to CX - 1 do
        begin
          SX := (I mod PerRow) * CX + X;
          SY := (I div PerRow) * CY + Y;
          C := Img.Pixel(SX, SY);
          if (Mask <> nil) and (Mask.Pixel(SX, SY) and $FFFFFF <> 0) then C := 0
          else if Img.BitCount < 32 then C := C or $FF000000;
          Strip.SetPixel(I * CX + X, Y, C);
        end;
    Strip.Png := True;
    Result := ImageToPng(Strip);
  finally
    Strip.Free;
    Mask.Free;
    Img.Free;
  end;
end;

{ an image list's images as an asset, the statement that loads them }
function ImageListLoad(const Raw, Target, FormName: string; Assets: TStrings): string;
var
  Png, Name: string;
begin
  Result := '';
  if Assets = nil then Exit;
  try
    Png := ImageListPng(HexBytes(Raw));
  except
    on EResImage do Png := '';
  end;
  if Png = '' then Exit;
  Name := 'd7/' + FormName + '.' + Target + '.png';
  AddAsset(Name, Png, Assets);
  Result := Target + '.LoadFromAsset(''' + Name + '''); ';
end;

{ a property's value as Pascal: a string's quoted (DfmQuote), a number, set or name as written }
function PropValue(P: TDfmProp): string;
begin
  if P.Kind = dvkString then Result := DfmQuote(DfmDecode(P.Raw)) else Result := Trim(P.Raw);
end;

{ collection P of Obj (Panels, Columns): an item added for each of its text, its properties set on it }
function CollectionItems(Obj: TDfmObject; P: TDfmProp; const Path: string): string;
var
  Lines: TStringList;
  I, K, N: Integer;
  Q: TDfmProp;
  Prefix: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := P.Raw;
    N := 0;
    for I := 0 to Lines.Count - 1 do
      if SameText(Trim(Lines[I]), 'item') or SameText(Trim(Lines[I]), '<item') then Inc(N);
  finally
    Lines.Free;
  end;
  Prefix := P.Path + '.';
  for I := 0 to N - 1 do
  begin
    Result := Result + 'with ' + Path + '.Add do begin ';
    for K := 0 to Obj.Props.Count - 1 do
    begin
      Q := Obj.Props[K];
      if (Q.Item <> I) or not SameText(Copy(Q.Path, 1, Length(Prefix)), Prefix) then Continue;
      if not (Q.Kind in [dvkString, dvkNumber, dvkSet, dvkName]) then Continue;
      Result := Result + Copy(Q.Path, Length(Prefix) + 1, MaxInt) + ' := ' + PropValue(Q) + '; ';
    end;
    Result := Result + 'end; ';
  end;
end;

{ a text of Delphi 7's list items in the system code page, as Pascal }
function AnsiQuoted(const S: string): string;
var
  W: WideString;
  N: Integer;
begin
  if S = '' then
  begin
    Result := '''''';
    Exit;
  end;
  N := MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), nil, 0);
  SetLength(W, N);
  if N > 0 then MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), PWideChar(W), N);
  Result := DfmQuote(W);
end;

{ a list view's Items.Data, Delphi 7's TListItems.WriteData: its size and count, then for each item its image, state and
  overlay indexes, its subitems' count, its data pointer and its caption (a short string), then its subitems (short
  strings) - each an item added with its caption and subitems }
function ListItemsLoad(const Raw, Target: string): string;
var
  D: string;
  Count, I, J, P, Subs, Image, Len: Integer;

  function Int32(At: Integer): Integer;
  begin
    if At + 3 > Length(D) then Result := 0
    else Result := Ord(D[At]) or Ord(D[At + 1]) shl 8 or Ord(D[At + 2]) shl 16 or Ord(D[At + 3]) shl 24;
  end;

  function ShortStr(var At: Integer): string;
  begin
    if At > Length(D) then
    begin
      Result := '';
      Exit;
    end;
    Len := Ord(D[At]);
    Result := Copy(D, At + 1, Len);
    Inc(At, Len + 1);
  end;

begin
  Result := '';
  D := HexBytes(Raw);
  Count := Int32(5);
  P := 9;
  for I := 0 to Count - 1 do
  begin
    if P + 20 > Length(D) then Exit;
    Image := Int32(P);
    Subs := Int32(P + 12);
    Inc(P, 20);
    Result := Result + 'with ' + Target + '.Items.Add do begin Caption := ' + AnsiQuoted(ShortStr(P)) + '; ';
    if Image <> -1 then Result := Result + 'ImageIndex := ' + IntToStr(Image) + '; ';
    for J := 0 to Subs - 1 do Result := Result + 'SubItems.Add(' + AnsiQuoted(ShortStr(P)) + '); ';
    Result := Result + 'end; ';
  end;
end;

{ a tree view's Items.Data, Delphi 7's TTreeNodes.WriteData: the roots' count, then each node - its size, its image,
  selected, state and overlay indexes, its data pointer, its children's count, its text (a short string) - followed by
  its children: each node added under its parent, named by its index in the tree's order (the order they are added in) }
function TreeNodesLoad(const Raw, Target: string): string;
var
  D, S, Acc: string;
  P, Made: Integer;

  function Int32(At: Integer): Integer;
  begin
    if At + 3 > Length(D) then Result := 0
    else Result := Ord(D[At]) or Ord(D[At + 1]) shl 8 or Ord(D[At + 2]) shl 16 or Ord(D[At + 3]) shl 24;
  end;

  procedure Node(Parent: Integer);
  var
    Size, Image, Selected, Children, Len, Me, I: Integer;
    Text, Props: string;
  begin
    if P + 32 > Length(D) then Exit;
    Size := Int32(P);
    Image := Int32(P + 4);
    Selected := Int32(P + 8);
    Children := Int32(P + 24);
    Len := Ord(D[P + 28]);
    Text := Copy(D, P + 29, Len);
    Inc(P, 4 + Size);
    if Parent < 0 then S := Target + '.Items.AddChild(nil, '
    else S := Target + '.Items.AddChild(' + Target + '.Items[' + IntToStr(Parent) + '], ';
    S := S + AnsiQuoted(Text) + ')';
    Props := '';
    if Image <> -1 then Props := Props + 'ImageIndex := ' + IntToStr(Image) + '; ';
    if Selected <> -1 then Props := Props + 'SelectedIndex := ' + IntToStr(Selected) + '; ';
    if Props <> '' then Acc := Acc + 'with ' + S + ' do begin ' + Props + 'end; '
    else Acc := Acc + S + '; ';
    Me := Made;
    Inc(Made);
    for I := 0 to Children - 1 do Node(Me);
  end;

var
  Roots, I: Integer;
begin
  Acc := '';
  D := HexBytes(Raw);
  Roots := Int32(1);
  P := 5;
  Made := 0;
  for I := 0 to Roots - 1 do Node(-1);
  Result := Acc;
end;

{ Obj's properties as assignments to Target ('': the form itself); Old: Obj in the text the program runs with - only the
  properties whose value differs from Old's (nil: every one) }
function Assignments(Obj: TDfmObject; const Target: string; Root: Boolean; var L: TLoaderText;
  Old: TDfmObject = nil): string;
var
  I, J: Integer;
  P: TDfmProp;
  Path, Value: string;
  Items: TStringList;
begin
  Result := '';
  Items := TStringList.Create;
  try
    for I := 0 to Obj.Props.Count - 1 do
    begin
      P := Obj.Props[I];
      if P.Item >= 0 then Continue;
      Path := P.Path;
      if IsSkipped(Path, Root) then Continue;
      if (Old <> nil) and (Old.FindProp(P.Path) <> nil) and (Trim(Old.FindProp(P.Path).Raw) = Trim(P.Raw)) then Continue;
      if L.Reload and Root and SameText(Path, 'Visible') then Continue;
      if Target <> '' then Path := Target + '.' + Path;
      case P.Kind of
        dvkString, dvkNumber, dvkSet:
          begin
            Value := PropValue(P);
            if L.Shift and SameText(P.Path, 'Left') then Value := IntToStr(StrToIntDef(Value, 0) + L.ScrollX)
            else if L.Shift and SameText(P.Path, 'Top') then Value := IntToStr(StrToIntDef(Value, 0) + L.ScrollY);
          end;
        dvkName:
          begin
            Value := Trim(P.Raw);
            if not SameText(Copy(P.Path, 1, 2), 'On') and (L.Names.IndexOf(Value) >= 0) then
            begin
              L.Late := L.Late + Path + ' := ' + Value + '; ';
              Continue;
            end;
          end;
        dvkList:
          begin
            if SameText(Copy(Path, Length(Path) - 7, 8), '.Strings') then
            begin
              Items.Clear;
              ListItems(P.Raw, Items);
              { as the VCL's reader: the list's own lines (a value list editor's titles) replaced }
              Result := Result + Copy(Path, 1, Length(Path) - 8) + '.Clear; ';
              for J := 0 to Items.Count - 1 do
                Result := Result + Copy(Path, 1, Length(Path) - 8) + '.Add(' + Items[J] + '); ';
            end;
            Continue;
          end;
        dvkBinary:
          begin
            { a reload's pictures are the program's assets: they need a new package (DfmReloadText) }
            if (SameText(P.Path, 'Picture.Data') or SameText(P.Path, 'Glyph.Data')) and not Root then
            begin
              if not L.Reload then
                Result := Result + PictureLoad(P.Raw, Target, Copy(P.Path, 1, Pos('.', P.Path) - 1), L.FormName,
                  L.Assets);
            end
            else if SameText(P.Path, 'Items.Data') and not Root and
              (SameText(Obj.ClassName, 'TListView') or SameText(Obj.ClassName, 'TTreeView')) then
            begin
              if L.Reload then Result := Result + Target + '.Items.Clear; ';
              if SameText(Obj.ClassName, 'TListView') then Result := Result + ListItemsLoad(P.Raw, Target)
              else Result := Result + TreeNodesLoad(P.Raw, Target);
            end
            else if SameText(P.Path, 'Bitmap') and SameText(Obj.ClassName, 'TImageList') and not Root and
              not L.Reload then
              Result := Result + ImageListLoad(P.Raw, Target, L.FormName, L.Assets);
            Continue;
          end;
        dvkCollection:
          begin
            if L.Reload then Result := Result + Path + '.Clear; ';
            Result := Result + CollectionItems(Obj, P, Path);
            Continue;
          end;
      else
        Continue;
      end;
      Result := Result + Path + ' := ' + Value + '; ';
    end;
  finally
    Items.Free;
  end;
end;

{ the root's client size when its text has only the window's: a form with AutoScroll (Delphi 7's default) stores Width
  and Height, its frame, caption and menu bar included. The frame is Windows' for the form's border style and menu at
  the text's PixelsPerInch - what the VCL gives the form when it reads that text -, so the client area is the designed
  one, which the program fits to the device's width }
function RootClientSize(Root: TDfmObject): string;
const
  { the window styles of TCustomForm.CreateParams by BorderStyle }
  Styles: array[0..5] of record Name: string; Style, ExStyle: DWORD; end = (
    (Name: 'bsNone'; Style: WS_POPUP; ExStyle: 0),
    (Name: 'bsSingle'; Style: WS_CAPTION or WS_BORDER; ExStyle: 0),
    (Name: 'bsSizeable'; Style: WS_CAPTION or WS_THICKFRAME; ExStyle: 0),
    (Name: 'bsDialog'; Style: WS_POPUP or WS_CAPTION; ExStyle: WS_EX_DLGMODALFRAME),
    (Name: 'bsToolWindow'; Style: WS_CAPTION or WS_BORDER; ExStyle: WS_EX_TOOLWINDOW),
    (Name: 'bsSizeToolWin'; Style: WS_CAPTION or WS_THICKFRAME; ExStyle: WS_EX_TOOLWINDOW));
var
  W, H, Ppi: TDfmProp;
  Border: string;
  I, Kind, Dpi: Integer;
  Frame: TRect;
begin
  Result := '';
  W := Root.FindProp('Width');
  H := Root.FindProp('Height');
  if (W = nil) or (H = nil) or (Root.FindProp('ClientWidth') <> nil) or (Root.FindProp('ClientHeight') <> nil) then Exit;
  Kind := 2;
  if Root.FindProp('BorderStyle') <> nil then
  begin
    Border := Trim(Root.FindProp('BorderStyle').Raw);
    for I := 0 to High(Styles) do
      if SameText(Border, Styles[I].Name) then Kind := I;
  end;
  Dpi := 96;
  Ppi := Root.FindProp('PixelsPerInch');
  if Ppi <> nil then Dpi := StrToIntDef(Trim(Ppi.Raw), 96);
  Frame := Rect(0, 0, 0, 0);
  if not AdjustWindowRectExForDpi(Frame, Styles[Kind].Style, Root.FindProp('Menu') <> nil, Styles[Kind].ExStyle,
    Dpi) then
    Exit;
  Result := Format('ClientWidth := %d; ClientHeight := %d; ', [StrToIntDef(Trim(W.Raw), 0) - (Frame.Right - Frame.Left),
    StrToIntDef(Trim(H.Raw), 0) - (Frame.Bottom - Frame.Top)]);
end;

{ the objects inside an inline frame (Base: the frame, or a frame inline in it): the frame's own components, which its
  .dfm made - only the properties the form's text gives them -, those of a frame inline in it under that frame }
function FrameOverrides(Obj: TDfmObject; const Base: string; var L: TLoaderText): string;
var
  I: Integer;
  C: TDfmObject;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    Result := Result + Assignments(C, Base + '.' + C.Name, False, L);
    if C.Kind = dokInline then Result := Result + FrameOverrides(C, Base + '.' + C.Name, L)
    else Result := Result + FrameOverrides(C, Base, L);
  end;
end;

function Components(Obj: TDfmObject; const ParentName: string; var L: TLoaderText): string;
var
  I: Integer;
  C: TDfmObject;
  Parent: string;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    { a frame inline: made by its class - its own .dfm's components with it -, then the form's properties over the
      frame's and its components' }
    if C.Kind = dokInline then
    begin
      L.Shift := ParentName = 'Self';
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.Parent := ' + ParentName + '; ' + Assignments(C, C.Name, False, L);
      L.Shift := False;
      Result := Result + FrameOverrides(C, C.Name, L);
      Continue;
    end;
    if C.Kind <> dokObject then Continue;
    { a menu's first items belong to its Items }
    Parent := ParentName;
    if SameText(C.ClassName, 'TMenuItem') and not SameText(Obj.ClassName, 'TMenuItem') then Parent := Parent + '.Items';
    L.Shift := ParentName = 'Self';
    { a dataset's persistent fields lie inside it in the text: they belong to its Fields, as Delphi's reader gives
      them their DataSet. Such a field always has its FieldName there; a control named ...Field (a text field) does not }
    if (ParentName <> 'Self') and SameText(Copy(C.ClassName, Length(C.ClassName) - 4, 5), 'Field') and
      (C.FindProp('FieldName') <> nil) then
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.DataSet := ' + Parent + '; ' + Assignments(C, C.Name, False, L)
    { an action list's actions: its ActionList }
    else if (ParentName <> 'Self') and SameText(Copy(Obj.ClassName, Length(Obj.ClassName) - 9, 10), 'ActionList') then
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.ActionList := ' + Parent + '; ' + Assignments(C, C.Name, False, L)
    else
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.Parent := ' + Parent + '; ' + Assignments(C, C.Name, False, L);
    L.Shift := False;
    Result := Result + Components(C, C.Name, L);
  end;
end;

procedure AndroidComponentBases(Into: TStrings);
begin
  Into.Add('TMaterialControl');
  Into.Add('TMaterialComponent');
end;

procedure AndroidComponentClasses(const RtlDir: string; Into: TStrings);
var
  Parents, Lines: TStringList;
  F: TSearchRec;
  I, P: Integer;
  S, Name, Parent: string;
  Found: Boolean;
begin
  Parents := TStringList.Create;           // Name=Parent of every class declared
  Lines := TStringList.Create;
  try
    if SysUtils.FindFirst(IncludeTrailingPathDelimiter(RtlDir) + '*.pas', faAnyFile, F) = 0 then
    try
      repeat
        Lines.LoadFromFile(IncludeTrailingPathDelimiter(RtlDir) + F.Name);
        for I := 0 to Lines.Count - 1 do
        begin
          S := Trim(Lines[I]);
          P := Pos('= class(', S);
          if (P < 2) or not DfmIsName(Trim(Copy(S, 1, P - 1))) then Continue;
          Name := Trim(Copy(S, 1, P - 1));
          Parent := Copy(S, P + 8, MaxInt);
          P := Pos(',', Parent);
          if P = 0 then P := Pos(')', Parent);
          Parents.Values[Name] := Trim(Copy(Parent, 1, P - 1));
        end;
      until SysUtils.FindNext(F) <> 0;
    finally
      SysUtils.FindClose(F);
    end;
    Into.Clear;
    for I := 0 to Parents.Count - 1 do
    begin
      Name := Parents.Names[I];
      Found := False;
      Parent := Name;
      P := 0;
      while (Parent <> '') and not Found and (P < 32) do
      begin
        Found := SameText(Parent, 'TComponent');
        Parent := Parents.Values[Parent];
        Inc(P);
      end;
      if Found then Into.Add(Name);
    end;
    if Into is TStringList then TStringList(Into).Sort;
  finally
    Lines.Free;
    Parents.Free;
  end;
end;

{ L for the form of D: its components' names, the scroll position its text was saved at; Reload: for a running form }
procedure StartLoader(D: TDfmText; Assets: TStrings; Reload: Boolean; var L: TLoaderText);
begin
  L.FormName := D.Root.Name;
  L.Assets := Assets;
  L.Names.Sorted := True;
  L.Names.CaseSensitive := False;
  CollectNames(D.Root, L.Names);
  L.Late := '';
  L.ScrollX := 0;
  L.ScrollY := 0;
  L.Shift := False;
  L.Reload := Reload;
  if D.Root.FindProp('HorzScrollBar.Position') <> nil then
    L.ScrollX := StrToIntDef(Trim(D.Root.FindProp('HorzScrollBar.Position').Raw), 0);
  if D.Root.FindProp('VertScrollBar.Position') <> nil then
    L.ScrollY := StrToIntDef(Trim(D.Root.FindProp('VertScrollBar.Position').Raw), 0);
end;

{ the text on one line }
function OneLine(const S: string): string;
begin
  Result := StringReplace(StringReplace(S, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]);
end;

function DfmLoaderText(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;
var
  D: TDfmText;
  L: TLoaderText;
begin
  Result := '';
  Err := '';
  FormClass := '';
  D := TDfmText.Create(Dfm);
  L.Names := TStringList.Create;
  try
    if not D.Valid or (D.Root = nil) then
    begin
      Err := Format('The form''s text cannot be read (line %d)', [D.ErrorLine]);
      Exit;
    end;
    FormClass := D.Root.ClassName;
    StartLoader(D, Assets, False, L);
    Result := 'procedure ' + FormClass + '._DfmLoad; begin ' + Assignments(D.Root, '', True, L) + RootClientSize(D.Root);
    Result := OneLine(Result + Components(D.Root, 'Self', L) + L.Late + 'end;');
  finally
    L.Names.Free;
    D.Free;
  end;
end;

{ ---- the C++ writer ------------------------------------------------------------------------------------------- }

function CppStr(const S: string): string;
var
  I: Integer;
begin
  Result := '"';
  for I := 1 to Length(S) do
    case S[I] of
      '\': Result := Result + '\\';
      '"': Result := Result + '\"';
      #9: Result := Result + '\t';
      #13: Result := Result + '\r';
      #10: Result := Result + '\n';
    else
      Result := Result + S[I];
    end;
  Result := Result + '"';
end;

{ a set in the form's text ("[fsBold, fsItalic]") as the integer the Android runtime keeps it in: a set's elements
  are its bits, in the order of Delphi's enum types - the ones the runtime declares. The sets a form's text uses are
  the font's style, a control's anchors and a form's border icons; any other name is left as it was, and the C++ front
  end reports it. }
function CppSetValue(const Path, Raw: string): string;
var
  Prop, Body, Elem, Elem2, Table, Bits: string;
  I, P, Bit, Mask: Integer;
  Ok: Boolean;
begin
  Result := Raw;
  if (Length(Raw) < 2) or (Raw[1] <> '[') then Exit;
  Prop := LowerCase(Copy(Path, LastDelimiter('.', Path) + 1, MaxInt));
  if Prop = 'style' then Table := 'fsbold=1,fsitalic=2,fsunderline=4,fsstrikeout=8'
  else if Prop = 'anchors' then Table := 'aktop=1,akleft=2,akright=4,akbottom=8'
  else if Prop = 'bordericons' then Table := 'bisystemmenu=1,biminimize=2,bimaximize=4,bihelp=8'
  else Exit;
  Body := Trim(Copy(Raw, 2, Length(Raw) - 2));
  Mask := 0;
  Ok := True;
  while Body <> '' do
  begin
    P := Pos(',', Body);
    if P = 0 then begin Elem := Trim(Body); Body := ''; end
    else begin Elem := Trim(Copy(Body, 1, P - 1)); Delete(Body, 1, P); end;
    if Elem = '' then Continue;
    Elem := LowerCase(Elem);
    Bits := Table;
    Bit := 0;
    while Bits <> '' do
    begin
      P := Pos(',', Bits);
      if P = 0 then begin Elem2 := Bits; Bits := ''; end
      else begin Elem2 := Copy(Bits, 1, P - 1); Delete(Bits, 1, P); end;
      if SameText(Copy(Elem2, 1, Pos('=', Elem2) - 1), Elem) then
      begin
        Bit := StrToIntDef(Copy(Elem2, Pos('=', Elem2) + 1, MaxInt), 0);
        Break;
      end;
    end;
    if Bit = 0 then begin Ok := False; Break; end;
    Mask := Mask or Bit;
  end;
  if Ok then Result := IntToStr(Mask);
end;

function CppAssignments(Obj: TDfmObject; const Target: string; Root: Boolean; var L: TLoaderText): string;
var
  I, J: Integer;
  P: TDfmProp;
  Path, Value: string;
  Items: TStringList;
begin
  Result := '';
  Items := TStringList.Create;
  try
    for I := 0 to Obj.Props.Count - 1 do
    begin
      P := Obj.Props[I];
      if P.Item >= 0 then Continue;
      Path := P.Path;
      if IsSkipped(Path, Root) then Continue;
      if Target <> '' then Path := Target + '.' + Path;
      case P.Kind of
        dvkString: Value := CppStr(DfmDecode(P.Raw));
        dvkNumber: Value := Trim(P.Raw);
        dvkSet: Value := CppSetValue(Path, Trim(P.Raw));
        dvkName:
          begin
            Value := Trim(P.Raw);
            { an event (OnClick ...): the handler's method pointer, wired here (Path = Button1.OnClick). The class
              declares the handler from the C++ the user writes (SdCppFormProjectSourceMerged) }
            if SameText(Copy(P.Path, 1, 2), 'On') then
            begin
              if Value = '' then Continue;
            end
            else
            begin
              if L.Names.IndexOf(Value) >= 0 then
              begin
                { a reference to another component (Menu = MainMenu1): set it once all are made }
                L.Late := L.Late + '  ' + Path + ' = ' + Value + ';'#13#10;
                Continue;
              end;
              { C++ spells the booleans lower case }
              if SameText(Value, 'True') then Value := 'true'
              else if SameText(Value, 'False') then Value := 'false';
            end;
          end;
        dvkList:
          begin
            { a string list: Path is 'X.Strings' (or the last segment of a dotted path); emit X.Add("...") }
            if (Length(Path) >= 9) and SameText(Copy(Path, Length(Path) - 7, 8), '.Strings') then
            begin
              Items.Clear;
              ListItems(P.Raw, Items);
              for J := 0 to Items.Count - 1 do
                Result := Result + '  ' + Copy(Path, 1, Length(Path) - 8) + '.Add(' +
                  CppStr(StringReplace(Items[J], '''', '', [rfReplaceAll])) + ');'#13#10;
            end;
            Continue;
          end;
      else
        Continue;   { binary (pictures) not emitted by the C++ writer yet }
      end;
      Result := Result + '  ' + Path + ' = ' + Value + ';'#13#10;
    end;
  finally
    Items.Free;
  end;
end;

function CppComponents(Obj: TDfmObject; const ParentName: string; var L: TLoaderText): string;
var
  I: Integer;
  C: TDfmObject;
  Parent: string;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if (C.Name = '') or (C.Kind <> dokObject) then Continue;
    Parent := ParentName;
    if SameText(C.ClassName, 'TMenuItem') and not SameText(Obj.ClassName, 'TMenuItem') then Parent := Parent + '.Items';
    Result := Result + '  ' + C.Name + ' = new ' + C.ClassName + '(this);'#13#10 +
      '  ' + C.Name + '.Name = ' + CppStr(C.Name) + ';'#13#10 +
      '  ' + C.Name + '.Parent = ' + Parent + ';'#13#10 +
      CppAssignments(C, C.Name, False, L) + CppComponents(C, C.Name, L);
  end;
end;

{ True when an inline frame (a dokInline object) is in Obj or under it: the C++ writer cannot take one (the frame's own
  components are its Pascal class's), so the build stops with that reason instead of a form missing the frame }
function HasInlineFrame(Obj: TDfmObject): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Obj.Children.Count - 1 do
    if (TDfmObject(Obj.Children[I]).Kind = dokInline) or HasInlineFrame(TDfmObject(Obj.Children[I])) then
    begin
      Result := True;
      Exit;
    end;
end;

function DfmLoaderTextCpp(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;
var
  D: TDfmText;
  L: TLoaderText;
  Client: string;
begin
  Result := '';
  Err := '';
  FormClass := '';
  D := TDfmText.Create(Dfm);
  L.Names := TStringList.Create;
  try
    if not D.Valid or (D.Root = nil) then
    begin
      Err := Format('The form''s text cannot be read (line %d)', [D.ErrorLine]);
      Exit;
    end;
    FormClass := D.Root.ClassName;
    if HasInlineFrame(D.Root) then
    begin
      Err := 'a frame inline in the form: the C++ front end does not take frames yet - make its components in code, or ' +
        'the form in Pascal';
      Exit;
    end;
    L.FormName := D.Root.Name;
    L.Assets := Assets;
    L.Names.Sorted := True;
    L.Names.CaseSensitive := False;
    CollectNames(D.Root, L.Names);
    L.Late := '';
    Client := StringReplace(RootClientSize(D.Root), ':=', '=', [rfReplaceAll]);
    Result := 'void ' + FormClass + '::_DfmLoad()'#13#10'{'#13#10 +
      CppAssignments(D.Root, '', True, L);
    if Client <> '' then Result := Result + '  ' + Trim(Client) + #13#10;
    Result := Result + CppComponents(D.Root, 'this', L) + L.Late + '}'#13#10;
  finally
    L.Names.Free;
    D.Free;
  end;
end;

// the text between the outermost braces of a method body (the statements DfmLoaderTextCpp wrote)
function CppInnerBody(const Body: string): string;
var
  Open, Close, K: Integer;
begin
  Open := Pos('{', Body);
  Close := 0;
  for K := Length(Body) downto 1 do
    if Body[K] = '}' then begin Close := K; Break; end;
  if (Open = 0) or (Close = 0) or (Close <= Open) then Result := ''
  else Result := Copy(Body, Open + 1, Close - Open - 1);
end;

{ one field declaration per component the body news: '  Name = new TClass(this);' -> '  TClass *Name;' }
function CppComponentFields(const Stmts: string): string;
var
  Lines: TStringList;
  I, P, Q: Integer;
  Line, N, C: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Stmts;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      P := Pos(' = new ', Line);
      if P = 0 then Continue;
      N := Trim(Copy(Line, 1, P - 1));
      C := Copy(Line, P + 7, MaxInt);
      Q := Pos('(', C);
      if Q > 0 then C := Copy(C, 1, Q - 1);
      if (N <> '') and (C <> '') then Result := Result + '  ' + C + ' *' + N + ';'#10;
    end;
  finally
    Lines.Free;
  end;
end;

function SdCppFormProjectSource(const Dfm: string; out CppSource, FormClass, Err: string): Boolean;
var
  Body, Stmts, Fields: string;
begin
  Result := False;
  CppSource := '';
  Body := DfmLoaderTextCpp(Dfm, nil, FormClass, Err);
  if Err <> '' then Exit;
  Stmts := CppInnerBody(Body);
  Fields := CppComponentFields(Stmts);
  CppSource :=
    'class ' + FormClass + ' : public TForm {'#10 +
    'public:'#10 +
    Fields +
    '  ' + FormClass + '(TComponent *Owner) { }'#10 +
    '  void _DfmLoad() {'#10 +
    Stmts +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  ' + FormClass + ' *f = new ' + FormClass + '((TComponent *)0);'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;
  Result := True;
end;

{ everything after int main() of a generated .cpp - its braces and the code inside them: the methods the user wrote
  (which a regenerated form must keep). '' when there is no main() }
function CppUserTail(const Existing: string): string;
var
  P, B, Q, Depth: Integer;
begin
  Result := '';
  P := Pos('int main', Existing);
  if P = 0 then Exit;
  B := P;
  while (B <= Length(Existing)) and (Existing[B] <> '{') do Inc(B);
  if B > Length(Existing) then Exit;
  Depth := 0;
  Q := B;
  while Q <= Length(Existing) do
  begin
    if Existing[Q] = '{' then Inc(Depth)
    else if Existing[Q] = '}' then
    begin
      Dec(Depth);
      if Depth = 0 then Break;
    end;
    Inc(Q);
  end;
  if Q >= Length(Existing) then Exit;
  Result := Trim(Copy(Existing, Q + 1, MaxInt));
end;

{ move the out-of-class method definitions a .cpp has after main() into the class body as in-class methods, and return
  them; S is left without them (its free functions stay). The C++ front end takes a method's body only when it is in the
  class (a qualified "TForm1::Button1Click" definition's body is dropped), so the form's handlers must be in-class.
  Recognises "RetType [calling convention] TForm1::Name(params) [const] and its braced body" }
function CppSplitMethods(const S, FormClass: string; out Rest: string): string;
var
  P, R, Owner, K, Q, B, E, Depth, RE, TB: Integer;
  Name, Params, RetType, Body, Word, Ptr: string;

  function IdentChar(C: Char): Boolean;
  begin
    Result := (C in ['A'..'Z', 'a'..'z', '0'..'9', '_']);
  end;
  function SpaceChar(C: Char): Boolean;
  begin
    Result := (C = ' ') or (C = #13) or (C = #10) or (C = #9);
  end;
  function IsConv(const W: string): Boolean;
  begin
    Result := SameText(W, '__fastcall') or SameText(W, '__cdecl') or SameText(W, '__stdcall') or
      SameText(W, '__pascal') or SameText(W, '__usercall');
  end;
  { RetType (with any * / &) ending just before Owner, skipping a calling-convention keyword; RetType receives the
    type text and TB its start offset }
  procedure ReturnTypeBefore(OwnerPos: Integer);
  var
    X, Y: Integer;
  begin
    Ptr := '';
    X := OwnerPos - 1;
    while (X >= 1) and SpaceChar(S[X]) do Dec(X);
    while (X >= 1) and ((S[X] = '*') or (S[X] = '&')) do
    begin
      Ptr := S[X] + Ptr;
      Dec(X);
      while (X >= 1) and SpaceChar(S[X]) do Dec(X);
    end;
    Y := X;
    while (X >= 1) and IdentChar(S[X]) do Dec(X);
    Word := Copy(S, X + 1, Y - X);
    if IsConv(Word) then
    begin
      while (X >= 1) and SpaceChar(S[X]) do Dec(X);
      while (X >= 1) and ((S[X] = '*') or (S[X] = '&')) do
      begin
        Ptr := S[X] + Ptr;
        Dec(X);
        while (X >= 1) and SpaceChar(S[X]) do Dec(X);
      end;
      Y := X;
      while (X >= 1) and IdentChar(S[X]) do Dec(X);
      Word := Copy(S, X + 1, Y - X);
    end;
    RetType := Word + Ptr;
    TB := X + 1;
  end;

begin
  Result := '';
  Rest := '';
  P := 1;
  while P <= Length(S) do
  begin
    R := Pos(FormClass + '::', Copy(S, P, MaxInt));
    Owner := 0;
    if R > 0 then Owner := P + R - 1;
    { the qualified name must start a declarator: the char before it is a space (not part of a larger word) }
    if (Owner > 0) and (Owner > 1) and not IdentChar(S[Owner - 1]) then
    begin
      K := Owner + Length(FormClass) + 2;
      while (K <= Length(S)) and IdentChar(S[K]) do Inc(K);
      Name := Copy(S, Owner + Length(FormClass) + 2, K - (Owner + Length(FormClass) + 2));
      while (K <= Length(S)) and SpaceChar(S[K]) do Inc(K);
      if (Name <> '') and (Name <> '_DfmLoad') and (K <= Length(S)) and (S[K] = '(') then
      begin
        Depth := 0;
        Q := K;
        while Q <= Length(S) do
        begin
          if S[Q] = '(' then Inc(Depth)
          else if S[Q] = ')' then begin Dec(Depth); if Depth = 0 then Break; end;
          Inc(Q);
        end;
        Params := Copy(S, K + 1, Q - K - 1);
        K := Q + 1;
        while (K <= Length(S)) and SpaceChar(S[K]) do Inc(K);
        if Copy(S, K, 5) = 'const' then
        begin
          Inc(K, 5);
          while (K <= Length(S)) and SpaceChar(S[K]) do Inc(K);
        end;
        if (K <= Length(S)) and (S[K] = '{') then
        begin
          B := K;
          Depth := 0;
          E := K;
          while E <= Length(S) do
          begin
            if S[E] = '{' then Inc(Depth)
            else if S[E] = '}' then begin Dec(Depth); if Depth = 0 then Break; end;
            Inc(E);
          end;
          Body := Copy(S, B, E - B + 1);
          ReturnTypeBefore(Owner);
          { everything from P up to the return type's start stays (free code before this method) }
          Rest := Rest + Copy(S, P, TB - P);
          Result := Result + '  ' + RetType + ' ' + Name + '(' + Params + ') ' + Body + #10;
          P := E + 1;
          Continue;
        end;
      end;
    end;
    { not a method of FormClass here: keep one char and go on }
    if P <= Length(S) then
    begin
      Rest := Rest + S[P];
      Inc(P);
    end;
  end;
end;

{ the text between the outermost braces of a class declaration "class FormClass" - '' when there is none }
function CppClassBody(const S, FormClass: string): string;
var
  P, K, B, E, Depth: Integer;
  Ok: Boolean;
begin
  Result := '';
  P := 1;
  while P <= Length(S) do
  begin
    K := Pos('class', Copy(S, P, MaxInt));
    if K = 0 then Exit;
    K := P + K - 1;
    P := K + 5;
    { "class" must be a word of its own }
    Ok := (K = 1) or not (S[K - 1] in ['A'..'Z', 'a'..'z', '0'..'9', '_']);
    if not Ok then Continue;
    if (K + 5 <= Length(S)) and (S[K + 5] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then Continue;
    { the class name just after it must be FormClass, a word of its own }
    B := K + 5;
    while (B <= Length(S)) and ((S[B] = ' ') or (S[B] = #13) or (S[B] = #10) or (S[B] = #9)) do Inc(B);
    Ok := (Copy(S, B, Length(FormClass)) = FormClass) and
      ((B + Length(FormClass) > Length(S)) or not (S[B + Length(FormClass)] in ['A'..'Z', 'a'..'z', '0'..'9', '_']));
    if not Ok then Continue;
    { its body: from the first opening brace to the one that closes it }
    K := B + Length(FormClass);
    while (K <= Length(S)) and (S[K] <> '{') and (S[K] <> ';') do Inc(K);
    if (K > Length(S)) or (S[K] <> '{') then Exit;
    Depth := 0;
    E := K;
    while E <= Length(S) do
    begin
      if S[E] = '{' then Inc(Depth)
      else if S[E] = '}' then
      begin
        Dec(Depth);
        if Depth = 0 then Break;
      end;
      Inc(E);
    end;
    if E > Length(S) then Exit;
    Result := Copy(S, K + 1, E - K - 1);
    Exit;
  end;
end;

{ the methods a class body defines in place ("void Button1Click(TObject *Sender)" and its braced body), as the
  inline method text a class holds - the constructor and _DfmLoad left out, being made anew from the form. So a
  form whose .cpp was written with its methods inside the class keeps them when it is built again }
function CppInlineMethods(const ClassBody, FormClass: string): string;
var
  P, K, Q, B, E, Depth, X, Y: Integer;
  Name, Params, RetType, Word: string;

  function IdentChar(C: Char): Boolean;
  begin
    Result := (C in ['A'..'Z', 'a'..'z', '0'..'9', '_']);
  end;
  function SpaceChar(C: Char): Boolean;
  begin
    Result := (C = ' ') or (C = #13) or (C = #10) or (C = #9);
  end;
  function IsConv(const W: string): Boolean;
  begin
    Result := SameText(W, '__fastcall') or SameText(W, '__cdecl') or SameText(W, '__stdcall') or
      SameText(W, '__pascal') or SameText(W, '__usercall');
  end;

begin
  Result := '';
  P := 1;
  while P <= Length(ClassBody) do
  begin
    { the next parameter list a method definition could have }
    K := P;
    while (K <= Length(ClassBody)) and (ClassBody[K] <> '(') do Inc(K);
    if K > Length(ClassBody) then Exit;
    { its name: the identifier that ends just before the open parenthesis }
    X := K - 1;
    while (X >= 1) and SpaceChar(ClassBody[X]) do Dec(X);
    Y := X;
    while (X >= 1) and IdentChar(ClassBody[X]) do Dec(X);
    Name := Copy(ClassBody, X + 1, Y - X);
    { its return type: the type before the name, a calling convention skipped }
    B := X;
    while (B >= 1) and SpaceChar(ClassBody[B]) do Dec(B);
    Y := B;
    while (B >= 1) and IdentChar(ClassBody[B]) do Dec(B);
    Word := Copy(ClassBody, B + 1, Y - B);
    if IsConv(Word) then
    begin
      while (B >= 1) and SpaceChar(ClassBody[B]) do Dec(B);
      Y := B;
      while (B >= 1) and IdentChar(ClassBody[B]) do Dec(B);
      RetType := Copy(ClassBody, B + 1, Y - B);
    end
    else
      RetType := Word;
    { the parameters: up to the matching close parenthesis }
    Depth := 0;
    Q := K;
    while Q <= Length(ClassBody) do
    begin
      if ClassBody[Q] = '(' then Inc(Depth)
      else if ClassBody[Q] = ')' then
      begin
        Dec(Depth);
        if Depth = 0 then Break;
      end;
      Inc(Q);
    end;
    Params := Copy(ClassBody, K + 1, Q - K - 1);
    B := Q + 1;
    while (B <= Length(ClassBody)) and SpaceChar(ClassBody[B]) do Inc(B);
    if Copy(ClassBody, B, 5) = 'const' then
    begin
      Inc(B, 5);
      while (B <= Length(ClassBody)) and SpaceChar(ClassBody[B]) do Inc(B);
    end;
    if (B <= Length(ClassBody)) and (ClassBody[B] = '{') then
    begin
      Depth := 0;
      E := B;
      while E <= Length(ClassBody) do
      begin
        if ClassBody[E] = '{' then Inc(Depth)
        else if ClassBody[E] = '}' then
        begin
          Dec(Depth);
          if Depth = 0 then Break;
        end;
        Inc(E);
      end;
      if (Name <> '') and (Name <> FormClass) and (Name <> '_DfmLoad') and (RetType <> '') then
        Result := Result + '  ' + RetType + ' ' + Name + '(' + Params + ') ' +
          Copy(ClassBody, B, E - B + 1) + #10;
      P := E + 1;
    end
    else
      P := Q + 1;
  end;
end;

function SdCppFormProjectSourceMerged(const Dfm, ExistingCpp: string; out CppSource, FormClass, Err: string): Boolean;
var
  Body, Stmts, Fields, Methods, Free, Tail, ClassBody, InlineM: string;
begin
  Result := False;
  CppSource := '';
  Body := DfmLoaderTextCpp(Dfm, nil, FormClass, Err);
  if Err <> '' then Exit;
  Stmts := CppInnerBody(Body);
  Fields := CppComponentFields(Stmts);
  Tail := CppUserTail(ExistingCpp);
  Methods := CppSplitMethods(Tail, FormClass, Free);
  { and the methods a prior build wrote inside the class body: recovered, so building again never drops a handler }
  ClassBody := CppClassBody(ExistingCpp, FormClass);
  if ClassBody <> '' then
  begin
    InlineM := CppInlineMethods(ClassBody, FormClass);
    if InlineM <> '' then Methods := InlineM + Methods;
  end;
  CppSource :=
    'class ' + FormClass + ' : public TForm {'#10 +
    'public:'#10 +
    Fields +
    '  ' + FormClass + '(TComponent *Owner) { }'#10 +
    Methods +
    '  void _DfmLoad() {'#10 +
    Stmts +
    '  }'#10 +
    '};'#10 +
    'int main() {'#10 +
    '  ' + FormClass + ' *f = new ' + FormClass + '((TComponent *)0);'#10 +
    '  f->Show();'#10 +
    '  return 0;'#10 +
    '}'#10;
  { any code of the .cpp that was not a method of the form (rare: a free function) keeps after main() }
  Free := Trim(Free);
  if Free <> '' then CppSource := CppSource + #10 + Free + #10;
  Result := True;
end;

function WriteCppAndroidFormProject(const Dir, ProjName, DfmFile: string; out Err: string): Boolean;
var
  SL: TStringList;
  DfmText, CppSource, FormClass: string;
  D, Base: string;
begin
  Result := False;
  Err := '';
  D := IncludeTrailingPathDelimiter(Dir);
  SL := TStringList.Create;
  try
    if not FileExists(DfmFile) then begin Err := 'No such form: ' + DfmFile; Exit; end;
    SL.LoadFromFile(DfmFile);
    DfmText := SL.Text;
    if not SdCppFormProjectSource(DfmText, CppSource, FormClass, Err) then Exit;
    SL.Text := CppSource;
    SL.SaveToFile(D + ProjName + '.cpp');
    Base := D + ProjName + '.dfm';
    if not SameText(ExpandFileName(Base), ExpandFileName(DfmFile)) then SL.SaveToFile(Base);
    Result := True;
  finally
    SL.Free;
  end;
end;

function NewBlankCppFormDfm(const Caption: string): string;
begin
  Result :=
    'object Form1: TForm1'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Width = 360'#13#10 +
    '  Height = 640'#13#10 +
    '  Caption = ' + QuotedStr(Caption) + #13#10 +
    '  ClientWidth = 360'#13#10 +
    '  ClientHeight = 640'#13#10 +
    'end'#13#10;
end;

function NewCppAndroidFormProject(const CppFileName: string; out Err: string): Boolean;
var
  Dir, ProjName, DfmFile: string;
  SL: TStringList;
begin
  Err := '';
  Dir := ExtractFilePath(ExpandFileName(CppFileName));
  ProjName := ChangeFileExt(ExtractFileName(CppFileName), '');
  DfmFile := IncludeTrailingPathDelimiter(Dir) + ProjName + '.dfm';
  SL := TStringList.Create;
  try
    SL.Text := NewBlankCppFormDfm('Android Form');
    SL.SaveToFile(DfmFile);
  finally
    SL.Free;
  end;
  Result := WriteCppAndroidFormProject(Dir, ProjName, DfmFile, Err);
end;

{ the named objects under Obj by the path a statement of the form reaches them by (Base: the inline frame they are in,
  '' the form's own), each with its parent's path, class and kind in Shape ('path=parent:class:kind') }
procedure ObjectMap(Obj: TDfmObject; const Base, Parent: string; Map, Shape: TStrings);
var
  I: Integer;
  C: TDfmObject;
  Target: string;
begin
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    if Base = '' then Target := C.Name else Target := Base + '.' + C.Name;
    Map.AddObject(Target, C);
    Shape.Add(Target + '=' + Parent + ':' + C.ClassName + ':' + IntToStr(Ord(C.Kind)));
    if C.Kind = dokInline then ObjectMap(C, Target, Target, Map, Shape)
    else ObjectMap(C, Base, Target, Map, Shape);
  end;
end;

{ why New's properties cannot be given to the running object that Old made (nil: it had none of the text's, a frame's
  component the form did not change before): a property back at its default, a picture, an event's other handler }
function ReloadProblem(Old, New: TDfmObject; const Target: string): string;
var
  I: Integer;
  P, Q: TDfmProp;
begin
  Result := '';
  if Old <> nil then
    for I := 0 to Old.Props.Count - 1 do
    begin
      P := Old.Props[I];
      if (P.Item < 0) and (New.FindProp(P.Path) = nil) and not IsSkipped(P.Path, Old.Parent = nil) then
      begin
        Result := Format('%s.%s is set back to its default', [Target, P.Path]);
        Exit;
      end;
    end;
  for I := 0 to New.Props.Count - 1 do
  begin
    P := New.Props[I];
    if P.Item >= 0 then Continue;
    Q := nil;
    if Old <> nil then Q := Old.FindProp(P.Path);
    if (Q <> nil) and (Trim(Q.Raw) = Trim(P.Raw)) then Continue;
    if (P.Kind = dvkBinary) and not SameText(P.Path, 'Items.Data') then
      Result := Format('%s.%s has another picture', [Target, P.Path])
    else if (P.Kind = dvkName) and SameText(Copy(P.Path, 1, 2), 'On') then
      Result := Format('%s.%s calls another method', [Target, P.Path]);
    if Result <> '' then Exit;
  end;
end;

{ the statements that give the objects under Obj, as New's text has them, what changed from the objects of Olds (the
  running program's, by ObjectMap's paths) - all the text gives them when Full, and in a frame of Frames }
function ReloadObjects(Obj: TDfmObject; const Base: string; Olds: TStringList; Frames: TStrings; Full: Boolean;
  var L: TLoaderText): string;
var
  I, K: Integer;
  C, Old: TDfmObject;
  Target: string;
  Whole: Boolean;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    if Base = '' then Target := C.Name else Target := Base + '.' + C.Name;
    Old := nil;
    Whole := Full or ((C.Kind = dokInline) and (Frames <> nil) and (Frames.IndexOf(C.ClassName) >= 0));
    if not Whole and Olds.Find(Target, K) then Old := TDfmObject(Olds.Objects[K]);
    { a frame's component the form did not change before, or all of a frame of Frames: every property the text gives }
    L.Shift := (Obj.Parent = nil) and (Base = '');
    Result := Result + Assignments(C, Target, False, L, Old);
    L.Shift := False;
    if C.Kind = dokInline then Result := Result + ReloadObjects(C, Target, Olds, Frames, Whole, L)
    else Result := Result + ReloadObjects(C, Base, Olds, Frames, Whole, L);
  end;
end;

function DfmReloadText(const OldDfm, NewDfm: string; Frames: TStrings; out FormClass, Why, Err: string): string;
var
  OldD, NewD: TDfmText;
  OldMap, NewMap, OldShape, NewShape: TStringList;
  L: TLoaderText;
  I, K: Integer;
  Name: string;
  C: TDfmObject;
begin
  Result := '';
  FormClass := '';
  Why := '';
  Err := '';
  OldD := TDfmText.Create(OldDfm);
  NewD := TDfmText.Create(NewDfm);
  OldMap := TStringList.Create;
  NewMap := TStringList.Create;
  OldShape := TStringList.Create;
  NewShape := TStringList.Create;
  L.Names := TStringList.Create;
  try
    if not NewD.Valid or (NewD.Root = nil) then
    begin
      Err := Format('The form''s text cannot be read (line %d)', [NewD.ErrorLine]);
      Exit;
    end;
    FormClass := NewD.Root.ClassName;
    if not OldD.Valid or (OldD.Root = nil) or not SameText(OldD.Root.ClassName, FormClass) then
    begin
      Why := Format('the form %s is another form now', [NewD.Root.Name]);
      Exit;
    end;
    OldMap.CaseSensitive := False;
    NewMap.CaseSensitive := False;
    ObjectMap(OldD.Root, '', NewD.Root.Name, OldMap, OldShape);
    ObjectMap(NewD.Root, '', NewD.Root.Name, NewMap, NewShape);
    OldMap.Sorted := True;
    NewMap.Sorted := True;
    { the same components where they were: a frame's own may appear in the text or not (only what the form changes) }
    for I := 0 to NewShape.Count - 1 do
    begin
      Name := NewShape.Names[I];
      C := TDfmObject(NewMap.Objects[NewMap.IndexOf(Name)]);
      if OldShape.IndexOfName(Name) < 0 then
      begin
        if not C.InFrame then Why := Format('%s was added', [Name]);
      end
      else if not SameText(OldShape.Values[Name], NewShape.Values[Name]) then
        Why := Format('%s is now a %s or in another place', [Name, C.ClassName]);
      if Why <> '' then Exit;
    end;
    for I := 0 to OldShape.Count - 1 do
      if NewShape.IndexOfName(OldShape.Names[I]) < 0 then
      begin
        Name := OldShape.Names[I];
        if TDfmObject(OldMap.Objects[OldMap.IndexOf(Name)]).InFrame then
          Why := Format('the form no longer changes %s', [Name])
        else
          Why := Format('%s was removed', [Name]);
        Exit;
      end;
    Why := ReloadProblem(OldD.Root, NewD.Root, NewD.Root.Name);
    for I := 0 to NewMap.Count - 1 do
      if Why = '' then
      begin
        C := nil;
        if OldMap.Find(NewMap[I], K) then C := TDfmObject(OldMap.Objects[K]);
        Why := ReloadProblem(C, TDfmObject(NewMap.Objects[I]), NewMap[I]);
      end;
    if Why <> '' then Exit;
    StartLoader(NewD, nil, True, L);
    Result := Assignments(NewD.Root, '', True, L, OldD.Root);
    if RootClientSize(NewD.Root) <> RootClientSize(OldD.Root) then Result := Result + RootClientSize(NewD.Root);
    Result := OneLine(Result + ReloadObjects(NewD.Root, '', OldMap, Frames, False, L) + L.Late);
  finally
    L.Names.Free;
    NewShape.Free;
    OldShape.Free;
    NewMap.Free;
    OldMap.Free;
    NewD.Free;
    OldD.Free;
  end;
end;
end.
