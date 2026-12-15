{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit ADODB;

{ D6 Studio's ADODB for Android programs: Delphi 7's ADO components on Android's SQLite. A TADOConnection's
  ConnectionString names the database file by its Data Source (Provider and the rest are left alone, so a program
  keeps the string its Windows build uses with an SQLite ODBC driver): a name without a folder is in the program's own
  files folder, made when it is not there. TADOTable, TADOQuery and TADODataSet read their rows when they open and
  write each one posted or deleted back by its rowid; a query is editable when it reads one table. Parameters
  (:name in the SQL) as Delphi 7's; master-detail through DataSource / MasterSource. The types SQLite's columns
  declare become Delphi's fields: INTEGER an Integer (INTEGER PRIMARY KEY an AutoInc), BIGINT a Largeint, REAL / FLOAT /
  DOUBLE a Float, MONEY / CURRENCY a Currency, BOOLEAN / BIT a Boolean, DATE, TIME, DATETIME / TIMESTAMP the date
  fields (kept as SQLite's texts 'YYYY-MM-DD HH:NN:SS'), VARCHAR(n) / CHAR(n) a String of n, TEXT a String of 255,
  MEMO / CLOB / LONGTEXT a Memo, BLOB a Blob, IMAGE / GRAPHIC a Graphic. }

interface

uses
  SysUtils, Classes, Variants, DB, AndroidSQLite;

type
  TConnectMode = (cmUnknown, cmRead, cmWrite, cmReadWrite, cmShareDenyRead, cmShareDenyWrite, cmShareExclusive,
    cmShareDenyNone);
  TCursorLocation = (clUseServer, clUseClient);
  TCursorType = (ctUnspecified, ctOpenForwardOnly, ctKeyset, ctDynamic, ctStatic);
  TADOLockType = (ltUnspecified, ltReadOnly, ltPessimistic, ltOptimistic, ltBatchOptimistic);
  TCommandType = (cmdUnknown, cmdText, cmdTable, cmdStoredProc, cmdFile, cmdTableDirect);
  TIsolationLevel = (ilUnspecified, ilChaos, ilReadUncommitted, ilBrowse, ilCursorStability, ilReadCommitted,
    ilRepeatableRead, ilSerializable, ilIsolated);
  TExecuteOption = (eoAsyncExecute, eoAsyncFetch, eoAsyncFetchNonBlocking, eoExecuteNoRecords);
  TExecuteOptions = set of TExecuteOption;
  TConnectOption = (coConnectUnspecified, coAsyncConnect);
  TXactAttribute = (xaCommitRetaining, xaAbortRetaining);
  TXactAttributes = set of TXactAttribute;
  TParameterDirection = (pdUnknown, pdInput, pdOutput, pdInputOutput, pdReturnValue);
  TParameterAttribute = (paSigned, paNullable, paLong);
  TParameterAttributes = set of TParameterAttribute;
  TDataType = TFieldType;
  { ADO's recordset has no counterpart: Execute's result is nil }
  _Recordset = TObject;
  TVarArrayOfVariant = array of Variant;

  TADOConnection = class;

  TParameter = class(TCollectionItem)
  private
    FName: string;
    FDataType: TDataType;
    FDirection: TParameterDirection;
    FSize, FPrecision, FNumericScale: Integer;
    FAttributes: TParameterAttributes;
    FValue: Variant;
    procedure SetValue(const Value: Variant);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    procedure LoadFromFile(const FileName: string; DataType: TDataType);
    procedure LoadFromStream(Stream: TStream; DataType: TDataType);
    property Name: string read FName write FName;
    property DataType: TDataType read FDataType write FDataType;
    property Direction: TParameterDirection read FDirection write FDirection;
    property Size: Integer read FSize write FSize;
    property Precision: Integer read FPrecision write FPrecision;
    property NumericScale: Integer read FNumericScale write FNumericScale;
    property Attributes: TParameterAttributes read FAttributes write FAttributes;
    property Value: Variant read FValue write SetValue;
  end;

  TParameters = class(TCollection)
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TParameter;
    function GetParamValue(const ParamName: string): Variant;
    procedure SetParamValue(const ParamName: string; const Value: Variant);
  public
    constructor Create(AOwner: TPersistent);
    function Add: TParameter;
    function AddParameter: TParameter;
    function CreateParameter(const Name: string; DataType: TDataType; Direction: TParameterDirection; Size: Integer;
      Value: Variant): TParameter;
    function FindParam(const Value: string): TParameter;
    function ParamByName(const Value: string): TParameter;
    { the SQL with each :name outside quotes as ?; the names in order into Names (DoCreate: parameters made for new
      ones, the others kept with their values) }
    function ParseSQL(SQL: string; DoCreate: Boolean): string;
    procedure AssignValues(Value: TParameters);
    property Items[Index: Integer]: TParameter read GetItem; default;
    property ParamValues[const ParamName: string]: Variant read GetParamValue write SetParamValue;
  end;

  TADOConnection = class(TCustomConnection)
  private
    FDb: TSqliteDb;
    FConnectionString: string;
    FDefaultDatabase: string;
    FProvider: string;
    FConnectionTimeout, FCommandTimeout: Integer;
    FCursorLocation: TCursorLocation;
    FIsolationLevel: TIsolationLevel;
    FKeepConnection: Boolean;
    FMode: TConnectMode;
    FAttributes: TXactAttributes;
    FConnectOptions: TConnectOption;
    procedure SetConnectionString(const Value: string);
  protected
    function GetConnected: Boolean; override;
    procedure DoConnect; override;
    procedure DoDisconnect; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the database file the connection string names }
    function DatabaseFile: string;
    function BeginTrans: Integer;
    procedure CommitTrans;
    procedure RollbackTrans;
    function InTransaction: Boolean;
    function Execute(const CommandText: string; ExecuteOptions: TExecuteOptions = []): _Recordset; overload;
    procedure Execute(const CommandText: string; var RecordsAffected: Integer;
      ExecuteOptions: TExecuteOptions = [eoExecuteNoRecords]); overload;
    procedure GetTableNames(List: TStrings; SystemTables: Boolean = False);
    procedure GetFieldNames(const TableName: string; List: TStrings);
    procedure GetProcedureNames(List: TStrings);
    { the connection's SQLite database (opened when it is not) }
    function Database: TSqliteDb;
    property ConnectionString: string read FConnectionString write SetConnectionString;
    property DefaultDatabase: string read FDefaultDatabase write FDefaultDatabase;
    property Provider: string read FProvider write FProvider;
    property ConnectionTimeout: Integer read FConnectionTimeout write FConnectionTimeout;
    property CommandTimeout: Integer read FCommandTimeout write FCommandTimeout;
    property CursorLocation: TCursorLocation read FCursorLocation write FCursorLocation;
    property IsolationLevel: TIsolationLevel read FIsolationLevel write FIsolationLevel;
    property KeepConnection: Boolean read FKeepConnection write FKeepConnection;
    property Mode: TConnectMode read FMode write FMode;
    property Attributes: TXactAttributes read FAttributes write FAttributes;
    property ConnectOptions: TConnectOption read FConnectOptions write FConnectOptions;
  end;

  TCustomADODataSet = class(TDataSet)
  private
    FConnection: TADOConnection;
    FOwnConnection: TADOConnection;
    FCommandText: string;
    FCommandType: TCommandType;
    FParameters: TParameters;
    FParamCheck, FPrepared, FEnableBCD: Boolean;
    FCursorLocation: TCursorLocation;
    FCursorType: TCursorType;
    FLockType: TADOLockType;
    FMaxRecords, FCacheSize, FCommandTimeout, FRecordsAffected: Integer;
    FExecuteOptions: TExecuteOptions;
    FSort, FIndexFieldNames, FMasterFields: string;
    FMasterLink: TDataLink;
    FTable: string;                // the one table the rows come from ('' none: read only)
    FTableCols: TList;             // its columns (TSqliteColumn)
    FEditable: Boolean;
    procedure SetConnection(Value: TADOConnection);
    procedure SetCommandText(const Value: string);
    procedure SetSort(const Value: string);
    procedure SetIndexFieldNames(const Value: string);
    procedure SetMasterFields(const Value: string);
    function GetMasterSource: TDataSource;
    procedure SetMasterSource(Value: TDataSource);
    function GetConnectionString: string;
    procedure SetConnectionString(const Value: string);
    procedure ClearTableCols;
    function TableColumn(const Name: string): TSqliteColumn;
    { the SQL and its parameters' values to run: the command, the master's values for a detail }
    function CommandSQL(Values: TList): string;
    function ColumnType(Col: TSqliteColumn; Res: TSqliteResult; Index: Integer; out Size: Integer): TFieldType;
    { Value as SQLite takes it for Field: a date as its text }
    function DbValue(Field: TField; const Value: Variant): Variant;
  protected
    function Db: TSqliteDb;
    procedure InternalOpen; override;
    procedure InternalClose; override;
    procedure InternalRefresh; override;
    procedure InternalPost(Row: TDataRow; Inserted: Boolean); override;
    procedure InternalDelete(Row: TDataRow); override;
    function GetCanModify: Boolean; override;
    { the table a SELECT reads alone ('' when it reads several, groups or is no SELECT) }
    function SingleTable(const SQL: string): string;
    procedure MasterChanged;
    property CommandText: string read FCommandText write SetCommandText;
    property CommandType: TCommandType read FCommandType write FCommandType;
    property MasterFields: string read FMasterFields write SetMasterFields;
    property IndexFieldNames: string read FIndexFieldNames write SetIndexFieldNames;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Requery(Options: TExecuteOptions = []);
    function Supports(CursorOptions: Integer): Boolean;
    property Connection: TADOConnection read FConnection write SetConnection;
    property ConnectionString: string read GetConnectionString write SetConnectionString;
    property Parameters: TParameters read FParameters write FParameters;
    property ParamCheck: Boolean read FParamCheck write FParamCheck;
    property Prepared: Boolean read FPrepared write FPrepared;
    property CursorLocation: TCursorLocation read FCursorLocation write FCursorLocation;
    property CursorType: TCursorType read FCursorType write FCursorType;
    property LockType: TADOLockType read FLockType write FLockType;
    property MaxRecords: Integer read FMaxRecords write FMaxRecords;
    property CacheSize: Integer read FCacheSize write FCacheSize;
    property CommandTimeout: Integer read FCommandTimeout write FCommandTimeout;
    property EnableBCD: Boolean read FEnableBCD write FEnableBCD;
    property ExecuteOptions: TExecuteOptions read FExecuteOptions write FExecuteOptions;
    property RecordsAffected: Integer read FRecordsAffected;
    { the rows' order: 'Name, Age DESC' }
    property Sort: string read FSort write SetSort;
    property DataSource: TDataSource read GetMasterSource write SetMasterSource;
  end;

  TADODataSet = class(TCustomADODataSet)
  public
    property CommandText;
    property CommandType;
    property IndexFieldNames;
    property MasterFields;
  end;

  TADOTable = class(TCustomADODataSet)
  private
    FReadOnly, FTableDirect: Boolean;
    function GetTableName: string;
    procedure SetTableName(const Value: string);
  protected
    function GetCanModify: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    property TableName: string read GetTableName write SetTableName;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property TableDirect: Boolean read FTableDirect write FTableDirect;
    property MasterSource: TDataSource read GetMasterSource write SetMasterSource;
    property MasterFields;
    property IndexFieldNames;
  end;

  TADOQuery = class(TCustomADODataSet)
  private
    FSQL: TStrings;
    FRowsAffected: Integer;
    procedure SQLChanged(Sender: TObject);
    procedure SetSQL(Value: TStrings);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the SQL run for a statement that returns no rows: the rows it changed }
    function ExecSQL: Integer;
    property SQL: TStrings read FSQL write SetSQL;
    property RowsAffected: Integer read FRowsAffected;
  end;

  TADOCommand = class(TComponent)
  private
    FConnection: TADOConnection;
    FCommandText: string;
    FCommandType: TCommandType;
    FParameters: TParameters;
    FParamCheck, FPrepared: Boolean;
    FCommandTimeout: Integer;
    FExecuteOptions: TExecuteOptions;
    procedure SetCommandText(const Value: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Execute: _Recordset; overload;
    function Execute(const Parameters: OleVariant): _Recordset; overload;
    function Execute(var RecordsAffected: Integer; const Parameters: OleVariant;
      ExecuteOptions: TExecuteOptions = []): _Recordset; overload;
    procedure Cancel;
    property Connection: TADOConnection read FConnection write FConnection;
    property CommandText: string read FCommandText write SetCommandText;
    property CommandType: TCommandType read FCommandType write FCommandType;
    property Parameters: TParameters read FParameters write FParameters;
    property ParamCheck: Boolean read FParamCheck write FParamCheck;
    property Prepared: Boolean read FPrepared write FPrepared;
    property CommandTimeout: Integer read FCommandTimeout write FCommandTimeout;
    property ExecuteOptions: TExecuteOptions read FExecuteOptions write FExecuteOptions;
  end;

{ a value of a connection string: 'Data Source' of 'Provider=x;Data Source=a.db' ('' none) }
function ConnectionStringValue(const ConnectionString, Name: string): string;

implementation

const
  { the rowid's column in a query that reads one table }
  RowIdName = '__d7rowid';
  SNoResultSet = 'CommandText does not return a result set';
  SMissingConnection = 'Missing Connection or ConnectionString';
  SMissingCommand = 'CommandText is empty';
  SDataSetReadOnly2 = 'Cannot modify a read-only dataset';

type
  { a parameter's value on its way to SQLite }
  TValueBox = class
  public
    Value: Variant;
  end;

function ConnectionStringValue(const ConnectionString, Name: string): string;
var
  S, Part: string;
  P: Integer;
begin
  Result := '';
  S := ConnectionString;
  while S <> '' do
  begin
    P := Pos(';', S);
    if P = 0 then P := Length(S) + 1;
    Part := Copy(S, 1, P - 1);
    Delete(S, 1, P);
    P := Pos('=', Part);
    if (P > 0) and SameText(Trim(Copy(Part, 1, P - 1)), Name) then
    begin
      Result := Trim(Copy(Part, P + 1, MaxInt));
      if (Length(Result) >= 2) and ((Result[1] = '"') or (Result[1] = '''')) then
        Result := Copy(Result, 2, Length(Result) - 2);
      Exit;
    end;
  end;
end;

{ ---- TParameter(s) ---- }

constructor TParameter.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FDirection := pdInput;
  FSize := -1;
  FValue := Null;
end;

function TParameter.GetDisplayName: string;
begin
  Result := FName;
end;

procedure TParameter.Assign(Source: TPersistent);
begin
  if Source is TParameter then
  begin
    FName := TParameter(Source).FName;
    FDataType := TParameter(Source).FDataType;
    FDirection := TParameter(Source).FDirection;
    FSize := TParameter(Source).FSize;
    FValue := TParameter(Source).FValue;
  end
  else
    inherited Assign(Source);
end;

procedure TParameter.SetValue(const Value: Variant);
begin
  FValue := Value;
  if FDataType = ftUnknown then
    case VarType(Value) of
      varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord: FDataType := ftInteger;
      varInt64: FDataType := ftLargeint;
      varSingle, varDouble: FDataType := ftFloat;
      varCurrency: FDataType := ftCurrency;
      varBoolean: FDataType := ftBoolean;
      varDate: FDataType := ftDateTime;
      varString, varOleStr: FDataType := ftWideString;
    end;
end;

procedure TParameter.LoadFromStream(Stream: TStream; DataType: TDataType);
var
  B: TBytes;
  S: string;
  I, N: Integer;
begin
  N := Stream.Size - Stream.Position;
  SetLength(B, N);
  if N > 0 then N := Stream.Read(B[0], N);
  S := StringOfChar(' ', N);
  for I := 0 to N - 1 do S[I + 1] := Chr(B[I]);
  FDataType := DataType;
  FValue := S;
end;

procedure TParameter.LoadFromFile(const FileName: string; DataType: TDataType);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    LoadFromStream(F, DataType);
  finally
    F.Free;
  end;
end;

constructor TParameters.Create(AOwner: TPersistent);
begin
  inherited Create(TParameter);
  FOwner := AOwner;
end;

function TParameters.GetItem(Index: Integer): TParameter;
begin
  Result := TParameter(TCollection(Self).Items[Index]);
end;

function TParameters.Add: TParameter;
begin
  Result := TParameter(TCollection(Self).Add);
end;

function TParameters.AddParameter: TParameter;
begin
  Result := Add;
end;

function TParameters.CreateParameter(const Name: string; DataType: TDataType; Direction: TParameterDirection;
  Size: Integer; Value: Variant): TParameter;
begin
  Result := Add;
  Result.Name := Name;
  Result.DataType := DataType;
  Result.Direction := Direction;
  Result.Size := Size;
  Result.Value := Value;
end;

function TParameters.FindParam(const Value: string): TParameter;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if AnsiSameText(Result.Name, Value) then Exit;
  end;
  Result := nil;
end;

function TParameters.ParamByName(const Value: string): TParameter;
begin
  Result := FindParam(Value);
  if Result = nil then
    if FOwner is TComponent then
      DatabaseErrorFmt('Parameter ''%s'' not found', [Value], TComponent(FOwner))
    else
      DatabaseErrorFmt('Parameter ''%s'' not found', [Value]);
end;

function TParameters.GetParamValue(const ParamName: string): Variant;
begin
  Result := ParamByName(ParamName).Value;
end;

procedure TParameters.SetParamValue(const ParamName: string; const Value: Variant);
begin
  ParamByName(ParamName).Value := Value;
end;

procedure TParameters.AssignValues(Value: TParameters);
var
  I: Integer;
  P: TParameter;
begin
  for I := 0 to Value.Count - 1 do
  begin
    P := FindParam(Value[I].Name);
    if P <> nil then P.Value := Value[I].Value;
  end;
end;

function TParameters.ParseSQL(SQL: string; DoCreate: Boolean): string;
var
  I, J: Integer;
  Q: Char;
  Name: string;
  Old: TParameters;
  Seen: TStringList;
  P: TParameter;
begin
  Result := '';
  Seen := TStringList.Create;
  Old := nil;
  try
    if DoCreate then
    begin
      Old := TParameters.Create(nil);
      for I := 0 to Count - 1 do Old.Add.Assign(Items[I]);
      Clear;
    end;
    I := 1;
    while I <= Length(SQL) do
    begin
      if (SQL[I] = '''') or (SQL[I] = '"') then
      begin
        Q := SQL[I];
        repeat
          Result := Result + SQL[I];
          Inc(I);
        until (I > Length(SQL)) or (SQL[I] = Q);
        if I <= Length(SQL) then Result := Result + SQL[I];
        Inc(I);
        Continue;
      end;
      if (SQL[I] = ':') and (I < Length(SQL)) and (SQL[I + 1] = ':') then
      begin
        Result := Result + '::';
        Inc(I, 2);
        Continue;
      end;
      if (SQL[I] = ':') and (I < Length(SQL)) and
        ((SQL[I + 1] = '_') or ((UpCase(SQL[I + 1]) >= 'A') and (UpCase(SQL[I + 1]) <= 'Z')) or
         ((SQL[I + 1] >= '0') and (SQL[I + 1] <= '9'))) then
      begin
        J := I + 1;
        while (J <= Length(SQL)) and ((SQL[J] = '_') or ((UpCase(SQL[J]) >= 'A') and (UpCase(SQL[J]) <= 'Z')) or
          ((SQL[J] >= '0') and (SQL[J] <= '9'))) do Inc(J);
        Name := Copy(SQL, I + 1, J - I - 1);
        Result := Result + '?';
        if DoCreate and (Seen.IndexOf(UpperCase(Name)) < 0) then
        begin
          Seen.Add(UpperCase(Name));
          P := Add;
          P.Name := Name;
          if Old.FindParam(Name) <> nil then P.Assign(Old.FindParam(Name));
        end;
        I := J;
        Continue;
      end;
      Result := Result + SQL[I];
      Inc(I);
    end;
  finally
    Seen.Free;
    Old.Free;
  end;
end;

{ the parameters' names in the order SQL uses them (a name used twice twice) }
procedure ParamOrder(const SQL: string; Names: TStrings);
var
  I, J: Integer;
  Q: Char;
begin
  I := 1;
  while I <= Length(SQL) do
  begin
    if (SQL[I] = '''') or (SQL[I] = '"') then
    begin
      Q := SQL[I];
      repeat
        Inc(I);
      until (I > Length(SQL)) or (SQL[I] = Q);
      Inc(I);
      Continue;
    end;
    if (SQL[I] = ':') and (I < Length(SQL)) and (SQL[I + 1] = ':') then
    begin
      Inc(I, 2);
      Continue;
    end;
    if (SQL[I] = ':') and (I < Length(SQL)) and ((SQL[I + 1] = '_') or
      ((UpCase(SQL[I + 1]) >= 'A') and (UpCase(SQL[I + 1]) <= 'Z')) or ((SQL[I + 1] >= '0') and (SQL[I + 1] <= '9'))) then
    begin
      J := I + 1;
      while (J <= Length(SQL)) and ((SQL[J] = '_') or ((UpCase(SQL[J]) >= 'A') and (UpCase(SQL[J]) <= 'Z')) or
        ((SQL[J] >= '0') and (SQL[J] <= '9'))) do Inc(J);
      Names.Add(Copy(SQL, I + 1, J - I - 1));
      I := J;
      Continue;
    end;
    Inc(I);
  end;
end;

{ the SQL's parameters as ?s and their values in order, from Params }
function BindParams(const SQL: string; Params: TParameters; Values: TList): string;
var
  Names: TStringList;
  I: Integer;
  Tmp: TParameters;
  P: TParameter;
  Box: TValueBox;
begin
  Names := TStringList.Create;
  Tmp := TParameters.Create(nil);
  try
    ParamOrder(SQL, Names);
    Result := Tmp.ParseSQL(SQL, False);
    for I := 0 to Names.Count - 1 do
    begin
      P := Params.FindParam(Names[I]);
      Box := TValueBox.Create;
      if P <> nil then Box.Value := P.Value else Box.Value := Null;
      Values.Add(Box);
    end;
  finally
    Names.Free;
    Tmp.Free;
  end;
end;

{ Values' boxes (TParameter) as an array of Variants, freed }
function TakeValues(Values: TList): TVarArrayOfVariant;
var
  I: Integer;
begin
  SetLength(Result, Values.Count);
  for I := 0 to Values.Count - 1 do
  begin
    Result[I] := TValueBox(Values[I]).Value;
    TObject(Values[I]).Free;
  end;
  Values.Clear;
end;

{ ---- TADOConnection ---- }

constructor TADOConnection.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDb := TSqliteDb.Create;
  FConnectionTimeout := 15;
  FCommandTimeout := 30;
  FCursorLocation := clUseClient;
  FKeepConnection := True;
  FIsolationLevel := ilCursorStability;
  LoginPrompt := True;
end;

destructor TADOConnection.Destroy;
begin
  inherited Destroy;
  FDb.Free;
end;

procedure TADOConnection.SetConnectionString(const Value: string);
begin
  if Connected then Close;
  FConnectionString := Value;
end;

function TADOConnection.DatabaseFile: string;
begin
  Result := ConnectionStringValue(FConnectionString, 'Data Source');
  if Result = '' then Result := ConnectionStringValue(FConnectionString, 'Database');
  if Result = '' then Result := ConnectionStringValue(FConnectionString, 'DBQ');
  if Result = '' then Result := FDefaultDatabase;
  { a Windows path's folder is not on the device: its file name in the program's folder }
  if (Pos('\', Result) > 0) or (Pos(':', Result) > 0) then Result := ExtractFileName(StringReplace(Result, '\', '/',
    [rfReplaceAll]));
end;

function TADOConnection.GetConnected: Boolean;
begin
  Result := FDb.Active;
end;

procedure TADOConnection.DoConnect;
var
  F: string;
begin
  F := DatabaseFile;
  if F = '' then DatabaseError(SMissingConnection, Self);
  try
    FDb.Open(F);
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
end;

procedure TADOConnection.DoDisconnect;
begin
  FDb.Close;
end;

function TADOConnection.Database: TSqliteDb;
begin
  if not Connected then Open;
  Result := FDb;
end;

function TADOConnection.BeginTrans: Integer;
begin
  Database.BeginTransaction;
  Result := 1;
end;

procedure TADOConnection.CommitTrans;
begin
  Database.Commit;
end;

procedure TADOConnection.RollbackTrans;
begin
  Database.Rollback;
end;

function TADOConnection.InTransaction: Boolean;
begin
  Result := Connected and FDb.InTransaction;
end;

function TADOConnection.Execute(const CommandText: string; ExecuteOptions: TExecuteOptions): _Recordset;
var
  N: Integer;
begin
  Execute(CommandText, N, ExecuteOptions);
  Result := nil;
end;

procedure TADOConnection.Execute(const CommandText: string; var RecordsAffected: Integer;
  ExecuteOptions: TExecuteOptions);
begin
  try
    RecordsAffected := Database.Execute(CommandText, []);
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
end;

procedure TADOConnection.GetTableNames(List: TStrings; SystemTables: Boolean);
begin
  List.Clear;
  Database.TableNames(List);
end;

procedure TADOConnection.GetFieldNames(const TableName: string; List: TStrings);
var
  L: TList;
  I: Integer;
begin
  List.Clear;
  L := TList.Create;
  try
    Database.TableColumns(TableName, L);
    for I := 0 to L.Count - 1 do
    begin
      List.Add(TSqliteColumn(L[I]).Name);
      TObject(L[I]).Free;
    end;
  finally
    L.Free;
  end;
end;

procedure TADOConnection.GetProcedureNames(List: TStrings);
begin
  List.Clear;
end;

{ ---- the master's link of a detail dataset ---- }

type
  TADOMasterLink = class(TDataLink)
  public
    Detail: TCustomADODataSet;
  protected
    procedure ActiveChanged; override;
    procedure RecordChanged(Field: TField); override;
  end;

procedure TADOMasterLink.ActiveChanged;
begin
  if Detail.Active then Detail.MasterChanged;
end;

procedure TADOMasterLink.RecordChanged(Field: TField);
begin
  { the master's record moved or was posted: the detail's rows read again for it }
  if (Field = nil) and Detail.Active and (DataSet.State = dsBrowse) then Detail.MasterChanged;
end;

{ ---- TCustomADODataSet ---- }

constructor TCustomADODataSet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FParameters := TParameters.Create(Self);
  FParamCheck := True;
  FCommandType := cmdText;
  FCursorLocation := clUseClient;
  FCursorType := ctKeyset;
  FLockType := ltOptimistic;
  FCacheSize := 1;
  FCommandTimeout := 30;
  FTableCols := TList.Create;
  FMasterLink := TADOMasterLink.Create;
  TADOMasterLink(FMasterLink).Detail := Self;
end;

destructor TCustomADODataSet.Destroy;
begin
  Close;
  SetConnection(nil);
  FMasterLink.Free;
  FParameters.Free;
  ClearTableCols;
  FTableCols.Free;
  FOwnConnection.Free;
  inherited Destroy;
end;

procedure TCustomADODataSet.SetConnection(Value: TADOConnection);
begin
  if Value = FConnection then Exit;
  if Active then Close;
  if FConnection <> nil then FConnection.UnRegisterClient(Self);
  FConnection := Value;
  if FConnection <> nil then FConnection.RegisterClient(Self);
end;

function TCustomADODataSet.GetConnectionString: string;
begin
  if FConnection <> nil then Result := FConnection.ConnectionString
  else if FOwnConnection <> nil then Result := FOwnConnection.ConnectionString
  else Result := '';
end;

procedure TCustomADODataSet.SetConnectionString(const Value: string);
begin
  if Active then Close;
  if FOwnConnection = nil then FOwnConnection := TADOConnection.Create(nil);
  FOwnConnection.ConnectionString := Value;
  SetConnection(nil);
end;

function TCustomADODataSet.Db: TSqliteDb;
begin
  if FConnection <> nil then Result := FConnection.Database
  else if FOwnConnection <> nil then Result := FOwnConnection.Database
  else
  begin
    DatabaseError(SMissingConnection, Self);
    Result := nil;
  end;
end;

procedure TCustomADODataSet.SetCommandText(const Value: string);
begin
  if Value = FCommandText then Exit;
  if Active then Close;
  FCommandText := Value;
  if FParamCheck and (FCommandType in [cmdText, cmdUnknown]) then FParameters.ParseSQL(Value, True);
end;

procedure TCustomADODataSet.SetSort(const Value: string);
begin
  FSort := Value;
  if Active then Requery;
end;

procedure TCustomADODataSet.SetIndexFieldNames(const Value: string);
begin
  FIndexFieldNames := Value;
  if Active then Requery;
end;

procedure TCustomADODataSet.SetMasterFields(const Value: string);
begin
  FMasterFields := Value;
  if Active then Requery;
end;

function TCustomADODataSet.GetMasterSource: TDataSource;
begin
  Result := FMasterLink.DataSource;
end;

procedure TCustomADODataSet.SetMasterSource(Value: TDataSource);
begin
  if (Value <> nil) and (Value.DataSet = Self) then DatabaseError('Circular datalinks are not allowed', Self);
  FMasterLink.DataSource := Value;
end;

procedure TCustomADODataSet.MasterChanged;
begin
  if not (State in [dsBrowse]) then Exit;
  Requery;
  First;
end;

procedure TCustomADODataSet.ClearTableCols;
var
  I: Integer;
begin
  for I := 0 to FTableCols.Count - 1 do TObject(FTableCols[I]).Free;
  FTableCols.Clear;
end;

function TCustomADODataSet.TableColumn(const Name: string): TSqliteColumn;
var
  I: Integer;
begin
  for I := 0 to FTableCols.Count - 1 do
  begin
    Result := TSqliteColumn(FTableCols[I]);
    if AnsiSameText(Result.Name, Name) then Exit;
  end;
  Result := nil;
end;

function TCustomADODataSet.SingleTable(const SQL: string): string;
var
  S, U, Rest: string;
  P, I: Integer;
begin
  Result := '';
  S := Trim(SQL);
  U := UpperCase(S);
  if Copy(U, 1, 7) <> 'SELECT ' then Exit;
  if (Pos(' JOIN ', U) > 0) or (Pos(' GROUP ', U) > 0) or (Pos(' UNION ', U) > 0) or (Pos('DISTINCT ', U) > 0) or
    (Pos('SELECT ', Copy(U, 8, MaxInt)) > 0) then Exit;
  P := Pos(' FROM ', U);
  if P = 0 then Exit;
  Rest := Trim(Copy(S, P + 6, MaxInt));
  I := 1;
  if (Rest <> '') and ((Rest[1] = '"') or (Rest[1] = '[') or (Rest[1] = '`')) then
  begin
    I := 2;
    while (I <= Length(Rest)) and (Rest[I] <> '"') and (Rest[I] <> ']') and (Rest[I] <> '`') do Inc(I);
    Result := Copy(Rest, 2, I - 2);
    Rest := Trim(Copy(Rest, I + 1, MaxInt));
  end
  else
  begin
    while (I <= Length(Rest)) and (Rest[I] > ' ') and (Rest[I] <> ',') and (Rest[I] <> ';') and (Rest[I] <> ')') do
      Inc(I);
    Result := Copy(Rest, 1, I - 1);
    Rest := Trim(Copy(Rest, I, MaxInt));
  end;
  { another table after a comma: a join }
  if (Rest <> '') and (Rest[1] = ',') then Result := '';
  if Pos(',', Copy(Rest, 1, Pos(' WHERE', UpperCase(' ' + Rest + ' WHERE')))) > 0 then
    if (Pos(' WHERE ', UpperCase(' ' + Rest)) = 0) and (Pos(' ORDER ', UpperCase(' ' + Rest)) = 0) then Result := '';
end;

function TCustomADODataSet.CommandSQL(Values: TList): string;
var
  T, Where, Spec, MasterField, DetailField: string;
  P1, P2: Integer;
  F: TField;
  Box: TValueBox;
begin
  if (FCommandType in [cmdTable, cmdTableDirect]) or (Self is TADOTable) then
  begin
    T := FCommandText;
    if T = '' then DatabaseError('Missing TableName property', Self);
    Result := 'SELECT * FROM ' + SqliteName(T);
    { a detail table: its IndexFieldNames' fields equal to the master's MasterFields }
    if (FMasterLink.DataSource <> nil) and (FMasterLink.DataSet <> nil) and FMasterLink.DataSet.Active and
      (FMasterFields <> '') then
    begin
      Where := '';
      P1 := 1;
      P2 := 1;
      Spec := FIndexFieldNames;
      if Spec = '' then Spec := FMasterFields;
      while P1 <= Length(FMasterFields) do
      begin
        MasterField := ExtractFieldName(FMasterFields, P1);
        DetailField := ExtractFieldName(Spec, P2);
        if DetailField = '' then DetailField := MasterField;
        if Where <> '' then Where := Where + ' AND ';
        Where := Where + SqliteName(DetailField) + ' = ?';
        F := FMasterLink.DataSet.FieldByName(MasterField);
        Box := TValueBox.Create;
        Box.Value := DbValue(F, F.Value);
        Values.Add(Box);
      end;
      Result := Result + ' WHERE ' + Where;
    end;
    Exit;
  end;
  if Trim(FCommandText) = '' then DatabaseError(SMissingCommand, Self);
  { a query's parameters: their values, a detail's from its master's fields of the same names }
  if (FMasterLink.DataSource <> nil) and (FMasterLink.DataSet <> nil) and FMasterLink.DataSet.Active then
    for P1 := 0 to FParameters.Count - 1 do
    begin
      F := FMasterLink.DataSet.FindField(FParameters[P1].Name);
      if F <> nil then FParameters[P1].FValue := DbValue(F, F.Value);
    end;
  Result := BindParams(FCommandText, FParameters, Values);
end;

function TCustomADODataSet.ColumnType(Col: TSqliteColumn; Res: TSqliteResult; Index: Integer;
  out Size: Integer): TFieldType;
var
  D: string;
  I, P, L: Integer;
  V: Variant;
begin
  Size := 0;
  D := '';
  if Col <> nil then D := UpperCase(Col.DeclType);
  if D <> '' then
  begin
    P := Pos('(', D);
    if P > 0 then Size := StrToIntDef(Trim(Copy(D, P + 1, Pos(')', D + ')') - P - 1)), 0);
    if Pos(',', IntToStr(Size)) > 0 then Size := 0;
    if (D = 'INTEGER') and Col.PrimaryKey then Result := ftAutoInc
    else if (Pos('BIGINT', D) > 0) or (Pos('INT8', D) > 0) then Result := ftLargeint
    else if (Pos('SMALLINT', D) > 0) or (Pos('TINYINT', D) > 0) then Result := ftSmallint
    else if Pos('INT', D) > 0 then Result := ftInteger
    else if (Pos('BOOL', D) > 0) or (D = 'BIT') or (Pos('LOGICAL', D) > 0) then Result := ftBoolean
    else if (Pos('MONEY', D) > 0) or (Pos('CURRENCY', D) > 0) then Result := ftCurrency
    else if (Pos('REAL', D) > 0) or (Pos('FLOA', D) > 0) or (Pos('DOUB', D) > 0) or (Pos('NUMERIC', D) > 0) or
      (Pos('DECIMAL', D) > 0) then Result := ftFloat
    else if (Pos('DATETIME', D) > 0) or (Pos('TIMESTAMP', D) > 0) then Result := ftDateTime
    else if Pos('DATE', D) > 0 then Result := ftDate
    else if Pos('TIME', D) > 0 then Result := ftTime
    else if (Pos('GUID', D) > 0) or (Pos('UNIQUEIDENTIFIER', D) > 0) then Result := ftGuid
    else if (Pos('MEMO', D) > 0) or (Pos('CLOB', D) > 0) or (Pos('LONGTEXT', D) > 0) or (Pos('LONGVARCHAR', D) > 0) then
      Result := ftMemo
    else if (Pos('IMAGE', D) > 0) or (Pos('GRAPHIC', D) > 0) or (Pos('PICTURE', D) > 0) then Result := ftGraphic
    else if Pos('BLOB', D) > 0 then Result := ftBlob
    else if (Pos('NCHAR', D) > 0) or (Pos('NVARCHAR', D) > 0) then Result := ftWideString
    else Result := ftString;
    if (Result in [ftString, ftWideString]) and (Size <= 0) then Size := 255;
    Exit;
  end;
  { an expression: by what its values are }
  case Res.Column(Index).Kind of
    1:
      begin
        Result := ftInteger;
        for I := 0 to Res.Rows.Count - 1 do
        begin
          V := Res.Row(I).Values[Index];
          if not VarIsNull(V) and ((V > 2147483647) or (V < -2147483648.0)) then Result := ftLargeint;
        end;
      end;
    2: Result := ftFloat;
    4: Result := ftBlob;
  else
    Result := ftString;
    Size := 1;
    for I := 0 to Res.Rows.Count - 1 do
    begin
      L := Length(VarToStr(Res.Row(I).Values[Index]));
      if L > Size then Size := L;
    end;
    if Size < 255 then Size := 255;
  end;
end;

procedure TCustomADODataSet.InternalOpen;
var
  Values: TList;
  SQL, Sel: string;
  Args: TVarArrayOfVariant;
  Res: TSqliteResult;
  Cols: TStringList;
  I, Key, Size, Limit: Integer;
  T: TFieldType;
  Col: TSqliteColumn;
  Row: TSqliteRow;
  Vals: array of Variant;
  U: string;
begin
  ClearTableCols;
  FTable := '';
  FEditable := False;
  Values := TList.Create;
  try
    SQL := CommandSQL(Values);
    Args := TakeValues(Values);
  finally
    Values.Free;
  end;
  U := UpperCase(Trim(SQL));
  if not ((Copy(U, 1, 6) = 'SELECT') or (Copy(U, 1, 4) = 'WITH') or (Copy(U, 1, 6) = 'PRAGMA') or
    (Copy(U, 1, 6) = 'VALUES') or (Copy(U, 1, 7) = 'EXPLAIN')) then
    DatabaseError(SNoResultSet, Self);
  { one table: its rowid read with the rows, so that a record posted or deleted is found again }
  FTable := SingleTable(SQL);
  Res := nil;
  try
    if (FTable <> '') and (FLockType <> ltReadOnly) then
    begin
      Sel := 'SELECT rowid AS ' + RowIdName + ', ' + Copy(Trim(SQL), 8, MaxInt);
      try
        Res := Db.Query(Sel, Args);
        FEditable := True;
      except
        on E: ESqliteError do Res := nil;
      end;
    end;
    if Res = nil then
      try
        Res := Db.Query(SQL, Args);
      except
        on E: ESqliteError do DatabaseError(E.Message, Self);
      end;
    if FTable <> '' then Db.TableColumns(FTable, FTableCols);
    Cols := TStringList.Create;
    try
      if FEditable then Key := 0 else Key := -1;
      for I := 0 to Res.Columns.Count - 1 do
      begin
        if I = Key then Continue;
        Col := Res.Column(I);
        T := ColumnType(TableColumn(Col.Name), Res, I, Size);
        if FieldDefs.IndexOf(Col.Name) >= 0 then Continue;
        FieldDefs.Add(Col.Name, T, Size, (TableColumn(Col.Name) <> nil) and TableColumn(Col.Name).NotNull and
          (T <> ftAutoInc));
        Cols.Add(Col.Name);
      end;
      SetColumns(Cols);
    finally
      Cols.Free;
    end;
    Limit := Res.Rows.Count;
    if (FMaxRecords > 0) and (FMaxRecords < Limit) then Limit := FMaxRecords;
    SetLength(Vals, Columns.Count);
    for I := 0 to Limit - 1 do
    begin
      Row := Res.Row(I);
      if FEditable then
      begin
        for Size := 0 to Columns.Count - 1 do Vals[Size] := Row.Values[Size + 1];
        AddRecord(Vals, Row.Values[0]);
      end
      else
      begin
        for Size := 0 to Columns.Count - 1 do Vals[Size] := Row.Values[Size];
        AddRecord(Vals, Null);
      end;
    end;
  finally
    Res.Free;
  end;
  if FIndexFieldNames <> '' then SortRecords(FIndexFieldNames);
  if FSort <> '' then SortRecords(FSort);
end;

procedure TCustomADODataSet.InternalClose;
begin
  ClearTableCols;
  FTable := '';
end;

procedure TCustomADODataSet.InternalRefresh;
begin
  FieldDefs.Clear;
  InternalOpen;
end;

procedure TCustomADODataSet.Requery(Options: TExecuteOptions);
begin
  CheckBrowseMode;
  Refresh;
end;

function TCustomADODataSet.Supports(CursorOptions: Integer): Boolean;
begin
  Result := True;
end;

function TCustomADODataSet.GetCanModify: Boolean;
begin
  Result := FEditable and (FLockType <> ltReadOnly);
end;

function TCustomADODataSet.DbValue(Field: TField; const Value: Variant): Variant;
begin
  Result := Value;
  if VarIsNull(Value) or VarIsEmpty(Value) or (Field = nil) then Exit;
  case Field.DataType of
    ftDate: Result := SqliteDateText(Field.AsDateTime, 1);
    ftTime: Result := SqliteDateText(Field.AsDateTime, 2);
    ftDateTime, ftTimeStamp: Result := SqliteDateText(Field.AsDateTime, 0);
    ftBoolean: if Value then Result := 1 else Result := 0;
  end;
end;

procedure TCustomADODataSet.InternalPost(Row: TDataRow; Inserted: Boolean);
var
  Names, Marks: string;
  Args: TVarArrayOfVariant;
  I, N: Integer;
  F: TField;
  Res: TSqliteResult;
  V: Variant;
begin
  if FTable = '' then DatabaseError(SDataSetReadOnly2, Self);
  SetLength(Args, Columns.Count + 1);
  N := 0;
  Names := '';
  Marks := '';
  for I := 0 to Columns.Count - 1 do
  begin
    if TableColumn(Columns[I]) = nil then Continue;
    F := FindField(Columns[I]);
    V := Row.Values[I];
    if F <> nil then
    begin
      { the field's text of its value: Row holds the field's values while it is the one edited }
      if F is TAutoIncField then
        if Inserted and (VarIsNull(V) or VarIsEmpty(V)) then Continue;
      V := DbValue(F, V);
    end;
    if Inserted then
    begin
      if VarIsNull(V) or VarIsEmpty(V) then Continue;
      if Names <> '' then
      begin
        Names := Names + ', ';
        Marks := Marks + ', ';
      end;
      Names := Names + SqliteName(Columns[I]);
      Marks := Marks + '?';
    end
    else
    begin
      if Names <> '' then Names := Names + ', ';
      Names := Names + SqliteName(Columns[I]) + ' = ?';
    end;
    Args[N] := V;
    Inc(N);
  end;
  try
    if Inserted then
    begin
      SetLength(Args, N);
      if Names = '' then Db.Execute('INSERT INTO ' + SqliteName(FTable) + ' DEFAULT VALUES', [])
      else Db.Execute('INSERT INTO ' + SqliteName(FTable) + ' (' + Names + ') VALUES (' + Marks + ')', Args);
      Row.Key := Db.LastInsertId;
      { the row as the database made it: its defaults and its INTEGER PRIMARY KEY }
      Res := Db.Query('SELECT * FROM ' + SqliteName(FTable) + ' WHERE rowid = ?', [Row.Key]);
      try
        if Res.Rows.Count > 0 then
          for I := 0 to Res.Columns.Count - 1 do
          begin
            N := Columns.IndexOf(Res.Column(I).Name);
            if N < 0 then Continue;
            V := Res.Row(0).Values[I];
            F := FindField(Columns[N]);
            if (F <> nil) and not (VarIsNull(V) or VarIsEmpty(V)) then V := F.Normalize(V);
            Row.Values[N] := V;
          end;
      finally
        Res.Free;
      end;
    end
    else
    begin
      if Names = '' then Exit;
      Args[N] := Row.Key;
      SetLength(Args, N + 1);
      Db.Execute('UPDATE ' + SqliteName(FTable) + ' SET ' + Names + ' WHERE rowid = ?', Args);
    end;
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
end;

procedure TCustomADODataSet.InternalDelete(Row: TDataRow);
begin
  if FTable = '' then DatabaseError(SDataSetReadOnly2, Self);
  try
    Db.Execute('DELETE FROM ' + SqliteName(FTable) + ' WHERE rowid = ?', [Row.Key]);
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
end;

{ ---- TADOTable ---- }

constructor TADOTable.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  CommandType := cmdTable;
end;

function TADOTable.GetTableName: string;
begin
  Result := CommandText;
end;

procedure TADOTable.SetTableName(const Value: string);
begin
  CommandText := Value;
end;

function TADOTable.GetCanModify: Boolean;
begin
  Result := not FReadOnly and inherited GetCanModify;
end;

{ ---- TADOQuery ---- }

constructor TADOQuery.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSQL := TStringList.Create;
  TStringList(FSQL).OnChange := SQLChanged;
end;

destructor TADOQuery.Destroy;
begin
  inherited Destroy;
  FSQL.Free;
end;

procedure TADOQuery.SQLChanged(Sender: TObject);
begin
  CommandText := FSQL.Text;
end;

procedure TADOQuery.SetSQL(Value: TStrings);
begin
  FSQL.Assign(Value);
end;

function TADOQuery.ExecSQL: Integer;
var
  Values: TList;
  SQL: string;
  Args: TVarArrayOfVariant;
begin
  Values := TList.Create;
  try
    SQL := CommandSQL(Values);
    Args := TakeValues(Values);
  finally
    Values.Free;
  end;
  try
    FRowsAffected := Db.Execute(SQL, Args);
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
  Result := FRowsAffected;
end;

{ ---- TADOCommand ---- }

constructor TADOCommand.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FParameters := TParameters.Create(Self);
  FParamCheck := True;
  FCommandType := cmdText;
  FCommandTimeout := 30;
end;

destructor TADOCommand.Destroy;
begin
  FParameters.Free;
  inherited Destroy;
end;

procedure TADOCommand.SetCommandText(const Value: string);
begin
  FCommandText := Value;
  if FParamCheck then FParameters.ParseSQL(Value, True);
end;

function TADOCommand.Execute(var RecordsAffected: Integer; const Parameters: OleVariant;
  ExecuteOptions: TExecuteOptions): _Recordset;
var
  Values: TList;
  SQL: string;
  Args: TVarArrayOfVariant;
  I: Integer;
begin
  if FConnection = nil then DatabaseError(SMissingConnection, Self);
  { the values given in order for the parameters }
  if VarIsArray(Parameters) then
    for I := 0 to FParameters.Count - 1 do
      if I <= VarArrayHighBound(Parameters, 1) then FParameters[I].Value := Parameters[I];
  Values := TList.Create;
  try
    SQL := BindParams(FCommandText, FParameters, Values);
    Args := TakeValues(Values);
  finally
    Values.Free;
  end;
  try
    RecordsAffected := FConnection.Database.Execute(SQL, Args);
  except
    on E: ESqliteError do DatabaseError(E.Message, Self);
  end;
  Result := nil;
end;

function TADOCommand.Execute(const Parameters: OleVariant): _Recordset;
var
  N: Integer;
begin
  Result := Execute(N, Parameters);
end;

function TADOCommand.Execute: _Recordset;
var
  N: Integer;
begin
  Result := Execute(N, Unassigned);
end;

procedure TADOCommand.Cancel;
begin
end;

end.
