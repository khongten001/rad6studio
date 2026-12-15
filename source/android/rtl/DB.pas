{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit DB;

{ D6 Studio's DB for Android programs: Delphi 7's TDataSet, its fields, field definitions and data sources, and the data
  links of the data-aware controls. A dataset holds its records in memory - a descendant (ADODB's) reads them from the
  database when it opens and writes each one posted or deleted back -, so it moves, filters, finds and counts without
  asking the database again. Delphi 7's states, events, messages and filter expressions; calculated and lookup fields;
  bookmarks; DisableControls. }

interface

uses
  SysUtils, Classes, Variants;

type
  EDatabaseError = class(Exception);

  TFieldType = (ftUnknown, ftString, ftSmallint, ftInteger, ftWord, ftBoolean, ftFloat, ftCurrency, ftBCD, ftDate,
    ftTime, ftDateTime, ftBytes, ftVarBytes, ftAutoInc, ftBlob, ftMemo, ftGraphic, ftFmtMemo, ftParadoxOle,
    ftDBaseOle, ftTypedBinary, ftCursor, ftFixedChar, ftWideString, ftLargeint, ftADT, ftArray, ftReference,
    ftDataSet, ftOraBlob, ftOraClob, ftVariant, ftInterface, ftIDispatch, ftGuid, ftTimeStamp, ftFMTBcd);
  TDataSetState = (dsInactive, dsBrowse, dsEdit, dsInsert, dsSetKey, dsCalcFields, dsFilter, dsNewValue, dsOldValue,
    dsCurValue, dsBlockRead, dsInternalCalc, dsOpening);
  TDataEvent = (deFieldChange, deRecordChange, deDataSetChange, deDataSetScroll, deLayoutChange, deUpdateRecord,
    deUpdateState, deCheckBrowseMode, dePropertyChange, deFieldListChange, deFocusControl, deParentScroll,
    deConnectChange, deReconcileError, deDisabledStateChange);
  TFieldKind = (fkData, fkCalculated, fkLookup, fkInternalCalc, fkAggregate);
  TLocateOption = (loCaseInsensitive, loPartialKey);
  TLocateOptions = set of TLocateOption;
  TFilterOption = (foCaseInsensitive, foNoPartialCompare);
  TFilterOptions = set of TFilterOption;
  TDataAction = (daFail, daAbort, daRetry);
  TUpdateKind = (ukModify, ukInsert, ukDelete);
  TBlobStreamMode = (bmRead, bmWrite, bmReadWrite);
  TFieldAttribute = (faHiddenCol, faReadonly, faRequired, faLink, faUnNamed, faFixed);
  TFieldAttributes = set of TFieldAttribute;
  TBookmark = Pointer;
  TBookmarkStr = string;

  TDataSet = class;
  TField = class;
  TDataSource = class;

  TFieldNotifyEvent = procedure(Sender: TField) of object;
  TFieldGetTextEvent = procedure(Sender: TField; var Text: string; DisplayText: Boolean) of object;
  TFieldSetTextEvent = procedure(Sender: TField; const Text: string) of object;
  TDataSetNotifyEvent = procedure(DataSet: TDataSet) of object;
  TDataSetErrorEvent = procedure(DataSet: TDataSet; E: EDatabaseError; var Action: TDataAction) of object;
  TFilterRecordEvent = procedure(DataSet: TDataSet; var Accept: Boolean) of object;
  TDataChangeEvent = procedure(Sender: TObject; Field: TField) of object;

  { a record: its values, one per column the dataset read (Variants: Null when empty); Key the database's (a rowid) }
  TDataRow = class
  public
    Values: array of Variant;
    Key: Variant;
    Id: Integer;                   // its dataset's number for it: a bookmark's
    function Clone: TDataRow;
  end;

  TField = class(TComponent)
  private
    FDataSet: TDataSet;
    FFieldName: string;
    FDisplayLabel: string;
    FSize: Integer;
    FFieldNo: Integer;
    FDisplayWidth: Integer;
    FFieldKind: TFieldKind;
    FVisible: Boolean;
    FReadOnly: Boolean;
    FRequired: Boolean;
    FAlignment: TAlignment;
    FKeyFields: string;
    FLookupDataSet: TDataSet;
    FLookupKeyFields: string;
    FLookupResultField: string;
    FLookupCache: Boolean;
    FEditMask: string;
    FOrigin: string;
    FDefaultExpression: string;
    FConstraintErrorMessage: string;
    FCustomConstraint: string;
    FOnChange: TFieldNotifyEvent;
    FOnValidate: TFieldNotifyEvent;
    FOnGetText: TFieldGetTextEvent;
    FOnSetText: TFieldSetTextEvent;
    procedure SetDataSet(Value: TDataSet);
    procedure SetFieldKind(Value: TFieldKind);
    function GetDisplayLabel: string;
    function GetDisplayName: string;
    function GetDisplayText: string;
    function GetText: string;
    procedure SetText(const Value: string);
    function GetIndex: Integer;
    procedure SetIndex(Value: Integer);
    function GetCalculated: Boolean;
    procedure SetCalculated(Value: Boolean);
    function GetLookup: Boolean;
    procedure SetLookup(Value: Boolean);
    function GetCanModify: Boolean;
    function GetOldValue: Variant;
    function GetDisplayWidth: Integer;
  protected
    FDataType: TFieldType;
    FDataIndex: Integer;           // a data field's column in the records (-1 none)
    FCalcIndex: Integer;           // a calculated or lookup field's place among the dataset's calculated values
    function GetAsString: string; virtual;
    function GetAsInteger: Longint; virtual;
    function GetAsFloat: Double; virtual;
    function GetAsBoolean: Boolean; virtual;
    function GetAsDateTime: TDateTime; virtual;
    function GetAsCurrency: Currency; virtual;
    function GetAsVariant: Variant; virtual;
    procedure SetAsString(const Value: string); virtual;
    procedure SetAsInteger(Value: Longint); virtual;
    procedure SetAsFloat(Value: Double); virtual;
    procedure SetAsBoolean(Value: Boolean); virtual;
    procedure SetAsDateTime(Value: TDateTime); virtual;
    procedure SetAsCurrency(Value: Currency); virtual;
    procedure SetAsVariant(const Value: Variant); virtual;
    { the text shown (DisplayText) or edited }
    procedure GetText(var Text: string; DisplayText: Boolean); virtual;
    { a value as the field holds it: an Integer field's Integer, a date field's TDateTime ... }
    function Normalize(const Value: Variant): Variant; virtual;
    function DefaultWidth: Integer; virtual;
    procedure ConvertError(const Value: string; const Kind: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    procedure Clear; virtual;
    procedure FocusControl;
    function IsNull: Boolean; virtual;
    function IsValidChar(InputChar: Char): Boolean; virtual;
    property AsString: string read GetAsString write SetAsString;
    property AsInteger: Longint read GetAsInteger write SetAsInteger;
    property AsFloat: Double read GetAsFloat write SetAsFloat;
    property AsBoolean: Boolean read GetAsBoolean write SetAsBoolean;
    property AsDateTime: TDateTime read GetAsDateTime write SetAsDateTime;
    property AsCurrency: Currency read GetAsCurrency write SetAsCurrency;
    property AsVariant: Variant read GetAsVariant write SetAsVariant;
    property Value: Variant read GetAsVariant write SetAsVariant;
    property OldValue: Variant read GetOldValue;
    property Text: string read GetText write SetText;
    property DisplayText: string read GetDisplayText;
    property DisplayName: string read GetDisplayName;
    property DataSet: TDataSet read FDataSet write SetDataSet;
    property DataType: TFieldType read FDataType;
    property FieldNo: Integer read FFieldNo;
    property Index: Integer read GetIndex write SetIndex;
    property Calculated: Boolean read GetCalculated write SetCalculated;
    property Lookup: Boolean read GetLookup write SetLookup;
    property CanModify: Boolean read GetCanModify;
    property Size: Integer read FSize write FSize;
    property FieldName: string read FFieldName write FFieldName;
    property FieldKind: TFieldKind read FFieldKind write SetFieldKind;
    property DisplayLabel: string read GetDisplayLabel write FDisplayLabel;
    property DisplayWidth: Integer read GetDisplayWidth write FDisplayWidth;
    property Visible: Boolean read FVisible write FVisible;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property Required: Boolean read FRequired write FRequired;
    property Alignment: TAlignment read FAlignment write FAlignment;
    property KeyFields: string read FKeyFields write FKeyFields;
    property LookupDataSet: TDataSet read FLookupDataSet write FLookupDataSet;
    property LookupKeyFields: string read FLookupKeyFields write FLookupKeyFields;
    property LookupResultField: string read FLookupResultField write FLookupResultField;
    property LookupCache: Boolean read FLookupCache write FLookupCache;
    property EditMask: string read FEditMask write FEditMask;
    property Origin: string read FOrigin write FOrigin;
    property DefaultExpression: string read FDefaultExpression write FDefaultExpression;
    property ConstraintErrorMessage: string read FConstraintErrorMessage write FConstraintErrorMessage;
    property CustomConstraint: string read FCustomConstraint write FCustomConstraint;
    property OnChange: TFieldNotifyEvent read FOnChange write FOnChange;
    property OnValidate: TFieldNotifyEvent read FOnValidate write FOnValidate;
    property OnGetText: TFieldGetTextEvent read FOnGetText write FOnGetText;
    property OnSetText: TFieldSetTextEvent read FOnSetText write FOnSetText;
  end;

  TFieldClass = class of TField;

  TStringField = class(TField)
  private
    FFixedChar, FTransliterate: Boolean;
  protected
    function Normalize(const Value: Variant): Variant; override;
    function DefaultWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    property FixedChar: Boolean read FFixedChar write FFixedChar;
    property Transliterate: Boolean read FTransliterate write FTransliterate;
  end;

  TWideStringField = class(TStringField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TGuidField = class(TStringField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TNumericField = class(TField)
  private
    FDisplayFormat, FEditFormat: string;
  public
    constructor Create(AOwner: TComponent); override;
    property DisplayFormat: string read FDisplayFormat write FDisplayFormat;
    property EditFormat: string read FEditFormat write FEditFormat;
  end;

  TIntegerField = class(TNumericField)
  private
    FMinValue, FMaxValue: Longint;
  protected
    function GetAsString: string; override;
    function GetAsInteger: Longint; override;
    function GetAsFloat: Double; override;
    procedure SetAsString(const Value: string); override;
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
    function DefaultWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    property MinValue: Longint read FMinValue write FMinValue;
    property MaxValue: Longint read FMaxValue write FMaxValue;
  end;

  TSmallintField = class(TIntegerField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TWordField = class(TIntegerField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TAutoIncField = class(TIntegerField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TLargeintField = class(TNumericField)
  private
    FMinValue, FMaxValue: Int64;
    function GetAsLargeInt: Int64;
    procedure SetAsLargeInt(Value: Int64);
  protected
    function GetAsString: string; override;
    function GetAsInteger: Longint; override;
    function GetAsFloat: Double; override;
    procedure SetAsString(const Value: string); override;
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
    function DefaultWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    property AsLargeInt: Int64 read GetAsLargeInt write SetAsLargeInt;
    property MinValue: Int64 read FMinValue write FMinValue;
    property MaxValue: Int64 read FMaxValue write FMaxValue;
  end;

  TFloatField = class(TNumericField)
  private
    FCurrency: Boolean;
    FPrecision: Integer;
    FMinValue, FMaxValue: Double;
  protected
    function GetAsString: string; override;
    function GetAsFloat: Double; override;
    function GetAsInteger: Longint; override;
    procedure SetAsString(const Value: string); override;
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Currency: Boolean read FCurrency write FCurrency;
    property Precision: Integer read FPrecision write FPrecision;
    property MinValue: Double read FMinValue write FMinValue;
    property MaxValue: Double read FMaxValue write FMaxValue;
  end;

  TCurrencyField = class(TFloatField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TBCDField = class(TFloatField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TFMTBCDField = class(TBCDField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TBooleanField = class(TField)
  private
    FDisplayValues: string;
    FTrueText, FFalseText: string;
    procedure SetDisplayValues(const Value: string);
  protected
    function GetAsString: string; override;
    function GetAsBoolean: Boolean; override;
    function GetAsInteger: Longint; override;
    procedure SetAsString(const Value: string); override;
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
    function DefaultWidth: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    property DisplayValues: string read FDisplayValues write SetDisplayValues;
  end;

  TDateTimeField = class(TField)
  private
    FDisplayFormat: string;
  protected
    function GetAsString: string; override;
    function GetAsDateTime: TDateTime; override;
    function GetAsFloat: Double; override;
    procedure SetAsString(const Value: string); override;
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
    function DefaultWidth: Integer; override;
    { the text of a value without a format: date and time, the date, the time }
    function PlainText(Value: TDateTime): string; virtual;
    function ParseText(const S: string): TDateTime; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    property DisplayFormat: string read FDisplayFormat write FDisplayFormat;
  end;

  TDateField = class(TDateTimeField)
  protected
    function PlainText(Value: TDateTime): string; override;
    function ParseText(const S: string): TDateTime; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TTimeField = class(TDateTimeField)
  protected
    function PlainText(Value: TDateTime): string; override;
    function ParseText(const S: string): TDateTime; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TSQLTimeStampField = class(TDateTimeField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  { a blob: its bytes as a string of #0..#255 }
  TBlobField = class(TField)
  private
    FBlobType: TFieldType;
    FModified, FTransliterate: Boolean;
    function GetBlobSize: Integer;
  protected
    procedure GetText(var Text: string; DisplayText: Boolean); override;
    function Normalize(const Value: Variant): Variant; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure LoadFromStream(Stream: TStream);
    procedure SaveToStream(Stream: TStream);
    procedure LoadFromFile(const FileName: string);
    procedure SaveToFile(const FileName: string);
    property BlobSize: Integer read GetBlobSize;
    property BlobType: TFieldType read FBlobType write FBlobType;
    property Modified: Boolean read FModified write FModified;
    property Transliterate: Boolean read FTransliterate write FTransliterate;
  end;

  TMemoField = class(TBlobField)
  protected
    procedure GetText(var Text: string; DisplayText: Boolean); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TGraphicField = class(TBlobField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TBytesField = class(TBlobField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TVarBytesField = class(TBytesField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TVariantField = class(TField)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TFields = class(TObject)
  private
    FList: TList;
    FDataSet: TDataSet;
    function GetCount: Integer;
    function GetField(Index: Integer): TField;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    procedure Add(Field: TField);
    procedure Remove(Field: TField);
    procedure Clear;
    function IndexOf(Field: TField): Integer;
    function FindField(const FieldName: string): TField;
    function FieldByName(const FieldName: string): TField;
    function FieldByNumber(FieldNo: Integer): TField;
    procedure GetFieldNames(List: TStrings);
    property Count: Integer read GetCount;
    property DataSet: TDataSet read FDataSet;
    property Fields[Index: Integer]: TField read GetField; default;
  end;

  TFieldDef = class(TCollectionItem)
  private
    FName: string;
    FDataType: TFieldType;
    FSize, FPrecision: Integer;
    FAttributes: TFieldAttributes;
    function GetRequired: Boolean;
    procedure SetRequired(Value: Boolean);
    function GetFieldClass: TFieldClass;
  protected
    function GetDisplayName: string; override;
  public
    { a field of the definition, owned by Owner, in DataSet }
    function CreateField(Owner: TComponent): TField;
    property FieldClass: TFieldClass read GetFieldClass;
    property Name: string read FName write FName;
    property DataType: TFieldType read FDataType write FDataType;
    property Size: Integer read FSize write FSize;
    property Precision: Integer read FPrecision write FPrecision;
    property Attributes: TFieldAttributes read FAttributes write FAttributes;
    property Required: Boolean read GetRequired write SetRequired;
  end;

  TFieldDefs = class(TCollection)
  private
    FDataSet: TDataSet;
    function GetItem(Index: Integer): TFieldDef;
  public
    constructor Create(ADataSet: TDataSet);
    function AddFieldDef: TFieldDef;
    procedure Add(const Name: string; DataType: TFieldType; Size: Integer = 0; Required: Boolean = False);
    function Find(const Name: string): TFieldDef;
    function IndexOf(const AName: string): Integer;
    procedure Update;
    property Items[Index: Integer]: TFieldDef read GetItem; default;
    property DataSet: TDataSet read FDataSet;
  end;

  TDataSet = class(TComponent)
  private
    FFields: TFields;
    FFieldDefs: TFieldDefs;
    FDataSources: TList;
    FState: TDataSetState;
    FRows: TList;                  // TDataRow: every record, in the database's order (or the sort's)
    FView: TList;                  // the records shown: those the filter accepts
    FCur: Integer;                 // the current record's place in FView (-1: none)
    FBof, FEof: Boolean;
    FEditRow: TDataRow;            // the record edited or inserted (a copy, or a new one)
    FOldRow: TDataRow;             // the record before the edit (OldValue)
    FInsertAt: Integer;
    FNextId: Integer;
    FColumns: TStringList;         // the records' columns, as the descendant read them
    FCalcValues: array of Variant;
    FCalcRow: TDataRow;            // the record FCalcValues are of
    FCalcCount: Integer;
    FFilterRow: TDataRow;          // a record a filter or a search reads (nil: the current one)
    FCalculating: Boolean;
    FDisableCount: Integer;
    FPending: Boolean;             // events held back by DisableControls
    FModified: Boolean;
    FDefaultFields: Boolean;
    FStreamedActive: Boolean;
    FFilter: string;
    FFiltered: Boolean;
    FFilterOptions: TFilterOptions;
    FAutoCalcFields: Boolean;
    FBeforeOpen, FAfterOpen, FBeforeClose, FAfterClose: TDataSetNotifyEvent;
    FBeforeInsert, FAfterInsert, FBeforeEdit, FAfterEdit, FBeforePost, FAfterPost: TDataSetNotifyEvent;
    FBeforeCancel, FAfterCancel, FBeforeDelete, FAfterDelete: TDataSetNotifyEvent;
    FBeforeScroll, FAfterScroll, FBeforeRefresh, FAfterRefresh: TDataSetNotifyEvent;
    FOnNewRecord, FOnCalcFields: TDataSetNotifyEvent;
    FOnPostError, FOnDeleteError, FOnEditError: TDataSetErrorEvent;
    FOnFilterRecord: TFilterRecordEvent;
    function GetActive: Boolean;
    function GetFieldCount: Integer;
    function GetRecordCount: Integer;
    function GetRecNo: Integer;
    procedure SetRecNo(Value: Integer);
    function GetBookmarkStr: TBookmarkStr;
    procedure SetBookmarkStr(const Value: TBookmarkStr);
    function GetFieldValue(const FieldName: string): Variant;
    procedure SetFieldValue(const FieldName: string; const Value: Variant);
    procedure SetFilterText(const Value: string);
    procedure SetFiltered(Value: Boolean);
    procedure SetFilterOptions(Value: TFilterOptions);
    procedure SetOnFilterRecord(Value: TFilterRecordEvent);
    function GetCanModifyPublic: Boolean;
    function ActiveRow: TDataRow;
    function ViewRow(I: Integer): TDataRow;
    procedure BuildView;
    function Accepts(Row: TDataRow): Boolean;
    procedure EnsureCalc(Row: TDataRow);
    procedure MoveTo(Index: Integer);
    procedure CheckRequired;
    procedure FinishEdit;
    procedure DoError(Event: TDataSetErrorEvent; E: EDatabaseError; var Retry: Boolean);
    { the record Values are, by a field list 'A;B' and one value or a variant array of them }
    function Matches(Row: TDataRow; Fields: TList; const Values: Variant; Options: TLocateOptions): Boolean;
    function FieldList(const Names: string): TList;
  protected
    { the descendant's: open - the field definitions and the records (AddRecord) -, close, write a record posted (Inserted:
      a new one; its Key set), delete one }
    procedure InternalOpen; virtual;
    procedure InternalClose; virtual;
    procedure InternalPost(Row: TDataRow; Inserted: Boolean); virtual;
    procedure InternalDelete(Row: TDataRow); virtual;
    procedure InternalRefresh; virtual;
    function GetCanModify: Boolean; virtual;
    procedure SetActive(Value: Boolean); virtual;
    procedure Loaded; override;
    procedure DataEvent(Event: TDataEvent; Info: Integer); virtual;
    procedure SetState(Value: TDataSetState);
    { a new record of Values (one per column of Columns) added at the end; its Key }
    function AddRecord(const Values: array of Variant; const Key: Variant): TDataRow;
    { the columns the records hold: set by the descendant before it adds them }
    procedure SetColumns(Names: TStrings);
    procedure ClearRecords;
    { the records sorted by the fields 'A;B DESC' ... (a field name, ASC or DESC) }
    procedure SortRecords(const Spec: string);
    procedure CreateFields; virtual;
    procedure DestroyFields; virtual;
    procedure BindFields(Binding: Boolean);
    procedure CalculateFields;
    procedure CheckActive;
    procedure CheckInactive;
    procedure DoAfterScroll;
    procedure DoBeforeScroll;
    property Rows: TList read FRows;
    property Columns: TStringList read FColumns;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    procedure First;
    procedure Last;
    procedure Next;
    procedure Prior;
    function MoveBy(Distance: Integer): Integer;
    procedure Edit;
    procedure Insert;
    procedure Append;
    procedure Post; virtual;
    procedure Cancel; virtual;
    procedure Delete;
    procedure Refresh;
    procedure CheckBrowseMode;
    procedure UpdateRecord;
    procedure ClearFields;
    procedure AppendRecord(const Values: array of const);
    procedure InsertRecord(const Values: array of const);
    procedure SetFields(const Values: array of const);
    function FieldByName(const FieldName: string): TField;
    function FindField(const FieldName: string): TField;
    procedure GetFieldNames(List: TStrings);
    function IsEmpty: Boolean;
    function Locate(const KeyFields: string; const KeyValues: Variant; Options: TLocateOptions): Boolean; virtual;
    function Lookup(const KeyFields: string; const KeyValues: Variant; const ResultFields: string): Variant; virtual;
    function GetBookmark: TBookmark;
    function GotoBookmarkPtr(Bookmark: TBookmark): Boolean;
    procedure GotoBookmark(Bookmark: TBookmark);
    procedure FreeBookmark(Bookmark: TBookmark);
    function BookmarkValid(Bookmark: TBookmark): Boolean;
    function CompareBookmarks(Bookmark1, Bookmark2: TBookmark): Integer;
    procedure DisableControls;
    procedure EnableControls;
    function ControlsDisabled: Boolean;
    function IsLinkedTo(DataSource: TDataSource): Boolean;
    { the value a field has in the record shown or edited (Null none), and setting it while editing }
    function GetFieldData(Field: TField): Variant;
    procedure SetFieldData(Field: TField; const Value: Variant);
    property Active: Boolean read GetActive write SetActive;
    property State: TDataSetState read FState;
    property Fields: TFields read FFields;
    property FieldCount: Integer read GetFieldCount;
    property FieldDefs: TFieldDefs read FFieldDefs;
    property FieldValues[const FieldName: string]: Variant read GetFieldValue write SetFieldValue; default;
    property Bof: Boolean read FBof;
    property Eof: Boolean read FEof;
    property RecordCount: Integer read GetRecordCount;
    property RecNo: Integer read GetRecNo write SetRecNo;
    property Bookmark: TBookmarkStr read GetBookmarkStr write SetBookmarkStr;
    property Modified: Boolean read FModified;
    property CanModify: Boolean read GetCanModifyPublic;
    property DefaultFields: Boolean read FDefaultFields;
    property Filter: string read FFilter write SetFilterText;
    property Filtered: Boolean read FFiltered write SetFiltered;
    property FilterOptions: TFilterOptions read FFilterOptions write SetFilterOptions;
    property AutoCalcFields: Boolean read FAutoCalcFields write FAutoCalcFields;
    property BeforeOpen: TDataSetNotifyEvent read FBeforeOpen write FBeforeOpen;
    property AfterOpen: TDataSetNotifyEvent read FAfterOpen write FAfterOpen;
    property BeforeClose: TDataSetNotifyEvent read FBeforeClose write FBeforeClose;
    property AfterClose: TDataSetNotifyEvent read FAfterClose write FAfterClose;
    property BeforeInsert: TDataSetNotifyEvent read FBeforeInsert write FBeforeInsert;
    property AfterInsert: TDataSetNotifyEvent read FAfterInsert write FAfterInsert;
    property BeforeEdit: TDataSetNotifyEvent read FBeforeEdit write FBeforeEdit;
    property AfterEdit: TDataSetNotifyEvent read FAfterEdit write FAfterEdit;
    property BeforePost: TDataSetNotifyEvent read FBeforePost write FBeforePost;
    property AfterPost: TDataSetNotifyEvent read FAfterPost write FAfterPost;
    property BeforeCancel: TDataSetNotifyEvent read FBeforeCancel write FBeforeCancel;
    property AfterCancel: TDataSetNotifyEvent read FAfterCancel write FAfterCancel;
    property BeforeDelete: TDataSetNotifyEvent read FBeforeDelete write FBeforeDelete;
    property AfterDelete: TDataSetNotifyEvent read FAfterDelete write FAfterDelete;
    property BeforeScroll: TDataSetNotifyEvent read FBeforeScroll write FBeforeScroll;
    property AfterScroll: TDataSetNotifyEvent read FAfterScroll write FAfterScroll;
    property BeforeRefresh: TDataSetNotifyEvent read FBeforeRefresh write FBeforeRefresh;
    property AfterRefresh: TDataSetNotifyEvent read FAfterRefresh write FAfterRefresh;
    property OnNewRecord: TDataSetNotifyEvent read FOnNewRecord write FOnNewRecord;
    property OnCalcFields: TDataSetNotifyEvent read FOnCalcFields write FOnCalcFields;
    property OnPostError: TDataSetErrorEvent read FOnPostError write FOnPostError;
    property OnDeleteError: TDataSetErrorEvent read FOnDeleteError write FOnDeleteError;
    property OnEditError: TDataSetErrorEvent read FOnEditError write FOnEditError;
    property OnFilterRecord: TFilterRecordEvent read FOnFilterRecord write SetOnFilterRecord;
  end;

  TDataLink = class(TPersistent)
  private
    FDataSource: TDataSource;
    FActive, FEditing, FReadOnly, FDataSourceFixed: Boolean;
    FBufferCount: Integer;
    procedure SetDataSource(Value: TDataSource);
    procedure SetReadOnly(Value: Boolean);
    function GetDataSet: TDataSet;
    function GetActiveRecord: Integer;
    procedure SetActiveRecord(Value: Integer);
    function GetRecordCount: Integer;
    procedure UpdateState;
  protected
    procedure ActiveChanged; virtual;
    procedure CheckBrowseMode; virtual;
    procedure DataSetChanged; virtual;
    procedure DataSetScrolled(Distance: Integer); virtual;
    procedure EditingChanged; virtual;
    procedure FocusControl(Field: TField); virtual;
    procedure LayoutChanged; virtual;
    procedure RecordChanged(Field: TField); virtual;
    procedure UpdateData; virtual;
  public
    constructor Create;
    destructor Destroy; override;
    function Edit: Boolean;
    procedure UpdateRecord;
    { the dataset's event to the link (TDataSource's) }
    procedure DataEvent(Event: TDataEvent; Info: Integer);
    property Active: Boolean read FActive;
    { as the VCL's: the record the fields read - set to draw another record's values (a grid's rows), set back after }
    property ActiveRecord: Integer read GetActiveRecord write SetActiveRecord;
    property BufferCount: Integer read FBufferCount write FBufferCount;
    property DataSet: TDataSet read GetDataSet;
    property DataSource: TDataSource read FDataSource write SetDataSource;
    property DataSourceFixed: Boolean read FDataSourceFixed write FDataSourceFixed;
    property Editing: Boolean read FEditing;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property RecordCount: Integer read GetRecordCount;
  end;

  TDataSource = class(TComponent)
  private
    FDataSet: TDataSet;
    FDataLinks: TList;
    FEnabled, FAutoEdit: Boolean;
    FState: TDataSetState;
    FOnStateChange: TNotifyEvent;
    FOnDataChange: TDataChangeEvent;
    FOnUpdateData: TNotifyEvent;
    procedure SetDataSet(Value: TDataSet);
    procedure SetEnabled(Value: Boolean);
    function GetState: TDataSetState;
  protected
    procedure DataEvent(Event: TDataEvent; Info: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Edit;
    function IsLinkedTo(DataSet: TDataSet): Boolean;
    property State: TDataSetState read GetState;
    property AutoEdit: Boolean read FAutoEdit write FAutoEdit;
    property DataSet: TDataSet read FDataSet write SetDataSet;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property OnStateChange: TNotifyEvent read FOnStateChange write FOnStateChange;
    property OnDataChange: TDataChangeEvent read FOnDataChange write FOnDataChange;
    property OnUpdateData: TNotifyEvent read FOnUpdateData write FOnUpdateData;
  end;

  TLoginEvent = procedure(Sender: TObject; Username, Password: string) of object;
  TConnectChangeEvent = procedure(Sender: TObject; Connecting: Boolean) of object;

  { a connection to a database, its datasets' (ADODB's TADOConnection) }
  TCustomConnection = class(TComponent)
  private
    FDataSets: TList;
    FStreamedConnected, FLoginPrompt: Boolean;
    FAfterConnect, FAfterDisconnect, FBeforeConnect, FBeforeDisconnect: TNotifyEvent;
    FOnLogin: TLoginEvent;
    function GetDataSet(Index: Integer): TDataSet;
    function GetDataSetCount: Integer;
  protected
    function GetConnected: Boolean; virtual;
    procedure SetConnected(Value: Boolean); virtual;
    procedure DoConnect; virtual;
    procedure DoDisconnect; virtual;
    procedure Loaded; override;
    procedure RegisterClient(Client: TObject); virtual;
    procedure UnRegisterClient(Client: TObject); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open; virtual;
    procedure Close;
    property Connected: Boolean read GetConnected write SetConnected;
    property DataSets[Index: Integer]: TDataSet read GetDataSet;
    property DataSetCount: Integer read GetDataSetCount;
    property LoginPrompt: Boolean read FLoginPrompt write FLoginPrompt;
    property AfterConnect: TNotifyEvent read FAfterConnect write FAfterConnect;
    property BeforeConnect: TNotifyEvent read FBeforeConnect write FBeforeConnect;
    property AfterDisconnect: TNotifyEvent read FAfterDisconnect write FAfterDisconnect;
    property BeforeDisconnect: TNotifyEvent read FBeforeDisconnect write FBeforeDisconnect;
    property OnLogin: TLoginEvent read FOnLogin write FOnLogin;
  end;

const
  dsEditModes = [dsEdit, dsInsert, dsSetKey];
  dsWriteModes = [dsEdit, dsInsert, dsSetKey, dsCalcFields, dsFilter, dsNewValue, dsInternalCalc];
  ObjectFieldTypes = [ftADT, ftArray, ftReference, ftDataSet];
  dsMaxStringSize = 8192;

{ an EDatabaseError, its message after Component's name ('ADOTable1: ...') when one is given }
procedure DatabaseError(const Message: string; Component: TComponent = nil);
procedure DatabaseErrorFmt(const Message: string; const Args: array of const; Component: TComponent = nil);
{ the field class of a field type (TStringField ...) }
function DefaultFieldClass(DataType: TFieldType): TFieldClass;
{ Delphi 7's text of a field type ('String', 'Integer' ...) }
function FieldTypeName(DataType: TFieldType): string;
{ a name of a list 'A;B;C' from Pos on, Pos moved past its ';' }
function ExtractFieldName(const Fields: string; var Pos: Integer): string;

implementation

const
  SDataSetClosed = 'Cannot perform this operation on a closed dataset';
  SDataSetOpen = 'Cannot perform this operation on an open dataset';
  SNotEditing = 'Dataset not in edit or insert mode';
  SDataSetReadOnly = 'Cannot modify a read-only dataset';
  SDataSetEmpty = 'Cannot perform this operation on an empty dataset';
  SFieldNotFound = 'Field ''%s'' not found';
  SFieldRequired = 'Field ''%s'' must have a value';
  SFieldReadOnly = 'Field ''%s'' cannot be modified';
  SInvalidIntegerValue = '''%s'' is not a valid integer value for field ''%s''';
  SInvalidFloatValue = '''%s'' is not a valid floating point value for field ''%s''';
  SInvalidBoolValue = '''%s'' is not a valid boolean value for field ''%s''';
  SInvalidDateValue = '''%s'' is not a valid date and time for field ''%s''';
  SFieldOutOfRange = 'Value of field ''%s'' is out of range';
  SFieldTypeMismatch = 'Type mismatch for field ''%s'', expecting: %s actual: %s';
  SInvalidFieldKind = 'Invalid FieldKind';
  SFilterExpression = 'Filter expression incorrectly terminated';
  SFilterField = 'Field ''%s'' not found';
  SBadFieldName = 'Invalid field name ''%s''';
  SDuplicateFieldName = 'Duplicate field name ''%s''';
  SCircularDataLink = 'Circular datalinks are not allowed';

procedure DatabaseError(const Message: string; Component: TComponent);
begin
  if (Component <> nil) and (Component.Name <> '') then
    raise EDatabaseError.Create(Component.Name + ': ' + Message)
  else
    raise EDatabaseError.Create(Message);
end;

procedure DatabaseErrorFmt(const Message: string; const Args: array of const; Component: TComponent);
begin
  DatabaseError(Format(Message, Args), Component);
end;

function ExtractFieldName(const Fields: string; var Pos: Integer): string;
var
  I: Integer;
begin
  I := Pos;
  while (I <= Length(Fields)) and (Fields[I] <> ';') do Inc(I);
  Result := Trim(Copy(Fields, Pos, I - Pos));
  if (I <= Length(Fields)) and (Fields[I] = ';') then Inc(I);
  Pos := I;
end;

function DefaultFieldClass(DataType: TFieldType): TFieldClass;
begin
  case DataType of
    ftString, ftFixedChar: Result := TStringField;
    ftWideString: Result := TWideStringField;
    ftGuid: Result := TGuidField;
    ftSmallint: Result := TSmallintField;
    ftInteger: Result := TIntegerField;
    ftWord: Result := TWordField;
    ftAutoInc: Result := TAutoIncField;
    ftLargeint: Result := TLargeintField;
    ftBoolean: Result := TBooleanField;
    ftFloat: Result := TFloatField;
    ftCurrency: Result := TCurrencyField;
    ftBCD: Result := TBCDField;
    ftFMTBcd: Result := TFMTBCDField;
    ftDate: Result := TDateField;
    ftTime: Result := TTimeField;
    ftDateTime: Result := TDateTimeField;
    ftTimeStamp: Result := TSQLTimeStampField;
    ftBytes: Result := TBytesField;
    ftVarBytes: Result := TVarBytesField;
    ftMemo, ftFmtMemo, ftOraClob: Result := TMemoField;
    ftGraphic: Result := TGraphicField;
    ftBlob, ftTypedBinary, ftParadoxOle, ftDBaseOle, ftOraBlob: Result := TBlobField;
    ftVariant: Result := TVariantField;
  else
    Result := nil;
  end;
end;

function FieldTypeName(DataType: TFieldType): string;
const
  Names: array[TFieldType] of string = ('Unknown', 'String', 'SmallInt', 'Integer', 'Word', 'Boolean', 'Float',
    'Currency', 'BCD', 'Date', 'Time', 'DateTime', 'Bytes', 'VarBytes', 'AutoInc', 'Blob', 'Memo', 'Graphic',
    'FmtMemo', 'ParadoxOle', 'DBaseOle', 'TypedBinary', 'Cursor', 'FixedChar', 'WideString', 'Largeint', 'ADT',
    'Array', 'Reference', 'DataSet', 'OraBlob', 'OraClob', 'Variant', 'Interface', 'IDispatch', 'Guid', 'TimeStamp',
    'FMTBcd');
begin
  Result := Names[DataType];
end;

{ an ISO 8601 text - a database's: 'yyyy-mm-dd', 'yyyy-mm-dd hh:nn[:ss]' (or a T between), 'hh:nn[:ss]' - as a TDateTime }
function IsoDateTime(const S: string; out Value: TDateTime): Boolean;
var
  T: string;
  D, Tm: TDateTime;
begin
  Result := False;
  Value := 0;
  T := Trim(S);
  D := 0;
  if (Length(T) >= 10) and (T[5] = '-') and (T[8] = '-') then
  begin
    if not TryEncodeDate(StrToIntDef(Copy(T, 1, 4), 0), StrToIntDef(Copy(T, 6, 2), 0), StrToIntDef(Copy(T, 9, 2), 0),
      D) then Exit;
    T := Trim(Copy(T, 12, MaxInt));
  end
  else if not ((Length(T) >= 5) and (T[3] = ':')) then Exit;
  Tm := 0;
  if T <> '' then
  begin
    if (Length(T) < 5) or (T[3] <> ':') then Exit;
    if not TryEncodeTime(StrToIntDef(Copy(T, 1, 2), 99), StrToIntDef(Copy(T, 4, 2), 99),
      StrToIntDef(Copy(T, 7, 2), 0), 0, Tm) then Exit;
  end;
  Value := D + Tm;
  Result := True;
end;

{ ---- TDataRow ---- }

function TDataRow.Clone: TDataRow;
var
  I: Integer;
begin
  Result := TDataRow.Create;
  SetLength(Result.Values, Length(Values));
  for I := 0 to High(Values) do Result.Values[I] := Values[I];
  Result.Key := Key;
  Result.Id := Id;
end;

{ ---- TField ---- }

constructor TField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FVisible := True;
  FDataIndex := -1;
  FCalcIndex := -1;
  FAlignment := taLeftJustify;
  FDataType := ftUnknown;
end;

destructor TField.Destroy;
begin
  if FDataSet <> nil then FDataSet.FFields.Remove(Self);
  inherited Destroy;
end;

procedure TField.Assign(Source: TPersistent);
begin
  if Source is TField then Value := TField(Source).Value else inherited Assign(Source);
end;

procedure TField.SetDataSet(Value: TDataSet);
begin
  if Value = FDataSet then Exit;
  if (Value <> nil) and Value.Active and (Value.FState <> dsOpening) then DatabaseError(SDataSetOpen, Value);
  if FDataSet <> nil then FDataSet.FFields.Remove(Self);
  FDataSet := Value;
  if Value <> nil then Value.FFields.Add(Self);
end;

procedure TField.SetFieldKind(Value: TFieldKind);
begin
  FFieldKind := Value;
end;

function TField.GetDisplayLabel: string;
begin
  if FDisplayLabel <> '' then Result := FDisplayLabel else Result := FFieldName;
end;

function TField.GetDisplayName: string;
begin
  Result := GetDisplayLabel;
end;

function TField.DefaultWidth: Integer;
begin
  Result := 10;
end;

function TField.GetDisplayWidth: Integer;
begin
  if FDisplayWidth > 0 then Result := FDisplayWidth else Result := DefaultWidth;
end;

function TField.GetIndex: Integer;
begin
  if FDataSet = nil then Result := -1 else Result := FDataSet.FFields.IndexOf(Self);
end;

procedure TField.SetIndex(Value: Integer);
var
  L: TList;
begin
  if FDataSet = nil then Exit;
  L := FDataSet.FFields.FList;
  if (Value < 0) or (Value >= L.Count) then Exit;
  L.Remove(Self);
  L.Insert(Value, Self);
  FDataSet.DataEvent(deLayoutChange, 0);
end;

function TField.GetCalculated: Boolean;
begin
  Result := FFieldKind = fkCalculated;
end;

procedure TField.SetCalculated(Value: Boolean);
begin
  if Value then FFieldKind := fkCalculated else if FFieldKind = fkCalculated then FFieldKind := fkData;
end;

procedure TField.SetLookup(Value: Boolean);
begin
  if Value then FFieldKind := fkLookup else if FFieldKind = fkLookup then FFieldKind := fkData;
end;

function TField.GetLookup: Boolean;
begin
  Result := FFieldKind = fkLookup;
end;

function TField.GetCanModify: Boolean;
begin
  Result := not FReadOnly and (FFieldKind = fkData) and (FDataSet <> nil) and FDataSet.CanModify;
end;

function TField.GetOldValue: Variant;
begin
  if (FDataSet <> nil) and (FDataSet.FOldRow <> nil) and (FDataIndex >= 0) then
    Result := FDataSet.FOldRow.Values[FDataIndex]
  else
    Result := GetAsVariant;
end;

function TField.IsNull: Boolean;
var
  V: Variant;
begin
  V := GetAsVariant;
  Result := VarIsNull(V) or VarIsEmpty(V);
end;

function TField.IsValidChar(InputChar: Char): Boolean;
begin
  Result := True;
end;

procedure TField.Clear;
begin
  SetAsVariant(Null);
end;

procedure TField.FocusControl;
begin
  if FDataSet <> nil then FDataSet.DataEvent(deFocusControl, Integer(Self));
end;

procedure TField.ConvertError(const Value: string; const Kind: string);
begin
  DatabaseErrorFmt(Kind, [Value, DisplayName]);
end;

function TField.Normalize(const Value: Variant): Variant;
begin
  Result := Value;
end;

function TField.GetAsVariant: Variant;
begin
  if FDataSet = nil then DatabaseError(SDataSetClosed, Self);
  Result := FDataSet.GetFieldData(Self);
end;

procedure TField.SetAsVariant(const Value: Variant);
begin
  if FDataSet = nil then DatabaseError(SDataSetClosed, Self);
  if VarIsNull(Value) or VarIsEmpty(Value) then FDataSet.SetFieldData(Self, Null)
  else FDataSet.SetFieldData(Self, Normalize(Value));
end;

function TField.GetAsString: string;
begin
  Result := VarToStr(GetAsVariant);
end;

function TField.GetAsInteger: Longint;
begin
  if IsNull then Result := 0 else Result := GetAsVariant;
end;

function TField.GetAsFloat: Double;
begin
  if IsNull then Result := 0 else Result := GetAsVariant;
end;

function TField.GetAsBoolean: Boolean;
begin
  if IsNull then Result := False else Result := GetAsVariant;
end;

function TField.GetAsDateTime: TDateTime;
begin
  if IsNull then Result := 0 else Result := GetAsFloat;
end;

function TField.GetAsCurrency: Currency;
begin
  Result := GetAsFloat;
end;

procedure TField.SetAsString(const Value: string);
begin
  if Value = '' then SetAsVariant(Null) else SetAsVariant(Value);
end;

procedure TField.SetAsInteger(Value: Longint);
begin
  SetAsVariant(Value);
end;

procedure TField.SetAsFloat(Value: Double);
begin
  SetAsVariant(Value);
end;

procedure TField.SetAsBoolean(Value: Boolean);
begin
  SetAsVariant(Value);
end;

procedure TField.SetAsDateTime(Value: TDateTime);
begin
  SetAsVariant(VarAsType(Value, varDate));
end;

procedure TField.SetAsCurrency(Value: Currency);
begin
  SetAsFloat(Value);
end;

procedure TField.GetText(var Text: string; DisplayText: Boolean);
begin
  Text := GetAsString;
end;

function TField.GetText: string;
begin
  Result := '';
  if Assigned(FOnGetText) then FOnGetText(Self, Result, False) else GetText(Result, False);
end;

function TField.GetDisplayText: string;
begin
  Result := '';
  if Assigned(FOnGetText) then FOnGetText(Self, Result, True) else GetText(Result, True);
end;

procedure TField.SetText(const Value: string);
begin
  if Assigned(FOnSetText) then FOnSetText(Self, Value) else SetAsString(Value);
end;

{ ---- TStringField ---- }

constructor TStringField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftString;
  FSize := 20;
  FTransliterate := True;
end;

function TStringField.Normalize(const Value: Variant): Variant;
begin
  Result := VarToStr(Value);
end;

function TStringField.DefaultWidth: Integer;
begin
  Result := FSize;
end;

constructor TWideStringField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftWideString;
end;

constructor TGuidField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftGuid;
  FSize := 38;
end;

{ ---- the numbers ---- }

constructor TNumericField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FAlignment := taRightJustify;
end;

constructor TIntegerField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftInteger;
end;

function TIntegerField.DefaultWidth: Integer;
begin
  Result := 11;
end;

function TIntegerField.Normalize(const Value: Variant): Variant;
var
  I: Integer;
begin
  if VarType(Value) = varBoolean then
  begin
    if Value then Result := 1 else Result := 0;
    Exit;
  end;
  I := Value;
  if ((FMinValue <> 0) or (FMaxValue <> 0)) and ((I < FMinValue) or (I > FMaxValue)) then
    DatabaseErrorFmt(SFieldOutOfRange, [DisplayName]);
  Result := I;
end;

function TIntegerField.GetAsInteger: Longint;
begin
  if IsNull then Result := 0 else Result := GetAsVariant;
end;

function TIntegerField.GetAsFloat: Double;
begin
  Result := GetAsInteger;
end;

function TIntegerField.GetAsString: string;
begin
  if IsNull then Result := '' else Result := IntToStr(GetAsInteger);
end;

procedure TIntegerField.SetAsString(const Value: string);
var
  I, Code: Integer;
begin
  if Trim(Value) = '' then
  begin
    Clear;
    Exit;
  end;
  Val(Trim(Value), I, Code);
  if Code <> 0 then ConvertError(Value, SInvalidIntegerValue);
  SetAsInteger(I);
end;

procedure TIntegerField.GetText(var Text: string; DisplayText: Boolean);
var
  F: string;
begin
  if IsNull then
  begin
    Text := '';
    Exit;
  end;
  if DisplayText then F := DisplayFormat else F := EditFormat;
  if F = '' then Text := IntToStr(GetAsInteger) else Text := FormatFloat(F, GetAsInteger);
end;

constructor TSmallintField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftSmallint;
  FMinValue := -32768;
  FMaxValue := 32767;
end;

constructor TWordField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftWord;
  FMinValue := 0;
  FMaxValue := 65535;
end;

constructor TAutoIncField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftAutoInc;
  ReadOnly := True;
end;

constructor TLargeintField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftLargeint;
end;

function TLargeintField.DefaultWidth: Integer;
begin
  Result := 15;
end;

function TLargeintField.Normalize(const Value: Variant): Variant;
var
  I: Int64;
begin
  I := Value;
  if ((FMinValue <> 0) or (FMaxValue <> 0)) and ((I < FMinValue) or (I > FMaxValue)) then
    DatabaseErrorFmt(SFieldOutOfRange, [DisplayName]);
  Result := I;
end;

function TLargeintField.GetAsLargeInt: Int64;
begin
  if IsNull then Result := 0 else Result := GetAsVariant;
end;

procedure TLargeintField.SetAsLargeInt(Value: Int64);
begin
  SetAsVariant(Value);
end;

function TLargeintField.GetAsInteger: Longint;
begin
  Result := GetAsLargeInt;
end;

function TLargeintField.GetAsFloat: Double;
begin
  Result := GetAsLargeInt;
end;

function TLargeintField.GetAsString: string;
begin
  if IsNull then Result := '' else Result := IntToStr(GetAsLargeInt);
end;

procedure TLargeintField.SetAsString(const Value: string);
var
  I: Int64;
  Code: Integer;
begin
  if Trim(Value) = '' then
  begin
    Clear;
    Exit;
  end;
  Val(Trim(Value), I, Code);
  if Code <> 0 then ConvertError(Value, SInvalidIntegerValue);
  SetAsLargeInt(I);
end;

procedure TLargeintField.GetText(var Text: string; DisplayText: Boolean);
var
  F: string;
begin
  if IsNull then
  begin
    Text := '';
    Exit;
  end;
  if DisplayText then F := DisplayFormat else F := EditFormat;
  if F = '' then Text := IntToStr(GetAsLargeInt) else Text := FormatFloat(F, GetAsLargeInt);
end;

constructor TFloatField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftFloat;
  FPrecision := 15;
end;

function TFloatField.Normalize(const Value: Variant): Variant;
var
  D: Double;
begin
  D := Value;
  if ((FMinValue <> 0) or (FMaxValue <> 0)) and ((D < FMinValue) or (D > FMaxValue)) then
    DatabaseErrorFmt(SFieldOutOfRange, [DisplayName]);
  Result := D;
end;

function TFloatField.GetAsFloat: Double;
begin
  if IsNull then Result := 0 else Result := GetAsVariant;
end;

function TFloatField.GetAsInteger: Longint;
begin
  Result := Round(GetAsFloat);
end;

function TFloatField.GetAsString: string;
begin
  if IsNull then Result := '' else Result := FloatToStr(GetAsFloat);
end;

procedure TFloatField.SetAsString(const Value: string);
var
  S: string;
  D: Double;
  Code: Integer;
begin
  S := Trim(Value);
  if S = '' then
  begin
    Clear;
    Exit;
  end;
  { the text as typed: the locale's decimal separator, a currency's symbol and thousands left out }
  if FCurrency then S := Trim(StringReplace(S, CurrencyString, '', [rfReplaceAll]));
  S := StringReplace(S, ThousandSeparator, '', [rfReplaceAll]);
  if DecimalSeparator <> '.' then S := StringReplace(S, DecimalSeparator, '.', []);
  Val(S, D, Code);
  if Code <> 0 then ConvertError(Value, SInvalidFloatValue);
  SetAsFloat(D);
end;

procedure TFloatField.GetText(var Text: string; DisplayText: Boolean);
var
  F: string;
begin
  if IsNull then
  begin
    Text := '';
    Exit;
  end;
  if DisplayText or (EditFormat = '') then F := DisplayFormat else F := EditFormat;
  if F <> '' then Text := FormatFloat(F, GetAsFloat)
  else if FCurrency and DisplayText then Text := FloatToStrF(GetAsFloat, ffCurrency, FPrecision, 2)
  else Text := FloatToStrF(GetAsFloat, ffGeneral, FPrecision, 0);
end;

constructor TCurrencyField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftCurrency;
  FCurrency := True;
end;

constructor TBCDField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftBCD;
  FSize := 4;
end;

constructor TFMTBCDField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftFMTBcd;
end;

{ ---- TBooleanField ---- }

constructor TBooleanField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftBoolean;
  SetDisplayValues('');
end;

procedure TBooleanField.SetDisplayValues(const Value: string);
var
  P: Integer;
begin
  FDisplayValues := Value;
  if Value = '' then
  begin
    FTrueText := 'True';
    FFalseText := 'False';
    Exit;
  end;
  P := Pos(';', Value);
  if P = 0 then
  begin
    FTrueText := Value;
    FFalseText := '';
  end
  else
  begin
    FTrueText := Copy(Value, 1, P - 1);
    FFalseText := Copy(Value, P + 1, MaxInt);
  end;
end;

function TBooleanField.DefaultWidth: Integer;
begin
  Result := Length(FTrueText);
  if Length(FFalseText) > Result then Result := Length(FFalseText);
end;

function TBooleanField.Normalize(const Value: Variant): Variant;
var
  S: string;
begin
  if VarType(Value) = varBoolean then Result := Value
  else if VarIsNumeric(Value) then Result := Value <> 0
  else
  begin
    S := UpperCase(Trim(VarToStr(Value)));
    Result := (S = 'TRUE') or (S = 'T') or (S = 'Y') or (S = 'YES') or (S = '1');
  end;
end;

function TBooleanField.GetAsBoolean: Boolean;
begin
  if IsNull then Result := False else Result := GetAsVariant;
end;

function TBooleanField.GetAsInteger: Longint;
begin
  if GetAsBoolean then Result := 1 else Result := 0;
end;

function TBooleanField.GetAsString: string;
begin
  if IsNull then Result := ''
  else if GetAsBoolean then Result := FTrueText
  else Result := FFalseText;
end;

procedure TBooleanField.SetAsString(const Value: string);
var
  S: string;
begin
  S := Trim(Value);
  if S = '' then Clear
  else if AnsiSameText(S, Copy(FTrueText, 1, Length(S))) then SetAsBoolean(True)
  else if AnsiSameText(S, Copy(FFalseText, 1, Length(S))) then SetAsBoolean(False)
  else ConvertError(Value, SInvalidBoolValue);
end;

procedure TBooleanField.GetText(var Text: string; DisplayText: Boolean);
begin
  Text := GetAsString;
end;

{ ---- the dates ---- }

constructor TDateTimeField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftDateTime;
end;

function TDateTimeField.DefaultWidth: Integer;
begin
  Result := 18;
end;

function TDateTimeField.Normalize(const Value: Variant): Variant;
var
  D: TDateTime;
begin
  if VarType(Value) = varDate then
  begin
    Result := Value;
    Exit;
  end;
  if VarIsNumeric(Value) then D := Value
  else if not IsoDateTime(VarToStr(Value), D) and not TryStrToDateTime(VarToStr(Value), D) then D := 0;
  Result := VarAsType(D, varDate);
end;

function TDateTimeField.GetAsDateTime: TDateTime;
begin
  if IsNull then Result := 0 else Result := VarAsType(GetAsVariant, varDouble);
end;

function TDateTimeField.GetAsFloat: Double;
begin
  Result := GetAsDateTime;
end;

function TDateTimeField.PlainText(Value: TDateTime): string;
begin
  Result := DateTimeToStr(Value);
end;

function TDateTimeField.ParseText(const S: string): TDateTime;
begin
  if not TryStrToDateTime(S, Result) then ConvertError(S, SInvalidDateValue);
end;

function TDateField.PlainText(Value: TDateTime): string;
begin
  Result := DateToStr(Value);
end;

function TDateField.ParseText(const S: string): TDateTime;
begin
  if not TryStrToDate(S, Result) then ConvertError(S, SInvalidDateValue);
end;

function TTimeField.PlainText(Value: TDateTime): string;
begin
  Result := TimeToStr(Value);
end;

function TTimeField.ParseText(const S: string): TDateTime;
begin
  if not TryStrToTime(S, Result) then ConvertError(S, SInvalidDateValue);
end;

function TDateTimeField.GetAsString: string;
begin
  if IsNull then Result := '' else Result := PlainText(GetAsDateTime);
end;

procedure TDateTimeField.SetAsString(const Value: string);
begin
  if Trim(Value) = '' then Clear else SetAsDateTime(ParseText(Trim(Value)));
end;

procedure TDateTimeField.GetText(var Text: string; DisplayText: Boolean);
begin
  if IsNull then Text := ''
  else if DisplayText and (FDisplayFormat <> '') then Text := FormatDateTime(FDisplayFormat, GetAsDateTime)
  else Text := PlainText(GetAsDateTime);
end;

constructor TDateField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftDate;
end;

constructor TTimeField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftTime;
end;

constructor TSQLTimeStampField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftTimeStamp;
end;

{ ---- the blobs ---- }

constructor TBlobField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftBlob;
  FBlobType := ftBlob;
  FTransliterate := True;
end;

function TBlobField.Normalize(const Value: Variant): Variant;
begin
  Result := VarToStr(Value);
  FModified := True;
end;

function TBlobField.GetBlobSize: Integer;
begin
  Result := Length(GetAsString);
end;

procedure TBlobField.GetText(var Text: string; DisplayText: Boolean);
begin
  { as Delphi 7's: the kind, in capitals when there is a value }
  if IsNull then Text := '(blob)' else Text := '(BLOB)';
  if FDataType = ftGraphic then
    if IsNull then Text := '(graphic)' else Text := '(GRAPHIC)';
end;

procedure TMemoField.GetText(var Text: string; DisplayText: Boolean);
begin
  if DisplayText then
  begin
    if IsNull then Text := '(memo)' else Text := '(MEMO)';
  end
  else
    Text := GetAsString;
end;

procedure TBlobField.LoadFromStream(Stream: TStream);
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
  SetAsString(S);
end;

procedure TBlobField.SaveToStream(Stream: TStream);
var
  B: TBytes;
  S: string;
  I: Integer;
begin
  S := GetAsString;
  if FDataType = ftMemo then B := StrToUtf8(S)
  else
  begin
    SetLength(B, Length(S));
    for I := 1 to Length(S) do B[I - 1] := Ord(S[I]) and $FF;
  end;
  if Length(B) > 0 then Stream.Write(B[0], Length(B));
end;

procedure TBlobField.LoadFromFile(const FileName: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    if FDataType = ftMemo then SetAsString(Utf8Text(F.Memory, F.Size)) else LoadFromStream(F);
  finally
    F.Free;
  end;
end;

procedure TBlobField.SaveToFile(const FileName: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    SaveToStream(F);
  finally
    F.Free;
  end;
end;

constructor TMemoField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftMemo;
  FBlobType := ftMemo;
end;

constructor TGraphicField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftGraphic;
  FBlobType := ftGraphic;
end;

constructor TBytesField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftBytes;
end;

constructor TVarBytesField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftVarBytes;
end;

constructor TVariantField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataType := ftVariant;
end;

{ ---- TFields ---- }

constructor TFields.Create(ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
  FList := TList.Create;
end;

destructor TFields.Destroy;
begin
  FList.Free;
  inherited Destroy;
end;

function TFields.GetCount: Integer;
begin
  Result := FList.Count;
end;

function TFields.GetField(Index: Integer): TField;
begin
  Result := TField(FList[Index]);
end;

procedure TFields.Add(Field: TField);
begin
  if FList.IndexOf(Field) < 0 then FList.Add(Field);
end;

procedure TFields.Remove(Field: TField);
begin
  FList.Remove(Field);
end;

procedure TFields.Clear;
begin
  FList.Clear;
end;

function TFields.IndexOf(Field: TField): Integer;
begin
  Result := FList.IndexOf(Field);
end;

function TFields.FindField(const FieldName: string): TField;
var
  I: Integer;
begin
  for I := 0 to FList.Count - 1 do
  begin
    Result := TField(FList[I]);
    if AnsiSameText(Result.FieldName, FieldName) then Exit;
  end;
  Result := nil;
end;

function TFields.FieldByName(const FieldName: string): TField;
begin
  Result := FindField(FieldName);
  if Result = nil then DatabaseErrorFmt(SFieldNotFound, [FieldName], FDataSet);
end;

function TFields.FieldByNumber(FieldNo: Integer): TField;
var
  I: Integer;
begin
  for I := 0 to FList.Count - 1 do
  begin
    Result := TField(FList[I]);
    if Result.FieldNo = FieldNo then Exit;
  end;
  Result := nil;
end;

procedure TFields.GetFieldNames(List: TStrings);
var
  I: Integer;
begin
  List.Clear;
  for I := 0 to FList.Count - 1 do List.Add(TField(FList[I]).FieldName);
end;

{ ---- TFieldDef(s) ---- }

function TFieldDef.GetDisplayName: string;
begin
  Result := FName;
end;

function TFieldDef.GetRequired: Boolean;
begin
  Result := faRequired in FAttributes;
end;

procedure TFieldDef.SetRequired(Value: Boolean);
begin
  if Value then Include(FAttributes, faRequired) else Exclude(FAttributes, faRequired);
end;

function TFieldDef.GetFieldClass: TFieldClass;
begin
  Result := DefaultFieldClass(FDataType);
end;

function TFieldDef.CreateField(Owner: TComponent): TField;
var
  C: TFieldClass;
begin
  C := GetFieldClass;
  if C = nil then C := TVariantField;
  Result := C.Create(Owner);
  Result.FieldName := FName;
  if Result is TStringField then Result.Size := FSize
  else if Result is TFloatField then
  begin
    if FPrecision > 0 then TFloatField(Result).Precision := FPrecision;
  end;
  Result.Required := Required;
  Result.FFieldNo := Index + 1;
  if faReadonly in FAttributes then Result.ReadOnly := True;
  Result.DataSet := TFieldDefs(Collection).FDataSet;
end;

constructor TFieldDefs.Create(ADataSet: TDataSet);
begin
  inherited Create(TFieldDef);
  FDataSet := ADataSet;
end;

function TFieldDefs.GetItem(Index: Integer): TFieldDef;
begin
  Result := TFieldDef(TCollection(Self).Items[Index]);
end;

function TFieldDefs.AddFieldDef: TFieldDef;
begin
  Result := TFieldDef(TCollection(Self).Add);
end;

procedure TFieldDefs.Add(const Name: string; DataType: TFieldType; Size: Integer; Required: Boolean);
var
  D: TFieldDef;
begin
  if Name = '' then DatabaseErrorFmt(SBadFieldName, [Name], FDataSet);
  if IndexOf(Name) >= 0 then DatabaseErrorFmt(SDuplicateFieldName, [Name], FDataSet);
  D := AddFieldDef;
  D.Name := Name;
  D.DataType := DataType;
  D.Size := Size;
  D.Required := Required;
end;

function TFieldDefs.IndexOf(const AName: string): Integer;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if AnsiSameText(Items[I].Name, AName) then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

function TFieldDefs.Find(const Name: string): TFieldDef;
var
  I: Integer;
begin
  I := IndexOf(Name);
  if I < 0 then DatabaseErrorFmt(SFieldNotFound, [Name], FDataSet);
  Result := Items[I];
end;

procedure TFieldDefs.Update;
begin
end;

{ ---- the filter's expressions: Delphi 7's - comparisons of fields and constants, and, or, not, brackets; a string
  constant ending with * matches the texts it begins (unless foNoPartialCompare) ---- }

type
  TFilterTok = (ftkEnd, ftkName, ftkString, ftkNumber, ftkNull, ftkOp, ftkAnd, ftkOr, ftkNot, ftkOpen, ftkClose,
    ftkIs);

  TFilterParser = class
  public
    DataSet: TDataSet;
    Text: string;
    P: Integer;
    Tok: TFilterTok;
    TokText: string;
    procedure NextTok;
    function Expr: Boolean;
    function Term: Boolean;
    function Factor: Boolean;
    function Operand(out IsString, Partial: Boolean): Variant;
    procedure Fail;
  end;

procedure TFilterParser.Fail;
begin
  DatabaseError(SFilterExpression, DataSet);
end;

procedure TFilterParser.NextTok;
var
  Q: Char;
  S: string;
begin
  while (P <= Length(Text)) and (Text[P] <= ' ') do Inc(P);
  TokText := '';
  if P > Length(Text) then
  begin
    Tok := ftkEnd;
    Exit;
  end;
  Q := Text[P];
  if (Q = '''') or (Q = '"') then
  begin
    Inc(P);
    repeat
      if P > Length(Text) then Fail;
      if Text[P] = Q then
      begin
        if (P < Length(Text)) and (Text[P + 1] = Q) then
        begin
          TokText := TokText + Q;
          Inc(P, 2);
          Continue;
        end;
        Inc(P);
        Break;
      end;
      TokText := TokText + Text[P];
      Inc(P);
    until False;
    Tok := ftkString;
  end
  else if Q = '[' then
  begin
    Inc(P);
    while (P <= Length(Text)) and (Text[P] <> ']') do
    begin
      TokText := TokText + Text[P];
      Inc(P);
    end;
    Inc(P);
    Tok := ftkName;
  end
  else if Q = '(' then
  begin
    Inc(P);
    Tok := ftkOpen;
  end
  else if Q = ')' then
  begin
    Inc(P);
    Tok := ftkClose;
  end
  else if (Q = '=') or (Q = '<') or (Q = '>') then
  begin
    TokText := Q;
    Inc(P);
    if (P <= Length(Text)) and ((Text[P] = '=') or (Text[P] = '>')) and (Q <> '=') then
    begin
      TokText := TokText + Text[P];
      Inc(P);
    end;
    Tok := ftkOp;
  end
  else if ((Q >= '0') and (Q <= '9')) or (Q = '-') or (Q = '.') then
  begin
    repeat
      TokText := TokText + Text[P];
      Inc(P);
    until (P > Length(Text)) or not (((Text[P] >= '0') and (Text[P] <= '9')) or (Text[P] = '.'));
    Tok := ftkNumber;
  end
  else
  begin
    while (P <= Length(Text)) and (Text[P] > ' ') and (Pos(Text[P], '=<>()''"') = 0) do
    begin
      TokText := TokText + Text[P];
      Inc(P);
    end;
    S := UpperCase(TokText);
    if S = 'AND' then Tok := ftkAnd
    else if S = 'OR' then Tok := ftkOr
    else if S = 'NOT' then Tok := ftkNot
    else if S = 'NULL' then Tok := ftkNull
    else if S = 'IS' then Tok := ftkIs
    else Tok := ftkName;
  end;
end;

function TFilterParser.Operand(out IsString, Partial: Boolean): Variant;
var
  F: TField;
  D: Double;
  Code: Integer;
begin
  IsString := False;
  Partial := False;
  case Tok of
    ftkString:
      begin
        Result := TokText;
        IsString := True;
        if (Length(TokText) > 0) and (TokText[Length(TokText)] = '*') and
          not (foNoPartialCompare in DataSet.FilterOptions) then
        begin
          Partial := True;
          Result := Copy(TokText, 1, Length(TokText) - 1);
        end;
      end;
    ftkNumber:
      begin
        Val(TokText, D, Code);
        if Code <> 0 then Fail;
        Result := D;
      end;
    ftkNull: Result := Null;
    ftkName:
      begin
        F := DataSet.FindField(TokText);
        if F = nil then DatabaseErrorFmt(SFilterField, [TokText], DataSet);
        Result := F.Value;
        IsString := F.DataType in [ftString, ftWideString, ftFixedChar, ftMemo, ftGuid];
      end;
  else
    Fail;
  end;
  NextTok;
end;

{ A and B compared: -1, 0, 1; texts without regard to case with foCaseInsensitive }
function CompareValues(const A, B: Variant; CaseInsensitive: Boolean): Integer;
var
  SA, SB: string;
begin
  if VarIsNull(A) or VarIsEmpty(A) then
  begin
    if VarIsNull(B) or VarIsEmpty(B) then Result := 0 else Result := -1;
    Exit;
  end;
  if VarIsNull(B) or VarIsEmpty(B) then
  begin
    Result := 1;
    Exit;
  end;
  { a Boolean against a number: 1 or 0, as SQL compares them }
  if (VarType(A) = varBoolean) and VarIsNumeric(B) then
  begin
    if A then Result := CompareValues(1, B, False) else Result := CompareValues(0, B, False);
    Exit;
  end;
  if (VarType(B) = varBoolean) and VarIsNumeric(A) then
  begin
    Result := -CompareValues(B, A, CaseInsensitive);
    Exit;
  end;
  if VarIsStr(A) or VarIsStr(B) then
  begin
    SA := VarToStr(A);
    SB := VarToStr(B);
    if CaseInsensitive then Result := AnsiCompareText(SA, SB) else Result := AnsiCompareStr(SA, SB);
  end
  else if A < B then Result := -1
  else if A > B then Result := 1
  else Result := 0;
end;

function TFilterParser.Factor: Boolean;
var
  A, B: Variant;
  SA, SB, Op: string;
  AStr, BStr, APart, BPart, Negate: Boolean;
  C: Integer;
begin
  if Tok = ftkNot then
  begin
    NextTok;
    Result := not Factor;
    Exit;
  end;
  if Tok = ftkOpen then
  begin
    NextTok;
    Result := Expr;
    if Tok <> ftkClose then Fail;
    NextTok;
    Exit;
  end;
  A := Operand(AStr, APart);
  if Tok = ftkIs then
  begin
    { Field IS [NOT] NULL }
    NextTok;
    Negate := Tok = ftkNot;
    if Negate then NextTok;
    if Tok <> ftkNull then Fail;
    NextTok;
    Result := (VarIsNull(A) or VarIsEmpty(A)) <> Negate;
    Exit;
  end;
  if Tok <> ftkOp then Fail;
  Op := TokText;
  NextTok;
  B := Operand(BStr, BPart);
  if VarIsNull(A) or VarIsEmpty(A) or VarIsNull(B) or VarIsEmpty(B) then
  begin
    { a comparison with NULL: = holds for two NULLs, <> for one }
    C := CompareValues(A, B, False);
    if Op = '=' then Result := C = 0 else if Op = '<>' then Result := C <> 0 else Result := False;
    Exit;
  end;
  if BPart and ((Op = '=') or (Op = '<>')) then
  begin
    SA := VarToStr(A);
    SB := VarToStr(B);
    if foCaseInsensitive in DataSet.FilterOptions then
    begin
      SA := AnsiUpperCase(SA);
      SB := AnsiUpperCase(SB);
    end;
    Result := Copy(SA, 1, Length(SB)) = SB;
    if Op = '<>' then Result := not Result;
    Exit;
  end;
  C := CompareValues(A, B, foCaseInsensitive in DataSet.FilterOptions);
  if Op = '=' then Result := C = 0
  else if Op = '<>' then Result := C <> 0
  else if Op = '<' then Result := C < 0
  else if Op = '>' then Result := C > 0
  else if Op = '<=' then Result := C <= 0
  else if Op = '>=' then Result := C >= 0
  else
  begin
    Fail;
    Result := False;
  end;
end;

function TFilterParser.Term: Boolean;
var
  B: Boolean;
begin
  Result := Factor;
  while Tok = ftkAnd do
  begin
    NextTok;
    B := Factor;
    Result := Result and B;
  end;
end;

function TFilterParser.Expr: Boolean;
var
  B: Boolean;
begin
  Result := Term;
  while Tok = ftkOr do
  begin
    NextTok;
    B := Term;
    Result := Result or B;
  end;
end;

{ ---- TDataSet ---- }

constructor TDataSet.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFields := TFields.Create(Self);
  FFieldDefs := TFieldDefs.Create(Self);
  FDataSources := TList.Create;
  FRows := TList.Create;
  FView := TList.Create;
  FColumns := TStringList.Create;
  FCur := -1;
  FAutoCalcFields := True;
  FState := dsInactive;
end;

destructor TDataSet.Destroy;
var
  I: Integer;
begin
  if Active then Close;
  for I := FDataSources.Count - 1 downto 0 do TDataSource(FDataSources[I]).DataSet := nil;
  for I := FFields.Count - 1 downto 0 do FFields[I].FDataSet := nil;
  ClearRecords;
  FFields.Free;
  FFieldDefs.Free;
  FDataSources.Free;
  FRows.Free;
  FView.Free;
  FColumns.Free;
  inherited Destroy;
end;

function TDataSet.GetActive: Boolean;
begin
  Result := FState <> dsInactive;
end;

procedure TDataSet.CheckActive;
begin
  if FState = dsInactive then DatabaseError(SDataSetClosed, Self);
end;

procedure TDataSet.CheckInactive;
begin
  if FState <> dsInactive then DatabaseError(SDataSetOpen, Self);
end;

procedure TDataSet.Loaded;
begin
  inherited Loaded;
  if FStreamedActive then
  begin
    FStreamedActive := False;
    Active := True;
  end;
end;

procedure TDataSet.SetActive(Value: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FStreamedActive := Value;
    Exit;
  end;
  if Value = Active then Exit;
  if Value then
  begin
    if Assigned(FBeforeOpen) then FBeforeOpen(Self);
    FState := dsOpening;
    try
      ClearRecords;
      FFieldDefs.Clear;
      InternalOpen;
      CreateFields;
      BindFields(True);
    except
      FState := dsInactive;
      ClearRecords;
      DestroyFields;
      raise;
    end;
    BuildView;
    if FView.Count > 0 then FCur := 0 else FCur := -1;
    FBof := True;
    FEof := FView.Count = 0;
    SetState(dsBrowse);
    DataEvent(deDataSetChange, 0);
    if Assigned(FAfterOpen) then FAfterOpen(Self);
    DoAfterScroll;
  end
  else
  begin
    if Assigned(FBeforeClose) then FBeforeClose(Self);
    if FState in dsEditModes then Cancel;
    InternalClose;
    ClearRecords;
    FCalcRow := nil;
    SetState(dsInactive);
    BindFields(False);
    DestroyFields;
    FCur := -1;
    if Assigned(FAfterClose) then FAfterClose(Self);
  end;
end;

procedure TDataSet.Open;
begin
  Active := True;
end;

procedure TDataSet.Close;
begin
  Active := False;
end;

procedure TDataSet.InternalOpen;
begin
end;

procedure TDataSet.InternalClose;
begin
end;

procedure TDataSet.InternalPost(Row: TDataRow; Inserted: Boolean);
begin
end;

procedure TDataSet.InternalDelete(Row: TDataRow);
begin
end;

procedure TDataSet.InternalRefresh;
begin
end;

function TDataSet.GetCanModify: Boolean;
begin
  Result := True;
end;

function TDataSet.GetCanModifyPublic: Boolean;
begin
  Result := Active and GetCanModify;
end;

procedure TDataSet.SetColumns(Names: TStrings);
begin
  FColumns.Assign(Names);
end;

function TDataSet.AddRecord(const Values: array of Variant; const Key: Variant): TDataRow;
var
  I: Integer;
begin
  Result := TDataRow.Create;
  SetLength(Result.Values, FColumns.Count);
  for I := 0 to FColumns.Count - 1 do
    if I <= High(Values) then Result.Values[I] := Values[I] else Result.Values[I] := Null;
  Result.Key := Key;
  Inc(FNextId);
  Result.Id := FNextId;
  FRows.Add(Result);
end;

procedure TDataSet.ClearRecords;
var
  I: Integer;
begin
  for I := 0 to FRows.Count - 1 do TObject(FRows[I]).Free;
  FRows.Clear;
  FView.Clear;
  FEditRow := nil;
  FOldRow := nil;
  FCalcRow := nil;
end;

procedure TDataSet.CreateFields;
var
  I: Integer;
begin
  { no fields of the form's: a field for each definition, the dataset's own }
  FDefaultFields := FFields.Count = 0;
  if FDefaultFields then
    for I := 0 to FFieldDefs.Count - 1 do FFieldDefs[I].CreateField(Self);
end;

procedure TDataSet.DestroyFields;
var
  I: Integer;
  F: TField;
begin
  if not FDefaultFields then Exit;
  for I := FFields.Count - 1 downto 0 do
  begin
    F := FFields[I];
    if F.Owner = Self then F.Free;
  end;
  FDefaultFields := False;
end;

procedure TDataSet.BindFields(Binding: Boolean);
var
  I, J: Integer;
  F: TField;
  Row: TDataRow;
begin
  FCalcCount := 0;
  for I := 0 to FFields.Count - 1 do
  begin
    F := FFields[I];
    F.FDataIndex := -1;
    F.FCalcIndex := -1;
    if not Binding then Continue;
    if F.FieldKind = fkData then
    begin
      F.FDataIndex := FColumns.IndexOf(F.FieldName);
      if (F.FDataIndex < 0) and not (csDestroying in ComponentState) then
        DatabaseErrorFmt(SFieldNotFound, [F.DisplayName], Self);
      J := FFieldDefs.IndexOf(F.FieldName);
      if J >= 0 then F.FFieldNo := J + 1;
    end
    else
    begin
      F.FCalcIndex := FCalcCount;
      Inc(FCalcCount);
    end;
  end;
  SetLength(FCalcValues, FCalcCount);
  if not Binding then Exit;
  { each record's values as its fields hold them: SQLite's texts of dates as TDateTimes, its 0 and 1 as Booleans }
  for I := 0 to FFields.Count - 1 do
  begin
    F := FFields[I];
    if F.FDataIndex < 0 then Continue;
    for J := 0 to FRows.Count - 1 do
    begin
      Row := TDataRow(FRows[J]);
      if not (VarIsNull(Row.Values[F.FDataIndex]) or VarIsEmpty(Row.Values[F.FDataIndex])) then
      try
        Row.Values[F.FDataIndex] := F.Normalize(Row.Values[F.FDataIndex]);
      except
        on E: Exception do Row.Values[F.FDataIndex] := Null;
      end;
    end;
  end;
end;

function TDataSet.ViewRow(I: Integer): TDataRow;
begin
  Result := TDataRow(FView[I]);
end;

function TDataSet.ActiveRow: TDataRow;
begin
  if FFilterRow <> nil then Result := FFilterRow
  else if FEditRow <> nil then Result := FEditRow
  else if (FCur >= 0) and (FCur < FView.Count) then Result := ViewRow(FCur)
  else Result := nil;
end;

function TDataSet.Accepts(Row: TDataRow): Boolean;
var
  P: TFilterParser;
  Old: TDataSetState;
begin
  Result := True;
  if not FFiltered then Exit;
  FFilterRow := Row;
  Old := FState;
  FState := dsFilter;
  try
    if Trim(FFilter) <> '' then
    begin
      P := TFilterParser.Create;
      try
        P.DataSet := Self;
        P.Text := FFilter;
        P.P := 1;
        P.NextTok;
        Result := P.Expr;
        if P.Tok <> ftkEnd then P.Fail;
      finally
        P.Free;
      end;
    end;
    if Result and Assigned(FOnFilterRecord) then FOnFilterRecord(Self, Result);
  finally
    FState := Old;
    FFilterRow := nil;
    FCalcRow := nil;
  end;
end;

procedure TDataSet.BuildView;
var
  I: Integer;
begin
  FView.Clear;
  for I := 0 to FRows.Count - 1 do
    if Accepts(TDataRow(FRows[I])) then FView.Add(FRows[I]);
end;

procedure TDataSet.EnsureCalc(Row: TDataRow);
var
  I, P: Integer;
  F: TField;
  Keys: Variant;
  KeyList: TList;
  Old: TDataSetState;
begin
  if (FCalcCount = 0) or (Row = FCalcRow) or FCalculating then Exit;
  FCalculating := True;
  try
    FCalcRow := Row;
    for I := 0 to FCalcCount - 1 do FCalcValues[I] := Null;
    if Row = nil then Exit;
    { the lookup fields: their LookupDataSet's LookupResultField where its LookupKeyFields are the record's KeyFields }
    for I := 0 to FFields.Count - 1 do
    begin
      F := FFields[I];
      if (F.FieldKind <> fkLookup) or (F.LookupDataSet = nil) or not F.LookupDataSet.Active then Continue;
      KeyList := FieldList(F.KeyFields);
      try
        if KeyList.Count = 1 then Keys := TField(KeyList[0]).Value
        else
        begin
          Keys := VarArrayCreate([0, KeyList.Count - 1], varVariant);
          for P := 0 to KeyList.Count - 1 do Keys[P] := TField(KeyList[P]).Value;
        end;
      finally
        KeyList.Free;
      end;
      FCalcValues[F.FCalcIndex] := F.LookupDataSet.Lookup(F.LookupKeyFields, Keys, F.LookupResultField);
    end;
    if Assigned(FOnCalcFields) then
    begin
      Old := FState;
      FState := dsCalcFields;
      try
        FOnCalcFields(Self);
      finally
        FState := Old;
      end;
    end;
  finally
    FCalculating := False;
  end;
end;

procedure TDataSet.CalculateFields;
begin
  FCalcRow := nil;
  EnsureCalc(ActiveRow);
end;

function TDataSet.GetFieldData(Field: TField): Variant;
var
  Row: TDataRow;
begin
  Result := Null;
  if FState = dsInactive then DatabaseError(SDataSetClosed, Self);
  Row := ActiveRow;
  if Row = nil then Exit;
  if Field.FieldKind = fkData then
  begin
    if (Field.FDataIndex >= 0) and (Field.FDataIndex <= High(Row.Values)) then Result := Row.Values[Field.FDataIndex];
  end
  else if Field.FCalcIndex >= 0 then
  begin
    EnsureCalc(Row);
    Result := FCalcValues[Field.FCalcIndex];
  end;
end;

procedure TDataSet.SetFieldData(Field: TField; const Value: Variant);
begin
  if FState = dsInactive then DatabaseError(SDataSetClosed, Self);
  if Field.FieldKind <> fkData then
  begin
    if FState <> dsCalcFields then DatabaseErrorFmt(SFieldReadOnly, [Field.DisplayName], Self);
    if Field.FCalcIndex >= 0 then FCalcValues[Field.FCalcIndex] := Value;
    Exit;
  end;
  if not (FState in dsEditModes) then DatabaseError(SNotEditing, Self);
  if Field.ReadOnly and not (Field is TAutoIncField) then DatabaseErrorFmt(SFieldReadOnly, [Field.DisplayName], Self);
  if Field.FDataIndex < 0 then Exit;
  if Assigned(Field.FOnValidate) then Field.FOnValidate(Field);
  FEditRow.Values[Field.FDataIndex] := Value;
  FModified := True;
  if FAutoCalcFields then FCalcRow := nil;
  if Assigned(Field.FOnChange) then Field.FOnChange(Field);
  DataEvent(deFieldChange, Integer(Field));
end;

procedure TDataSet.SetState(Value: TDataSetState);
begin
  if FState = Value then Exit;
  FState := Value;
  FModified := False;
  DataEvent(deUpdateState, 0);
end;

procedure TDataSet.DataEvent(Event: TDataEvent; Info: Integer);
var
  I: Integer;
begin
  if (FDisableCount > 0) and (Event in [deFieldChange, deRecordChange, deDataSetChange, deDataSetScroll,
    deLayoutChange]) then
  begin
    FPending := True;
    Exit;
  end;
  if Event in [deDataSetChange, deDataSetScroll, deLayoutChange] then FCalcRow := nil;
  for I := 0 to FDataSources.Count - 1 do TDataSource(FDataSources[I]).DataEvent(Event, Info);
end;

procedure TDataSet.DisableControls;
begin
  Inc(FDisableCount);
end;

procedure TDataSet.EnableControls;
begin
  if FDisableCount > 0 then Dec(FDisableCount);
  if (FDisableCount = 0) and FPending then
  begin
    FPending := False;
    DataEvent(deDataSetChange, 0);
  end;
end;

function TDataSet.ControlsDisabled: Boolean;
begin
  Result := FDisableCount > 0;
end;

function TDataSet.IsLinkedTo(DataSource: TDataSource): Boolean;
begin
  Result := FDataSources.IndexOf(DataSource) >= 0;
end;

procedure TDataSet.DoBeforeScroll;
begin
  if Assigned(FBeforeScroll) then FBeforeScroll(Self);
end;

procedure TDataSet.DoAfterScroll;
begin
  if Assigned(FAfterScroll) then FAfterScroll(Self);
end;

procedure TDataSet.MoveTo(Index: Integer);
begin
  CheckBrowseMode;
  if FView.Count = 0 then
  begin
    FBof := True;
    FEof := True;
    Exit;
  end;
  FBof := False;
  FEof := False;
  if Index < 0 then
  begin
    Index := 0;
    FBof := True;
  end;
  if Index >= FView.Count then
  begin
    Index := FView.Count - 1;
    FEof := True;
  end;
  if Index <> FCur then
  begin
    DoBeforeScroll;
    FCur := Index;
    DataEvent(deDataSetScroll, 0);
    DoAfterScroll;
  end;
end;

procedure TDataSet.First;
begin
  CheckActive;
  MoveTo(-1);
  FBof := True;
  FEof := FView.Count = 0;
end;

procedure TDataSet.Last;
begin
  CheckActive;
  MoveTo(FView.Count);
  FEof := True;
  FBof := FView.Count = 0;
end;

procedure TDataSet.Next;
begin
  CheckActive;
  MoveTo(FCur + 1);
end;

procedure TDataSet.Prior;
begin
  CheckActive;
  MoveTo(FCur - 1);
end;

function TDataSet.MoveBy(Distance: Integer): Integer;
var
  Old: Integer;
begin
  CheckActive;
  Old := FCur;
  MoveTo(FCur + Distance);
  Result := FCur - Old;
end;

function TDataSet.GetRecordCount: Integer;
begin
  CheckActive;
  Result := FView.Count;
end;

function TDataSet.GetRecNo: Integer;
begin
  if (FState = dsInactive) or (FCur < 0) then Result := -1
  else if FState = dsInsert then Result := -1
  else Result := FCur + 1;
end;

procedure TDataSet.SetRecNo(Value: Integer);
begin
  CheckActive;
  MoveTo(Value - 1);
end;

function TDataSet.IsEmpty: Boolean;
begin
  Result := (FState <> dsInsert) and (FView.Count = 0);
end;

function TDataSet.GetFieldCount: Integer;
begin
  Result := FFields.Count;
end;

function TDataSet.FieldByName(const FieldName: string): TField;
begin
  Result := FFields.FieldByName(FieldName);
end;

function TDataSet.FindField(const FieldName: string): TField;
begin
  Result := FFields.FindField(FieldName);
end;

procedure TDataSet.GetFieldNames(List: TStrings);
var
  I: Integer;
begin
  if FFields.Count > 0 then FFields.GetFieldNames(List)
  else
  begin
    List.Clear;
    for I := 0 to FFieldDefs.Count - 1 do List.Add(FFieldDefs[I].Name);
  end;
end;

function TDataSet.GetFieldValue(const FieldName: string): Variant;
begin
  Result := FieldByName(FieldName).Value;
end;

procedure TDataSet.SetFieldValue(const FieldName: string; const Value: Variant);
begin
  FieldByName(FieldName).Value := Value;
end;

procedure TDataSet.DoError(Event: TDataSetErrorEvent; E: EDatabaseError; var Retry: Boolean);
var
  Action: TDataAction;
begin
  Retry := False;
  if not Assigned(Event) then Exit;
  Action := daFail;
  Event(Self, E, Action);
  if Action = daAbort then Abort;
  Retry := Action = daRetry;
end;

procedure TDataSet.Edit;
var
  Retry: Boolean;
begin
  if FState in dsEditModes then Exit;
  CheckActive;
  if not GetCanModify then DatabaseError(SDataSetReadOnly, Self);
  if FView.Count = 0 then
  begin
    Insert;
    Exit;
  end;
  CheckBrowseMode;
  if Assigned(FBeforeEdit) then FBeforeEdit(Self);
  repeat
    try
      FOldRow := ViewRow(FCur);
      FEditRow := FOldRow.Clone;
      Retry := False;
    except
      on E: EDatabaseError do
      begin
        DoError(FOnEditError, E, Retry);
        if not Retry then raise;
      end;
    end;
  until not Retry;
  FCalcRow := nil;
  SetState(dsEdit);
  DataEvent(deRecordChange, 0);
  if Assigned(FAfterEdit) then FAfterEdit(Self);
end;

procedure TDataSet.Insert;
var
  I: Integer;
begin
  CheckActive;
  if not GetCanModify then DatabaseError(SDataSetReadOnly, Self);
  CheckBrowseMode;
  if Assigned(FBeforeInsert) then FBeforeInsert(Self);
  DoBeforeScroll;
  FEditRow := TDataRow.Create;
  SetLength(FEditRow.Values, FColumns.Count);
  for I := 0 to FColumns.Count - 1 do FEditRow.Values[I] := Null;
  FEditRow.Key := Null;
  FOldRow := nil;
  if FCur < 0 then FInsertAt := 0 else FInsertAt := FCur;
  FCalcRow := nil;
  SetState(dsInsert);
  FBof := False;
  FEof := False;
  if Assigned(FOnNewRecord) then FOnNewRecord(Self);
  FModified := False;
  DataEvent(deDataSetChange, 0);
  if Assigned(FAfterInsert) then FAfterInsert(Self);
  DoAfterScroll;
end;

procedure TDataSet.Append;
begin
  Insert;
  FInsertAt := FView.Count;
end;

procedure TDataSet.UpdateRecord;
begin
  if not (FState in dsEditModes) then DatabaseError(SNotEditing, Self);
  DataEvent(deUpdateRecord, 0);
end;

procedure TDataSet.CheckRequired;
var
  I: Integer;
  F: TField;
begin
  for I := 0 to FFields.Count - 1 do
  begin
    F := FFields[I];
    if F.Required and not F.ReadOnly and (F.FieldKind = fkData) and F.IsNull then
    begin
      F.FocusControl;
      DatabaseErrorFmt(SFieldRequired, [F.DisplayName]);
    end;
  end;
end;

procedure TDataSet.FinishEdit;
begin
  FEditRow := nil;
  FOldRow := nil;
  FCalcRow := nil;
  SetState(dsBrowse);
end;

procedure TDataSet.Post;
var
  Row: TDataRow;
  I: Integer;
  Inserted, Retry: Boolean;
begin
  UpdateRecord;
  if not (FState in dsEditModes) then Exit;
  CheckRequired;
  if Assigned(FBeforePost) then FBeforePost(Self);
  Inserted := FState = dsInsert;
  repeat
    try
      InternalPost(FEditRow, Inserted);
      Retry := False;
    except
      on E: EDatabaseError do
      begin
        DoError(FOnPostError, E, Retry);
        if not Retry then raise;
      end;
    end;
  until not Retry;
  if Inserted then
  begin
    Row := FEditRow;
    Inc(FNextId);
    Row.Id := FNextId;
    { a new record: in FRows before the current one's place (at the end when appended) }
    if (FInsertAt < FView.Count) and (FView.Count > 0) then
    begin
      FRows.Insert(FRows.IndexOf(FView[FInsertAt]), Row);
      FView.Insert(FInsertAt, Row);
    end
    else
    begin
      FRows.Add(Row);
      FView.Add(Row);
      FInsertAt := FView.Count - 1;
    end;
    FCur := FInsertAt;
  end
  else
  begin
    Row := ViewRow(FCur);
    for I := 0 to High(Row.Values) do Row.Values[I] := FEditRow.Values[I];
    Row.Key := FEditRow.Key;
    FEditRow.Free;
  end;
  FEditRow := nil;
  FinishEdit;
  DataEvent(deDataSetChange, 0);
  if Assigned(FAfterPost) then FAfterPost(Self);
end;

procedure TDataSet.Cancel;
var
  WasInsert: Boolean;
begin
  if not (FState in dsEditModes) then Exit;
  if Assigned(FBeforeCancel) then FBeforeCancel(Self);
  WasInsert := FState = dsInsert;
  FEditRow.Free;
  FEditRow := nil;
  FinishEdit;
  if WasInsert then
  begin
    if FCur >= FView.Count then FCur := FView.Count - 1;
    FBof := FCur <= 0;
    FEof := FView.Count = 0;
  end;
  DataEvent(deDataSetChange, 0);
  if Assigned(FAfterCancel) then FAfterCancel(Self);
end;

procedure TDataSet.Delete;
var
  Row: TDataRow;
  Retry: Boolean;
begin
  CheckActive;
  if FState = dsInsert then
  begin
    Cancel;
    Exit;
  end;
  if FView.Count = 0 then DatabaseError(SDataSetEmpty, Self);
  if not GetCanModify then DatabaseError(SDataSetReadOnly, Self);
  if FState = dsEdit then Cancel;
  if Assigned(FBeforeDelete) then FBeforeDelete(Self);
  Row := ViewRow(FCur);
  repeat
    try
      InternalDelete(Row);
      Retry := False;
    except
      on E: EDatabaseError do
      begin
        DoError(FOnDeleteError, E, Retry);
        if not Retry then raise;
      end;
    end;
  until not Retry;
  FView.Delete(FCur);
  FRows.Remove(Row);
  Row.Free;
  if FCur >= FView.Count then FCur := FView.Count - 1;
  FBof := FCur <= 0;
  FEof := FView.Count = 0;
  FCalcRow := nil;
  DataEvent(deDataSetChange, 0);
  if Assigned(FAfterDelete) then FAfterDelete(Self);
  DoAfterScroll;
end;

procedure TDataSet.Refresh;
var
  Key: Variant;
  I: Integer;
begin
  CheckBrowseMode;
  CheckActive;
  if Assigned(FBeforeRefresh) then FBeforeRefresh(Self);
  if ActiveRow <> nil then Key := ActiveRow.Key else Key := Null;
  ClearRecords;
  InternalRefresh;
  BindFields(True);
  BuildView;
  FCur := -1;
  if not VarIsNull(Key) then
    for I := 0 to FView.Count - 1 do
      if CompareValues(ViewRow(I).Key, Key, False) = 0 then
      begin
        FCur := I;
        Break;
      end;
  if (FCur < 0) and (FView.Count > 0) then FCur := 0;
  FBof := FCur <= 0;
  FEof := FView.Count = 0;
  DataEvent(deDataSetChange, 0);
  if Assigned(FAfterRefresh) then FAfterRefresh(Self);
end;

procedure TDataSet.CheckBrowseMode;
begin
  CheckActive;
  DataEvent(deCheckBrowseMode, 0);
  if FState in dsEditModes then
  begin
    UpdateRecord;
    if FModified then Post else Cancel;
  end;
end;

procedure TDataSet.ClearFields;
var
  I: Integer;
begin
  if not (FState in dsEditModes) then DatabaseError(SNotEditing, Self);
  for I := 0 to High(FEditRow.Values) do FEditRow.Values[I] := Null;
  DataEvent(deRecordChange, 0);
end;

{ an element of an array of const as a Variant }
function VarRecValue(const V: TVarRec): Variant;
begin
  case V.VType of
    vtInteger: Result := V.VInteger;
    vtBoolean: Result := V.VBoolean;
    vtChar, vtWideChar: Result := string(V.VChar);
    vtExtended, vtCurrency: Result := V.VExtended;
    vtString, vtAnsiString, vtPChar, vtWideString, vtPWideChar: Result := V.VAnsiString;
    vtInt64: Result := V.VInt64;
    vtPointer, vtObject: Result := Null;
  else
    Result := Null;
  end;
end;

procedure TDataSet.SetFields(const Values: array of const);
var
  I: Integer;
  V: Variant;
begin
  for I := 0 to High(Values) do
    if I < FFields.Count then
    begin
      V := VarRecValue(Values[I]);
      if (Values[I].VType = vtPointer) or (Values[I].VType = vtObject) then Continue;
      FFields[I].Value := V;
    end;
end;

procedure TDataSet.AppendRecord(const Values: array of const);
begin
  Append;
  SetFields(Values);
  Post;
end;

procedure TDataSet.InsertRecord(const Values: array of const);
begin
  Insert;
  SetFields(Values);
  Post;
end;

function TDataSet.FieldList(const Names: string): TList;
var
  P: Integer;
  N: string;
begin
  Result := TList.Create;
  P := 1;
  while P <= Length(Names) do
  begin
    N := ExtractFieldName(Names, P);
    if N <> '' then Result.Add(FieldByName(N));
  end;
end;

function TDataSet.Matches(Row: TDataRow; Fields: TList; const Values: Variant; Options: TLocateOptions): Boolean;
var
  I: Integer;
  A, B: Variant;
  SA, SB: string;
begin
  Result := False;
  FFilterRow := Row;
  try
    for I := 0 to Fields.Count - 1 do
    begin
      A := TField(Fields[I]).Value;
      if VarIsArray(Values) then B := Values[I] else B := Values;
      if VarIsNull(A) or VarIsNull(B) or VarIsEmpty(B) then
      begin
        if not ((VarIsNull(A) or VarIsEmpty(A)) and (VarIsNull(B) or VarIsEmpty(B))) then Exit;
        Continue;
      end;
      if VarIsStr(A) or VarIsStr(B) or (loPartialKey in Options) then
      begin
        SA := VarToStr(A);
        SB := VarToStr(B);
        if loCaseInsensitive in Options then
        begin
          SA := AnsiUpperCase(SA);
          SB := AnsiUpperCase(SB);
        end;
        if loPartialKey in Options then
        begin
          if Copy(SA, 1, Length(SB)) <> SB then Exit;
        end
        else if SA <> SB then Exit;
      end
      else if CompareValues(A, B, False) <> 0 then Exit;
    end;
    Result := True;
  finally
    FFilterRow := nil;
    FCalcRow := nil;
  end;
end;

function TDataSet.Locate(const KeyFields: string; const KeyValues: Variant; Options: TLocateOptions): Boolean;
var
  L: TList;
  I: Integer;
begin
  CheckBrowseMode;
  Result := False;
  L := FieldList(KeyFields);
  try
    for I := 0 to FView.Count - 1 do
      if Matches(ViewRow(I), L, KeyValues, Options) then
      begin
        MoveTo(I);
        FBof := False;
        FEof := False;
        Result := True;
        Exit;
      end;
  finally
    L.Free;
  end;
end;

function TDataSet.Lookup(const KeyFields: string; const KeyValues: Variant; const ResultFields: string): Variant;
var
  L, R: TList;
  I, J: Integer;
begin
  CheckActive;
  Result := Null;
  L := FieldList(KeyFields);
  R := FieldList(ResultFields);
  try
    for I := 0 to FView.Count - 1 do
      if Matches(ViewRow(I), L, KeyValues, []) then
      begin
        FFilterRow := ViewRow(I);
        try
          if R.Count = 1 then Result := TField(R[0]).Value
          else
          begin
            Result := VarArrayCreate([0, R.Count - 1], varVariant);
            for J := 0 to R.Count - 1 do Result[J] := TField(R[J]).Value;
          end;
        finally
          FFilterRow := nil;
          FCalcRow := nil;
        end;
        Exit;
      end;
  finally
    L.Free;
    R.Free;
  end;
end;

procedure TDataSet.SortRecords(const Spec: string);
var
  Names: TStringList;
  Idx: array of Integer;
  Desc: array of Boolean;
  P, I, J, K, C: Integer;
  N: string;
  F: TField;
  A, B, T: TDataRow;
begin
  Names := TStringList.Create;
  try
    P := 1;
    while P <= Length(Spec) do
    begin
      N := ExtractFieldName(StringReplace(Spec, ',', ';', [rfReplaceAll]), P);
      if N <> '' then Names.Add(N);
    end;
    SetLength(Idx, Names.Count);
    SetLength(Desc, Names.Count);
    for I := 0 to Names.Count - 1 do
    begin
      N := Names[I];
      Desc[I] := False;
      if UpperCase(Copy(N, Length(N) - 4, 5)) = ' DESC' then
      begin
        Desc[I] := True;
        N := Trim(Copy(N, 1, Length(N) - 5));
      end
      else if UpperCase(Copy(N, Length(N) - 3, 4)) = ' ASC' then
        N := Trim(Copy(N, 1, Length(N) - 4));
      F := FindField(N);
      if (F <> nil) and (F.FDataIndex >= 0) then Idx[I] := F.FDataIndex
      else Idx[I] := FColumns.IndexOf(N);
      if Idx[I] < 0 then DatabaseErrorFmt(SFieldNotFound, [N], Self);
    end;
  finally
    Names.Free;
  end;
  if Length(Idx) = 0 then Exit;
  { an insertion sort: stable, the records' order kept where the keys are the same }
  for I := 1 to FRows.Count - 1 do
  begin
    T := TDataRow(FRows[I]);
    J := I - 1;
    while J >= 0 do
    begin
      A := TDataRow(FRows[J]);
      B := T;
      C := 0;
      for K := 0 to High(Idx) do
      begin
        C := CompareValues(A.Values[Idx[K]], B.Values[Idx[K]], True);
        if Desc[K] then C := -C;
        if C <> 0 then Break;
      end;
      if C <= 0 then Break;
      FRows[J + 1] := FRows[J];
      Dec(J);
    end;
    FRows[J + 1] := T;
  end;
end;

function TDataSet.GetBookmark: TBookmark;
begin
  if ActiveRow = nil then Result := nil else Result := ActiveRow;
end;

function TDataSet.GotoBookmarkPtr(Bookmark: TBookmark): Boolean;
var
  I: Integer;
begin
  I := FView.IndexOf(Bookmark);
  Result := I >= 0;
  if Result then MoveTo(I);
end;

procedure TDataSet.GotoBookmark(Bookmark: TBookmark);
begin
  CheckActive;
  if not GotoBookmarkPtr(Bookmark) then DatabaseError('Record not found', Self);
end;

procedure TDataSet.FreeBookmark(Bookmark: TBookmark);
begin
end;

function TDataSet.BookmarkValid(Bookmark: TBookmark): Boolean;
begin
  Result := (Bookmark <> nil) and (FView.IndexOf(Bookmark) >= 0);
end;

function TDataSet.CompareBookmarks(Bookmark1, Bookmark2: TBookmark): Integer;
var
  A, B: Integer;
begin
  A := FView.IndexOf(Bookmark1);
  B := FView.IndexOf(Bookmark2);
  if A < B then Result := -1 else if A > B then Result := 1 else Result := 0;
end;

function TDataSet.GetBookmarkStr: TBookmarkStr;
begin
  if ActiveRow = nil then Result := '' else Result := IntToStr(ActiveRow.Id);
end;

procedure TDataSet.SetBookmarkStr(const Value: TBookmarkStr);
var
  I, Id: Integer;
begin
  CheckActive;
  Id := StrToIntDef(Value, -1);
  for I := 0 to FView.Count - 1 do
    if ViewRow(I).Id = Id then
    begin
      MoveTo(I);
      Exit;
    end;
  DatabaseError('Record not found', Self);
end;

procedure TDataSet.SetFilterText(const Value: string);
begin
  FFilter := Value;
  if Active and FFiltered then
  begin
    CheckBrowseMode;
    BuildView;
    First;
    DataEvent(deDataSetChange, 0);
  end;
end;

procedure TDataSet.SetFiltered(Value: Boolean);
begin
  if FFiltered = Value then Exit;
  FFiltered := Value;
  if Active then
  begin
    CheckBrowseMode;
    BuildView;
    First;
    DataEvent(deDataSetChange, 0);
  end;
end;

procedure TDataSet.SetFilterOptions(Value: TFilterOptions);
begin
  FFilterOptions := Value;
  if Active and FFiltered then
  begin
    BuildView;
    First;
    DataEvent(deDataSetChange, 0);
  end;
end;

procedure TDataSet.SetOnFilterRecord(Value: TFilterRecordEvent);
begin
  FOnFilterRecord := Value;
  if Active and FFiltered then
  begin
    BuildView;
    First;
    DataEvent(deDataSetChange, 0);
  end;
end;

{ ---- TCustomConnection ---- }

constructor TCustomConnection.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataSets := TList.Create;
end;

destructor TCustomConnection.Destroy;
begin
  Close;
  FDataSets.Free;
  inherited Destroy;
end;

function TCustomConnection.GetDataSet(Index: Integer): TDataSet;
begin
  Result := TDataSet(FDataSets[Index]);
end;

function TCustomConnection.GetDataSetCount: Integer;
begin
  Result := FDataSets.Count;
end;

procedure TCustomConnection.RegisterClient(Client: TObject);
begin
  if (Client is TDataSet) and (FDataSets.IndexOf(Client) < 0) then FDataSets.Add(Client);
end;

procedure TCustomConnection.UnRegisterClient(Client: TObject);
begin
  FDataSets.Remove(Client);
end;

function TCustomConnection.GetConnected: Boolean;
begin
  Result := False;
end;

procedure TCustomConnection.DoConnect;
begin
end;

procedure TCustomConnection.DoDisconnect;
begin
end;

procedure TCustomConnection.SetConnected(Value: Boolean);
var
  I: Integer;
begin
  if csLoading in ComponentState then
  begin
    FStreamedConnected := Value;
    Exit;
  end;
  if Value = GetConnected then Exit;
  if Value then
  begin
    if Assigned(FBeforeConnect) then FBeforeConnect(Self);
    DoConnect;
    if Assigned(FAfterConnect) then FAfterConnect(Self);
  end
  else
  begin
    if Assigned(FBeforeDisconnect) then FBeforeDisconnect(Self);
    for I := FDataSets.Count - 1 downto 0 do TDataSet(FDataSets[I]).Close;
    DoDisconnect;
    if Assigned(FAfterDisconnect) then FAfterDisconnect(Self);
  end;
end;

procedure TCustomConnection.Loaded;
begin
  inherited Loaded;
  if FStreamedConnected then
  begin
    FStreamedConnected := False;
    Connected := True;
  end;
end;

procedure TCustomConnection.Open;
begin
  Connected := True;
end;

procedure TCustomConnection.Close;
begin
  Connected := False;
end;

{ ---- TDataLink ---- }

constructor TDataLink.Create;
begin
  inherited Create;
  FBufferCount := 1;
end;

destructor TDataLink.Destroy;
begin
  FActive := False;
  FEditing := False;
  SetDataSource(nil);
  inherited Destroy;
end;

procedure TDataLink.SetDataSource(Value: TDataSource);
begin
  if Value = FDataSource then Exit;
  if FDataSourceFixed then DatabaseError('Operation not allowed in a DBCtrlGrid');
  if FDataSource <> nil then FDataSource.FDataLinks.Remove(Self);
  FDataSource := Value;
  if FDataSource <> nil then FDataSource.FDataLinks.Add(Self);
  UpdateState;
end;

procedure TDataLink.SetReadOnly(Value: Boolean);
begin
  if FReadOnly = Value then Exit;
  FReadOnly := Value;
  UpdateState;
end;

function TDataLink.GetDataSet: TDataSet;
begin
  if FDataSource = nil then Result := nil else Result := FDataSource.DataSet;
end;

function TDataLink.GetActiveRecord: Integer;
var
  D: TDataSet;
begin
  D := DataSet;
  if (D = nil) or not D.Active or (D.FCur < 0) then Result := 0
  else if D.FFilterRow <> nil then Result := D.FView.IndexOf(D.FFilterRow)
  else Result := D.FCur;
end;

procedure TDataLink.SetActiveRecord(Value: Integer);
var
  D: TDataSet;
begin
  D := DataSet;
  if (D = nil) or not D.Active then Exit;
  if (Value = D.FCur) or (Value < 0) or (Value >= D.FView.Count) then D.FFilterRow := nil
  else D.FFilterRow := D.ViewRow(Value);
end;

function TDataLink.GetRecordCount: Integer;
begin
  if (DataSet = nil) or not DataSet.Active then Result := 0 else Result := DataSet.FView.Count;
end;

procedure TDataLink.UpdateState;
var
  WasActive, WasEditing: Boolean;
begin
  WasActive := FActive;
  WasEditing := FEditing;
  FActive := (FDataSource <> nil) and FDataSource.Enabled and (DataSet <> nil) and DataSet.Active;
  FEditing := FActive and not FReadOnly and (DataSet.State in dsEditModes);
  if FActive <> WasActive then ActiveChanged;
  if FEditing <> WasEditing then EditingChanged;
end;

function TDataLink.Edit: Boolean;
begin
  if not FReadOnly and (FDataSource <> nil) then FDataSource.Edit;
  Result := FEditing;
end;

procedure TDataLink.UpdateRecord;
begin
  UpdateData;
end;

procedure TDataLink.DataEvent(Event: TDataEvent; Info: Integer);
begin
  case Event of
    deUpdateState: UpdateState;
    deFieldChange: if FActive then RecordChanged(TField(Info));
    deRecordChange: if FActive then RecordChanged(nil);
    deDataSetChange: if FActive then DataSetChanged;
    deDataSetScroll: if FActive then DataSetScrolled(0);
    deLayoutChange: if FActive then LayoutChanged;
    deUpdateRecord: if FActive then UpdateRecord;
    deCheckBrowseMode: if FActive then CheckBrowseMode;
    deFocusControl: if FActive then FocusControl(TField(Info));
  end;
end;

procedure TDataLink.ActiveChanged;
begin
end;

procedure TDataLink.CheckBrowseMode;
begin
end;

procedure TDataLink.DataSetChanged;
begin
  RecordChanged(nil);
end;

procedure TDataLink.DataSetScrolled(Distance: Integer);
begin
  DataSetChanged;
end;

procedure TDataLink.EditingChanged;
begin
end;

procedure TDataLink.FocusControl(Field: TField);
begin
end;

procedure TDataLink.LayoutChanged;
begin
  DataSetChanged;
end;

procedure TDataLink.RecordChanged(Field: TField);
begin
end;

procedure TDataLink.UpdateData;
begin
end;

{ ---- TDataSource ---- }

constructor TDataSource.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDataLinks := TList.Create;
  FEnabled := True;
  FAutoEdit := True;
end;

destructor TDataSource.Destroy;
var
  I: Integer;
begin
  SetDataSet(nil);
  for I := FDataLinks.Count - 1 downto 0 do TDataLink(FDataLinks[I]).DataSource := nil;
  FDataLinks.Free;
  inherited Destroy;
end;

procedure TDataSource.SetDataSet(Value: TDataSet);
var
  I: Integer;
begin
  if Value = FDataSet then Exit;
  if FDataSet <> nil then FDataSet.FDataSources.Remove(Self);
  FDataSet := Value;
  if FDataSet <> nil then FDataSet.FDataSources.Add(Self);
  for I := 0 to FDataLinks.Count - 1 do TDataLink(FDataLinks[I]).UpdateState;
  DataEvent(deUpdateState, 0);
  DataEvent(deDataSetChange, 0);
end;

procedure TDataSource.SetEnabled(Value: Boolean);
var
  I: Integer;
begin
  FEnabled := Value;
  for I := 0 to FDataLinks.Count - 1 do TDataLink(FDataLinks[I]).UpdateState;
end;

function TDataSource.GetState: TDataSetState;
begin
  if (FDataSet <> nil) and FEnabled then Result := FDataSet.State else Result := dsInactive;
end;

procedure TDataSource.Edit;
begin
  if FAutoEdit and (FDataSet <> nil) and (FDataSet.State = dsBrowse) then FDataSet.Edit;
end;

function TDataSource.IsLinkedTo(DataSet: TDataSet): Boolean;
begin
  Result := (FDataSet = DataSet) and (DataSet <> nil);
end;

procedure TDataSource.DataEvent(Event: TDataEvent; Info: Integer);
var
  I: Integer;
  NewState: TDataSetState;
begin
  if not FEnabled and (Event <> deUpdateState) then Exit;
  for I := 0 to FDataLinks.Count - 1 do TDataLink(FDataLinks[I]).DataEvent(Event, Info);
  case Event of
    deUpdateState:
      begin
        NewState := GetState;
        if NewState <> FState then
        begin
          FState := NewState;
          if Assigned(FOnStateChange) then FOnStateChange(Self);
        end;
      end;
    deFieldChange: if Assigned(FOnDataChange) then FOnDataChange(Self, TField(Info));
    deRecordChange, deDataSetChange, deDataSetScroll, deLayoutChange:
      if Assigned(FOnDataChange) then FOnDataChange(Self, nil);
    deUpdateRecord: if Assigned(FOnUpdateData) then FOnUpdateData(Self);
  end;
end;

end.
