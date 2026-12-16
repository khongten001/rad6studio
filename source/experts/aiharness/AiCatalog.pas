{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/rad6studio                   }
{                                                          }
{**********************************************************}

unit AiCatalog;

{ The provider catalog: the providers' models - their lists, defaults, context windows and
  prices -, what the built-in providers are called and where they are, and providers defined by
  data alone, OpenAI-compatible services that the custom endpoint's class serves.
    * The package links the catalog it was built with, providers.json (the resource AIPROVIDERS).
    * The user may keep a catalog of their own, ProviderFile: while it is there and can be read,
      it is the catalog, in place of the linked one. MakeProviderFile writes it from the linked
      one; the watch (WatchProviderFile) reads it again whenever it is saved and tells the
      listeners, or says what is wrong with it - the providers then stay as they were.
    * A newer package's linked catalog is brought into the user's three ways: ProviderBaseFile keeps
      the linked catalog the user's was made from or last brought up to date with, and what changed
      from it to the linked one now goes into the user's, unless the user changed that too
      (MergeProviderCatalog) - once, when the providers are made, and said.
    * An entry with a built-in provider's id (a registered class's) gives that provider its
      models, and may give it another name, address, key variable, whether it needs a key and,
      when it speaks OpenAI's API, its protocol. An entry with another id defines a provider. An
      entry whose id, address, protocol or key variable is not valid is left out, and said.
    * The format: README.md, "Providers and models". A catalog of another format is not read. }

interface

{$I ..\kit\KitCompiler.inc}

uses
  Windows, Messages, SysUtils, Classes, AiText, AiJson, AiCore, AiHttp;

const
  CatalogFormat = 1;

{ the text of a catalog as a JSON object (the caller frees it); nil with Error (where the JSON goes
  wrong: its line and column) when it is none of CatalogFormat }
function ParseProviderCatalog(const Utf8: string; out Error: string): TJson;
{ Catalog's entries applied to the providers being made (AiCore's loader): the built-in ones'
  models and what the entries say of them, the providers they define added or put in place of
  defined ones of the same id. Problems (may be nil) gets a line for each entry left out }
