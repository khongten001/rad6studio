{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdInspect;

{ D6 Studio - code inspections: Error Insight's warnings, code that compiles but is likely wrong or unclear, found in
  the routines' bodies of a text without errors.
  - Likely bugs: an object a routine makes and frees with statements between and no try ... finally around them;
    raise of a typecast (raise EFoo('x'), not EFoo.Create); Format's literal format and its arguments that do not
    agree in number or kind; an except part that does nothing.
  - Correctness: a function that never names its Result; an override of a constructor, a destructor, Loaded,
    Notification, CreateParams, CreateWnd or DestroyWnd that never calls inherited; Destroy called (not Free); Exit,
    Break or Continue in a finally part.
  - Style: a Boolean compared with True or False; a name assigned to itself; an empty statement after then, do or
    else; a with statement.
  The tokens and the block structure say where; code insight what a name is where that decides (a local variable,
  a class, the RTL's Format). A warning is given only where the code shows it: a place it cannot read is none.
  InspectionFix gives the quick fix of a warning, by the text at its place. }

{$Q-,R-,B-,H+}

interface

uses
  SysUtils, Classes, SdPasLex, SdPasBlocks, SdCodeInsight;

type
  TInspection = (inFreeOutsideTry, inRaiseCast, inFormatArgs, inEmptyExcept, inResultNotSet, inMissingInherited,
    inDestroyCalled, inExitInFinally, inCompareBool, inSelfAssign, inEmptyStatement, inWith,
    { Win64 and Unicode: code that compiles with dcc64 but does the wrong thing, or that dcc64 refuses }
    inPtrCast, inWindowLong, inAsm, inStringBytes, inExtended, inWin64Missing,
    { Android: what the Android compiler refuses (SdDroidRules) }
    inDroidJumps);
  TInspections = set of TInspection;
  TInspectionKinds = array of TInspection;

  { the warnings of a text, in its order: Warnings (each at the code it is about) with their Kinds }
  TInspectResult = class
  public
    Warnings: TCIErrors;
    Kinds: TInspectionKinds;
    Count: Integer;
  end;

  { a warning's quick fix: the part of the text replaced and its new text, or the with statement Remove With takes
    away (RemoveWith: its place); UsesUnit: a unit the new text needs, added to the uses clause when the file does
    not use it }
  TInspectFix = record
    Caption: string;
    Start, Len: Integer;
    Text: string;
    RemoveWith: Boolean;
    UsesUnit: string;
  end;

const
  AllInspections = [Low(TInspection)..High(TInspection)];
  { the inspections of a Win64 build's code: they run only while code insight has dcc64's symbols (WIN64: the
    project's target platform is Win64) }
  Win64Inspections = [inPtrCast..inWin64Missing];
  { ... of an Android program's: while code insight has the Android compiler's symbols (ANDROID) }
  AndroidInspections = [inDroidJumps];
  { the Options page's names, in the order of the type }
  InspectionCaptions: array[TInspection] of string = (
    'An object freed outside try ... finally', 'raise of a typecast, not of a new exception',
    'Format''s arguments not as its format says', 'An empty except block', 'A function that never sets its Result',
    'An override of a constructor, destructor, Loaded ... without inherited', 'Destroy called instead of Free',
    'Exit, Break or Continue in a finally block', 'A Boolean compared with True or False', 'A name assigned to itself',
    'An empty statement after then, do or else', 'A with statement',
    'A pointer, object or PChar cast to Integer, Cardinal or DWORD, and back',
    'SetWindowLong / GetWindowLong with GWL_WNDPROC, GWL_USERDATA, DWL_* ... (not *Ptr)',
    'Assembler: an asm block inside a Pascal routine, an x86 assembler routine',
    'Bytes of a string counted by Length; SizeOf(Char) taken as 1',
    'Extended in a record (10 bytes in Delphi 6, 8 for Win64); Set8087CW',
    'A routine or value of the modernized RTL/VCL that RAD Studio does not have',
    'asm and exports');
  { the settings' keys }
  InspectionKeys: array[TInspection] of string = ('FreeOutsideTry', 'RaiseCast', 'FormatArgs', 'EmptyExcept',
    'ResultNotSet', 'MissingInherited', 'DestroyCalled', 'ExitInFinally', 'CompareBool', 'SelfAssign',
    'EmptyStatement', 'WithStatement', 'Win64PointerCast', 'Win64WindowLong', 'Win64Asm', 'Win64StringBytes',
    'Win64Extended', 'Win64Missing', 'AndroidJumps');

{ the inspections on, by the settings' keys of those off (',' between them); and those keys of the inspections not in
  Enabled }
function InspectionsFromText(const Off: string): TInspections;
function InspectionsText(Enabled: TInspections): string;
{ the warnings of FileName's text Source of the inspections Enabled; nil when code insight cannot read it }
function Inspect(CI: TCodeInsight; const FileName, Source: string; Enabled: TInspections): TInspectResult;
{ ... of the text of a snapshot, with its tokens and block structure }
function InspectIn(Snap: TCISnapshot; Enabled: TInspections): TInspectResult;
{ the inspection whose warning Msg is; False: none }
function InspectionOf(const Msg: string; out Kind: TInspection): Boolean;
{ the warning's kind has a quick fix (by its message alone: the light bulb) }
function InspectionHasFix(const Msg: string): Boolean;
{ the quick fix of warning W of Source; False: none (the code is not as the fix needs it) }
function InspectionFix(const Source: string; const W: TCIError; out Fix: TInspectFix): Boolean;

implementation

uses
  StrUtils, SdHash, SdStructSearch, SdPasCheck, SdDroidRules;

const
  { the warnings' messages, each with one name or text where '%s' is }
  SFreeOutsideTry = '''%s'' is freed outside a try ... finally block: an exception before the Free leaks it';
  SRaiseCast = '''%s(...)'' is a typecast, not a new exception: raise %s.Create(...)';
  SFormatCount = 'Format''s format expects %s';
  SFormatKind = 'Format''s argument %s';
  SEmptyExcept = 'Empty except block: the exception is swallowed';
  SResultNotSet = 'Function ''%s'' never sets its Result';
  SMissingInherited = '''%s'' overrides an inherited method but does not call inherited';
  SDestroyCalled = 'Destroy called directly: call Free, which also takes nil';
  SExitInFinally = '''%s'' in a finally block skips the rest of the clean-up';
  SCompareBool = 'Comparison with %s: use the Boolean itself';
  SSelfAssign = '''%s'' is assigned to itself';
  SEmptyStatement = 'Empty statement after ''%s''';
  SWith = 'with statement: the names it brings in hide where they come from';
  { Win64: what dcc64 compiles but runs wrong, or refuses. Each begins with 'Win64: ' and ends with a text of its own
    (MatchesTemplate reads the text before the first %s and after the last) }
  SPtrCast = 'Win64: ''%s(...)'' cuts a pointer to 32 bits - use %s(...)';
  SIntToPtr = 'Win64: ''%s(...)'' makes a pointer of a 32-bit integer, too small to hold one';
  SWindowLong = 'Win64: ''%s'' with %s keeps a pointer in 32 bits - %s instead';
  SAsmBlock = 'Win64: asm block inside ''%s'' - dcc64 takes assembler only as a whole routine';
  SAsmRoutine = 'Win64: assembler routine ''%s'' is x86 code - a Win64 build needs x64 assembler or Pascal';
  SLengthBytes = 'Win64: ''Length(%s)'' counts characters, not bytes - a Unicode string has two bytes a character';
  SCharSize = 'Win64: SizeOf(Char) is 2 - a Win64 program''s string is Unicode';
  SExtendedField = 'Win64: Extended in a record is 10 bytes in Delphi 6, 8 in a Win64 program - the layouts differ';
  S8087CW = 'Win64: ''%s'' - the x87 control word does not apply to a Win64 program (SetMXCSR)';
  SWin64Missing = 'Win64: ''%s'' is the modernized RTL/VCL''s, which a Win64 build does not have - %s.';
  { the methods whose override is to call inherited }
  InheritNames: array[0..4] of string = ('Loaded', 'Notification', 'CreateParams', 'CreateWnd', 'DestroyWnd');

  { Win64: the 32-bit integer types a pointer is cut to - the signed ones first (INT_PTR replaces them, UINT_PTR the
    others: Windows' names in Delphi 6's modernized Windows and in RAD Studio's) -, the pointer types an integer is made
    into }
  IntCastNames: array[0..5] of string = ('Integer', 'Longint', 'Cardinal', 'DWORD', 'LongWord', 'UINT');
  SignedCasts = 2;
  PtrCastNames: array[0..5] of string = ('Pointer', 'TObject', 'PChar', 'PAnsiChar', 'PWideChar', 'TClass');
  { the window and class functions of 32 bits, and the indexes that read or write a pointer through them }
  WindowLongNames: array[0..11] of string = ('SetWindowLong', 'SetWindowLongA', 'SetWindowLongW', 'GetWindowLong',
    'GetWindowLongA', 'GetWindowLongW', 'SetClassLong', 'SetClassLongA', 'SetClassLongW', 'GetClassLong',
    'GetClassLongA', 'GetClassLongW');
  ClassLongFirst = 6;
  PtrIndexNames: array[0..14] of string = ('GWL_WNDPROC', 'GWL_HINSTANCE', 'GWL_HWNDPARENT', 'GWL_USERDATA', 'GWL_ID',
    'DWL_MSGRESULT', 'DWL_DLGPROC', 'DWL_USER', 'GCL_MENUNAME', 'GCL_HBRBACKGROUND', 'GCL_HCURSOR', 'GCL_HICON',
    'GCL_HMODULE', 'GCL_WNDPROC', 'GCL_HICONSM');
  { the registers only x64 code has }
  X64Registers: array[0..15] of string = ('RAX', 'RBX', 'RCX', 'RDX', 'RSI', 'RDI', 'RSP', 'RBP', 'R8', 'R9', 'R10',
    'R11', 'R12', 'R13', 'R14', 'R15');
  { the calls whose size argument counts bytes }
  ByteCallNames: array[0..9] of string = ('Move', 'FillChar', 'BlockRead', 'BlockWrite', 'Read', 'Write', 'ReadBuffer',
    'WriteBuffer', 'ReadFile', 'WriteFile');

type
  { a name of the modernized RTL/VCL that RAD Studio's units do not have (tools\win64-symbols.ps1's table) and what
    a Win64 build takes instead }
  TWin64Name = record
    Name, Instead: string;
  end;

const
  RadScales = 'RAD Studio''s VCL scales controls itself (TControl.ScaleForPPI, TForm.OnAfterMonitorDpiChanged)';
  RadImageLists = 'a TVirtualImageList over a TImageCollection';
  RadPictures = 'RAD Studio''s VCL has no such routine: scale a picture with TWICImage';
  RadThemes = 'StyleServices(Control) draws for the control''s DPI';
  RadMemory = 'RAD Studio''s System has a memory manager of its own';
  Win64Names: array[0..43] of TWin64Name = (
    (Name: 'CM_DPICHANGED'; Instead: 'handle WM_DPICHANGED, or TForm.OnAfterMonitorDpiChanged'),
    (Name: 'DpiChangeTarget'; Instead: RadScales), (Name: 'NotifyDpiChanged'; Instead: RadScales),
    (Name: 'RegisterDpiScaleHook'; Instead: RadScales), (Name: 'TDpiScaleHook'; Instead: RadScales),
    (Name: 'ScaleRuntimeFrames'; Instead: RadScales),
    (Name: 'GetControlDpi'; Instead: 'TControl.CurrentPPI'),
    (Name: 'GetSystemMetricForControl'; Instead: 'GetSystemMetricsForDpi with the control''s CurrentPPI'),
    (Name: 'MonitorWorkAreaAt'; Instead: 'Screen.MonitorFromPoint(P).WorkareaRect'),
    (Name: 'NativeContextMenus'; Instead: 'RAD Studio''s VCL has no such switch'),
    (Name: 'DropDownListPos'; Instead: 'RAD Studio''s VCL has no such routine'),
    (Name: 'ScaleControlForDpi'; Instead: 'TControl.ScaleForPPI'), (Name: 'ScaleForDpi'; Instead: 'TControl.ScaleForPPI'),
    (Name: 'ScaleFormForDpi'; Instead: 'TControl.ScaleForPPI'),
    (Name: 'ScaleDpiRect'; Instead: 'TControl.ScaleValue for each side'),
    (Name: 'ScaleDpiValue'; Instead: 'TControl.ScaleValue'),
    (Name: 'GetMonitorDpi'; Instead: 'TMonitor.PixelsPerInch'),
    (Name: 'MainFormOnTaskbar'; Instead: 'Application.MainFormOnTaskbar'),
    (Name: 'PerMonitorDpiScaling'; Instead: 'the manifest''s DPI awareness and TForm.Scaled'),
    (Name: 'AddImageListResolution'; Instead: RadImageLists), (Name: 'ClearImageListResolutions'; Instead: RadImageLists),
    (Name: 'DrawBitmapForDpi'; Instead: RadImageLists), (Name: 'ImageListDpiScaling'; Instead: RadImageLists),
    (Name: 'ImageListSizeAtDpi'; Instead: RadImageLists), (Name: 'IsImageListDpiScaled'; Instead: RadImageLists),
    (Name: 'LoadImageListResolutions'; Instead: RadImageLists), (Name: 'ScaleImageListForDpi'; Instead: RadImageLists),
    (Name: 'ResampleBitmap'; Instead: RadPictures), (Name: 'ResampleBGRA'; Instead: RadPictures),
    (Name: 'TBGRA'; Instead: RadPictures), (Name: 'TBGRAArray'; Instead: RadPictures), (Name: 'PBGRAArray'; Instead: RadPictures),
    (Name: 'GetThemePaintDpi'; Instead: RadThemes), (Name: 'SetThemePaintDpi'; Instead: RadThemes),
    (Name: 'ThemePaintDpi'; Instead: RadThemes),
    (Name: 'DoubleBufferedViews'; Instead: 'the control''s DoubleBuffered'),
    (Name: 'ExplorerThemeViews'; Instead: 'SetWindowTheme(Handle, ''Explorer'', nil) in CreateWnd'),
    (Name: 'ButtonGlyphDpiScaling'; Instead: 'Images, a TVirtualImageList, of TSpeedButton and TBitBtn'),
    (Name: 'ExecuteFolderDialog'; Instead: 'TFileOpenDialog with fdoPickFolders in its Options'),
    (Name: 'HeapSnapshotProc'; Instead: RadMemory), (Name: 'KeepMemoryAtUnload'; Instead: RadMemory),
    (Name: 'NumSmallBlockTypes'; Instead: RadMemory), (Name: 'csSysAllocated'; Instead: RadMemory),
    (Name: 'csSysReserved'; Instead: RadMemory));

{ the index of Name among Win64Names, -1 none }
function Win64NameIndex(const Name: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Win64Names) do
    if SameText(Win64Names[I].Name, Name) then
    begin
      Result := I;
      Exit;
    end;
end;

{ the message's text before its first '%s' }
function MsgHead(const Msg: string): string;
var
  P: Integer;
begin
  P := Pos('%s', Msg);
  if P > 0 then Result := Copy(Msg, 1, P - 1) else Result := Msg;
end;

{ Msg made from Template: its text before the first '%s' and after the last one ('' between them counts) }
function MatchesTemplate(const Msg, Template: string): Boolean;
var
  Head, Tail: string;
  P: Integer;
begin
  P := Pos('%s', Template);
  if P = 0 then
  begin
    Result := Msg = Template;
    Exit;
  end;
  Head := Copy(Template, 1, P - 1);
  Tail := Template;
  while Pos('%s', Tail) > 0 do Delete(Tail, 1, Pos('%s', Tail) + 1);
  Result := (Length(Msg) >= Length(Head) + Length(Tail)) and AnsiStartsStr(Head, Msg) and AnsiEndsStr(Tail, Msg);
end;

const
  { each inspection's messages: its warning's, and a second kind of it ('' none) }
  Templates: array[TInspection] of string = (SFreeOutsideTry, SRaiseCast, SFormatCount, SEmptyExcept,
    SResultNotSet, SMissingInherited, SDestroyCalled, SExitInFinally, SCompareBool, SSelfAssign, SEmptyStatement,
    SWith, SPtrCast, SWindowLong, SAsmBlock, SLengthBytes, SExtendedField, SWin64Missing, '');
  OtherTemplates: array[TInspection] of string = ('', '', SFormatKind, '', '', '', '', '', '', '', '', '',
    SIntToPtr, '', SAsmRoutine, SCharSize, S8087CW, '', '');
  { the Android inspection of each refusal of the Android compiler, whose message is the warning's }
  DroidInspections: array[TDroidRefusal] of TInspection = (inDroidJumps, inDroidJumps, inDroidJumps);

type
  { a platform's inspections, which run only while code insight has its compiler's symbol Define }
  TPlatformInspections = record
    Define: string;
    Kinds: TInspections;
  end;

const
  PlatformInspections: array[0..1] of TPlatformInspections = (
    (Define: 'WIN64'; Kinds: Win64Inspections), (Define: 'ANDROID'; Kinds: AndroidInspections));

function InspectionOf(const Msg: string; out Kind: TInspection): Boolean;
var
  K: TInspection;
  R: TDroidRefusal;
begin
  Result := True;
  for R := Succ(arNone) to High(R) do
    if Msg = DroidRefusalMsgs[R] then
    begin
      Kind := DroidInspections[R];
      Exit;
    end;
  for K := Low(K) to High(K) do
    if MatchesTemplate(Msg, Templates[K]) or ((OtherTemplates[K] <> '') and MatchesTemplate(Msg, OtherTemplates[K])) then
    begin
      Kind := K;
      Exit;
    end;
  Result := False;
end;

function InspectionHasFix(const Msg: string): Boolean;
var
  K: TInspection;
  P: TStructPattern;
begin
  { a pattern's warning first: its message ends with the pattern's name, which none of the others does }
  if InspectPatterns <> nil then P := InspectPatterns.PatternOfWarning(Msg) else P := nil;
  if P <> nil then Result := Trim(P.Replace) <> ''
  { the second kinds of the Win64 ones have none }
  else Result := InspectionOf(Msg, K) and
    (K in [inFreeOutsideTry, inRaiseCast, inDestroyCalled, inCompareBool, inSelfAssign, inWith, inPtrCast, inWindowLong,
    inStringBytes]) and MatchesTemplate(Msg, Templates[K]);
end;

{ a pattern's warning: its replacement at the match (False: none there) }
function PatternFix(const Source: string; const W: TCIError; out Fix: TInspectFix): Boolean;
var
  P: TStructPattern;
  M: TStructMatcher;
  RT: TRawToks;
  Mt: TStructMatch;
begin
  Result := False;
  if InspectPatterns = nil then Exit;
  P := InspectPatterns.PatternOfWarning(W.Msg);
  if (P = nil) or (Trim(P.Replace) = '') then Exit;
  M := TStructMatcher.Create(P.Pattern);
  RT := TRawToks.Create(Source, False);
  try
    Mt := M.MatchAt(RT, W.Start);
    if Mt = nil then Exit;
    try
      Fix.Caption := Format('Apply ''%s''', [P.Name]);
      Fix.Start := Mt.Start;
      Fix.Len := Mt.Len;
      Fix.Text := StructReplaceText(P.Replace, Mt, Source);
      Result := True;
    finally
      Mt.Free;
    end;
  finally
    RT.Free;
    M.Free;
  end;
end;

function InspectionsFromText(const Off: string): TInspections;
var
  K: TInspection;
begin
  Result := AllInspections;
  for K := Low(K) to High(K) do
    if Pos(',' + LowerCase(InspectionKeys[K]) + ',', ',' + LowerCase(Off) + ',') > 0 then Exclude(Result, K);
end;

function InspectionsText(Enabled: TInspections): string;
var
  K: TInspection;
begin
  Result := '';
  for K := Low(K) to High(K) do
    if not (K in Enabled) then
    begin
      if Result <> '' then Result := Result + ',';
      Result := Result + InspectionKeys[K];
    end;
end;

{ --- the text --- }

{ the value of a string token: 'it''s' and #13#10'x' }
function LiteralValue(const S: string): string;
var
  Parts: TLiteralParts;
  I: Integer;
begin
  Result := '';
  Parts := LiteralParts(S);
  for I := 0 to High(Parts) do
    if Parts[I].Quoted then Result := Result + Parts[I].Text else Result := Result + Chr(Parts[I].Code and $FF);
end;
{ the blanks a line begins with }
function LineIndent(const S: string; LS: Integer): string;
var
  I: Integer;
begin
  I := LS;
  while (I < Length(S)) and (S[I + 1] in [' ', #9]) do Inc(I);
  Result := Copy(S, LS + 1, I - LS);
end;

{ the code from A to B is alone on its line: blanks only before it and after it }
function AloneOnLine(const S: string; A, B: Integer): Boolean;
begin
  Result := (Trim(Copy(S, LineStartOf(S, A) + 1, A - LineStartOf(S, A))) = '') and
    (Trim(Copy(S, B + 1, LineEndOf(S, B) - B)) = '');
end;

{ the source line L (1-based) }
function TextLine(const S: string; L: Integer): string;
var
  I, N: Integer;
begin
  Result := '';
  N := 1;
  I := 1;
  while (I <= Length(S)) and (N < L) do
  begin
    if S[I] = #10 then Inc(N);
    Inc(I);
  end;
  while (I <= Length(S)) and not (S[I] in [#10, #13]) do
  begin
    Result := Result + S[I];
    Inc(I);
  end;
end;

{ --- the inspector --- }

type
  TInspector = class
  public
    CI: TCodeInsight;
    FileName, Src: string;
    Enabled: TInspections;
    RT: TRawToks;              // the snapshot's
    Bl: TPasBlocks;            // the snapshot's
    Res: TInspectResult;
    { the names whose kinds are asked for in one pass (token indexes), and their kinds }
    Asked: TList;
    AskedKinds: array of TCIKind;
    { the finally and except parts of the try statements: their offsets, from after the word to the end }
    PartStarts, PartEnds: array of Integer;
    PartFinally: array of Boolean;
    { the line (1-based) of offset LineOfs, where Add counted to last: the next warning's line is counted from
      there, forward or back }
    LineOfs, LineNo: Integer;
    FSeekTok: Integer;         // the token KindOf looks for
    { Win64: the tokens dcc64 compiles - the code its symbols leave active (nil: no Win64 inspection on) -, and the
      categories of the types asked for: the type's name and TObject(Ord(TCITypeCategory)) }
    Active: TBits;
    Categories: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Put(Kind: TInspection; Start, Len: Integer; const Msg: string);
    procedure Patterns;
    procedure Add(Kind: TInspection; Start, Len: Integer; const Msg: string);
    function KindOf(Tok: Integer): TCIKind;
    function CompareAsked(Index: Integer): Integer;
    function CompareAskedPair(I, J: Integer): Integer;
    procedure SwapAsked(I, J: Integer);
    procedure AskKinds;
    function TryPart(I: Integer; out K, EndOfs: Integer): Boolean;
    procedure FindParts;
    function BodyTokens(R: Integer; out A, B: Integer): Boolean;
    function HasComment(A, B: Integer): Boolean;
    procedure SortWarnings;
    function InPart(Tok: Integer; Middle: TKeyword): Boolean;
    function StatementEnd(Tok, Limit: Integer): Integer;
    function ChainStart(Tok: Integer): Integer;
    function ChainText(A, B: Integer): string;
    function WhileLoop(DoTok: Integer): Boolean;
    procedure Body(A, B: Integer);
    procedure Routines;
    procedure TryParts;
    procedure FreeOutsideTry(A, B: Integer);
    procedure FormatCall(K: Integer);
    procedure FindActive;
    function IsActive(K: Integer): Boolean;
    function Category(const TypeName: string; Pos: Integer): TCITypeCategory;
    function ArgEnd(K, Close: Integer): Integer;
    function IntoSlot(K: Integer): Boolean;
    procedure Win64Body(A, B: Integer; const Name: string);
    procedure Win64Records;
    procedure Android;
    procedure DroidRefusal(R: TDroidRefusal; Tok: Integer);
  private
    Tree: TPasCheck;            // Android: the text's syntax tree, while it is walked
  end;

constructor TInspector.Create;
begin
  inherited Create;
  Asked := TList.Create;
  LineNo := 1;
end;

destructor TInspector.Destroy;
begin
  Categories.Free;
  Active.Free;
  Asked.Free;
  inherited Destroy;
end;

procedure TInspector.Add(Kind: TInspection; Start, Len: Integer; const Msg: string);
begin
  if Kind in Enabled then Put(Kind, Start, Len, Msg);
end;

{ a warning, whether its inspection is on or not (a pattern's: Kind only keeps the sort's order) }
procedure TInspector.Put(Kind: TInspection; Start, Len: Integer; const Msg: string);
var
  I: Integer;
begin
  if Res.Count = Length(Res.Warnings) then
  begin
    SetLength(Res.Warnings, Res.Count * 2 + 16);
    SetLength(Res.Kinds, Length(Res.Warnings));
  end;
  { the line: the line breaks between the last warning's place and this one's (the warnings come about in the
    text's order) }
  if Start >= LineOfs then
  begin
    for I := LineOfs + 1 to Start do
      if Src[I] = #10 then Inc(LineNo);
  end
  else
    for I := Start + 1 to LineOfs do
      if Src[I] = #10 then Dec(LineNo);
  LineOfs := Start;
  Res.Warnings[Res.Count].Start := Start;
  Res.Warnings[Res.Count].Len := Len;
  Res.Warnings[Res.Count].Line := LineNo;
  Res.Warnings[Res.Count].Col := Start - LineStartOf(Src, Start) + 1;
  Res.Warnings[Res.Count].Msg := Msg;
  Res.Kinds[Res.Count] := Kind;
  Inc(Res.Count);
end;

{ the kinds of the names of Asked, in one pass of code insight (their ends in the text's order) }
function TInspector.CompareAskedPair(I, J: Integer): Integer;
begin
  Result := Integer(Asked[I]) - Integer(Asked[J]);
end;

procedure TInspector.SwapAsked(I, J: Integer);
begin
  Asked.Exchange(I, J);
end;

procedure TInspector.AskKinds;
var
  Ends: array of Integer;
  I: Integer;
begin
  { in the text's order: the tokens' order (entries alike are one token) }
  QuickSort(0, Asked.Count - 1, CompareAskedPair, SwapAsked);
  SetLength(Ends, Asked.Count);
  SetLength(AskedKinds, Asked.Count);
  for I := 0 to Asked.Count - 1 do Ends[I] := RT.EndOf(Integer(Asked[I]));
  if (Asked.Count > 0) and not CI.NameKinds(FileName, Src, Ends, AskedKinds) then
    for I := 0 to High(AskedKinds) do AskedKinds[I] := ckUnknown;
end;

function TInspector.CompareAsked(Index: Integer): Integer;
begin
  Result := Integer(Asked[Index]) - FSeekTok;
end;

{ the kind of token Tok, found among Asked by a binary search (AskKinds sorted them) }
function TInspector.KindOf(Tok: Integer): TCIKind;
var
  I: Integer;
begin
  FSeekTok := Tok;
  I := BinaryLast(Asked.Count, CompareAsked);
  if (I >= 0) and (CompareAsked(I) = 0) then Result := AskedKinds[I] else Result := ckUnknown;
end;

{ the tokens of routine R's body: from its begin (A) to its end (B, excluded); False: it has none, or no end }
function TInspector.BodyTokens(R: Integer; out A, B: Integer): Boolean;
var
  W: Integer;
begin
  W := Bl.Routines[R].Body;
  Result := (W >= 0) and (Bl.Words[W].Closer >= 0);
  if not Result then Exit;
  A := RT.FirstAt(Bl.Words[W].Start);
  B := RT.FirstAt(Bl.Words[Bl.Words[W].Closer].Start);
end;

{ the text from A to B (offsets) holds a comment: an except part that says why it is empty }
function TInspector.HasComment(A, B: Integer): Boolean;
var
  T: string;
begin
  T := Copy(Src, A + 1, B - A);
  Result := (Pos('//', T) > 0) or (Pos('{', T) > 0) or (Pos('(*', T) > 0);
end;

{ the block word I is a try statement's finally or except, its statement closed: K its token, EndOfs where the
  statement's end begins }
function TInspector.TryPart(I: Integer; out K, EndOfs: Integer): Boolean;
var
  O: Integer;
begin
  Result := False;
  K := -1;
  EndOfs := -1;
  if (Bl.Words[I].Role <> wrMiddle) or (Bl.Words[I].Kind <> bkTry) then Exit;
  O := Bl.Words[I].Opener;
  if (O < 0) or (Bl.Words[O].Closer < 0) then Exit;
  K := RT.FirstAt(Bl.Words[I].Start);
  if not (RT.IsKw(K, kwFinally) or RT.IsKw(K, kwExcept)) then Exit;
  EndOfs := Bl.Words[Bl.Words[O].Closer].Start;
  Result := True;
end;

procedure TInspector.FindParts;
var
  I, N, K, E: Integer;
begin
  N := 0;
  for I := 0 to Bl.WordCount - 1 do
  begin
    if not TryPart(I, K, E) then Continue;
    SetLength(PartStarts, N + 1);
    SetLength(PartEnds, N + 1);
    SetLength(PartFinally, N + 1);
    PartStarts[N] := RT.EndOf(K);
    PartEnds[N] := E;
    PartFinally[N] := RT.IsKw(K, kwFinally);
    Inc(N);
  end;
end;

{ the warnings in the text's order }
procedure TInspector.SortWarnings;
var
  I, J: Integer;
  W: TCIError;
  K: TInspection;
begin
  for I := 1 to Res.Count - 1 do
  begin
    W := Res.Warnings[I];
    K := Res.Kinds[I];
    J := I - 1;
    while (J >= 0) and (Res.Warnings[J].Start > W.Start) do
    begin
      Res.Warnings[J + 1] := Res.Warnings[J];
      Res.Kinds[J + 1] := Res.Kinds[J];
      Dec(J);
    end;
    Res.Warnings[J + 1] := W;
    Res.Kinds[J + 1] := K;
  end;
end;

{ token Tok lies in the finally (Middle kwFinally) or except part (kwExcept) of a try }
function TInspector.InPart(Tok: Integer; Middle: TKeyword): Boolean;
var
  I, Ofs: Integer;
begin
  Result := False;
  Ofs := RT.T[Tok].Start;
  for I := 0 to High(PartStarts) do
    if (Ofs >= PartStarts[I]) and (Ofs < PartEnds[I]) and (PartFinally[I] = (Middle = kwFinally)) then
    begin
      Result := True;
      Exit;
    end;
end;

{ the ';' that ends the statement begun at Tok, before Limit, outside brackets and blocks (-1: none) }
function TInspector.StatementEnd(Tok, Limit: Integer): Integer;
var
  Depth: Integer;
begin
  Depth := 0;
  Result := Tok;
  while Result < Limit do
  begin
    if RT.IsSy(Result, syLParen) or RT.IsSy(Result, syLBracket) or RT.IsKw(Result, kwBegin) or
      RT.IsKw(Result, kwTry) or RT.IsKw(Result, kwCase) then Inc(Depth)
    else if RT.IsSy(Result, syRParen) or RT.IsSy(Result, syRBracket) or RT.IsKw(Result, kwEnd) then
    begin
      Dec(Depth);
      if Depth < 0 then Break;
    end
    else if (Depth = 0) and (RT.IsSy(Result, sySemicolon) or RT.IsKw(Result, kwElse)) then Exit;
    Inc(Result);
  end;
  Result := -1;
end;

{ the first token of the designator that ends at Tok: names, dots, ^, brackets }
function TInspector.ChainStart(Tok: Integer): Integer;
var
  D: Integer;
begin
  Result := Tok;
  while Result > 0 do
  begin
    if RT.IsSy(Result, syRBracket) or RT.IsSy(Result, syRParen) then
    begin
      D := 0;
      repeat
        if RT.IsSy(Result, syRBracket) or RT.IsSy(Result, syRParen) then Inc(D)
        else if RT.IsSy(Result, syLBracket) or RT.IsSy(Result, syLParen) then Dec(D);
        Dec(Result);
      until (D = 0) or (Result <= 0);
      Continue;
    end;
    if RT.IsIdent(Result) or RT.IsSy(Result, syCaret) then
    begin
      if RT.IsSy(Result - 1, syDot) then
      begin
        Dec(Result, 2);
        Continue;
      end;
      Exit;
    end;
    Inc(Result);
    Exit;
  end;
end;

{ the do at DoTok is a while loop's: while ... do ; repeats its condition - a call - until it is false }
function TInspector.WhileLoop(DoTok: Integer): Boolean;
var
  I, D: Integer;
begin
  Result := False;
  D := 0;
  I := DoTok - 1;
  while I > 0 do
  begin
    if RT.IsSy(I, syRParen) or RT.IsSy(I, syRBracket) then Inc(D)
    else if RT.IsSy(I, syLParen) or RT.IsSy(I, syLBracket) then Dec(D)
    else if D = 0 then
    begin
      if RT.IsKw(I, kwWhile) then
      begin
        Result := True;
        Exit;
      end;
      if RT.IsSy(I, sySemicolon) or (RT.T[I].Kind = tkKeyword) and not (RT.T[I].Keyword in [kwAnd, kwOr, kwNot, kwXor,
        kwDiv, kwMod, kwIn, kwIs, kwAs, kwShl, kwShr, kwNil]) then Exit;
    end;
    Dec(I);
  end;
end;

function TInspector.ChainText(A, B: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := A to B do Result := Result + RT.Txt(I);
end;

{ the token-level inspections of a body (tokens A .. B - 1) }
procedure TInspector.Body(A, B: Integer);
var
  K, S, E, J: Integer;
  T: string;
begin
  for K := A to B - 1 do
  begin
    { with }
    if RT.IsKw(K, kwWith) then Add(inWith, RT.T[K].Start, RT.T[K].Len, SWith);
    { then ; / do ; / else ;  - an exception handler's do is the empty except's }
    if (RT.IsKw(K, kwThen) or RT.IsKw(K, kwDo) or RT.IsKw(K, kwElse)) and RT.IsSy(K + 1, sySemicolon) and
      not InPart(K, kwExcept) and not (RT.IsKw(K, kwDo) and WhileLoop(K)) then
      Add(inEmptyStatement, RT.T[K].Start, RT.EndOf(K + 1) - RT.T[K].Start, Format(SEmptyStatement, [LowerCase(RT.Txt(K))]));
    { X.Destroy }
    if RT.IsSy(K, syDot) and RT.IsId(K + 1, 'Destroy') and not RT.IsSy(K + 2, syLParen) then
      Add(inDestroyCalled, RT.T[K + 1].Start, RT.T[K + 1].Len, SDestroyCalled);
    { raise EFoo('x'): the name before '(' a class }
    if RT.IsKw(K, kwRaise) and RT.IsIdent(K + 1) then
    begin
      J := K + 1;
      while RT.IsSy(J + 1, syDot) and RT.IsIdent(J + 2) do Inc(J, 2);
      if RT.IsSy(J + 1, syLParen) and (KindOf(J) = ckClass) then
        Add(inRaiseCast, RT.T[K + 1].Start, RT.EndOf(J) - RT.T[K + 1].Start, Format(SRaiseCast, [RT.Txt(J), RT.Txt(J)]));
    end;
    { X = True, X <> False ... }
    if (RT.IsSy(K, syEqual) or RT.IsSy(K, syNotEqual)) and (RT.IsId(K + 1, 'True') or RT.IsId(K + 1, 'False')) then
    begin
      S := ChainStart(K - 1);
      if (S < K) and (RT.IsIdent(S) or RT.IsSy(S, syLParen)) then
        Add(inCompareBool, RT.T[S].Start, RT.EndOf(K + 1) - RT.T[S].Start, Format(SCompareBool, [RT.Txt(K + 1)]));
    end;
    { X := X; }
    if RT.IsSy(K, syAssign) and RT.IsIdent(K - 1) then
    begin
      S := ChainStart(K - 1);
      E := StatementEnd(K + 1, B);
      if (E > K + 1) and (S < K) then
      begin
        T := ChainText(S, K - 1);
        if SameText(T, ChainText(K + 1, E - 1)) and (Pos('(', T) = 0) and
          (KindOf(K - 1) in [ckVar, ckLocalVar, ckParam, ckField]) then
          Add(inSelfAssign, RT.T[S].Start, RT.T[E - 1].Start + RT.T[E - 1].Len - RT.T[S].Start, Format(SSelfAssign, [T]));
      end;
    end;
    { Format('...', [...]) }
    if RT.IsId(K, 'Format') and RT.IsSy(K + 1, syLParen) and not RT.IsSy(K - 1, syDot) then FormatCall(K);
  end;
end;

{ Format's literal format and its open array: the number of arguments the format takes (each %d, %s ... one;
  a '*' width or precision one more) against the array's; a string given to %d, %u or %x, a number to %s. A format
  with an index (%0:s) is not checked }
procedure TInspector.FormatCall(K: Integer);
var
  I, J, Close, ArgStart, Depth, N, Need: Integer;
  F: string;
  Specs: string;
  Starts: array of Integer;
begin
  if KindOf(K) <> ckFunction then Exit;
  { the format: string tokens joined by + }
  I := K + 2;
  F := '';
  while RT.T[I].Kind = tkString do
  begin
    F := F + LiteralValue(RT.Txt(I));
    if RT.IsSy(I + 1, syPlus) and (RT.T[I + 2].Kind = tkString) then Inc(I, 2) else Break;
  end;
  if (I = K + 2) and (RT.T[I].Kind <> tkString) then Exit;
  if not RT.IsSy(I + 1, syComma) or not RT.IsSy(I + 2, syLBracket) then Exit;
  Close := RT.MatchClose(I + 2);
  if (Close < 0) or not RT.IsSy(Close + 1, syRParen) then Exit;
  { the arguments: their first tokens }
  N := 0;
  Depth := 0;
  ArgStart := I + 3;
  for J := I + 3 to Close - 1 do
  begin
    if RT.IsSy(J, syLParen) or RT.IsSy(J, syLBracket) then Inc(Depth)
    else if RT.IsSy(J, syRParen) or RT.IsSy(J, syRBracket) then Dec(Depth)
    else if (Depth = 0) and RT.IsSy(J, syComma) then
    begin
      SetLength(Starts, N + 1);
      Starts[N] := ArgStart;
      Inc(N);
      ArgStart := J + 1;
    end;
  end;
  if ArgStart < Close then
  begin
    SetLength(Starts, N + 1);
    Starts[N] := ArgStart;
    Inc(N);
  end;
  { the format's specifiers, one letter per argument it takes ('*' for a width) }
  Specs := '';
  J := 1;
  while J <= Length(F) do
  begin
    if F[J] <> '%' then
    begin
      Inc(J);
      Continue;
    end;
    Inc(J);
    if (J <= Length(F)) and (F[J] = '%') then
    begin
      Inc(J);
      Continue;
    end;
    { an index: not checked }
    I := J;
    while (I <= Length(F)) and (F[I] in ['0'..'9']) do Inc(I);
    if (I <= Length(F)) and (F[I] = ':') then Exit;
    if (J <= Length(F)) and (F[J] = '-') then Inc(J);
    while (J <= Length(F)) and (F[J] in ['0'..'9', '*']) do
    begin
      if F[J] = '*' then Specs := Specs + '*';
      Inc(J);
    end;
    if (J <= Length(F)) and (F[J] = '.') then
    begin
      Inc(J);
      while (J <= Length(F)) and (F[J] in ['0'..'9', '*']) do
      begin
        if F[J] = '*' then Specs := Specs + '*';
        Inc(J);
      end;
    end;
    if J > Length(F) then Exit;
    if not (UpCase(F[J]) in ['D', 'U', 'E', 'F', 'G', 'N', 'M', 'P', 'S', 'X']) then Exit;
    Specs := Specs + UpCase(F[J]);
    Inc(J);
  end;
  Need := Length(Specs);
  if Need <> N then
  begin
    if Need = 1 then F := '1 argument' else F := IntToStr(Need) + ' arguments';
    Add(inFormatArgs, RT.T[K + 2].Start, RT.EndOf(I) - RT.T[K + 2].Start,
      Format(SFormatCount, [F + ', ' + IntToStr(N) + ' given']));
    Exit;
  end;
  for J := 0 to N - 1 do
  begin
    I := Starts[J];
    if (Specs[J + 1] in ['D', 'U', 'X']) and (RT.T[I].Kind = tkString) and
      (RT.IsSy(I + 1, syComma) or RT.IsSy(I + 1, syRBracket)) then
      Add(inFormatArgs, RT.T[I].Start, RT.T[I].Len, Format(SFormatKind, [IntToStr(J + 1) + ' is a string, its %' +
        LowerCase(Specs[J + 1]) + ' needs an integer']))
    else if (Specs[J + 1] = 'S') and (RT.T[I].Kind = tkNumber) and
      (RT.IsSy(I + 1, syComma) or RT.IsSy(I + 1, syRBracket)) then
      Add(inFormatArgs, RT.T[I].Start, RT.T[I].Len, Format(SFormatKind, [IntToStr(J + 1) + ' is a number, its %s needs ' +
        'a string']));
  end;
end;

{ X := T.Create ... X.Free with statements between and no try ... finally: X a local variable, the Free not in a
  finally (or except) part }
procedure TInspector.FreeOutsideTry(A, B: Integer);
var
  K, J, E, F, Fe: Integer;
  Name: string;
begin
  for K := A to B - 1 do
  begin
    if not (RT.IsIdent(K) and RT.IsSy(K + 1, syAssign) and not RT.IsSy(K - 1, syDot)) then Continue;
    { a local variable; not the function's Result, which the caller takes }
    if (KindOf(K) <> ckLocalVar) or RT.IsId(K, 'Result') then Continue;
    E := StatementEnd(K + 2, B);
    if E < 0 then Continue;
    { ... a Create at the statement's end }
    J := E - 1;
    if RT.IsSy(J, syRParen) then
    begin
      while (J > K) and not RT.IsSy(J, syLParen) do Dec(J);
      Dec(J);
    end;
    if not (RT.IsId(J, 'Create') and RT.IsSy(J - 1, syDot)) then Continue;
    Name := RT.Txt(K);
    { its Free later in the body }
    F := -1;
    for J := E + 1 to B - 1 do
      if (RT.IsId(J, Name) and RT.IsSy(J + 1, syDot) and (RT.IsId(J + 2, 'Free') or RT.IsId(J + 2, 'Destroy')) and
        not RT.IsSy(J - 1, syDot)) or
        (RT.IsId(J, 'FreeAndNil') and RT.IsSy(J + 1, syLParen) and RT.IsId(J + 2, Name) and RT.IsSy(J + 3, syRParen)) then
      begin
        F := J;
        Break;
      end
      else if RT.IsId(J, Name) and RT.IsSy(J + 1, syAssign) then
        Break;        // given another object before any Free
    if (F < 0) or (F = E + 1) then Continue;
    if InPart(F, kwFinally) or InPart(F, kwExcept) then Continue;
    { a Free that always runs: a statement of its own in the Create's block (one in a branch frees on a path that
      may hand the object on) }
    if not (RT.IsSy(F - 1, sySemicolon) or RT.IsKw(F - 1, kwBegin)) or
      (Bl.EnclosingBlock(RT.T[F].Start) <> Bl.EnclosingBlock(RT.T[K].Start)) then Continue;
    Fe := StatementEnd(F, B);
    if Fe < 0 then Continue;
    { handed on before the Free (Other := X): the object may live on there, the Free is for another path }
    J := E + 1;
    while (J < F) and not (RT.IsSy(J, syAssign) and RT.IsId(J + 1, Name) and
      (RT.IsSy(J + 2, sySemicolon) or RT.IsKw(J + 2, kwEnd) or RT.IsKw(J + 2, kwElse))) do Inc(J);
    if J < F then Continue;
    Add(inFreeOutsideTry, RT.T[K].Start, RT.T[K].Len, Format(SFreeOutsideTry, [Name]));
  end;
end;

{ --- Win64 --- }

{ the 64-bit form of a window or class function and of a window index: SetWindowLongW -> SetWindowLongPtrW,
  GWL_WNDPROC -> GWLP_WNDPROC, DWL_USER -> DWLP_USER; a class index stays (GCLP_ has the same values, and RAD Studio's
  Windows only the GCL_ names) }
function PtrFunctionName(const S: string): string;
begin
  if (S <> '') and (UpCase(S[Length(S)]) in ['A', 'W']) and not AnsiEndsText('Long', S) then
    Result := Copy(S, 1, Length(S) - 1) + 'Ptr' + S[Length(S)]
  else
    Result := S + 'Ptr';
end;

function PtrIndexName(const S: string): string;
begin
  if AnsiStartsText('GWL_', S) then Result := 'GWLP_' + Copy(S, 5, MaxInt)
  else if AnsiStartsText('DWL_', S) then Result := 'DWLP_' + Copy(S, 5, MaxInt)
  else Result := S;
end;

const
  { the calls that put an integer into a list's slot as a pointer or an object, or look one up there }
  SlotCallNames: array[0..12] of string = ('AddObject', 'InsertObject', 'Add', 'Insert', 'IndexOf', 'IndexOfObject',
    'Remove', 'Extract', 'Push', 'Exists', 'AddChildObject', 'AddChildObjectFirst', 'AddObjectFirst');

{ an expression that reads a slot which keeps an integer as a pointer or an object - a list's item (List.Objects[I],
  List[I]), a node's Data: a cast of it to an integer reads the integer back -, or one as wide as a pointer in RAD
  Studio's units: a component's Tag, a message's WParam and LParam }
function IntegerSlot(const Expr: string): Boolean;
const
  Names: array[0..3] of string = ('Data', 'Tag', 'WParam', 'LParam');
var
  S: string;
  I: Integer;
begin
  S := Trim(Expr);
  Result := (S <> '') and (S[Length(S)] = ']');
  for I := Low(Names) to High(Names) do
    Result := Result or SameText(S, Names[I]) or AnsiEndsText('.' + Names[I], S);
end;

{ the cast at token K puts an integer into such a slot: it is assigned to one (Node.Data := Pointer(I),
  List.Objects[J] := TObject(I)), or an argument of a list's call (AddObject(S, TObject(I)), FList.Add(Pointer(N))) }
function TInspector.IntoSlot(K: Integer): Boolean;
var
  J, Depth: Integer;
begin
  Result := RT.IsSy(K - 1, syAssign) and (RT.IsSy(K - 2, syRBracket) or RT.IsId(K - 2, 'Data') or RT.IsId(K - 2, 'Tag'));
  if Result then Exit;
  { the call around it: the '(' that opens before K at the depth of K }
  Depth := 0;
  J := K - 1;
  while J >= 0 do
  begin
    if RT.IsSy(J, syRParen) or RT.IsSy(J, syRBracket) then Inc(Depth)
    else if RT.IsSy(J, syLParen) or RT.IsSy(J, syLBracket) then
    begin
      if Depth = 0 then Break;
      Dec(Depth);
    end
    else if RT.IsSy(J, sySemicolon) or (RT.T[J].Kind = tkKeyword) then Exit;
    Dec(J);
  end;
  Result := (J > 0) and RT.IsSy(J, syLParen) and RT.IsIdent(J - 1) and (AnsiIndexText(RT.Txt(J - 1), SlotCallNames) >= 0);
end;

{ the tokens dcc64 compiles: a lexer with code insight's symbols (WIN64 ...) skips what they leave out - a raw token
  whose start it does not give is in an inactive part (under $IFDEF WIN32, $IFNDEF CPUX64 ...) }
procedure TInspector.FindActive;
var
  Lex: TPasLexer;
begin
  Active := TBits.Create;
  Active.Size := Length(Src) + 1;
  Lex := TPasLexer.Create(Src);
  try
    Lex.ProcessDirectives := True;
    Lex.AutoAsm := True;
    Lex.AddDefines(CI.Defines);
    Lex.Next;
    while Lex.Tok.Kind <> tkEOF do
    begin
      if (Lex.Tok.Len > 0) and (Lex.Tok.Start >= 0) and (Lex.Tok.Start < Active.Size) then Active[Lex.Tok.Start] := True;
      Lex.Next;
    end;
  finally
    Lex.Free;
  end;
end;

function TInspector.IsActive(K: Integer): Boolean;
begin
  Result := (Active = nil) or Active[RT.T[K].Start];
end;

{ what a type is, asked once a name: in the scope of offset Pos }
function TInspector.Category(const TypeName: string; Pos: Integer): TCITypeCategory;
var
  I: Integer;
begin
  if Categories = nil then
  begin
    Categories := TStringList.Create;
    Categories.Sorted := True;
  end;
  I := Categories.IndexOf(UpperCase(TypeName));
  if I < 0 then
    I := Categories.AddObject(UpperCase(TypeName), TObject(Ord(CI.TypeCategory(FileName, Src, Pos, TypeName))));
  Result := TCITypeCategory(Integer(Categories.Objects[I]));
end;

{ the token after the argument that begins at K, inside a call whose ')' is Close: a ',' at its own depth, or Close }
function TInspector.ArgEnd(K, Close: Integer): Integer;
var
  Depth: Integer;
begin
  Depth := 0;
  Result := K;
  while Result < Close do
  begin
    if RT.IsSy(Result, syLParen) or RT.IsSy(Result, syLBracket) then Inc(Depth)
    else if RT.IsSy(Result, syRParen) or RT.IsSy(Result, syRBracket) then Dec(Depth)
    else if (Depth = 0) and RT.IsSy(Result, syComma) then Exit;
    Inc(Result);
  end;
end;

{ the Win64 inspections of a routine's body (tokens A .. B - 1; Name: the routine's), in its active code: an asm
  block, a name RAD Studio lacks, the 32-bit window functions with a pointer's index, Set8087CW, SizeOf(Char) = 1 -
  and, by code insight's types of what they take, a cast between a pointer and a 32-bit integer and a string's
  Length as a byte count }
procedure TInspector.Win64Body(A, B: Integer; const Name: string);
var
  K, J, E, I, Close: Integer;
  Exprs, Types: TStringList;
  Toks: array of Integer;      // an expression's call: the cast's token, or Length's
  T, S: string;

  { the type of the expression X0 .. X1 - 1 where it stands (the text unchanged: code insight's parse of it serves
    each one) }
  procedure Ask(Tok, X0, X1: Integer);
  begin
    Exprs.Add(Copy(Src, RT.T[X0].Start + 1, RT.EndOf(X1 - 1) - RT.T[X0].Start));
    Types.Add(CI.ExprTypeName(FileName, Src, RT.T[X0].Start, RT.EndOf(X1 - 1)));
    SetLength(Toks, Exprs.Count);
    Toks[Exprs.Count - 1] := Tok;
  end;

begin
  Exprs := TStringList.Create;
  Types := TStringList.Create;
  try
    for K := A to B - 1 do
    begin
      if not IsActive(K) then Continue;
      if RT.IsKw(K, kwAsm) then Add(inAsm, RT.T[K].Start, RT.T[K].Len, Format(SAsmBlock, [Name]));
      if not RT.IsIdent(K) or RT.IsSy(K - 1, syDot) then Continue;
      if inWin64Missing in Enabled then
      begin
        I := Win64NameIndex(RT.Txt(K));
        if (I >= 0) and (KindOf(K) <> ckUnknown) then
          Add(inWin64Missing, RT.T[K].Start, RT.T[K].Len, Format(SWin64Missing, [RT.Txt(K), Win64Names[I].Instead]));
      end;
      if not RT.IsSy(K + 1, syLParen) then Continue;
      Close := RT.MatchClose(K + 1);
      if Close < 0 then Continue;
      if (inPtrCast in Enabled) and (Close > K + 2) and ((AnsiIndexText(RT.Txt(K), IntCastNames) >= 0) or
        (AnsiIndexText(RT.Txt(K), PtrCastNames) >= 0)) then
        Ask(K, K + 2, Close);
      if (inWindowLong in Enabled) and (AnsiIndexText(RT.Txt(K), WindowLongNames) >= 0) then
      begin
        E := ArgEnd(K + 2, Close);
        if (E < Close) and RT.IsIdent(E + 1) and (ArgEnd(E + 1, Close) = E + 2) and
          (AnsiIndexText(RT.Txt(E + 1), PtrIndexNames) >= 0) then
          Add(inWindowLong, RT.T[K].Start, RT.T[K].Len, Format(SWindowLong, [RT.Txt(K), RT.Txt(E + 1),
            PtrFunctionName(RT.Txt(K)) + ' with ' + PtrIndexName(RT.Txt(E + 1))]));
      end;
      if (inExtended in Enabled) and (RT.IsId(K, 'Set8087CW') or RT.IsId(K, 'Get8087CW')) then
        Add(inExtended, RT.T[K].Start, RT.T[K].Len, Format(S8087CW, [RT.Txt(K)]));
      if (inStringBytes in Enabled) and RT.IsId(K, 'SizeOf') and RT.IsId(K + 2, 'Char') and (Close = K + 3) and
        (((RT.IsSy(Close + 1, syEqual) or RT.IsSy(Close + 1, syNotEqual)) and (RT.Txt(Close + 2) = '1')) or
        ((RT.IsSy(K - 1, syEqual) or RT.IsSy(K - 1, syNotEqual)) and (RT.Txt(K - 2) = '1'))) then
        Add(inStringBytes, RT.T[K].Start, RT.EndOf(Close) - RT.T[K].Start, SCharSize);
      if (inStringBytes in Enabled) and (AnsiIndexText(RT.Txt(K), ByteCallNames) >= 0) then
      begin
        J := K + 2;
        while J < Close do
        begin
          E := ArgEnd(J, Close);
          if RT.IsId(J, 'Length') and RT.IsSy(J + 1, syLParen) and (RT.MatchClose(J + 1) = E - 1) and (E - 1 > J + 2) then
            Ask(J, J + 2, E - 1);
          J := E + 1;
        end;
      end;
    end;
    for I := 0 to Exprs.Count - 1 do
    begin
      if I >= Types.Count then Break;
      T := Types[I];
      K := Toks[I];
      if T = '' then Continue;
      if RT.IsId(K, 'Length') then
      begin
        { a string's: Unicode in a Win64 program (an AnsiString stays bytes) }
        if SameText(T, 'string') then
          Add(inStringBytes, RT.T[K].Start, RT.EndOf(RT.MatchClose(K + 1)) - RT.T[K].Start, Format(SLengthBytes, [Exprs[I]]));
        Continue;
      end;
      J := AnsiIndexText(RT.Txt(K), IntCastNames);
      if J >= 0 then
      begin
        { a pointer cut - not an integer read back from a slot that keeps one (List.Objects[I], Node.Data, List[I]) }
        if (Category(T, RT.T[K].Start) in [tcPointer, tcClass, tcInterface, tcProc]) and not IntegerSlot(Exprs[I]) then
        begin
          if J < SignedCasts then S := 'INT_PTR' else S := 'UINT_PTR';
          Add(inPtrCast, RT.T[K].Start, RT.T[K].Len, Format(SPtrCast, [RT.Txt(K), S]));
        end;
      end
      { an integer made a pointer - not a component's Tag, which RAD Studio's VCL makes as wide as a pointer, a constant
        (TObject(1), Ord(X)), or an integer put into a slot that keeps one (AddObject(S, TObject(I)), Node.Data := ...) }
      else if (AnsiIndexText(T, IntCastNames) >= 0) and not IntegerSlot(Exprs[I]) and not IntoSlot(K) and
        not (RT.T[K + 2].Kind = tkNumber) and not RT.IsId(K + 2, 'Ord') then
        Add(inPtrCast, RT.T[K].Start, RT.T[K].Len, Format(SIntToPtr, [RT.Txt(K)]));
    end;
  finally
    Types.Free;
    Exprs.Free;
  end;
end;

{ Extended in a record's fields: the record's layout differs between Delphi 6 (10 bytes) and Win64 (8) - its active
  code, every record of the text }
procedure TInspector.Win64Records;
var
  K, Depth: Integer;
begin
  if not (inExtended in Enabled) then Exit;
  Depth := 0;
  for K := 0 to RT.N - 1 do
  begin
    if RT.IsKw(K, kwRecord) then Inc(Depth)
    else if (Depth > 0) and RT.IsKw(K, kwEnd) then Dec(Depth)
    else if (Depth > 0) and RT.IsId(K, 'Extended') and RT.IsSy(K - 1, syColon) and IsActive(K) then
      Add(inExtended, RT.T[K].Start, RT.T[K].Len, SExtendedField);
  end;
end;

{ --- Android --- }

{ what the Android compiler refuses, in the code its symbols (ANDROID ...) leave active: the places of the text's syntax
  tree that SdDroidRules finds, each with the compiler's own message }
procedure TInspector.Android;
begin
  Tree := TPasCheck.Create;
  try
    if Tree.Parse(Src, CI.Defines, nil) then FindDroidRefusals(Tree, DroidRefusal);
  finally
    FreeAndNil(Tree);
  end;
end;

procedure TInspector.DroidRefusal(R: TDroidRefusal; Tok: Integer);
var
  T: PToken;
begin
  T := Tree.Token(Tok);
  Add(DroidInspections[R], T.Start, T.Len, DroidRefusalMsgs[R]);
end;

{ the warnings of the routines: their bodies' tokens; a function that never names its Result; an override without
  inherited }
procedure TInspector.Routines;
var
  R, A, B, K, H, NameTok: Integer;
  IsFunc, Named, Raises, Inherits: Boolean;
  Nav: TCINavigation;
  Name: string;

  { the declaration of method Meth of class Cls says override }
  function OverrideOfName(const Cls, Meth: string): Boolean;
  var
    J, L: Integer;
    It: TCINavItem;
    Decl: string;
  begin
    Result := False;
    for J := 0 to Nav.Routines.Count - 1 do
    begin
      It := TCINavItem(Nav.Routines[J]);
      if (It.Owner = nil) or not SameText(It.Owner.Name, Cls) or not SameText(It.Name, Meth) or (It.DeclFirst <= 0) then
        Continue;
      Decl := '';
      for L := It.DeclFirst to It.DeclLast do Decl := Decl + ' ' + LowerCase(TextLine(Src, L));
      Result := Pos('override', Decl) > 0;
      if Result then Exit;
    end;
  end;

begin
  Nav := nil;
  try
    for R := 0 to Bl.RoutineCount - 1 do
    begin
      if not BodyTokens(R, A, B) then Continue;
      { the heading: function / constructor ..., its name (the last before '(' ';' ':') }
      H := RT.FirstAt(Bl.Routines[R].Start);
      if RT.IsKw(H, kwClass) then Inc(H);
      IsFunc := RT.IsKw(H, kwFunction);
      NameTok := H + 1;
      while RT.IsSy(NameTok + 1, syDot) and RT.IsIdent(NameTok + 2) do Inc(NameTok, 2);
      if Bl.Words[Bl.Routines[R].Body].Kind = bkAsm then
      begin
        { a routine of assembler: Delphi 6's is x86 code (its x64 alternative under $IFDEF CPUX64 is the active one) }
        if (Active <> nil) and RT.IsIdent(NameTok) and IsActive(A) then
        begin
          { x64 code names its 64-bit registers }
          K := A;
          while (K < B) and not (RT.IsIdent(K) and (AnsiIndexText(RT.Txt(K), X64Registers) >= 0)) do Inc(K);
          if K = B then Add(inAsm, RT.T[NameTok].Start, RT.T[NameTok].Len, Format(SAsmRoutine, [RT.Txt(NameTok)]));
        end;
        Continue;
      end;
      Body(A, B);
      FreeOutsideTry(A, B);
      if not RT.IsIdent(NameTok) then Continue;
      Name := RT.Txt(NameTok);
      if Active <> nil then Win64Body(A, B, Name);
      Named := False;
      Raises := False;
      Inherits := False;
      for K := A to B - 1 do
      begin
        if RT.IsId(K, 'Result') or (RT.IsId(K, Name) and RT.IsSy(K + 1, syAssign)) then Named := True;
        if RT.IsKw(K, kwRaise) then Raises := True;
        if RT.IsKw(K, kwInherited) then Inherits := True;
        { a call of another constructor of its own - CreateNew, CreateShared -, which calls inherited }
        if RT.IsIdent(K) and (RT.T[K].PLen >= 6) and (RT.T[K].Ptr^ in ['C', 'c']) and
          AnsiStartsText('Create', RT.Txt(K)) and not RT.IsSy(K - 1, syDot) and
          (RT.IsSy(K + 1, syLParen) or RT.IsSy(K + 1, sySemicolon)) then Inherits := True;
      end;
      if IsFunc and not Named and not Raises then
        Add(inResultNotSet, RT.T[NameTok].Start, RT.T[NameTok].Len, Format(SResultNotSet, [Name]));
      { an override that is to call inherited: of a method (TFoo.Bar) }
      if Inherits or not (inMissingInherited in Enabled) or (NameTok = H + 1) then Continue;
      if not (RT.IsKw(H, kwConstructor) or RT.IsKw(H, kwDestructor)) then
      begin
        K := 0;
        while (K <= High(InheritNames)) and not SameText(InheritNames[K], Name) do Inc(K);
        if K > High(InheritNames) then Continue;
      end;
      if Nav = nil then Nav := CI.GetNavigation(FileName, Src);
      if OverrideOfName(RT.Txt(NameTok - 2), Name) then
        Add(inMissingInherited, RT.T[NameTok].Start, RT.T[NameTok].Len, Format(SMissingInherited, [Name]));
    end;
  finally
    Nav.Free;
  end;
end;

{ the try statements' parts: an except part that does nothing; Exit, Break, Continue in a finally part (Break and
  Continue not of a loop inside it) }
procedure TInspector.TryParts;
var
  I, A, B, K, E: Integer;
  Empty, Loop: Boolean;
begin
  for I := 0 to Bl.WordCount - 1 do
  begin
    if not TryPart(I, K, E) then Continue;
    A := K + 1;
    B := RT.FirstAt(E);
    if RT.IsKw(A - 1, kwExcept) then
    begin
      Empty := True;
      K := A;
      while Empty and (K < B) do
      begin
        if RT.IsId(K, 'on') then
        begin
          { on [E:] EFoo do: the handler's head }
          while (K < B) and not RT.IsKw(K, kwDo) do Inc(K);
          Inc(K);
          Continue;
        end;
        if RT.IsSy(K, sySemicolon) or RT.IsKw(K, kwElse) or RT.IsKw(K, kwBegin) or RT.IsKw(K, kwEnd) then Inc(K)
        else Empty := False;
      end;
      if Empty and not HasComment(RT.EndOf(A - 1), E) then
        Add(inEmptyExcept, RT.T[A - 1].Start, RT.T[A - 1].Len, SEmptyExcept);
    end
    else if RT.IsKw(A - 1, kwFinally) then
    begin
      Loop := False;
      for K := A to B - 1 do
      begin
        if RT.IsKw(K, kwFor) or RT.IsKw(K, kwWhile) or RT.IsKw(K, kwRepeat) then Loop := True;
        if RT.IsSy(K - 1, syDot) then Continue;
        if RT.IsId(K, 'Exit') or (not Loop and (RT.IsId(K, 'Break') or RT.IsId(K, 'Continue'))) then
          Add(inExitInFinally, RT.T[K].Start, RT.T[K].Len, Format(SExitInFinally, [RT.Txt(K)]));
      end;
    end;
  end;
end;

function Inspect(CI: TCodeInsight; const FileName, Source: string; Enabled: TInspections): TInspectResult;
var
  Snap: TCISnapshot;
begin
  Result := nil;
  if (CI = nil) or (Enabled = []) then Exit;
  Snap := TCISnapshot.Create(CI, FileName, Source);
  try
    Result := InspectIn(Snap, Enabled);
  finally
    Snap.Free;
  end;
end;

function InspectIn(Snap: TCISnapshot; Enabled: TInspections): TInspectResult;
var
  Ins: TInspector;
  R, A, B, K, J: Integer;
  Win64: Boolean;
begin
  Result := nil;
  if (Snap = nil) or (Snap.CI = nil) or ((Enabled = []) and ((InspectPatterns = nil) or (InspectPatterns.InspectCount = 0))) then
    Exit;
  Ins := TInspector.Create;
  try
    Ins.CI := Snap.CI;
    Ins.FileName := Snap.FileName;
    Ins.Src := Snap.Source;
    { a platform's only while code insight has its compiler's symbols: the project's target platform is that one }
    for K := Low(PlatformInspections) to High(PlatformInspections) do
      if Snap.CI.Defines.IndexOf(PlatformInspections[K].Define) < 0 then
        Enabled := Enabled - PlatformInspections[K].Kinds;
    Ins.Enabled := Enabled;
    Ins.RT := Snap.Tokens;
    Ins.Bl := Snap.Blocks;
    Ins.Res := TInspectResult.Create;
    Win64 := Enabled * Win64Inspections <> [];
    if Win64 then Ins.FindActive;
    { the names whose kind decides: an assigned name (a local variable's Create), a raised one, Format; for Win64 a
      name RAD Studio lacks }
    for R := 0 to Ins.Bl.RoutineCount - 1 do
    begin
      if not Ins.BodyTokens(R, A, B) then Continue;
      for K := A to B - 1 do
        if (Ins.RT.IsIdent(K) and Ins.RT.IsSy(K + 1, syAssign) and not Ins.RT.IsSy(K - 1, syDot)) or
          (Ins.RT.IsId(K, 'Format') and Ins.RT.IsSy(K + 1, syLParen)) or
          (Win64 and Ins.RT.IsIdent(K) and not Ins.RT.IsSy(K - 1, syDot) and (Win64NameIndex(Ins.RT.Txt(K)) >= 0)) then
          Ins.Asked.Add(Pointer(K))
        else if Ins.RT.IsKw(K, kwRaise) and Ins.RT.IsIdent(K + 1) then
        begin
          J := K + 1;
          while Ins.RT.IsSy(J + 1, syDot) and Ins.RT.IsIdent(J + 2) do Inc(J, 2);
          if Ins.RT.IsSy(J + 1, syLParen) then Ins.Asked.Add(Pointer(J));
        end;
    end;
    Ins.AskKinds;
    Ins.FindParts;
    Ins.Routines;
    Ins.TryParts;
    if Win64 then Ins.Win64Records;
    if Enabled * AndroidInspections <> [] then Ins.Android;
    Ins.Patterns;
    Ins.SortWarnings;
    Result := Ins.Res;
    Ins.Res := nil;
  finally
    Ins.Res.Free;
    Ins.Free;
  end;
end;

{ the user's structural patterns marked as inspections (SdStructSearch.InspectPatterns): a warning at each match, the
  pattern's message and name }
procedure TInspector.Patterns;
var
  I, K: Integer;
  P: TStructPattern;
  M: TStructMatcher;
  L: TList;
begin
  if InspectPatterns = nil then Exit;
  L := TList.Create;
  try
    for I := 0 to InspectPatterns.Count - 1 do
    begin
      P := InspectPatterns[I];
      if not P.Inspect then Continue;
      M := TStructMatcher.Create(P.Pattern);
      try
        M.FindIn(RT, L);
        for K := 0 to L.Count - 1 do
        begin
          Put(Low(TInspection), TStructMatch(L[K]).Start, TStructMatch(L[K]).Len, P.WarningText);
          TObject(L[K]).Free;
        end;
        L.Clear;
      finally
        M.Free;
      end;
    end;
  finally
    L.Free;
  end;
end;

{ --- the quick fixes --- }

function InspectionFix(const Source: string; const W: TCIError; out Fix: TInspectFix): Boolean;
var
  Kind: TInspection;
  RT: TRawToks;
  K, J, E, F, Fe, LS, LE, CreateEnd, FreeLS, FreeLE: Integer;
  S, Ind, Mid, Name, Lines: string;
  L: TStringList;
begin
  Result := False;
  Fix.Caption := '';
  Fix.Start := 0;
  Fix.Len := 0;
  Fix.Text := '';
  Fix.RemoveWith := False;
  Fix.UsesUnit := '';
  if (InspectPatterns <> nil) and (InspectPatterns.PatternOfWarning(W.Msg) <> nil) then
  begin
    Result := PatternFix(Source, W, Fix);
    Exit;
  end;
  if not InspectionOf(W.Msg, Kind) then Exit;
  RT := TRawToks.Create(Source, False);
  try
    K := RT.FirstAt(W.Start);
    if (K >= RT.N) or (RT.T[K].Start <> W.Start) then Exit;
    { the second kinds of the Win64 inspections have none }
    if (Kind in Win64Inspections) and not MatchesTemplate(W.Msg, Templates[Kind]) then Exit;
    case Kind of
      inPtrCast:
        begin
          { Integer(P) -> INT_PTR(P): Windows' names, in Delphi 6's modernized Windows and in RAD Studio's }
          J := AnsiIndexText(RT.Txt(K), IntCastNames);
          if J < 0 then Exit;
          if J < SignedCasts then Fix.Text := 'INT_PTR' else Fix.Text := 'UINT_PTR';
          Fix.Caption := 'Cast to ' + Fix.Text;
          Fix.Start := W.Start;
          Fix.Len := RT.T[K].Len;
          Fix.UsesUnit := 'Windows';
          Result := True;
        end;
      inWindowLong:
        begin
          { SetWindowLong(H, GWL_WNDPROC, ...) -> SetWindowLongPtr(H, GWLP_WNDPROC, ...): WindowsEx's in Delphi 6,
            Windows' in RAD Studio }
          if not RT.IsSy(K + 1, syLParen) then Exit;
          E := K + 2;
          J := 0;
          while (E < RT.N) and not ((J = 0) and (RT.IsSy(E, syComma) or RT.IsSy(E, syRParen))) do
          begin
            if RT.IsSy(E, syLParen) or RT.IsSy(E, syLBracket) then Inc(J)
            else if RT.IsSy(E, syRParen) or RT.IsSy(E, syRBracket) then Dec(J);
            Inc(E);
          end;
          if not RT.IsSy(E, syComma) or not RT.IsIdent(E + 1) then Exit;
          Fix.Caption := 'Use ' + PtrFunctionName(RT.Txt(K));
          Fix.Start := W.Start;
          Fix.Len := RT.EndOf(E + 1) - W.Start;
          Fix.Text := PtrFunctionName(RT.Txt(K)) + Copy(Source, RT.EndOf(K) + 1, RT.T[E + 1].Start - RT.EndOf(K)) +
            PtrIndexName(RT.Txt(E + 1));
          Fix.UsesUnit := 'WindowsEx';
          Result := True;
        end;
      inStringBytes:
        begin
          { Length(S) -> Length(S) * SizeOf(Char): the bytes with either compiler }
          if not RT.IsId(K, 'Length') or not RT.IsSy(K + 1, syLParen) then Exit;
          E := RT.MatchClose(K + 1);
          if E < 0 then Exit;
          Fix.Caption := 'Count bytes: * SizeOf(Char)';
          Fix.Start := RT.EndOf(E);
          Fix.Text := ' * SizeOf(Char)';
          Result := True;
        end;
      inWith:
        begin
          Fix.Caption := 'Remove the with statement';
          Fix.Start := W.Start;
          Fix.RemoveWith := True;
          Result := True;
        end;
      inDestroyCalled:
        begin
          Fix.Caption := 'Call Free';
          Fix.Start := W.Start;
          Fix.Len := W.Len;
          Fix.Text := 'Free';
          Result := True;
        end;
      inRaiseCast:
        begin
          { the name before '(' gets .Create }
          Fix.Caption := 'Raise a new exception (.Create)';
          Fix.Start := W.Start + W.Len;
          Fix.Text := '.Create';
          Result := True;
        end;
      inCompareBool:
        begin
          { safe where the comparison stands alone: after if, while, until, (, :=, ',' and before then, do, ),
            ';', ',', end, else }
          J := RT.FirstAt(W.Start + W.Len) - 1;
          if not (RT.IsKw(K - 1, kwIf) or RT.IsKw(K - 1, kwWhile) or RT.IsKw(K - 1, kwUntil) or RT.IsSy(K - 1, syLParen) or
            RT.IsSy(K - 1, syAssign) or RT.IsSy(K - 1, syComma)) then Exit;
          if not (RT.IsKw(J + 1, kwThen) or RT.IsKw(J + 1, kwDo) or RT.IsSy(J + 1, syRParen) or
            RT.IsSy(J + 1, sySemicolon) or RT.IsSy(J + 1, syComma) or RT.IsKw(J + 1, kwEnd) or RT.IsKw(J + 1, kwElse)) then
            Exit;
          S := Copy(Source, W.Start + 1, RT.T[J - 1].Start - W.Start);
          S := TrimRight(S);
          { X = True, X <> False: X; X = False, X <> True: not X }
          if RT.IsSy(J - 1, syEqual) = RT.IsId(J, 'True') then Fix.Text := S else Fix.Text := 'not ' + S;
          Fix.Caption := 'Use ''' + Fix.Text + '''';
          Fix.Start := W.Start;
          Fix.Len := W.Len;
          Result := True;
        end;
      inSelfAssign:
        begin
          Fix.Caption := 'Remove the statement';
          E := RT.FirstAt(W.Start + W.Len);
          F := W.Start + W.Len;
          if RT.IsSy(E, sySemicolon) then F := RT.EndOf(E);
          if AloneOnLine(Source, W.Start, F) then
          begin
            Fix.Start := LineStartOf(Source, W.Start);
            Fix.Len := NextLineStart(Source, F) - Fix.Start;
          end
          else
          begin
            Fix.Start := W.Start;
            Fix.Len := F - W.Start;
          end;
          Result := True;
        end;
      inFreeOutsideTry:
        begin
          { X := T.Create; ... X.Free; - each alone on its line: try after the first, the lines between indented,
            the Free in finally }
          Name := RT.Txt(K);
          J := K;
          while (J < RT.N) and not RT.IsSy(J, sySemicolon) do Inc(J);
          if J >= RT.N then Exit;
          CreateEnd := RT.EndOf(J);
          F := -1;
          for E := J + 1 to RT.N - 1 do
            if (RT.IsId(E, Name) and RT.IsSy(E + 1, syDot) and (RT.IsId(E + 2, 'Free') or RT.IsId(E + 2, 'Destroy'))) or
              (RT.IsId(E, 'FreeAndNil') and RT.IsSy(E + 1, syLParen) and RT.IsId(E + 2, Name)) then
            begin
              F := E;
              Break;
            end;
          if F < 0 then Exit;
          Fe := F;
          while (Fe < RT.N) and not RT.IsSy(Fe, sySemicolon) do Inc(Fe);
          if Fe >= RT.N then Exit;
          if not AloneOnLine(Source, RT.T[K].Start, CreateEnd) or not AloneOnLine(Source, RT.T[F].Start, RT.EndOf(Fe)) then
            Exit;
          LS := LineStartOf(Source, RT.T[K].Start);
          Ind := LineIndent(Source, LS);
          LE := NextLineStart(Source, CreateEnd);
          FreeLS := LineStartOf(Source, RT.T[F].Start);
          FreeLE := NextLineStart(Source, RT.EndOf(Fe));
          if FreeLS < LE then Exit;
          Mid := Copy(Source, LE + 1, FreeLS - LE);
          L := TStringList.Create;
          try
            L.Text := Mid;
            Lines := '';
            for J := 0 to L.Count - 1 do
              if Trim(L[J]) = '' then Lines := Lines + #13#10 else Lines := Lines + '  ' + L[J] + #13#10;
          finally
            L.Free;
          end;
          Fix.Caption := 'Free it in try ... finally';
          Fix.Start := LE;
          Fix.Len := FreeLE - LE;
          Fix.Text := Ind + 'try' + #13#10 + Lines + Ind + 'finally' + #13#10 + '  ' +
            Copy(Source, FreeLS + 1, LineEndOf(Source, RT.EndOf(Fe)) - FreeLS) + #13#10 + Ind + 'end;' + #13#10;
          Result := True;
        end;
    end;
  finally
    RT.Free;
  end;
end;

end.