{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdUnitIndex;

{ D6 Studio - the index of the units on the paths for code completion: every Pascal unit code insight
  finds from a file (the project's, the search and library paths', Delphi's own sources:
  TCodeInsight.PathUnits) with the types, routines and constants of its interface as completion items
  (TCodeInsight.UnitItems). Read in steps (Step: as much as a budget of time allows), each unit again
  only when its stamp changed (an open page's text, the file's age: TLensStampFunc, as Code Lens's);
  a pass (Sweep) walks every unit once - again only when the files code insight finds may have changed
  (TCodeInsight.PathKey: the paths, the defines, a save, a folder's listing) or RefreshMs after the last
  one ended; else a file of another folder adds the units of its folder not indexed yet, and the open
  files' units are looked at again. Other defines (TCodeInsight.DefinesText) empty the index first: its
  items were parsed with the old ones. Lookup gives the items of the units a text does not use whose names
  begin with a prefix, each with its unit (TCIItem.UseUnit) - what completion offers to add to the uses
  clause -, each unit's items searched in their order by name. }

interface

uses
  SdCompat,
  Classes, SdCodeInsight, SdCodeLens;

type
  TUnitIndex = class
  private
    FCI: TCodeInsight;
    FEntries: TStringList;       // the units' files normalized, sorted; Objects: TUnitIndexEntry
    FFiles: TStringList;         // the pass's units, 'Name=File' (nil: no pass running)
    FNext: Integer;              // ... the next one to look at
    FFull: Boolean;              // ... a pass over every unit (Sweep's), not only units queued
    FFromFile: string;           // the file the last full pass was begun from ...
    FFromDir: string;            // ... its folder normalized
    FPassKey: string;            // ... code insight's PathKey then ('': no pass yet)
    FDoneTick: Cardinal;         // when the last full pass ended
    FDefines: string;            // the defines the items were parsed with
    FOpen: TStringList;          // the open files Refresh looked at last (at a full pass's start: those open then)
    FSeek: TObject;              // Lookup's binary search: the entry ...
    FSeekPrefix: string;         // ... and the prefix
    procedure Queue(const UnitName, FileName: string);
    procedure Refresh(const Skip: string);
    function CompareSeek(Index: Integer): Integer;
  public
    OnStamp: TLensStampFunc;
    { the files of the open pages (their units are looked at again at every Sweep that begins no pass) }
    OnOpenFiles: TLensFilesProc;
    constructor Create(CI: TCodeInsight);
    destructor Destroy; override;
    { everything forgotten }
    procedure Clear;
    { a new pass over the units on the paths seen from FromFile when they may have changed since the last one began
      (TCodeInsight.PathKey) or RefreshMs after it ended; else the units of FromFile's folder not indexed yet (a
      file of another folder) and the open files' units whose stamp changed (but FromFile's) join the pass }
    procedure Sweep(const FromFile: string);
    { the pass, as far as Budget ms allow (one unit at least); True: no pass is running any more }
    function Step(Budget: Cardinal): Boolean;
    function Busy: Boolean;
    { into List, the items of the units indexed whose names begin with Prefix (any case), but those of the units
      in Used (sorted: the text's own and those it uses), FromFile's own and those of code insight's ClxDir (but when
      Used has one of them), each with UseUnit its unit }
    procedure Lookup(const Prefix: string; Used: TStrings; List: TCIItemList; const FromFile: string = '');
    { the state as text (the test mode's state dump): 'units=N names=N pass=next/count from=file' }
    function DebugText: string;
  end;

implementation

uses
  Windows, SysUtils, SdHash;

const
  RefreshMs = 60000;             // a full pass begun again this long after the last one ended, whatever else

type
  TUnitIndexEntry = class
  private
    FOrder: array of Integer;    // Items' indexes by their names (CompareFolded)
    function Compare(I, J: Integer): Integer;
    procedure Swap(I, J: Integer);
  public
    Stamp: string;
    UnitName: string;
    Items: TCIItemList;
    Queued: Boolean;             // waiting in the pass to be read again (Refresh)
    destructor Destroy; override;
    procedure SortItems;
  end;

{ the first MaxLen characters of A and B (fewer when one is shorter) by their codes, ASCII letters in upper case:
  < 0 A before B, 0 the same, > 0 after. With MaxLen = Length(B), whether A begins with B and where it lies
  against that prefix }
function CompareFolded(const A, B: string; MaxLen: Integer): Integer;
var
  I, N, LA, LB: Integer;
  CA, CB: Char;
begin
  LA := Length(A);
  if LA > MaxLen then LA := MaxLen;
  LB := Length(B);
  if LB > MaxLen then LB := MaxLen;
  N := LA;
  if LB < N then N := LB;
  for I := 1 to N do
  begin
    CA := A[I];
    CB := B[I];
    if CA in ['a'..'z'] then Dec(CA, 32);
    if CB in ['a'..'z'] then Dec(CB, 32);
    Result := Ord(CA) - Ord(CB);
    if Result <> 0 then Exit;
  end;
  Result := LA - LB;
end;

destructor TUnitIndexEntry.Destroy;
begin
  Items.Free;
  inherited Destroy;
end;

function TUnitIndexEntry.Compare(I, J: Integer): Integer;
begin
  Result := CompareFolded(Items[FOrder[I]]^.Name, Items[FOrder[J]]^.Name, MaxInt);
end;

procedure TUnitIndexEntry.Swap(I, J: Integer);
var
  T: Integer;
begin
  T := FOrder[I];
  FOrder[I] := FOrder[J];
  FOrder[J] := T;
end;

procedure TUnitIndexEntry.SortItems;
var
  I: Integer;
begin
  SetLength(FOrder, Items.Count);
  for I := 0 to Items.Count - 1 do FOrder[I] := I;
  QuickSort(0, Items.Count - 1, Compare, Swap);
end;

constructor TUnitIndex.Create(CI: TCodeInsight);
begin
  inherited Create;
  FCI := CI;
  FEntries := TStringList.Create;
  FEntries.Sorted := True;
  FOpen := TStringList.Create;
end;

destructor TUnitIndex.Destroy;
begin
  Clear;
  FEntries.Free;
  FOpen.Free;
  inherited Destroy;
end;

procedure TUnitIndex.Clear;
var
  I: Integer;
begin
  for I := 0 to FEntries.Count - 1 do FEntries.Objects[I].Free;
  FEntries.Clear;
  FreeAndNil(FFiles);
  FFull := False;
  FFromFile := '';
  FFromDir := '';
  FPassKey := '';
  FOpen.Clear;
end;

procedure TUnitIndex.Sweep(const FromFile: string);
var
  Dir: string;
  L: TStringList;
  I, K: Integer;
begin
  if FCI.DefinesText <> FDefines then
  begin
    Clear;
    FDefines := FCI.DefinesText;
  end;
  Dir := NormName(ExtractFilePath(FromFile));
  if (FPassKey <> '') and (FCI.PathKey = FPassKey) and (FFull or (GetTickCount - FDoneTick < RefreshMs)) then
  begin
    { a file of another folder: the units seen from it that are not indexed yet join the pass - those of the
      paths and the project are already }
    if Dir <> FFromDir then
    begin
      L := TStringList.Create;
      try
        FCI.PathUnits(FromFile, L, True);
        for I := 0 to L.Count - 1 do
          if not FEntries.Find(NormName(ValueFromIndex(L, I)), K) then Queue(L.Names[I], ValueFromIndex(L, I));
      finally
        L.Free;
      end;
      FFromFile := FromFile;
      FFromDir := Dir;
    end;
    Refresh(NormName(FromFile));
    Exit;
  end;
  FreeAndNil(FFiles);
  for I := 0 to FEntries.Count - 1 do TUnitIndexEntry(FEntries.Objects[I]).Queued := False;
  FFromFile := FromFile;
  FFromDir := Dir;
  FNext := 0;
  FFull := True;
  { the key before the units are found: a folder that changes meanwhile begins another pass }
  FPassKey := FCI.PathKey;
  FFiles := TStringList.Create;
  { the file's own unit too: a pass serves every file of its folder, and Lookup leaves out the text's own }
  FCI.PathUnits(FromFile, FFiles, True);
  { the pages open now: one closed later is looked at again (its text gone back to the file's) }
  FOpen.Clear;
  if Assigned(OnOpenFiles) then OnOpenFiles(FOpen);
end;

{ a unit for the pass to read again (one running goes on to it, else one of it alone begins) }
procedure TUnitIndex.Queue(const UnitName, FileName: string);
begin
  if FFiles = nil then
  begin
    FFiles := TStringList.Create;
    FNext := 0;
    FFull := False;
  end;
  FFiles.Add(UnitName + '=' + FileName);
end;

{ the units of the open files - and of those open at the last look, closed since - whose stamp changed: read
  again by the pass, each once while it waits there; not the unit of Skip (normalized), the file completed in,
  which Lookup leaves out (its turn comes when another file is) }
procedure TUnitIndex.Refresh(const Skip: string);
var
  Files: TStringList;
  I, K: Integer;
  E: TUnitIndexEntry;
  N: string;
begin
  if not Assigned(OnOpenFiles) or not Assigned(OnStamp) then Exit;
  Files := TStringList.Create;
  try
    OnOpenFiles(Files);
    for I := 0 to FOpen.Count - 1 do
      if Files.IndexOf(FOpen[I]) < 0 then Files.Add(FOpen[I]);
    FOpen.Clear;
    OnOpenFiles(FOpen);
    for I := 0 to Files.Count - 1 do
    begin
      N := NormName(Files[I]);
      if (N <> Skip) and FEntries.Find(N, K) then
      begin
        E := TUnitIndexEntry(FEntries.Objects[K]);
        if not E.Queued and (E.Stamp <> OnStamp(Files[I])) then
        begin
          Queue(E.UnitName, Files[I]);
          E.Queued := True;
        end;
      end;
    end;
  finally
    Files.Free;
  end;
end;

function TUnitIndex.Busy: Boolean;
begin
  Result := FFiles <> nil;
end;

function TUnitIndex.Step(Budget: Cardinal): Boolean;
var
  T0: Cardinal;
  F, Key, Stamp: string;
  I: Integer;
  E: TUnitIndexEntry;
  First: Boolean;
begin
  T0 := GetTickCount;
  First := True;
  while (FFiles <> nil) and (FNext < FFiles.Count) and (First or (GetTickCount - T0 < Budget)) do
  begin
    F := ValueFromIndex(FFiles, FNext);
    Inc(FNext);
    First := False;
    Key := NormName(F);
    if Assigned(OnStamp) then Stamp := OnStamp(F) else Stamp := '';
    if FEntries.Find(Key, I) then
    begin
      E := TUnitIndexEntry(FEntries.Objects[I]);
      E.Queued := False;
      if E.Stamp = Stamp then Continue;
      E.Items.Clear;
    end
    else
    begin
      E := TUnitIndexEntry.Create;
      E.Items := TCIItemList.Create;
      FEntries.AddObject(Key, E);
    end;
    E.Stamp := Stamp;
    E.UnitName := FFiles.Names[FNext - 1];
    if not FCI.UnitItems(F, E.Items) then E.Items.Clear;
    E.SortItems;
  end;
  if (FFiles <> nil) and (FNext >= FFiles.Count) then
  begin
    FreeAndNil(FFiles);
    if FFull then FDoneTick := GetTickCount;
    FFull := False;
  end;
  Result := FFiles = nil;
end;

function TUnitIndex.CompareSeek(Index: Integer): Integer;
var
  E: TUnitIndexEntry;
begin
  E := TUnitIndexEntry(FSeek);
  Result := CompareFolded(E.Items[E.FOrder[Index]]^.Name, FSeekPrefix, Length(FSeekPrefix));
  if Result = 0 then Result := 1;      // a match lies after the place sought: BinaryLast gives the one before the first
end;

procedure TUnitIndex.Lookup(const Prefix: string; Used: TStrings; List: TCIItemList; const FromFile: string);
var
  I, J, K, N, T: Integer;
  E: TUnitIndexEntry;
  It: PCIItem;
  Own, Clx: string;
  Hits: array of Integer;

  { entry I is a unit of the CLX folder left out }
  function InClx(I: Integer): Boolean;
  begin
    Result := (Clx <> '') and (ExtractFilePath(FEntries[I]) = Clx);
  end;

begin
  N := Length(Prefix);
  if N = 0 then Exit;
  FSeekPrefix := Prefix;
  if FromFile <> '' then Own := NormName(FromFile) else Own := '';
  { the CLX units (TCodeInsight.ClxDir) left out, but to a text that uses one of them }
  if FCI.ClxDir <> '' then Clx := NormName(IncludeTrailingPathDelimiter(FCI.ClxDir)) else Clx := '';
  for I := 0 to FEntries.Count - 1 do
    if InClx(I) and (Used.IndexOf(TUnitIndexEntry(FEntries.Objects[I]).UnitName) >= 0) then
    begin
      Clx := '';
      Break;
    end;
  for I := 0 to FEntries.Count - 1 do
  begin
    E := TUnitIndexEntry(FEntries.Objects[I]);
    if (E.Items.Count = 0) or (Used.IndexOf(E.UnitName) >= 0) or (FEntries[I] = Own) or InClx(I) then Continue;
    { the items whose names begin with the prefix lie together in the order by name; given in their own order }
    FSeek := E;
    J := BinaryLast(E.Items.Count, CompareSeek) + 1;
    K := 0;
    while (J < E.Items.Count) and (CompareFolded(E.Items[E.FOrder[J]]^.Name, Prefix, N) = 0) do
    begin
      if K = Length(Hits) then SetLength(Hits, K * 2 + 16);
      { insertion in place: the few hits of a unit in their order }
      T := K;
      while (T > 0) and (Hits[T - 1] > E.FOrder[J]) do
      begin
        Hits[T] := Hits[T - 1];
        Dec(T);
      end;
      Hits[T] := E.FOrder[J];
      Inc(K);
      Inc(J);
    end;
    for J := 0 to K - 1 do
    begin
      It := List.Add;
      It^ := E.Items[Hits[J]]^;
      It^.UseUnit := E.UnitName;
    end;
  end;
  FSeek := nil;
end;

function TUnitIndex.DebugText: string;
var
  I, N: Integer;
begin
  N := 0;
  for I := 0 to FEntries.Count - 1 do Inc(N, TUnitIndexEntry(FEntries.Objects[I]).Items.Count);
  Result := Format('units=%d names=%d', [FEntries.Count, N]);
  if FFiles <> nil then Result := Result + Format(' pass=%d/%d', [FNext, FFiles.Count]);
  Result := Result + ' from=' + ExtractFileName(FFromFile);
end;

end.