procedure ApplyProviderCatalog(Providers: TList; Catalog: TJson; Problems: TStrings);
{ the catalog the package was built with }
function LinkedProviderCatalog: string;
{ the user's own catalog }
function ProviderFile: string;
{ the providers are the user's catalog's (False: the linked one's) }
function ProviderFileApplies: Boolean;
{ ProviderFile written from the linked catalog when it is not there; True when it was written }
function MakeProviderFile: Boolean;
{ the linked catalog ProviderFile was made from or last brought up to date with }
function ProviderBaseFile: string;
{ Mine, the user's catalog, brought up to date with Theirs, a newer linked one: what changed from
  Base - the linked catalog Mine was made from - to Theirs goes into it (providers and models added
  or removed, a member's value changed), unless Mine changed that itself; a provider or model Mine
  removed is not added again. Base nil (a file made before the base was kept): only models added to
  the providers Mine lists. A new object (the caller frees it); Notes gets a line for each change }
function MergeProviderCatalog(Mine, Base, Theirs: TJson; Notes: TStrings): TJson;
{ what the update of ProviderFile with a newer linked catalog brought into it ('' none, this session) }
function ProviderFileUpdate: string;
{ ProviderFile read again when it changed - saved, made or deleted - since the providers were
  made: True when the providers changed (the listeners are told). Problem: what is wrong with the
  file - it was not read, and the providers stay as they were; or entries were left out -, said
  once for each version of the file ('' when nothing) }
function CheckProviderFile(out Problem: string): Boolean;
{ CheckProviderFile every two seconds in the main thread, a problem shown in a box over the
  active window }
procedure WatchProviderFile;
{ Event is called in the main thread after the providers changed }
procedure AddProvidersListener(Event: TNotifyEvent);
procedure RemoveProvidersListener(Event: TNotifyEvent);

implementation

uses
  AiRemote, AiOpenAI, AiCompat;

const
  WatchTimer = 1;
  WatchInterval = 2000;

type
  TNotifyEvents = array of TNotifyEvent;

  { the watch's window (its timer) and the listeners }
  TCatalogHost = class
  private
    FWnd: HWND;
    FChecking: Boolean;
    FListeners: TNotifyEvents;
    procedure WndProc(var Msg: TMessage);
  public
    destructor Destroy; override;
    procedure Watch;
    procedure Notify;
  end;

var
  Host: TCatalogHost;
  FileStampSeen: string = '';    // KitFileStamp of the ProviderFile the providers were made with ('': none;
                                 // '*': it could not be read then, to be tried again)
  FileProblem: string;           // what was wrong with it, not said yet
  FileApplied: Boolean;          // the providers are its
  FileUpdate: string;            // what the last update with a newer linked catalog brought into it

function CatalogHost: TCatalogHost;
begin
  if Host = nil then Host := TCatalogHost.Create;
  Result := Host;
end;

{ ---------------------------------------------------------------- reading }

{ 'line L, column C' of the byte at Offset (0-based) of Text }
function TextPlace(const Text: string; Offset: Integer): string;
var
  I, Line, Start: Integer;
begin
  Line := 1;
  Start := 1;
  if Offset > Length(Text) then Offset := Length(Text);
  for I := 1 to Offset do
    if Text[I] = #10 then
    begin
      Inc(Line);
      Start := I + 1;
    end;
  Result := Format('line %d, column %d', [Line, Offset + 2 - Start]);
end;

function ParseProviderCatalog(const Utf8: string; out Error: string): TJson;
begin
  Error := '';
  try
    Result := TJson.Parse(Utf8);
  except
    on E: EJsonError do
    begin
      Error := 'The JSON is not valid: ' + E.Reason + ' at ' + TextPlace(Utf8, E.Offset) + '.';
      Result := nil;
      Exit;
    end;
  end;
  if not Result.IsObject or (Result.Int('format', 0) <> CatalogFormat) or (Result.Arr('providers') = nil) then
  begin
    FreeAndNil(Result);
    Error := Format('It is no provider catalog: an object with "format": %d and "providers" is expected.', [CatalogFormat]);
  end;
end;

{ a price of a model's entry; -1 when it has none }
function CatalogPrice(M: TJson; const Name: string): Double;
var
  V: TJson;
begin
  Result := -1;
  V := M.Get(Name);
  if (V <> nil) and (V.Kind = jkNumber) then Result := JsonDouble(V);
  if Result < 0 then Result := -1;
end;

{ the entry's models and default model, where it gives them; without a default of its own, one
  that is no longer listed becomes the first model }
procedure ReadModels(P: TAiProvider; E: TJson);
var
  Arr, M: TJson;
  I: Integer;
  Name: string;
  Window: Int64;
  L: TStringList;
  Info: TAiModelInfo;
begin
  Arr := E.Arr('models');
  if Arr <> nil then
  begin
    P.ClearModels;
    for I := 0 to Arr.Count - 1 do
    begin
      M := Arr.Item(I);
      if not M.IsObject then Continue;
      Name := Utf8ToIde(Trim(M.Str('id')));
      if Name = '' then Continue;
      Window := JsonInt64(M, 'window');
      if Window < 0 then Window := 0;
      P.AddModel(Name, ModelInfoOf(Window, CatalogPrice(M, 'input'), CatalogPrice(M, 'cacheRead'),
        CatalogPrice(M, 'cacheWrite'), CatalogPrice(M, 'output')));
    end;
  end;
  Name := Utf8ToIde(Trim(E.Str('defaultModel')));
  if Name <> '' then P.DefaultModel := Name
  else if (Arr <> nil) and not P.FindModel(P.DefaultModel, Info) then P.DefaultModel := '';
  if P.DefaultModel = '' then
  begin
    L := TStringList.Create;
    try
      P.ListModels(L);
      if L.Count > 0 then P.DefaultModel := L[0];
    finally
      L.Free;
    end;
  end;
end;

function IndexOfProvider(Providers: TList; const Id: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Providers.Count - 1 do
    if SameText(TAiProvider(Providers[I]).Id, Id) then
    begin
      Result := I;
      Exit;
    end;
end;

function CharsIn(const S: string; const Allowed: TSysCharSet): Boolean;
var
  I: Integer;
begin
  Result := S <> '';
  for I := 1 to Length(S) do
    if not (S[I] in Allowed) then
    begin
      Result := False;
      Exit;
    end;
end;

function ValidId(const S: string): Boolean;
begin
  Result := (Length(S) <= 32) and CharsIn(S, ['A'..'Z', 'a'..'z', '0'..'9', '-', '_']) and
    (S[1] in ['A'..'Z', 'a'..'z']);
end;

{ what an entry says of a provider: Name, Url, KeyVar, KeyRequired and - when it takes one -
  Protocol as the entry gives them, else as they are; Problem when one is not valid }
procedure ReadIdentity(E: TJson; const Id: string; TakesProtocol: Boolean; var Name, Url, Protocol,
  KeyVar: string; var KeyRequired: Boolean; out Problem: string);
begin
  Problem := '';
  Name := Utf8ToIde(Trim(E.Str('name', IdeToUtf8(Name))));
  if Name = '' then Name := Id;
  Url := TrimUrl(E.Str('baseUrl', Url));
  KeyVar := Trim(E.Str('keyVariable', KeyVar));
  KeyRequired := E.Bool('keyRequired', KeyRequired);
  if TakesProtocol then
  begin
    Protocol := Trim(E.Str('protocol', Protocol));
    if SameText(Protocol, ProtocolChat) then Protocol := ProtocolChat
    else if SameText(Protocol, ProtocolResponses) then Protocol := ProtocolResponses
    else Problem := Id + ': an unknown protocol (Chat Completions or Responses)';
  end;
  if (Problem = '') and (Url <> '') and not IsHttpUrl(Url) then
    Problem := Id + ': the base URL is not an http:// or https:// address';
  if (Problem = '') and (KeyVar <> '') and not CharsIn(KeyVar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
    Problem := Id + ': the key variable is not a name';
end;

{ a built-in provider: its models, and what the entry says of it - its protocol only when it
  speaks OpenAI's API (the others speak one of their own) }
procedure ReadBuiltin(P: TAiProvider; E: TJson; out Problem: string);
var
  Name, Url, Protocol, KeyVar: string;
  KeyRequired, TakesProtocol: Boolean;
begin
  Name := P.DisplayName;
  Url := P.DefaultBaseUrl;
  Protocol := P.DefaultProtocol;
  KeyVar := P.KeyVariable;
  KeyRequired := P.KeyRequired;
  TakesProtocol := P.BackendClass.InheritsFrom(TAiOpenAICompatible);
  ReadIdentity(E, P.Id, TakesProtocol, Name, Url, Protocol, KeyVar, KeyRequired, Problem);
  if Problem <> '' then Exit;
  P.DisplayName := Name;
  P.DefaultBaseUrl := Url;
  P.KeyVariable := KeyVar;
  P.KeyRequired := KeyRequired;
  P.DefaultProtocol := Protocol;
  ReadModels(P, E);
end;

{ the provider an entry defines; nil with Problem when it is not valid }
function DefinedProvider(E: TJson; const Id: string; out Problem: string): TAiProvider;
var
  Name, Url, Protocol, KeyVar: string;
  KeyRequired: Boolean;
begin
  Result := nil;
  Name := Id;
  Url := '';
  Protocol := ProtocolChat;
  KeyVar := '';
  KeyRequired := True;
  ReadIdentity(E, Id, True, Name, Url, Protocol, KeyVar, KeyRequired, Problem);
  if (Problem = '') and (Url = '') then Problem := Id + ': no base URL';
  if Problem <> '' then Exit;
  Result := TAiProvider.CreateDefined(TAiCustomEndpointBackend, Id, Name, Url, KeyVar, Protocol, KeyRequired);
  ReadModels(Result, E);
end;

procedure ApplyProviderCatalog(Providers: TList; Catalog: TJson; Problems: TStrings);
var
  Arr, E: TJson;
  I, K: Integer;
  Id, Problem: string;
  P: TAiProvider;
begin
  Arr := Catalog.Arr('providers');
  if Arr = nil then Exit;
  for I := 0 to Arr.Count - 1 do
  begin
    E := Arr.Item(I);
    if not E.IsObject then Continue;
    Id := Trim(E.Str('id'));
    if not ValidId(Id) then
      Problem := '"' + Utf8ToIde(Id) + '": not a valid id (a letter, then letters, digits, - and _)'
    else
    begin
      K := IndexOfProvider(Providers, Id);
      if (K >= 0) and not TAiProvider(Providers[K]).Defined then
        ReadBuiltin(TAiProvider(Providers[K]), E, Problem)
      else
      begin
        P := DefinedProvider(E, Id, Problem);
        if (P <> nil) and (K < 0) then Providers.Add(P)
        else if P <> nil then
        begin
          { not offered yet: the list is still being made }
          TObject(Providers[K]).Free;
          Providers[K] := P;
        end;
      end;
    end;
    if (Problem <> '') and (Problems <> nil) then Problems.Add(Problem);
  end;
end;

function LinkedProviderCatalog: string;
begin
  Result := LinkedResource('AIPROVIDERS');
end;

function ProviderFile: string;
begin
  Result := HarnessDataFolder + 'providers.json';
end;

function ProviderFileApplies: Boolean;
begin
  AiProviderCount;
  Result := FileApplied;
end;

{ the user's catalog in Catalog (the caller frees it): nil when there is none, or with Error when it
  is no catalog; False with Error when it could not be read (an editor saving it: to be tried
  again). Its text in any encoding the editor wrote (a BOM, UTF-16, the system code page) }
function ReadProviderFile(out Catalog: TJson; out Error: string): Boolean;
var
  Text: string;
  Encoding: TKitFileEncoding;
begin
  Catalog := nil;
  Error := '';
  Result := True;
  if not FileExists(ProviderFile) then Exit;
  try
    Text := ReadTextFile(ProviderFile, Encoding);
  except
    on E: Exception do
    begin
      Error := E.Message;
      Result := False;
      Exit;
    end;
  end;
  Catalog := ParseProviderCatalog(Text, Error);
end;

const
  { what the file the user is given says of itself: a member the reader does not read }
  FileNote = '"_comment": "The AI assistant''s providers and models. While this file is here it replaces the list ' +
    'the assistant came with, and a change applies when the file is saved; a newer version of the assistant brings ' +
    'the changes of its list into it and keeps yours. Delete it to go back to that list. ' +
    'The format: https://github.com/iznoguuud/d6studio/blob/main/source/experts/aiharness/README.md#providers-and-models",';
  { the lines of an update said at most }
  UpdateLines = 20;

function ProviderBaseFile: string;
begin
  Result := HarnessDataFolder + 'providers.base.json';
end;

function MakeProviderFile: Boolean;
var
  Text: string;
  P: Integer;
begin
  Result := not FileExists(ProviderFile);
  if not Result then Exit;
  Text := LinkedProviderCatalog;
  P := Pos('{', Text);
  if P > 0 then Insert(#13#10'  ' + FileNote, Text, P + 1);
  ForceDirectories(ExtractFilePath(ProviderFile));
  WriteFileBytes(ProviderFile, Text);
  WriteFileBytes(ProviderBaseFile, LinkedProviderCatalog);
end;

function ProviderFileUpdate: string;
begin
  Result := FileUpdate;
end;

{ ---------------------------------------------------------------- the three-way update }

function SameJson(A, B: TJson): Boolean;
begin
  if (A = nil) or (B = nil) then Result := A = B
  else Result := A.ToJson = B.ToJson;
end;

{ an entry's id: a provider's or a model's ('' when it has none) }
function EntryId(E: TJson): string;
begin
  Result := '';
  if (E <> nil) and E.IsObject then Result := Trim(E.Str('id'));
end;

{ the entry of List (an array; may be nil) with the id }
function FindEntry(List: TJson; const Id: string): TJson;
var
  I: Integer;
begin
  Result := nil;
  if (List = nil) or (Id = '') then Exit;
  for I := 0 to List.Count - 1 do
    if SameText(EntryId(List.Item(I)), Id) then
    begin
      Result := List.Item(I);
      Exit;
    end;
end;

{ the index of the entry with the id in L (TJson entries); -1 when none has it }
function EntryIndex(L: TList; const Id: string): Integer;
begin
  Result := L.Count - 1;
  while (Result >= 0) and ((Id = '') or not SameText(EntryId(TJson(L[Result])), Id)) do Dec(Result);
end;

procedure MergeEntry(Into, Base, Theirs: TJson; const Path: string; Notes: TStrings); forward;

{ a list of entries with ids (the providers, a provider's models) merged into a new array: Mine's
  entries in Mine's order - one Theirs removed gone when Mine left it as Base had it, the others
  merged -, then Theirs' new ones, each after the entry Theirs has before it. Path: the provider's
  id and a space for its models ('' for the providers, which are added only with a Base) }
function MergeList(Mine, Base, Theirs: TJson; const Path: string; Notes: TStrings): TJson;
var
  L: TList;
  I, K, At: Integer;
  M, B, T, E: TJson;
  Id: string;
begin
  { the merged entries; L owns them until they go into the result }
  L := TList.Create;
  try
    for I := 0 to Mine.Count - 1 do
    begin
      M := Mine.Item(I);
      Id := EntryId(M);
      B := FindEntry(Base, Id);
      T := FindEntry(Theirs, Id);
      if (B <> nil) and (T = nil) and SameJson(M, B) then
      begin
        Notes.Add(Path + Id + ': removed');
        Continue;
      end;
      E := M.Clone;
      L.Add(E);
      if (T <> nil) and E.IsObject then MergeEntry(E, B, T, Path + Id, Notes);
    end;
    for I := 0 to Theirs.Count - 1 do
    begin
      T := Theirs.Item(I);
      Id := EntryId(T);
      if (Id = '') or (FindEntry(Mine, Id) <> nil) then Continue;
      { one Mine removed stays removed; without a Base only a provider's models are added }
      if Base <> nil then
      begin
        if FindEntry(Base, Id) <> nil then Continue;
      end
      else if Path = '' then Continue;
      At := 0;
      for K := I - 1 downto 0 do
        if EntryIndex(L, EntryId(Theirs.Item(K))) >= 0 then
        begin
          At := EntryIndex(L, EntryId(Theirs.Item(K))) + 1;
          Break;
        end;
      L.Insert(At, T.Clone);
      Notes.Add(Path + Id + ': added');
    end;
    Result := TJson.NewArray;
    for I := 0 to L.Count - 1 do Result.Add(TJson(L[I]));
    L.Clear;
  finally
    for I := 0 to L.Count - 1 do TObject(L[I]).Free;
    L.Free;
  end;
end;

{ Into, a copy of Mine's entry, takes Theirs' changes of Base: a member whose value Mine left as Base
  had it gets Theirs' (or goes); the lists of entries are merged. Without a Base only the lists }
procedure MergeEntry(Into, Base, Theirs: TJson; const Path: string; Notes: TStrings);
var
  Names: TStringList;
  I: Integer;
  N: string;
  M, B, T: TJson;
begin
  Names := TStringList.Create;
  try
    for I := 0 to Theirs.Count - 1 do Names.Add(Theirs.Name(I));
    if Base <> nil then
      for I := 0 to Base.Count - 1 do
        if Names.IndexOf(Base.Name(I)) < 0 then Names.Add(Base.Name(I));
    for I := 0 to Names.Count - 1 do
    begin
      N := Names[I];
      if N = 'id' then Continue;
      M := Into.Get(N);
      T := Theirs.Get(N);
      B := nil;
      if Base <> nil then B := Base.Get(N);
      if (M <> nil) and M.IsArray and (T <> nil) and T.IsArray and ((B = nil) or B.IsArray) then
      begin
        if (Base = nil) or not SameJson(B, T) then
          Into.Put(N, MergeList(M, B, T, Path + ' ', Notes));
      end
      else if (Base <> nil) and not SameJson(B, T) and SameJson(M, B) then
      begin
        if T = nil then Into.Remove(N) else Into.Put(N, T.Clone);
        Notes.Add(Path + ': ' + N + ' changed');
      end;
    end;
  finally
    Names.Free;
  end;
end;

function MergeProviderCatalog(Mine, Base, Theirs: TJson; Notes: TStrings): TJson;
var
  MineList, BaseList, TheirList: TJson;
begin
  Result := Mine.Clone;
  MineList := Result.Arr('providers');
  TheirList := Theirs.Arr('providers');
  BaseList := nil;
  if Base <> nil then BaseList := Base.Arr('providers');
  if (MineList <> nil) and (TheirList <> nil) then
    Result.Put('providers', MergeList(MineList, BaseList, TheirList, '', Notes));
end;

{ a catalog as the user's file is written: indented, each model on a line of its own }
function CatalogFileText(Catalog: TJson): string;
var
  C, Providers, E, Models, Lines: TJson;
  I, K: Integer;
begin
  C := Catalog.Clone;
  try
    Providers := C.Arr('providers');
    if Providers <> nil then
      for I := 0 to Providers.Count - 1 do
      begin
        E := Providers.Item(I);
        if not E.IsObject then Continue;
        Models := E.Arr('models');
        if Models = nil then Continue;
        Lines := TJson.NewArray;
        for K := 0 to Models.Count - 1 do Lines.Add(TJson.NewRaw(Models.Item(K).ToJson));
        E.Put('models', Lines);
      end;
    Result := C.ToPrettyJson;
  finally
    C.Free;
  end;
end;

{ ProviderFile brought up to date when the linked catalog is not the one it was last brought up to
  date with (ProviderBaseFile): what changed in it ('' none). A file that cannot be read now, or is no
  catalog, is left as it is and tried again the next time }
function UpdateProviderFile: string;
var
  Linked, BaseText, Error: string;
  Mine, Base, Theirs, Merged: TJson;
  Notes: TStringList;
  I: Integer;
begin
  Result := '';
  if not FileExists(ProviderFile) then Exit;
  Linked := LinkedProviderCatalog;
  BaseText := '';
  if FileExists(ProviderBaseFile) then BaseText := ReadFileBytes(ProviderBaseFile);
  if BaseText = Linked then Exit;
  if not ReadProviderFile(Mine, Error) or (Mine = nil) then Exit;
  Base := nil;
  Theirs := nil;
  Merged := nil;
  Notes := TStringList.Create;
  try
    if BaseText <> '' then Base := ParseProviderCatalog(BaseText, Error);
    Theirs := ParseProviderCatalog(Linked, Error);
    if Theirs = nil then Exit;
    Merged := MergeProviderCatalog(Mine, Base, Theirs, Notes);
    if Notes.Count > 0 then WriteFileBytes(ProviderFile, CatalogFileText(Merged));
    WriteFileBytes(ProviderBaseFile, Linked);
    if Notes.Count = 0 then Exit;
    Result := 'The assistant came with a newer list of providers and models. Its changes were brought into ' +
      'your file, and yours were kept:';
    for I := 0 to Notes.Count - 1 do
      if I < UpdateLines then Result := Result + #13#10'- ' + Utf8ToIde(Notes[I])
      else
      begin
        Result := Result + #13#10 + Format('- and %d more', [Notes.Count - I]);
        Break;
      end;
  finally
    Notes.Free;
    Merged.Free;
    Theirs.Free;
    Base.Free;
    Mine.Free;
  end;
end;

{ AiCore's loader: the user's catalog when it can be read - brought up to date with a newer linked
  one first, what it leaves out kept to be said -, else the linked one }
procedure LoadCatalogs(Providers: TList);
var
  J: TJson;
  Error, Update: string;
  Problems: TStringList;
begin
  Update := UpdateProviderFile;
  if Update <> '' then FileUpdate := Update;
  FileStampSeen := KitFileStamp(ProviderFile);
  FileProblem := '';
  Problems := nil;
  if not ReadProviderFile(J, Error) then
  begin
    FileStampSeen := '*';
    FileProblem := 'It could not be read, and the list the assistant came with applies. ' + Error;
  end
  else if Error <> '' then
    FileProblem := 'It was not read, and the list the assistant came with applies. ' + Error;
  FileApplied := J <> nil;
  if FileApplied then Problems := TStringList.Create
  else J := ParseProviderCatalog(LinkedProviderCatalog, Error);
  try
    if J <> nil then ApplyProviderCatalog(Providers, J, Problems);
    if (Problems <> nil) and (Problems.Count > 0) then
      FileProblem := 'These entries were left out:'#13#10 + TrimRight(Problems.Text);
  finally
    Problems.Free;
    J.Free;
  end;
  { said with what is wrong with it, in the same box }
  if (Update <> '') and (FileProblem <> '') then FileProblem := Update + #13#10#13#10 + FileProblem
  else if Update <> '' then FileProblem := Update;
end;

function CheckProviderFile(out Problem: string): Boolean;
var
  Stamp: string;
  J: TJson;
  Error: string;
begin
  Problem := '';
  Result := False;
  AiProviderCount;   // the providers made, and FileStampSeen with them
  Stamp := KitFileStamp(ProviderFile);
  if Stamp <> FileStampSeen then
  begin
    { a file that cannot be read now (being saved) is tried again at the next call }
    if not ReadProviderFile(J, Error) then Exit;
    if Error <> '' then
    begin
      { this version is not read again; the providers stay as they are }
      FileStampSeen := Stamp;
      FileProblem := 'It was not read: the providers stay as they were. ' + Error;
    end
    else
    begin
      J.Free;
      ReloadAiProviders;
      AiProviderCount;
      Result := True;
    end;
  end;
  if FileProblem <> '' then
    Problem := 'Your provider file ' + ProviderFile + ':'#13#10#13#10 + FileProblem;
  FileProblem := '';
  if Result then CatalogHost.Notify;
end;

procedure WatchProviderFile;
begin
  CatalogHost.Watch;
end;

function SameEvent(A, B: TNotifyEvent): Boolean;
begin
  Result := (TMethod(A).Code = TMethod(B).Code) and (TMethod(A).Data = TMethod(B).Data);
end;

procedure AddProvidersListener(Event: TNotifyEvent);
begin
  with CatalogHost do
  begin
    SetLength(FListeners, Length(FListeners) + 1);
    FListeners[High(FListeners)] := Event;
  end;
end;

procedure RemoveProvidersListener(Event: TNotifyEvent);
var
  I, K: Integer;
begin
  if Host = nil then Exit;
  with Host do
    for I := High(FListeners) downto 0 do
      if SameEvent(FListeners[I], Event) then
      begin
        for K := I to High(FListeners) - 1 do FListeners[K] := FListeners[K + 1];
        SetLength(FListeners, Length(FListeners) - 1);
      end;
end;

{ ---------------------------------------------------------------- TCatalogHost }

destructor TCatalogHost.Destroy;
begin
  if FWnd <> 0 then
  begin
    KillTimer(FWnd, WatchTimer);
    Classes.DeallocateHWnd(FWnd);
  end;
  inherited;
end;

procedure TCatalogHost.Watch;
begin
  if FWnd <> 0 then Exit;
  FWnd := Classes.AllocateHWnd(WndProc);
  SetTimer(FWnd, WatchTimer, WatchInterval, nil);
end;

procedure TCatalogHost.WndProc(var Msg: TMessage);
var
  Problem: string;
begin
  if (Msg.Msg <> WM_TIMER) or (Msg.WParam <> WatchTimer) then
  begin
    Msg.Result := DefWindowProc(FWnd, Msg.Msg, Msg.WParam, Msg.LParam);
    Exit;
  end;
  { the box's own message loop runs the timer too }
  if FChecking then Exit;
  FChecking := True;
  try
    CheckProviderFile(Problem);
    if Problem <> '' then
      MessageBox(GetActiveWindow, PChar(Problem), 'AI Assistant', MB_OK or MB_ICONWARNING);
  finally
    FChecking := False;
  end;
end;

procedure TCatalogHost.Notify;
var
  I: Integer;
  L: TNotifyEvents;
begin
  { a copy: a listener may come or go while they are called }
  L := Copy(FListeners);
  for I := 0 to High(L) do L[I](nil);
end;

initialization
  SetAiProviderLoader(LoadCatalogs);
finalization
  SetAiProviderLoader(nil);
  FreeAndNil(Host);
end.
