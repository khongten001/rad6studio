{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit AndroidSQLite;

{ D6 Studio - Android's SQLite for Android programs: a database file opened (made when it is not there), statements run
  with their parameters, a query's rows read whole with their columns' names and kinds, a table's columns, the tables,
  transactions. ADODB's components run on it. A value is a Variant: Null, an Int64, a Double, a string, a blob as a
  string of its bytes (#0..#255, as a Delphi 7 program holds a blob in a string). }

interface

uses
  SysUtils, Classes, Variants;

type
  ESqliteError = class(Exception);

  { a column: its name, the type a table declares for it ('' a query's expression), what its values were (Kind: 0 none
    yet, 1 integer, 2 float, 3 text, 4 blob - SQLite's storage classes) }
  TSqliteColumn = class
  public
    Name: string;
    DeclType: string;
    Kind: Integer;
    NotNull: Boolean;
    PrimaryKey: Boolean;
    DefaultValue: string;
  end;

  { a query's rows: each an array of Variants, one per column }
  TSqliteRow = class
  public
    Values: array of Variant;
  end;

  TSqliteResult = class
  public
    Columns: TList;                // TSqliteColumn
    Rows: TList;                   // TSqliteRow
    constructor Create;
    destructor Destroy; override;
    function Column(I: Integer): TSqliteColumn;
    function Row(I: Integer): TSqliteRow;
  end;

  TSqliteDb = class
  private
    FDb: JObject;
    FFileName: string;
    FDepth: Integer;               // nested BeginTransaction calls
    function Db: JObject;
  public
    destructor Destroy; override;
    { the file (without a folder: in the program's own files folder), made when it is not there }
    procedure Open(const FileName: string);
    procedure Close;
    function Active: Boolean;
    { a statement that returns no rows, Params bound to its ?s in order: the rows it changed }
    function Execute(const SQL: string; const Params: array of Variant): Integer;
    { a query's columns and rows, Params put in place of its ?s as SQL literals }
    function Query(const SQL: string; const Params: array of Variant): TSqliteResult;
    { the rowid of the last row inserted }
    function LastInsertId: Int64;
    { Table's columns into Into (TSqliteColumn, the caller's) }
    procedure TableColumns(const Table: string; Into: TList);
    procedure TableNames(Into: TStrings);
    procedure BeginTransaction;
    procedure Commit;
    procedure Rollback;
    function InTransaction: Boolean;
    property FileName: string read FFileName;
  end;

{ Value as an SQL literal: NULL, a number, 'text' with its quotes doubled, a blob's X'..' (VarIsBlob) }
function SqliteLiteral(const Value: Variant): string;
{ a name quoted for SQL: "a ""b""" }
function SqliteName(const Name: string): string;
{ a TDateTime as the text SQLite's date functions take: 'YYYY-MM-DD HH:NN:SS' (a date alone without its time, a time
  alone without its date) }
function SqliteDateText(Value: TDateTime; Kind: Integer): string;
{ such a text, or a number of days (Julian, above 1721426) or of seconds since 1970 (above 1e8), as a TDateTime }
function SqliteDateValue(const Value: Variant): TDateTime;

implementation

uses
  AndroidApi;

type
  {$JAVA 'android/database/sqlite/SQLiteDatabase$CursorFactory'}
  JCursorFactory = interface
  end;

  {$JAVA 'android/database/sqlite/SQLiteStatement'}
  JSQLiteStatement = class(JObject)
  public
    procedure bindNull(Index: Integer);
    procedure bindLong(Index: Integer; Value: Int64);
    procedure bindDouble(Index: Integer; Value: Double);
    procedure bindString(Index: Integer; Value: string);
    procedure bindBlob(Index: Integer; Value: TBytes);
    function executeUpdateDelete: Integer;
    procedure close;
  end;

  {$JAVA 'android/database/sqlite/SQLiteDatabase'}
  JSQLiteDatabase = class(JObject)
  public
    class function openOrCreateDatabase(Path: string; Factory: JCursorFactory): JSQLiteDatabase;
    function rawQuery(Sql: string; Args: TJStringArray): JCursor;
    function compileStatement(Sql: string): JSQLiteStatement;
    procedure execSQL(Sql: string);
    procedure beginTransaction;
    procedure setTransactionSuccessful;
    procedure endTransaction;
    function inTransaction: Boolean;
    procedure close;
    function isOpen: Boolean;
  end;

const
  { Cursor's FIELD_TYPE_ values }
  ftNull = 0;
  ftInteger = 1;
  ftFloat = 2;
  ftString = 3;
  ftBlob = 4;

{ a blob's bytes as a string of #0..#255, and back }
function BlobText(const B: TBytes): string;
begin
  if Length(B) = 0 then Result := '' else Result := JString.Create(B, 0, Length(B), 'ISO-8859-1').toString;
end;

function TextBlob(const S: string): TBytes;
begin
  Result := JString(S).getBytes('ISO-8859-1');
end;

{ an error of SQLite's as ESqliteError with its words }
procedure Fail(E: JThrowable);
var
  S: string;
  P: Integer;
begin
  S := E.getMessage;
  { Android's text ends with the code and the statement: "no such table: x (code 1 SQLITE_ERROR): , while compiling: ..." }
  P := Pos(' (code ', S);
  if P > 0 then S := Copy(S, 1, P - 1);
  raise ESqliteError.Create(S);
end;

{ ---- TSqliteResult ---- }

constructor TSqliteResult.Create;
begin
  inherited Create;
  Columns := TList.Create;
  Rows := TList.Create;
end;

destructor TSqliteResult.Destroy;
var
  I: Integer;
begin
  for I := 0 to Columns.Count - 1 do TObject(Columns[I]).Free;
  for I := 0 to Rows.Count - 1 do TObject(Rows[I]).Free;
  Columns.Free;
  Rows.Free;
  inherited Destroy;
end;

function TSqliteResult.Column(I: Integer): TSqliteColumn;
begin
  Result := TSqliteColumn(Columns[I]);
end;

function TSqliteResult.Row(I: Integer): TSqliteRow;
begin
  Result := TSqliteRow(Rows[I]);
end;

{ ---- literals ---- }

function SqliteName(const Name: string): string;
begin
  Result := '"' + StringReplace(Name, '"', '""', [rfReplaceAll]) + '"';
end;

function SqliteDateText(Value: TDateTime; Kind: Integer): string;
begin
  case Kind of
    1: Result := FormatDateTime('yyyy"-"mm"-"dd', Value);
    2: Result := FormatDateTime('hh":"nn":"ss', Value);
  else
    Result := FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Value);
  end;
end;

function SqliteDateValue(const Value: Variant): TDateTime;
var
  S: string;
  Y, M, D, H, N, Sec: Integer;
  F: Double;
begin
  Result := 0;
  if VarIsNull(Value) or VarIsEmpty(Value) then Exit;
  if VarType(Value) = varDate then
  begin
    Result := Value;
    Exit;
  end;
  if VarIsNumeric(Value) then
  begin
    F := Value;
    if F > 1E8 then Result := F / 86400 + 25569
    else if F > 1721426 then Result := F - 2415018.5
    else Result := F;
    Exit;
  end;
  S := Trim(VarToStr(Value));
  Y := 0;
  M := 0;
  D := 0;
  H := 0;
  N := 0;
  Sec := 0;
  if (Length(S) >= 10) and (S[5] = '-') and (S[8] = '-') then
  begin
    Y := StrToIntDef(Copy(S, 1, 4), 0);
    M := StrToIntDef(Copy(S, 6, 2), 0);
    D := StrToIntDef(Copy(S, 9, 2), 0);
    Delete(S, 1, 10);
    S := Trim(StringReplace(S, 'T', ' ', []));
  end;
  if (Length(S) >= 5) and (S[3] = ':') then
  begin
    H := StrToIntDef(Copy(S, 1, 2), 0);
    N := StrToIntDef(Copy(S, 4, 2), 0);
    if (Length(S) >= 8) and (S[6] = ':') then Sec := StrToIntDef(Copy(S, 7, 2), 0);
  end;
  if (Y > 0) and (M in [1..12]) and (D in [1..31]) then Result := EncodeDate(Y, M, D);
  if (H < 24) and (N < 60) and (Sec < 60) then Result := Result + EncodeTime(H, N, Sec, 0);
end;

function SqliteLiteral(const Value: Variant): string;
var
  S: string;
  I: Integer;
const
  Hex = '0123456789ABCDEF';
begin
  case VarType(Value) of
    varEmpty, varNull: Result := 'NULL';
    varBoolean: if Value then Result := '1' else Result := '0';
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64: Result := VarToStr(Value);
    varSingle, varDouble, varCurrency:
      begin
        Result := FloatToStr(Value);
        Result := StringReplace(Result, DecimalSeparator, '.', []);
      end;
    varDate: Result := '''' + SqliteDateText(Value, 0) + '''';
  else
    S := VarToStr(Value);
    { a text with #0 in it: a blob's bytes }
    if Pos(#0, S) > 0 then
    begin
      Result := 'X''';
      for I := 1 to Length(S) do
        Result := Result + Hex[Ord(S[I]) shr 4 and 15 + 1] + Hex[Ord(S[I]) and 15 + 1];
      Result := Result + '''';
    end
    else
      Result := '''' + StringReplace(S, '''', '''''', [rfReplaceAll]) + '''';
  end;
end;

{ ---- TSqliteDb ---- }

destructor TSqliteDb.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TSqliteDb.Db: JObject;
begin
  if FDb = nil then raise ESqliteError.Create('The database is not open');
  Result := FDb;
end;

procedure TSqliteDb.Open(const FileName: string);
var
  F: string;
begin
  Close;
  F := ExpandFileName(FileName);
  ForceDirectories(ExtractFileDir(F));
  try
    FDb := JSQLiteDatabase.openOrCreateDatabase(F, nil);
  except
    on E: JThrowable do Fail(E);
  end;
  FFileName := F;
  FDepth := 0;
end;

procedure TSqliteDb.Close;
begin
  if FDb <> nil then
  begin
    while FDepth > 0 do Rollback;
    JSQLiteDatabase(FDb).close;
  end;
  FDb := nil;
end;

function TSqliteDb.Active: Boolean;
begin
  Result := FDb <> nil;
end;

function TSqliteDb.Execute(const SQL: string; const Params: array of Variant): Integer;
var
  St: JSQLiteStatement;
  I: Integer;
  V: Variant;
begin
  Result := 0;
  try
    St := JSQLiteDatabase(Db).compileStatement(SQL);
    try
      for I := 0 to High(Params) do
      begin
        V := Params[I];
        case VarType(V) of
          varEmpty, varNull: St.bindNull(I + 1);
          varBoolean: if V then St.bindLong(I + 1, 1) else St.bindLong(I + 1, 0);
          varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64: St.bindLong(I + 1, V);
          varSingle, varDouble, varCurrency: St.bindDouble(I + 1, V);
          varDate: St.bindString(I + 1, SqliteDateText(V, 0));
        else
          if Pos(#0, VarToStr(V)) > 0 then St.bindBlob(I + 1, TextBlob(VarToStr(V)))
          else St.bindString(I + 1, VarToStr(V));
        end;
      end;
      Result := St.executeUpdateDelete;
    finally
      St.close;
    end;
  except
    on E: ESqliteError do raise;
    on E: JThrowable do Fail(E);
  end;
end;

{ SQL with each ? outside quotes and comments replaced by Params' next literal }
function Bound(const SQL: string; const Params: array of Variant): string;
var
  I, N: Integer;
  Q: Char;
begin
  if Length(Params) = 0 then
  begin
    Result := SQL;
    Exit;
  end;
  Result := '';
  N := 0;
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
    end
    else if (SQL[I] = '?') and (N <= High(Params)) then
    begin
      Result := Result + SqliteLiteral(Params[N]);
      Inc(N);
    end
    else
      Result := Result + SQL[I];
    Inc(I);
  end;
end;

function TSqliteDb.Query(const SQL: string; const Params: array of Variant): TSqliteResult;
var
  C: JCursor;
  Col: TSqliteColumn;
  Row: TSqliteRow;
  I, N, K: Integer;
begin
  Result := TSqliteResult.Create;
  try
    try
      C := JSQLiteDatabase(Db).rawQuery(Bound(SQL, Params), nil);
    except
      on E: JThrowable do Fail(E);
    end;
    try
      N := C.getColumnCount;
      for I := 0 to N - 1 do
      begin
        Col := TSqliteColumn.Create;
        Col.Name := C.getColumnName(I);
        Result.Columns.Add(Col);
      end;
      while C.moveToNext do
      begin
        Row := TSqliteRow.Create;
        SetLength(Row.Values, N);
        for I := 0 to N - 1 do
        begin
          K := C.getType(I);
          case K of
            ftInteger: Row.Values[I] := C.getLong(I);
            ftFloat: Row.Values[I] := C.getDouble(I);
            ftString: Row.Values[I] := C.getString(I);
            ftBlob: Row.Values[I] := BlobText(C.getBlob(I));
          else
            Row.Values[I] := Null;
          end;
          if (K <> ftNull) and (Result.Column(I).Kind = 0) then Result.Column(I).Kind := K;
        end;
        Result.Rows.Add(Row);
      end;
    finally
      C.close;
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TSqliteDb.LastInsertId: Int64;
var
  R: TSqliteResult;
begin
  R := Query('SELECT last_insert_rowid()', []);
  try
    Result := R.Row(0).Values[0];
  finally
    R.Free;
  end;
end;

procedure TSqliteDb.TableColumns(const Table: string; Into: TList);
var
  R: TSqliteResult;
  Col: TSqliteColumn;
  I: Integer;
begin
  { PRAGMA table_info: cid, name, type, notnull, dflt_value, pk }
  R := Query('PRAGMA table_info(' + SqliteName(Table) + ')', []);
  try
    for I := 0 to R.Rows.Count - 1 do
    begin
      Col := TSqliteColumn.Create;
      Col.Name := VarToStr(R.Row(I).Values[1]);
      Col.DeclType := UpperCase(VarToStr(R.Row(I).Values[2]));
      Col.NotNull := VarToStr(R.Row(I).Values[3]) = '1';
      Col.DefaultValue := VarToStr(R.Row(I).Values[4]);
      Col.PrimaryKey := VarToStr(R.Row(I).Values[5]) <> '0';
      Into.Add(Col);
    end;
  finally
    R.Free;
  end;
end;

procedure TSqliteDb.TableNames(Into: TStrings);
var
  R: TSqliteResult;
  I: Integer;
begin
  R := Query('SELECT name FROM sqlite_master WHERE type = ''table'' AND name NOT LIKE ''sqlite_%'' ORDER BY name', []);
  try
    for I := 0 to R.Rows.Count - 1 do Into.Add(VarToStr(R.Row(I).Values[0]));
  finally
    R.Free;
  end;
end;

procedure TSqliteDb.BeginTransaction;
begin
  JSQLiteDatabase(Db).beginTransaction;
  Inc(FDepth);
end;

procedure TSqliteDb.Commit;
begin
  if FDepth = 0 then raise ESqliteError.Create('No transaction is active');
  JSQLiteDatabase(Db).setTransactionSuccessful;
  JSQLiteDatabase(Db).endTransaction;
  Dec(FDepth);
end;

procedure TSqliteDb.Rollback;
begin
  if FDepth = 0 then raise ESqliteError.Create('No transaction is active');
  JSQLiteDatabase(Db).endTransaction;
  Dec(FDepth);
end;

function TSqliteDb.InTransaction: Boolean;
begin
  Result := FDepth > 0;
end;

end.
