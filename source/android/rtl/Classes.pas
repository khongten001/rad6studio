{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit Classes;

{ D6 Studio's Classes for Android programs: TPersistent, TComponent, TList, TStrings and TStringList with Delphi 7's
  properties (Strings, Objects, Names, Values, CommaText ...), the streams - TMemoryStream, TStringStream, TFileStream
  (the file read whole when opened, written back when freed) -, TNotifyEvent. A file name without a folder is the
  program's own files folder's (SysUtils.ExpandFileName). }

interface

uses
  SysUtils, AndroidApi;

const
  soFromBeginning = 0;
  soFromCurrent = 1;
  soFromEnd = 2;
  fmCreate = $FFFF;
  fmOpenRead = $0000;
  fmOpenWrite = $0001;
  fmOpenReadWrite = $0002;
  fmShareExclusive = $0010;
  fmShareDenyWrite = $0020;
  fmShareDenyNone = $0040;

type
  TNotifyEvent = procedure(Sender: TObject) of object;
  TDuplicates = (dupIgnore, dupAccept, dupError);

  EListError = class(Exception);
  EStringListError = class(Exception);
  EStreamError = class(Exception);
  EFOpenError = class(EStreamError);
  EFCreateError = class(EStreamError);
  EReadError = class(EStreamError);
  EWriteError = class(EStreamError);

  TPersistent = class(TObject)
  public
    procedure Assign(Source: TPersistent); virtual;
  end;

  TList = class;

  TComponent = class(TPersistent)
  private
    FOwner: TComponent;
    FName: string;
    FTag: Integer;
    FComponents: TList;            // the components it owns (nil: none yet)
    function GetComponentCount: Integer;
  public
    constructor Create(AOwner: TComponent); virtual;
    procedure Loaded; virtual;
    function FindComponent(const AName: string): TComponent;
    function GetComponent(Index: Integer): TComponent;
    property Owner: TComponent read FOwner;
    property Name: string read FName write FName;
    property Tag: Integer read FTag write FTag;
    property ComponentCount: Integer read GetComponentCount;
    property Components[Index: Integer]: TComponent read GetComponent;
  end;

  TComponentClass = class of TComponent;

  { a list of pointers: any object or pointer (System's TPtr), cast back as in Delphi }
  TList = class(TObject)
  private
    FList: array of Pointer;
    FCount: Integer;
    function GetCapacity: Integer;
    procedure SetCapacity(Value: Integer);
    procedure SetCount(Value: Integer);
  protected
    function Get(Index: Integer): Pointer;
    procedure Put(Index: Integer; Item: Pointer);
    procedure Error(Index: Integer);
  public
    function Add(Item: Pointer): Integer;
    procedure Clear; virtual;
    procedure Delete(Index: Integer);
    procedure Exchange(Index1, Index2: Integer);
    function Expand: TList;
    function Extract(Item: Pointer): Pointer;
    function First: Pointer;
    function IndexOf(Item: Pointer): Integer;
    procedure Insert(Index: Integer; Item: Pointer);
    function Last: Pointer;
    procedure Move(CurIndex, NewIndex: Integer);
    procedure Pack;
    function Remove(Item: Pointer): Integer;
    procedure Assign(Source: TList);
    property Capacity: Integer read GetCapacity write SetCapacity;
    property Count: Integer read FCount write SetCount;
    property Items[Index: Integer]: Pointer read Get write Put; default;
  end;

  TStream = class;

  TStrings = class(TPersistent)
  private
    FItems: array of string;
    FObjects: array of TObject;
    FCount: Integer;
    FUpdate: Integer;
    FOnChange: TNotifyEvent;
    FDelimiter: Char;
    FQuoteChar: Char;
    FNameValueSeparator: Char;
    function GetText: string;
    procedure SetText(const Value: string);
    function JoinWith(D, Q: Char): string;
    procedure SplitWith(const Value: string; D, Q: Char);
    function GetCommaText: string;
    procedure SetCommaText(const Value: string);
    function GetDelimitedText: string;
    procedure SetDelimitedText(const Value: string);
    function GetName(Index: Integer): string;
    function GetValue(const Name: string): string;
    procedure SetValue(const Name, Value: string);
    function GetValueFromIndex(Index: Integer): string;
    procedure SetValueFromIndex(Index: Integer; const Value: string);
  protected
    procedure Changed; virtual;
    procedure CheckIndex(Index: Integer);
    function Get(Index: Integer): string; virtual;
    procedure Put(Index: Integer; const S: string); virtual;
    function GetObject(Index: Integer): TObject; virtual;
    procedure PutObject(Index: Integer; AObject: TObject); virtual;
    function CompareStrings(const S1, S2: string): Integer; virtual;
  public
    constructor Create;
    function Add(const S: string): Integer; virtual;
    function AddObject(const S: string; AObject: TObject): Integer; virtual;
    procedure Append(const S: string);
    procedure AddStrings(Strings: TStrings); virtual;
    procedure Assign(Source: TPersistent); override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure Clear; virtual;
    procedure Delete(Index: Integer); virtual;
    function Equals(Strings: TStrings): Boolean;
    procedure Exchange(Index1, Index2: Integer); virtual;
    function IndexOf(const S: string): Integer; virtual;
    function IndexOfName(const Name: string): Integer; virtual;
    function IndexOfObject(AObject: TObject): Integer;
    procedure Insert(Index: Integer; const S: string); virtual;
    procedure InsertObject(Index: Integer; const S: string; AObject: TObject); virtual;
    procedure Move(CurIndex, NewIndex: Integer); virtual;
    procedure LoadFromFile(const FileName: string); virtual;
    procedure SaveToFile(const FileName: string); virtual;
    procedure LoadFromStream(Stream: TStream); virtual;
    procedure SaveToStream(Stream: TStream); virtual;
    property Count: Integer read FCount;
    property Strings[Index: Integer]: string read Get write Put; default;
    property Objects[Index: Integer]: TObject read GetObject write PutObject;
    property Names[Index: Integer]: string read GetName;
    property Values[const Name: string]: string read GetValue write SetValue;
    property ValueFromIndex[Index: Integer]: string read GetValueFromIndex write SetValueFromIndex;
    property Text: string read GetText write SetText;
    property CommaText: string read GetCommaText write SetCommaText;
    property DelimitedText: string read GetDelimitedText write SetDelimitedText;
    property Delimiter: Char read FDelimiter write FDelimiter;
    property QuoteChar: Char read FQuoteChar write FQuoteChar;
    property NameValueSeparator: Char read FNameValueSeparator write FNameValueSeparator;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TStringList = class(TStrings)
  private
    FSorted: Boolean;
    FDuplicates: TDuplicates;
    FCaseSensitive: Boolean;
    procedure SetSorted(Value: Boolean);
    procedure SetCaseSensitive(Value: Boolean);
  protected
    function CompareStrings(const S1, S2: string): Integer; override;
  public
    function Add(const S: string): Integer; override;
    function AddObject(const S: string; AObject: TObject): Integer; override;
    function Find(const S: string; var Index: Integer): Boolean; virtual;
    function IndexOf(const S: string): Integer; override;
    procedure Insert(Index: Integer; const S: string); override;
    procedure InsertObject(Index: Integer; const S: string; AObject: TObject); override;
    procedure Sort; virtual;
    property Duplicates: TDuplicates read FDuplicates write FDuplicates;
    property Sorted: Boolean read FSorted write SetSorted;
    property CaseSensitive: Boolean read FCaseSensitive write SetCaseSensitive;
  end;

  { a stream of bytes; Read and Write take a byte array (a dynamic or static array of Byte) }
  TStream = class(TObject)
  protected
    function GetPosition: Integer;
    procedure SetPosition(Value: Integer);
    function GetSize: Integer; virtual;
    procedure SetSize(NewSize: Integer); virtual;
  public
    { Delphi 7's: Count bytes into or out of the variable, the array's element ... - a value in Delphi 7's bytes }
    function Read(var Buffer; Count: Integer): Integer; virtual; abstract;
    function Write(const Buffer; Count: Integer): Integer; virtual; abstract;
    function Seek(Offset: Integer; Origin: Word): Integer; virtual; abstract;
    procedure ReadBuffer(var Buffer; Count: Integer);
    procedure WriteBuffer(const Buffer; Count: Integer);
    function CopyFrom(Source: TStream; Count: Integer): Integer;
    property Position: Integer read GetPosition write SetPosition;
    property Size: Integer read GetSize write SetSize;
  end;

  TMemoryStream = class(TStream)
  private
    FData: TBytes;
    FSize: Integer;
    FPosition: Integer;
  protected
    procedure SetSize(NewSize: Integer); override;
  public
    function Read(var Buffer; Count: Integer): Integer; override;
    function Write(const Buffer; Count: Integer): Integer; override;
    function Seek(Offset: Integer; Origin: Word): Integer; override;
    procedure Clear;
    procedure LoadFromStream(Stream: TStream);
    procedure SaveToStream(Stream: TStream);
    procedure LoadFromFile(const FileName: string);
    procedure SaveToFile(const FileName: string);
    { the bytes, Size of them used }
    property Memory: TBytes read FData;
  end;

  TStringStream = class(TMemoryStream)
  private
    function GetDataString: string;
  public
    constructor Create(const AString: string);
    function ReadString(Count: Integer): string;
    procedure WriteString(const AString: string);
    property DataString: string read GetDataString;
  end;

  TFileStream = class(TMemoryStream)
  private
    FFileName: string;
    FMode: Word;
  public
    constructor Create(const AFileName: string; Mode: Word);
    destructor Destroy; override;
    property FileName: string read FFileName;
  end;

{ the bytes of a file, the file written whole (UTF-8 text through StrToUtf8 / Utf8ToStr) }
function ReadFileBytes(const FileName: string): TBytes;
procedure WriteFileBytes(const FileName: string; const Bytes: TBytes; Count: Integer);
function StrToUtf8(const S: string): TBytes;
function Utf8ToStr(const Bytes: TBytes; Offset, Count: Integer): string;
{ the first Count bytes of Bytes as UTF-8 text, a BOM before it skipped }
function Utf8Text(const Bytes: TBytes; Count: Integer): string;

implementation

{ ---- files ---- }

function ReadFileBytes(const FileName: string): TBytes;
var
  F: JRandomAccessFile;
begin
  try
    F := JRandomAccessFile.Create(ExpandFileName(FileName), 'r');
  except
    raise EFOpenError.Create('Cannot open file "' + FileName + '"');
  end;
  try
    SetLength(Result, Integer(F.length));
    F.readFully(Result);
  finally
    F.close;
  end;
end;

procedure WriteFileBytes(const FileName: string; const Bytes: TBytes; Count: Integer);
var
  F: JRandomAccessFile;
begin
  try
    F := JRandomAccessFile.Create(ExpandFileName(FileName), 'rw');
  except
    raise EFCreateError.Create('Cannot create file "' + FileName + '"');
  end;
  try
    F.setLength(0);
    if Count > 0 then F.write(Bytes, 0, Count);
  finally
    F.close;
  end;
end;

function StrToUtf8(const S: string): TBytes;
begin
  if Length(S) = 0 then SetLength(Result, 0) else Result := JString(S).getBytes('UTF-8');
end;

function Utf8ToStr(const Bytes: TBytes; Offset, Count: Integer): string;
begin
  if Count <= 0 then Result := '' else Result := JString.Create(Bytes, Offset, Count, 'UTF-8').toString;
end;

function Utf8Text(const Bytes: TBytes; Count: Integer): string;
begin
  if (Count >= 3) and (Bytes[0] = $EF) and (Bytes[1] = $BB) and (Bytes[2] = $BF) then
    Result := Utf8ToStr(Bytes, 3, Count - 3)
  else
    Result := Utf8ToStr(Bytes, 0, Count);
end;

{ ---- TPersistent, TComponent ---- }

procedure TPersistent.Assign(Source: TPersistent);
begin
  raise EConvertError.Create('Cannot assign a ' + Source.ClassName + ' to a ' + ClassName);
end;

constructor TComponent.Create(AOwner: TComponent);
begin
  FOwner := AOwner;
  if AOwner <> nil then
  begin
    if AOwner.FComponents = nil then AOwner.FComponents := TList.Create;
    AOwner.FComponents.Add(Self);
  end;
end;

function TComponent.GetComponentCount: Integer;
begin
  if FComponents = nil then Result := 0 else Result := FComponents.Count;
end;

procedure TComponent.Loaded;
begin
end;

function TComponent.FindComponent(const AName: string): TComponent;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to ComponentCount - 1 do
    if SameText(Components[I].Name, AName) then
    begin
      Result := Components[I];
      Exit;
    end;
end;

function TComponent.GetComponent(Index: Integer): TComponent;
begin
  Result := TComponent(FComponents[Index]);
end;

{ ---- TList ---- }

procedure TList.Error(Index: Integer);
begin
  raise EListError.Create(Format('List index out of bounds (%d)', [Index]));
end;

function TList.GetCapacity: Integer;
begin
  Result := Length(FList);
end;

procedure TList.SetCapacity(Value: Integer);
begin
  if Value < FCount then Error(Value);
  SetLength(FList, Value);
end;

procedure TList.SetCount(Value: Integer);
var
  I: Integer;
begin
  if Value < 0 then Error(Value);
  if Value > Length(FList) then SetLength(FList, Value);
  for I := FCount to Value - 1 do FList[I] := nil;
  FCount := Value;
end;

function TList.Get(Index: Integer): Pointer;
begin
  if (Index < 0) or (Index >= FCount) then Error(Index);
  Result := FList[Index];
end;

procedure TList.Put(Index: Integer; Item: Pointer);
begin
  if (Index < 0) or (Index >= FCount) then Error(Index);
  FList[Index] := Item;
end;

function TList.Add(Item: Pointer): Integer;
begin
  Result := FCount;
  Insert(FCount, Item);
end;

procedure TList.Clear;
begin
  FCount := 0;
  SetLength(FList, 0);
end;

procedure TList.Delete(Index: Integer);
var
  I: Integer;
begin
  if (Index < 0) or (Index >= FCount) then Error(Index);
  for I := Index to FCount - 2 do FList[I] := FList[I + 1];
  Dec(FCount);
  FList[FCount] := nil;
end;

procedure TList.Exchange(Index1, Index2: Integer);
var
  T: Pointer;
begin
  if (Index1 < 0) or (Index1 >= FCount) then Error(Index1);
  if (Index2 < 0) or (Index2 >= FCount) then Error(Index2);
  T := FList[Index1];
  FList[Index1] := FList[Index2];
  FList[Index2] := T;
end;

function TList.Expand: TList;
begin
  if FCount = Length(FList) then SetLength(FList, FCount * 2 + 8);
  Result := Self;
end;

function TList.Extract(Item: Pointer): Pointer;
var
  I: Integer;
begin
  Result := nil;
  I := IndexOf(Item);
  if I >= 0 then
  begin
    Result := Item;
    Delete(I);
  end;
end;

function TList.First: Pointer;
begin
  Result := Get(0);
end;

function TList.IndexOf(Item: Pointer): Integer;
begin
  for Result := 0 to FCount - 1 do
    if FList[Result] = Item then Exit;
  Result := -1;
end;

procedure TList.Insert(Index: Integer; Item: Pointer);
var
  I: Integer;
begin
  if (Index < 0) or (Index > FCount) then Error(Index);
  Expand;
  for I := FCount downto Index + 1 do FList[I] := FList[I - 1];
  FList[Index] := Item;
  Inc(FCount);
end;

function TList.Last: Pointer;
begin
  Result := Get(FCount - 1);
end;

procedure TList.Move(CurIndex, NewIndex: Integer);
var
  Item: Pointer;
begin
  if CurIndex = NewIndex then Exit;
  Item := Get(CurIndex);
  Delete(CurIndex);
  Insert(NewIndex, Item);
end;

procedure TList.Pack;
var
  I: Integer;
begin
  for I := FCount - 1 downto 0 do
    if FList[I] = nil then Delete(I);
end;

function TList.Remove(Item: Pointer): Integer;
begin
  Result := IndexOf(Item);
  if Result >= 0 then Delete(Result);
end;

procedure TList.Assign(Source: TList);
var
  I: Integer;
begin
  Clear;
  for I := 0 to Source.Count - 1 do Add(Source[I]);
end;

{ ---- TStrings ---- }

constructor TStrings.Create;
begin
  FDelimiter := ',';
  FQuoteChar := '"';
  FNameValueSeparator := '=';
end;

procedure TStrings.Changed;
begin
  if (FUpdate = 0) and Assigned(FOnChange) then FOnChange(Self);
end;

procedure TStrings.BeginUpdate;
begin
  Inc(FUpdate);
end;

procedure TStrings.EndUpdate;
begin
  Dec(FUpdate);
  if FUpdate = 0 then Changed;
end;

procedure TStrings.CheckIndex(Index: Integer);
begin
  if (Index < 0) or (Index >= FCount) then
    raise EStringListError.Create(Format('List index out of bounds (%d)', [Index]));
end;

function TStrings.CompareStrings(const S1, S2: string): Integer;
begin
  Result := CompareText(S1, S2);
end;

function TStrings.Get(Index: Integer): string;
begin
  CheckIndex(Index);
  Result := FItems[Index];
end;

procedure TStrings.Put(Index: Integer; const S: string);
begin
  CheckIndex(Index);
  FItems[Index] := S;
  Changed;
end;

function TStrings.GetObject(Index: Integer): TObject;
begin
  CheckIndex(Index);
  Result := FObjects[Index];
end;

procedure TStrings.PutObject(Index: Integer; AObject: TObject);
begin
  CheckIndex(Index);
  FObjects[Index] := AObject;
end;

function TStrings.Add(const S: string): Integer;
begin
  Result := AddObject(S, nil);
end;

function TStrings.AddObject(const S: string; AObject: TObject): Integer;
begin
  Result := FCount;
  InsertObject(FCount, S, AObject);
end;

procedure TStrings.Append(const S: string);
begin
  Add(S);
end;

procedure TStrings.AddStrings(Strings: TStrings);
var
  I: Integer;
begin
  BeginUpdate;
  try
    for I := 0 to Strings.Count - 1 do AddObject(Strings[I], Strings.Objects[I]);
  finally
    EndUpdate;
  end;
end;

procedure TStrings.Assign(Source: TPersistent);
begin
  if Source is TStrings then
  begin
    BeginUpdate;
    try
      Clear;
      FDelimiter := TStrings(Source).FDelimiter;
      FQuoteChar := TStrings(Source).FQuoteChar;
      FNameValueSeparator := TStrings(Source).FNameValueSeparator;
      AddStrings(TStrings(Source));
    finally
      EndUpdate;
    end;
  end
  else
    inherited Assign(Source);
end;

procedure TStrings.Clear;
begin
  FCount := 0;
  SetLength(FItems, 0);
  SetLength(FObjects, 0);
  Changed;
end;

procedure TStrings.Delete(Index: Integer);
var
  I: Integer;
begin
  CheckIndex(Index);
  for I := Index to FCount - 2 do
  begin
    FItems[I] := FItems[I + 1];
    FObjects[I] := FObjects[I + 1];
  end;
  Dec(FCount);
  Changed;
end;

function TStrings.Equals(Strings: TStrings): Boolean;
var
  I: Integer;
begin
  Result := Strings.Count = FCount;
  if Result then
    for I := 0 to FCount - 1 do
      if Strings[I] <> FItems[I] then
      begin
        Result := False;
        Exit;
      end;
end;

procedure TStrings.Exchange(Index1, Index2: Integer);
var
  S: string;
  O: TObject;
begin
  CheckIndex(Index1);
  CheckIndex(Index2);
  S := FItems[Index1];
  FItems[Index1] := FItems[Index2];
  FItems[Index2] := S;
  O := FObjects[Index1];
  FObjects[Index1] := FObjects[Index2];
  FObjects[Index2] := O;
  Changed;
end;

function TStrings.IndexOf(const S: string): Integer;
begin
  for Result := 0 to FCount - 1 do
    if CompareStrings(FItems[Result], S) = 0 then Exit;
  Result := -1;
end;

function TStrings.IndexOfName(const Name: string): Integer;
var
  P: Integer;
begin
  for Result := 0 to FCount - 1 do
  begin
    P := Pos(FNameValueSeparator, FItems[Result]);
    if (P > 0) and (CompareStrings(Copy(FItems[Result], 1, P - 1), Name) = 0) then Exit;
  end;
  Result := -1;
end;

function TStrings.IndexOfObject(AObject: TObject): Integer;
begin
  for Result := 0 to FCount - 1 do
    if FObjects[Result] = AObject then Exit;
  Result := -1;
end;

procedure TStrings.Insert(Index: Integer; const S: string);
begin
  InsertObject(Index, S, nil);
end;

procedure TStrings.InsertObject(Index: Integer; const S: string; AObject: TObject);
var
  I: Integer;
begin
  if (Index < 0) or (Index > FCount) then
    raise EStringListError.Create(Format('List index out of bounds (%d)', [Index]));
  if FCount = Length(FItems) then
  begin
    SetLength(FItems, FCount * 2 + 8);
    SetLength(FObjects, FCount * 2 + 8);
  end;
  for I := FCount downto Index + 1 do
  begin
    FItems[I] := FItems[I - 1];
    FObjects[I] := FObjects[I - 1];
  end;
  FItems[Index] := S;
  FObjects[Index] := AObject;
  Inc(FCount);
  Changed;
end;

procedure TStrings.Move(CurIndex, NewIndex: Integer);
var
  S: string;
  O: TObject;
begin
  if CurIndex = NewIndex then Exit;
  S := Get(CurIndex);
  O := GetObject(CurIndex);
  BeginUpdate;
  try
    Delete(CurIndex);
    InsertObject(NewIndex, S, O);
  finally
    EndUpdate;
  end;
end;

function TStrings.GetName(Index: Integer): string;
var
  P: Integer;
begin
  P := Pos(FNameValueSeparator, Get(Index));
  if P > 0 then Result := Copy(FItems[Index], 1, P - 1) else Result := '';
end;

function TStrings.GetValue(const Name: string): string;
var
  I: Integer;
begin
  I := IndexOfName(Name);
  if I >= 0 then Result := GetValueFromIndex(I) else Result := '';
end;

procedure TStrings.SetValue(const Name, Value: string);
var
  I: Integer;
begin
  I := IndexOfName(Name);
  if Value <> '' then
  begin
    if I < 0 then Add(Name + FNameValueSeparator + Value)
    else Put(I, Name + FNameValueSeparator + Value);
  end
  else if I >= 0 then
    Delete(I);
end;

function TStrings.GetValueFromIndex(Index: Integer): string;
var
  P: Integer;
begin
  P := Pos(FNameValueSeparator, Get(Index));
  if P > 0 then Result := Copy(FItems[Index], P + 1, MaxInt) else Result := '';
end;

procedure TStrings.SetValueFromIndex(Index: Integer; const Value: string);
begin
  Put(Index, GetName(Index) + FNameValueSeparator + Value);
end;

function TStrings.GetText: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FCount - 1 do Result := Result + FItems[I] + #13#10;
end;

procedure TStrings.SetText(const Value: string);
var
  P, Start, Stop: Integer;
begin
  BeginUpdate;
  try
    Clear;
    Start := 1;
    for P := 1 to Length(Value) do
      if Value[P] = #10 then
      begin
        Stop := P;
        if (P > Start) and (Value[P - 1] = #13) then Stop := P - 1;
        Add(Copy(Value, Start, Stop - Start));
        Start := P + 1;
      end;
    if Start <= Length(Value) then Add(Copy(Value, Start, MaxInt));
  finally
    EndUpdate;
  end;
end;

{ the items joined by D, those with a space, D or Q quoted by Q }
function TStrings.JoinWith(D, Q: Char): string;
var
  I, J: Integer;
  S: string;
  Quote: Boolean;
begin
  Result := '';
  for I := 0 to FCount - 1 do
  begin
    S := FItems[I];
    Quote := S = '';
    for J := 1 to Length(S) do
      if (S[J] <= ' ') or (S[J] = D) or (S[J] = Q) then Quote := True;
    if Quote then
      S := Q + StringReplace(S, Q, Q + Q, [rfReplaceAll]) + Q;
    if I > 0 then Result := Result + D;
    Result := Result + S;
  end;
end;

{ Value split at D, Q's quotes taken off }
procedure TStrings.SplitWith(const Value: string; D, Q: Char);
var
  P, N: Integer;
  S: string;
begin
  BeginUpdate;
  try
    Clear;
    P := 1;
    N := Length(Value);
    while P <= N do
    begin
      while (P <= N) and (Value[P] <= ' ') do Inc(P);
      if P > N then Break;
      S := '';
      if Value[P] = Q then
      begin
        Inc(P);
        while P <= N do
        begin
          if Value[P] = Q then
          begin
            if (P < N) and (Value[P + 1] = Q) then Inc(P)
            else
            begin
              Inc(P);
              Break;
            end;
          end;
          S := S + Value[P];
          Inc(P);
        end;
      end
      else
        while (P <= N) and (Value[P] > ' ') and (Value[P] <> D) do
        begin
          S := S + Value[P];
          Inc(P);
        end;
      Add(S);
      while (P <= N) and (Value[P] <= ' ') do Inc(P);
      if (P <= N) and (Value[P] = D) then Inc(P);
    end;
  finally
    EndUpdate;
  end;
end;

function TStrings.GetDelimitedText: string;
begin
  Result := JoinWith(FDelimiter, FQuoteChar);
end;

procedure TStrings.SetDelimitedText(const Value: string);
begin
  SplitWith(Value, FDelimiter, FQuoteChar);
end;

function TStrings.GetCommaText: string;
begin
  Result := JoinWith(',', '"');
end;

procedure TStrings.SetCommaText(const Value: string);
begin
  SplitWith(Value, ',', '"');
end;

procedure TStrings.LoadFromStream(Stream: TStream);
var
  B: TBytes;
  N: Integer;
begin
  N := Stream.Size - Stream.Position;
  SetLength(B, N);
  if N > 0 then Stream.ReadBuffer(B[0], N);
  SetText(Utf8Text(B, N));
end;

procedure TStrings.SaveToStream(Stream: TStream);
var
  B: TBytes;
begin
  B := StrToUtf8(GetText);
  if Length(B) > 0 then Stream.WriteBuffer(B[0], Length(B));
end;

procedure TStrings.LoadFromFile(const FileName: string);
var
  B: TBytes;
begin
  B := ReadFileBytes(FileName);
  SetText(Utf8Text(B, Length(B)));
end;

procedure TStrings.SaveToFile(const FileName: string);
var
  B: TBytes;
begin
  B := StrToUtf8(GetText);
  WriteFileBytes(FileName, B, Length(B));
end;

{ ---- TStringList ---- }

function TStringList.CompareStrings(const S1, S2: string): Integer;
begin
  if FCaseSensitive then Result := CompareStr(S1, S2) else Result := CompareText(S1, S2);
end;

function TStringList.Find(const S: string; var Index: Integer): Boolean;
var
  L, H, I, C: Integer;
begin
  Result := False;
  L := 0;
  H := Count - 1;
  while L <= H do
  begin
    I := (L + H) shr 1;
    C := CompareStrings(Get(I), S);
    if C < 0 then L := I + 1
    else
    begin
      H := I - 1;
      if C = 0 then
      begin
        Result := True;
        if FDuplicates <> dupAccept then L := I;
      end;
    end;
  end;
  Index := L;
end;

function TStringList.IndexOf(const S: string): Integer;
begin
  if not FSorted then Result := inherited IndexOf(S)
  else if not Find(S, Result) then Result := -1;
end;

function TStringList.Add(const S: string): Integer;
begin
  Result := AddObject(S, nil);
end;

function TStringList.AddObject(const S: string; AObject: TObject): Integer;
begin
  if not FSorted then Result := Count
  else if Find(S, Result) then
    case FDuplicates of
      dupIgnore: Exit;
      dupError: raise EStringListError.Create('String list does not allow duplicates');
    end;
  inherited InsertObject(Result, S, AObject);
end;

procedure TStringList.Insert(Index: Integer; const S: string);
begin
  InsertObject(Index, S, nil);
end;

procedure TStringList.InsertObject(Index: Integer; const S: string; AObject: TObject);
begin
  if FSorted then raise EStringListError.Create('Operation not allowed on sorted string list');
  inherited InsertObject(Index, S, AObject);
end;

procedure TStringList.Sort;
var
  I, J: Integer;
  S: string;
  O: TObject;
begin
  { insertion sort: stable, the lists are small }
  BeginUpdate;
  try
    for I := 1 to Count - 1 do
    begin
      S := Get(I);
      O := GetObject(I);
      J := I - 1;
      while (J >= 0) and (CompareStrings(Get(J), S) > 0) do
      begin
        inherited Put(J + 1, Get(J));
        inherited PutObject(J + 1, GetObject(J));
        Dec(J);
      end;
      inherited Put(J + 1, S);
      inherited PutObject(J + 1, O);
    end;
  finally
    EndUpdate;
  end;
end;

procedure TStringList.SetSorted(Value: Boolean);
begin
  if Value and not FSorted then
  begin
    FSorted := True;
    Sort;
  end
  else
    FSorted := Value;
end;

procedure TStringList.SetCaseSensitive(Value: Boolean);
begin
  FCaseSensitive := Value;
  if FSorted then Sort;
end;

{ ---- streams ---- }

function TStream.GetPosition: Integer;
begin
  Result := Seek(0, soFromCurrent);
end;

procedure TStream.SetPosition(Value: Integer);
begin
  Seek(Value, soFromBeginning);
end;

function TStream.GetSize: Integer;
var
  P: Integer;
begin
  P := Seek(0, soFromCurrent);
  Result := Seek(0, soFromEnd);
  Seek(P, soFromBeginning);
end;

procedure TStream.SetSize(NewSize: Integer);
begin
end;

procedure TStream.ReadBuffer(var Buffer; Count: Integer);
begin
  if (Count <> 0) and (Read(Buffer, Count) <> Count) then raise EReadError.Create('Stream read error');
end;

procedure TStream.WriteBuffer(const Buffer; Count: Integer);
begin
  if (Count <> 0) and (Write(Buffer, Count) <> Count) then raise EWriteError.Create('Stream write error');
end;

function TStream.CopyFrom(Source: TStream; Count: Integer): Integer;
var
  B: TBytes;
begin
  if Count = 0 then
  begin
    Source.Position := 0;
    Count := Source.Size;
  end;
  SetLength(B, Count);
  if Count > 0 then
  begin
    Source.ReadBuffer(B[0], Count);
    WriteBuffer(B[0], Count);
  end;
  Result := Count;
end;

procedure TMemoryStream.SetSize(NewSize: Integer);
begin
  if NewSize > Length(FData) then SetLength(FData, NewSize);
  FSize := NewSize;
  if FPosition > FSize then FPosition := FSize;
end;

function TMemoryStream.Read(var Buffer; Count: Integer): Integer;
begin
  Result := FSize - FPosition;
  if Result > Count then Result := Count;
  if Result < 0 then Result := 0;
  { the bytes into whatever Buffer is, by its Delphi 7 layout }
  _UFromBytes(TPtr(@Buffer), FData, FPosition, Result);
  Inc(FPosition, Result);
end;

function TMemoryStream.Write(const Buffer; Count: Integer): Integer;
var
  B: TBytes;
  I: Integer;
begin
  if FPosition + Count > Length(FData) then SetLength(FData, (FPosition + Count) * 2);
  B := _UToBytes(TPtr(@Buffer), Count);
  for I := 0 to Count - 1 do FData[FPosition + I] := B[I];
  Inc(FPosition, Count);
  if FPosition > FSize then FSize := FPosition;
  Result := Count;
end;

function TMemoryStream.Seek(Offset: Integer; Origin: Word): Integer;
begin
  case Origin of
    soFromCurrent: FPosition := FPosition + Offset;
    soFromEnd: FPosition := FSize + Offset;
  else
    FPosition := Offset;
  end;
  if FPosition < 0 then FPosition := 0;
  Result := FPosition;
end;

procedure TMemoryStream.Clear;
begin
  SetLength(FData, 0);
  FSize := 0;
  FPosition := 0;
end;

procedure TMemoryStream.LoadFromStream(Stream: TStream);
begin
  Clear;
  CopyFrom(Stream, 0);
  FPosition := 0;
end;

procedure TMemoryStream.SaveToStream(Stream: TStream);
begin
  if FSize > 0 then Stream.WriteBuffer(FData[0], FSize);
end;

procedure TMemoryStream.LoadFromFile(const FileName: string);
begin
  FData := ReadFileBytes(FileName);
  FSize := Length(FData);
  FPosition := 0;
end;

procedure TMemoryStream.SaveToFile(const FileName: string);
begin
  WriteFileBytes(FileName, FData, FSize);
end;

constructor TStringStream.Create(const AString: string);
begin
  WriteString(AString);
  Position := 0;
end;

function TStringStream.GetDataString: string;
begin
  Result := Utf8ToStr(Memory, 0, Size);
end;

function TStringStream.ReadString(Count: Integer): string;
var
  B: TBytes;
  N: Integer;
begin
  SetLength(B, Count);
  if Count > 0 then N := Read(B[0], Count) else N := 0;
  Result := Utf8ToStr(B, 0, N);
end;

procedure TStringStream.WriteString(const AString: string);
var
  B: TBytes;
begin
  B := StrToUtf8(AString);
  if Length(B) > 0 then Write(B[0], Length(B));
end;

constructor TFileStream.Create(const AFileName: string; Mode: Word);
begin
  FFileName := AFileName;
  FMode := Mode;
  if Mode = fmCreate then WriteFileBytes(AFileName, Memory, 0)
  else LoadFromFile(AFileName);
end;

destructor TFileStream.Destroy;
begin
  { what was written goes into the file }
  if (FMode = fmCreate) or (FMode and 3 <> fmOpenRead) then SaveToFile(FFileName);
  inherited Destroy;
end;

end.
