{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit SdHash;

{ D6 Studio - strings as numbers: a string's hash (TextHash) and a table that gives equal strings equal
  numbers, in the order they first came (TInterner). The comparison of texts numbers its lines and words
  with it, the history names a file's folder by the hash of its name, the units' graph tells a changed
  text by it, the profiler numbers its routines, places, stacks and addresses. A map of texts to objects on it
  without regard to ASCII case (TTextMap): a project's units by file and by name, the files gathered once each.
  File names expanded once each (TExpandedNames): the files of code insight's keys. The hash's steps (HashMix,
  HashBytes) for a hash made of several parts. A set of pointers (TPointerSet): the form designer's selection.

  Also the sort of a table by its own order and exchange (QuickSort), which every sort of the debugger and the
  code insight goes through, the binary search of a sorted table by its own comparison with the key sought
  (BinaryLast), numbers and texts as the fields of a CSV file (DotNumber, CsvField: the
  metrics' and the Diagnostic Tools' exports), a count with its noun (CountText), a published property of an object
  by its name (PropObject, PropString: the Object Inspector's, the Data Explorer's), and a list of one item
  (OneString, OnePointer) for a routine of one item that the routine of several serves: they depend on none of D6
  Studio's units either. }

interface

uses
  Classes;

type
  { the order of the items I and J of a table (< 0, 0, > 0) and their exchange: QuickSort }
  TSortCompare = function(I, J: Integer): Integer of object;
  TSortSwap = procedure(I, J: Integer) of object;
  { where item Index of a sorted table lies against the key sought: < 0 before it, 0 it is the key, > 0 after it
    (BinaryLast) }
  TSearchCompare = function(Index: Integer): Integer of object;

  TInterner = class
  private
    FKeys: array of string;
    FCount: Integer;
    FTable: array of Integer;     // a slot holds a key's number + 1; 0 an empty slot
    FMask: Integer;
    procedure Grow;
  public
    constructor Create(Capacity: Integer);
    { S's number: the one it got before, else the next one (Count before the call) }
    function Id(const S: string): Integer;
    { S's number, -1 when it has none }
    function Find(const S: string): Integer;
    { the string of number Index }
    function Key(Index: Integer): string;
    property Count: Integer read FCount;
  end;

  { texts with an object each, found without regard to the case of ASCII letters (as SameText): the names of
    files and units - a project's units, the files a search or a list gathers once each }
  TTextMap = class
  private
    FKeys: TInterner;
    FObjects: array of TObject;
    FCapacity: Integer;
    function GetCount: Integer;
    procedure SetObject(Id: Integer; Obj: TObject);
  public
    constructor Create(Capacity: Integer = 16);
    destructor Destroy; override;
    procedure Clear;
    { S with Obj; False when S was there already - its first object stays }
    function Add(const S: string; Obj: TObject = nil): Boolean;
    { S with Obj, in place of the object S had }
    procedure Put(const S: string; Obj: TObject);
    { S's object; False (Obj nil) when S is not there }
    function Find(const S: string; out Obj: TObject): Boolean;
    function Has(const S: string): Boolean;
    property Count: Integer read GetCount;
  end;

  TPointerSetKeys = array of Pointer;
  TPointerSetCounts = array of Integer;

  { pointers (objects) found by their hash, each with how many times it was added: the form designer's
    selection, asked for every control a step of a drag looks at }
  TPointerSet = class
  private
    FKeys: TPointerSetKeys;       // nil: an empty slot
    FCounts: TPointerSetCounts;
    FCount, FMask: Integer;
    function Slot(P: Pointer): Integer;     // P's slot, else the empty one where it would go
    procedure Grow;
  public
    constructor Create;
    procedure Clear;
    procedure Add(P: Pointer);
    { one of P's additions taken back: it is gone with the last }
    procedure Remove(P: Pointer);
    function Has(P: Pointer): Boolean;
    property Count: Integer read FCount;    // the pointers in it, each once
  end;

  { file names expanded (ExpandFileName), each name as written once: the files of code insight's keys, which
    the names of a text name over and over }
  TExpandedNames = class
  private
    FNames: TInterner;
    FExpanded: array of string;
  public
    constructor Create;
    destructor Destroy; override;
    function Expand(const FileName: string): string;
  end;

const
  HashSeed = 2166136261;          // FNV-1a's value before anything is mixed in

{ a string as a number (FNV-1a) }
function TextHash(const S: string): Cardinal;
{ FNV-1a's step: the number V mixed into the hash H }
function HashMix(H, V: Cardinal): Cardinal;
{ the bytes P[0] .. P[Len - 1] mixed into the hash H one by one (TextHash's steps) }
function HashBytes(H: Cardinal; P: PAnsiChar; Len: Integer): Cardinal;
{ TextHash of Len bytes at P (a byte string of either compiler) }
function BytesHash(P: Pointer; Len: Integer): Cardinal;

{ Sorts the items L..R of a table: Compare tells the order of two, Swap exchanges them (a quicksort:
  items that compare equal keep no particular order). }
procedure QuickSort(L, R: Integer; Compare: TSortCompare; Swap: TSortSwap);
{ the last of the items 0 .. Count - 1 of a table sorted by its key that lies before the key sought or is it (Compare
  <= 0), by a binary search; -1: none. The key itself: Compare of the result 0 }
function BinaryLast(Count: Integer; Compare: TSearchCompare): Integer;

{ a number with a dot for its decimals, whatever the locale }
function DotNumber(V: Double; Decimals: Integer): string;
{ S as a field of a CSV line: in quotes, its quotes doubled, when it holds a comma, a quote or a line break }
function CsvField(const S: string): string;
{ N and the noun, its plural but for one: "1 change", "3 changes" }
function CountText(N: Integer; const Noun: string): string;
{ S's integers, separated by commas, into Values: False (Values unchanged) unless S has exactly as many - a
  floating window's place, a designed form's zoom and scroll positions }
function IntFields(const S: string; var Values: array of Integer): Boolean;
{ Instance's published property Name of an object or a string type (nil / '': no such property, or of another type) }
function PropObject(Instance: TObject; const Name: string): TObject;
function PropString(Instance: TObject; const Name: string): string;

{ a new list that holds S alone / P alone (the caller frees it): the routine of one item calls the routine of
  several with it }
function OneString(const S: string): TStringList;
function OnePointer(P: Pointer): TList;

implementation

uses
  SysUtils, TypInfo;

function DotNumber(V: Double; Decimals: Integer): string;
var
  I: Integer;
begin
  Result := FloatToStrF(V, ffFixed, 15, Decimals);
  for I := 1 to Length(Result) do
    if (Result[I] = ',') or (Result[I] = {$IFDEF UNICODE}FormatSettings.{$ENDIF}DecimalSeparator) then Result[I] := '.';
end;

function OneString(const S: string): TStringList;
begin
  Result := TStringList.Create;
  Result.Add(S);
end;

function OnePointer(P: Pointer): TList;
begin
  Result := TList.Create;
  Result.Add(P);
end;

function PropObject(Instance: TObject; const Name: string): TObject;
begin
  Result := nil;
  if (Instance <> nil) and (GetPropInfo(Instance, Name) <> nil) and (PropType(Instance, Name) = tkClass) then
    Result := GetObjectProp(Instance, Name);
end;

function PropString(Instance: TObject; const Name: string): string;
begin
  Result := '';
  if (Instance <> nil) and (GetPropInfo(Instance, Name) <> nil) and
    (PropType(Instance, Name) in [tkString, tkLString, tkWString]) then
    Result := GetStrProp(Instance, Name);
end;

function CountText(N: Integer; const Noun: string): string;
begin
  Result := IntToStr(N) + ' ' + Noun;
  if N <> 1 then Result := Result + 's';
end;

function CsvField(const S: string): string;
begin
  if (Pos(',', S) > 0) or (Pos('"', S) > 0) or (Pos(#13, S) > 0) or (Pos(#10, S) > 0) then
    Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"'
  else
    Result := S;
end;

function IntFields(const S: string; var Values: array of Integer): Boolean;
var
  I, P, Start: Integer;
  V: array of Integer;
begin
  Result := False;
  SetLength(V, Length(Values));
  Start := 1;
  for I := 0 to High(V) do
  begin
    P := Start;
    while (P <= Length(S)) and (S[P] <> ',') do
      Inc(P);
    { the last field ends with S, the others at a comma }
    if (P > Length(S)) <> (I = High(V)) then
      Exit;
    if not TryStrToInt(Trim(Copy(S, Start, P - Start)), V[I]) then
      Exit;
    Start := P + 1;
  end;
  for I := 0 to High(V) do
    Values[I] := V[I];
  Result := High(V) >= 0;
end;

{ The pivot is an item (P), followed as the exchanges move it: the comparisons and exchanges are
  those of a quicksort that keeps the pivot's value. }
procedure QuickSort(L, R: Integer; Compare: TSortCompare; Swap: TSortSwap);
var
  I, J, P: Integer;
begin
  if L >= R then Exit;
  repeat
    I := L;
    J := R;
    P := (L + R) shr 1;
    repeat
      while Compare(I, P) < 0 do Inc(I);
      while Compare(J, P) > 0 do Dec(J);
      if I <= J then
      begin
        if I <> J then
        begin
          Swap(I, J);
          if P = I then P := J else if P = J then P := I;
        end;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if L < J then QuickSort(L, J, Compare, Swap);
    L := I;
  until I >= R;
end;

function HashMix(H, V: Cardinal): Cardinal;
begin
  Result := (H xor V) * 16777619;
end;

function HashBytes(H: Cardinal; P: PAnsiChar; Len: Integer): Cardinal;
var
  I: Integer;
begin
  Result := H;
  for I := 0 to Len - 1 do
    Result := (Result xor Ord(P[I])) * 16777619;
end;

function TextHash(const S: string): Cardinal;
begin
  Result := BytesHash(PChar(S), Length(S) * SizeOf(Char));
end;

function BytesHash(P: Pointer; Len: Integer): Cardinal;
begin
  Result := HashBytes(HashSeed, P, Len);
end;

function BinaryLast(Count: Integer; Compare: TSearchCompare): Integer;
var
  Lo, Hi, M: Integer;
begin
  Result := -1;
  Lo := 0;
  Hi := Count - 1;
  while Lo <= Hi do
  begin
    M := (Lo + Hi) shr 1;
    if Compare(M) <= 0 then
    begin
      Result := M;
      Lo := M + 1;
    end
    else
      Hi := M - 1;
  end;
end;

constructor TInterner.Create(Capacity: Integer);
var
  Size: Integer;
begin
  inherited Create;
  Size := 64;
  while Size < Capacity * 2 do Size := Size * 2;
  SetLength(FTable, Size);
  FMask := Size - 1;
  SetLength(FKeys, Capacity + 16);
end;

procedure TInterner.Grow;
var
  I, Slot: Integer;
begin
  SetLength(FTable, 0);
  SetLength(FTable, (FMask + 1) * 2);
  FMask := (FMask + 1) * 2 - 1;
  for I := 0 to FCount - 1 do
  begin
    Slot := Integer(TextHash(FKeys[I]) and Cardinal(FMask));
    while FTable[Slot] <> 0 do Slot := (Slot + 1) and FMask;
    FTable[Slot] := I + 1;
  end;
end;

function TInterner.Find(const S: string): Integer;
var
  Slot: Integer;
begin
  Slot := Integer(TextHash(S) and Cardinal(FMask));
  while FTable[Slot] <> 0 do
  begin
    if FKeys[FTable[Slot] - 1] = S then
    begin
      Result := FTable[Slot] - 1;
      Exit;
    end;
    Slot := (Slot + 1) and FMask;
  end;
  Result := -1;
end;

function TInterner.Key(Index: Integer): string;
begin
  Result := FKeys[Index];
end;

function TInterner.Id(const S: string): Integer;
var
  Slot: Integer;
begin
  Slot := Integer(TextHash(S) and Cardinal(FMask));
  while FTable[Slot] <> 0 do
  begin
    if FKeys[FTable[Slot] - 1] = S then
    begin
      Result := FTable[Slot] - 1;
      Exit;
    end;
    Slot := (Slot + 1) and FMask;
  end;
  if FCount = Length(FKeys) then SetLength(FKeys, FCount * 2 + 16);
  FKeys[FCount] := S;
  FTable[Slot] := FCount + 1;
  Result := FCount;
  Inc(FCount);
  if FCount * 2 > FMask then Grow;
end;

{ --- TTextMap --- }

constructor TTextMap.Create(Capacity: Integer);
begin
  inherited Create;
  FCapacity := Capacity;
  FKeys := TInterner.Create(Capacity);
end;

destructor TTextMap.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

procedure TTextMap.Clear;
begin
  FKeys.Free;
  FKeys := nil;
  FKeys := TInterner.Create(FCapacity);
  FObjects := nil;
end;

function TTextMap.GetCount: Integer;
begin
  Result := FKeys.Count;
end;

function TTextMap.Add(const S: string; Obj: TObject): Boolean;
var
  N, Id: Integer;
begin
  N := FKeys.Count;
  Id := FKeys.Id(UpperCase(S));
  Result := Id = N;
  if Result then SetObject(Id, Obj);
end;

procedure TTextMap.Put(const S: string; Obj: TObject);
begin
  SetObject(FKeys.Id(UpperCase(S)), Obj);
end;

procedure TTextMap.SetObject(Id: Integer; Obj: TObject);
begin
  if Id >= Length(FObjects) then SetLength(FObjects, Id * 2 + 16);
  FObjects[Id] := Obj;
end;

function TTextMap.Find(const S: string; out Obj: TObject): Boolean;
var
  Id: Integer;
begin
  Id := FKeys.Find(UpperCase(S));
  Result := Id >= 0;
  if Result then Obj := FObjects[Id] else Obj := nil;
end;

function TTextMap.Has(const S: string): Boolean;
begin
  Result := FKeys.Find(UpperCase(S)) >= 0;
end;

{ --- TPointerSet --- }

{ open addressing with linear probing; a removal moves the entries after it back (no marks of removed ones) }

function PointerHome(P: Pointer; Mask: Integer): Integer;
var
  H: Cardinal;
begin
  H := (Cardinal(P) shr 2) * Cardinal(2654435761);     // Knuth's multiplicative hash
  Result := Integer((H shr 8) and Cardinal(Mask));
end;

constructor TPointerSet.Create;
begin
  inherited Create;
  Clear;
end;

procedure TPointerSet.Clear;
begin
  FKeys := nil;
  FCounts := nil;
  SetLength(FKeys, 16);
  SetLength(FCounts, 16);
  FMask := 15;
  FCount := 0;
end;

function TPointerSet.Slot(P: Pointer): Integer;
begin
  Result := PointerHome(P, FMask);
  while (FKeys[Result] <> nil) and (FKeys[Result] <> P) do Result := (Result + 1) and FMask;
end;

procedure TPointerSet.Grow;
var
  OldKeys: TPointerSetKeys;
  OldCounts: TPointerSetCounts;
  I, S: Integer;
begin
  OldKeys := FKeys;
  OldCounts := FCounts;
  FKeys := nil;
  FCounts := nil;
  SetLength(FKeys, Length(OldKeys) * 2);
  SetLength(FCounts, Length(OldKeys) * 2);
  FMask := Length(FKeys) - 1;
  for I := 0 to High(OldKeys) do
    if OldKeys[I] <> nil then
    begin
      S := Slot(OldKeys[I]);
      FKeys[S] := OldKeys[I];
      FCounts[S] := OldCounts[I];
    end;
end;

procedure TPointerSet.Add(P: Pointer);
var
  S: Integer;
begin
  if P = nil then Exit;
  S := Slot(P);
  if FKeys[S] <> nil then
  begin
    Inc(FCounts[S]);
    Exit;
  end;
  FKeys[S] := P;
  FCounts[S] := 1;
  Inc(FCount);
  if FCount * 2 > FMask then Grow;
end;

procedure TPointerSet.Remove(P: Pointer);
var
  I, J, K: Integer;
  Stays: Boolean;
begin
  if P = nil then Exit;
  I := Slot(P);
  if FKeys[I] = nil then Exit;
  Dec(FCounts[I]);
  if FCounts[I] > 0 then Exit;
  { an entry after the emptied slot whose own slot lies at or before it moves into it }
  J := I;
  repeat
    J := (J + 1) and FMask;
    if FKeys[J] = nil then Break;
    K := PointerHome(FKeys[J], FMask);
    if I <= J then Stays := (I < K) and (K <= J) else Stays := (I < K) or (K <= J);
    if not Stays then
    begin
      FKeys[I] := FKeys[J];
      FCounts[I] := FCounts[J];
      I := J;
    end;
  until False;
  FKeys[I] := nil;
  FCounts[I] := 0;
  Dec(FCount);
end;

function TPointerSet.Has(P: Pointer): Boolean;
begin
  Result := (P <> nil) and (FKeys[Slot(P)] <> nil);
end;

{ --- TExpandedNames --- }

constructor TExpandedNames.Create;
begin
  inherited Create;
  FNames := TInterner.Create(16);
end;

destructor TExpandedNames.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

function TExpandedNames.Expand(const FileName: string): string;
var
  N, Id: Integer;
begin
  N := FNames.Count;
  Id := FNames.Id(FileName);
  if Id = N then
  begin
    if Id >= Length(FExpanded) then SetLength(FExpanded, Id * 2 + 8);
    FExpanded[Id] := ExpandFileName(FileName);
  end;
  Result := FExpanded[Id];
end;

end.
