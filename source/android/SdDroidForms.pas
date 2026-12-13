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

{ the same method written as C++, for a C++ form: the body of TForm1::_DfmLoad. Member access is '.' - the C++
  front end treats a.b and a->b alike; strings are C++-quoted; a component is made with new TClass(this). }
function DfmLoaderTextCpp(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;

{ a complete C++ Android form program from a .dfm: a class <FormClass> : public TForm that declares a field per
  component the form news, a constructor TForm1(TComponent *Owner), _DfmLoad (from DfmLoaderTextCpp) and an int main()
  that news the form and Shows it. This is what a new C++ form project starts as; FormClass is the .dfm's root class.
  False and Err when the text is no form text. }
function SdCppFormProjectSource(const Dfm: string; out CppSource, FormClass, Err: string): Boolean;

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

implementation

uses
  Windows, ShellScaling;

const
  { properties of the designer or of Windows, never the program's on Android (State is a check box's tristate, which the
    Android runtime derives from Checked) }
  Skipped: array[0..14] of string = ('Left', 'Top', 'OldCreateOrder', 'PixelsPerInch', 'TextHeight', 'Font.Charset',
    'Font.Name', 'Font.Style', 'Position', 'Scaled', 'TabOrder', 'DesignSize', 'ParentColor', 'AutoScroll', 'State');

function IsSkipped(const Path: string; Root: Boolean): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(Skipped) do
    if SameText(Path, Skipped[I]) and (Root or (I > 1)) then Exit;
  Result := False;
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
  end;

procedure CollectNames(Obj: TDfmObject; Names: TStrings);
var
  I: Integer;
  C: TDfmObject;
begin
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if (C.Name = '') or (C.Kind <> dokObject) then Continue;
    Names.Add(C.Name);
    CollectNames(C, Names);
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

{ a picture's file in its Picture.Data: the graphic's class name (a short string), then for most classes the file's
  size (4 bytes) and the file; '' when Android cannot show it (a metafile) }
function PictureFile(const Data: string; out Ext: string): string;
var
  N: Integer;
begin
  Result := '';
  Ext := '';
  if Data = '' then Exit;
  N := Ord(Data[1]);
  Result := Copy(Data, N + 2, MaxInt);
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

{ Picture.Data of Target: the picture as an asset, the statement that loads it }
function PictureLoad(const Raw, Target, FormName: string; Assets: TStrings): string;
var
  Data, Ext, Name: string;
  A: TDroidAsset;
begin
  Result := '';
  if Assets = nil then Exit;
  Data := PictureFile(HexBytes(Raw), Ext);
  if Data = '' then Exit;
  Name := 'd7/' + FormName + '.' + Target + Ext;
  A := TDroidAsset.Create;
  A.Data := Data;
  Assets.AddObject(Name, A);
  Result := Target + '.Picture.LoadFromAsset(''' + Name + '''); ';
end;

function Assignments(Obj: TDfmObject; const Target: string; Root: Boolean; var L: TLoaderText): string;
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
        dvkString: Value := DfmQuote(DfmDecode(P.Raw));
        dvkNumber, dvkSet: Value := Trim(P.Raw);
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
              for J := 0 to Items.Count - 1 do
                Result := Result + Copy(Path, 1, Length(Path) - 8) + '.Add(' + Items[J] + '); ';
            end;
            Continue;
          end;
        dvkBinary:
          begin
            if SameText(P.Path, 'Picture.Data') and not Root then
              Result := Result + PictureLoad(P.Raw, Target, L.FormName, L.Assets);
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
    if (C.Name = '') or (C.Kind <> dokObject) then Continue;
    { a menu's first items belong to its Items }
    Parent := ParentName;
    if SameText(C.ClassName, 'TMenuItem') and not SameText(Obj.ClassName, 'TMenuItem') then Parent := Parent + '.Items';
    Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
      C.Name + '.Parent := ' + Parent + '; ' + Assignments(C, C.Name, False, L) + Components(C, C.Name, L);
  end;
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
    L.FormName := D.Root.Name;
    L.Assets := Assets;
    L.Names.Sorted := True;
    L.Names.CaseSensitive := False;
    CollectNames(D.Root, L.Names);
    L.Late := '';
    Result := 'procedure ' + FormClass + '._DfmLoad; begin ' + Assignments(D.Root, '', True, L) + RootClientSize(D.Root);
    Result := Result + Components(D.Root, 'Self', L) + L.Late + 'end;';
    { one line }
    Result := StringReplace(StringReplace(Result, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]);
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
        dvkNumber, dvkSet: Value := Trim(P.Raw);
        dvkName:
          begin
            { an event (OnClick ...): a method pointer, which the C++ writer does not emit yet }
            if SameText(Copy(P.Path, 1, 2), 'On') then Continue;
            Value := Trim(P.Raw);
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

end.
