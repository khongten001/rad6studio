{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d6studio                }
{                                                          }
{**********************************************************}

unit System;

{ D6 Studio's System unit for Android programs: TObject, the Java classes the runtime needs, and the routines the
  compiler's code calls (_StrCat, _Raise ...). Every program and unit uses it.

  Its helpers never use the string operators the compiler turns into calls of them: strings are compared with nil and
  handled through Java's String. A nil string is the empty string. }

interface

type
  TBytes = array of Byte;

  {$JAVA 'java/lang/Class'}
  JClass = class;
  {$JAVA 'java/lang/reflect/Method'}
  JMethod = class;
  TJMethodArray = array of JMethod;
  TJClassArray = array of JClass;

  {$JAVA 'java/lang/Object'}
  JObject = class
  public
    constructor Create;
    function toString: string;
    function equals(O: JObject): Boolean;
    function hashCode: Integer;
    function getClass: JClass;
  end;

  {$JAVA 'java/lang/Class'}
  JClass = class(JObject)
  public
    { the class of the Java name Name ('a.b.C') }
    class function forName(Name: string): JClass;
    function getName: string;
    function getSimpleName: string;
    function newInstance: JObject;
    function isInstance(O: JObject): Boolean;
    function isAssignableFrom(C: JClass): Boolean;
    function getMethods: TJMethodArray;
    function getComponentType: JClass;
    function getSuperclass: JClass;
  end;

  {$JAVA 'java/lang/CharSequence'}
  JCharSequence = interface
    function length: Integer;
    function charAt(Index: Integer): Char;
    function toString: string;
    function subSequence(Start, Stop: Integer): JCharSequence;
  end;

  {$JAVA 'java/lang/String'}
  JString = class(JObject, JCharSequence)
  public
    function length: Integer;
    function charAt(Index: Integer): Char;
    function substring(BeginIndex, EndIndex: Integer): string; overload;
    function substring(BeginIndex: Integer): string; overload;
    function indexOf(S: string): Integer; overload;
    function indexOf(S: string; FromIndex: Integer): Integer; overload;
    function lastIndexOf(S: string): Integer;
    function concat(S: string): string;
    function equals(O: JObject): Boolean;
    function equalsIgnoreCase(S: string): Boolean;
    function compareTo(S: string): Integer;
    function compareToIgnoreCase(S: string): Integer;
    function toUpperCase: string;
    function toLowerCase: string;
    function trim: string;
    function replace(Target, Replacement: JCharSequence): string;
    function startsWith(S: string): Boolean;
    function endsWith(S: string): Boolean;
    class function valueOf(I: Integer): string; overload;
    class function valueOf(C: Char): string; overload;
    class function valueOf(J: Int64): string; overload;
    class function valueOf(D: Double): string; overload;
    class function valueOf(Z: Boolean): string; overload;
    class function valueOf(O: JObject): string; overload;
    constructor Create(Bytes: TBytes; Offset, Count: Integer; CharsetName: string);
    function getBytes(CharsetName: string): TBytes;
    function toString: string;
  end;

  {$JAVA 'java/lang/StringBuilder'}
  JStringBuilder = class(JObject)
  public
    constructor Create;
    function append(S: string): JStringBuilder; overload;
    function append(C: Char): JStringBuilder; overload;
    function append(I: Integer): JStringBuilder; overload;
    function length: Integer;
    function charAt(Index: Integer): Char;
    procedure setCharAt(Index: Integer; C: Char);
    procedure setLength(NewLength: Integer);
    function toString: string;
  end;

  {$JAVA 'java/util/BitSet'}
  JBitSet = class(JObject)
  public
    constructor Create;
    function get(I: Integer): Boolean;
    procedure flip(I: Integer);
    procedure clear(I: Integer);
    procedure andNot(S: JBitSet);
    function nextSetBit(I: Integer): Integer;
    function clone: JObject;
    function equals(O: JObject): Boolean;
  end;

  {$JAVA 'java/lang/Throwable'}
  JThrowable = class(JObject)
  public
    constructor Create(Msg: string);
    function getMessage: string;
    function toString: string;
  end;

  {$JAVA 'java/lang/RuntimeException'}
  JRuntimeException = class(JThrowable)
  public
    constructor Create; overload;
    constructor Create(Msg: string); overload;
  end;

  {$JAVA 'android/util/Log'}
  JLog = class(JObject)
  public
    class function i(Tag, Msg: string): Integer;
    class function e(Tag, Msg: string): Integer; overload;
    class function e(Tag, Msg: string; Tr: JThrowable): Integer; overload;
  end;

  {$JAVA 'java/lang/Runnable'}
  JRunnable = interface
    procedure run;
  end;

  { a thread of the program: TThread's (Classes), Sleep's and GetCurrentThreadId's (Windows) }
  {$JAVA 'java/lang/Thread'}
  JThread = class(JObject)
  public
    constructor Create(Target: JRunnable);
    class function currentThread: JThread;
    class procedure sleep(Millis: Int64);
    function getId: Int64;
    procedure start;
    procedure join(Millis: Int64);
    function isAlive: Boolean;
    procedure setPriority(Priority: Integer);
    function getPriority: Integer;
  end;

  { a condition of a lock: what TEvent (SyncObjs) and Synchronize (Classes) wait for }
  {$JAVA 'java/util/concurrent/locks/Condition'}
  JCondition = interface
    procedure await;
    { at most Nanos; what is left of them (0 or less: the time ran out) }
    function awaitNanos(Nanos: Int64): Int64;
    procedure signal;
    procedure signalAll;
  end;

  { a lock its thread may take again: TCriticalSection's (SyncObjs), the runtime's own shared state's }
  {$JAVA 'java/util/concurrent/locks/ReentrantLock'}
  JReentrantLock = class(JObject)
  public
    constructor Create;
    procedure lock;
    procedure unlock;
    function tryLock: Boolean;
    function newCondition: JCondition;
  end;

  { a flag the threads see at once: TThread.Terminated (Classes) }
  {$JAVA 'java/util/concurrent/atomic/AtomicBoolean'}
  JAtomicBoolean = class(JObject)
  public
    constructor Create;
    function get: Boolean;
    function getAndSet(Value: Boolean): Boolean;
  end;

  {$JAVA 'java/lang/Integer'}
  JInteger = class(JObject)
  public
    class function parseInt(S: string): Integer;
    class function toHexString(I: Integer): string;
    class function valueOf(I: Integer): JInteger;
    function intValue: Integer;
  end;

  {$JAVA 'java/lang/ref/WeakReference'}
  JWeakReference = class(JObject)
  public
    constructor Create(O: JObject);
    function get: JObject;
  end;

  {$JAVA 'java/util/HashMap'}
  JHashMap = class(JObject)
  public
    constructor Create;
    function get(Key: JObject): JObject;
    function put(Key, Value: JObject): JObject;
  end;

  {$JAVA 'java/util/WeakHashMap'}
  JWeakHashMap = class(JObject)
  public
    constructor Create;
    function get(Key: JObject): JObject;
    function put(Key, Value: JObject): JObject;
  end;

  {$JAVA 'java/io/File'}
  JFile = class(JObject)
  public
    constructor Create(Path: string);
    function exists: Boolean;
    function isDirectory: Boolean;
    function delete: Boolean;
    function renameTo(Dest: JFile): Boolean;
    function mkdir: Boolean;
    function mkdirs: Boolean;
    function getPath: string;
    function length: Int64;
    function setReadOnly: Boolean;
  end;

  {$JAVA 'java/io/RandomAccessFile'}
  JRandomAccessFile = class(JObject)
  public
    constructor Create(Name, Mode: string);
    function length: Int64;
    procedure readFully(B: TBytes);
    function read(B: TBytes; Off, Len: Integer): Integer;
    procedure write(B: TBytes; Off, Len: Integer);
    procedure setLength(NewLength: Int64);
    procedure seek(Pos: Int64);
    function getFilePointer: Int64;
    procedure close;
  end;

  {$JAVA 'java/nio/ByteOrder'}
  JByteOrder = class(JObject)
  public
    class function nativeOrder: JByteOrder;
  end;

  { the bytes of a record in a typed file, raw memory: Delphi 7's layout, little-endian (the compiler's $put / $get
    write and read a record's fields through it) }
  {$JAVA 'java/nio/ByteBuffer'}
  JByteBuffer = class(JObject)
  public
    class function wrap(B: TBytes): JByteBuffer;
    function order(O: JByteOrder): JByteBuffer;
    function get(Dst: TBytes): JByteBuffer; overload;
    function get(Dst: TBytes; Offset, Length: Integer): JByteBuffer; overload;
    function put(Src: TBytes; Offset, Length: Integer): JByteBuffer;
    function capacity: Integer;
    function getInt(Index: Integer): Integer;
    function putInt(Index, Value: Integer): JByteBuffer;
  end;

  {$JAVA 'java/lang/Long'}
  JLong = class(JObject)
  public
    class function parseLong(S: string): Int64;
    class function valueOf(L: Int64): JLong;
    function longValue: Int64;
  end;

  {$JAVA 'java/lang/Boolean'}
  JBoolean = class(JObject)
  public
    class function valueOf(B: Boolean): JBoolean;
    function booleanValue: Boolean;
  end;

  {$JAVA 'java/lang/Double'}
  JDouble = class(JObject)
  public
    class function parseDouble(S: string): Double;
    class function valueOf(D: Double): JDouble;
    function doubleValue: Double;
    class function doubleToRawLongBits(D: Double): Int64;
    class function longBitsToDouble(L: Int64): Double;
  end;

  {$JAVA 'java/lang/Float'}
  JFloat = class(JObject)
  public
    class function floatToRawIntBits(F: Single): Integer;
    class function intBitsToFloat(I: Integer): Single;
  end;

  {$JAVA 'java/lang/Math'}
  JMath = class(JObject)
  public
    class function sqrt(D: Double): Double;
    class function sin(D: Double): Double;
    class function cos(D: Double): Double;
    class function tan(D: Double): Double;
    class function asin(D: Double): Double;
    class function acos(D: Double): Double;
    class function atan(D: Double): Double;
    class function atan2(Y, X: Double): Double;
    class function exp(D: Double): Double;
    class function log(D: Double): Double;
    class function log10(D: Double): Double;
    class function pow(A, B: Double): Double;
    class function floor(D: Double): Double;
    class function ceil(D: Double): Double;
    class function random: Double;
  end;

  {$JAVA 'java/lang/System'}
  JSystem = class(JObject)
  public
    class function currentTimeMillis: Int64;
    class function nanoTime: Int64;
  end;

  TJObjectArray = array of JObject;


  {$JAVA 'java/lang/reflect/Method'}
  JMethod = class(JObject)
  public
    function getName: string;
    function getParameterTypes: TJClassArray;
    function invoke(Obj: JObject; Args: TJObjectArray): JObject;
  end;

  {$JAVA 'java/lang/reflect/InvocationTargetException'}
  JInvocationTargetException = class(JThrowable)
  public
    function getCause: JThrowable;
  end;

  { the root of the program's classes }
  TObject = class(JObject)
  public
    constructor Create;
    destructor Destroy; virtual;
    procedure Free;
    { as Delphi 7's: after the constructor that made the object (the compiler calls it), before Free's Destroy }
    procedure AfterConstruction; virtual;
    procedure BeforeDestruction; virtual;
    function ClassName: string;
    function ClassType: JClass;
    function InheritsFrom(AClass: JClass): Boolean;
    { the text an unhandled exception shows: its class's name; Exception adds its message }
    function _Describe: string; virtual;
  end;

  TClass = class of TObject;

  { the root of the interfaces a program declares: a Java interface with nothing of its own - an interface is no
    reference counted on Android, the garbage collector keeps an object while anything refers to it }
  IInterface = interface
  end;
  IUnknown = IInterface;
  { Automation's interface, as Delphi 7's: a COM control's events name it (TWebBrowser's pDisp, nil on Android) }
  IDispatch = interface(IInterface)
  end;
  { Windows' Booleans of 1, 2 and 4 bytes: a Boolean on Android }
  ByteBool = Boolean;
  WordBool = Boolean;
  LongBool = Boolean;

  { an interface's identification, as Delphi 7's; an interface type where a TGUID is expected gives its own and
    names its Java interface for Supports (_IntfGuid) }
  TGUID = record
    D1: LongWord;
    D2: Word;
    D3: Word;
    D4: array[0..7] of Byte;
  end;
  PGUID = ^TGUID;

  { a class that implements interfaces; RefCount stays 0: nothing counts references on Android }
  TInterfacedObject = class(TObject, IInterface)
  protected
    FRefCount: Integer;
  public
    property RefCount: Integer read FRefCount;
  end;

  { a method pointer: the object (nil for a routine of a unit), the class it is called on, the method's name and
    number of arguments; called through Java's reflection }
  TMethod = class(TObject)
  public
    Data: JObject;
    Cls: JClass;
    Name: string;
    Count: Integer;
    Method: JMethod;
  end;

  { a typed pointer: the array its element is in (int[], Object[] ...) and the element's index - New makes an array of
    one; P^ is the element. A pointer is a value: what moves it makes a new one }
  TPtr = class(TObject)
  public
    A: JObject;
    I: Integer;
    { an element's size in Delphi 7's bytes where the compiler knew it (0: by the array's kind) - the bytes of an
      untyped parameter, Move, FillChar, CompareMem }
    Size: Integer;
    { a view - memory read as another type than it holds (PInteger(@Bytes)^, absolute over another type): A is an array
      of the pointer's own type over the bytes of Src from its byte Off on; P^ takes its element from them first and
      gives it back after a store }
    Src: TPtr;
    Off: Integer;
    { the elements are references - a string, a dynamic array, an object: their bytes are Delphi 7's pointer, 4 of them,
      the handle Integer(Obj) gives }
    Ref: Boolean;
  end;

  { a file variable - TextFile, file of T, file: its name (AssignFile), its mode, its record's size (a typed file's
    record in Delphi 7's layout, an untyped file's block), Java's file; a text file read whole at Reset, written through
    Buf until CloseFile or Flush }
  TFileVar = class(TObject)
  public
    Name: string;
    Mode: Integer;
    RecSize: Integer;
    IsText: Boolean;
    Raf: JRandomAccessFile;
    Text: string;
    Pos: Integer;
    Buf: JStringBuilder;
  end;

  { a raised object that is no Java Throwable, thrown inside one }
  TPascalThrow = class(JRuntimeException)
  public
    Obj: TObject;
    function getMessage: string; override;
  end;

  { a throwable that is no error - Halt's, a modal loop's end (Forms) -: no handler of a class catches it, only a bare
  except or a finally, as in Delphi 7 }
  TFlowThrow = class(JRuntimeException)
  end;

type
  { a date and time: days since 1899-12-30, the time of day as the fraction }
  { types of their own, as Delphi 7's: a TDateTime in a Variant is a varDate }
  TDateTime = type Double;
  TDate = type TDateTime;
  TTime = type TDateTime;

  { Delphi 7's pointers to the simple types }
  PLongint = ^Longint;
  PInteger = ^Integer;
  PCardinal = ^Cardinal;
  PWord = ^Word;
  PSmallInt = ^SmallInt;
  PByte = ^Byte;
  PShortInt = ^ShortInt;
  PLongWord = ^LongWord;
  PInt64 = ^Int64;
  PSingle = ^Single;
  PDouble = ^Double;
  PDate = ^Double;
  PExtended = ^Extended;
  PCurrency = ^Currency;
  PBoolean = ^Boolean;
  PDateTime = ^TDateTime;
  PAnsiString = ^AnsiString;
  PWideString = ^WideString;
  PString = PAnsiString;
  PVariant = ^Variant;
  POleVariant = ^OleVariant;
  PPointer = ^Pointer;
  PPChar = ^PChar;

  { an element of an array of const: its kind (vtInteger ...) and its value in the field of that kind - no overlay,
    so VExtended is a Double, VAnsiString / VString a string, VObject an object }
  TVarRec = record
    VType: Integer;
    VInteger: Integer;
    VBoolean: Boolean;
    VChar: Char;
    VExtended: Double;
    VInt64: Int64;
    VAnsiString: string;
    VObject: TObject;
  end;

const
  { Delphi 7's line break on Windows, which the programs' texts keep }
  sLineBreak = #13#10;

  { TVarRec.VType, Delphi's values }
  vtInteger = 0;
  vtBoolean = 1;
  vtChar = 2;
  vtExtended = 3;
  vtString = 4;
  vtPointer = 5;
  vtPChar = 6;
  vtObject = 7;
  vtClass = 8;
  vtWideChar = 9;
  vtPWideChar = 10;
  vtAnsiString = 11;
  vtCurrency = 12;
  vtVariant = 13;
  vtInterface = 14;
  vtWideString = 15;
  vtInt64 = 16;

{ arithmetic of reals, through java.lang.Math }
function Sqrt(X: Double): Double;
function Sin(X: Double): Double;
function Cos(X: Double): Double;
function ArcTan(X: Double): Double;
function Exp(X: Double): Double;
function Ln(X: Double): Double;
function Pi: Double;
function Sqr(X: Integer): Integer; overload;
function Sqr(X: Double): Double; overload;
function Int(X: Double): Double;
function Frac(X: Double): Double;
{ a random number: 0 <= Random < 1, 0 <= Random(Range) < Range; Randomize has nothing to seed }
function Random: Double; overload;
function Random(Range: Integer): Integer; overload;
procedure Randomize;

function Copy(const S: string; Index, Count: Integer): string;
function Pos(const Substr, S: string): Integer;
function UpCase(C: Char): Char;
procedure Delete(var S: string; Index, Count: Integer);
procedure Insert(const Source: string; var S: string; Index: Integer);
function StringOfChar(C: Char; Count: Integer): string;
function GetTickCount: Cardinal;
{ Delphi 7's Val: S as a number - blanks before it, a sign, $ or 0x before a hexadecimal integer, a float's point and
  exponent -; Code 0, else the position of the first character that does not belong (V then what Delphi 7 leaves:
  the digits read so far) }
procedure Val(const S: string; var V: Integer; var Code: Integer); overload;
procedure Val(const S: string; var V: Int64; var Code: Integer); overload;
procedure Val(const S: string; var V: Cardinal; var Code: Integer); overload;
procedure Val(const S: string; var V: Word; var Code: Integer); overload;
procedure Val(const S: string; var V: Byte; var Code: Integer); overload;
procedure Val(const S: string; var V: SmallInt; var Code: Integer); overload;
procedure Val(const S: string; var V: ShortInt; var Code: Integer); overload;
procedure Val(const S: string; var V: Double; var Code: Integer); overload;
procedure Val(const S: string; var V: Single; var Code: Integer); overload;
{ Val's integers: Bits 32 or 64; Code as Val's }
function _ValInt(const S: string; Bits: Integer; var Code: Integer): Int64;

type
  { the Activity's options menu (android.view.Menu, MenuItem): served by the Menus unit for a form's main menu }
  TOptionsMenuHook = class(TObject)
  public
    function Prepare(Menu: JObject): Boolean; virtual;
    function Chosen(Item: JObject): Boolean; virtual;
  end;

var
  OptionsMenuHook: TOptionsMenuHook;
  { the shown form's own app bar actions (MaterialCtrls' TAppBar), after OptionsMenuHook's items and asked first }
  AppBarMenuHook: TOptionsMenuHook;

{ the compiler's helpers }
{ the Activity's onCreateOptionsMenu and onOptionsItemSelected }
function _OptionsMenu(Menu: JObject): Boolean;
function _OptionsItem(Item: JObject): Boolean;
{ the Activity's dispatchKeyEvent: True - the key taken (KeyEventHook's), else the Activity's own }
function _KeyEvent(E: JObject): Boolean;
{ the Activity's dispatchTouchEvent: True - the touch taken (TouchEventHook's: a drawer's swipe from the edge), else the
  views' }
function _TouchEvent(E: JObject): Boolean;
procedure _SetActivity(A: JObject);
function _Activity: JObject;
{ the Activity's onStart, onResume, onPause, onStop and onConfigurationChanged: Event ActivityStart ... }
procedure _ActivityEvent(Event: Integer);
{ the Activity's onActivityResult and onRequestPermissionsResult: an activity's answer, the user's to a permission
  request (ActivityResultHook, PermissionsResultHook) }
procedure _ActivityResult(RequestCode, ResultCode: Integer; Data: JObject);
procedure _PermissionsResult(RequestCode: Integer; Permissions, Grants: JObject);
{ the Activity's onNewIntent: the running program started again by an intent (NewIntentHook) }
procedure _NewIntent(Intent: JObject);
{ Project | Options | Android | Appearance's theme and controls' look, the activity's at its start (ThemeMode, ControlsLook) }
procedure _SetLook(Mode, Controls: Integer);
{ Project | Options | Android | App bar, the activity's at its start (the AppBar... variables) }
procedure _SetAppBar(Kind, Color, TitleColor, Elevation: Integer; const Subtitle: string);
procedure _Write(const S: string);
procedure _Writeln(const S: string);
function _Output: string;
procedure _SetHasContent;
function _HasContent: Boolean;
function _Started: Boolean;
procedure _Reattach;
procedure _Unhandled(E: JThrowable);
procedure _Halt;
function _StrCat(const A, B: string): string;
function _StrEq(const A, B: string): Boolean;
function _StrCmp(const A, B: string): Integer;
function _StrLen(const S: string): Integer;
function _StrChar(const S: string; Index: Integer): Char;
function _StrSetChar(const S: string; Index: Integer; C: Char): string;
function _StrSetLength(const S: string; NewLength: Integer): string;
function _BoolStr(B: Boolean): string;
{ the sets of elements above 63 (set of Char ...): the compiler's helpers over java.util.BitSet }
function _SetNew: JBitSet;
function _SetFromLong(V: Int64): JBitSet;
procedure _SetAdd(S: JBitSet; Lo, Hi: Integer);
procedure _SetExclude(S: JBitSet; I: Integer);
function _SetIn(S: JBitSet; I: Integer): Boolean;
function _SetCopy(S: JBitSet): JBitSet;
function _SetUnion(A, B: JBitSet): JBitSet;
function _SetDiff(A, B: JBitSet): JBitSet;
function _SetInter(A, B: JBitSet): JBitSet;
function _SetEq(A, B: JBitSet): Boolean;
{ A <= B: every element of A is in B }
function _SetSub(A, B: JBitSet): Boolean;
{ a pointer to element I of array A }
function _PtrAt(A: JObject; I: Integer): TPtr;
{ two pointers to the same element; other objects: the same object }
function _PtrEq(P, Q: JObject): Boolean;
{ an object as an integer (Integer(Obj), Integer(P)) and back (TObject(I), Pointer(I)): a number of the handle table,
  which keeps the object weakly; an integer boxed by Pointer(I) is its own number again, a number the table does not
  know an integer boxed - so integers kept in a list of pointers come back }
function _ToHandle(O: JObject): Integer;
function _FromHandle(N: Integer): JObject;

{ Variant: a value of one of Java's classes - Integer, Long, Double, Boolean, String -, Null (TVarNull's one object),
  Unassigned (nil) or a variant array (TVarArray: Variants from its index Low on); Delphi 7's conversions and operators }
const
  varEmpty = $0000; varNull = $0001; varSmallint = $0002; varInteger = $0003; varSingle = $0004; varDouble = $0005;
  varCurrency = $0006; varDate = $0007; varOleStr = $0008; varDispatch = $0009; varError = $000A; varBoolean = $000B;
  varVariant = $000C; varUnknown = $000D; varShortInt = $0010; varByte = $0011; varWord = $0012; varLongWord = $0013;
  varInt64 = $0014; varString = $0100; varTypeMask = $0FFF; varArray = $2000;
type
  TVarType = Word;
  { a variant array: each dimension's low index and count, the elements one row after another }
  TVarArray = class(TObject)
  public
    Lows, Counts: array of Integer;
    Items: TJObjectArray;
  end;
  TVarNull = class(TObject)
  end;
  { a TDateTime in a Variant: varDate }
  TVarDate = class(TObject)
  public
    Value: Double;
  end;
const
  { the Activity's lifecycle (_ActivityEvent): its onStart, onResume, onPause, onStop, onConfigurationChanged }
  ActivityStart = 1;
  ActivityResume = 2;
  ActivityPause = 3;
  ActivityStop = 4;
  ActivityConfigChanged = 5;
var
  { set by SysUtils: a variant that cannot be converted (EVariantTypeCastError); a Double's text (FloatToStr); a
    date's (DateTimeToStr) }
  VarErrorHook: procedure(const Msg: string);
  FloatTextHook: function(Value: Double): string;
  DateTextHook: function(const DateTime: TDateTime): string;
  { a new activity of the running program - Android made another, or made it again -: its forms shown in it (Forms) }
  ReattachHook: procedure;
  { a key of the device's keyboard, Android's KeyEvent, to the form's controls (Forms); True: taken }
  KeyEventHook: function(E: JObject): Boolean;
  TouchEventHook: function(E: JObject): Boolean;
  { the activity's lifecycle, to the forms and their application (Forms): Event one of ActivityStart ... }
  ActivityEventHook: procedure(Event: Integer);
  { an activity's answer to the program (Data its Intent, nil: none), the user's to a permission request (Grants its
    int[], 0 granted) - AndroidDevice's waits }
  ActivityResultHook: procedure(RequestCode, ResultCode: Integer; Data: JObject);
  PermissionsResultHook: procedure(RequestCode: Integer; Grants: JObject);
  { an intent that brought the running program back - a share, a link -: the activity's intent is it now (AndroidShare) }
  NewIntentHook: procedure(Intent: JObject);
  { an intent of D6 Studio's Run | Apply Form Changes, before NewIntentHook: True, taken (Forms) }
  FormChangesHook: function(Intent: JObject): Boolean;
  { the program's theme, Project | Options | Android's (the activity sets it): 0 the device's light or dark one, 1 light,
    2 dark }
  ThemeMode: Integer;
  { the controls' look, Project | Options | Android's (the activity sets it): 0 as designed - Material 3 drawn at the
    Form Designer's places and sizes -, 1 the device's own widgets, a control grown to its widget's height and those
    below it moved down (Forms' FitDeviceControls) }
  ControlsLook: Integer;
  { the top app bar, Project | Options | Android's (the activity sets it): its ground (AppBarKind 0 the theme's, 1 its
    primary colour, 2 AppBarColor, 3 no bar), its title's colour (AppBarTitleColor, a TColor; clDefault
    $20000000: the ground's), its subtitle ('' none), its shadow in dp (AppBarElevation; -1 the theme's) }
  AppBarKind, AppBarColor, AppBarTitleColor, AppBarElevation: Integer;
  { a Java string, not a string variable: the activity sets it before the units' initialization, which gives every
    string variable its empty value (nil: none) }
  AppBarSubtitle: JString;
  { the app bar's Up arrow tapped (Forms': the form shown closed, as Back does) - before the main menu's items }
  UpHook: function(Item: JObject): Boolean;
  { a Java throwable - an error of Java's: a null reference, an index out of bounds ... - as the exception object a
  handler's on E: Exception takes (SysUtils: Delphi 7's class for it); nil for a TFlowThrow }
  ExceptObjectHook: function(E: JThrowable): TObject;
  { as Delphi 7's: the main thread's id (the thread of the forms and their events); True once a TThread was made }
  MainThreadID: LongWord;
  IsMultiThread: Boolean;
function _VarDate(D: Double): JObject;
function _VarNull: JObject;
function _VarType(V: JObject): Integer;
function _VarToInt(V: JObject): Integer;
function _VarToInt64(V: JObject): Int64;
function _VarToFloat(V: JObject): Double;
function _VarToBool(V: JObject): Boolean;
function _VarToStr(V: JObject): string;
{ Op: 0 +, 1 -, 2 *, 3 /, 4 div, 5 mod, 6 and, 7 or, 8 xor }
function _VarOp(Op: Integer; A, B: JObject): JObject;
function _VarCmp(A, B: JObject): Integer;
function _VarNeg(V: JObject): JObject;
function _VarNot(V: JObject): JObject;
function _VarCopy(V: JObject): JObject;
function _VarArrayItems(V: JObject): TJObjectArray;
function _VarArrayIndex(V: JObject; const Idx: array of Integer): Integer;
procedure _VarCastError(V: JObject; const Into: string);

function _PtrSized(A: JObject; I, Size: Integer): TPtr;
function _PtrAdd(P: TPtr; N: Integer): TPtr;
function _PtrTo(P: TPtr; Idx: Integer): TPtr;
function _PtrRef(A: JObject; I: Integer): TPtr;
{ the elements P points at as Delphi 7's bytes - Count of them -, and back: what an untyped parameter's Move, FillChar
  and CompareMem, a stream's Read and Write do with it }
function _UToBytes(P: TPtr; Count: Integer): TBytes;
procedure _UFromBytes(P: TPtr; const B: TBytes; Off, Count: Integer);
procedure _UMove(Src, Dst: TPtr; Count: Integer);
procedure _UFill(P: TPtr; Count, Value: Integer);
function _UCompare(P, Q: TPtr; Count: Integer): Boolean;
function _PtrViewLen(P: TPtr; const Desc: string; Size: Integer): Integer;
function _PtrView(P: TPtr; A: JObject; Size: Integer): TPtr;
{ an interface type where a TGUID is expected: its identification S (a GUID's text in braces), and Cls, its Java interface, kept as the
  one that identification names }
function _IntfGuid(Cls: JClass; const S: string): TGUID;
{ the Java interface IID names: an interface type that gave it (nil: none did) }
function _IntfClass(const IID: TGUID): JClass;
(* '{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}' read; False: not one *)
function _GuidOf(const S: string; out Guid: TGUID): Boolean;
function _SameGuid(const A, B: TGUID): Boolean;
procedure _PtrPull(P: TPtr; Idx: Integer);
procedure _PtrPush(P: TPtr; Idx: Integer);
function _PtrDiff(P, Q: TPtr): Integer;
function _PtrCmp(P, Q: JObject): Integer;
function _StrToPChar(const S: string): PChar;
function _PCharToStr(P: PChar): string;
{ every character of the copy _StrToPChar made, the #0 after them left out: S[I] passed to an untyped parameter (Read(S[1],
  N)) made the string again after the call }
function _PtrArrayStr(P: PChar): string;

{ Delphi 7's files. Every routine sets InOutRes on an error (2 not found, 5 refused, 100 read past the end, 101 not
  written, 102 not assigned, 103 not open, 104 not open for input, 105 not open for output) and raises nothing: the
  compiler checks it after each call under $I+ (_IOCheck), IOResult takes it under $I-. A relative name is the
  app's files folder's (FileNameHook, SysUtils' ExpandFileName). }
threadvar
  InOutRes: Integer;
var
  { set by SysUtils: a relative file name expanded; an I/O error raised (EInOutError) }
  FileNameHook: function(const Name: string): string;
  IOErrorHook: procedure(Code: Integer);
procedure AssignFile(F: file; const Name: string);
procedure Assign(F: file; const Name: string);
procedure Reset(F: file); overload;
procedure Reset(F: file; RecSize: Integer); overload;
procedure Rewrite(F: file); overload;
procedure Rewrite(F: file; RecSize: Integer); overload;
procedure Append(F: file);
procedure CloseFile(F: file);
procedure Close(F: file);
procedure Flush(F: file);
procedure Erase(F: file);
procedure Rename(F: file; const NewName: string);
procedure Truncate(F: file);
procedure Seek(F: file; N: Integer);
function FilePos(F: file): Integer;
function FileSize(F: file): Integer;
function Eof(F: file): Boolean; overload;
function Eof: Boolean; overload;
function Eoln(F: file): Boolean; overload;
function Eoln: Boolean; overload;
function IOResult: Integer;
{ the compiler's: a file variable made; the I/O check; a text file's Write / Writeln, its Read of a number, a word or
  the rest of a line, a character, Readln; a typed file's record read and written; BlockRead / BlockWrite's bytes and
  their count; a record's bytes of a size }
function _FileNew(RecSize: Integer; IsText: Boolean): TFileVar;
procedure _IOCheck;
procedure _FileWrite(F: TFileVar; const S: string);
procedure _FileWriteln(F: TFileVar; const S: string);
function _ReadInt(F: TFileVar): Int64;
function _ReadFloat(F: TFileVar): Double;
function _ReadStr(F: TFileVar): string;
function _ReadChar(F: TFileVar): Char;
procedure _Readln(F: TFileVar);
function _FileReadRec(F: TFileVar; Size: Integer; Strict: Boolean): JByteBuffer;
procedure _FileWriteRec(F: TFileVar; B: JByteBuffer);
function _BlockCount: Integer;
function _Bytes(Size: Integer): JByteBuffer;
function _BytesOf(B: TBytes): JByteBuffer;
procedure _SetPut(B: JByteBuffer; Off: Integer; S: JBitSet; Size, Base: Integer);
function _SetGet(B: JByteBuffer; Off, Size, Base: Integer): JBitSet;
function _Raise(E: JObject): JThrowable;
function _ExceptObject(E: JThrowable): TObject;
function _CallMethod(M: TMethod; Args: TJObjectArray): JObject;

implementation

var
  OutText: JStringBuilder;         // the lines written, under SysLock
  Act: JObject;
  HasContent: Boolean;
  { the lock of the state the program's threads share: the lines written, the objects' handles }
  SysLock: JReentrantLock;

threadvar
  Line: JStringBuilder;            // the line a thread is writing

{ TObject }

constructor TObject.Create;
begin
end;

destructor TObject.Destroy;
begin
end;

procedure TObject.Free;
begin
  BeforeDestruction;
  Destroy;
end;

procedure TObject.AfterConstruction;
begin
end;

procedure TObject.BeforeDestruction;
begin
end;

function TObject.ClassName: string;
begin
  Result := getClass.getSimpleName;
end;

function TObject.ClassType: JClass;
begin
  Result := getClass;
end;

function TObject.InheritsFrom(AClass: JClass): Boolean;
begin
  Result := AClass.isAssignableFrom(getClass);
end;

function TObject._Describe: string;
begin
  Result := ClassName;
end;

function TPascalThrow.getMessage: string;
begin
  if Obj = nil then
    Result := 'nil'
  else
    Result := Obj._Describe;
end;

{ strings }

function _StrLen(const S: string): Integer;
begin
  if S = nil then
    Result := 0
  else
    Result := JString(S).length;
end;

function _StrCat(const A, B: string): string;
begin
  if _StrLen(A) = 0 then
  begin
    if B = nil then Result := '' else Result := B;
  end
  else if _StrLen(B) = 0 then
    Result := A
  else
    Result := JString(A).concat(B);
end;

function _StrEq(const A, B: string): Boolean;
var
  LA, LB: Integer;
begin
  LA := _StrLen(A);
  LB := _StrLen(B);
  if LA <> LB then
    Result := False
  else if LA = 0 then
    Result := True
  else
    Result := JString(A).equals(B);
end;

function _StrCmp(const A, B: string): Integer;
begin
  if _StrLen(A) = 0 then
  begin
    if _StrLen(B) = 0 then Result := 0 else Result := -1;
  end
  else if _StrLen(B) = 0 then
    Result := 1
  else
    Result := JString(A).compareTo(B);
end;

function _StrChar(const S: string; Index: Integer): Char;
begin
  Result := JString(S).charAt(Index - 1);
end;

function _StrSetChar(const S: string; Index: Integer; C: Char): string;
var
  B: JStringBuilder;
begin
  B := JStringBuilder.Create;
  B.append(S);
  B.setCharAt(Index - 1, C);
  Result := B.toString;
end;

function _StrSetLength(const S: string; NewLength: Integer): string;
var
  B: JStringBuilder;
begin
  B := JStringBuilder.Create;
  if S <> nil then B.append(S);
  B.setLength(NewLength);
  Result := B.toString;
end;

function _BoolStr(B: Boolean): string;
begin
  if B then Result := 'TRUE' else Result := 'FALSE';
end;

function Copy(const S: string; Index, Count: Integer): string;
var
  L: Integer;
begin
  L := _StrLen(S);
  if Index < 1 then Index := 1;
  if Count > L - Index + 1 then Count := L - Index + 1;
  if Count <= 0 then
    Result := ''
  else
    Result := JString(S).substring(Index - 1, Index - 1 + Count);
end;

function Pos(const Substr, S: string): Integer;
begin
  if (_StrLen(S) = 0) or (_StrLen(Substr) = 0) then
    Result := 0
  else
    Result := JString(S).indexOf(Substr) + 1;
end;

function UpCase(C: Char): Char;
begin
  if (C >= 'a') and (C <= 'z') then
    Result := Chr(Ord(C) - 32)
  else
    Result := C;
end;

{ ---- Val ---- }

{ S's character I; #0 past its end }
function _ValChar(const S: string; I: Integer): Char;
begin
  if (I >= 1) and (I <= _StrLen(S)) then Result := JString(S).charAt(I - 1) else Result := #0;
end;

function _ValInt(const S: string; Bits: Integer; var Code: Integer): Int64;
var
  I, D, Digits, Len, V32: Integer;
  Neg, Hex: Boolean;
  C: Char;
begin
  { as Delphi 7's _ValLong and _ValInt64: on an error the digits read so far, without the sign }
  Result := 0;
  Code := 0;
  Len := _StrLen(S);
  I := 1;
  while (_ValChar(S, I) = ' ') or (_ValChar(S, I) = #9) do Inc(I);
  Neg := False;
  C := _ValChar(S, I);
  if (C = '-') or (C = '+') then
  begin
    Neg := C = '-';
    Inc(I);
  end;
  Hex := False;
  C := _ValChar(S, I);
  if C = '$' then
  begin
    Hex := True;
    Inc(I);
  end
  else if (C = '0') and ((_ValChar(S, I + 1) = 'x') or (_ValChar(S, I + 1) = 'X')) then
  begin
    Hex := True;
    Inc(I, 2);
  end;
  Digits := 0;
  repeat
    C := _ValChar(S, I);
    if (C >= '0') and (C <= '9') then D := Ord(C) - Ord('0')
    else if Hex and (C >= 'A') and (C <= 'F') then D := Ord(C) - Ord('A') + 10
    else if Hex and (C >= 'a') and (C <= 'f') then D := Ord(C) - Ord('a') + 10
    else Break;
    if Hex then
    begin
      if (Bits = 32) and (Result > $0FFFFFFF) or (Bits = 64) and ((Result < 0) or (Result > $0FFFFFFFFFFFFFFF)) then
      begin
        Code := I;
        Exit;
      end;
      Result := Result * 16 + D;
    end
    else if Bits = 32 then
    begin
      if Result > 214748364 then
      begin
        Code := I;
        Exit;
      end;
      Result := Result * 10 + D;
    end
    else
    begin
      if Result > 922337203685477580 then
      begin
        Code := I;
        Exit;
      end;
      Result := Result * 10 + D;
      if Result < 0 then
      begin
        Code := I;
        Exit;
      end;
    end;
    Inc(Digits);
    Inc(I);
  until False;
  if Digits = 0 then
  begin
    { a prefix without digits: Delphi 7 counts one more }
    if Hex then Code := I + 1 else Code := I;
    Exit;
  end;
  if I <= Len then
  begin
    Code := I;
    Exit;
  end;
  if Bits = 32 then
  begin
    V32 := Integer(Result);
    if Neg then V32 := -V32;
    if not Hex and ((Neg and (V32 > 0)) or (not Neg and (V32 < 0))) then Code := I;
    Result := V32;
  end
  else if Neg then
    Result := -Result;
end;

procedure Val(const S: string; var V: Integer; var Code: Integer);
begin
  V := Integer(_ValInt(S, 32, Code));
end;

procedure Val(const S: string; var V: Int64; var Code: Integer);
begin
  V := _ValInt(S, 64, Code);
end;

procedure Val(const S: string; var V: Cardinal; var Code: Integer);
begin
  V := Cardinal(_ValInt(S, 64, Code));
end;

procedure Val(const S: string; var V: Word; var Code: Integer);
begin
  V := Word(_ValInt(S, 32, Code));
end;

procedure Val(const S: string; var V: Byte; var Code: Integer);
begin
  V := Byte(_ValInt(S, 32, Code));
end;

procedure Val(const S: string; var V: SmallInt; var Code: Integer);
begin
  V := SmallInt(_ValInt(S, 32, Code));
end;

procedure Val(const S: string; var V: ShortInt; var Code: Integer);
begin
  V := ShortInt(_ValInt(S, 32, Code));
end;

procedure Val(const S: string; var V: Double; var Code: Integer);
var
  I, First, Digits: Integer;
  C: Char;
  Mantissa: Double;
begin
  { as Delphi 7's _ValExt: on an error the digits read so far as one number, without the point, sign or exponent }
  V := 0;
  Code := 0;
  Mantissa := 0;
  I := 1;
  while (_ValChar(S, I) = ' ') or (_ValChar(S, I) = #9) do Inc(I);
  First := I;
  C := _ValChar(S, I);
  if (C = '-') or (C = '+') then Inc(I);
  Digits := 0;
  while (_ValChar(S, I) >= '0') and (_ValChar(S, I) <= '9') do
  begin
    Mantissa := Mantissa * 10 + (Ord(_ValChar(S, I)) - Ord('0'));
    Inc(I);
    Inc(Digits);
  end;
  if _ValChar(S, I) = '.' then
  begin
    Inc(I);
    while (_ValChar(S, I) >= '0') and (_ValChar(S, I) <= '9') do
    begin
      Mantissa := Mantissa * 10 + (Ord(_ValChar(S, I)) - Ord('0'));
      Inc(I);
      Inc(Digits);
    end;
  end;
  if Digits = 0 then
  begin
    Code := I;
    Exit;
  end;
  if (_ValChar(S, I) = 'e') or (_ValChar(S, I) = 'E') then
  begin
    Inc(I);
    C := _ValChar(S, I);
    if (C = '-') or (C = '+') then Inc(I);
    if (_ValChar(S, I) < '0') or (_ValChar(S, I) > '9') then
    begin
      Code := I;
      V := Mantissa;
      Exit;
    end;
    while (_ValChar(S, I) >= '0') and (_ValChar(S, I) <= '9') do Inc(I);
  end;
  if I <= _StrLen(S) then
  begin
    Code := I;
    V := Mantissa;
    Exit;
  end;
  V := JDouble.parseDouble(Copy(S, First, I - First));
end;

procedure Val(const S: string; var V: Single; var Code: Integer);
var
  D: Double;
begin
  Val(S, D, Code);
  V := D;
end;
procedure Delete(var S: string; Index, Count: Integer);
var
  L: Integer;
begin
  L := _StrLen(S);
  if (Index < 1) or (Index > L) or (Count <= 0) then Exit;
  if Index + Count > L + 1 then Count := L + 1 - Index;
  S := _StrCat(Copy(S, 1, Index - 1), Copy(S, Index + Count, L));
end;

procedure Insert(const Source: string; var S: string; Index: Integer);
var
  L: Integer;
begin
  L := _StrLen(S);
  if Index < 1 then Index := 1;
  if Index > L + 1 then Index := L + 1;
  S := _StrCat(_StrCat(Copy(S, 1, Index - 1), Source), Copy(S, Index, L));
end;

function StringOfChar(C: Char; Count: Integer): string;
var
  B: JStringBuilder;
  I: Integer;
begin
  B := JStringBuilder.Create;
  for I := 1 to Count do B.append(C);
  Result := B.toString;
end;

function GetTickCount: Cardinal;
begin
  Result := JSystem.nanoTime div 1000000;
end;

{ the program's output: what Write and Writeln wrote, each line also in the log (tag D7) }

function TOptionsMenuHook.Prepare(Menu: JObject): Boolean;
begin
  Result := False;
end;

function TOptionsMenuHook.Chosen(Item: JObject): Boolean;
begin
  Result := False;
end;

function _OptionsMenu(Menu: JObject): Boolean;
begin
  Result := False;
  if OptionsMenuHook <> nil then Result := OptionsMenuHook.Prepare(Menu);
  if (AppBarMenuHook <> nil) and AppBarMenuHook.Prepare(Menu) then Result := True;
end;

function _OptionsItem(Item: JObject): Boolean;
begin
  Result := Assigned(UpHook) and UpHook(Item);
  if not Result and (AppBarMenuHook <> nil) then Result := AppBarMenuHook.Chosen(Item);
  if not Result and (OptionsMenuHook <> nil) then Result := OptionsMenuHook.Chosen(Item);
end;

function _KeyEvent(E: JObject): Boolean;
begin
  Result := Assigned(KeyEventHook) and KeyEventHook(E);
end;

function _TouchEvent(E: JObject): Boolean;
begin
  Result := Assigned(TouchEventHook) and TouchEventHook(E);
end;

procedure _SetActivity(A: JObject);
begin
  Act := A;
  MainThreadID := JThread.currentThread.getId;
end;

function _Activity: JObject;
begin
  Result := Act;
end;

procedure _ActivityEvent(Event: Integer);
begin
  if Assigned(ActivityEventHook) then ActivityEventHook(Event);
end;

procedure _ActivityResult(RequestCode, ResultCode: Integer; Data: JObject);
begin
  if Assigned(ActivityResultHook) then ActivityResultHook(RequestCode, ResultCode, Data);
end;

procedure _PermissionsResult(RequestCode: Integer; Permissions, Grants: JObject);
begin
  if Assigned(PermissionsResultHook) then PermissionsResultHook(RequestCode, Grants);
end;

procedure _NewIntent(Intent: JObject);
begin
  if Assigned(FormChangesHook) and FormChangesHook(Intent) then Exit;
  if Assigned(NewIntentHook) then NewIntentHook(Intent);
end;

procedure _SetLook(Mode, Controls: Integer);
begin
  ThemeMode := Mode;
  ControlsLook := Controls;
end;

procedure _SetAppBar(Kind, Color, TitleColor, Elevation: Integer; const Subtitle: string);
begin
  AppBarKind := Kind;
  AppBarColor := Color;
  AppBarTitleColor := TitleColor;
  AppBarElevation := Elevation;
  if Subtitle = '' then AppBarSubtitle := nil else AppBarSubtitle := JString(JObject(Subtitle));
end;

{ a thread's text goes into its own line; a line ended joins the lines written whole, so the threads' lines never mix }
procedure _Write(const S: string);
begin
  if Line = nil then Line := JStringBuilder.Create;
  if S <> nil then Line.append(S);
end;

procedure _Writeln(const S: string);
var
  Text: string;
  I: Integer;
begin
  _Write(S);
  { a CR LF inside the line is one line break, as on a console }
  Text := Line.toString;
  I := Pos(#13#10, Text);
  while I > 0 do
  begin
    Delete(Text, I, 1);
    I := Pos(#13#10, Text);
  end;
  SysLock.lock;
  try
    if OutText = nil then OutText := JStringBuilder.Create;
    OutText.append(Text);
    OutText.append(#10);
  finally
    SysLock.unlock;
  end;
  JLog.i('D7', Text);
  Line.setLength(0);
end;

{ the lines written, then this thread's line not ended }
function _Output: string;
begin
  SysLock.lock;
  try
    if OutText = nil then Result := '' else Result := OutText.toString;
  finally
    SysLock.unlock;
  end;
  if Line <> nil then Result := Result + Line.toString;
end;

procedure _SetHasContent;
begin
  HasContent := True;
end;

function _HasContent: Boolean;
begin
  Result := HasContent;
end;

var
  Started: Boolean;

{ the program has run in this process before (and it has from now on): its main runs once, as a Windows program's, though
  Android makes a new activity - the launcher's intent after another's, an activity it ended to free memory }
function _Started: Boolean;
begin
  Result := Started;
  Started := True;
end;

{ a new activity of the program that runs: what it shows moved into it }
procedure _Reattach;
begin
  if Assigned(ReattachHook) then ReattachHook;
end;

{ logged first: the line written needs the unit's thread variables, which an error before its initialization lacks }
procedure _Unhandled(E: JThrowable);
begin
  JLog.e('D7', E.toString, E);
  _Writeln(_StrCat('Exception: ', E.toString));
end;

procedure _Halt;
begin
  raise TFlowThrow.Create('Halt');
end;

{ exceptions }

function Sqrt(X: Double): Double;
begin
  Result := JMath.sqrt(X);
end;

function Sin(X: Double): Double;
begin
  Result := JMath.sin(X);
end;

function Cos(X: Double): Double;
begin
  Result := JMath.cos(X);
end;

function ArcTan(X: Double): Double;
begin
  Result := JMath.atan(X);
end;

function Exp(X: Double): Double;
begin
  Result := JMath.exp(X);
end;

function Ln(X: Double): Double;
begin
  Result := JMath.log(X);
end;

function Pi: Double;
begin
  Result := 3.141592653589793;
end;

function Sqr(X: Integer): Integer;
begin
  Result := X * X;
end;

function Sqr(X: Double): Double;
begin
  Result := X * X;
end;

function Int(X: Double): Double;
begin
  if X < 0 then Result := JMath.ceil(X) else Result := JMath.floor(X);
end;

function Frac(X: Double): Double;
begin
  Result := X - Int(X);
end;

function Random: Double;
begin
  Result := JMath.random;
end;

function Random(Range: Integer): Integer;
begin
  Result := Trunc(JMath.random * Range);
end;

procedure Randomize;
begin
end;

function _SetNew: JBitSet;
begin
  Result := JBitSet.Create;
end;

function _SetFromLong(V: Int64): JBitSet;
var
  I: Integer;
begin
  Result := JBitSet.Create;
  for I := 0 to 63 do
    if (V shr I) and 1 <> 0 then Result.flip(I);
end;

procedure _SetAdd(S: JBitSet; Lo, Hi: Integer);
var
  I: Integer;
begin
  if Lo < 0 then Lo := 0;
  for I := Lo to Hi do
    if not S.get(I) then S.flip(I);
end;

procedure _SetExclude(S: JBitSet; I: Integer);
begin
  if I >= 0 then S.clear(I);
end;

function _SetIn(S: JBitSet; I: Integer): Boolean;
begin
  Result := (I >= 0) and S.get(I);
end;

function _SetCopy(S: JBitSet): JBitSet;
begin
  Result := JBitSet(S.clone);
end;

function _SetUnion(A, B: JBitSet): JBitSet;
var
  I: Integer;
begin
  Result := _SetCopy(A);
  I := B.nextSetBit(0);
  while I >= 0 do
  begin
    if not Result.get(I) then Result.flip(I);
    I := B.nextSetBit(I + 1);
  end;
end;

function _SetDiff(A, B: JBitSet): JBitSet;
begin
  Result := _SetCopy(A);
  Result.andNot(B);
end;

function _SetInter(A, B: JBitSet): JBitSet;
begin
  Result := _SetCopy(A);
  Result.andNot(_SetDiff(A, B));
end;

function _SetEq(A, B: JBitSet): Boolean;
begin
  Result := A.equals(B);
end;

function _SetSub(A, B: JBitSet): Boolean;
begin
  Result := _SetDiff(A, B).nextSetBit(0) < 0;
end;

function _PtrAt(A: JObject; I: Integer): TPtr;
begin
  Result := TPtr.Create;
  Result.A := A;
  Result.I := I;
end;

var
  NullValue: TVarNull;

function _VarNull: JObject;
begin
  if NullValue = nil then NullValue := TVarNull.Create;
  Result := NullValue;
end;

function _VarDate(D: Double): JObject;
var
  V: TVarDate;
begin
  V := TVarDate.Create;
  V.Value := D;
  Result := V;
end;

function _VarType(V: JObject): Integer;
begin
  if V = nil then Result := varEmpty
  else if V is TVarNull then Result := varNull
  else if V is TVarDate then Result := varDate
  else if V is JInteger then Result := varInteger
  else if V is JLong then Result := varInt64
  else if V is JDouble then Result := varDouble
  else if V is JBoolean then Result := varBoolean
  else if V is JString then Result := varString
  else if V is TVarArray then Result := varArray or varVariant
  else Result := varUnknown;
end;

{ a variant's type in Delphi 7's messages }
function VarTypeName(V: JObject): string;
begin
  case _VarType(V) of
    varEmpty: Result := 'Empty';
    varNull: Result := 'Null';
    varInteger: Result := 'Integer';
    varInt64: Result := 'Int64';
    varDouble: Result := 'Double';
    varBoolean: Result := 'Boolean';
    varString: Result := 'String';
    varDate: Result := 'Date';
  else
    Result := 'Array of Variant';
  end;
end;

procedure _VarCastError(V: JObject; const Into: string);
var
  Msg: string;
begin
  Msg := 'Could not convert variant of type (' + VarTypeName(V) + ') into type (' + Into + ')';
  if Assigned(VarErrorHook) then VarErrorHook(Msg);
  raise JRuntimeException.Create(Msg);
end;

{ a variant as a number - an Integer, Long or Double: Unassigned 0, a Boolean -1 or 0, a string by its text }
function VarNumber(V: JObject; const Into: string): JObject;
var
  S: string;
  L: Int64;
begin
  Result := nil;
  if V = nil then Result := JInteger.valueOf(0)
  else if (V is JInteger) or (V is JLong) or (V is JDouble) then Result := V
  else if V is TVarDate then Result := JDouble.valueOf(TVarDate(V).Value)
  else if V is JBoolean then
  begin
    if JBoolean(V).booleanValue then Result := JInteger.valueOf(-1) else Result := JInteger.valueOf(0);
  end
  else if V is JString then
  begin
    S := JString(V).trim;
    try
      L := JLong.parseLong(S);
      if (L >= -2147483647 - 1) and (L <= 2147483647) then Result := JInteger.valueOf(L) else Result := JLong.valueOf(L);
    except
      try
        Result := JDouble.valueOf(JDouble.parseDouble(S));
      except
        _VarCastError(V, Into);
      end;
    end;
  end
  else
    _VarCastError(V, Into);
end;

function NumFloat(N: JObject): Double;
begin
  if N is JDouble then Result := JDouble(N).doubleValue
  else if N is JLong then Result := JLong(N).longValue
  else Result := JInteger(N).intValue;
end;

function NumInt(N: JObject): Int64;
begin
  if N is JDouble then Result := Round(JDouble(N).doubleValue)
  else if N is JLong then Result := JLong(N).longValue
  else Result := JInteger(N).intValue;
end;

function _VarToInt64(V: JObject): Int64;
begin
  Result := NumInt(VarNumber(V, 'Int64'));
end;

function _VarToInt(V: JObject): Integer;
begin
  Result := NumInt(VarNumber(V, 'Integer'));
end;

function _VarToFloat(V: JObject): Double;
begin
  Result := NumFloat(VarNumber(V, 'Double'));
end;

function _VarToBool(V: JObject): Boolean;
begin
  if V is JBoolean then Result := JBoolean(V).booleanValue
  else if (V is JString) and JString(V).trim.equalsIgnoreCase('True') then Result := True
  else if (V is JString) and JString(V).trim.equalsIgnoreCase('False') then Result := False
  else Result := NumFloat(VarNumber(V, 'Boolean')) <> 0;
end;

function _VarToStr(V: JObject): string;
begin
  if V = nil then Result := ''
  else if V is JString then Result := string(V)
  else if V is JBoolean then
  begin
    if JBoolean(V).booleanValue then Result := 'True' else Result := 'False';
  end
  else if (V is TVarDate) and Assigned(DateTextHook) then Result := DateTextHook(TVarDate(V).Value)
  else if V is TVarDate then Result := JDouble.valueOf(TVarDate(V).Value).toString
  else if (V is JDouble) and Assigned(FloatTextHook) then Result := FloatTextHook(JDouble(V).doubleValue)
  else if (V is JInteger) or (V is JLong) or (V is JDouble) then Result := V.toString
  else
  begin
    _VarCastError(V, 'String');
    Result := '';
  end;
end;

function _VarOp(Op: Integer; A, B: JObject): JObject;
var
  X, Y: JObject;
  F, G: Double;
  I, J: Int64;
begin
  if (A is TVarNull) or (B is TVarNull) then
  begin
    Result := _VarNull;
    Exit;
  end;
  { + of two strings joins them; and, or, xor of two Booleans are Booleans }
  if (Op = 0) and (A is JString) and (B is JString) then
  begin
    Result := _StrCat(string(A), string(B));
    Exit;
  end;
  if (Op >= 6) and (A is JBoolean) and (B is JBoolean) then
  begin
    case Op of
      6: Result := JBoolean.valueOf(JBoolean(A).booleanValue and JBoolean(B).booleanValue);
      7: Result := JBoolean.valueOf(JBoolean(A).booleanValue or JBoolean(B).booleanValue);
    else
      Result := JBoolean.valueOf(JBoolean(A).booleanValue xor JBoolean(B).booleanValue);
    end;
    Exit;
  end;
  { numbers, a string by its text: a Double when one is or / divides, else integers }
  X := VarNumber(A, 'Double');
  Y := VarNumber(B, 'Double');
  if (Op <= 3) and ((Op = 3) or (X is JDouble) or (Y is JDouble) or (A is TVarDate) or (B is TVarDate)) then
  begin
    F := NumFloat(X);
    G := NumFloat(Y);
    case Op of
      0: F := F + G;
      1: F := F - G;
      2: F := F * G;
    else
      F := F / G;
    end;
    { a date plus or minus a number is a date, a date minus a date a number }
    if (Op <= 1) and ((A is TVarDate) xor (B is TVarDate)) then Result := _VarDate(F)
    else Result := JDouble.valueOf(F);
    Exit;
  end;
  I := NumInt(X);
  J := NumInt(Y);
  case Op of
    0: I := I + J;
    1: I := I - J;
    2: I := I * J;
    4: I := I div J;
    5: I := I mod J;
    6: I := I and J;
    7: I := I or J;
  else
    I := I xor J;
  end;
  if (X is JLong) or (Y is JLong) or (I > 2147483647) or (I < -2147483647 - 1) then Result := JLong.valueOf(I)
  else Result := JInteger.valueOf(I);
end;

{ Null before every other value and equal to Null; strings by their text, Booleans False first, the rest as numbers }
function _VarCmp(A, B: JObject): Integer;
var
  F, G: Double;
begin
  if (A is TVarNull) or (B is TVarNull) then
  begin
    if (A is TVarNull) and (B is TVarNull) then Result := 0
    else if A is TVarNull then Result := -1
    else Result := 1;
  end
  else if (A is JString) and (B is JString) then
    Result := JString(A).compareTo(string(B))
  else if (A is JBoolean) and (B is JBoolean) then
    Result := Ord(JBoolean(A).booleanValue) - Ord(JBoolean(B).booleanValue)
  else
  begin
    F := _VarToFloat(A);
    G := _VarToFloat(B);
    if F < G then Result := -1 else if F > G then Result := 1 else Result := 0;
  end;
end;

function _VarNeg(V: JObject): JObject;
var
  N: JObject;
begin
  if V is TVarNull then
  begin
    Result := V;
    Exit;
  end;
  N := VarNumber(V, 'Double');
  if N is JDouble then Result := JDouble.valueOf(-JDouble(N).doubleValue)
  else if N is JLong then Result := JLong.valueOf(-JLong(N).longValue)
  else Result := JInteger.valueOf(-JInteger(N).intValue);
end;

function _VarNot(V: JObject): JObject;
var
  N: JObject;
begin
  if V is TVarNull then Result := V
  else if V is JBoolean then Result := JBoolean.valueOf(not JBoolean(V).booleanValue)
  else
  begin
    N := VarNumber(V, 'Integer');
    if N is JLong then Result := JLong.valueOf(not JLong(N).longValue)
    else Result := JInteger.valueOf(not NumInt(N));
  end;
end;

{ a variant assigned: a variant array is copied, as Delphi 7 copies it }
function _VarCopy(V: JObject): JObject;
var
  A: TVarArray;
  I: Integer;
begin
  if not (V is TVarArray) then
  begin
    Result := V;
    Exit;
  end;
  A := TVarArray.Create;
  A.Lows := TVarArray(V).Lows;
  A.Counts := TVarArray(V).Counts;
  SetLength(A.Items, Length(TVarArray(V).Items));
  for I := 0 to Length(A.Items) - 1 do
    A.Items[I] := _VarCopy(TVarArray(V).Items[I]);
  Result := A;
end;

function _VarArrayItems(V: JObject): TJObjectArray;
begin
  if not (V is TVarArray) then _VarCastError(V, 'Array of Variant');
  Result := TVarArray(V).Items;
end;

{ the element's place among the items: the indexes row after row, each from its dimension's low index }
function _VarArrayIndex(V: JObject; const Idx: array of Integer): Integer;
var
  A: TVarArray;
  D: Integer;
begin
  A := TVarArray(V);
  if Length(Idx) <> Length(A.Lows) then raise JRuntimeException.Create('Variant array index out of bounds');
  Result := 0;
  for D := 0 to Length(Idx) - 1 do
  begin
    if (Idx[D] < A.Lows[D]) or (Idx[D] >= A.Lows[D] + A.Counts[D]) then
      raise JRuntimeException.Create('Variant array index out of bounds');
    Result := Result * A.Counts[D] + Idx[D] - A.Lows[D];
  end;
end;

function _PtrSized(A: JObject; I, Size: Integer): TPtr;
begin
  Result := _PtrAt(A, I);
  Result.Size := Size;
end;

{ P at its array's element I, all else as P's: a pointer of its own (another may hold P) }
function PtrCopy(P: TPtr; I: Integer): TPtr;
begin
  Result := _PtrSized(P.A, I, P.Size);
  Result.Src := P.Src;
  Result.Off := P.Off;
  Result.Ref := P.Ref;
end;

{ P moved N elements on }
function _PtrAdd(P: TPtr; N: Integer): TPtr;
begin
  Result := PtrCopy(P, P.I + N);
end;

{ a pointer to element I of A, an array of references (@S of a string, an untyped parameter's dynamic array) }
function _PtrRef(A: JObject; I: Integer): TPtr;
begin
  Result := _PtrSized(A, I, 4);
  Result.Ref := True;
end;

{ P moved to its array's element Idx (@P^, @P[I]) }
function _PtrTo(P: TPtr; Idx: Integer): TPtr;
begin
  Result := PtrCopy(P, Idx);
end;

type
  TCharArray = array of Char;
  TBoolArray = array of Boolean;
  TIntArray = array of Integer;
  TInt64Array = array of Int64;
  TSingleArray = array of Single;
  TDoubleArray = array of Double;

  {$JAVA 'java/lang/reflect/Array'}
  JReflectArray = class(JObject)
  public
    class function getLength(A: JObject): Integer;
  end;

{ the kind of the array A: B Z C I J F D as Java's, L objects, [ arrays }
function KindOf(A: JObject): Char;
var
  N: string;
begin
  N := A.getClass.getName;
  Result := N[2];
end;

{ element E of an array of arrays (a static array's box, an array's rows) as a pointer to its elements: each of them
  the element's size over their count }
function Inner(P: TPtr; E, S: Integer): TPtr;
var
  A: JObject;
  N: Integer;
begin
  A := TJObjectArray(P.A)[P.I + E];
  N := JReflectArray.getLength(A);
  if N = 0 then N := 1;
  Result := _PtrSized(A, 0, S div N);
end;

{ the kind of the array P points into: B Z C I J F D as Java's, L objects (records) }
function ElemKind(P: TPtr): Char;
begin
  Result := KindOf(P.A);
end;

{ an element's size: the compiler's, else by its kind }
function ElemSize(P: TPtr; K: Char): Integer;
begin
  Result := P.Size;
  if Result > 0 then Exit;
  case K of
    'B', 'Z', 'C': Result := 1;
    'J', 'D': Result := 8;
  else
    Result := 4;
  end;
end;

{ element Idx's bits - Delphi 7's Char a byte, a Boolean 0 or 1 }
function ElemBits(P: TPtr; K: Char; Idx: Integer): Int64;
begin
  case K of
    'B': Result := TBytes(P.A)[Idx];
    'Z': Result := Ord(TBoolArray(P.A)[Idx]);
    'C': Result := Ord(TCharArray(P.A)[Idx]) and $FF;
    'I': Result := TIntArray(P.A)[Idx];
    'J': Result := TInt64Array(P.A)[Idx];
    'F': Result := JFloat.floatToRawIntBits(TSingleArray(P.A)[Idx]);
    'D': Result := JDouble.doubleToRawLongBits(TDoubleArray(P.A)[Idx]);
  else
    Result := 0;
  end;
end;

procedure SetElemBits(P: TPtr; K: Char; Idx: Integer; V: Int64);
begin
  case K of
    'B': TBytes(P.A)[Idx] := V and $FF;
    'Z': TBoolArray(P.A)[Idx] := (V and $FF) <> 0;
    'C': TCharArray(P.A)[Idx] := Chr(V and $FF);
    'I': TIntArray(P.A)[Idx] := V;
    'J': TInt64Array(P.A)[Idx] := V;
    'F': TSingleArray(P.A)[Idx] := JFloat.intBitsToFloat(V);
    'D': TDoubleArray(P.A)[Idx] := JDouble.longBitsToDouble(V);
  end;
end;

{ a record's $put or $get (the compiler's, at Delphi 7's offsets) on B from Off }
procedure RecordBytes(R: JObject; const Name: string; B: JByteBuffer; Off: Integer);
var
  Ms: TJMethodArray;
  Args: TJObjectArray;
  I: Integer;
begin
  Ms := R.getClass.getMethods;
  for I := 0 to Length(Ms) - 1 do
    if Ms[I].getName = Name then
    begin
      SetLength(Args, 2);
      Args[0] := B;
      Args[1] := JInteger.valueOf(Off);
      Ms[I].invoke(R, Args);
      Exit;
    end;
  raise JRuntimeException.Create(_StrCat('A value of this type has no bytes: ', R.getClass.getName));
end;

function _UToBytes(P: TPtr; Count: Integer): TBytes;
var
  K: Char;
  S, N, E, J: Integer;
  V: Int64;
  BB: JByteBuffer;
  Cur: TBytes;
begin
  K := ElemKind(P);
  S := ElemSize(P, K);
  N := (Count + S - 1) div S;
  SetLength(Result, N * S);
  if P.Ref then
    for E := 0 to N - 1 do
    begin
      V := _ToHandle(TJObjectArray(P.A)[P.I + E]);
      for J := 0 to S - 1 do Result[E * S + J] := (V shr (8 * J)) and $FF;
    end
  else if K = 'L' then
  begin
    BB := _BytesOf(Result);
    for E := 0 to N - 1 do RecordBytes(TJObjectArray(P.A)[P.I + E], '$put', BB, E * S);
  end
  else if K = '[' then
    for E := 0 to N - 1 do
    begin
      Cur := _UToBytes(Inner(P, E, S), S);
      for J := 0 to S - 1 do Result[E * S + J] := Cur[J];
    end
  else
    for E := 0 to N - 1 do
    begin
      { little-endian, as Delphi 7's memory }
      V := ElemBits(P, K, P.I + E);
      for J := 0 to S - 1 do Result[E * S + J] := (V shr (8 * J)) and $FF;
    end;
  SetLength(Result, Count);
end;

procedure _UFromBytes(P: TPtr; const B: TBytes; Off, Count: Integer);
var
  K: Char;
  S, N, E, J: Integer;
  V: Int64;
  Cur: TBytes;
  BB: JByteBuffer;
begin
  if Count <= 0 then Exit;
  K := ElemKind(P);
  S := ElemSize(P, K);
  N := (Count + S - 1) div S;
  { the elements' bytes as they are, the new ones over them: a last element written in part keeps the rest }
  Cur := _UToBytes(P, N * S);
  for J := 0 to Count - 1 do Cur[J] := B[Off + J];
  if P.Ref then
    for E := 0 to N - 1 do
    begin
      V := 0;
      for J := S - 1 downto 0 do V := (V shl 8) or Cur[E * S + J];
      TJObjectArray(P.A)[P.I + E] := _FromHandle(V);
    end
  else if K = 'L' then
  begin
    BB := _BytesOf(Cur);
    for E := 0 to N - 1 do RecordBytes(TJObjectArray(P.A)[P.I + E], '$get', BB, E * S);
  end
  else if K = '[' then
    for E := 0 to N - 1 do _UFromBytes(Inner(P, E, S), Cur, E * S, S)
  else
    for E := 0 to N - 1 do
    begin
      V := 0;
      for J := S - 1 downto 0 do V := (V shl 8) or Cur[E * S + J];
      SetElemBits(P, K, P.I + E, V);
    end;
end;

procedure _UMove(Src, Dst: TPtr; Count: Integer);
begin
  if Count > 0 then _UFromBytes(Dst, _UToBytes(Src, Count), 0, Count);
end;

procedure _UFill(P: TPtr; Count, Value: Integer);
var
  B: TBytes;
  I: Integer;
begin
  if Count <= 0 then Exit;
  SetLength(B, Count);
  for I := 0 to Count - 1 do B[I] := Value;
  _UFromBytes(P, B, 0, Count);
end;

function _UCompare(P, Q: TPtr; Count: Integer): Boolean;
var
  A, B: TBytes;
  I: Integer;
begin
  Result := True;
  if Count <= 0 then Exit;
  A := _UToBytes(P, Count);
  B := _UToBytes(Q, Count);
  for I := 0 to Count - 1 do
    if A[I] <> B[I] then
    begin
      Result := False;
      Exit;
    end;
end;

{ Count bytes of P from its byte Off on, through the whole elements they lie in: read, or, when Put has them, written -
  what lies past P's array is left out (read as 0) }
function SpanBytes(P: TPtr; Off, Count: Integer; const Put: TBytes): TBytes;
var
  ES, E0, Sub, N, Len, J: Integer;
  Q: TPtr;
  Cur: TBytes;
begin
  SetLength(Result, Count);
  ES := ElemSize(P, ElemKind(P));
  E0 := P.I + Off div ES;
  Sub := Off mod ES;
  N := (Sub + Count + ES - 1) div ES;
  Len := JReflectArray.getLength(P.A);
  if E0 + N > Len then N := Len - E0;
  if N <= 0 then Exit;
  Q := PtrCopy(P, E0);
  Cur := _UToBytes(Q, N * ES);
  if Count > N * ES - Sub then Count := N * ES - Sub;
  if Length(Put) = 0 then
    for J := 0 to Count - 1 do Result[J] := Cur[Sub + J]
  else
  begin
    for J := 0 to Count - 1 do Cur[Sub + J] := Put[J];
    _UFromBytes(Q, Cur, 0, N * ES);
  end;
end;

{ the elements a view of P as an array of Desc's (a type descriptor, '[I') of Size bytes each needs: as many as P's
  bytes from its place on hold, at least one; -1 when P is already such a pointer (or nil) }
{ Java's name of a class or an array class (a.B, [La.B;) is the type descriptor D's (La/B;, [La/B;) }
function NameIsDesc(const N, D: string): Boolean;
var
  J: Integer;
begin
  Result := Length(N) = Length(D);
  if Result then
    for J := 1 to Length(N) do
      if (N[J] <> D[J]) and not ((N[J] = '.') and (D[J] = '/')) then
      begin
        Result := False;
        Exit;
      end;
end;

function _PtrViewLen(P: TPtr; const Desc: string; Size: Integer): Integer;
var
  K: JClass;
  Elem: string;
begin
  Result := -1;
  if P = nil then Exit;
  if NameIsDesc(P.A.getClass.getName, Desc) and ((P.Size = 0) or (P.Size = Size)) then Exit;
  { an object of a descendant type (P := @Rect, P a PShape): itself, its virtual methods its own }
  if Copy(Desc, 1, 2) = '[L' then
  begin
    Elem := Copy(Desc, 3, Length(Desc) - 3);
    K := P.A.getClass.getComponentType;
    while K <> nil do
    begin
      if NameIsDesc(K.getName, Elem) then Exit;
      K := K.getSuperclass;
    end;
  end;
  Result := (JReflectArray.getLength(P.A) - P.I) * ElemSize(P, ElemKind(P)) div Size;
  if Result < 1 then Result := 1;
end;

var
  { the interfaces' identifications _IntfGuid has seen and their Java interfaces }
  IntfGuids: array of TGUID;
  IntfClasses: array of JClass;

{ Count hexadecimal digits of S from From on into V; False: one is no digit }
function GuidHex(const S: string; From, Count: Integer; var V: Int64): Boolean;
var
  I, D: Integer;
begin
  Result := False;
  V := 0;
  for I := From to From + Count - 1 do
  begin
    case S[I] of
      '0'..'9': D := Ord(S[I]) - Ord('0');
      'A'..'F': D := Ord(S[I]) - Ord('A') + 10;
      'a'..'f': D := Ord(S[I]) - Ord('a') + 10;
    else
      Exit;
    end;
    V := V * 16 + D;
  end;
  Result := True;
end;

function _GuidOf(const S: string; out Guid: TGUID): Boolean;
const
  Bytes: array[0..7] of Integer = (21, 23, 26, 28, 30, 32, 34, 36);
var
  V: Int64;
  I: Integer;
begin
  Guid.D1 := 0;
  Guid.D2 := 0;
  Guid.D3 := 0;
  for I := 0 to 7 do Guid.D4[I] := 0;
  Result := (Length(S) = 38) and (S[1] = '{') and (S[10] = '-') and (S[15] = '-') and (S[20] = '-') and
    (S[25] = '-') and (S[38] = '}');
  if not Result then Exit;
  Result := GuidHex(S, 2, 8, V);
  if Result then Guid.D1 := LongWord(V);
  Result := Result and GuidHex(S, 11, 4, V);
  if Result then Guid.D2 := Word(V);
  Result := Result and GuidHex(S, 16, 4, V);
  if Result then Guid.D3 := Word(V);
  for I := 0 to 7 do
  begin
    Result := Result and GuidHex(S, Bytes[I], 2, V);
    if Result then Guid.D4[I] := Byte(V);
  end;
end;

function _SameGuid(const A, B: TGUID): Boolean;
var
  I: Integer;
begin
  Result := (A.D1 = B.D1) and (A.D2 = B.D2) and (A.D3 = B.D3);
  for I := 0 to 7 do
    Result := Result and (A.D4[I] = B.D4[I]);
end;

function _IntfGuid(Cls: JClass; const S: string): TGUID;
var
  I: Integer;
begin
  _GuidOf(S, Result);
  for I := 0 to Length(IntfGuids) - 1 do
    if _SameGuid(IntfGuids[I], Result) then
    begin
      IntfClasses[I] := Cls;
      Exit;
    end;
  I := Length(IntfGuids);
  SetLength(IntfGuids, I + 1);
  SetLength(IntfClasses, I + 1);
  IntfGuids[I] := Result;
  IntfClasses[I] := Cls;
end;

function _IntfClass(const IID: TGUID): JClass;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Length(IntfGuids) - 1 do
    if _SameGuid(IntfGuids[I], IID) then
    begin
      Result := IntfClasses[I];
      Exit;
    end;
end;

{ A, a new array of the view's type, as a view of P's bytes: over P's own memory when P is a view itself }
function _PtrView(P: TPtr; A: JObject; Size: Integer): TPtr;
var
  Count: Integer;
begin
  Result := _PtrSized(A, 0, Size);
  if P.Src <> nil then
  begin
    Result.Src := P.Src;
    Result.Off := P.Off + P.I * P.Size;
  end
  else
    Result.Src := P;
  Count := JReflectArray.getLength(A) * Size;
  _UFromBytes(Result, SpanBytes(Result.Src, Result.Off, Count, nil), 0, Count);
end;

{ a view's element Idx (P^, P[I]) taken from the memory under it, before it is read or written }
procedure _PtrPull(P: TPtr; Idx: Integer);
begin
  if P.Src <> nil then
    _UFromBytes(_PtrSized(P.A, Idx, P.Size), SpanBytes(P.Src, P.Off + Idx * P.Size, P.Size, nil), 0, P.Size);
end;

{ a view's element Idx given back to the memory under it, after a store }
procedure _PtrPush(P: TPtr; Idx: Integer);
begin
  if P.Src <> nil then SpanBytes(P.Src, P.Off + Idx * P.Size, P.Size, _UToBytes(_PtrSized(P.A, Idx, P.Size), P.Size));
end;


{ where P points, as Delphi 7's address: the array that holds the memory and the byte offset in it - a view's in the
  memory under it, a static array's box or an array's rows in the array the bytes lie in (one past its end too) }
procedure Address(P: TPtr; var Arr: JObject; var Off: Integer);
var
  Q: TPtr;
  ES, E, Len, N: Integer;
  Elem: JObject;
begin
  if P.Src <> nil then
  begin
    Q := P.Src;
    Off := P.Off + P.I * P.Size;
  end
  else
  begin
    Q := P;
    Off := 0;
  end;
  Arr := Q.A;
  ES := ElemSize(Q, ElemKind(Q));
  Off := Off + Q.I * ES;
  if Q.Ref then Exit;
  while KindOf(Arr) = '[' do
  begin
    Len := JReflectArray.getLength(Arr);
    E := Off div ES;
    if (E = Len) and (Off mod ES = 0) and (Len > 0) then E := Len - 1;
    if (E < 0) or (E >= Len) then Exit;
    Elem := TJObjectArray(Arr)[E];
    if Elem = nil then Exit;
    N := JReflectArray.getLength(Elem);
    if N = 0 then Exit;
    Off := Off - E * ES;
    ES := ES div N;
    Arr := Elem;
  end;
end;

{ two pointers at one place: one address, whatever type each reads it as }
function _PtrEq(P, Q: JObject): Boolean;
var
  A, B: JObject;
  X, Y: Integer;
begin
  if (P is TPtr) and (Q is TPtr) then
  begin
    Address(TPtr(P), A, X);
    Address(TPtr(Q), B, Y);
    Result := (A = B) and (X = Y);
  end
  else
    Result := P = Q;
end;

{ the elements of P's type between two pointers into one memory }
function _PtrDiff(P, Q: TPtr): Integer;
var
  A, B: JObject;
  X, Y: Integer;
begin
  Address(P, A, X);
  Address(Q, B, Y);
  Result := (X - Y) div ElemSize(P, ElemKind(P));
end;

{ the order of two pointers: their addresses in one memory; pointers into two by their arrays' handles }
function _PtrCmp(P, Q: JObject): Integer;
var
  A, B: JObject;
  X, Y: Integer;
begin
  if (P is TPtr) and (Q is TPtr) then
  begin
    Address(TPtr(P), A, X);
    Address(TPtr(Q), B, Y);
    if A = B then Result := X - Y else Result := _ToHandle(A) - _ToHandle(B);
  end
  else
    Result := _ToHandle(P) - _ToHandle(Q);
end;

{ PChar(S): S's characters in an array of their own, #0 after them }
function _StrToPChar(const S: string): PChar;
var
  A: array of Char;
  I: Integer;
begin
  SetLength(A, Length(S) + 1);
  for I := 1 to Length(S) do
    A[I - 1] := S[I];
  Result := @A[0];
end;

{ a PChar's characters up to its #0 }
function _PCharToStr(P: PChar): string;
var
  B: JStringBuilder;
begin
  Result := '';
  if P = nil then Exit;
  B := JStringBuilder.Create;
  while P^ <> #0 do
  begin
    B.append(P^);
    Inc(P);
  end;
  Result := B.toString;
end;

function _PtrArrayStr(P: PChar): string;
var
  A: TCharArray;
  I: Integer;
  B: JStringBuilder;
begin
  A := TCharArray(TPtr(P).A);
  B := JStringBuilder.Create;
  for I := 0 to Length(A) - 2 do B.append(A[I]);
  Result := B.toString;
end;

const
  { the handles' first number: above the integers a list of pointers usually keeps }
  HandleBase = $40000000;

var
  HandleOf: JWeakHashMap;
  ObjectOf: JHashMap;
  LastHandle: Integer;

function _ToHandle(O: JObject): Integer;
var
  H: JObject;
begin
  Result := 0;
  if O = nil then Exit;
  if O is JInteger then
  begin
    Result := JInteger(O).intValue;
    Exit;
  end;
  SysLock.lock;
  try
    if HandleOf = nil then
    begin
      HandleOf := JWeakHashMap.Create;
      ObjectOf := JHashMap.Create;
      LastHandle := HandleBase;
    end;
    H := HandleOf.get(O);
    if H <> nil then
    begin
      Result := JInteger(H).intValue;
      Exit;
    end;
    LastHandle := LastHandle + 1;
    Result := LastHandle;
    HandleOf.put(O, JInteger.valueOf(Result));
    ObjectOf.put(JInteger.valueOf(Result), JWeakReference.Create(O));
  finally
    SysLock.unlock;
  end;
end;

function _FromHandle(N: Integer): JObject;
var
  R: JObject;
begin
  Result := nil;
  if N = 0 then Exit;
  SysLock.lock;
  try
    if ObjectOf <> nil then R := ObjectOf.get(JInteger.valueOf(N)) else R := nil;
  finally
    SysLock.unlock;
  end;
  if R <> nil then Result := JWeakReference(R).get else Result := JInteger.valueOf(N);
end;

{ ---- files ---- }

const
  fmClosed = 0;
  fmInput = 1;
  fmOutput = 2;
  fmInOut = 3;

threadvar
  BlockCount: Integer;

procedure SetIOError(Code: Integer);
begin
  if InOutRes = 0 then InOutRes := Code;
end;

function FileExpand(const Name: string): string;
begin
  if Assigned(FileNameHook) then Result := FileNameHook(Name) else Result := Name;
end;

function _FileNew(RecSize: Integer; IsText: Boolean): TFileVar;
begin
  Result := TFileVar.Create;
  Result.RecSize := RecSize;
  Result.IsText := IsText;
end;

procedure AssignFile(F: file; const Name: string);
begin
  TFileVar(F).Name := Name;
end;

procedure Assign(F: file; const Name: string);
begin
  AssignFile(F, Name);
end;

{ a text file's output written to its file }
procedure FlushText(V: TFileVar);
var
  B: TBytes;
begin
  if (V.Buf = nil) or (V.Buf.length = 0) or (V.Raf = nil) then Exit;
  B := JString(V.Buf.toString).getBytes('UTF-8');
  try
    V.Raf.write(B, 0, Length(B));
  except
    SetIOError(101);
  end;
  V.Buf.setLength(0);
end;

procedure CloseIt(V: TFileVar);
begin
  if V.Mode = fmOutput then FlushText(V);
  if V.Raf <> nil then
    try
      V.Raf.close;
    except
      SetIOError(101);
    end;
  V.Raf := nil;
  V.Mode := fmClosed;
end;

{ Java's file of V opened: for reading only (it must be there) or for reading and writing; False: InOutRes set }
function OpenIt(V: TFileVar; Existing: Boolean): Boolean;
var
  Path: string;
begin
  Result := False;
  if V.Name = '' then
  begin
    SetIOError(102);
    Exit;
  end;
  if V.Mode <> fmClosed then CloseIt(V);
  Path := FileExpand(V.Name);
  if Existing and not JFile.Create(Path).exists then
  begin
    SetIOError(2);
    Exit;
  end;
  try
    V.Raf := JRandomAccessFile.Create(Path, 'rw');
    Result := True;
  except
    try
      if Existing then
      begin
        V.Raf := JRandomAccessFile.Create(Path, 'r');
        Result := True;
      end
      else
        SetIOError(5);
    except
      SetIOError(5);
    end;
  end;
end;

procedure Reset(F: file);
var
  V: TFileVar;
  B: TBytes;
begin
  V := TFileVar(F);
  if not OpenIt(V, True) then Exit;
  if V.IsText then
  begin
    { read whole: Read and Readln take it from Text }
    SetLength(B, V.Raf.length);
    try
      V.Raf.readFully(B);
      V.Text := JString.Create(B, 0, Length(B), 'UTF-8');
    except
      SetIOError(100);
    end;
    V.Pos := 1;
    V.Raf.close;
    V.Raf := nil;
    V.Mode := fmInput;
  end
  else
    V.Mode := fmInOut;
end;

procedure Reset(F: file; RecSize: Integer);
begin
  TFileVar(F).RecSize := RecSize;
  Reset(F);
end;

procedure Rewrite(F: file);
var
  V: TFileVar;
begin
  V := TFileVar(F);
  if not OpenIt(V, False) then Exit;
  try
    V.Raf.setLength(0);
  except
    SetIOError(5);
  end;
  if V.IsText then
  begin
    V.Buf := JStringBuilder.Create;
    V.Mode := fmOutput;
  end
  else
    V.Mode := fmInOut;
end;

procedure Rewrite(F: file; RecSize: Integer);
begin
  TFileVar(F).RecSize := RecSize;
  Rewrite(F);
end;

procedure Append(F: file);
var
  V: TFileVar;
begin
  V := TFileVar(F);
  if not OpenIt(V, False) then Exit;
  V.Raf.seek(V.Raf.length);
  V.Buf := JStringBuilder.Create;
  V.Mode := fmOutput;
end;

procedure CloseFile(F: file);
begin
  if TFileVar(F).Mode = fmClosed then SetIOError(103) else CloseIt(TFileVar(F));
end;

procedure Close(F: file);
begin
  CloseFile(F);
end;

procedure Flush(F: file);
begin
  if TFileVar(F).Mode = fmOutput then FlushText(TFileVar(F)) else SetIOError(105);
end;

procedure Erase(F: file);
begin
  if not JFile.Create(FileExpand(TFileVar(F).Name)).delete then SetIOError(2);
end;

procedure Rename(F: file; const NewName: string);
begin
  if JFile.Create(FileExpand(TFileVar(F).Name)).renameTo(JFile.Create(FileExpand(NewName))) then
    TFileVar(F).Name := NewName
  else
    SetIOError(5);
end;

{ the open typed or untyped file of F; nil: InOutRes set }
function RecFile(F: TFileVar): TFileVar;
begin
  Result := F;
  if (F.Mode = fmClosed) or (F.Raf = nil) then
  begin
    SetIOError(103);
    Result := nil;
  end;
end;

procedure Truncate(F: file);
var
  V: TFileVar;
begin
  V := RecFile(TFileVar(F));
  if V <> nil then V.Raf.setLength(V.Raf.getFilePointer);
end;

procedure Seek(F: file; N: Integer);
var
  V: TFileVar;
begin
  V := RecFile(TFileVar(F));
  if V <> nil then V.Raf.seek(Int64(N) * V.RecSize);
end;

function FilePos(F: file): Integer;
var
  V: TFileVar;
begin
  Result := 0;
  V := RecFile(TFileVar(F));
  if V <> nil then Result := V.Raf.getFilePointer div V.RecSize;
end;

function FileSize(F: file): Integer;
var
  V: TFileVar;
begin
  Result := 0;
  V := RecFile(TFileVar(F));
  if V <> nil then Result := V.Raf.length div V.RecSize;
end;

function Eof(F: file): Boolean;
var
  V: TFileVar;
begin
  V := TFileVar(F);
  Result := True;
  if V.IsText then
  begin
    if V.Mode = fmInput then Result := V.Pos > Length(V.Text) else SetIOError(104);
  end
  else if RecFile(V) <> nil then
    Result := V.Raf.getFilePointer >= V.Raf.length;
end;

{ Input: Android programs have no console - always at its end }
function Eof: Boolean;
begin
  Result := True;
end;

function Eoln(F: file): Boolean;
var
  V: TFileVar;
begin
  V := TFileVar(F);
  Result := True;
  if V.Mode <> fmInput then
    SetIOError(104)
  else if V.Pos <= Length(V.Text) then
    Result := (V.Text[V.Pos] = #13) or (V.Text[V.Pos] = #10);
end;

function Eoln: Boolean;
begin
  Result := True;
end;

function IOResult: Integer;
begin
  Result := InOutRes;
  InOutRes := 0;
end;

procedure _IOCheck;
var
  Code: Integer;
begin
  if InOutRes = 0 then Exit;
  Code := InOutRes;
  InOutRes := 0;
  if Assigned(IOErrorHook) then IOErrorHook(Code);
  raise JRuntimeException.Create('I/O error ' + JString.valueOf(Code));
end;

procedure _FileWrite(F: TFileVar; const S: string);
begin
  if F.Mode <> fmOutput then
  begin
    SetIOError(105);
    Exit;
  end;
  F.Buf.append(S);
  if F.Buf.length > 8192 then FlushText(F);
end;

procedure _FileWriteln(F: TFileVar; const S: string);
begin
  _FileWrite(F, S);
  _FileWrite(F, #13#10);
end;

{ a text file's input past its blanks and line ends; False at its end }
function SkipBlanks(F: TFileVar): Boolean;
begin
  Result := False;
  if F.Mode <> fmInput then
  begin
    SetIOError(104);
    Exit;
  end;
  while (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] <= ' ') do F.Pos := F.Pos + 1;
  Result := F.Pos <= Length(F.Text);
end;

{ the next word of a text file's input: up to a blank or a line end }
function NextWord(F: TFileVar): string;
var
  Start: Integer;
begin
  Result := '';
  if not SkipBlanks(F) then Exit;
  Start := F.Pos;
  while (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] > ' ') do F.Pos := F.Pos + 1;
  Result := JString(F.Text).substring(Start - 1, F.Pos - 1);
end;

function _ReadInt(F: TFileVar): Int64;
var
  S: string;
begin
  Result := 0;
  S := NextWord(F);
  if S = '' then Exit;
  try
    Result := JLong.parseLong(S);
  except
    SetIOError(106);
  end;
end;

function _ReadFloat(F: TFileVar): Double;
var
  S: string;
begin
  Result := 0;
  S := NextWord(F);
  if S = '' then Exit;
  try
    Result := JDouble.parseDouble(S);
  except
    SetIOError(106);
  end;
end;

function _ReadStr(F: TFileVar): string;
var
  Start: Integer;
begin
  Result := '';
  if F.Mode <> fmInput then
  begin
    SetIOError(104);
    Exit;
  end;
  Start := F.Pos;
  while (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] <> #13) and (F.Text[F.Pos] <> #10) do F.Pos := F.Pos + 1;
  Result := JString(F.Text).substring(Start - 1, F.Pos - 1);
end;

function _ReadChar(F: TFileVar): Char;
begin
  Result := #26;
  if F.Mode <> fmInput then
    SetIOError(104)
  else if F.Pos <= Length(F.Text) then
  begin
    Result := F.Text[F.Pos];
    F.Pos := F.Pos + 1;
  end;
end;

procedure _Readln(F: TFileVar);
begin
  if F.Mode <> fmInput then
  begin
    SetIOError(104);
    Exit;
  end;
  while (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] <> #13) and (F.Text[F.Pos] <> #10) do F.Pos := F.Pos + 1;
  if (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] = #13) then F.Pos := F.Pos + 1;
  if (F.Pos <= Length(F.Text)) and (F.Text[F.Pos] = #10) then F.Pos := F.Pos + 1;
end;

function _Bytes(Size: Integer): JByteBuffer;
var
  B: TBytes;
begin
  SetLength(B, Size);
  Result := _BytesOf(B);
end;

{ the bytes of a record's variant part, of a record in a file: Android's processors are little-endian, as Delphi 7's
  layout }
function _BytesOf(B: TBytes): JByteBuffer;
begin
  Result := JByteBuffer.wrap(B).order(JByteOrder.nativeOrder);
end;

{ the elements From .. From + 31 of S as the bits of an Integer }
function SetBits(S: JBitSet; From: Integer): Integer;
var
  J: Integer;
begin
  Result := 0;
  for J := 0 to 31 do
    if S.get(From + J) then Result := Result or (1 shl J);
end;

{ a set of more than 64 elements as Delphi 7's Size bytes at Off, its first byte the elements from Base: four bytes at
  a time, the last four overlapping (Size is at least 9) }
procedure _SetPut(B: JByteBuffer; Off: Integer; S: JBitSet; Size, Base: Integer);
var
  P: Integer;
begin
  P := 0;
  while P + 4 <= Size do
  begin
    B.putInt(Off + P, SetBits(S, Base + 8 * P));
    Inc(P, 4);
  end;
  if P < Size then B.putInt(Off + Size - 4, SetBits(S, Base + 8 * (Size - 4)));
end;

{ the elements of the bits V into S from From on }
procedure AddBits(S: JBitSet; V, From: Integer);
var
  J: Integer;
begin
  for J := 0 to 31 do
    if ((V and (1 shl J)) <> 0) and not S.get(From + J) then S.flip(From + J);
end;

function _SetGet(B: JByteBuffer; Off, Size, Base: Integer): JBitSet;
var
  P: Integer;
begin
  Result := JBitSet.Create;
  P := 0;
  while P + 4 <= Size do
  begin
    AddBits(Result, B.getInt(Off + P), Base + 8 * P);
    Inc(P, 4);
  end;
  if P < Size then AddBits(Result, B.getInt(Off + Size - 4), Base + 8 * (Size - 4));
end;

function _FileReadRec(F: TFileVar; Size: Integer; Strict: Boolean): JByteBuffer;
var
  B: TBytes;
  N: Integer;
begin
  SetLength(B, Size);
  BlockCount := 0;
  if RecFile(F) <> nil then
  begin
    try
      N := F.Raf.read(B, 0, Size);
    except
      N := -1;
    end;
    { a short read: an error for Read and a BlockRead without its count }
    if (N < Size) and Strict then SetIOError(100);
    if N > 0 then BlockCount := N div F.RecSize;
  end;
  Result := JByteBuffer.wrap(B).order(JByteOrder.nativeOrder);
end;

procedure _FileWriteRec(F: TFileVar; B: JByteBuffer);
var
  Bytes: TBytes;
begin
  if RecFile(F) = nil then Exit;
  SetLength(Bytes, B.capacity);
  B.get(Bytes);
  try
    F.Raf.write(Bytes, 0, Length(Bytes));
    BlockCount := Length(Bytes) div F.RecSize;
  except
    SetIOError(101);
  end;
end;

function _BlockCount: Integer;
begin
  Result := BlockCount;
end;

function _Raise(E: JObject): JThrowable;
var
  P: TPascalThrow;
begin
  if E is JThrowable then
    Result := JThrowable(E)
  else
  begin
    P := TPascalThrow.Create;
    P.Obj := TObject(E);
    Result := P;
  end;
end;

function _ExceptObject(E: JThrowable): TObject;
begin
  if E is TPascalThrow then
    Result := TPascalThrow(E).Obj
  else if (E is TFlowThrow) or not Assigned(ExceptObjectHook) then
    Result := nil
  else
    Result := ExceptObjectHook(E);
end;

{ method pointers }

function _CallMethod(M: TMethod; Args: TJObjectArray): JObject;
var
  All: TJMethodArray;
  I: Integer;
  Meth: JMethod;
begin
  if M.Method = nil then
  begin
    All := M.Cls.getMethods;
    for I := 0 to Length(All) - 1 do
    begin
      Meth := All[I];
      if _StrEq(Meth.getName, M.Name) and (Length(Meth.getParameterTypes) = M.Count) then
      begin
        M.Method := Meth;
        Break;
      end;
    end;
    if M.Method = nil then raise JRuntimeException.Create(_StrCat('Method not found: ', M.Name));
  end;
  try
    Result := M.Method.invoke(M.Data, Args);
  except
    on E: JInvocationTargetException do raise E.getCause;
  end;
end;

initialization
  SysLock := JReentrantLock.Create;
end.