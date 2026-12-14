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

end.
