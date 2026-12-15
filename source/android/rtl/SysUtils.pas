{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit SysUtils;

{ D6 Studio's SysUtils for Android programs: Exception and its classes, the conversions between numbers and text,
  the string routines. }

interface

uses
  AndroidApi;

type
  Exception = class(TObject)
  private
    FMessage: string;
  public
    constructor Create(const Msg: string);
    constructor CreateFmt(const Msg: string; const Args: array of const);
    function _Describe: string; override;
    property Message: string read FMessage write FMessage;
  end;

  EConvertError = class(Exception);
  EAbort = class(Exception);
  EIntError = class(Exception);
  EDivByZero = class(EIntError);
  ERangeError = class(EIntError);
  EInvalidCast = class(Exception);
  EHeapException = class(Exception);
  EOutOfMemory = class(EHeapException);
  EExternal = class(Exception);
  EAccessViolation = class(EExternal);
  EStackOverflow = class(EExternal);
  EVariantError = class(Exception);
  EVariantTypeCastError = class(EVariantError);
  EInvalidOperation = class(Exception);
  { an I/O error of a file routine under $I+: Delphi 7's code and message }
  EInOutError = class(Exception)
  public
    ErrorCode: Integer;
  end;

  TReplaceFlag = (rfReplaceAll, rfIgnoreCase);
  TReplaceFlags = set of TReplaceFlag;
  TFloatFormat = (ffGeneral, ffExponent, ffFixed, ffNumber, ffCurrency);

  {$JAVA 'java/math/BigDecimal'}
  JBigDecimal = class(JObject)
  public
    class function valueOf(D: Double): JBigDecimal;
    function setScale(Scale, RoundingMode: Integer): JBigDecimal;
    function stripTrailingZeros: JBigDecimal;
    function toPlainString: string;
  end;

  {$JAVA 'java/util/TimeZone'}
  JTimeZone = class(JObject)
  public
    class function getDefault: JTimeZone;
    function getOffset(Date: Int64): Integer;
  end;

var
  DecimalSeparator: Char = '.';
  ThousandSeparator: Char = ',';
  DateSeparator: Char = '/';
  TimeSeparator: Char = ':';
  ShortDateFormat: string = 'dd/mm/yyyy';
  { as Delphi 7's: the months' and days' names (Sunday first) FormatDateTime writes }
  ShortMonthNames: array[1..12] of string = ('Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov',
    'Dec');
  LongMonthNames: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December');
  ShortDayNames: array[1..7] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');
  LongDayNames: array[1..7] of string = ('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday');
  LongDateFormat: string = 'dddd, d mmmm yyyy';
  ShortTimeFormat: string = 'hh:nn';
  LongTimeFormat: string = 'hh:nn:ss';
  CurrencyString: string = '$';
function IntToStr(Value: Integer): string; overload;
function IntToStr(Value: Int64): string; overload;
function IntToHex(Value: Integer; Digits: Integer): string;
function StrToInt(const S: string): Integer;
function StrToIntDef(const S: string; Default: Integer): Integer;
function FloatToStr(Value: Double): string;
function StrToFloat(const S: string): Double;
{ as Delphi 7's: '-1' and '0', or with UseBoolStrs 'True' and 'False' }
function BoolToStr(B: Boolean; UseBoolStrs: Boolean = False): string;
{ as Delphi 7's: the letters of ASCII changed and compared without their case, any other character as it is; the Ansi
  routines below by the device's locale, as Windows' }
function UpperCase(const S: string): string;
function LowerCase(const S: string): string;
function Trim(const S: string): string;
function SameText(const S1, S2: string): Boolean;
function CompareText(const S1, S2: string): Integer;
function CompareStr(const S1, S2: string): Integer;
{ the locale's: every letter's case, its order of words (Java's Collator, as Windows' CompareString: case and accents
  after the letters - AnsiCompareText leaves the case out -, punctuation before digits, digits before letters); a
  comparison -1, 0 or 1 }
function AnsiUpperCase(const S: string): string;
function AnsiLowerCase(const S: string): string;
function AnsiCompareStr(const S1, S2: string): Integer;
function AnsiSameStr(const S1, S2: string): Boolean;
function AnsiCompareText(const S1, S2: string): Integer;
function AnsiSameText(const S1, S2: string): Boolean;
function AnsiStrComp(S1, S2: PChar): Integer;
function AnsiStrIComp(S1, S2: PChar): Integer;
function AnsiStrLComp(S1, S2: PChar; MaxLen: Cardinal): Integer;
function AnsiStrLIComp(S1, S2: PChar; MaxLen: Cardinal): Integer;
function AnsiStrLower(Str: PChar): PChar;
function AnsiStrUpper(Str: PChar): PChar;
function AnsiLastChar(const S: string): PChar;
function AnsiStrLastChar(P: PChar): PChar;
function AnsiQuotedStr(const S: string; Quote: Char): string;
function AnsiExtractQuotedStr(var Src: PChar; Quote: Char): string;
function AnsiDequotedStr(const S: string; AQuote: Char): string;
function AnsiPos(const Substr, S: string): Integer;
function AnsiStrPos(Str, SubStr: PChar): PChar;
function AnsiStrScan(Str: PChar; Chr: Char): PChar;
function AnsiStrRScan(Str: PChar; Chr: Char): PChar;
{ a file system that tells case apart, as Linux's in Delphi 7 }
function AnsiCompareFileName(const S1, S2: string): Integer;
function AnsiLowerCaseFileName(const S: string): string;
function AnsiUpperCaseFileName(const S: string): string;
procedure Abort;

const
  PathDelim = '/';
  DriveDelim = '';
  PathSep = ':';
  HoursPerDay = 24;
  MinsPerDay = 1440;
  SecsPerDay = 86400;
  MSecsPerDay = 86400000;
  UnixDateDelta = 25569;

type
  TDayTable = array[1..12] of Word;

const
  { the days of the months: [IsLeapYear(Year)][Month] }
  MonthDays: array[Boolean] of TDayTable = ((31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31),
    (31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31));

{ a file name without a folder is the program's own files folder's (GetCurrentDir) }
function ExpandFileName(const FileName: string): string;
function GetCurrentDir: string;
function FileExists(const FileName: string): Boolean;
function DirectoryExists(const Directory: string): Boolean;
function DeleteFile(const FileName: string): Boolean;
function RenameFile(const OldName, NewName: string): Boolean;
function CreateDir(const Dir: string): Boolean;
function ForceDirectories(Dir: string): Boolean;
function ExtractFilePath(const FileName: string): string;
function ExtractFileDir(const FileName: string): string;
function ExtractFileName(const FileName: string): string;
function ExtractFileExt(const FileName: string): string;
function ChangeFileExt(const FileName, Extension: string): string;
function IncludeTrailingPathDelimiter(const S: string): string;
function ExcludeTrailingPathDelimiter(const S: string): string;

function TrimLeft(const S: string): string;
function TrimRight(const S: string): string;
function QuotedStr(const S: string): string;
{ the last character of S that is one of Delimiters: its index, 0 none }
function LastDelimiter(const Delimiters, S: string): Integer;
function IsDelimiter(const Delimiters, S: string; Index: Integer): Boolean;
function StringReplace(const S, OldPattern, NewPattern: string; Flags: TReplaceFlags): string;
function StrToInt64(const S: string): Int64;
function StrToInt64Def(const S: string; Default: Int64): Int64;
function StrToFloatDef(const S: string; Default: Double): Double;
function StrToBool(const S: string): Boolean;

{ null-terminated strings: a PChar over a string is a copy of its characters (PChar(S)), over an array of Char that
  array, which these routines change }
{ Length bytes at P1 and P2 the same, by their Delphi 7 layout }
{$INTRINSIC}
function AllocMem(Size: Cardinal): Pointer;
function CompareMem(P1, P2: Pointer; Length: Integer): Boolean;
function StrLen(const Str: PChar): Cardinal;
function StrEnd(const Str: PChar): PChar;
function StrMove(Dest: PChar; const Source: PChar; Count: Cardinal): PChar;
function StrCopy(Dest: PChar; const Source: PChar): PChar;
function StrECopy(Dest: PChar; const Source: PChar): PChar;
function StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
function StrPCopy(Dest: PChar; const Source: string): PChar;
function StrPLCopy(Dest: PChar; const Source: string; MaxLen: Cardinal): PChar;
function StrCat(Dest: PChar; const Source: PChar): PChar;
function StrLCat(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
function StrComp(const Str1, Str2: PChar): Integer;
function StrIComp(const Str1, Str2: PChar): Integer;
function StrLComp(const Str1, Str2: PChar; MaxLen: Cardinal): Integer;
function StrLIComp(const Str1, Str2: PChar; MaxLen: Cardinal): Integer;
function StrScan(const Str: PChar; Chr: Char): PChar;
function StrRScan(const Str: PChar; Chr: Char): PChar;
function StrPos(const Str1, Str2: PChar): PChar;
function StrUpper(Str: PChar): PChar;
function StrLower(Str: PChar): PChar;
function StrPas(const Str: PChar): string;
function StrAlloc(Size: Cardinal): PChar;
function StrNew(const Str: PChar): PChar;
procedure StrDispose(Str: PChar);

{ Delphi's format strings: %d %u %x %s %f %n %m %e %g %%, with an index 'n:', '-', a width and '.' a precision,
  '*' taking either from the arguments }
function Format(const Fmt: string; const Args: array of const): string;
{ a number by a pattern of '0', '#', ',' and '.', with text around it ('#,##0.00', '0.###') }
function FormatFloat(const Fmt: string; Value: Double): string;
function FloatToStrF(Value: Double; Format: TFloatFormat; Precision, Digits: Integer): string;

function Now: TDateTime;
function Date: TDateTime;
function Time: TDateTime;
function EncodeDate(Year, Month, Day: Word): TDateTime;
function EncodeTime(Hour, Min, Sec, MSec: Word): TDateTime;
procedure DecodeDate(const DateTime: TDateTime; var Year, Month, Day: Word);
procedure DecodeTime(const DateTime: TDateTime; var Hour, Min, Sec, MSec: Word);
function DayOfWeek(const DateTime: TDateTime): Word;
function IsLeapYear(Year: Word): Boolean;
{ the date NumberOfMonths months later (earlier when negative), its day the month's last when the month is shorter }
function IncMonth(const DateTime: TDateTime; NumberOfMonths: Integer = 1): TDateTime;
{ yyyy yy mmmm mmm mm m dddd ddd dd d hh h nn n ss s zzz am/pm, / and : the separators, text in quotes, c the
  short date and long time }
function FormatDateTime(const Format: string; DateTime: TDateTime): string;
function DateToStr(const DateTime: TDateTime): string;
function TimeToStr(const DateTime: TDateTime): string;
function DateTimeToStr(const DateTime: TDateTime): string;
{ as Delphi 7's: a date in ShortDateFormat's order of day, month and year, its parts split by DateSeparator,
  the year left out for this one, two digits for the years from 1950 to 2049; a time as h:n[:s[.z]] with AM or PM; a
  date and a time after it. EConvertError for a text that is none }
function StrToDate(const S: string): TDateTime;
function StrToTime(const S: string): TDateTime;
function StrToDateTime(const S: string): TDateTime;
function StrToDateDef(const S: string; const Default: TDateTime): TDateTime;
function StrToTimeDef(const S: string; const Default: TDateTime): TDateTime;
function StrToDateTimeDef(const S: string; const Default: TDateTime): TDateTime;
function TryStrToDate(const S: string; out Value: TDateTime): Boolean;
function TryStrToTime(const S: string; out Value: TDateTime): Boolean;
function TryStrToDateTime(const S: string; out Value: TDateTime): Boolean;
function TryEncodeDate(Year, Month, Day: Word; out Date: TDateTime): Boolean;
function TryEncodeTime(Hour, Min, Sec, MSec: Word; out Time: TDateTime): Boolean;

{ Obj, an object variable, set to nil, then the object it held freed }
procedure FreeAndNil(var Obj);

{ interfaces: whether Instance implements the interface IID names (an interface type given for IID names its own), and
  Intf, a variable of that interface, set to it (nil when it does not) }
function Supports(const Instance: IInterface; const IID: TGUID; out Intf): Boolean; overload;
function Supports(const Instance: TObject; const IID: TGUID; out Intf): Boolean; overload;
function Supports(const Instance: IInterface; const IID: TGUID): Boolean; overload;
function Supports(const Instance: TObject; const IID: TGUID): Boolean; overload;
function Supports(const AClass: TClass; const IID: TGUID): Boolean; overload;
function IsEqualGUID(const Guid1, Guid2: TGUID): Boolean;
(* '{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}', in capitals *)
function GUIDToString(const GUID: TGUID): string;
{ EConvertError for a text that is no GUID }
function StringToGUID(const S: string): TGUID;

{ a Java throwable as Delphi 7's exception: a null reference EAccessViolation, an integer division by zero EDivByZero, an
  index out of bounds ERangeError, a failed cast EInvalidCast, memory gone EOutOfMemory, the stack EStackOverflow, any
  other an Exception of its text - what a handler's on E: Exception takes, and the application's error box shows }
function JavaException(E: JThrowable): Exception;

implementation

type
  {$JAVA 'java/lang/NullPointerException'}
  JNullPointerException = class(JRuntimeException)
  end;

  {$JAVA 'java/lang/ArithmeticException'}
  JArithmeticException = class(JRuntimeException)
  end;

  {$JAVA 'java/lang/IndexOutOfBoundsException'}
  JIndexOutOfBoundsException = class(JRuntimeException)
  end;

  {$JAVA 'java/lang/ArrayIndexOutOfBoundsException'}
  JArrayIndexOutOfBoundsException = class(JRuntimeException)
  end;

  {$JAVA 'java/lang/ClassCastException'}
  JClassCastException = class(JRuntimeException)
  end;

  {$JAVA 'java/lang/OutOfMemoryError'}
  JOutOfMemoryError = class(JThrowable)
  end;

  {$JAVA 'java/lang/StackOverflowError'}
  JStackOverflowError = class(JThrowable)
  end;

  {$JAVA 'java/text/Collator'}
  JCollator = class(JObject)
  public
    class function getInstance: JCollator;
    procedure setStrength(Strength: Integer);
    function compare(A, B: string): Integer;
  end;

constructor Exception.Create(const Msg: string);
begin
  FMessage := Msg;
end;

constructor Exception.CreateFmt(const Msg: string; const Args: array of const);
begin
  FMessage := Format(Msg, Args);
end;

function Exception._Describe: string;
begin
  Result := ClassName + ': ' + FMessage;
end;

function IntToStr(Value: Integer): string;
begin
  Result := JString.valueOf(Value);
end;

function IntToStr(Value: Int64): string;
begin
  Result := JString.valueOf(Value);
end;

function IntToHex(Value: Integer; Digits: Integer): string;
begin
  Result := JString(JInteger.toHexString(Value)).toUpperCase;
  while Length(Result) < Digits do Result := '0' + Result;
end;

function StrToInt(const S: string): Integer;
var
  Code: Integer;
begin
  Val(S, Result, Code);
  if Code <> 0 then raise EConvertError.Create('''' + S + ''' is not a valid integer value');
end;

function StrToIntDef(const S: string; Default: Integer): Integer;
var
  Code: Integer;
begin
  Val(S, Result, Code);
  if Code <> 0 then Result := Default;
end;

function FloatToStr(Value: Double): string;
begin
  Result := FloatToStrF(Value, ffGeneral, 15, 0);
end;

function StrToFloat(const S: string): Double;
begin
  try
    Result := JDouble.parseDouble(Trim(S));
  except
    raise EConvertError.Create('''' + S + ''' is not a valid floating point value');
  end;
end;

function BoolToStr(B: Boolean; UseBoolStrs: Boolean): string;
begin
  if UseBoolStrs then
    if B then Result := 'True' else Result := 'False'
  else if B then Result := '-1'
  else Result := '0';
end;

{ S with ASCII's letters From .. From + 25 moved by Delta }
function AsciiCase(const S: string; From: Char; Delta: Integer): string;
var
  B: JStringBuilder;
  I: Integer;
  C: Char;
begin
  B := JStringBuilder.Create;
  B.append(S);
  for I := 0 to Length(S) - 1 do
  begin
    C := B.charAt(I);
    if (C >= From) and (Ord(C) <= Ord(From) + 25) then B.setCharAt(I, Chr(Ord(C) + Delta));
  end;
  Result := B.toString;
end;

function UpperCase(const S: string): string;
begin
  if Length(S) = 0 then Result := '' else Result := AsciiCase(S, 'a', -32);
end;

function LowerCase(const S: string): string;
begin
  if Length(S) = 0 then Result := '' else Result := AsciiCase(S, 'A', 32);
end;

function Trim(const S: string): string;
begin
  if Length(S) = 0 then Result := '' else Result := JString(S).trim;
end;

function SameText(const S1, S2: string): Boolean;
begin
  Result := CompareText(S1, S2) = 0;
end;

{ a character in upper case as CompareText and StrIComp compare it: ASCII's letters }
function UpChar(C: Char): Char;
begin
  if (C >= 'a') and (C <= 'z') then Result := Chr(Ord(C) - 32) else Result := C;
end;

{ as Delphi 7's: the first difference of the characters, ASCII's letters in upper case, else of the lengths }
function CompareText(const S1, S2: string): Integer;
var
  I, L: Integer;
begin
  L := Length(S1);
  if Length(S2) < L then L := Length(S2);
  for I := 1 to L do
  begin
    Result := Ord(UpChar(S1[I])) - Ord(UpChar(S2[I]));
    if Result <> 0 then Exit;
  end;
  Result := Length(S1) - Length(S2);
end;

threadvar
  { the locale's comparisons of this thread (a Collator serves one thread at a time): with case, without it }
  CaseCollator, TextCollator: JCollator;

{ Java's -n, 0, n as -1, 0, 1, '' for a nil string }
function Collate(IgnoreCase: Boolean; const S1, S2: string): Integer;
var
  C: JCollator;
  A, B: string;
begin
  if IgnoreCase then C := TextCollator else C := CaseCollator;
  if C = nil then
  begin
    C := JCollator.getInstance;
    if IgnoreCase then
    begin
      C.setStrength(1);           // SECONDARY: letters and accents, not their case
      TextCollator := C;
    end
    else
    begin
      C.setStrength(2);           // TERTIARY: the case too
      CaseCollator := C;
    end;
  end;
  if Length(S1) = 0 then A := '' else A := S1;
  if Length(S2) = 0 then B := '' else B := S2;
  Result := C.compare(A, B);
  if Result < 0 then Result := -1 else if Result > 0 then Result := 1;
end;

function AnsiUpperCase(const S: string): string;
begin
  if Length(S) = 0 then Result := '' else Result := JString(S).toUpperCase;
end;

function AnsiLowerCase(const S: string): string;
begin
  if Length(S) = 0 then Result := '' else Result := JString(S).toLowerCase;
end;

function AnsiCompareStr(const S1, S2: string): Integer;
begin
  Result := Collate(False, S1, S2);
end;

function AnsiSameStr(const S1, S2: string): Boolean;
begin
  Result := AnsiCompareStr(S1, S2) = 0;
end;

function AnsiCompareText(const S1, S2: string): Integer;
begin
  Result := Collate(True, S1, S2);
end;

function AnsiSameText(const S1, S2: string): Boolean;
begin
  Result := AnsiCompareText(S1, S2) = 0;
end;

function AnsiCompareFileName(const S1, S2: string): Integer;
begin
  Result := AnsiCompareStr(S1, S2);
end;

function AnsiLowerCaseFileName(const S: string): string;
begin
  Result := AnsiLowerCase(S);
end;

function AnsiUpperCaseFileName(const S: string): string;
begin
  Result := AnsiUpperCase(S);
end;

function AnsiPos(const Substr, S: string): Integer;
begin
  Result := Pos(Substr, S);
end;

function AnsiQuotedStr(const S: string; Quote: Char): string;
var
  B: JStringBuilder;
  I: Integer;
begin
  B := JStringBuilder.Create;
  B.append(Quote);
  for I := 1 to Length(S) do
  begin
    if S[I] = Quote then B.append(Quote);
    B.append(S[I]);
  end;
  B.append(Quote);
  Result := B.toString;
end;

{ as Delphi 7's: the text between the quote at Src and the one that ends it, a doubled quote inside one quote, Src
  after it; '' when Src is not at a quote. Without an end the text up to its last character but one }
function AnsiExtractQuotedStr(var Src: PChar; Quote: Char): string;
var
  B: JStringBuilder;
begin
  Result := '';
  if (Src = nil) or (Src^ <> Quote) then Exit;
  Inc(Src);
  B := JStringBuilder.Create;
  while Src^ <> #0 do
  begin
    if Src^ = Quote then
    begin
      Inc(Src);
      if Src^ <> Quote then
      begin
        Result := B.toString;
        Exit;
      end;
    end;
    B.append(Src^);
    Inc(Src);
  end;
  if B.length > 0 then B.setLength(B.length - 1);
  Result := B.toString;
end;

function AnsiDequotedStr(const S: string; AQuote: Char): string;
var
  P: PChar;
begin
  P := PChar(S);
  Result := AnsiExtractQuotedStr(P, AQuote);
  if Result = '' then Result := S;
end;

function AnsiLastChar(const S: string): PChar;
begin
  if Length(S) = 0 then Result := nil else Result := @S[Length(S)];
end;

function CompareStr(const S1, S2: string): Integer;
begin
  if S1 < S2 then Result := -1
  else if S1 > S2 then Result := 1
  else Result := 0;
end;

procedure Abort;
begin
  raise EAbort.Create('Operation aborted');
end;

function GetCurrentDir: string;
begin
  Result := JContext(_Activity).getFilesDir.getPath;
end;

function ExpandFileName(const FileName: string): string;
begin
  if (FileName <> '') and (FileName[1] = PathDelim) then Result := FileName
  else Result := IncludeTrailingPathDelimiter(GetCurrentDir) + FileName;
end;

function FileExists(const FileName: string): Boolean;
var
  F: JFile;
begin
  F := JFile.Create(ExpandFileName(FileName));
  Result := F.exists and not F.isDirectory;
end;

function DirectoryExists(const Directory: string): Boolean;
begin
  Result := JFile.Create(ExpandFileName(Directory)).isDirectory;
end;

function DeleteFile(const FileName: string): Boolean;
begin
  Result := JFile.Create(ExpandFileName(FileName)).delete;
end;

function RenameFile(const OldName, NewName: string): Boolean;
begin
  Result := JFile.Create(ExpandFileName(OldName)).renameTo(JFile.Create(ExpandFileName(NewName)));
end;

function CreateDir(const Dir: string): Boolean;
begin
  Result := JFile.Create(ExpandFileName(Dir)).mkdir;
end;

function ForceDirectories(Dir: string): Boolean;
var
  F: JFile;
begin
  F := JFile.Create(ExpandFileName(Dir));
  Result := F.isDirectory or F.mkdirs;
end;

function ExtractFilePath(const FileName: string): string;
var
  I: Integer;
begin
  I := Length(FileName);
  while (I > 0) and (FileName[I] <> PathDelim) do Dec(I);
  Result := Copy(FileName, 1, I);
end;

function ExtractFileDir(const FileName: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(ExtractFilePath(FileName));
end;

function ExtractFileName(const FileName: string): string;
begin
  Result := Copy(FileName, Length(ExtractFilePath(FileName)) + 1, MaxInt);
end;

function ExtractFileExt(const FileName: string): string;
var
  I: Integer;
begin
  I := Length(FileName);
  while (I > 0) and (FileName[I] <> '.') and (FileName[I] <> PathDelim) do Dec(I);
  if (I > 0) and (FileName[I] = '.') then Result := Copy(FileName, I, MaxInt) else Result := '';
end;

function ChangeFileExt(const FileName, Extension: string): string;
begin
  Result := Copy(FileName, 1, Length(FileName) - Length(ExtractFileExt(FileName))) + Extension;
end;

function IncludeTrailingPathDelimiter(const S: string): string;
begin
  if (S <> '') and (S[Length(S)] = PathDelim) then Result := S else Result := S + PathDelim;
end;

function ExcludeTrailingPathDelimiter(const S: string): string;
begin
  Result := S;
  if (Length(Result) > 1) and (Result[Length(Result)] = PathDelim) then Delete(Result, Length(Result), 1);
end;

function TrimLeft(const S: string): string;
var
  I: Integer;
begin
  I := 1;
  while (I <= Length(S)) and (S[I] <= ' ') do Inc(I);
  Result := Copy(S, I, MaxInt);
end;

function TrimRight(const S: string): string;
var
  I: Integer;
begin
  I := Length(S);
  while (I > 0) and (S[I] <= ' ') do Dec(I);
  Result := Copy(S, 1, I);
end;

function QuotedStr(const S: string): string;
begin
  Result := AnsiQuotedStr(S, '''');
end;

function LastDelimiter(const Delimiters, S: string): Integer;
begin
  Result := Length(S);
  while (Result > 0) and (Pos(S[Result], Delimiters) = 0) do Dec(Result);
end;

function IsDelimiter(const Delimiters, S: string; Index: Integer): Boolean;
begin
  Result := (Index > 0) and (Index <= Length(S)) and (Pos(S[Index], Delimiters) > 0);
end;

function StringReplace(const S, OldPattern, NewPattern: string; Flags: TReplaceFlags): string;
var
  Src, Pat: string;
  P, From: Integer;
begin
  Result := '';
  if OldPattern = '' then
  begin
    Result := S;
    Exit;
  end;
  if rfIgnoreCase in Flags then
  begin
    Src := AnsiUpperCase(S);
    Pat := AnsiUpperCase(OldPattern);
  end
  else
  begin
    Src := S;
    Pat := OldPattern;
  end;
  From := 0;
  repeat
    if Length(Src) = 0 then P := -1 else P := JString(Src).indexOf(Pat, From);
    if P < 0 then Break;
    Result := Result + Copy(S, From + 1, P - From) + NewPattern;
    From := P + Length(Pat);
  until not (rfReplaceAll in Flags);
  Result := Result + Copy(S, From + 1, MaxInt);
end;

function StrToInt64(const S: string): Int64;
var
  Code: Integer;
begin
  Val(S, Result, Code);
  if Code <> 0 then raise EConvertError.Create('''' + S + ''' is not a valid integer value');
end;

function StrToInt64Def(const S: string; Default: Int64): Int64;
var
  Code: Integer;
begin
  Val(S, Result, Code);
  if Code <> 0 then Result := Default;
end;

function StrToFloatDef(const S: string; Default: Double): Double;
begin
  try
    Result := StrToFloat(S);
  except
    Result := Default;
  end;
end;

function StrToBool(const S: string): Boolean;
begin
  if SameText(S, 'True') or SameText(S, 'Yes') or SameText(S, '1') then Result := True
  else if SameText(S, 'False') or SameText(S, 'No') or SameText(S, '0') then Result := False
  else raise EConvertError.Create('''' + S + ''' is not a valid boolean value');
end;

{ ---- numbers as text ---- }

{ a number's text at its separator Sep: the whole part and the fraction ('' none) }
procedure SplitNumber(const S: string; Sep: Char; out Whole, Fraction: string);
var
  P: Integer;
begin
  P := Pos(Sep, S);
  if P > 0 then
  begin
    Whole := Copy(S, 1, P - 1);
    Fraction := Copy(S, P + 1, MaxInt);
  end
  else
  begin
    Whole := S;
    Fraction := '';
  end;
end;

{ Value not a number or an infinity: True, S Delphi 7's text of it - NAN, INF, -INF (a NaN is unequal to itself, an
  infinity's difference with itself a NaN) }
function SpecialFloat(Value: Double; out S: string): Boolean;
begin
  Result := True;
  if Value <> Value then S := 'NAN'
  else if Value - Value <> 0 then
  begin
    if Value > 0 then S := 'INF' else S := '-INF';
  end
  else
    Result := False;
end;

{ Value with Digits decimals, rounded half away from zero; Thousands: separators in the whole part }
function FixedStr(Value: Double; Digits: Integer; Thousands: Boolean): string;
var
  P, I: Integer;
  Whole, Fraction, Sign: string;
begin
  if SpecialFloat(Value, Result) then Exit;
  Result := JBigDecimal.valueOf(Value).setScale(Digits, 4).toPlainString;
  Sign := '';
  if (Result <> '') and (Result[1] = '-') then
  begin
    Sign := '-';
    Delete(Result, 1, 1);
  end;
  SplitNumber(Result, '.', Whole, Fraction);
  if Thousands then
  begin
    I := Length(Whole) - 3;
    while I > 0 do
    begin
      Insert(ThousandSeparator, Whole, I + 1);
      I := I - 3;
    end;
  end;
  { -0.00 is 0.00 }
  if (Sign <> '') and (StringReplace(StringReplace(Whole + Fraction, '0', '', [rfReplaceAll]), ThousandSeparator, '',
    [rfReplaceAll]) = '') then
    Sign := '';
  Result := Sign + Whole;
  if Fraction <> '' then Result := Result + DecimalSeparator + Fraction;
end;

{ Value as d.dddE+xxx with Digits digits after the point and at least ExpDigits of the exponent }
function ExpStr(Value: Double; Digits, ExpDigits: Integer): string;
var
  E: Integer;
  M: Double;
  Mant, ES: string;
begin
  if SpecialFloat(Value, Result) then Exit;
  E := 0;
  M := Abs(Value);
  if M <> 0 then
  begin
    E := Trunc(JMath.floor(JMath.log10(M)));
    M := M / JMath.pow(10, E);
    if M >= 10 then
    begin
      M := M / 10;
      Inc(E);
    end;
  end;
  Mant := FixedStr(M, Digits, False);
  if Copy(Mant, 1, 2) = '10' then
  begin
    Inc(E);
    Mant := FixedStr(M / 10, Digits, False);
  end;
  if Value < 0 then Mant := '-' + Mant;
  ES := IntToStr(Abs(E));
  while Length(ES) < ExpDigits do ES := '0' + ES;
  if E < 0 then Result := Mant + 'E-' + ES else Result := Mant + 'E+' + ES;
end;

{ the shortest text of Value: 3.14, 1E20 }
function GeneralStr(Value: Double): string;
var
  P: Integer;
begin
  if SpecialFloat(Value, Result) then Exit;
  if (Value = 0) or ((Abs(Value) >= 1E-5) and (Abs(Value) < 1E15)) then
    Result := JBigDecimal.valueOf(Value).stripTrailingZeros.toPlainString
  else
  begin
    Result := JString.valueOf(Value);
    P := Pos('.0E', Result);
    if P > 0 then Delete(Result, P, 2);
  end;
  if (Pos('.', Result) > 0) and (Pos('E', Result) = 0) then
    while (Length(Result) > 0) and (Result[Length(Result)] = '0') do Delete(Result, Length(Result), 1);
  if (Length(Result) > 0) and (Result[Length(Result)] = '.') then Delete(Result, Length(Result), 1);
  Result := StringReplace(Result, '.', DecimalSeparator, []);
end;

function FloatToStrF(Value: Double; Format: TFloatFormat; Precision, Digits: Integer): string;
begin
  case Format of
    ffExponent: Result := ExpStr(Value, Precision - 1, Digits);
    ffFixed: Result := FixedStr(Value, Digits, False);
    ffNumber: Result := FixedStr(Value, Digits, True);
    ffCurrency: Result := CurrencyString + FixedStr(Value, Digits, True);
  else
    Result := GeneralStr(Value);
  end;
end;

function FormatFloat(const Fmt: string; Value: Double): string;
var
  I, First, Last, MinInt, MinDec, MaxDec, P: Integer;
  Thousands, AfterPoint: Boolean;
  Prefix, Suffix, Pattern, Whole, Fraction: string;
begin
  if SpecialFloat(Value, Result) then Exit;
  First := 0;
  Last := 0;
  for I := 1 to Length(Fmt) do
    if Fmt[I] in ['0', '#', ',', '.'] then
    begin
      if First = 0 then First := I;
      Last := I;
    end;
  if First = 0 then
  begin
    Result := Fmt;
    Exit;
  end;
  Prefix := StringReplace(Copy(Fmt, 1, First - 1), '"', '', [rfReplaceAll]);
  Suffix := StringReplace(Copy(Fmt, Last + 1, MaxInt), '"', '', [rfReplaceAll]);
  Pattern := Copy(Fmt, First, Last - First + 1);
  MinInt := 0;
  MinDec := 0;
  MaxDec := 0;
  Thousands := False;
  AfterPoint := False;
  for I := 1 to Length(Pattern) do
    case Pattern[I] of
      '.': AfterPoint := True;
      ',': if not AfterPoint then Thousands := True;
      '0':
        if AfterPoint then
        begin
          Inc(MinDec);
          Inc(MaxDec);
        end
        else Inc(MinInt);
      '#': if AfterPoint then Inc(MaxDec);
    end;
  Result := FixedStr(Abs(Value), MaxDec, Thousands);
  SplitNumber(Result, DecimalSeparator, Whole, Fraction);
  while (Length(Fraction) > MinDec) and (Fraction[Length(Fraction)] = '0') do Delete(Fraction, Length(Fraction), 1);
  if (Whole = '0') and (MinInt = 0) then Whole := '';
  while Length(StringReplace(Whole, ThousandSeparator, '', [rfReplaceAll])) < MinInt do Whole := '0' + Whole;
  Result := Whole;
  if Fraction <> '' then Result := Result + DecimalSeparator + Fraction;
  if (Value < 0) and (StringReplace(StringReplace(Result, '0', '', [rfReplaceAll]), DecimalSeparator, '', []) <> '') then
    Result := '-' + Result;
  Result := Prefix + Result + Suffix;
end;

function Format(const Fmt: string; const Args: array of const): string;
var
  I, N, Arg, Width, Prec, Num: Integer;
  Left: Boolean;
  C: Char;
  S: string;
  V: Double;

  procedure Bad;
  begin
    raise EConvertError.Create('Format ''' + Fmt + ''' invalid or incompatible with argument');
  end;

  { a number of the format or '*': the next argument's integer (-1: none) }
  function Number: Integer;
  begin
    Result := -1;
    if (I <= N) and (Fmt[I] = '*') then
    begin
      if Arg > High(Args) then Bad;
      Result := Args[Arg].VInteger;
      Inc(Arg);
      Inc(I);
      Exit;
    end;
    while (I <= N) and (Fmt[I] >= '0') and (Fmt[I] <= '9') do
    begin
      if Result < 0 then Result := 0;
      Result := Result * 10 + Ord(Fmt[I]) - Ord('0');
      Inc(I);
    end;
  end;

  function ArgFloat: Double;
  begin
    case Args[Arg].VType of
      vtExtended: Result := Args[Arg].VExtended;
      vtInteger: Result := Args[Arg].VInteger;
      vtInt64: Result := Args[Arg].VInt64;
    else
      Bad;
      Result := 0;
    end;
  end;

begin
  Result := '';
  I := 1;
  N := Length(Fmt);
  Arg := 0;
  while I <= N do
  begin
    C := Fmt[I];
    Inc(I);
    if C <> '%' then
    begin
      Result := Result + C;
      Continue;
    end;
    if (I <= N) and (Fmt[I] = '%') then
    begin
      Result := Result + '%';
      Inc(I);
      Continue;
    end;
    Num := Number;
    if (I <= N) and (Fmt[I] = ':') then
    begin
      Arg := Num;
      Inc(I);
      Num := -1;
    end;
    Left := False;
    if (I <= N) and (Fmt[I] = '-') then
    begin
      Left := True;
      Inc(I);
    end;
    if Num >= 0 then Width := Num else Width := Number;
    Prec := -1;
    if (I <= N) and (Fmt[I] = '.') then
    begin
      Inc(I);
      Prec := Number;
      if Prec < 0 then Prec := 0;
    end;
    if I > N then Bad;
    C := UpCase(Fmt[I]);
    Inc(I);
    if Arg > High(Args) then Bad;
    case C of
      'D', 'U':
        begin
          if Args[Arg].VType = vtInteger then S := IntToStr(Abs(Args[Arg].VInteger))
          else if Args[Arg].VType = vtInt64 then S := IntToStr(Abs(Args[Arg].VInt64))
          else Bad;
          while Length(S) < Prec do S := '0' + S;
          if ((Args[Arg].VType = vtInteger) and (Args[Arg].VInteger < 0)) or
            ((Args[Arg].VType = vtInt64) and (Args[Arg].VInt64 < 0)) then
            S := '-' + S;
        end;
      'X':
        begin
          if Args[Arg].VType <> vtInteger then Bad;
          if Prec < 0 then Prec := 0;
          S := IntToHex(Args[Arg].VInteger, Prec);
        end;
      'F', 'N', 'M':
        begin
          V := ArgFloat;
          if Prec < 0 then Prec := 2;
          if C = 'F' then S := FixedStr(V, Prec, False)
          else if C = 'N' then S := FixedStr(V, Prec, True)
          else S := CurrencyString + FixedStr(V, Prec, True);
        end;
      'E':
        begin
          if Prec < 0 then Prec := 15;
          S := ExpStr(ArgFloat, Prec - 1, 3);
        end;
      'G': S := GeneralStr(ArgFloat);
      'S':
        begin
          case Args[Arg].VType of
            vtAnsiString, vtString: S := Args[Arg].VAnsiString;
            vtChar: S := Args[Arg].VChar;
          else
            Bad;
          end;
          if (Prec >= 0) and (Length(S) > Prec) then S := Copy(S, 1, Prec);
        end;
    else
      Bad;
    end;
    Inc(Arg);
    while Length(S) < Width do
      if Left then S := S + ' ' else S := ' ' + S;
    Result := Result + S;
  end;
end;

{ ---- dates ---- }

function EncodeDate(Year, Month, Day: Word): TDateTime;
var
  A, Y, M: Integer;
begin
  if (Month < 1) or (Month > 12) or (Day < 1) or (Day > 31) then
    raise EConvertError.Create('Invalid argument to date encode');
  A := (14 - Month) div 12;
  Y := Year + 4800 - A;
  M := Month + 12 * A - 3;
  Result := Day + (153 * M + 2) div 5 + 365 * Y + Y div 4 - Y div 100 + Y div 400 - 32045 - 2415019;
end;

function EncodeTime(Hour, Min, Sec, MSec: Word): TDateTime;
begin
  Result := (Hour * 3600000 + Min * 60000 + Sec * 1000 + MSec) / 86400000;
end;

procedure DecodeDate(const DateTime: TDateTime; var Year, Month, Day: Word);
var
  A, B, C, D, E, M: Integer;
begin
  A := Trunc(DateTime) + 2415019 + 32044;
  B := (4 * A + 3) div 146097;
  C := A - 146097 * B div 4;
  D := (4 * C + 3) div 1461;
  E := C - 1461 * D div 4;
  M := (5 * E + 2) div 153;
  Day := E - (153 * M + 2) div 5 + 1;
  Month := M + 3 - 12 * (M div 10);
  Year := 100 * B + D - 4800 + M div 10;
end;

procedure DecodeTime(const DateTime: TDateTime; var Hour, Min, Sec, MSec: Word);
var
  Ms: Integer;
begin
  Ms := Trunc((DateTime - Trunc(DateTime)) * 86400000 + 0.5);
  if Ms >= 86400000 then Ms := 86399999;
  Hour := Ms div 3600000;
  Min := Ms div 60000 mod 60;
  Sec := Ms div 1000 mod 60;
  MSec := Ms mod 1000;
end;

function Now: TDateTime;
var
  Ms: Int64;
begin
  Ms := JSystem.currentTimeMillis;
  Ms := Ms + JTimeZone.getDefault.getOffset(Ms);
  Result := 25569 + Ms / 86400000;
end;

function Date: TDateTime;
begin
  Result := Trunc(Now);
end;

function Time: TDateTime;
var
  N: TDateTime;
begin
  N := Now;
  Result := N - Trunc(N);
end;

function DayOfWeek(const DateTime: TDateTime): Word;
begin
  Result := (Trunc(DateTime) + 6) mod 7 + 1;
end;

function IsLeapYear(Year: Word): Boolean;
begin
  Result := (Year mod 4 = 0) and ((Year mod 100 <> 0) or (Year mod 400 = 0));
end;

function IncMonth(const DateTime: TDateTime; NumberOfMonths: Integer): TDateTime;
var
  Y, M, D: Word;
  Total, Last: Integer;
begin
  DecodeDate(DateTime, Y, M, D);
  Total := Y * 12 + M - 1 + NumberOfMonths;
  Y := Total div 12;
  M := Total mod 12 + 1;
  Last := MonthDays[IsLeapYear(Y)][M];
  if D > Last then D := Last;
  Result := EncodeDate(Y, M, D) + (DateTime - Trunc(DateTime));
end;

function FormatDateTime(const Format: string; DateTime: TDateTime): string;
var
  Y, Mo, D, H, Mi, S, Ms: Word;
  I, N: Integer;
  C, Q: Char;
  AfterHour: Boolean;
  F: string;

  { the run of C at I, upper case not minded: its length, I moved past it }
  function Run: Integer;
  begin
    Result := 0;
    while (I <= N) and (UpCase(F[I]) = UpCase(C)) do
    begin
      Inc(Result);
      Inc(I);
    end;
  end;

  function Two(V: Integer): string;
  begin
    Result := IntToStr(V);
    if V < 10 then Result := '0' + Result;
  end;

begin
  DecodeDate(DateTime, Y, Mo, D);
  DecodeTime(DateTime, H, Mi, S, Ms);
  F := StringReplace(Format, 'c', ShortDateFormat + ' ' + LongTimeFormat, [rfIgnoreCase]);
  Result := '';
  AfterHour := False;
  I := 1;
  N := Length(F);
  while I <= N do
  begin
    C := F[I];
    case UpCase(C) of
      'Y':
        begin
          if Run <= 2 then Result := Result + Two(Y mod 100) else Result := Result + IntToStr(Y);
          AfterHour := False;
        end;
      'M':
        begin
        case Run of
          1: if AfterHour then Result := Result + IntToStr(Mi) else Result := Result + IntToStr(Mo);
          2: if AfterHour then Result := Result + Two(Mi) else Result := Result + Two(Mo);
          3: Result := Result + ShortMonthNames[Mo];
        else
          Result := Result + LongMonthNames[Mo];
        end;
        AfterHour := False;
        end;
      'D':
        begin
          case Run of
            1: Result := Result + IntToStr(D);
            2: Result := Result + Two(D);
            3: Result := Result + ShortDayNames[DayOfWeek(DateTime)];
          else
            Result := Result + LongDayNames[DayOfWeek(DateTime)];
          end;
          AfterHour := False;
        end;
      'H':
        begin
          if Run = 1 then Result := Result + IntToStr(H) else Result := Result + Two(H);
          AfterHour := True;
        end;
      'N':
        if Run = 1 then Result := Result + IntToStr(Mi) else Result := Result + Two(Mi);
      'S':
        if Run = 1 then Result := Result + IntToStr(S) else Result := Result + Two(S);
      'Z':
        begin
          Run;
          Result := Result + Two(Ms div 10) + IntToStr(Ms mod 10);
          if Ms < 100 then Result := Copy(Result, 1, Length(Result) - 3) + '0' + Copy(Result, Length(Result) - 1, 2);
        end;
      '/':
        begin
          Result := Result + DateSeparator;
          Inc(I);
        end;
      ':':
        begin
          Result := Result + TimeSeparator;
          Inc(I);
        end;
      '''', '"':
        begin
          Q := C;
          Inc(I);
          while (I <= N) and (F[I] <> Q) do
          begin
            Result := Result + F[I];
            Inc(I);
          end;
          Inc(I);
        end;
      'A':
        if UpperCase(Copy(F, I, 5)) = 'AM/PM' then
        begin
          if H < 12 then Result := Result + 'AM' else Result := Result + 'PM';
          Inc(I, 5);
        end
        else
        begin
          Result := Result + C;
          Inc(I);
        end;
    else
      Result := Result + C;
      Inc(I);
    end;
  end;
end;

function DateToStr(const DateTime: TDateTime): string;
begin
  Result := FormatDateTime(ShortDateFormat, DateTime);
end;

function TimeToStr(const DateTime: TDateTime): string;
begin
  Result := FormatDateTime(LongTimeFormat, DateTime);
end;

function DateTimeToStr(const DateTime: TDateTime): string;
begin
  Result := DateToStr(DateTime);
  if DateTime - Trunc(DateTime) <> 0 then Result := Result + ' ' + TimeToStr(DateTime);
end;
function TryEncodeDate(Year, Month, Day: Word; out Date: TDateTime): Boolean;
const
  Days: array[1..12] of Integer = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
var
  Last: Integer;
begin
  Result := False;
  Date := 0;
  if (Year < 1) or (Year > 9999) or (Month < 1) or (Month > 12) or (Day < 1) then Exit;
  Last := Days[Month];
  if (Month = 2) and IsLeapYear(Year) then Last := 29;
  if Day > Last then Exit;
  Date := EncodeDate(Year, Month, Day);
  Result := True;
end;

function TryEncodeTime(Hour, Min, Sec, MSec: Word; out Time: TDateTime): Boolean;
begin
  Result := (Hour < 24) and (Min < 60) and (Sec < 60) and (MSec < 1000);
  if Result then Time := EncodeTime(Hour, Min, Sec, MSec) else Time := 0;
end;

{ S's next number from P on (blanks before it skipped): its value and digits; False none }
function ScanNumber(const S: string; var P: Integer; out Value, Digits: Integer): Boolean;
begin
  while (P <= Length(S)) and (S[P] = ' ') do Inc(P);
  Value := 0;
  Digits := 0;
  while (P <= Length(S)) and (S[P] >= '0') and (S[P] <= '9') and (Digits < 9) do
  begin
    Value := Value * 10 + Ord(S[P]) - Ord('0');
    Inc(P);
    Inc(Digits);
  end;
  Result := Digits > 0;
end;

{ DateSeparator at P: skipped (Delphi 7 takes no other) }
function ScanDateSep(const S: string; var P: Integer): Boolean;
begin
  while (P <= Length(S)) and (S[P] = ' ') do Inc(P);
  Result := (P <= Length(S)) and (S[P] = DateSeparator);
  if Result then Inc(P);
end;

function ScanDate(const S: string; var P: Integer; out Value: TDateTime): Boolean;
var
  N: array[0..2] of Integer;
  L: array[0..2] of Integer;
  Count, I, Y, M, D, Ys, Ms, Ds, Order, YearLen: Integer;
  F: string;
  Y0, M0, D0: Word;
begin
  Result := False;
  Value := 0;
  Count := 0;
  while Count < 3 do
  begin
    if not ScanNumber(S, P, N[Count], L[Count]) then Break;
    Inc(Count);
    if (Count < 3) and not ScanDateSep(S, P) then Break;
  end;
  if Count < 2 then Exit;
  { the order of day, month and year in ShortDateFormat }
  F := LowerCase(ShortDateFormat);
  Ds := Pos('d', F);
  Ms := Pos('m', F);
  Ys := Pos('y', F);
  if Ys = 0 then Ys := MaxInt;
  DecodeDate(Date, Y0, M0, D0);
  if Count = 2 then
  begin
    Y := Y0;
    YearLen := 4;
    if Ms < Ds then
    begin
      M := N[0];
      D := N[1];
    end
    else
    begin
      D := N[0];
      M := N[1];
    end;
  end
  else
  begin
    { the year's place among the three, then day and month in their order }
    if (Ys < Ms) and (Ys < Ds) then Order := 0 else if (Ys > Ms) and (Ys > Ds) then Order := 2 else Order := 1;
    Y := N[Order];
    YearLen := L[Order];
    if Order = 0 then I := 1 else I := 0;
    if Ms < Ds then
    begin
      M := N[I];
      if I + 1 = Order then D := N[I + 2] else D := N[I + 1];
    end
    else
    begin
      D := N[I];
      if I + 1 = Order then M := N[I + 2] else M := N[I + 1];
    end;
  end;
  if YearLen <= 2 then
    if Y < 50 then Inc(Y, 2000) else Inc(Y, 1900);
  Result := TryEncodeDate(Y, M, D, Value);
end;

function ScanTime(const S: string; var P: Integer; out Value: TDateTime): Boolean;
var
  H, N, Sec, Ms, L: Integer;
  Rest: string;
begin
  Result := False;
  Value := 0;
  N := 0;
  Sec := 0;
  Ms := 0;
  if not ScanNumber(S, P, H, L) then Exit;
  if (P <= Length(S)) and ((S[P] = TimeSeparator) or (S[P] = ':')) then
  begin
    Inc(P);
    if not ScanNumber(S, P, N, L) then Exit;
    if (P <= Length(S)) and ((S[P] = TimeSeparator) or (S[P] = ':')) then
    begin
      Inc(P);
      if not ScanNumber(S, P, Sec, L) then Exit;
      if (P <= Length(S)) and (S[P] = '.') then
      begin
        Inc(P);
        if not ScanNumber(S, P, Ms, L) then Exit;
      end;
    end;
  end;
  Rest := UpperCase(Trim(Copy(S, P, MaxInt)));
  if (Rest = 'AM') or (Rest = 'PM') then
  begin
    if (H = 0) or (H > 12) then Exit;
    if H = 12 then H := 0;
    if Rest = 'PM' then Inc(H, 12);
    P := Length(S) + 1;
  end;
  Result := TryEncodeTime(H, N, Sec, Ms, Value);
end;

function TryStrToDate(const S: string; out Value: TDateTime): Boolean;
var
  P: Integer;
begin
  P := 1;
  Result := ScanDate(S, P, Value) and (Trim(Copy(S, P, MaxInt)) = '');
end;

function TryStrToTime(const S: string; out Value: TDateTime): Boolean;
var
  P: Integer;
begin
  P := 1;
  Result := ScanTime(S, P, Value) and (Trim(Copy(S, P, MaxInt)) = '');
end;

function TryStrToDateTime(const S: string; out Value: TDateTime): Boolean;
var
  P, Q: Integer;
  T: TDateTime;
begin
  P := 1;
  if not ScanDate(S, P, Value) then
  begin
    Result := TryStrToTime(S, Value);
    Exit;
  end;
  Result := Trim(Copy(S, P, MaxInt)) = '';
  if Result then Exit;
  Q := P;
  Result := ScanTime(S, Q, T) and (Trim(Copy(S, Q, MaxInt)) = '');
  if Result then
    if Value < 0 then Value := Value - T else Value := Value + T;
end;

function StrToDate(const S: string): TDateTime;
begin
  if not TryStrToDate(S, Result) then raise EConvertError.Create('''' + S + ''' is not a valid date');
end;

function StrToTime(const S: string): TDateTime;
begin
  if not TryStrToTime(S, Result) then raise EConvertError.Create('''' + S + ''' is not a valid time');
end;

function StrToDateTime(const S: string): TDateTime;
begin
  if not TryStrToDateTime(S, Result) then raise EConvertError.Create('''' + S + ''' is not a valid date and time');
end;

function StrToDateDef(const S: string; const Default: TDateTime): TDateTime;
begin
  if not TryStrToDate(S, Result) then Result := Default;
end;

function StrToTimeDef(const S: string; const Default: TDateTime): TDateTime;
begin
  if not TryStrToTime(S, Result) then Result := Default;
end;

function StrToDateTimeDef(const S: string; const Default: TDateTime): TDateTime;
begin
  if not TryStrToDateTime(S, Result) then Result := Default;
end;

{ System's I/O error raised as Delphi 7 raises it }
{ System's variant that cannot be converted }
procedure RaiseVariantError(const Msg: string);
begin
  raise EVariantTypeCastError.Create(Msg);
end;

procedure RaiseIOError(Code: Integer);
var
  E: EInOutError;
  S: string;
begin
  case Code of
    2: S := 'File not found';
    3: S := 'Invalid filename';
    5: S := 'File access denied';
    100: S := 'Read beyond end of file';
    101: S := 'Disk full';
    102: S := 'File not assigned';
    103: S := 'File not open';
    104: S := 'File not open for input';
    105: S := 'File not open for output';
    106: S := 'Invalid numeric input';
  else
    S := Format('I/O error %d', [Code]);
  end;
  E := EInOutError.Create(S);
  E.ErrorCode := Code;
  raise E;
end;

{ the calls are the compiler's AllocMem, a block of the type the pointer assigned points at; this one, a routine's
  address taken, gives bytes }
function AllocMem(Size: Cardinal): Pointer;
begin
  GetMem(Result, Size);
end;

function CompareMem(P1, P2: Pointer; Length: Integer): Boolean;
begin
  Result := _UCompare(TPtr(P1), TPtr(P2), Length);
end;

function StrLen(const Str: PChar): Cardinal;
var
  P: PChar;
begin
  Result := 0;
  if Str = nil then Exit;
  P := Str;
  while P^ <> #0 do
  begin
    Inc(P);
    Inc(Result);
  end;
end;

function StrEnd(const Str: PChar): PChar;
begin
  Result := Str;
  while Result^ <> #0 do Inc(Result);
end;

function StrMove(Dest: PChar; const Source: PChar; Count: Cardinal): PChar;
var
  I, N: Integer;
begin
  Result := Dest;
  N := Count;
  { overlapping: from the end when Dest lies after Source }
  if Dest > Source then
    for I := N - 1 downto 0 do Dest[I] := Source[I]
  else
    for I := 0 to N - 1 do Dest[I] := Source[I];
end;

function StrCopy(Dest: PChar; const Source: PChar): PChar;
begin
  Result := StrMove(Dest, Source, StrLen(Source) + 1);
end;

function StrECopy(Dest: PChar; const Source: PChar): PChar;
begin
  Result := StrEnd(StrCopy(Dest, Source));
end;

function StrLCopy(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
var
  I, N: Integer;
begin
  Result := Dest;
  N := MaxLen;
  I := 0;
  while (I < N) and (Source[I] <> #0) do
  begin
    Dest[I] := Source[I];
    Inc(I);
  end;
  Dest[I] := #0;
end;

function StrPCopy(Dest: PChar; const Source: string): PChar;
begin
  Result := StrLCopy(Dest, PChar(Source), Length(Source));
end;

function StrPLCopy(Dest: PChar; const Source: string; MaxLen: Cardinal): PChar;
begin
  Result := StrLCopy(Dest, PChar(Source), MaxLen);
end;

function StrCat(Dest: PChar; const Source: PChar): PChar;
begin
  StrCopy(StrEnd(Dest), Source);
  Result := Dest;
end;

function StrLCat(Dest: PChar; const Source: PChar; MaxLen: Cardinal): PChar;
var
  L, N: Integer;
begin
  L := StrLen(Dest);
  N := MaxLen;
  if L < N then StrLCopy(Dest + L, Source, N - L);
  Result := Dest;
end;

{ up to MaxLen characters of two PChars compared, in upper case when IgnoreCase }
function CompareChars(Str1, Str2: PChar; MaxLen: Integer; IgnoreCase: Boolean): Integer;
var
  I: Integer;
begin
  Result := 0;
  I := 0;
  while I < MaxLen do
  begin
    if IgnoreCase then Result := Ord(UpChar(Str1[I])) - Ord(UpChar(Str2[I]))
    else Result := Ord(Str1[I]) - Ord(Str2[I]);
    if (Result <> 0) or (Str1[I] = #0) then Exit;
    Inc(I);
  end;
end;

function StrComp(const Str1, Str2: PChar): Integer;
begin
  Result := CompareChars(Str1, Str2, MaxInt, False);
end;

{ up to MaxLen characters of a PChar (-1: all) as a string }
function PCharText(P: PChar; MaxLen: Integer): string;
begin
  Result := StrPas(P);
  if (MaxLen >= 0) and (Length(Result) > MaxLen) then Result := Copy(Result, 1, MaxLen);
end;

function AnsiStrComp(S1, S2: PChar): Integer;
begin
  Result := AnsiCompareStr(PCharText(S1, -1), PCharText(S2, -1));
end;

function AnsiStrIComp(S1, S2: PChar): Integer;
begin
  Result := AnsiCompareText(PCharText(S1, -1), PCharText(S2, -1));
end;

function AnsiStrLComp(S1, S2: PChar; MaxLen: Cardinal): Integer;
begin
  Result := AnsiCompareStr(PCharText(S1, MaxLen), PCharText(S2, MaxLen));
end;

function AnsiStrLIComp(S1, S2: PChar; MaxLen: Cardinal): Integer;
begin
  Result := AnsiCompareText(PCharText(S1, MaxLen), PCharText(S2, MaxLen));
end;

{ each character of Str in the locale's upper or lower case (the first of a case that is longer: German's sharp s) }
function AnsiStrCase(Str: PChar; Upper: Boolean): PChar;
var
  P: PChar;
  S: string;
begin
  Result := Str;
  P := Str;
  while P^ <> #0 do
  begin
    if Upper then S := AnsiUpperCase(P^) else S := AnsiLowerCase(P^);
    P^ := S[1];
    Inc(P);
  end;
end;

function AnsiStrLower(Str: PChar): PChar;
begin
  Result := AnsiStrCase(Str, False);
end;

function AnsiStrUpper(Str: PChar): PChar;
begin
  Result := AnsiStrCase(Str, True);
end;

function AnsiStrLastChar(P: PChar): PChar;
begin
  Result := StrEnd(P);
  if Result <> P then Dec(Result);
end;

function AnsiStrPos(Str, SubStr: PChar): PChar;
begin
  Result := StrPos(Str, SubStr);
end;

function AnsiStrScan(Str: PChar; Chr: Char): PChar;
begin
  Result := StrScan(Str, Chr);
end;

function AnsiStrRScan(Str: PChar; Chr: Char): PChar;
begin
  Result := StrRScan(Str, Chr);
end;

function StrIComp(const Str1, Str2: PChar): Integer;
begin
  Result := CompareChars(Str1, Str2, MaxInt, True);
end;

function StrLComp(const Str1, Str2: PChar; MaxLen: Cardinal): Integer;
begin
  Result := CompareChars(Str1, Str2, MaxLen, False);
end;

function StrLIComp(const Str1, Str2: PChar; MaxLen: Cardinal): Integer;
begin
  Result := CompareChars(Str1, Str2, MaxLen, True);
end;

function StrScan(const Str: PChar; Chr: Char): PChar;
begin
  Result := Str;
  while Result^ <> Chr do
  begin
    if Result^ = #0 then
    begin
      Result := nil;
      Exit;
    end;
    Inc(Result);
  end;
end;

function StrRScan(const Str: PChar; Chr: Char): PChar;
var
  P: PChar;
begin
  Result := nil;
  P := Str;
  repeat
    if P^ = Chr then Result := P;
    if P^ = #0 then Exit;
    Inc(P);
  until False;
end;

function StrPos(const Str1, Str2: PChar): PChar;
var
  L: Integer;
begin
  Result := nil;
  if (Str1 = nil) or (Str2 = nil) or (Str2^ = #0) then Exit;
  L := StrLen(Str2);
  Result := Str1;
  while Result^ <> #0 do
  begin
    if CompareChars(Result, Str2, L, False) = 0 then Exit;
    Inc(Result);
  end;
  Result := nil;
end;

function StrUpper(Str: PChar): PChar;
var
  P: PChar;
begin
  Result := Str;
  P := Str;
  while P^ <> #0 do
  begin
    P^ := UpChar(P^);
    Inc(P);
  end;
end;

function StrLower(Str: PChar): PChar;
var
  P: PChar;
begin
  Result := Str;
  P := Str;
  while P^ <> #0 do
  begin
    if (P^ >= 'A') and (P^ <= 'Z') then P^ := Chr(Ord(P^) + 32);
    Inc(P);
  end;
end;

function StrPas(const Str: PChar): string;
begin
  Result := Str;
end;

function StrAlloc(Size: Cardinal): PChar;
var
  A: array of Char;
begin
  if Size = 0 then SetLength(A, 1) else SetLength(A, Size);
  Result := @A[0];
end;

function StrNew(const Str: PChar): PChar;
begin
  if Str = nil then Result := nil else Result := StrCopy(StrAlloc(StrLen(Str) + 1), Str);
end;

{ the garbage collector frees it }
procedure StrDispose(Str: PChar);
begin
end;

procedure FreeAndNil(var Obj);
var
  P: TPtr;
  A: TJObjectArray;
  O: TObject;
begin
  P := TPtr(@Obj);
  A := TJObjectArray(P.A);
  O := TObject(A[P.I]);
  A[P.I] := nil;
  if O <> nil then O.Free;
end;

{ Obj when it implements the interface IID names, else nil; into the variable P points at when there is one }
function SupportsObj(Obj: JObject; const IID: TGUID; P: TPtr): Boolean;
var
  Cls: JClass;
begin
  Cls := _IntfClass(IID);
  Result := (Obj <> nil) and (Cls <> nil) and Cls.isInstance(Obj);
  if P = nil then Exit;
  if Result then
    TJObjectArray(P.A)[P.I] := Obj
  else
    TJObjectArray(P.A)[P.I] := nil;
end;

function Supports(const Instance: IInterface; const IID: TGUID; out Intf): Boolean;
begin
  Result := SupportsObj(Instance, IID, TPtr(@Intf));
end;

function Supports(const Instance: TObject; const IID: TGUID; out Intf): Boolean;
begin
  Result := SupportsObj(Instance, IID, TPtr(@Intf));
end;

function Supports(const Instance: IInterface; const IID: TGUID): Boolean;
begin
  Result := SupportsObj(Instance, IID, nil);
end;

function Supports(const Instance: TObject; const IID: TGUID): Boolean;
begin
  Result := SupportsObj(Instance, IID, nil);
end;

function Supports(const AClass: TClass; const IID: TGUID): Boolean;
var
  Cls: JClass;
begin
  Cls := _IntfClass(IID);
  Result := (AClass <> nil) and (Cls <> nil) and Cls.isAssignableFrom(AClass);
end;

function IsEqualGUID(const Guid1, Guid2: TGUID): Boolean;
begin
  Result := _SameGuid(Guid1, Guid2);
end;

function GUIDToString(const GUID: TGUID): string;
var
  I: Integer;
begin
  Result := '{' + IntToHex(GUID.D1, 8) + '-' + IntToHex(GUID.D2, 4) + '-' + IntToHex(GUID.D3, 4) + '-';
  for I := 0 to 7 do
  begin
    if I = 2 then Result := Result + '-';
    Result := Result + IntToHex(GUID.D4[I], 2);
  end;
  Result := Result + '}';
end;

function StringToGUID(const S: string): TGUID;
begin
  if not _GuidOf(S, Result) then raise EConvertError.Create('''' + S + ''' is not a valid GUID value');
end;

function JavaException(E: JThrowable): Exception;
var
  Detail: string;
begin
  Detail := E.getMessage;
  if E is JNullPointerException then
  begin
    if Detail = '' then Result := EAccessViolation.Create('Access violation')
    else Result := EAccessViolation.Create('Access violation: ' + Detail);
  end
  else if E is JArithmeticException then Result := EDivByZero.Create('Division by zero')
  else if (E is JIndexOutOfBoundsException) or (E is JArrayIndexOutOfBoundsException) then
    Result := ERangeError.Create('Range check error')
  else if E is JClassCastException then Result := EInvalidCast.Create('Invalid class typecast')
  else if E is JOutOfMemoryError then Result := EOutOfMemory.Create('Out of memory')
  else if E is JStackOverflowError then Result := EStackOverflow.Create('Stack overflow')
  else Result := Exception.Create(E.toString);
end;

function JavaExceptObject(E: JThrowable): TObject;
begin
  Result := JavaException(E);
end;

initialization
  FileNameHook := ExpandFileName;
  ExceptObjectHook := JavaExceptObject;
  IOErrorHook := RaiseIOError;
  VarErrorHook := RaiseVariantError;
  FloatTextHook := FloatToStr;
  DateTextHook := DateTimeToStr;
end.
