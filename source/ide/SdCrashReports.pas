{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit SdCrashReports;

{ D6 Studio - crash reports read back. The frames of a stack as D6 Studio's crash log and the programs' exception
  reports write them (SdDiag.StackFrameFormat: the module, its offset, then a symbol) parsed (ParseFrame) and told
  apart (StackKey: the class, the message without its addresses, the top of the stack); the exception reports of a
  program built with Project | Options | Linker | Report unhandled exceptions (D7StudioExceptions) read from their
  files (ReadCrashReports, CrashReportFiles) and one taken out of its file (DeleteCrashReport). The build archive: each
  such build's detailed map and its program's headers kept per user under the program's checksum and image size, which
  every report carries for each of its modules (ArchiveBuild, ArchivedBuild), and the frames a report left without a
  routine or a line named from it (TCrashResolver). bugreport and the Crash Reports view share this unit; it uses the
  map reader and the file helpers, nothing of the IDE. }

interface

uses
  Windows, SysUtils, Classes, SdDbgTD32;

type
  { a frame of a stack: its module and offset, its symbol and source line as written or from a map }
  TCrashFrame = record
    Module: string;
    Offset: Cardinal;
    Symbol: string;          // the routine or the export, as written or from the map; '' none
    SrcFile: string;         // the source file as the map names it; '' unknown
    Line: Integer;           // 0: unknown
    FromMap: Boolean;        // named here from a map
    Stale: string;           // why the module's map does not apply to it; '' it does
  end;
  TCrashFrames = array of TCrashFrame;

  { a part of a report with a stack of its own: an exception before the one reported, another thread }
  TCrashStack = class
  public
    Title: string;
    Frames: TCrashFrames;
  end;

  { a module of a report's list: where it was loaded, its size, version, checksum and file }
  TCrashModuleInfo = record
    Name, Version, Path: string;
    Base, Size, Checksum: Cardinal;
  end;

  { an exception report of a program (D7StudioExceptions), as its file holds it }
  TCrashReport = class
  public
    FileName: string;        // the file it was read from
    Text: string;            // its lines, its header first
    Time: TDateTime;         // 0: unknown
    TimeText, ProgramPath, Version, ExClass, Msg, Thread, Outcome: string;
    Checksum, ImageSize: Cardinal; // the program's build
    Address: TCrashFrame;
    AfterCall: Boolean;      // Address (Stack's first frame) is the raise's return address, not a faulting instruction
    Stack: TCrashFrames;
    Before: TList;           // TCrashStack: the exceptions before it, newest first
    Threads: TList;          // TCrashStack: the program's other threads
    Modules: array of TCrashModuleInfo;
    System: string;          // the System part's lines
    constructor Create;
    destructor Destroy; override;
    { the program's file name }
    function ProgramName: string;
    { the module of the report's list named Name (-1: none) }
    function ModuleIndex(const Name: string): Integer;
    { the first frame of Stack with a source line (-1: none) }
    function SourceFrame: Integer;
    { what reports of one crash share (StackKey; the program's own frames with its build) }
    function Key: string;
  end;

const
  { the line a report begins with (D7StudioExceptions.ReportHeader) }
  CrashReportHeader = '==== D6 Studio exception report ====';
  { the frames of the top of a stack that tell two crashes apart }
  StackKeyFrames = 6;
  { the builds of one program the archive keeps }
  ArchiveBuilds = 50;

{ S[P .. P + 7] are hex digits }
function IsHex8(const S: string; P: Integer): Boolean;
{ S with every run of 8 hex digits (an address) as ########: two crashes of one place whose messages name other
  addresses are one }
function WithoutAddresses(const S: string): string;
{ a frame's symbol into F: "<name>  (<file>:<line>)" (the crash log's) or "<name> (<file>, line <n>)" (a program's
  report) - the name, the file and the line -; another symbol stays whole }
procedure SplitSymbol(const Sym: string; var F: TCrashFrame);
{ "  <module> <8 hex digits>[  <symbol>]", the module padded (StackFrameFormat); False: no frame }
function ParseFrame(const S: string; out F: TCrashFrame): Boolean;
{ what two crashes of one place share: the class, the message without addresses, the top of the stack - a frame of
  Tagged with Tag, as the same offset in two builds is other code }
function StackKey(const ExClass, Msg: string; const Frames: TCrashFrames; const Tagged, Tag: string): string;
{ the procedure and the source line of an address of a module (RVA), from its map read by Info: Name a map's name,
  "Unit.TClass.Method" ('' none), SrcFile as the map names the file and Line (0: none) }
procedure MapAddress(Info: TTD32Info; RVA: Cardinal; out Name, SrcFile: string; out Line: Integer);
{ a frame as a row shows it: its routine, else its module and offset; where its source is: "File.pas, line N" ('' none) }
function FrameCaption(const F: TCrashFrame): string;
function FrameWhere(const F: TCrashFrame): string;

{ the reports of a file appended to List (TCrashReport), as the file has them (oldest first) }
procedure ReadCrashReports(const FileName: string; List: TList);
{ the files a program's reports go to that are there: <program>.crash.txt beside it, then in the user's local
  application data }
procedure CrashReportFiles(const ExeName: string; Files: TStrings);
{ R taken out of its file (the file deleted when it was the last); False: the file could not be written }
function DeleteCrashReport(R: TCrashReport): Boolean;

{ the build archive's folder: Builds of D6 Studio's local data }
function BuildArchiveDir: string;
{ a build kept: Module's detailed map (MapName) and its program's headers (Header, its first 4 KB, which the map
  reader takes the sections from) under its checksum and image size; the oldest of the module's builds beyond
  ArchiveBuilds removed }
function ArchiveBuild(const Module, MapName, Header: string; Checksum, ImageSize: Cardinal): Boolean;
{ Module's build of Checksum and ImageSize in the archive: its map and headers' files }
function ArchivedBuild(const Module: string; Checksum, ImageSize: Cardinal; out MapName, HeaderName: string): Boolean;
{ the checksum and image size of a program's headers (its first bytes); False: no PE header }
function HeaderIdentity(const Header: string; out Checksum, ImageSize: Cardinal): Boolean;

type
  { the frames a report left without a routine or a line named from the maps of their modules' builds: the archive's,
    else the map beside a module that is still that build }
  TCrashResolver = class
  private
    FMaps: TStringList;      // a build's key -> TTD32Info (nil: no map)
    function MapOf(const M: TCrashModuleInfo): TTD32Info;
    { Frames without a routine or a line named; their first is a return address when FirstAfterCall - the others
      always are: the call before it is looked up }
    procedure ResolveFrames(R: TCrashReport; var Frames: TCrashFrames; FirstAfterCall: Boolean);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Resolve(R: TCrashReport);
  end;

implementation

uses
  SdFileNames, SdEncoding;

{ ---------------------------------------------------------------- frames }

function IsHex8(const S: string; P: Integer): Boolean;
var
  I: Integer;
begin
  Result := (P >= 1) and (P + 7 <= Length(S));
  if Result then
    for I := P to P + 7 do
      if not (S[I] in ['0'..'9', 'A'..'F', 'a'..'f']) then
      begin
        Result := False;
        Exit;
      end;
end;

function WithoutAddresses(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  I := 1;
  while I <= Length(Result) - 7 do
    if IsHex8(Result, I) and ((I = 1) or not (Result[I - 1] in ['0'..'9', 'A'..'Z', 'a'..'z'])) then
    begin
      Result := Copy(Result, 1, I - 1) + '########' + Copy(Result, I + 8, MaxInt);
      Inc(I, 8);
    end
    else
      Inc(I);
end;

procedure SplitSymbol(const Sym: string; var F: TCrashFrame);
var
  P, C, N: Integer;
  Inside: string;
begin
  F.Symbol := Sym;
  F.SrcFile := '';
  F.Line := 0;
  if (Sym = '') or (Sym[Length(Sym)] <> ')') then Exit;
  P := LastDelimiter('(', Sym);
  if P = 0 then Exit;
  Inside := Copy(Sym, P + 1, Length(Sym) - P - 1);
  C := Pos(', line ', Inside);
  if C > 0 then
  begin
    N := StrToIntDef(Copy(Inside, C + 7, MaxInt), 0);
    Inside := Copy(Inside, 1, C - 1);
  end
  else
  begin
    C := LastDelimiter(':', Inside);
    if C = 0 then Exit;
    N := StrToIntDef(Copy(Inside, C + 1, MaxInt), 0);
    Inside := Copy(Inside, 1, C - 1);
  end;
  if N <= 0 then Exit;
  F.SrcFile := Inside;
  F.Line := N;
  F.Symbol := TrimRight(Copy(Sym, 1, P - 1));
end;

function ParseFrame(const S: string; out F: TCrashFrame): Boolean;
var
  T: string;
  I: Integer;
begin
  Result := False;
  FillChar(F, SizeOf(F), 0);
  if (Length(S) < 12) or (S[1] <> ' ') or (S[2] <> ' ') or (S[3] = ' ') then Exit;
  T := Copy(S, 3, MaxInt);
  for I := 2 to Length(T) - 7 do
    if (T[I - 1] = ' ') and IsHex8(T, I) and ((I + 8 > Length(T)) or (T[I + 8] = ' ')) then
    begin
      F.Module := Trim(Copy(T, 1, I - 1));
      F.Offset := Cardinal(StrToInt64('$' + Copy(T, I, 8)));
      SplitSymbol(Trim(Copy(T, I + 8, MaxInt)), F);
      Result := F.Module <> '';
      Exit;
    end;
end;

function StackKey(const ExClass, Msg: string; const Frames: TCrashFrames; const Tagged, Tag: string): string;
var
  I: Integer;
begin
  Result := ExClass + #1 + WithoutAddresses(Msg);
  for I := 0 to Length(Frames) - 1 do
  begin
    if I >= StackKeyFrames then Break;
    Result := Result + #1 + LowerCase(Frames[I].Module) + ':' + IntToHex(Frames[I].Offset, 8);
    if SameText(Frames[I].Module, Tagged) then Result := Result + '@' + Tag;
  end;
end;

procedure MapAddress(Info: TTD32Info; RVA: Cardinal; out Name, SrcFile: string; out Line: Integer);
var
  I: Integer;
  L: TTDLine;
begin
  Name := '';
  SrcFile := '';
  Line := 0;
  I := Info.ProcByAddr(RVA);
  if I >= 0 then Name := Info.ProcShortName(I);
  if Info.AddrToLine(RVA, L) and (L.Src >= 0) and (L.Src < Info.SrcCount) then
  begin
    SrcFile := Info.SrcName[L.Src];
    Line := L.Line;
  end;
end;

function FrameCaption(const F: TCrashFrame): string;
begin
  if F.Symbol <> '' then Result := F.Symbol
  else Result := Format('%s + $%x', [F.Module, F.Offset]);
end;

function FrameWhere(const F: TCrashFrame): string;
begin
  if F.Line > 0 then Result := Format('%s, line %d', [ExtractFileName(F.SrcFile), F.Line]) else Result := '';
end;

{ ---------------------------------------------------------------- reports }

constructor TCrashReport.Create;
begin
  inherited Create;
  Before := TList.Create;
  Threads := TList.Create;
end;

destructor TCrashReport.Destroy;
var
  I: Integer;
begin
  for I := 0 to Before.Count - 1 do TObject(Before[I]).Free;
  for I := 0 to Threads.Count - 1 do TObject(Threads[I]).Free;
  Before.Free;
  Threads.Free;
  inherited Destroy;
end;

function TCrashReport.ProgramName: string;
begin
  Result := ExtractFileName(ProgramPath);
end;

function TCrashReport.ModuleIndex(const Name: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Length(Modules) - 1 do
    if SameText(Modules[I].Name, Name) then
    begin
      Result := I;
      Exit;
    end;
end;

function TCrashReport.SourceFrame: Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Length(Stack) - 1 do
    if Stack[I].Line > 0 then
    begin
      Result := I;
      Exit;
    end;
end;

function TCrashReport.Key: string;
begin
  Result := StackKey(ExClass, Msg, Stack, ProgramName, IntToHex(Checksum, 8) + IntToHex(ImageSize, 8));
end;

{ F added to Frames }
procedure AddFrame(var Frames: TCrashFrames; const F: TCrashFrame);
begin
  SetLength(Frames, Length(Frames) + 1);
  Frames[High(Frames)] := F;
end;

{ "yyyy-mm-dd hh:nn:ss" (0: not a time) }
function ReportTime(const S: string): TDateTime;
var
  D, T: TDateTime;
begin
  Result := 0;
  if (Length(S) >= 19) and TryEncodeDate(StrToIntDef(Copy(S, 1, 4), 0), StrToIntDef(Copy(S, 6, 2), 0),
    StrToIntDef(Copy(S, 9, 2), 0), D) and TryEncodeTime(StrToIntDef(Copy(S, 12, 2), 99),
    StrToIntDef(Copy(S, 15, 2), 99), StrToIntDef(Copy(S, 18, 2), 99), 0, T) then
    Result := D + T;
end;

{ a module's line: "<base> <size> <name> <version> checksum <checksum>  <path>" }
function ParseModule(const S: string; out M: TCrashModuleInfo): Boolean;
var
  T, Mid: string;
  P: Integer;
begin
  Result := False;
  T := Trim(S);
  if not IsHex8(T, 1) or not IsHex8(T, 10) then Exit;
  M.Base := Cardinal(StrToInt64('$' + Copy(T, 1, 8)));
  M.Size := Cardinal(StrToInt64('$' + Copy(T, 10, 8)));
  P := Pos(' checksum ', T);
  if P = 0 then Exit;
  Mid := Trim(Copy(T, 19, P - 19));
  M.Name := Mid;
  M.Version := '';
  if Pos(' ', Mid) > 0 then
  begin
    M.Name := Copy(Mid, 1, Pos(' ', Mid) - 1);
    M.Version := Trim(Copy(Mid, Pos(' ', Mid) + 1, MaxInt));
  end;
  T := Copy(T, P + 10, MaxInt);
  if not IsHex8(T, 1) then Exit;
  M.Checksum := Cardinal(StrToInt64('$' + Copy(T, 1, 8)));
  M.Path := Trim(Copy(T, 9, MaxInt));
  Result := True;
end;

{ a report's field "Name:      value": its value ('' another line) }
function FieldValue(const S, Name: string): string;
begin
  if (Copy(S, 1, Length(Name) + 1) = Name + ':') then Result := Trim(Copy(S, Length(Name) + 2, MaxInt))
  else Result := '';
end;

{ an exception of a class Delphi gives a processor's exception (SysUtils' mapping): its address is the faulting
  instruction - a report without its Raised line says nothing else }
function ProcessorClass(const ExClass: string): Boolean;
const
  Classes: array[0..15] of string = ('EAccessViolation', 'EPrivilege', 'EStackOverflow', 'EControlC', 'EExternal',
    'EExternalException', 'EIntError', 'EDivByZero', 'ERangeError', 'EIntOverflow', 'EMathError', 'EInvalidOp',
    'EZeroDivide', 'EOverflow', 'EUnderflow', 'EInvalidPointer');
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(Classes) do
    if SameText(ExClass, Classes[I]) then Exit;
  Result := False;
end;

{ the class of an exception before the reported one, from its title "<time>  thread <id>  <class>: <message>" }
function TitleClass(const Title: string): string;
var
  P: Integer;
begin
  Result := Title;
  P := Pos('  thread ', Result);
  if P > 0 then
  begin
    Delete(Result, 1, P + 8);
    P := Pos('  ', Result);
    if P > 0 then Delete(Result, 1, P + 1);
  end;
  P := Pos(':', Result);
  if P > 0 then Result := Copy(Result, 1, P - 1);
  Result := Trim(Result);
end;

type
  TReportPart = (rpHead, rpStack, rpBefore, rpThreads, rpModules, rpSystem);

{ R's lines (Lines[First .. Last]) read into its fields }
procedure ParseReport(R: TCrashReport; Lines: TStrings; First, Last: Integer);
var
  I, P: Integer;
  S, V: string;
  Part: TReportPart;
  F: TCrashFrame;
  M: TCrashModuleInfo;
  Cur: TCrashStack;
  Raised: Boolean;
begin
  Part := rpHead;
  Cur := nil;
  R.Text := '';
  Raised := False;
  for I := First to Last do
  begin
    S := Lines[I];
    R.Text := R.Text + S + #13#10;
    if S = 'Stack:' then Part := rpStack
    else if S = 'Exceptions before it:' then Part := rpBefore
    else if S = 'Threads:' then Part := rpThreads
    else if S = 'Modules:' then Part := rpModules
    else if S = 'System:' then Part := rpSystem
    else if Trim(S) = '' then
    else
      case Part of
        rpHead:
          begin
            V := FieldValue(S, 'Time');
            if V <> '' then
            begin
              R.TimeText := V;
              R.Time := ReportTime(V);
            end;
            V := FieldValue(S, 'Program');
            if V <> '' then R.ProgramPath := V;
            V := FieldValue(S, 'Version');
            if V <> '' then R.Version := V;
            V := FieldValue(S, 'Build');
            P := Pos('checksum ', V);
            if (P > 0) and IsHex8(V, P + 9) then R.Checksum := Cardinal(StrToInt64('$' + Copy(V, P + 9, 8)));
            P := Pos('size ', V);
            if (P > 0) and IsHex8(V, P + 5) then R.ImageSize := Cardinal(StrToInt64('$' + Copy(V, P + 5, 8)));
            V := FieldValue(S, 'Exception');
            if V <> '' then
            begin
              P := Pos(': ', V);
              if (P > 1) and (Pos(' ', Copy(V, 1, P - 1)) = 0) then
              begin
                R.ExClass := Copy(V, 1, P - 1);
                R.Msg := Copy(V, P + 2, MaxInt);
              end
              else
                R.ExClass := V;
            end;
            V := FieldValue(S, 'Address');
            if (V <> '') and ParseFrame('  ' + V, F) then R.Address := F;
            V := FieldValue(S, 'Thread');
            if V <> '' then R.Thread := V;
            V := FieldValue(S, 'Outcome');
            if V <> '' then R.Outcome := V;
            V := FieldValue(S, 'Raised');
            if V <> '' then
            begin
              Raised := True;
              R.AfterCall := V = 'by the code';
            end;
          end;
        rpStack:
          if ParseFrame('  ' + TrimLeft(S), F) then AddFrame(R.Stack, F);
        rpBefore, rpThreads:
          if (Copy(S, 1, 4) = '    ') and (Cur <> nil) then
          begin
            if ParseFrame('  ' + TrimLeft(S), F) then AddFrame(Cur.Frames, F);
          end
          else
          begin
            Cur := TCrashStack.Create;
            Cur.Title := Trim(S);
            if Part = rpBefore then R.Before.Add(Cur) else R.Threads.Add(Cur);
          end;
        rpModules:
          if ParseModule(S, M) then
          begin
            SetLength(R.Modules, Length(R.Modules) + 1);
            R.Modules[High(R.Modules)] := M;
          end;
        rpSystem:
          R.System := R.System + Trim(S) + #13#10;
      end;
  end;
  { a report of a build before its Raised line: a class of the processor's exceptions faulted there }
  if not Raised then R.AfterCall := not ProcessorClass(R.ExClass);
end;

procedure ReadCrashReports(const FileName: string; List: TList);
var
  Lines: TStringList;
  I, First: Integer;
  R: TCrashReport;

  procedure Take(Last: Integer);
  begin
    while (Last > First) and (Trim(Lines[Last]) = '') do Dec(Last);
    R := TCrashReport.Create;
    R.FileName := FileName;
    ParseReport(R, Lines, First, Last);
    List.Add(R);
  end;

begin
  if not FileExistsU(FileName) then Exit;
  Lines := TStringList.Create;
  try
    Lines.Text := SystemFileToIde(ReadFileU(FileName));
    First := -1;
    for I := 0 to Lines.Count - 1 do
      if Lines[I] = CrashReportHeader then
      begin
        if First >= 0 then Take(I - 1);
        First := I;
      end;
    if First >= 0 then Take(Lines.Count - 1);
  finally
    Lines.Free;
  end;
end;

procedure CrashReportFiles(const ExeName: string; Files: TStrings);
var
  Name, F: string;
begin
  if ExeName = '' then Exit;
  Name := ChangeFileExt(ExtractFileName(ExeName), '');
  F := ChangeFileExt(ExeName, '.crash.txt');
  if FileExistsU(F) then Files.Add(F);
  F := LocalAppDataDir;
  if F <> '' then
  begin
    F := IncludeTrailingPathDelimiter(F) + Name + '\' + Name + '.crash.txt';
    if FileExistsU(F) then Files.Add(F);
  end;
end;

function DeleteCrashReport(R: TCrashReport): Boolean;
var
  All: TList;
  I: Integer;
  Rest: string;
begin
  All := TList.Create;
  try
    ReadCrashReports(R.FileName, All);
    Rest := '';
    for I := 0 to All.Count - 1 do
      if TCrashReport(All[I]).Text <> R.Text then Rest := Rest + TCrashReport(All[I]).Text + #13#10;
    try
      if Rest = '' then Result := DeleteFileU(R.FileName)
      else
      begin
        { as the program writes it: UTF-8 with a byte order mark }
        WriteFileU(R.FileName, #$EF#$BB#$BF + Rest);
        Result := True;
      end;
    except
      Result := False;
    end;
  finally
    for I := 0 to All.Count - 1 do TObject(All[I]).Free;
    All.Free;
  end;
end;

{ ---------------------------------------------------------------- the build archive }

function BuildArchiveDir: string;
begin
  Result := LocalDataDir('Builds');
end;

function HeaderIdentity(const Header: string; out Checksum, ImageSize: Cardinal): Boolean;
var
  PE: Integer;
begin
  Result := False;
  Checksum := 0;
  ImageSize := 0;
  if (Length(Header) < $40) or (Copy(Header, 1, 2) <> 'MZ') then Exit;
  PE := PInteger(@Header[$3C + 1])^;
  if (PE <= 0) or (PE + 92 > Length(Header)) or (Copy(Header, PE + 1, 4) <> 'PE'#0#0) then Exit;
  ImageSize := PCardinal(@Header[PE + 80 + 1])^;
  Checksum := PCardinal(@Header[PE + 88 + 1])^;
  Result := True;
end;

{ a build's folder in the archive: <module>\<checksum>-<image size>\ }
function BuildDir(const Module: string; Checksum, ImageSize: Cardinal): string;
begin
  Result := BuildArchiveDir + LowerCase(Module) + '\' + IntToHex(Checksum, 8) + '-' + IntToHex(ImageSize, 8) + '\';
end;

{ the oldest of Module's builds in the archive removed until Keep are left }
procedure PruneBuilds(const Module: string; Keep: Integer);
var
  Dirs: TStringList;
  SR: TSearchRec;
  Root: string;
  I, Oldest: Integer;
begin
  Root := BuildArchiveDir + LowerCase(Module) + '\';
  Dirs := TStringList.Create;
  try
    if FindFirst(Root + '*', faDirectory, SR) = 0 then
    try
      repeat
        if (SR.Attr and faDirectory <> 0) and (SR.Name <> '.') and (SR.Name <> '..') then
          Dirs.AddObject(SR.Name, TObject(SR.Time));
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
    while Dirs.Count > Keep do
    begin
      Oldest := 0;
      for I := 1 to Dirs.Count - 1 do
        if Integer(Dirs.Objects[I]) < Integer(Dirs.Objects[Oldest]) then Oldest := I;
      RemoveTree(Root + Dirs[Oldest]);
      Dirs.Delete(Oldest);
    end;
  finally
    Dirs.Free;
  end;
end;

function ArchiveBuild(const Module, MapName, Header: string; Checksum, ImageSize: Cardinal): Boolean;
var
  Dir: string;
begin
  Result := False;
  if (Module = '') or not FileExistsU(MapName) then Exit;
  try
    Dir := BuildDir(Module, Checksum, ImageSize);
    if not ForceDirectoriesU(Dir) then Exit;
    WriteFileU(Dir + ChangeFileExt(Module, '.map'), ReadFileU(MapName));
    WriteFileU(Dir + 'header.bin', Header);
    PruneBuilds(Module, ArchiveBuilds);
    Result := True;
  except
    Result := False;
  end;
end;

function ArchivedBuild(const Module: string; Checksum, ImageSize: Cardinal; out MapName, HeaderName: string): Boolean;
var
  Dir: string;
begin
  Dir := BuildDir(Module, Checksum, ImageSize);
  MapName := Dir + ChangeFileExt(Module, '.map');
  HeaderName := Dir + 'header.bin';
  Result := FileExistsU(MapName) and FileExistsU(HeaderName);
end;

{ ---------------------------------------------------------------- the resolver }

constructor TCrashResolver.Create;
begin
  inherited Create;
  FMaps := TStringList.Create;
  FMaps.Sorted := True;
end;

destructor TCrashResolver.Destroy;
var
  I: Integer;
begin
  for I := 0 to FMaps.Count - 1 do FMaps.Objects[I].Free;
  FMaps.Free;
  inherited Destroy;
end;

{ M's build's map, read once: the archive's, else the map beside the module's file while that file is still the
  build of the report (its checksum and size) }
function TCrashResolver.MapOf(const M: TCrashModuleInfo): TTD32Info;
var
  Key, MapName, HeaderName: string;
  I: Integer;
  C, S: Cardinal;
begin
  Key := LowerCase(M.Name) + ':' + IntToHex(M.Checksum, 8) + IntToHex(M.Size, 8);
  if FMaps.Find(Key, I) then
  begin
    Result := TTD32Info(FMaps.Objects[I]);
    Exit;
  end;
  Result := nil;
  if not ArchivedBuild(M.Name, M.Checksum, M.Size, MapName, HeaderName) then
  begin
    MapName := ChangeFileExt(M.Path, '.map');
    HeaderName := M.Path;
    if not (FileExistsU(MapName) and FileExistsU(HeaderName) and HeaderIdentity(ReadFileStart(HeaderName, 4096), C, S)
      and (C = M.Checksum) and (S = M.Size)) then
      HeaderName := '';
  end;
  if HeaderName <> '' then
  begin
    Result := TTD32Info.Create;
    if not Result.LoadFromMap(MapName, HeaderName) then FreeAndNil(Result);
  end;
  FMaps.AddObject(Key, Result);
end;

procedure TCrashResolver.ResolveFrames(R: TCrashReport; var Frames: TCrashFrames; FirstAfterCall: Boolean);
var
  I, K, Line: Integer;
  Info: TTD32Info;
  Name, SrcFile: string;
  RVA: Cardinal;
begin
  for I := 0 to Length(Frames) - 1 do
  begin
    if (Frames[I].Line > 0) and (Frames[I].Symbol <> '') then Continue;
    K := R.ModuleIndex(Frames[I].Module);
    if K < 0 then Continue;
    Info := MapOf(R.Modules[K]);
    if Info = nil then Continue;
    RVA := Frames[I].Offset;
    if ((I > 0) or FirstAfterCall) and (RVA > 0) then Dec(RVA);
    MapAddress(Info, RVA, Name, SrcFile, Line);
    if (Name <> '') and ((Frames[I].Symbol = '') or (Pos(' + $', Frames[I].Symbol) > 0)) then
    begin
      Frames[I].Symbol := Name;
      Frames[I].FromMap := True;
    end;
    if (Frames[I].Line = 0) and (Line > 0) then
    begin
      Frames[I].SrcFile := SrcFile;
      Frames[I].Line := Line;
      Frames[I].FromMap := True;
    end;
  end;
end;

procedure TCrashResolver.Resolve(R: TCrashReport);
var
  I: Integer;
  One: TCrashFrames;
begin
  SetLength(One, 1);
  One[0] := R.Address;
  ResolveFrames(R, One, R.AfterCall);
  R.Address := One[0];
  ResolveFrames(R, R.Stack, R.AfterCall);
  for I := 0 to R.Before.Count - 1 do
    ResolveFrames(R, TCrashStack(R.Before[I]).Frames, not ProcessorClass(TitleClass(TCrashStack(R.Before[I]).Title)));
  { another thread's first frame is where it stood }
  for I := 0 to R.Threads.Count - 1 do ResolveFrames(R, TCrashStack(R.Threads[I]).Frames, False);
end;

end.
